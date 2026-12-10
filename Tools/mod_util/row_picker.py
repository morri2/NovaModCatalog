"""Search for and select a row from a Civ V table."""

import tkinter as tk
from tkinter import simpledialog, ttk

from .editor_fields import text_for_tk
from .editor_widgets import ScrollablePanel
from .row_widgets import RowBadge


class _RowPicker(simpledialog.Dialog):
    def __init__(self, parent, mod, assets, rows, title, identifier, image_for_row):
        self.mod, self.assets = mod, assets
        self.image_for_row = image_for_row
        entries = [(mod.display_name(row) or identifier(row) or row.table, identifier(row), row)
                   for row in rows]
        self.entries = sorted(entries, key=lambda entry: (entry[0].casefold(), entry[1].casefold()))
        super().__init__(parent, title)

    def body(self, master):
        self.minsize(440, 340)
        master.columnconfigure(0, weight=1)
        master.rowconfigure(2, weight=1)
        self.query = tk.StringVar(self)
        ttk.Label(master, text="Search by name or identifier").grid(sticky="w")
        self.search = ttk.Entry(master, textvariable=self.query)
        self.search.grid(sticky="ew", pady=(3, 6))
        self.results = ScrollablePanel(master, fit_width=True, canvas_options={"width": 440, "height": 320})
        self.results.grid(sticky="nsew")
        self.results.content.columnconfigure(1, weight=1)
        self.search.bind("<Return>", self.choose_first)
        self.search.bind("<Down>", lambda _: self.focus_result(0))
        self.bind("<MouseWheel>", self.scroll)
        self.query.trace_add("write", self.refresh)
        self.refresh()
        return self.search

    def buttonbox(self):
        self.search.master.pack_configure(fill="both", expand=True)
        buttons = ttk.Frame(self, padding=(8, 0, 8, 8))
        buttons.pack(fill="x")
        ttk.Button(buttons, text="Cancel", command=self.cancel).pack(side="right")
        self.bind("<Escape>", self.cancel)

    def refresh(self, *_):
        tokens = self.query.get().casefold().split()
        self.matches = []
        self.buttons = []
        content = self.results.content
        for widget in content.winfo_children():
            widget.destroy()
        for name, identifier, row in self.entries:
            searchable = f"{name} {identifier}".casefold()
            if not all(token in searchable for token in tokens):
                continue
            index = len(self.matches)
            self.matches.append(row)
            badge = RowBadge(content, self.mod, self.assets, row,
                             help_text=lambda item: text_for_tk(self.mod.resolve_hover_description(item) or ""),
                             on_click=self.choose, image_for_row=self.image_for_row)
            badge.configure(takefocus=False)
            if not badge.cget("image"):
                badge.configure(text="—")
            badge.grid(row=index, column=0, padx=4, pady=2)
            label = f"{name}\n{identifier}" if identifier and identifier != name else name
            button = ttk.Button(content, text=label, command=lambda item=row: self.choose(item))
            button.grid(row=index, column=1, sticky="ew", padx=(0, 4), pady=2)
            button.bind("<Return>", lambda _, item=row: self.choose(item))
            button.bind("<Up>", lambda _, position=index: self.focus_result(position - 1))
            button.bind("<Down>", lambda _, position=index: self.focus_result(position + 1))
            button.bind("<FocusIn>", lambda _, widget=button: self.reveal(widget))
            self.buttons.append(button)
        if not self.matches:
            ttk.Label(content, text="No matching items.").grid(columnspan=2, sticky="w", padx=4, pady=4)
        self.results.canvas.yview_moveto(0)

    def scroll(self, event):
        self.results.canvas.yview_scroll(-1 if event.delta > 0 else 1, "units")

    def focus_result(self, index):
        if index < 0:
            self.search.focus_set()
        elif index < len(self.buttons):
            self.buttons[index].focus_set()
        return "break"

    def reveal(self, widget):
        canvas = self.results.canvas
        top, bottom = canvas.yview()
        height = self.results.content.winfo_height()
        start = widget.winfo_y() / height
        end = (widget.winfo_y() + widget.winfo_height()) / height
        if start < top:
            canvas.yview_moveto(start)
        elif end > bottom:
            canvas.yview_moveto(end - (bottom - top))

    def choose_first(self, _event):
        if self.matches:
            self.choose(self.matches[0])

    def choose(self, row):
        self.result = row
        self.cancel()


def pick_row(parent, mod, assets, table, *, title="Select item", rows=None,
             identifier=None, image_for_row=None):
    """Return a selected XmlRow or None. Supply rows to restrict the choices."""
    identifier = identifier or (lambda row: row.field("Type") or row.field("Tag") or row.field("ID"))
    previous_grab = parent.grab_current()
    try:
        return _RowPicker(parent, mod, assets, mod.rows(table) if rows is None else rows,
                          title, identifier, image_for_row).result
    finally:
        if previous_grab is not None and previous_grab.winfo_exists():
            previous_grab.grab_set()
