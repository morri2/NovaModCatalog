"""Reusable Tk controls for viewing and editing localized XML fields."""

import tkinter as tk
from tkinter import messagebox, ttk

from .editor_fields import prompt_field, text_for_tk
from .editor_widgets import scrollable_tree


def edit_textcode(parent, mod, row, column, *, multiline=False):
    """Prompt for English text and apply the chosen scope to the working XML."""
    initial = mod.localized_field(row, column)
    key = row.field(column)
    references = [
        ref for ref in mod.textcode_references(key)
        if ref.row.element is not row.element or ref.column != column
    ]
    edit_all = tk.BooleanVar(parent, value=False)

    def show_references(master):
        if not references:
            ttk.Label(master, text="No other references in the source XML.").pack(anchor="w", pady=(8, 0))
            return
        ttk.Label(master, text=f"Other source XML references ({len(references)})").pack(anchor="w", pady=(8, 0))
        frame, tree = scrollable_tree(master, columns=("record", "field"), height=min(6, len(references)))
        frame.pack(fill="x")
        for field, title, width in (("#0", "Table", 165), ("record", "Record", 235), ("field", "Field", 100)):
            tree.heading(field, text=title)
            tree.column(field, width=width)
        for ref in references:
            record = ref.row.field("Type") or ref.row.field("Tag") or ref.row.field("ID")
            tree.insert("", "end", text=ref.table, values=(record, ref.column))
        ttk.Checkbutton(master, text="Edit for all uses of this text key",
                        variable=edit_all).pack(anchor="w", pady=(4, 0))

    value = prompt_field(
        parent, column, initial, {"type": "text", "notnull": "true"},
        multiline=multiline, hint=key if key.startswith("TXT_KEY_") else "English text",
        extra_controls=show_references, title=f"Edit {column} text")
    if value is None or value == initial:
        return False
    try:
        mod.set_localized_field(row, column, value.replace("\n", "[NEWLINE]"), edit_all=edit_all.get())
    except ValueError as error:
        messagebox.showerror("Could not update text", str(error), parent=parent)
        return False
    return True


class TextcodeLabel(tk.Frame):
    """A boxed English text preview with a compact edit control."""

    def __init__(self, parent, mod, column, *, title=None, multiline=False, font=None, on_change=None):
        background = "#f3f3f3"
        super().__init__(parent, background=background, highlightbackground="#d2d2d2",
                         highlightthickness=1, padx=6, pady=4)
        self.mod, self.column, self.row = mod, column, None
        self.multiline, self.on_change = multiline, on_change
        self.columnconfigure(0, weight=1)
        heading = tk.Label(self, text=title if title is not None else column,
                           background=background, foreground="#404040", anchor="w")
        heading.grid(row=0, column=0, sticky="ew")
        self.preview = tk.Label(self, background=background, foreground="#202020",
                                anchor="w", justify="left", font=font,
                                wraplength=300 if multiline else 0)
        self.preview.grid(row=1, column=0, columnspan=2, sticky="ew")
        self.edit_button = ttk.Button(self, text="Edit", width=4, command=self.edit)
        self.edit_button.grid(row=0, column=1, sticky="ne", padx=(6, 0))
        if multiline:
            self.preview.bind("<Configure>", self.wrap)
        self.set_row(None)

    def wrap(self, event):
        if event.width > 1 and int(self.preview.cget("wraplength")) != event.width:
            self.preview.configure(wraplength=event.width)

    def set_row(self, row, *, fallback=""):
        self.row = row
        self.fallback = fallback
        text = self.mod.localized_field(row, self.column) if row else ""
        display = text_for_tk(text) if text else fallback
        self.preview.configure(text=display if self.multiline else " ".join(display.splitlines()))
        self.edit_button.state(["!disabled" if row else "disabled"])

    def edit(self):
        if self.row and edit_textcode(self.winfo_toplevel(), self.mod, self.row, self.column,
                                      multiline=self.multiline):
            self.set_row(self.row, fallback=self.fallback)
            if self.on_change:
                self.on_change(self.column)
