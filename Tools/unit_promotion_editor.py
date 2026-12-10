"""Browse and edit NovaMod's units and promotions using the source XML."""

import re
import tkinter as tk
from collections import defaultdict
from tkinter import messagebox, simpledialog, ttk
from xml.etree.ElementTree import ParseError

from mod_util.editor_fields import apply_fields, field_control, prompt_field, text_for_tk, validate_field
from mod_util.editor_session import XmlEditorSession
from mod_util.editor_widgets import DetailSplit, ReferencePanel, Tooltip, scrollable_tree
from mod_util.icon_picker import IconPicker
from mod_util.mod_art import IconAssets
from mod_util.mod_xml import ModXml
from mod_util.row_picker import pick_row
from mod_util.row_widgets import RowBadge
from mod_util.textcode_widgets import TextcodeLabel, edit_textcode
from mod_util.tk_portraits import Portraits


TITLE = "NovaMod Unit and Promotion Editor"
FREE_PROMOTIONS = "Unit_FreePromotions"
RESOURCE_COSTS = "Unit_ResourceQuantityRequirements"
ERA_PROMOTIONS = "Unit_FreePromotionEras"
PREREQUISITES = "UnitPromotions_PromotionPrereqOrs"
ICON_SIZE = 32
PROMOTION_SLOT = 28
ICON_SIZES = (32, 45, 64, 256, 128, 80, 48, 24, 16)
UNIT_COLUMNS = {"Cost": "Cost", "Combat": "Melee", "RangedCombat": "Ranged",
                "Moves": "Moves", "Promotions": "Starting promotions"}
LOCALIZED_FIELDS = {"Description", "Help", "Civilopedia", "Strategy"}
OPTIONAL_PROMOTION_REFERENCES = {"PassableTech"}
PRIMARY_FIELDS = {
    "Units": ("Type", "Description", "Help", "Civilopedia", "Strategy", "Cost", "Combat", "RangedCombat",
              "Moves", "Range", "PrereqTech", "Class", "CombatClass", "Domain"),
    "UnitPromotions": ("Type", "Description", "Help", "CannotBeChosen",
                       "LostWithUpgrade", "TechPrereq"),
}


def validate_promotion_link(mod, table, values):
    """Validate a new promotion relationship before touching the working XML."""
    promotion = values["PromotionType"]
    keys = {"PromotionType": promotion}
    for column, definition in mod.column_definitions(table).items():
        value = values.get(column, "")
        validate_field(column, value, definition)
        reference = definition.get("reference")
        if not reference:
            continue
        if not value and column not in OPTIONAL_PROMOTION_REFERENCES:
            raise ValueError(f"Choose a value for {column}.")
        if value:
            target, target_column = reference.rstrip(")").split("(")
            if target in mod.tables and next(mod.rows(target, **{target_column: value}), None) is None:
                raise ValueError(f"Unknown {column}: {value}")
        if column not in OPTIONAL_PROMOTION_REFERENCES:
            keys[column] = value
    if table == PREREQUISITES and values.get("PrerequisitePromotion") == promotion:
        raise ValueError("A promotion cannot be its own prerequisite.")
    if next(mod.rows(table, **keys), None) is not None:
        raise ValueError("This promotion already has a record for the selected target.")


class PromotionLinkDialog(simpledialog.Dialog):
    def __init__(self, parent, mod, assets, promotion, tables, title, image_for_row):
        self.mod, self.promotion, self.tables = mod, promotion, tables
        self.assets, self.image_for_row = assets, image_for_row
        super().__init__(parent, title=title)

    def body(self, master):
        self.table_name = tk.StringVar(self, next(iter(self.tables)))
        self.form = ttk.Frame(master)
        if len(self.tables) > 1:
            ttk.Label(master, text="Type").pack(anchor="w")
            picker = ttk.Combobox(master, textvariable=self.table_name, values=tuple(self.tables),
                                  state="readonly", width=43)
            picker.pack(fill="x", pady=(0, 6))
            picker.bind("<<ComboboxSelected>>", lambda _: self.build_fields())
        self.form.pack(fill="both", expand=True)
        return self.build_fields()

    def build_fields(self):
        for widget in self.form.winfo_children():
            widget.destroy()
        self.form.columnconfigure(1, weight=1)
        self.fields = {}
        self.table = self.tables[self.table_name.get()]
        first = None
        for column, definition in self.mod.column_definitions(self.table).items():
            if column == "PromotionType":
                continue
            index = len(self.fields)
            variable = tk.StringVar(self)
            reference = definition.get("reference")
            if reference:
                target, target_column = reference.rstrip(")").split("(")
                if target in self.mod.tables:
                    control = self.reference_control(column, target, target_column, variable)
                else:
                    control = field_control(self.form, definition, variable)
            else:
                control = field_control(self.form, definition, variable)
            label = column
            if definition.get("default") not in (None, "NULL"):
                label += f" (default {definition['default']})"
            ttk.Label(self.form, text=label).grid(row=index, column=0, sticky="w", padx=(0, 8))
            control.grid(row=index, column=1, sticky="ew", pady=2)
            self.fields[column] = variable
            if first is None:
                first = control.winfo_children()[0] if isinstance(control, ttk.Frame) else control
        return first

    def reference_control(self, column, table, key, variable):
        def choose():
            rows = (row for row in self.mod.rows(table) if row.field(key)
                    and not (self.table == PREREQUISITES and row.field(key) == self.promotion))
            row = pick_row(self, self.mod, self.assets, table, title=f"Select {column}", rows=rows,
                           identifier=lambda item: item.field(key), image_for_row=self.image_for_row)
            if row is not None:
                variable.set(row.field(key))
                label.set(self.mod.display_name(row) or variable.get())

        control = ttk.Frame(self.form)
        label = tk.StringVar(control, "Choose…")
        button = ttk.Button(control, textvariable=label, command=choose)
        button.pack(side="left", fill="x", expand=True)
        if column in OPTIONAL_PROMOTION_REFERENCES:
            def clear():
                variable.set("")
                label.set("Choose…")

            ttk.Button(control, text="Clear", command=clear).pack(side="left", padx=(4, 0))
        return control

    def validate(self):
        values = {"PromotionType": self.promotion}
        for column, variable in self.fields.items():
            value = variable.get().strip()
            if value:
                values[column] = value
        try:
            validate_promotion_link(self.mod, self.table, values)
        except ValueError as error:
            messagebox.showerror("Could not add promotion record", str(error), parent=self)
            return False
        self.result = self.table, values
        return True


def civilization_replacements(mod):
    """Map unique units to the default unit of their overridden class."""
    if "Civilization_UnitClassOverrides" not in mod.tables:
        return {}
    classes = mod.rows("UnitClasses") if "UnitClasses" in mod.tables else ()
    defaults = {row.field("Type"): row.field("DefaultUnit") for row in classes}
    standard_units = set(defaults.values())
    replacements = {}
    for row in mod.rows("Civilization_UnitClassOverrides"):
        unit = row.field("UnitType")
        if unit and unit not in standard_units:
            replacements.setdefault(unit, defaults.get(row.field("UnitClassType"), ""))
    return replacements


def add_table(parent, columns, first_heading, *, height=10, style="Treeview", on_scroll=None):
    frame, tree = scrollable_tree(parent, columns=tuple(columns), height=height, selectmode="browse",
                                  style=style, horizontal=True, on_scroll=on_scroll)
    frame.pack(fill="both", expand=True)
    tree.heading("#0", text=first_heading)
    for column, heading in columns.items():
        tree.heading(column, text=heading)
    return tree


class RecordTab:
    def __init__(self, editor, parent, table):
        self.editor = editor
        self.table = table
        self.mod = editor.mod
        self.rows = {}
        self.record = None
        self.picker = None
        self.definitions = self.mod.column_definitions(table)
        self.is_unit = table == "Units"
        self.panes = DetailSplit(
            parent, weights=(3 if self.is_unit else 1, 3),
            titles=("Units" if self.is_unit else "Promotions", "More Info / Edit"),
            selection_options={"padding": 8}, detail_options={"padding": 8})
        self.panes.pack(fill="both", expand=True)
        listing, details = self.panes.selection, self.panes.details
        self.overlay = []
        self.overlay_job = None

        filters = ttk.Frame(listing)
        filters.pack(fill="x", pady=(0, 6))
        self.search = tk.StringVar()
        if not self.is_unit:
            self.copy_button = ttk.Button(filters, text="Make Copy", command=self.copy_promotion)
            self.copy_button.pack(side="right")
        ttk.Label(filters, text="Filter").pack(side="left")
        ttk.Entry(filters, textvariable=self.search, width=18 if self.is_unit else 13).pack(side="left", padx=6)
        if self.is_unit:
            self.show_civ_units = tk.BooleanVar(value=True)
            self.expanded_units = set()
            self.last_unit_query = ""
            ttk.Checkbutton(filters, text="Show civ-specific units", variable=self.show_civ_units,
                            command=self.refresh_list).pack(side="left")
        self.tree = add_table(listing, UNIT_COLUMNS if self.is_unit else {}, "Name",
                              style="Portrait.Treeview",
                              on_scroll=self.queue_promotion_icons if self.is_unit else None)
        self.tooltip = Tooltip(self.tree)
        self.tree.column("#0", width=165, minwidth=125, stretch=not self.is_unit)
        if self.is_unit:
            for column in tuple(UNIT_COLUMNS)[:-1]:
                self.tree.column(column, width=51, minwidth=48, stretch=False, anchor="center")
            self.tree.column("Promotions", width=195, minwidth=155)
            for event in ("<Configure>", "<B1-Motion>", "<ButtonRelease-1>", "<Map>",
                          "<<TreeviewOpen>>", "<<TreeviewClose>>"):
                self.tree.bind(event, self.queue_promotion_icons, add=True)
        self.tree.bind("<<TreeviewSelect>>", self.on_select)
        self.search.trace_add("write", lambda *_: self.refresh_list())

        header = ttk.Frame(details)
        header.pack(fill="x")
        self.portrait = RowBadge(
            header, self.mod, editor.assets, size=ICON_SIZE,
            help_text=lambda row: text_for_tk(self.mod.resolve_hover_description(row) or ""),
            image_for_row=editor.icon,
        )
        self.portrait.pack(side="left", padx=(0, 10))
        self.icon_button = ttk.Button(header, text="Choose icon…", command=self.choose_icon)
        self.icon_button.pack(side="right", padx=(6, 0))
        title = ttk.Frame(header)
        title.pack(side="left", fill="x", expand=True)
        self.name = TextcodeLabel(title, self.mod, "Description", font="TkHeadingFont",
                                  on_change=self.text_changed)
        self.name.pack(fill="x")
        self.record_type = ttk.Label(title)
        self.record_type.pack(anchor="w")
        self.help = TextcodeLabel(details, self.mod, "Help", multiline=True,
                                  on_change=self.text_changed)
        self.help.pack(fill="x", pady=6)

        controls = ttk.Frame(details)
        controls.pack(fill="x", pady=(0, 4))
        self.field_search = tk.StringVar()
        self.show_all = tk.BooleanVar()
        ttk.Label(controls, text="Filter fields").pack(side="left")
        ttk.Entry(controls, textvariable=self.field_search, width=13).pack(side="left", padx=6)
        ttk.Checkbutton(controls, text="Show all schema fields", variable=self.show_all,
                        command=self.refresh_fields).pack(side="left", padx=6)
        self.edit_button = ttk.Button(controls, text="Edit field…", command=self.edit_field)
        self.edit_button.pack(side="right")
        self.fields = add_table(details, {"value": "Value", "default": "Default"}, "Field", height=7)
        self.fields.column("#0", width=165, minwidth=125, stretch=False)
        self.fields.column("value", width=220)
        self.fields.column("default", width=75, stretch=False)
        self.fields.bind("<Double-1>", self.edit_field)
        self.fields.bind("<Return>", self.edit_field)
        self.fields.bind("<<TreeviewSelect>>", lambda _: self.update_buttons())
        self.field_search.trace_add("write", lambda *_: self.refresh_fields())

        if self.is_unit:
            unit_tabs = ttk.Notebook(details)
            unit_tabs.pack(fill="x", pady=(8, 0))
            promotions = ttk.Frame(unit_tabs, padding=6)
            resources = ttk.Frame(unit_tabs, padding=6)
            unit_tabs.add(promotions, text="Starting Promotions")
            unit_tabs.add(resources, text="Strategic Resource Costs")
            bar = ttk.Frame(promotions)
            bar.pack(fill="x", pady=(0, 4))
            self.add_button = ttk.Button(bar, text="Add promotion…", command=self.add_promotion)
            self.add_button.pack(side="left")
            self.remove_button = ttk.Button(bar, text="Remove selected", command=self.remove_promotion)
            self.remove_button.pack(side="right")
            self.promotions = add_table(promotions, {"type": "Type"}, "Promotion",
                                        height=3, style="Portrait.Treeview")
            self.promotions.bind("<<TreeviewSelect>>", lambda _: self.update_buttons())
            self.build_resource_costs(resources)
        else:
            self.build_promotion_details(details)

    def build_resource_costs(self, parent):
        controls = ttk.Frame(parent)
        controls.pack(fill="x", pady=(0, 4))
        self.resource_choice = ttk.Combobox(controls, state="disabled", width=22)
        ttk.Label(controls, text="Resource").pack(side="left")
        self.resource_choice.pack(side="left", padx=6)
        self.resource_button = ttk.Button(controls, text="Set quantity…", command=self.edit_resource_cost)
        self.resource_button.pack(side="left")
        self.resource_costs = ReferencePanel(
            parent, "Resource", "Quantity", widths=(200, 80), height=3,
            style="Portrait.Treeview", on_open=self.edit_resource_cost)
        self.resource_costs.pack(fill="both", expand=True)

    def unit_resource_rows(self):
        return self.mod.rows(RESOURCE_COSTS, UnitType=self.record.field("Type"))

    def edit_resource_cost(self, resource_type=None):
        if not self.record:
            return
        resource_type = resource_type or self.resource_choices.get(self.resource_choice.get())
        resource = self.strategic_resources.get(resource_type)
        if resource is None:
            self.editor.status.set("Choose a strategic resource.")
            return
        rows = [row for row in self.unit_resource_rows() if row.field("ResourceType") == resource_type]
        initial = sum(int(self.mod.field_with_default(row, "Cost")) for row in rows)
        name = self.mod.display_name(resource)
        quantity = simpledialog.askinteger(
            "Strategic resource cost", f"{name} required per unit. Enter 0 to remove the requirement.",
            initialvalue=initial, minvalue=0, maxvalue=2_147_483_647, parent=self.editor.window)
        if quantity is None or (quantity == initial and len(rows) <= 1):
            return
        if quantity:
            if rows:
                self.mod.set_fields(rows[0], Cost=str(quantity))
                rows = rows[1:]
            else:
                self.mod.add_row(RESOURCE_COSTS, UnitType=self.record.field("Type"),
                                 ResourceType=resource_type, Cost=str(quantity))
        for row in rows:
            self.mod.remove_row(row)
        self.editor.changed(f"Updated {name} requirement")

    def build_promotion_details(self, parent):
        notebook = ttk.Notebook(parent)
        notebook.pack(fill="both", pady=(8, 0))
        grants = ttk.Frame(notebook, padding=5)
        level_up = ttk.Frame(notebook, padding=5)
        effects = ttk.Frame(notebook, padding=5)
        notebook.add(grants, text="Units with Promotion")
        notebook.add(level_up, text="Level-up Prerequisites")
        notebook.add(effects, text="Related Effects")
        self.add_grant = ttk.Button(grants, text="Add unit…", command=self.add_promotion_grant)
        self.add_grant.pack(anchor="w", pady=(0, 4))
        self.grants = ReferencePanel(grants, "Unit", "Granted", widths=(215, 125),
                                     height=4, horizontal=True, style="Portrait.Treeview",
                                     on_open=self.editor.open_unit)
        self.grants.pack(fill="both", expand=True)
        prerequisite_bar = ttk.Frame(level_up)
        prerequisite_bar.pack(fill="x", pady=(0, 4))
        self.add_prerequisite = ttk.Button(prerequisite_bar, text="Add prerequisite…",
                                           command=self.add_promotion_prerequisite)
        self.add_prerequisite.pack(side="right")
        self.level_up_status = ttk.Label(prerequisite_bar)
        self.level_up_status.pack(side="left", fill="x", expand=True)
        self.prerequisites = add_table(level_up, {}, "Qualifying promotion", height=3,
                                       style="Portrait.Treeview")
        self.add_effect = ttk.Button(effects, text="Add effect…", command=self.add_promotion_effect)
        self.add_effect.pack(anchor="w", pady=(0, 4))
        self.effects = ReferencePanel(
            effects, "Table / Field", "Value", widths=(250, 155), height=7, horizontal=True,
            on_open=lambda entry: self.edit_value(*entry))
        self.effects.pack(fill="both", expand=True)

    def add_promotion_grant(self):
        self.add_promotion_link("Add unit grant", {"Starting": FREE_PROMOTIONS, "Era grant": ERA_PROMOTIONS})

    def add_promotion_prerequisite(self):
        self.add_promotion_link("Add prerequisite", {"Promotion prerequisite": PREREQUISITES})

    def add_promotion_effect(self):
        effects = {re.sub(r"(?<=[a-z])(?=[A-Z])", " ", table.removeprefix("UnitPromotions_")): table
                   for table in sorted(self.related_definitions) if table != PREREQUISITES}
        self.add_promotion_link("Add effect", effects)

    def add_promotion_link(self, title, tables):
        tables = {name: table for name, table in tables.items() if table in self.mod.tables}
        if not self.record or not tables:
            return
        dialog = PromotionLinkDialog(self.editor.window, self.mod, self.editor.assets,
                                     self.record.field("Type"), tables, title, self.editor.icon)
        if dialog.result is not None:
            table, values = dialog.result
            self.mod.add_row(table, **values)
            self.editor.changed(f"Added {title.removeprefix('Add ')}")

    def reload(self):
        key = self.record.field("Type") if self.record else None
        self.rows = {row.field("Type"): row for row in self.mod.rows(self.table)}
        self.promotions_by_type = {row.field("Type"): row for row in self.mod.rows("UnitPromotions")}
        self.promotion_names = {key: self.mod.display_name(row)
                                for key, row in self.promotions_by_type.items()}
        if self.is_unit:
            self.strategic_resources = {row.field("Type"): row
                                        for row in self.mod.rows("Resources", ResourceUsage="1")}
            self.resource_choices = {
                self.mod.display_name(row): key for key, row in
                sorted(self.strategic_resources.items(), key=lambda item: self.mod.display_name(item[1]).casefold())
            }
            self.resource_choice.configure(values=tuple(self.resource_choices))
            self.links = defaultdict(list)
            for link in self.mod.rows(FREE_PROMOTIONS):
                self.links[link.field("UnitType")].append(link)
            self.replacements = civilization_replacements(self.mod)
        else:
            self.units_by_type = {row.field("Type"): row for row in self.mod.rows("Units")}
            self.grants_by_promotion = defaultdict(list)
            for table in (FREE_PROMOTIONS, ERA_PROMOTIONS):
                if table in self.mod.tables:
                    for link in self.mod.rows(table):
                        self.grants_by_promotion[link.field("PromotionType")].append(link)
            self.relations = defaultdict(list)
            self.related_definitions = {}
            for table in self.mod.table_names():
                if table.startswith("UnitPromotions_"):
                    self.related_definitions[table] = self.mod.column_definitions(table)
                    for link in self.mod.rows(table):
                        self.relations[link.field("PromotionType")].append(link)
        self.record = self.rows.get(key)
        self.refresh_list()
        self.refresh_details()

    def refresh_list(self):
        selected = self.record.field("Type") if self.record else None
        query = self.search.get().strip().casefold()
        roots = self.tree.get_children()
        if self.is_unit and not self.last_unit_query:
            for key in roots:
                if self.tree.get_children(key):
                    if self.tree.item(key, "open"):
                        self.expanded_units.add(key)
                    else:
                        self.expanded_units.discard(key)
        if self.is_unit:
            self.last_unit_query = query
        self.tree.delete(*roots)
        most_promotions = 0
        entries = {}
        variants = defaultdict(list)
        for key, row in self.rows.items():
            name = self.mod.display_name(row)
            values = ()
            promotions = ""
            kinds = ()
            if self.is_unit:
                if not self.show_civ_units.get() and key in self.replacements:
                    continue
                kinds = self.assigned(key)
                promotions = ", ".join(self.promotion_names.get(kind, kind)
                                       for kind in kinds)
                values = tuple(self.mod.field_with_default(row, field)
                               for field in tuple(UNIT_COLUMNS)[:-1])
            matches = query in " ".join((key, name, *values, promotions)).casefold()
            entries[key] = (name, values, len(kinds), matches)

        ordered = sorted(entries, key=lambda key: entries[key][0].casefold())
        parents = {}
        if self.is_unit:
            for key in ordered:
                parent = self.replacements.get(key)
                if parent in entries:
                    parents[key] = parent
                    variants[parent].append(key)

        for key in ordered:
            if key in parents:
                continue
            name, values, count, matches = entries[key]
            children = [child for child in variants[key] if matches or entries[child][3]]
            if not matches and not children:
                continue
            expanded = self.is_unit and bool(children) and (bool(query) or key in self.expanded_units)
            self.tree.insert("", "end", iid=key, text=name, values=values,
                             image=self.editor.icon(self.rows[key]), open=expanded)
            most_promotions = max(most_promotions, count)
            for child in children:
                child_name, child_values, child_count, _ = entries[child]
                self.tree.insert(key, "end", iid=child, text=child_name, values=child_values,
                                 image=self.editor.icon(self.rows[child]))
                most_promotions = max(most_promotions, child_count)
        if selected and self.tree.exists(selected):
            self.tree.selection_set(selected)
            self.tree.focus(selected)
            self.tree.see(selected)
        else:
            first = next(iter(self.tree.get_children()), None)
            if first:
                self.tree.selection_set(first)
                self.tree.focus(first)
                self.tree.see(first)
        if self.is_unit:
            minimum = max(155, most_promotions * PROMOTION_SLOT + 4)
            self.tree.column("Promotions", minwidth=minimum,
                             width=max(minimum, self.tree.column("Promotions", "width")))
        self.on_select()

    def assigned(self, key):
        return [link.field("PromotionType") for link in self.links.get(key, ())]

    def on_select(self, _event=None):
        selection = self.tree.selection()
        row = self.rows[selection[0]] if selection else None
        if row != self.record:
            if self.picker is not None and self.picker.winfo_exists():
                self.picker.destroy()
            self.record = row
            self.field_search.set("")
            self.refresh_details()
        self.update_buttons()
        if self.is_unit:
            self.queue_promotion_icons()

    def queue_promotion_icons(self, _event=None):
        if self.overlay_job is None:
            self.overlay_job = self.tree.after_idle(self.draw_promotion_icons)

    def draw_promotion_icons(self):
        self.overlay_job = None
        self.hide_tooltip()
        for canvas in self.overlay:
            canvas.destroy()
        self.overlay.clear()
        if not self.tree.winfo_ismapped():
            return
        style = ttk.Style(self.tree)
        normal = style.lookup("Portrait.Treeview", "background") or self.editor.window.cget("background")
        selected = style.lookup("Portrait.Treeview", "background", ("selected",)) or normal
        selection = self.tree.selection()
        viewport = self.tree.winfo_width() - 2
        for key in self.visible_unit_rows():
            box = self.tree.bbox(key, "Promotions")
            kinds = self.assigned(key)
            if not box or not kinds:
                continue
            x, y, width, height = box
            left = max(1, x)
            right = min(viewport, x + width)
            if right <= left:
                continue
            canvas = tk.Canvas(self.tree, highlightthickness=0, borderwidth=0,
                               background=selected if key in selection else normal)
            canvas.place(x=left, y=y, width=right - left, height=height)
            self.overlay.append(canvas)
            canvas.bind("<Button-1>", lambda _, item=key: self.select_unit(item))
            canvas.bind("<MouseWheel>", self.scroll_units)
            canvas.bind("<Shift-MouseWheel>", lambda event: self.scroll_units(event, horizontal=True))
            canvas.bind("<Leave>", lambda _: self.hide_tooltip())
            for index, kind in enumerate(kinds):
                start = x - left + 2 + index * PROMOTION_SLOT
                if start + PROMOTION_SLOT <= 0 or start >= right - left:
                    continue
                row = self.promotions_by_type.get(kind)
                icon = self.editor.icon(row, size=24) if row else ""
                tag = f"promotion-{index}"
                center = start + PROMOTION_SLOT // 2
                if icon:
                    canvas.create_image(center, height // 2, image=icon, tags=tag)
                else:
                    canvas.create_text(center, height // 2, text="?", tags=tag)
                canvas.tag_bind(tag, "<Enter>", lambda event, item=kind: self.show_tooltip(event, item))
                canvas.tag_bind(tag, "<Leave>", lambda _: self.hide_tooltip())

    def visible_unit_rows(self):
        for key in self.tree.get_children():
            yield key
            if self.tree.item(key, "open"):
                yield from self.tree.get_children(key)

    def select_unit(self, key):
        self.tree.focus_set()
        self.tree.focus(key)
        self.tree.selection_set(key)

    def scroll_units(self, event, *, horizontal=False):
        if event.delta:
            steps = max(1, abs(event.delta) // 120)
            scroll = self.tree.xview_scroll if horizontal else self.tree.yview_scroll
            scroll(-steps if event.delta > 0 else steps, "units")
        return "break"

    def show_tooltip(self, event, key):
        row = self.promotions_by_type.get(key)
        help_text = (self.mod.resolve_hover_description(row) or "") if row else ""
        text = self.promotion_names.get(key, key)
        if help_text:
            text += "\n" + text_for_tk(help_text)
        self.tooltip.show(text, event.x_root + 14, event.y_root + 16)

    def hide_tooltip(self):
        self.tooltip.hide()

    def refresh_details(self):
        row = self.record
        self.name.set_row(row, fallback=self.mod.display_name(row) if row else "Select a record from the list.")
        self.record_type.configure(text=row.field("Type") if row else "")
        self.portrait.set_row(row)
        self.help.set_row(row, fallback="No help text" if row else "")
        self.refresh_fields()
        if self.is_unit:
            self.promotions.delete(*self.promotions.get_children())
            self.resource_costs.clear()
            if row:
                for requirement in self.unit_resource_rows():
                    kind = requirement.field("ResourceType")
                    resource = self.strategic_resources.get(kind)
                    if resource:
                        self.resource_costs.add(self.mod.display_name(resource),
                                                self.mod.field_with_default(requirement, "Cost"),
                                                image=self.editor.icon(resource), target=kind)
                for index, key in enumerate(self.assigned(row.field("Type"))):
                    promotion = self.promotions_by_type.get(key)
                    self.promotions.insert("", "end", iid=str(index), text=self.promotion_names.get(key, key),
                                           values=(key,), image=self.editor.icon(promotion) if promotion else "")
        else:
            self.refresh_promotion_details(row)
        self.update_buttons()

    def refresh_promotion_details(self, row):
        tree = self.effects.tree
        open_tables = {item for item in tree.get_children() if tree.item(item, "open")}
        self.grants.clear()
        self.prerequisites.delete(*self.prerequisites.get_children())
        self.effects.clear()
        if not row:
            self.level_up_status.configure(text="")
            return

        key = row.field("Type")
        grants = self.grants_by_promotion.get(key, ())
        if not grants:
            self.grants.add("No direct unit grants")
        for grant in grants:
            unit_key = grant.field("UnitType")
            unit = self.units_by_type.get(unit_key)
            era = grant.field("EraType")
            self.grants.add(
                self.mod.display_name(unit) if unit else unit_key,
                era.removeprefix("ERA_").replace("_", " ").title() if era else "Starting",
                image=self.editor.icon(unit) if unit else "", target=unit_key if unit else None)

        relations = self.relations.get(key, ())
        required = [link.field("PrerequisitePromotion") for link in relations
                    if link.table == PREREQUISITES]
        cannot_choose = self.mod.field_with_default(row, "CannotBeChosen").lower() in ("true", "1")
        if cannot_choose:
            requirement = "Unavailable through level-up"
        elif required:
            requirement = "Requires any one of these promotions"
        else:
            requirement = "No prerequisite promotion"
        tech = self.mod.field_with_default(row, "TechPrereq")
        if tech:
            requirement += f"  •  {tech}"
        self.level_up_status.configure(text=requirement)
        for kind in required:
            promotion = self.promotions_by_type.get(kind)
            self.prerequisites.insert("", "end", text=self.promotion_names.get(kind, kind),
                                      image=self.editor.icon(promotion) if promotion else "")

        if not relations:
            self.effects.add("No related promotion records")
        for link in relations:
            group = self.effects.group(
                link.table, link.table.removeprefix("UnitPromotions_"),
                expanded=link.table in open_tables or link.table != PREREQUISITES)
            fields = [(field, value) for field, value in self.mod.non_default_fields(link)
                      if field != "PromotionType"]
            summary = next((value for _, value in fields), "Record")
            item = self.effects.add(summary, parent=group, expanded=True)
            definitions = self.related_definitions[link.table]
            columns = dict.fromkeys((*definitions, *(field for field, _ in fields)))
            for field in columns:
                if field != "PromotionType":
                    self.effects.add(
                        field, self.mod.field_with_default(link, field), parent=item,
                        target=(link, field, definitions.get(field, {})))

    def refresh_fields(self):
        selected = self.fields.selection()
        self.fields.delete(*self.fields.get_children())
        row = self.record
        if row:
            explicit = set(row.element.attrib)
            explicit.update(child.tag for child in row.element if isinstance(child.tag, str))
            fields = PRIMARY_FIELDS[self.table] + ("IconAtlas", "PortraitIndex")
            others = explicit | (self.definitions.keys() if self.show_all.get() else set())
            query = self.field_search.get().strip().casefold()
            for field in dict.fromkeys((*fields, *sorted(others))):
                value = row.field(field)
                display = value
                if field in LOCALIZED_FIELDS:
                    localized = self.mod.localized_field(row, field)
                    if localized:
                        display = " ".join(text_for_tk(localized).split())
                default = self.definitions.get(field, {}).get("default", "")
                if query in f"{field} {value} {display}".casefold():
                    self.fields.insert("", "end", iid=field, text=field,
                                       values=(display, default if default.upper() != "NULL" else ""))
        if selected and self.fields.exists(selected[0]):
            self.fields.selection_set(selected)
            self.fields.focus(selected[0])
        self.update_buttons()

    def update_buttons(self):
        self.icon_button.state(["!disabled" if self.record else "disabled"])
        selected = self.fields.selection()
        editable = self.record and selected and selected[0] not in ("ID", "Type")
        self.edit_button.state(["!disabled" if editable else "disabled"])
        if self.is_unit:
            self.resource_choice.configure(state="readonly" if self.record else "disabled")
            self.resource_button.state(["!disabled" if self.record else "disabled"])
            self.add_button.state(["!disabled" if self.record else "disabled"])
            self.remove_button.state(["!disabled" if self.promotions.selection() else "disabled"])
        else:
            state = ["!disabled" if self.record else "disabled"]
            for button in (self.copy_button, self.add_grant, self.add_prerequisite, self.add_effect):
                button.state(state)

    def copy_promotion(self):
        source = self.record
        if not source:
            return
        source_type = source.field("Type")
        base = f"{source_type}_COPY"
        key = base
        suffix = 2
        while key in self.rows:
            key = f"{base}_{suffix}"
            suffix += 1

        created = []
        try:
            copy = self.mod.copy_row(source, overrides={"Type": key})
            created.append(copy)
            for link in self.relations.get(source_type, ()):
                created.append(self.mod.copy_row(link, overrides={"PromotionType": key}))
            name = self.mod.localized_field(source, "Description") or self.mod.display_name(source)
            self.mod.set_localized_field(copy, "Description", f"{name} (Copy)")
        except ValueError as error:
            for row in reversed(created):
                self.mod.remove_row(row)
            messagebox.showerror("Could not copy promotion", str(error), parent=self.editor.window)
            return

        if self.picker is not None and self.picker.winfo_exists():
            self.picker.destroy()
        if self.search.get().strip().casefold() not in f"{key} {self.mod.display_name(copy)}".casefold():
            self.search.set("")
        self.record = copy
        self.field_search.set("")
        self.editor.changed(f"Created {key}")

    def edit_field(self, event=None):
        if event and event.type == tk.EventType.ButtonPress:
            field = self.fields.identify_row(event.y)
        else:
            field = next(iter(self.fields.selection()), "")
        row = self.record
        if not row or not field or field in ("ID", "Type"):
            return
        self.edit_value(row, field, self.definitions.get(field, {}))

    def edit_value(self, row, field, definition):
        if row.table == self.table and field in LOCALIZED_FIELDS:
            self.edit_localized_text(row, field)
            return
        initial = row.field(field)

        def check_prerequisite(value):
            if value == initial:
                return
            if value == row.field("PromotionType") or value not in self.promotions_by_type:
                raise ValueError("Enter the Type of a different promotion.")
            if any(link.element is not row.element
                   for link in self.mod.rows(PREREQUISITES, PromotionType=row.field("PromotionType"),
                                             PrerequisitePromotion=value)):
                raise ValueError("That prerequisite is already listed.")

        value = prompt_field(self.editor.window, field, initial, definition,
                             check=check_prerequisite if row.table == PREREQUISITES else None)
        if value is not None and value != initial:
            apply_fields(self.mod, row, {field: value})
            self.editor.changed(f"Updated {field}")

    def edit_localized_text(self, row, field):
        if edit_textcode(self.editor.window, self.mod, row, field, multiline=field != "Description"):
            self.text_changed(field)

    def text_changed(self, field):
        self.editor.changed(f"Updated {field} text")

    def choose_icon(self):
        if self.picker is not None and self.picker.winfo_exists():
            self.picker.lift()
            return
        row = self.record
        if not row:
            return

        def apply(atlas, index):
            self.mod.set_fields(row, IconAtlas=atlas, PortraitIndex=str(index))
            self.editor.changed("Updated portrait")

        index = row.field("PortraitIndex")
        self.picker = IconPicker(self.panes, self.mod, self.editor.assets, apply,
                                 initial_atlas=row.field("IconAtlas"),
                                 initial_index=int(index) if index.lstrip("-").isdigit() else 0)

    def add_promotion(self):
        if self.record is None:
            return
        key = self.record.field("Type")
        assigned = set(self.assigned(key))
        choices = [row for kind, row in self.promotions_by_type.items() if kind not in assigned]
        row = pick_row(self.editor.window, self.mod, self.editor.assets, "UnitPromotions",
                       title="Add promotion", rows=choices, image_for_row=self.editor.icon)
        if row is None:
            return
        self.mod.add_row(FREE_PROMOTIONS, UnitType=key, PromotionType=row.field("Type"))
        self.editor.changed("Added starting promotion")

    def remove_promotion(self):
        index = next(iter(self.promotions.selection()), None)
        if index is not None:
            link = self.links[self.record.field("Type")][int(index)]
            self.mod.remove_row(link)
            self.editor.changed("Removed starting promotion")


class UnitPromotionEditor:
    def __init__(self, window, mod, assets):
        self.window, self.mod, self.assets = window, mod, assets
        self.session = XmlEditorSession(window, mod)
        # Treeview items keep Tk image names, so keep their images alive for the window.
        self.portraits = Portraits(window, mod, assets, cache_size=None)
        self.status = tk.StringVar(value="Select a record to view or edit its fields.")
        window.title(TITLE)
        window.geometry("1320x820")
        window.minsize(900, 600)
        ttk.Style(window).configure("Portrait.Treeview", rowheight=36)
        toolbar = ttk.Frame(window, padding=(8, 6))
        toolbar.pack(fill="x")
        ttk.Button(toolbar, text="Save XML", command=self.save).pack(side="left")
        ttk.Button(toolbar, text="Discard changes", command=self.discard).pack(side="left", padx=6)
        ttk.Label(window, textvariable=self.status, padding=(8, 4)).pack(side="bottom", fill="x")
        self.notebook = ttk.Notebook(window)
        self.notebook.pack(fill="both", expand=True, padx=8)
        self.tabs = []
        for table, label in (("Units", "Units"), ("UnitPromotions", "Promotions")):
            page = ttk.Frame(self.notebook)
            self.notebook.add(page, text=label)
            self.tabs.append(RecordTab(self, page, table))
        self.reload()
        window.bind("<Control-s>", lambda _: self.save())
        window.protocol("WM_DELETE_WINDOW", self.close)

    def icon(self, row, *, size=ICON_SIZE):
        return self.portraits.cached_for_row(
            row, size, sizes=ICON_SIZES, use_defaults=True, upscale=False) or ""

    def reload(self):
        self.portraits.cached_for_row.cache_clear()
        for tab in self.tabs:
            tab.reload()

    def open_unit(self, key):
        units = self.tabs[0]
        if not units.tree.exists(key):
            units.show_civ_units.set(True)
            units.search.set("")
        if units.tree.exists(key):
            self.notebook.select(0)
            units.select_unit(key)
            units.tree.see(key)

    def changed(self, action):
        self.window.title(f"{TITLE} *")
        self.status.set(f"{action}. Save XML to write the changes to disk.")
        self.reload()

    def save(self):
        def saved():
            self.window.title(TITLE)
            self.status.set("Source XML saved.")

        return self.session.save(saved=saved)

    def discard(self):
        def before():
            for tab in self.tabs:
                if tab.picker is not None and tab.picker.winfo_exists():
                    tab.picker.destroy()

        def restored():
            self.reload()
            self.window.title(TITLE)
            self.status.set("Edits discarded.")

        self.session.discard(prompt="Restore the last saved unit and promotion data?",
                             before=before, restored=restored)

    def close(self):
        self.session.close(self.save)


def main():
    window = tk.Tk()
    try:
        UnitPromotionEditor(window, ModXml(), IconAssets.from_launcher())
    except (OSError, KeyError, ValueError, ParseError) as error:
        messagebox.showerror("Could not open the editor", str(error), parent=window)
        window.destroy()
        return
    window.mainloop()


if __name__ == "__main__":
    main()
