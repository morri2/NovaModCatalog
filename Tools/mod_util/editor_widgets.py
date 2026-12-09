"""Layout and navigation widgets used by the Tk editors."""

import tkinter as tk
from tkinter import ttk


class DetailSplit(ttk.Panedwindow):
    """Resizable selection and details panes with tool-specific contents."""

    def __init__(self, parent, *, weights=(1, 3), selection_options=None,
                 detail_options=None, titles=None):
        super().__init__(parent, orient="horizontal")
        pane = ttk.Labelframe if titles else ttk.Frame
        left, right = (dict(selection_options or {}), dict(detail_options or {}))
        if titles:
            left["text"], right["text"] = titles
        self.selection = pane(self, **left)
        self.details = pane(self, **right)
        self.add(self.selection, weight=weights[0])
        self.add(self.details, weight=weights[1])


def scrollable_tree(parent, *, horizontal=False, on_scroll=None, **options):
    frame = ttk.Frame(parent)
    tree = ttk.Treeview(frame, **options)
    tree.grid(row=0, column=0, sticky="nsew")
    frame.rowconfigure(0, weight=1)
    frame.columnconfigure(0, weight=1)

    def attach(axis, row, column, sticky):
        scrollbar = ttk.Scrollbar(frame, orient=axis, command=tree.yview if axis == "vertical" else tree.xview)
        scrollbar.grid(row=row, column=column, sticky=sticky)

        def update(first, last):
            scrollbar.set(first, last)
            if on_scroll:
                on_scroll()

        return update

    tree.configure(yscrollcommand=attach("vertical", 0, 1, "ns"))
    if horizontal:
        tree.configure(xscrollcommand=attach("horizontal", 1, 0, "ew"))
    return frame, tree


class ScrollablePanel(ttk.Frame):
    """A frame for widget content inside a vertically scrollable canvas."""

    def __init__(self, parent, *, horizontal=False, fit_width=False,
                 canvas_options=None, content_options=None):
        super().__init__(parent)
        self.canvas = tk.Canvas(self, highlightthickness=0, **(canvas_options or {}))
        self.canvas.grid(row=0, column=0, sticky="nsew")
        self.rowconfigure(0, weight=1)
        self.columnconfigure(0, weight=1)
        vertical = ttk.Scrollbar(self, orient="vertical", command=self.canvas.yview)
        vertical.grid(row=0, column=1, sticky="ns")
        self.canvas.configure(yscrollcommand=vertical.set)
        if horizontal:
            bar = ttk.Scrollbar(self, orient="horizontal", command=self.canvas.xview)
            bar.grid(row=1, column=0, sticky="ew")
            self.canvas.configure(xscrollcommand=bar.set)
        self.content = ttk.Frame(self.canvas, **(content_options or {}))
        item = self.canvas.create_window(0, 0, window=self.content, anchor="nw")
        self.content.bind("<Configure>", lambda _: self.canvas.configure(
            scrollregion=self.canvas.bbox(item)))
        if fit_width:
            self.canvas.bind("<Configure>", lambda event: self.canvas.itemconfigure(item, width=event.width))


class ReferencePanel(ttk.Frame):
    """A reference tree with optional groups, field details, and activation."""

    def __init__(self, parent, heading, value_heading, *, widths, on_open=None,
                 horizontal=False, **options):
        super().__init__(parent)
        frame, self.tree = scrollable_tree(
            self, horizontal=horizontal, columns=("value",), selectmode="browse", **options)
        frame.pack(fill="both", expand=True)
        self.targets = {}
        for column, title, width in zip(("#0", "value"), (heading, value_heading), widths):
            self.tree.heading(column, text=title)
            self.tree.column(column, width=width)
        if on_open:
            def activate(event):
                item = (self.tree.identify_row(event.y) if event.type == tk.EventType.ButtonPress
                        else next(iter(self.tree.selection()), ""))
                if item in self.targets:
                    on_open(self.targets[item])

            self.tree.bind("<Double-1>", activate)
            self.tree.bind("<Return>", activate)

    def clear(self):
        self.tree.delete(*self.tree.get_children())
        self.targets.clear()

    def group(self, key, label, value="", *, expanded=False):
        if not self.tree.exists(key):
            self.tree.insert("", "end", iid=key, text=label, values=(value,), open=expanded)
        return key

    def add(self, label, value="", *, parent="", target=None, expanded=False, image=""):
        item = self.tree.insert(parent, "end", text=label, values=(value,), open=expanded, image=image)
        if target is not None:
            self.targets[item] = target
        return item

    def selected_target(self):
        item = next(iter(self.tree.selection()), "")
        while item:
            if item in self.targets:
                return self.targets[item]
            item = self.tree.parent(item)
        return None


class Tooltip:
    def __init__(self, widget):
        self.widget = widget
        self.popup = None
        widget.bind("<Unmap>", self.hide, add=True)
        widget.bind("<Destroy>", self.hide, add=True)

    def show(self, text, x, y):
        self.hide()
        tip = self.popup = tk.Toplevel(self.widget)
        tip.wm_overrideredirect(True)
        ttk.Label(tip, text=text, wraplength=360, justify="left",
                  padding=7, relief="solid").pack()
        tip.update_idletasks()
        x = max(0, min(x, tip.winfo_screenwidth() - tip.winfo_reqwidth()))
        y = max(0, min(y, tip.winfo_screenheight() - tip.winfo_reqheight()))
        tip.wm_geometry(f"+{x}+{y}")

    def hide(self, _event=None):
        if self.popup is not None:
            if self.popup.winfo_exists():
                self.popup.destroy()
            self.popup = None
