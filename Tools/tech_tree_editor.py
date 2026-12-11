"""Edit NovaMod's technology tree. Run with python Tools/tech_tree_editor.py."""

from collections import Counter
import re
import tkinter as tk
from tkinter import messagebox, ttk
from xml.etree.ElementTree import ParseError

from mod_util.editor_fields import apply_fields, field_control, text_for_tk, validate_field
from mod_util.editor_session import XmlEditorSession
from mod_util.editor_widgets import DetailSplit, ReferencePanel, Tooltip
from mod_util.mod_art import IconAssets
from mod_util.mod_xml import ModXml
from mod_util.icon_picker import IconPicker
from mod_util.textcode_widgets import TextcodeLabel
from mod_util.tk_portraits import Portraits


LINKS = {"Required": "Technology_PrereqTechs", "Alternative": "Technology_ORPrereqTechs"}
CELL_W, CELL_H = 438, 112
CARD_W, CARD_H = 366, 84
ZOOM_STEP = 0.15
PAGE_SIZE = 6
YIELD_TABLES = {"Improvement_TechYieldChanges": "",
                "Improvement_TechFreshWaterYieldChanges": " (fresh water)",
                "Improvement_TechNoFreshWaterYieldChanges": " (no fresh water)"}
UNLOCKS = {"Units": "PrereqTech", "Buildings": "PrereqTech", "Builds": "PrereqTech",
           "Resources": "TechReveal", "Projects": "TechPrereq", "Processes": "TechPrereq",
           "UnitPromotions": "TechPrereq", **dict.fromkeys(YIELD_TABLES, "TechType")}
TECH_FIELDS = {"Type": "TECH_", "Description": "", "Cost": "0", "GridX": "0", "GridY": "0",
               "IconAtlas": "TECH_ATLAS_1", "PortraitIndex": "0"}
TECH_EFFECT_AMOUNTS = {
    "InternationalTradeRoutesChange": "{:+d} trade route capacity",
    "EmbarkedMoveChange": "{:+d} embarked movement",
    "EmbarkedSightChange": "{:+d} embarked sight",
    "PolicyDiscountPercent": "{:d}% policy discount",
    "InfluenceSpreadModifier": "{:+d}% influence spread",
    "AdditionalDelegates": "{:+d} World Congress delegates",
    "ExtraVotesPerDiplomat": "{:+d} votes per diplomat",
}
TECH_EFFECT_FLAGS = {
    "AllowsEmbarking": "Allows embarkation",
    "EmbarkedAllWaterPassage": "Allows embarked units to cross ocean",
    "BridgeBuilding": "Enables bridge building",
    "AllowEmbassyTradingAllowed": "Enables embassy trading",
    "OpenBordersTradingAllowed": "Enables open borders trading",
    "DefensivePactTradingAllowed": "Enables defensive pacts",
    "AllowsWorldCongress": "Enables the World Congress",
    "TriggersArchaeologicalSites": "Triggers archaeological sites",
    "MapVisible": "Reveals the map",
    "Repeat": "Repeatable research",
    "Trade": "Technology trading flag enabled",
    "GoodyTech": "Eligible as a goody-hut reward",
    "DisableTechSteal": "Cannot be stolen",
}
MARGIN = 22
TREE_TOP = 58
ERA_STARTS = ((0, "ERA_ANCIENT"), (3, "ERA_CLASSICAL"), (5, "ERA_MEDIEVAL"),
              (7, "ERA_RENAISSANCE"), (9, "ERA_INDUSTRIAL"), (11, "ERA_MODERN"),
              (13, "ERA_POSTMODERN"), (15, "ERA_FUTURE"))


def era_at(column):
    return next(era for start, era in reversed(ERA_STARTS) if column >= start)


def tech_effects(mod, row):
    effects = []
    for column, label in TECH_EFFECT_AMOUNTS.items():
        amount = int(mod.field_with_default(row, column) or 0)
        if amount:
            effects.append(label.format(amount))
    for column, label in TECH_EFFECT_FLAGS.items():
        if mod.field_with_default(row, column).lower() in ("true", "1"):
            effects.append(label)
    return effects


def prerequisite_graph(mod):
    graph = {}
    for table in LINKS.values():
        for row in mod.rows(table):
            graph.setdefault(row.field("TechType"), set()).add(row.field("PrereqTech"))
    return graph


def prerequisite_cost(mod, techs, key):
    graph = prerequisite_graph(mod)
    pending = list(graph.get(key, ()))
    seen = {key}
    total = 0
    while pending:
        parent = pending.pop()
        if parent in seen or parent not in techs:
            continue
        seen.add(parent)
        total += int(mod.field_with_default(techs[parent], "Cost"))
        pending.extend(graph.get(parent, ()))
    return total


class TechTreeEditor:
    def __init__(self, window, mod, assets):
        self.window, self.mod, self.assets = window, mod, assets
        self.session = XmlEditorSession(window, mod)
        self.portraits = Portraits.for_widget(window, mod, assets)
        self.saved_mod = None
        self.saved_file_state = None
        self.draft_path = mod.source.parent / ".mod-drafts" / "tech-tree.json"
        self.draft_current = False
        self.show_saved = tk.BooleanVar(window, False)
        self.edit_buttons = []
        self.key = tk.StringVar(window)
        self.picking_prereq = False
        self.target = tk.StringVar(window)
        self.status = tk.StringVar(window, "Drag a card to move a technology. Drag an unlock icon onto another card to reassign it.")
        self.drag = None
        self.unlock_drag = None
        self.pages = {}
        self.saved_positions = {}
        self.show_civ = tk.BooleanVar(window, False)
        self.show_yields = tk.BooleanVar(window, True)
        self.civ_specific = {}
        self.zoom = 1.0 - 2 * ZOOM_STEP
        window.title("NovaMod Tech Tree Editor")
        window.geometry("1250x760")
        window.minsize(850, 580)
        bar = ttk.Frame(window, padding=8)
        bar.pack(fill="x")
        ttk.Label(bar, text="Technology").pack(side="left")
        self.picker = ttk.Combobox(bar, textvariable=self.key, width=32)
        self.picker.pack(side="left", padx=6)
        self.picker.bind("<<ComboboxSelected>>", self.locate)
        self.picker.bind("<Return>", self.locate)
        for label, command in (("New", lambda: self.properties(new=True)), ("Save XML", self.save),
                               ("Save draft", self.save_draft), ("Load draft", self.load_draft),
                               ("Discard", self.discard)):
            button = ttk.Button(bar, text=label, command=command)
            button.pack(side="left", padx=2)
            self.edit_buttons.append(button)
        for label, delta in (("Zoom −", -ZOOM_STEP), ("Zoom +", ZOOM_STEP)):
            ttk.Button(bar, text=label, command=lambda step=delta: self.scale(step)).pack(side="left", padx=2)
        filters = ttk.Frame(window, padding=(8, 0, 8, 5))
        filters.pack(fill="x")
        ttk.Checkbutton(filters, text="Show on-disk XML", variable=self.show_saved,
                        command=self.toggle_view).pack(side="left", padx=4)
        for text, variable in (("Show civ-specific", self.show_civ),
                               ("Show improvement yields", self.show_yields)):
            ttk.Checkbutton(filters, text=text, variable=variable,
                            command=lambda: self.select(self.selected)).pack(side="left", padx=4)
        panes = DetailSplit(window, weights=(4, 1), detail_options={"padding": 10})
        panes.pack(fill="both", expand=True)
        graph, panel = panes.selection, panes.details
        graph.columnconfigure(0, weight=1)
        graph.rowconfigure(0, weight=1)
        self.canvas = tk.Canvas(graph, background="#152733", highlightthickness=0)
        self.unlock_tooltip = Tooltip(self.canvas)
        self.hovered_unlock = None
        self.canvas.grid(sticky="nsew")
        horizontal = ttk.Scrollbar(graph, orient="horizontal", command=self.canvas.xview)
        vertical = ttk.Scrollbar(graph, orient="vertical", command=self.canvas.yview)
        horizontal.grid(row=1, column=0, sticky="ew")
        vertical.grid(row=0, column=1, sticky="ns")
        self.canvas.configure(xscrollcommand=horizontal.set, yscrollcommand=vertical.set)
        self.canvas.bind("<ButtonPress-1>", self.press)
        self.canvas.bind("<B1-Motion>", self.motion)
        self.canvas.bind("<ButtonRelease-1>", self.release)
        self.canvas.bind("<Motion>", self.describe_unlock)
        self.canvas.bind("<Leave>", self.hide_unlock_tooltip)
        self.canvas.bind("<MouseWheel>", lambda e: self.canvas.yview_scroll(-int(e.delta / 120), "units"))
        self.canvas.bind("<Shift-MouseWheel>", lambda e: self.canvas.xview_scroll(-int(e.delta / 120), "units"))
        for event in ("<MouseWheel>", "<Shift-MouseWheel>"):
            self.canvas.bind(event, self.hide_unlock_tooltip, add=True)

        self.name = TextcodeLabel(panel, mod, "Description", title="Technology name",
                                  font="TkHeadingFont", on_change=self.rename)
        self.name.pack(fill="x")
        self.title = ttk.Label(panel, compound="left", wraplength=310)
        self.title.pack(anchor="w", pady=5)
        self.effects = ttk.LabelFrame(panel, text="Tech effects", padding=(6, 3))
        self.effect_text = ttk.Label(self.effects, wraplength=290, justify="left")
        self.effect_text.pack(fill="x")
        actions = ttk.Frame(panel)
        actions.pack(fill="x")
        self.actions = actions
        for label, command in (("Edit technology", self.properties), ("Delete", self.delete)):
            button = ttk.Button(actions, text=label, command=command)
            button.pack(side="left", padx=(0, 4))
            self.edit_buttons.append(button)
        ttk.Label(panel, text="Prerequisites").pack(anchor="w", pady=(14, 2))
        self.parents = tk.Listbox(panel, height=5, exportselection=False)
        self.parents.pack(fill="x")
        linkbar = ttk.Frame(panel)
        linkbar.pack(fill="x")
        self.pick_button = ttk.Button(linkbar, text="Add prerequisite", command=self.toggle_prerequisite)
        self.pick_button.pack(side="left")
        remove = ttk.Button(linkbar, text="Remove", command=self.remove_link)
        remove.pack(side="left")
        self.edit_buttons.extend((self.pick_button, remove))
        self.reference_heading = tk.StringVar(window)
        ttk.Label(panel, textvariable=self.reference_heading).pack(anchor="w", pady=(14, 2))
        self.refs = ReferencePanel(panel, "Reference / field", "Row / value",
                                   widths=(165, 155), height=7)
        self.refs.pack(fill="both", expand=True)
        ttk.Label(panel, text="Move selected reference to").pack(anchor="w", pady=(6, 0))
        self.target_picker = ttk.Combobox(panel, textvariable=self.target, state="readonly")
        self.target_picker.pack(fill="x")
        move_reference = ttk.Button(panel, text="Move reference", command=self.move_ref)
        move_reference.pack(anchor="e", pady=3)
        self.edit_buttons.extend((self.target_picker, move_reference))
        ttk.Label(window, textvariable=self.status, padding=5).pack(fill="x")
        self.selected = ""
        self.reload()
        window.protocol("WM_DELETE_WINDOW", self.close)
        window.bind("<Control-s>", lambda _: self.save())
        window.bind("<Escape>", lambda _: self.toggle_prerequisite() if self.picking_prereq else None)

    def toggle_view(self):
        if self.show_saved.get():
            try:
                source = self.session.mod.source
                file_state = {}
                for path in source.rglob("*.xml"):
                    info = path.stat()
                    file_state[path] = (info.st_mtime_ns, info.st_size)
                if self.saved_mod is None or file_state != self.saved_file_state:
                    self.saved_mod = ModXml(source)
                    self.saved_file_state = file_state
                self.mod = self.saved_mod
            except (OSError, ValueError, ParseError) as error:
                self.show_saved.set(False)
                messagebox.showerror("Could not read on-disk XML", str(error), parent=self.window)
                return
        else:
            self.mod = self.session.mod
        self.portraits.mod = self.mod
        self.drag = self.unlock_drag = None
        if self.picking_prereq:
            self.toggle_prerequisite()
        self.canvas.configure(cursor="")
        self.name.mod = self.mod
        state = "disabled" if self.show_saved.get() else "!disabled"
        for button in self.edit_buttons:
            button.state([state])
        self.reload(refresh_portraits=False)
        self.status.set("Viewing on-disk XML (read-only)." if self.show_saved.get()
                        else "Viewing the working tree.")

    def reload(self, *, refresh_portraits=True):
        for table, classes, overrides, kind in (
            ("Units", "UnitClasses", "Civilization_UnitClassOverrides", "Unit"),
            ("Buildings", "BuildingClasses", "Civilization_BuildingClassOverrides", "Building"),
        ):
            defaults = {row.field("Type"): row.field("Default" + kind)
                        for row in self.mod.rows(classes)} if classes in self.mod.tables else {}
            class_column = "Class" if table == "Units" else "BuildingClass"
            replacements = set()
            # Some legacy replacements (e.g. the Zero) have no active civ override.
            if table in self.mod.tables:
                for row in self.mod.rows(table):
                    default = defaults.get(row.field(class_column))
                    if default and row.field("Type") != default:
                        replacements.add(row.field("Type"))
            if overrides in self.mod.tables:
                for row in self.mod.rows(overrides):
                    replacement = row.field(kind + "Type")
                    if replacement and replacement != defaults.get(row.field(kind + "ClassType")):
                        replacements.add(replacement)
            self.civ_specific[table] = replacements
        self.era_names = {r.field("Type"): self.mod.display_name(r) for r in self.mod.rows("Eras")}
        if refresh_portraits:
            self.portraits.cached_for_row.cache_clear()
        self.improvements = {r.field("Type"): r for r in self.mod.rows("Improvements")} if "Improvements" in self.mod.tables else {}
        self.unique_improvements = {key for key, row in self.improvements.items()
                                    if row.field("CivilizationType") or row.field("SpecificCivRequired").lower() in ("true", "1")}
        self.techs = {r.field("Type"): r for r in self.mod.rows("Technologies")}
        self.names = {k: self.mod.display_name(r) for k, r in self.techs.items()}
        if not self.show_saved.get():
            for key in self.techs:
                self.saved_positions.setdefault(key, self.position(key))
        keys = sorted(self.techs, key=self.names.__getitem__)
        self.picker.configure(values=keys)
        self.select(self.selected if self.selected in self.techs else next(iter(self.techs), ""))

    def position(self, key):
        row = self.techs[key]
        return int(self.mod.field_with_default(row, "GridX")), int(self.mod.field_with_default(row, "GridY"))

    def tier_cost(self, tier, *, exclude=None):
        counts = Counter(int(self.mod.field_with_default(row, "Cost"))
                         for key, row in self.techs.items()
                         if key != exclude and self.position(key)[0] == tier)
        return min(counts, key=lambda cost: (-counts[cost], cost), default=None)

    def rename(self, _column):
        key = self.selected
        self.reload()
        self.changed(f"Updated the English name for {key}")

    def card_image(self, row, pixels, is_tech):
        sizes = (64, 45, 80) if is_tech else (32, 45, 64, 80)
        return self.portraits.cached_for_row(row, pixels, sizes=sizes)

    def select(self, key):
        if self.picking_prereq:
            self.toggle_prerequisite()
        self.selected = key
        self.key.set(key)
        self.parents.delete(0, "end")
        self.refs.clear()
        self.links = []
        self.references = []
        choices = sorted(self.techs.keys() - {key})
        self.target_picker.configure(values=choices)
        self.target.set("")
        self.reference_heading.set("References and unlocks (0)")
        self.draw()
        self.name.set_row(self.techs.get(key), fallback=self.names.get(key, "No technology selected"))
        if self.show_saved.get():
            self.name.edit_button.state(["disabled"])
        row = self.techs.get(key)
        effects = tech_effects(self.mod, row) if row is not None else []
        if effects:
            self.effect_text.configure(text="\n".join(effects))
            self.effects.pack(fill="x", before=self.actions, pady=(0, 5))
        else:
            self.effects.pack_forget()
        if not key:
            self.title.configure(text="", image="")
            self.title_image = None
            return
        self.title_image = self.portraits.for_row(
            row, 64, sizes=(45, 80),
            on_error=lambda error: self.status.set(f"Portrait unavailable: {error}"))
        summary = (f"{row.field('Era')}  ·  Cost {self.mod.field_with_default(row, 'Cost')}\n"
                   f"All prerequisite costs: {prerequisite_cost(self.mod, self.techs, key):,}")
        self.title.configure(text=summary, image=self.title_image or "")
        for kind, table in LINKS.items():
            for link in self.mod.rows(table, TechType=key):
                self.links.append(link)
                self.parents.insert("end", f"{kind}: {self.names.get(link.field('PrereqTech'), link.field('PrereqTech'))}")
        for ref in self.mod.find_all_references(key):
            if ref.table in LINKS.values() or (ref.table, ref.column) == ("Technologies", "Type"):
                continue
            self.references.append(ref)
            if not self.visible_row(ref.row):
                continue
            label = (self.mod.display_name(ref.row) or ref.row.field("Tag") or ", ".join(
                c.text.strip() for c in ref.row.element if isinstance(c.tag, str) and c.tag != ref.column and c.text))
            item = self.refs.add(f"{ref.table}.{ref.column}", label, target=ref)
            for name, value in self.mod.non_default_fields(ref.row):
                self.refs.add(name, value, parent=item)
        visible = len(self.refs.tree.get_children())
        total = len(self.references)
        count = str(total) if visible == total else f"{visible} of {total}"
        self.reference_heading.set(f"References and unlocks ({count})")

    def visible_row(self, row):
        if row.table in YIELD_TABLES and not self.show_yields.get():
            return False
        return self.show_civ.get() or not (
            row.field("Type") in self.civ_specific.get(row.table, ())
            or row.field("CivilizationType") or row.field("SpecificCivRequired").lower() in ("true", "1")
            or row.field("ImprovementType") in self.unique_improvements
        )

    def draw(self):
        self.hide_unlock_tooltip()
        c, z = self.canvas, self.zoom
        c.delete("all")
        self.card_images = []
        self.icon_items = {}
        unlocks = {key: {} for key in self.techs}
        for table, column in UNLOCKS.items():
            if table in YIELD_TABLES and not self.show_yields.get():
                continue
            if table in self.mod.tables:
                for row in self.mod.rows(table):
                    if not self.visible_row(row):
                        continue
                    host = row.field(column)
                    if host in unlocks:
                        name = self.mod.display_name(row)
                        portrait = row.field("PortraitIndex") or row.field("IconIndex")
                        identity = (table, name or row.field("Type"), row.field("IconAtlas"), portrait)
                        if table in YIELD_TABLES:
                            identity = (table, row.field("ImprovementType"), row.field("YieldType"), row.field("Yield"))
                        unlocks[host].setdefault(identity, []).append(row)
        positions = {}
        for key in self.techs:
            x, y = self.position(key)
            positions[key] = ((MARGIN + x * CELL_W) * z, (TREE_TOP + y * CELL_H) * z)
        bottom = max((y for _, y in positions.values()), default=0) + CELL_H*z
        for start, era in ERA_STARTS:
            left = start * CELL_W * z
            c.create_line(left+2*z, 0, left+2*z, bottom, fill="#647b83", dash=(5, 4))
            c.create_text(left+MARGIN*z, 22*z, anchor="w", text=self.era_names.get(era, era[4:].title()),
                          fill="#e7c68e", font=("TkDefaultFont", max(9, round(15*z)), "bold"))
        for kind, table in LINKS.items():
            for row in self.mod.rows(table):
                start, end = row.field("PrereqTech"), row.field("TechType")
                if start not in positions or end not in positions:
                    continue
                x, y = positions[start]
                u, v = positions[end]
                gap = (CELL_W-CARD_W)*z/2
                if x < u:
                    x += CARD_W*z
                    bend = u-gap
                else:
                    if x == u:
                        x += CARD_W*z
                    u += CARD_W*z
                    bend = u+gap
                y += CARD_H*z/2
                v += CARD_H*z/2
                radius = min(30*z, abs(bend-x), abs(u-bend), abs(v-y)/2)
                enter = radius if bend > x else -radius
                leave = radius if u > bend else -radius
                dy = radius if v >= y else -radius
                c.create_line([(x, y), (bend-enter, y), (bend-enter, y), (bend, y),
                               (bend, y+dy), (bend, y+dy), (bend, v-dy), (bend, v-dy),
                               (bend, v), (bend+leave, v), (bend+leave, v), (u, v)],
                              arrow="last", smooth=True, width=2*z,
                              fill="#f3c477" if self.selected in (start, end) else "#8296a0",
                              dash=(4, 3) if kind == "Alternative" else ())
        for key, (x, y) in positions.items():
            tags = ("card", key)
            active = key == self.selected
            moved = not self.show_saved.get() and self.position(key) != self.saved_positions[key]
            fill = "#284c55" if active else "#223943"
            if moved:
                fill = "#51465e" if active else "#40394e"
            c.create_rectangle(x, y, x+CARD_W*z, y+CARD_H*z, fill=fill,
                               outline="#f2c27b" if active else "#889992", width=2 if active else 1, tags=tags)
            art = self.card_image(self.techs[key], round(80*z), True)
            if art:
                self.card_images.append(art)
                c.create_image(x+42*z, y+CARD_H*z/2, image=art, tags=tags)
            c.create_text(x+85*z, y+15*z, anchor="w", text=self.names[key], width=175*z,
                          font=("TkDefaultFont", max(7, round(10*z)), "bold"), fill="#f5edda", tags=tags)
            c.create_text(x+(CARD_W-7)*z, y+8*z, anchor="ne",
                          text=self.mod.field_with_default(self.techs[key], "Cost"),
                          font=("TkDefaultFont", max(7, round(9*z))), fill="#f4cb84", tags=(*tags, "cost"))
            items = list(unlocks[key].values())
            pages = max(1, (len(items)+PAGE_SIZE-1)//PAGE_SIZE)
            page = self.pages.get(key, 0) % pages
            for i, rows in enumerate(items[page*PAGE_SIZE:(page+1)*PAGE_SIZE]):
                row = rows[0]
                ix, iy = x+(109+46*i)*z, y+53*z
                code = f"unlock{len(self.icon_items)}"
                self.icon_items[code] = (key, rows)
                icon_tags = (*tags, "unlock", code)
                is_yield = row.table in YIELD_TABLES
                art_row = self.improvements.get(row.field("ImprovementType")) if is_yield else row
                icon = self.card_image(art_row, round(46*z), False) if art_row else None
                if icon:
                    self.card_images.append(icon)
                    c.create_image(ix, iy, image=icon, tags=icon_tags)
                else:
                    c.create_text(ix, iy, text=self.unlock_name(row)[:2], fill="white", tags=icon_tags)
                if is_yield:
                    c.create_rectangle(ix-16*z, iy+3*z, ix+16*z, iy+16*z, fill="#345638", outline="", tags=icon_tags)
                    c.create_text(ix, iy+10*z, text=f"{int(row.field('Yield')):+d}",
                                  font=("TkDefaultFont", max(6, round(8*z))), fill="white", tags=icon_tags)
            if pages > 1:
                c.create_text(x+277*z, y+15*z, text=f"{page+1}/{pages}", fill="#f4cb84",
                              font=("TkDefaultFont", max(7,round(8*z))), tags=(*tags,"page"))
        bounds = c.bbox("all") or (0, 0, 0, 0)
        width = bounds[2]+CELL_W*z
        height = bounds[3]+CELL_H*z
        c.configure(scrollregion=(0, 0, width, height))

    def locate(self, _=None):
        term = self.key.get().strip().casefold()
        matches = [k for k in self.techs if term in (k.casefold(), self.names[k].casefold())]
        if not matches and term:
            matches = [k for k in self.techs if term in k.casefold() or term in self.names[k].casefold()]
        if not matches:
            self.status.set("No matching technology.")
            return
        key = matches[0]
        self.select(key)
        self.scroll_to(key)

    def scroll_to(self, key):
        x, y = self.position(key)
        _, _, w, h = map(float, self.canvas.cget("scrollregion").split())
        self.canvas.xview_moveto(max(0, (x*CELL_W*self.zoom - 30)/w))
        self.canvas.yview_moveto(max(0, (y*CELL_H*self.zoom - 30)/h))

    def scale(self, delta):
        zoom = min(1.6, max(0.45, round(self.zoom + delta, 2)))
        if zoom != self.zoom:
            self.zoom = zoom
            self.draw()

    def press(self, event):
        self.hide_unlock_tooltip()
        tags = self.canvas.gettags("current")
        if "card" in tags:
            key = tags[tags.index("card")+1]
            if self.picking_prereq:
                self.toggle_prerequisite()
                self.add_link(key)
                return
            if "page" in tags:
                self.pages[key] = self.pages.get(key, 0)+1
                self.draw()
                return
            if self.show_saved.get():
                self.select(key)
                return
            if "unlock" in tags:
                code = tags[tags.index("unlock")+1]
                self.unlock_drag = self.icon_items[code]
                rows = self.unlock_drag[1]
                self.status.set(f"Moving {self.unlock_name(rows[0])} ({len(rows)} selected unlock rows).")
                self.canvas.configure(cursor="hand2")
                return
            self.select(key)
            self.drag = (key, self.canvas.canvasx(event.x), self.canvas.canvasy(event.y))

    def unlock_name(self, row):
        if row.table in YIELD_TABLES:
            key = row.field("ImprovementType")
            name = self.mod.display_name(self.improvements[key]) if key in self.improvements else key
            yield_name = row.field("YieldType").removeprefix("YIELD_").replace("_", " ").title()
            return f"{name}: {int(row.field('Yield')):+d} {yield_name}{YIELD_TABLES[row.table]}"
        return self.mod.display_name(row)

    def hide_unlock_tooltip(self, _event=None):
        self.hovered_unlock = None
        self.unlock_tooltip.hide()

    def describe_unlock(self, event):
        tags = self.canvas.gettags("current")
        if "unlock" not in tags or self.unlock_drag or self.drag or self.picking_prereq:
            self.hide_unlock_tooltip()
            return
        code = tags[tags.index("unlock")+1]
        if code == self.hovered_unlock:
            return
        self.hovered_unlock = code
        _, rows = self.icon_items[code]
        row = rows[0]
        name = self.unlock_name(row)
        identifiers = ", ".join(item.field("Type") for item in rows if item.field("Type"))
        hint = None if self.show_saved.get() else "Drag to move."
        self.status.set(" · ".join(filter(None, (name, identifiers, hint))))
        help_text = text_for_tk(self.mod.resolve_hover_description(row) or "")
        if row.table == "Builds" and help_text == name:
            help_text = ""
        self.unlock_tooltip.show("\n".join(filter(None, (name or row.table, help_text))),
                                 event.x_root + 16, event.y_root + 20)

    def motion(self, event):
        if self.unlock_drag:
            c = self.canvas
            for pos, limit, scroll in ((event.x,c.winfo_width(),c.xview_scroll),
                                       (event.y,c.winfo_height(),c.yview_scroll)):
                if pos < 18 or pos > limit-18:
                    scroll(-1 if pos < 18 else 1, "units")
            c.delete("draglabel")
            c.create_text(c.canvasx(event.x)+10,c.canvasy(event.y)-14, anchor="sw",
                          text=self.unlock_name(self.unlock_drag[1][0]), fill="#ffe59e", tags="draglabel")
            return
        if self.drag:
            key, x, y = self.drag
            nx, ny = self.canvas.canvasx(event.x), self.canvas.canvasy(event.y)
            left, top, *_ = self.canvas.coords(self.canvas.find_withtag(key)[0])
            gx, gy = self.position(key)
            self.canvas.move(key, (MARGIN+gx*CELL_W)*self.zoom+nx-x-left,
                             (TREE_TOP+gy*CELL_H)*self.zoom+ny-y-top)

    def release(self, event):
        if self.unlock_drag:
            source, rows = self.unlock_drag
            self.unlock_drag = None
            c = self.canvas
            c.configure(cursor="")
            c.delete("draglabel")
            x, y = c.canvasx(event.x), c.canvasy(event.y)
            for item in reversed(c.find_overlapping(x,y,x,y)):
                tags = c.gettags(item)
                if "card" in tags:
                    target = tags[tags.index("card")+1]
                    if target != source:
                        for row in rows:
                            self.mod.set_fields(row, **{UNLOCKS[row.table]: target})
                        self.select(target)
                        self.changed(f"Moved {self.unlock_name(rows[0])} to {self.names[target]}")
                        return
                    break
            self.status.set("Unlock stayed on its original technology.")
            return
        if not self.drag:
            return
        key, x, y = self.drag
        self.drag = None
        gx, gy = self.position(key)
        gx += round((self.canvas.canvasx(event.x)-x)/(CELL_W*self.zoom))
        gy += round((self.canvas.canvasy(event.y)-y)/(CELL_H*self.zoom))
        if (gx, gy) != self.position(key):
            if self.free_cell(key, gx, gy):
                removed = self.move_tech(key, gx, gy)
                self.select(key)
                self.changed(f"Moved {self.names[key]} · {removed} prerequisites removed")
                return
            else:
                self.status.set("Choose an empty grid cell with nonnegative coordinates.")
        self.draw()

    def free_cell(self, key, x, y):
        return min(x, y) >= 0 and all(self.position(k) != (x, y) for k in self.techs if k != key)

    def move_tech(self, key, x, y):
        fields = {"GridX": str(x), "GridY": str(y), "Era": era_at(x)}
        if x != self.position(key)[0]:
            cost = self.tier_cost(x, exclude=key)
            if cost is not None:
                fields["Cost"] = str(cost)
        self.mod.set_fields(self.techs[key], **fields)
        removed = 0
        for table in LINKS.values():
            for link in list(self.mod.rows(table)):
                parent, child = link.field("PrereqTech"), link.field("TechType")
                if key in (parent, child) and self.position(parent)[0] >= self.position(child)[0]:
                    self.mod.remove_row(link)
                    removed += 1
        return removed

    def changed(self, action):
        self.draft_current = False
        self.window.title("NovaMod Tech Tree Editor *")
        self.status.set(f"{action}. Changes are in memory until saved.")

    def properties(self, new=False):
        if not new and not self.selected:
            return
        row = None if new else self.techs[self.selected]
        dialog = tk.Toplevel(self.window)
        dialog.title("New technology" if new else "Edit technology")
        dialog.transient(self.window)
        body = ttk.Frame(dialog, padding=12)
        body.pack()
        defaults = TECH_FIELDS.copy()
        if new:
            defaults["GridX"] = str(1 + max((self.position(k)[0] for k in self.techs), default=-1))
        definitions = self.mod.column_definitions("Technologies")
        values = {}
        icon_fields = []
        for i, (field, default) in enumerate(defaults.items()):
            # Existing optional fields stay absent unless edited.
            if row is None:
                value = default
            elif field in ("Cost", "GridX", "GridY"):
                value = self.mod.field_with_default(row, field)
            else:
                value = row.field(field)
            values[field] = tk.StringVar(dialog, value)
            ttk.Label(body, text="Description (text key)" if field=="Description" else field).grid(row=i,column=0,sticky="w")
            control = field_control(body, definitions.get(field, {}), values[field],
                                    readonly=field == "Type" and row is not None)
            control.grid(row=i,column=1,sticky="ew",pady=2)
            if field in ("IconAtlas", "PortraitIndex"):
                icon_fields.append(control)
        initial = {f:v.get() for f,v in values.items()}
        picker = None

        def set_icon(atlas: str, index: int) -> None:
            values["IconAtlas"].set(atlas)
            values["PortraitIndex"].set(str(index))

        def choose_icon():
            nonlocal picker
            if picker is not None and picker.winfo_exists():
                picker.lift()
                return
            try:
                index = int(values["PortraitIndex"].get())
            except ValueError:
                index = 0
            dialog.grab_release()
            picker = IconPicker(dialog, self.mod, self.assets, set_icon,
                                initial_atlas=values["IconAtlas"].get().strip(),
                                initial_index=index,
                                required_sizes=(64,),
                                drop_targets=dict.fromkeys(icon_fields, set_icon))

            def restore_grab(event):
                if event.widget is picker and dialog.winfo_exists():
                    dialog.after_idle(lambda: dialog.grab_set() if dialog.winfo_exists() else None)

            picker.bind("<Destroy>", restore_grab, add=True)

        def apply():
            data = {f:v.get().strip() for f,v in values.items()}
            key = data["Type"]
            try:
                for field, value in data.items():
                    if new or value != initial[field]:
                        validate_field(field, value, definitions.get(field, {}))
                if new and (not re.fullmatch(r"TECH_[A-Z0-9_]+", key) or key in self.techs):
                    raise ValueError("Enter a unique TECH_ identifier.")
                x, y = int(data["GridX"]), int(data["GridY"])
                if not self.free_cell(key,x,y):
                    raise ValueError("Choose an empty grid cell with nonnegative coordinates.")
                if int(data["Cost"]) < 0 or (data["PortraitIndex"] and int(data["PortraitIndex"]) < -1):
                    raise ValueError("Check the cost and portrait index.")
            except ValueError as error:
                messagebox.showerror("Technology properties", str(error), parent=dialog)
                return
            if not new and data == initial:
                dialog.destroy()
                return
            if new:
                data["Era"] = era_at(x)
                cost = self.tier_cost(x)
                if data["Cost"] == initial["Cost"] and cost is not None:
                    data["Cost"] = str(cost)
                self.mod.add_row("Technologies", **{k:v for k,v in data.items() if v})
            else:
                if (x, y) != self.position(key):
                    self.move_tech(key, x, y)
                apply_fields(self.mod, row, {k: v for k, v in data.items() if v != initial[k]})
            dialog.destroy()
            self.selected = key
            self.reload()
            self.scroll_to(key)
            self.changed(f"Updated {self.names[key]}")
        ttk.Button(body, text="Choose icon…", command=choose_icon).grid(
            row=len(values), column=1, sticky="w", pady=4
        )
        ttk.Button(body, text="Apply", command=apply).grid(row=len(values), column=1,sticky="e",pady=4)
        dialog.grab_set()

    def toggle_prerequisite(self):
        if not self.selected and not self.picking_prereq:
            return
        self.hide_unlock_tooltip()
        self.picking_prereq = not self.picking_prereq
        self.pick_button.configure(text="Cancel" if self.picking_prereq else "Add prerequisite")
        self.canvas.configure(cursor="crosshair" if self.picking_prereq else "")
        self.status.set(f"Click the required prerequisite for {self.names[self.selected]}."
                        if self.picking_prereq else "Prerequisite selection ended.")

    def add_link(self, parent):
        key = self.selected
        if self.position(parent)[0] >= self.position(key)[0]:
            self.status.set("Choose a prerequisite from an earlier column.")
            return
        graph = prerequisite_graph(self.mod)
        if parent in graph.get(key, ()):
            self.status.set("That prerequisite already exists.")
            return
        pending, seen = [parent], set()
        while pending:
            current = pending.pop()
            if current == key:
                self.status.set("That prerequisite would create a cycle.")
                return
            if current not in seen:
                seen.add(current)
                pending.extend(graph.get(current, ()))
        self.mod.add_row(LINKS["Required"], TechType=key, PrereqTech=parent)
        self.select(key)
        self.changed("Added prerequisite")

    def remove_link(self):
        choice = self.parents.curselection()
        if choice:
            self.mod.remove_row(self.links[choice[0]])
            self.select(self.selected)
            self.changed("Removed prerequisite")

    def move_ref(self):
        ref = self.refs.selected_target()
        target = self.target.get()
        if ref is None or target not in self.techs:
            self.status.set("Select a reference and its destination technology.")
            return
        self.mod.set_fields(ref.row, **{ref.column:target})
        self.select(self.selected)
        self.changed("Moved reference")

    def delete(self):
        key = self.selected
        if not key:
            return
        if self.references:
            messagebox.showinfo("Technology in use", "Move all references before deleting this technology. Enable both filters to see hidden references.",parent=self.window)
            return
        if not messagebox.askyesno("Delete technology", f"Remove {key} and all its prerequisite links?",parent=self.window):
            return
        for table in LINKS.values():
            for row in list(self.mod.rows(table)):
                if key in (row.field("TechType"),row.field("PrereqTech")):
                    self.mod.remove_row(row)
        self.mod.remove_row(self.techs[key])
        self.reload()
        self.changed(f"Deleted {key}")

    def save(self):
        if self.show_saved.get():
            return False

        def saved():
            self.saved_file_state = None
            self.window.title("NovaMod Tech Tree Editor")
            self.status.set("Source XML saved.")
            self.saved_positions = {key: self.position(key) for key in self.techs}
            self.draw()

        return self.session.save(saved=saved)

    def save_draft(self):
        try:
            self.mod.save_draft(self.draft_path)
        except (OSError, ValueError) as error:
            messagebox.showerror("Could not save draft", str(error), parent=self.window)
            return
        self.draft_current = True
        self.status.set("Draft saved in .mod-drafts. Use Save XML to apply it to OverrideSource.")

    def load_draft(self):
        if not self.draft_path.is_file():
            self.status.set("No tech tree draft has been saved yet.")
            return
        if not self.draft_current and self.mod.has_changed() and not messagebox.askyesno(
            "Load draft", "Replace the current unsaved edits with the temporary draft?", parent=self.window
        ):
            return
        try:
            draft = ModXml(self.mod.source)
            positions = {row.field("Type"): (int(draft.field_with_default(row, "GridX")),
                                             int(draft.field_with_default(row, "GridY")))
                         for row in draft.rows("Technologies")}
            draft.load_draft(self.draft_path)
        except (OSError, ValueError, ParseError) as error:
            messagebox.showerror("Could not load draft", str(error), parent=self.window)
            return
        self.mod = self.session.mod = self.portraits.mod = self.name.mod = draft
        self.saved_positions = positions
        self.reload()
        self.draft_current = True
        marker = " *" if draft.has_changed() else ""
        self.window.title(f"NovaMod Tech Tree Editor{marker}")
        self.status.set("Temporary draft loaded.")

    def discard(self):
        def restored():
            self.draft_current = False
            self.saved_positions.clear()
            self.reload()
            self.window.title("NovaMod Tech Tree Editor")
            self.status.set("Edits discarded.")

        self.session.discard(prompt="Restore the last saved technology tree?", restored=restored)

    def close(self):
        if self.draft_current:
            self.window.destroy()
            return
        self.session.close(self.session.save if self.show_saved.get() else self.save)


def main():
    window = tk.Tk()
    try:
        TechTreeEditor(window, ModXml(), IconAssets.from_launcher())
    except (OSError, KeyError, ValueError, ParseError) as error:
        messagebox.showerror("Could not open technology tree",str(error),parent=window)
        window.destroy()
        return
    window.mainloop()


if __name__ == "__main__":
    main()
