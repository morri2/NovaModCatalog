"""Common save, discard, and close behavior for XML editors."""

from tkinter import messagebox
from xml.etree.ElementTree import ParseError


class XmlEditorSession:
    def __init__(self, window, mod):
        self.window = window
        self.mod = mod

    def save(self, *, prepare=None, saved=None, failed=None):
        if prepare and not prepare():
            return False
        try:
            self.mod.save()
        except (OSError, ValueError, ParseError) as error:
            if failed:
                failed()
            messagebox.showerror("Could not save XML", str(error), parent=self.window)
            return False
        if saved:
            saved()
        return True

    def discard(self, *, prompt, before=None, restored=None, dirty=None):
        if dirty is None:
            dirty = self.mod.has_changed()
        if not dirty or not messagebox.askyesno("Discard changes", prompt, parent=self.window):
            return
        if before:
            before()
        self.mod.discard_changes()
        if restored:
            restored()

    def close(self, save, *, prepare=None):
        if prepare and not prepare():
            return
        if self.mod.has_changed():
            answer = messagebox.askyesnocancel(
                "Unsaved XML", "Save changes to the source XML before closing?", parent=self.window)
            if answer is None or (answer and not save()):
                return
        self.window.destroy()
