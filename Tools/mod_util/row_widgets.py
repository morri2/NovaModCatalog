"""Reusable Tk widgets for displaying Civ V XML rows."""

import tkinter as tk
from collections.abc import Callable, Iterable
from dataclasses import dataclass
from tkinter import ttk

from PIL import ImageTk

from .editor_widgets import ScrollablePanel, Tooltip
from .mod_art import IconAssets
from .mod_xml import ModXml, XmlRow
from .tk_portraits import Portraits


class RowBadge(ttk.Label):
    """Display a row portrait, with its resolved name and optional help on hover."""

    def __init__(
        self, parent, mod: ModXml, assets: IconAssets, row: XmlRow | None = None, *,
        size: int = 32, help_text: str | Callable[[XmlRow], str] = "",
        on_click: Callable[[XmlRow], None] | None = None,
        image_for_row: Callable[[XmlRow], ImageTk.PhotoImage | str] | None = None,
    ):
        super().__init__(parent, takefocus=on_click is not None)
        self.mod = mod
        self.assets = assets
        self.size = size
        self.help_text = help_text
        self.image_for_row = image_for_row or self._load_image
        self._tooltip = Tooltip(self)
        self.bind("<Enter>", self._show_tooltip)
        self.bind("<Leave>", self._hide_tooltip)
        if on_click is not None:
            self.configure(cursor="hand2")

            def activate(_event):
                if self.row is not None:
                    on_click(self.row)

            for event in ("<Button-1>", "<Return>", "<space>"):
                self.bind(event, activate)
        self.set_row(row)

    def _load_image(self, row):
        return Portraits.for_widget(self, self.mod, self.assets).for_row(
            row, self.size, sizes=(32, 45, 64, 80, 48, 24, 16, 128, 256),
            use_defaults=True) or ""

    def set_row(self, row: XmlRow | None):
        self._hide_tooltip()
        self.row = row
        self._name = (self.mod.display_name(row) or row.field("Tag") or row.table) if row else ""
        self._image = self.image_for_row(row) if row else ""
        self.configure(image=self._image, text="" if self._image else self._name)

    def _show_tooltip(self, _event):
        if self.row is None or self._tooltip.popup is not None:
            return
        help_text = self.help_text(self.row) if callable(self.help_text) else self.help_text
        text = f"{self._name}\n{help_text}" if help_text else self._name
        self._tooltip.show(text, self.winfo_rootx(), self.winfo_rooty() + self.winfo_height())

    def _hide_tooltip(self, _event=None):
        self._tooltip.hide()


@dataclass(frozen=True)
class RowColumn:
    """Resolve a cell value and optionally render it as a widget."""

    heading: str
    resolve: Callable[[XmlRow], object]
    render: Callable[[tk.Misc, object], tk.Widget] | None = None
    sort_key: Callable[[object], object] | None = None
    filter_text: Callable[[object], str] = str


class RowTable(ttk.Frame):
    """A scrollable row grid with sortable headings and a text filter."""

    def __init__(self, parent, columns: Iterable[RowColumn], rows: Iterable[XmlRow] = ()):
        super().__init__(parent)
        self.columns = tuple(columns)
        self._sort_column = None
        self._descending = False
        self._query = tk.StringVar(self)
        ttk.Label(self, text="Filter").grid(row=0, column=0, sticky="w")
        ttk.Entry(self, textvariable=self._query).grid(row=0, column=1, columnspan=2, sticky="ew")
        scroll = ScrollablePanel(self, horizontal=True)
        scroll.grid(row=1, column=0, columnspan=3, sticky="nsew")
        self.columnconfigure(1, weight=1)
        self.rowconfigure(1, weight=1)
        self._canvas = scroll.canvas
        self._grid = scroll.content
        self._headings = []
        for index, column in enumerate(self.columns):
            button = ttk.Button(self._grid, text=column.heading,
                                command=lambda index=index: self.sort_by(index))
            button.grid(row=0, column=index, sticky="ew")
            self._headings.append(button)
        self._cells = []
        self._query.trace_add("write", self.refresh)
        self.set_rows(rows)

    def set_rows(self, rows: Iterable[XmlRow]):
        """Resolve the supplied rows and refresh while retaining the filter and sort."""
        self._values = [tuple(column.resolve(row) for column in self.columns) for row in rows]
        self.refresh()

    def set_filter(self, query: str):
        """Show rows matching the query in any resolved column, ignoring case."""
        self._query.set(query)

    def sort_by(self, index: int):
        """Sort by column index, reversing when the same heading is selected."""
        self._descending = self._sort_column == index and not self._descending
        self._sort_column = index
        for position, (button, column) in enumerate(zip(self._headings, self.columns)):
            arrow = (" ▼" if self._descending else " ▲") if position == index else ""
            button.configure(text=column.heading + arrow)
        self.refresh()

    def refresh(self, *_):
        query = self._query.get().strip().casefold()
        values = [cells for cells in self._values if not query or any(
            query in column.filter_text(value).casefold()
            for column, value in zip(self.columns, cells)
        )]
        if self._sort_column is not None:
            index = self._sort_column
            column = self.columns[index]
            key = column.sort_key or (lambda value: (
                (0, value) if isinstance(value, (int, float))
                else (1, column.filter_text(value).casefold())
            ))
            values.sort(key=lambda cells: key(cells[index]), reverse=self._descending)

        for cell in self._cells:
            cell.destroy()
        self._cells.clear()
        for row_index, cells in enumerate(values, start=1):
            for index, (column, value) in enumerate(zip(self.columns, cells)):
                widget = (column.render(self._grid, value) if column.render
                          else ttk.Label(self._grid, text="" if value is None else str(value)))
                widget.grid(row=row_index, column=index, sticky="ew", padx=4, pady=2)
                self._cells.append(widget)
        self._canvas.yview_moveto(0)
