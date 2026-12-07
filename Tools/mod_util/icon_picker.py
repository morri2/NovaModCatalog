"""Reusable Tk popup for browsing Civ V atlas slots."""

import tkinter as tk
from collections import defaultdict
from collections.abc import Callable, Iterable, Mapping
from tkinter import ttk
from typing import Literal

from PIL import Image, ImageTk

from .mod_art import IconAssets
from .mod_xml import IconAtlasVariant, ModXml


IconCallback = Callable[[str, int], None]
CELL = 74
COLUMNS = 8
LOAD_ERRORS = (OSError, ValueError, NotImplementedError)


class IconPicker(tk.Toplevel):
    """Return (atlas, slot) to on_select, or to a registered drop widget's callback."""

    def __init__(
        self, parent: tk.Misc, mod: ModXml, assets: IconAssets, on_select: IconCallback,
        *, initial_atlas: str = "", initial_index: int = 0,
        drop_targets: Mapping[tk.Misc, IconCallback] | None = None,
        required_sizes: Iterable[int] = (),
        size_match: Literal["all", "any"] = "all",
    ) -> None:
        sizes = frozenset(required_sizes)
        if size_match not in ("all", "any") or any(type(size) is not int or size <= 0 for size in sizes):
            raise ValueError("Provide positive integer icon sizes and choose size_match='all' or 'any'.")
        super().__init__(parent)
        self.title("Choose an icon")
        self.transient(parent.winfo_toplevel())
        self.minsize(890, 500)
        self.geometry("950x680")
        self.mod, self.assets = mod, assets
        self.on_select = on_select
        self.drop_targets = dict(drop_targets or {})
        self.result = None
        self.current_atlas = initial_atlas
        self.index = None
        self.can_choose = False
        self.capacity = 0
        self.drag_origin = None
        self.dragging = False
        self.grid_images = []
        self.detail_images = []
        self.details_job = None
        self.sources = defaultdict(set)
        self.sizes = defaultdict(set)
        if "IconTextureAtlases" in mod.tables:
            for row in mod.rows("IconTextureAtlases"):
                name, size = row.field("Atlas"), row.field("IconSize")
                if name and size.isdecimal() and int(size) > 0:
                    self.sizes[name].add(int(size))
                    self.sources[name].add(row.field("Filename").casefold())
        self.atlas_names = sorted(
            (name for name, available in self.sizes.items()
             if not sizes or (sizes <= available if size_match == "all" else bool(sizes & available))),
            key=str.casefold,
        )

        self.columnconfigure(1, weight=1)
        self.rowconfigure(0, weight=1)
        left = ttk.Frame(self, padding=10)
        left.grid(row=0, column=0, sticky="nsew")
        left.rowconfigure(2, weight=1)
        ttk.Label(left, text="Search atlases").grid(row=0, column=0, sticky="w")
        if sizes:
            description = ", ".join(map(str, sorted(sizes)))
            ttk.Label(left, text=f"Sizes ({size_match}): {description} px").grid(row=3, column=0, sticky="w")
        self.query = tk.StringVar(self)
        search = ttk.Entry(left, textvariable=self.query)
        search.grid(row=1, column=0, columnspan=2, sticky="ew", pady=(3, 6))
        self.listbox = tk.Listbox(left, width=35, exportselection=False)
        self.listbox.grid(row=2, column=0, sticky="nsew")
        scroll = ttk.Scrollbar(left, command=self.listbox.yview)
        scroll.grid(row=2, column=1, sticky="ns")
        self.listbox.configure(yscrollcommand=scroll.set)
        self.listbox.bind("<<ListboxSelect>>", self.atlas_selected)
        self.query.trace_add("write", self.filter_atlases)

        right = ttk.Frame(self, padding=10)
        right.grid(row=0, column=1, sticky="nsew")
        right.rowconfigure(1, weight=1)
        right.columnconfigure(0, weight=1)
        self.heading = ttk.Label(right)
        self.heading.grid(row=0, column=0, sticky="w", pady=(0, 5))
        self.canvas = tk.Canvas(right, width=COLUMNS * CELL, height=270,
                                background="#232b38", highlightthickness=0, takefocus=True)
        self.canvas.grid(row=1, column=0, sticky="nsew")
        grid_scroll = ttk.Scrollbar(right, command=self.canvas.yview)
        grid_scroll.grid(row=1, column=1, sticky="ns")
        self.canvas.configure(yscrollcommand=grid_scroll.set)
        self.canvas.bind("<MouseWheel>", lambda e: self.canvas.yview_scroll(-int(e.delta / 120), "units"))
        self.canvas.bind("<ButtonPress-1>", self.press)
        self.canvas.bind("<B1-Motion>", self.motion)
        self.canvas.bind("<ButtonRelease-1>", self.release)
        self.canvas.bind("<Double-Button-1>", lambda _: self.choose())
        for key, step in (("Left", -1), ("Right", 1), ("Up", -COLUMNS), ("Down", COLUMNS)):
            self.canvas.bind(f"<{key}>", lambda _, delta=step: self.move_selection(delta))
        self.canvas.bind("<Return>", lambda _: self.choose())
        self.details = ttk.Frame(right)
        self.details.grid(row=2, column=0, sticky="w", pady=(8, 6))
        self.status = ttk.Label(right, wraplength=565)
        self.status.grid(row=3, column=0, sticky="w")
        self.use_button = ttk.Button(right, text="Use icon", command=self.choose)
        self.use_button.grid(row=4, column=0, sticky="e", pady=(5, 0))
        self.bind("<Escape>", lambda _: self.destroy())
        search.focus_set()

        self.filter_atlases()
        if initial_atlas in self.atlas_names:
            self.show_atlas(initial_atlas, initial_index)

    def filter_atlases(self, *_args) -> None:
        terms = self.query.get().casefold().split()
        self.filtered = [
            name for name in self.atlas_names
            if all(word in name.casefold() or any(word in path for path in self.sources[name])
                   for word in terms)
        ]
        self.listbox.delete(0, "end")
        for name in self.filtered:
            self.listbox.insert("end", name)
        if self.current_atlas in self.filtered:
            position = self.filtered.index(self.current_atlas)
            self.listbox.selection_set(position)
            self.listbox.see(position)
        elif self.filtered:
            self.listbox.selection_set(0)
            self.show_atlas(self.filtered[0])
        else:
            self.show_atlas("")

    def atlas_selected(self, _event=None) -> None:
        selection = self.listbox.curselection()
        if selection and self.filtered[selection[0]] != self.current_atlas:
            self.show_atlas(self.filtered[selection[0]])

    @staticmethod
    def thumbnail(image: Image.Image, limit: int) -> Image.Image:
        ratio = min(1, limit / max(image.size))
        return image.resize((max(1, round(image.width * ratio)), max(1, round(image.height * ratio))), Image.Resampling.LANCZOS)

    def load(self, variant: IconAtlasVariant, index: int) -> Image.Image | None:
        region = variant.region(index)
        return self.assets.load_icon(region) if region else None

    def show_atlas(self, name: str, initial_index: int = 0) -> None:
        self.current_atlas = name
        self.variants = {}
        self.errors = {}
        self.canvas.delete("all")
        self.grid_images.clear()
        for size in sorted(self.sizes.get(name, ())):
            try:
                variant = self.mod.icon_atlas_variant(name, size)
                if variant:
                    self.variants[size] = variant
            except ValueError as error:
                self.errors[size] = str(error)
        self.capacity = max((variant.capacity for variant in self.variants.values()), default=0)
        grid = None
        for size in sorted(self.variants, key=lambda n: (abs(n - 64), n)):
            try:
                self.load(self.variants[size], 0)
            except LOAD_ERRORS:
                continue
            grid = self.variants[size]
            break
        for index in range(self.capacity):
            y, x = divmod(index, COLUMNS)
            left, top = x * CELL, y * CELL
            if grid is not None:
                try:
                    icon = self.load(grid, index)
                except LOAD_ERRORS:
                    icon = None
                if icon is not None and icon.getchannel("A").getbbox():
                    photo = ImageTk.PhotoImage(self.thumbnail(icon, 53), master=self)
                    self.grid_images.append(photo)
                    self.canvas.create_image(left + CELL // 2, top + 28, image=photo)
            self.canvas.create_text(left + CELL // 2, top + 63, text=str(index), fill="#e2e8f0")
        self.heading.configure(text=f"{name} · Grid preview {grid.size} px" if grid else
                               f"{name} · Sheet unavailable" if name else "No matching atlases")
        rows = (self.capacity + COLUMNS - 1) // COLUMNS
        self.canvas.configure(scrollregion=(0, 0, COLUMNS * CELL, rows * CELL))
        self.canvas.yview_moveto(0)
        if self.details_job is not None:
            self.after_cancel(self.details_job)
        self.index = None
        self.can_choose = False
        self.use_button.state(["disabled"])
        for widget in self.details.winfo_children():
            widget.destroy()
        self.detail_images.clear()
        self.status.configure(text="Loading size previews…" if self.capacity else "No matching atlases.")
        index = initial_index if 0 <= initial_index < self.capacity else 0
        self.details_job = self.after_idle(self.load_initial_details, index)
        if rows and initial_index > 0:
            self.canvas.yview_moveto((initial_index // COLUMNS) / rows)

    def select(self, index: int) -> None:
        if self.details_job is not None:
            self.after_cancel(self.details_job)
            self.details_job = None
        self.index = index if 0 <= index < self.capacity else None
        self.can_choose = False
        self.canvas.delete("selection")
        for widget in self.details.winfo_children():
            widget.destroy()
        self.detail_images.clear()
        if self.index is not None:
            y, x = divmod(self.index, COLUMNS)
            self.canvas.create_rectangle(x * CELL + 1, y * CELL + 1, (x + 1) * CELL - 1,
                                         (y + 1) * CELL - 1, outline="#ffc968", width=2, tags="selection")
            ttk.Label(self.details, text=f"Slot {self.index}").grid(row=0, column=0, sticky="w")
            for column, size in enumerate(sorted(set(self.variants) | self.errors.keys())):
                row, col = divmod(column, 7)
                preview = ttk.Frame(self.details, padding=(0, 0, 5, 4))
                preview.grid(row=row + 1, column=col, sticky="n")
                ttk.Label(preview, text=f"{size} × {size}").pack()
                try:
                    icon = self.load(self.variants[size], self.index) if size in self.variants else None
                    if icon is not None:
                        self.can_choose |= icon.getchannel("A").getbbox() is not None
                        photo = ImageTk.PhotoImage(self.thumbnail(icon, 68), master=self)
                        self.detail_images.append(photo)
                        ttk.Label(preview, image=photo).pack()
                    else:
                        ttk.Label(preview, text="Unavailable").pack()
                except LOAD_ERRORS:
                    ttk.Label(preview, text="Unavailable").pack()
        self.use_button.state(["!disabled"] if self.can_choose else ["disabled"])
        if self.can_choose:
            hint = "Double-click to use this icon."
            if self.drop_targets:
                hint += " You can also drag it to the editor’s icon field."
        else:
            hint = next(iter(self.errors.values()), "Choose an atlas and a slot with an available image.")
        self.status.configure(text=hint)

    def load_initial_details(self, index: int) -> None:
        self.details_job = None
        self.select(index)

    def destroy(self) -> None:
        if self.details_job is not None:
            self.after_cancel(self.details_job)
            self.details_job = None
        super().destroy()

    def move_selection(self, step: int) -> str:
        if self.index is not None:
            index = max(0, min(self.capacity - 1, self.index + step))
            self.select(index)
            top = index // COLUMNS * CELL
            if not self.canvas.canvasy(0) <= top <= self.canvas.canvasy(self.canvas.winfo_height() - CELL):
                rows = (self.capacity + COLUMNS - 1) // COLUMNS
                self.canvas.yview_moveto(top / (rows * CELL))
        return "break"

    def press(self, event) -> None:
        self.canvas.focus_set()
        x, y = int(self.canvas.canvasx(event.x)) // CELL, int(self.canvas.canvasy(event.y)) // CELL
        if 0 <= x < COLUMNS:
            self.select(y * COLUMNS + x)
        self.drag_origin = (event.x_root, event.y_root) if self.can_choose and 0 <= x < COLUMNS else None

    def motion(self, event) -> None:
        if self.drag_origin and self.drop_targets:
            x, y = self.drag_origin
            if abs(event.x_root - x) + abs(event.y_root - y) > 6:
                self.dragging = True
                self.canvas.configure(cursor="hand2")

    def release(self, event) -> None:
        self.drag_origin = None
        if not self.dragging:
            return
        self.dragging = False
        self.canvas.configure(cursor="")
        target = self.winfo_containing(event.x_root, event.y_root)
        while target is not None:
            if target in self.drop_targets:
                self.choose(self.drop_targets[target])
                return
            target = target.master

    def choose(self, callback: IconCallback | None = None) -> None:
        if self.can_choose and self.index is not None:
            self.result = self.current_atlas, self.index
            (callback or self.on_select)(*self.result)
            self.destroy()
