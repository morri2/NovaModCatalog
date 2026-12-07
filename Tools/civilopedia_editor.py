"""Browse, search, and edit the NovaMod source XML in Tkinter."""

import argparse
import json
import re
import tkinter as tk
from functools import lru_cache
from pathlib import Path
from tkinter import messagebox, ttk
from xml.etree.ElementTree import ParseError

from civilopedia import build_catalog, fields, load_portraits
from civilopedia_search import compile_query, number, search_index, unit_links
from mod_util.mod_xml import OVERRIDE_SOURCE, ModXml


LOCKED_FIELDS = {"ID", "Type"}
SEARCH_HELP = """Search names and identifiers, or filter by any XML field.

  "great general"                 Match a phrase
  category:units Combat>=20 Moves>=3
  type=UNIT_ARCHER                  Match an exact identifier
  tech:"animal husbandry"          Find linked technologies by name or ID
  promotion:woodland               Find linked or free promotions
  Cost>=100 -FaithCost?             Exclude rows with an explicit faith cost
  CombatClass!=UNITCOMBAT_ARCHER    Match a different, explicit combat class
  name:archer | name:crossbow       Match either group
  text:"trade route"                Search article prose

Spaces combine terms. A leading minus excludes a term. Use : for contains,
= for equality, != for inequality, and ? for an explicitly populated field.
Numeric comparisons use explicit XML values. Field names ignore case.
The Category dropdown narrows every group."""


def text_for_tk(value):
    value = value.replace("[NEWLINE]", "\n").replace("[NEWPARAGRAPH]", "\n\n").replace("[TAB]", "    ")
    value = re.sub(r"\[ICON_([^\]]+)\]", lambda match: match[1].replace("_", " ").lower(), value)
    return re.sub(r"\[(?:COLOR_[^\]]+|ENDCOLOR|LINK=[^\]]+|[\\/]LINK)\]", "", value)


def scrollable_tree(parent, **options):
    frame = ttk.Frame(parent)
    tree = ttk.Treeview(frame, **options)
    scroll = ttk.Scrollbar(frame, orient="vertical", command=tree.yview)
    tree.configure(yscrollcommand=scroll.set)
    tree.pack(side="left", fill="both", expand=True)
    scroll.pack(side="right", fill="y")
    return frame, tree


def validate_field(field, value, definition):
    if not value:
        if definition.get("notnull", "").lower() == "true" and definition.get("default", "NULL").upper() == "NULL":
            raise ValueError(f"{field} requires a value.")
        return
    if re.search(r"[^\x09\x0a\x0d\x20-\ud7ff\ue000-\ufffd\U00010000-\U0010ffff]", value):
        raise ValueError(f"{field} contains a character XML cannot store.")
    kind = definition.get("type", "").lower()
    if kind == "integer" and not re.fullmatch(r"[+-]?[0-9]+", value):
        raise ValueError(f"{field} requires a whole number.")
    if kind in {"real", "float", "double"} and number(value) is None:
        raise ValueError(f"{field} requires a number.")
    if kind == "boolean" and value.lower() not in {"true", "false", "0", "1"}:
        raise ValueError(f"{field} requires true, false, 1, or 0.")


class Civilopedia:
    def __init__(self, window, source):
        self.window = window
        self.source = source
        self.mod = ModXml(source)
        self.selected = None
        self.draft = None
        self.field = None
        self.pending = False
        self.search_job = None
        self.article_images = []
        self.history = []
        self.history_position = -1
        self.query = tk.StringVar()
        self.category = tk.StringVar(value="All categories")
        self.results = tk.StringVar()
        self.status = tk.StringVar(value="Choose an article to browse.")
        self.heading = tk.StringVar(value="NovaMod Civilopedia")
        self.subtitle = tk.StringVar()
        self.field_info = tk.StringVar(value="Select an XML field.")
        self.show_unset = tk.BooleanVar()
        self.portraits = {size: load_portraits(self.mod, size) for size in (32, 80)}
        self.window.title("NovaMod Civilopedia")
        self.window.geometry("1240x810")
        self.window.minsize(850, 580)
        self.build_window()
        self.reload()
        self.search.focus_set()

    def build_window(self):
        toolbar = ttk.Frame(self.window, padding=(12, 10))
        toolbar.pack(fill="x")
        self.back = ttk.Button(toolbar, text="Back", command=lambda: self.step_history(-1))
        self.forward = ttk.Button(toolbar, text="Forward", command=lambda: self.step_history(1))
        self.back.pack(side="left")
        self.forward.pack(side="left", padx=(4, 12))
        ttk.Label(toolbar, text="Search").pack(side="left", padx=(0, 6))
        self.search = ttk.Entry(toolbar, textvariable=self.query)
        self.search.pack(side="left", fill="x", expand=True)
        self.search.bind("<Return>", self.first_result)
        self.search.bind("<Escape>", lambda event: self.query.set(""))
        ttk.Button(toolbar, text="Add filter…", command=self.add_filter).pack(side="left", padx=(6, 4))
        ttk.Button(toolbar, text="Search help", command=lambda: messagebox.showinfo(
            "Search help", SEARCH_HELP, parent=self.window)).pack(side="left")
        self.query.trace_add("write", self.schedule_search)

        panes = ttk.Panedwindow(self.window, orient="horizontal")
        panes.pack(fill="both", expand=True, padx=12)
        sidebar = ttk.Frame(panes, padding=(0, 0, 10, 0), width=290)
        right = ttk.Frame(panes, padding=(10, 0, 0, 0))
        panes.add(sidebar, weight=1)
        panes.add(right, weight=3)
        ttk.Label(sidebar, text="Category").pack(anchor="w")
        self.category_box = ttk.Combobox(sidebar, state="readonly", textvariable=self.category)
        self.category_box.pack(fill="x", pady=(3, 5))
        self.category_box.bind("<<ComboboxSelected>>", lambda event: self.filter_results())
        ttk.Label(sidebar, textvariable=self.results, wraplength=265).pack(fill="x", pady=(0, 7))
        result_frame, self.result_tree = scrollable_tree(sidebar, columns=("category",), show="tree headings", selectmode="browse")
        self.result_tree.heading("#0", text="Article")
        self.result_tree.heading("category", text="Category")
        self.result_tree.column("#0", width=190)
        self.result_tree.column("category", width=100)
        result_frame.pack(fill="both", expand=True)
        self.result_tree.bind("<<TreeviewSelect>>", self.result_selected)

        header = ttk.Frame(right)
        header.pack(fill="x", pady=(0, 7))
        self.portrait_label = ttk.Label(header)
        self.portrait_label.pack(side="left", padx=(0, 9))
        titles = ttk.Frame(header)
        titles.pack(side="left", fill="x", expand=True)
        ttk.Label(titles, textvariable=self.heading, font=("Segoe UI", 19, "bold"), wraplength=560).pack(anchor="w")
        ttk.Label(titles, textvariable=self.subtitle, wraplength=560).pack(anchor="w")
        actions = ttk.Frame(right)
        actions.pack(fill="x", pady=(0, 8))
        self.edit = ttk.Button(actions, text="Edit", command=self.begin_edit)
        self.apply = ttk.Button(actions, text="Apply fields", command=self.apply_edits)
        self.cancel = ttk.Button(actions, text="Cancel edit", command=self.cancel_edit)
        self.save_button = ttk.Button(actions, text="Save XML", command=self.save)
        self.discard_button = ttk.Button(actions, text="Discard changes", command=self.discard)
        for button in (self.edit, self.apply, self.cancel, self.save_button, self.discard_button):
            button.pack(side="left", padx=(0, 5))

        self.tabs = ttk.Notebook(right)
        self.tabs.pack(fill="both", expand=True)
        article_tab = ttk.Frame(self.tabs)
        self.field_tab = ttk.Frame(self.tabs, padding=8)
        reference_tab = ttk.Frame(self.tabs, padding=8)
        self.tabs.add(article_tab, text="Article")
        self.tabs.add(self.field_tab, text="XML fields")
        self.tabs.add(reference_tab, text="References")

        self.canvas = tk.Canvas(article_tab, highlightthickness=0, background="#f5f4ed")
        article_scroll = ttk.Scrollbar(article_tab, orient="vertical", command=self.canvas.yview)
        self.canvas.configure(yscrollcommand=article_scroll.set)
        self.canvas.pack(side="left", fill="both", expand=True)
        article_scroll.pack(side="right", fill="y")
        ttk.Style(self.window).configure("Article.TFrame", background="#f5f4ed")
        ttk.Style(self.window).configure("Article.TLabel", background="#f5f4ed")
        self.article = ttk.Frame(self.canvas, style="Article.TFrame", padding=14)
        self.article_window = self.canvas.create_window(0, 0, anchor="nw", window=self.article)
        self.article.bind("<Configure>", lambda event: self.canvas.configure(scrollregion=self.canvas.bbox("all")))
        self.canvas.bind("<Configure>", self.resize_article)
        self.window.bind("<MouseWheel>", self.scroll_article, add="+")

        ttk.Checkbutton(self.field_tab, text="Show unset XML columns", variable=self.show_unset,
                        command=self.refresh_fields).pack(anchor="w")
        field_frame, self.field_tree = scrollable_tree(
            self.field_tab, columns=("value", "default"), show="tree headings", selectmode="browse")
        for column, title, width in (("#0", "Field", 200), ("value", "XML value", 275), ("default", "Schema default", 100)):
            self.field_tree.heading(column, text=title)
            self.field_tree.column(column, width=width)
        field_frame.pack(fill="both", expand=True, pady=5)
        self.field_tree.bind("<<TreeviewSelect>>", self.field_selected)
        ttk.Label(self.field_tab, textvariable=self.field_info, wraplength=640).pack(anchor="w")
        self.field_value = tk.Text(self.field_tab, height=3, wrap="word", state="disabled", font="TkDefaultFont")
        self.field_value.pack(fill="x", pady=(4, 0))

        reference_frame, self.references = scrollable_tree(reference_tab, columns=("value",), selectmode="browse")
        self.references.heading("#0", text="Table / field")
        self.references.heading("value", text="Referenced XML data")
        self.references.column("#0", width=235)
        self.references.column("value", width=490)
        reference_frame.pack(fill="both", expand=True)
        self.references.bind("<Double-1>", self.open_reference)
        self.references.bind("<Return>", self.open_reference)
        ttk.Label(self.window, textvariable=self.status, padding=(12, 6)).pack(fill="x")
        self.window.bind("<Control-f>", lambda event: self.search.focus_set())
        self.window.bind("<Control-s>", lambda event: self.save())
        self.window.protocol("WM_DELETE_WINDOW", self.close)

    def reload(self):
        self.catalog = build_catalog(self.source, mod=self.mod, include_portraits=False)
        self.articles = self.catalog["articles"]
        self.aliases = self.catalog["aliases"]
        self.categories = self.catalog["categories"]
        self.rows = {f"{table}/{row.field('Type')}": row
                     for table in {article["table"] for article in self.articles.values()}
                     for row in self.mod.rows(table)}
        self.definitions = {table: self.mod.column_definitions(table) for table in self.catalog["sources"]}
        self.index, self.columns = search_index(self.catalog, (name for columns in self.definitions.values() for name in columns))
        self.ordered = sorted(self.articles, key=lambda key: (self.articles[key]["name"].casefold(), key))
        values = ("All categories", *self.categories.values())
        self.category_box.configure(values=values)
        if self.category.get() not in values:
            self.category.set(values[0])
        self.photo.cache_clear()
        self.filter_results()
        self.render()

    def schedule_search(self, *_):
        if self.search_job is not None:
            self.window.after_cancel(self.search_job)
        self.search_job = self.window.after(120, self.filter_results)

    def filter_results(self):
        if self.search_job is not None:
            self.window.after_cancel(self.search_job)
            self.search_job = None
        try:
            matches = compile_query(self.query.get(), self.columns)
        except ValueError as error:
            self.results.set(str(error))
            return False
        category = self.category.get()
        self.result_tree.delete(*self.result_tree.get_children())
        count = 0
        for key in self.ordered:
            article = self.articles[key]
            label = self.categories[article["category"]]
            if category != "All categories" and category != label or not matches(self.index[key]):
                continue
            self.result_tree.insert("", "end", iid=key, text=article["name"], values=(label,))
            count += 1
        self.results.set(f"{count:,} articles")
        self.sync_result()
        return True

    def sync_result(self):
        if self.selected and self.result_tree.exists(self.selected):
            self.result_tree.selection_set(self.selected)
            self.result_tree.see(self.selected)
        else:
            self.result_tree.selection_remove(*self.result_tree.selection())

    def first_result(self, _event):
        if self.filter_results() and (items := self.result_tree.get_children()):
            self.open_article(items[0])
        return "break"

    def result_selected(self, _event):
        if (selection := self.result_tree.selection()) and not self.open_article(selection[0]):
            self.sync_result()

    def open_article(self, key, *, record=True):
        if key == self.selected:
            return True
        if key not in self.articles or not self.finish_draft():
            return False
        self.selected = key
        if record:
            del self.history[self.history_position + 1:]
            self.history.append(key)
            self.history_position = len(self.history) - 1
        self.tabs.select(0)
        self.sync_result()
        self.render()
        return True

    def step_history(self, direction):
        next_position = self.history_position + direction
        if 0 <= next_position < len(self.history) and self.open_article(self.history[next_position], record=False):
            self.history_position = next_position
            self.update_buttons()

    def update_buttons(self):
        editing = self.draft is not None
        for widget, enabled in (
            (self.edit, self.selected and not editing), (self.apply, editing), (self.cancel, editing),
            (self.save_button, self.pending or editing), (self.discard_button, self.pending or editing),
            (self.back, self.history_position > 0), (self.forward, self.history_position < len(self.history) - 1),
        ):
            widget.configure(state="normal" if enabled else "disabled")
        self.window.title(("• " if self.pending or editing else "") + "NovaMod Civilopedia")

    @lru_cache(maxsize=256)
    def photo(self, key, size):
        data = self.portraits[size](self.rows[key])
        return tk.PhotoImage(master=self.window, data=data.partition(",")[2]) if data else None

    def resize_article(self, event):
        self.canvas.itemconfigure(self.article_window, width=event.width)
        for label in self.article.winfo_children():
            if isinstance(label, ttk.Label):
                label.configure(wraplength=max(200, event.width - 30))

    def scroll_article(self, event):
        if str(event.widget).startswith(str(self.canvas)):
            self.canvas.yview_scroll(-max(1, abs(event.delta) // 120) if event.delta > 0 else
                                     max(1, abs(event.delta) // 120), "units")

    def article_label(self, value, *, title=False):
        label = ttk.Label(self.article, text=value, style="Article.TLabel",
                          font=("Segoe UI", 11 if title else 10, "bold" if title else "normal"),
                          wraplength=max(200, self.canvas.winfo_width() - 30))
        label.pack(fill="x", pady=(11, 3) if title else (0, 6))

    def link_group(self, title, values, *, images=False):
        if not values:
            return
        self.article_label(title, title=True)
        frame = ttk.Frame(self.article, style="Article.TFrame")
        frame.pack(fill="x")
        for index, value in enumerate(dict.fromkeys(values)):
            key = self.aliases.get(value, value)
            if key in self.articles:
                portrait = self.photo(key, 32) if images else None
                button = ttk.Button(frame, text=self.articles[key]["name"], image=portrait or "",
                                    compound="left", command=lambda key=key: self.open_article(key))
                if portrait is not None:
                    self.article_images.append(portrait)
                button.grid(row=index // 2, column=index % 2, sticky="w", padx=(0, 5), pady=2)
            else:
                ttk.Label(frame, text=value, style="Article.TLabel").grid(
                    row=index // 2, column=index % 2, sticky="w", padx=(0, 5), pady=2)

    def render(self):
        for widget in self.article.winfo_children():
            widget.destroy()
        self.article_images.clear()
        self.canvas.yview_moveto(0)
        if self.selected is None:
            self.article_label("Choose a category or search by name, identifier, or XML field.")
            self.update_buttons()
            return
        article = self.articles[self.selected]
        self.heading.set(article["name"])
        self.subtitle.set(f"{article['key']}  ·  {self.catalog['sources'][article['table']]}")
        picture = self.photo(self.selected, 80)
        self.portrait_label.configure(image=picture or "")
        if picture is not None:
            self.article_images.append(picture)
        if article["quick"]:
            self.article_label("   ·   ".join(f"{field}: {self.article_value(value)}" for field, value in article["quick"].items()))
        icons = unit_links(article, self.catalog)
        for title, values in icons.items():
            self.link_group(title, values, images=True)
        for field in ("PrereqTech", "TechPrereq", "ObsoleteTech", "PolicyBranchType", "CivilizationType",
                      "TechReveal", "TechCityTrade", "ImprovementType", "RouteType"):
            if (value := article["fields"].get(field)) and not any(value in group for group in icons.values()):
                self.link_group(field, [value])
        for title, value in article["text"]:
            self.article_label(title, title=True)
            self.article_label(text_for_tk(value))
        for title, matches in article["related"].items():
            if title in icons:
                continue
            links = []
            descriptions = []
            for index, column in matches:
                _, owner, data = self.catalog["relatedRows"][index]
                if owner:
                    links.append(owner)
                elif title.startswith("Unique "):
                    if value := data.get("UnitType") or data.get("BuildingType"):
                        links.append(value)
                else:
                    values = [value for field, value in data.items() if field != column and value]
                    if len(values) == 1 and values[0] in self.aliases:
                        links.extend(values)
                    elif values:
                        descriptions.append(" · ".join(self.article_value(value) for value in values))
            self.link_group(title, links)
            if descriptions:
                if not links:
                    self.article_label(title, title=True)
                self.article_label("\n".join(dict.fromkeys(descriptions)))
        self.refresh_fields()
        self.refresh_references(article)
        self.update_buttons()

    def article_value(self, value):
        key = self.aliases.get(value)
        return self.articles[key]["name"] if key else self.mod.resolve_textcode(value) or value

    def refresh_references(self, article):
        self.references.delete(*self.references.get_children())
        self.reference_targets = {}
        for index, column in article["references"]:
            table, owner, data = self.catalog["relatedRows"][index]
            if not self.references.exists(table):
                self.references.insert("", "end", iid=table, text=table, values=(self.catalog["sources"][table],))
            label = self.articles[owner]["name"] if owner else " · ".join(
                f"{field}={value}" for field, value in data.items() if field != column and value)
            item = self.references.insert(table, "end", text=column, values=(label,))
            targets = {self.aliases[value] for field, value in data.items()
                       if field != column and value in self.aliases and self.aliases[value] != self.selected}
            if owner or len(targets) == 1:
                self.reference_targets[item] = owner or targets.pop()

    def open_reference(self, _event):
        target = self.reference_targets.get(self.references.focus())
        if target:
            self.open_article(target)

    def capture_field(self):
        if self.field and self.draft is not None and str(self.field_value["state"]) == "normal":
            value = self.field_value.get("1.0", "end-1c").strip()
            if value != self.draft.get(self.field, ""):
                self.draft[self.field] = value
                self.field_tree.set(self.field, "value", value.replace("\n", " "))

    def refresh_fields(self):
        if not self.selected:
            return
        self.capture_field()
        previous = self.field
        self.field = None
        self.field_tree.delete(*self.field_tree.get_children())
        row = self.rows[self.selected]
        self.field_values = self.draft if self.draft is not None else fields(row)
        self.field_schema = self.definitions[row.table]
        names = set(self.field_values)
        if self.show_unset.get():
            names.update(self.field_schema)
        for name in sorted(names, key=lambda name: (name not in LOCKED_FIELDS, name.casefold())):
            value = self.field_values.get(name, "")
            self.field_tree.insert("", "end", iid=name, text=name,
                                   values=(value.replace("\n", " "), self.field_schema.get(name, {}).get("default", "")))
        if previous is not None and previous in names:
            self.field_tree.selection_set(previous)
            self.field_tree.see(previous)
            self.set_field_editor(previous)
        else:
            self.set_field_editor(None)

    def field_selected(self, _event):
        selection = self.field_tree.selection()
        name = selection[0] if selection else None
        if name != self.field:
            self.capture_field()
            self.set_field_editor(name)

    def set_field_editor(self, name):
        self.field = name
        value = self.field_values.get(name, "")
        definition = self.field_schema.get(name, {})
        editable = name and self.draft is not None and name not in LOCKED_FIELDS
        if name:
            suffix = " · Clear the value to use the schema default." if editable else ""
            self.field_info.set(f"{name} · {definition.get('type', 'XML field')}{suffix}")
        else:
            self.field_info.set("Select an XML field.")
        self.field_value.configure(state="normal")
        self.field_value.delete("1.0", "end")
        self.field_value.insert("1.0", value)
        if not editable:
            self.field_value.configure(state="disabled")

    def begin_edit(self):
        if self.selected and self.draft is None:
            self.draft = fields(self.rows[self.selected])
            self.tabs.select(self.field_tab)
            self.refresh_fields()
            self.update_buttons()
            self.status.set("Edit XML values, then select Apply fields. Save XML writes the pending changes.")

    def changed_fields(self):
        self.capture_field()
        if self.selected is None or self.draft is None:
            return {}
        original = fields(self.rows[self.selected])
        return {name: value for name, value in self.draft.items()
                if name not in LOCKED_FIELDS and value != original.get(name, "")}

    def apply_edits(self):
        if self.draft is None or self.selected is None:
            return True
        row = self.rows[self.selected]
        changes = self.changed_fields()
        for field, value in changes.items():
            try:
                validate_field(field, value, self.field_schema.get(field, {}))
            except ValueError as error:
                self.field_tree.selection_set(field)
                self.field_tree.see(field)
                messagebox.showerror("Invalid XML value", str(error), parent=self.window)
                return False
        if changes:
            self.mod.set_fields(row, **{name: value for name, value in changes.items() if value})
            self.mod.clear_fields(row, *(name for name, value in changes.items() if not value))
            self.pending = self.mod.has_changed()
        self.draft = None
        self.reload()
        self.status.set("Changes applied. Select Save XML to write them." if self.pending else "No pending XML changes.")
        return True

    def cancel_edit(self):
        self.draft = None
        self.refresh_fields()
        self.update_buttons()
        self.status.set("Article edit cancelled.")

    def finish_draft(self):
        if self.draft is None:
            return True
        if self.changed_fields():
            answer = messagebox.askyesnocancel("Unapplied fields", "Apply the edits to this article before leaving?",
                                               parent=self.window)
            if answer is None:
                return False
            if answer:
                return self.apply_edits()
        self.cancel_edit()
        return True

    def save(self):
        if not self.apply_edits():
            return False
        try:
            self.mod.save()
        except (OSError, ValueError, ParseError) as error:
            self.pending = self.mod.has_changed()
            self.update_buttons()
            messagebox.showerror("Could not save XML", str(error), parent=self.window)
            return False
        self.pending = False
        self.status.set("Source XML saved.")
        self.update_buttons()
        return True

    def discard(self):
        if not messagebox.askyesno("Discard changes", "Restore the last saved XML values?", parent=self.window):
            return
        self.draft = None
        self.pending = False
        self.mod.discard_changes()
        self.reload()
        self.status.set("Changes discarded.")

    def close(self):
        if not self.finish_draft():
            return
        if self.pending:
            answer = messagebox.askyesnocancel("Unsaved XML", "Save changes to the source XML before closing?",
                                              parent=self.window)
            if answer is None or (answer and not self.save()):
                return
        self.window.destroy()

    def add_filter(self):
        dialog = tk.Toplevel(self.window)
        dialog.title("Add search filter")
        dialog.transient(self.window)
        body = ttk.Frame(dialog, padding=12)
        body.pack(fill="both", expand=True)
        field = tk.StringVar(value="name")
        operation = tk.StringVar(value=":")
        value = tk.StringVar()
        ttk.Label(body, text="Field").grid(row=0, column=0, sticky="w")
        ttk.Label(body, text="Operator").grid(row=0, column=1, sticky="w")
        ttk.Label(body, text="Value").grid(row=0, column=2, sticky="w")
        ttk.Combobox(body, textvariable=field, values=sorted(self.columns), width=24).grid(row=1, column=0)
        ttk.Combobox(body, textvariable=operation, values=(":", "=", "!=", "<", "<=", ">", ">=", "?"),
                     width=6, state="readonly").grid(row=1, column=1, padx=5)
        entry = ttk.Entry(body, textvariable=value, width=30)
        entry.grid(row=1, column=2)

        def append_filter(_event=None):
            suffix = "" if operation.get() == "?" else json.dumps(value.get().strip(), ensure_ascii=False)
            term = field.get().strip() + operation.get() + suffix
            try:
                if field.get().strip().casefold() not in self.columns:
                    raise ValueError("Choose an XML field or a named search filter.")
                compile_query(term, self.columns)
            except ValueError as error:
                messagebox.showerror("Invalid filter", str(error), parent=dialog)
                return
            self.query.set(" ".join(part for part in (self.query.get().strip(), term) if part))
            dialog.destroy()
            self.search.focus_set()
            self.search.icursor("end")

        ttk.Button(body, text="Add to search", command=append_filter).grid(row=2, column=2, sticky="e", pady=(9, 0))
        dialog.bind("<Return>", append_filter)
        dialog.bind("<Escape>", lambda event: dialog.destroy())
        dialog.grab_set()
        entry.focus_set()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=OVERRIDE_SOURCE, help="directory containing the XML sources")
    options = parser.parse_args()
    window = tk.Tk()
    try:
        Civilopedia(window, options.source.resolve())
    except (OSError, ValueError, ParseError) as error:
        window.withdraw()
        messagebox.showerror("Could not open the Civilopedia", str(error), parent=window)
        window.destroy()
        return
    window.mainloop()


if __name__ == "__main__":
    main()
