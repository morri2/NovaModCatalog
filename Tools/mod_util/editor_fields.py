"""Civ V text formatting and XML field editing."""

import math
import re
import tkinter as tk
from tkinter import messagebox, simpledialog, ttk


def text_for_tk(value):
    value = value.replace("[NEWLINE]", "\n").replace("[NEWPARAGRAPH]", "\n\n").replace("[TAB]", "    ")
    value = re.sub(r"\[ICON_([^\]]+)\]", lambda match: match[1].replace("_", " ").lower(), value)
    return re.sub(r"\[(?:COLOR_[^\]]+|ENDCOLOR|LINK=[^\]]+|[\\/]LINK)\]", "", value)


def validate_field(field, value, definition):
    if not value:
        if (definition.get("notnull", "").lower() in {"true", "1"}
                and definition.get("default", "NULL").upper() == "NULL"):
            raise ValueError(f"{field} requires a value.")
        return
    if re.search(r"[^\x09\x0a\x0d\x20-\ud7ff\ue000-\ufffd\U00010000-\U0010ffff]", value):
        raise ValueError(f"{field} contains a character XML cannot store.")
    kind = definition.get("type", "").lower()
    if kind == "integer" and not re.fullmatch(r"[+-]?[0-9]+", value):
        raise ValueError(f"{field} requires a whole number.")
    if kind in {"real", "float", "double"}:
        try:
            if not math.isfinite(float(value)) or "_" in value:
                raise ValueError
        except ValueError:
            raise ValueError(f"{field} requires a number.") from None
    if kind == "boolean" and value.lower() not in {"true", "false", "0", "1"}:
        raise ValueError(f"{field} requires true, false, 1, or 0.")


def apply_fields(mod, row, changes):
    """Set supplied values and clear fields with blank values."""
    updates = {name: value for name, value in changes.items() if value}
    clears = [name for name, value in changes.items() if not value]
    if updates:
        mod.set_fields(row, **updates)
    if clears:
        mod.clear_fields(row, *clears)


def field_control(parent, definition, variable, *, readonly=False):
    if definition.get("type", "").lower() == "boolean" and not readonly:
        return ttk.Combobox(parent, textvariable=variable, values=("", "true", "false", "1", "0"))
    return ttk.Entry(parent, textvariable=variable, width=40, state="readonly" if readonly else "normal")


def prompt_field(parent, field, initial, definition, *, check=None, multiline=False, hint=None,
                 extra_controls=None, title="Edit field"):
    kind = definition.get("type", "text").lower()
    default = definition.get("default", "NULL")
    if hint is None:
        hint = ("Clear the value to remove this field." if default.upper() == "NULL"
                else f"Clear the value to use the database default ({default}).")

    class FieldDialog(simpledialog.Dialog):
        def body(self, master):
            ttk.Label(master, text=f"{field} ({kind})\n{hint}", justify="left").pack(anchor="w")
            if multiline:
                self.text = tk.Text(master, width=62, height=8, wrap="word")
                self.text.insert("1.0", initial)
                self.text.pack(fill="both", expand=True)
                # The base dialog binds Return to submit at the toplevel.
                self.text.bind("<Return>", self.newline)
                if extra_controls:
                    extra_controls(master)
                return self.text
            self.value = tk.StringVar(self, initial)
            control = field_control(master, definition, self.value)
            control.pack(fill="x", expand=True)
            control.selection_range(0, "end")
            if extra_controls:
                extra_controls(master)
            return control

        def newline(self, _event):
            if self.text.tag_ranges("sel"):
                self.text.delete("sel.first", "sel.last")
            self.text.insert("insert", "\n")
            return "break"

        def validate(self):
            value = (self.text.get("1.0", "end-1c") if multiline else self.value.get()).strip()
            try:
                validate_field(field, value, definition)
                if check:
                    check(value)
            except ValueError as error:
                messagebox.showerror("Invalid value", str(error), parent=self)
                return False
            self.result = value
            return True

    return FieldDialog(parent, title=title).result
