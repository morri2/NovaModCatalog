"""Edit export settings for any square-cell atlas in ArtAtlasSources."""

import json
import math
import re
import tkinter as tk
from pathlib import Path
from tempfile import NamedTemporaryFile, TemporaryDirectory
from tkinter import filedialog, messagebox, ttk

import numpy as np
from PIL import Image, ImageDraw, ImageOps, ImageTk

if __package__:
    from .mod_util.editor_widgets import ScrollablePanel
    from .promotion_atlas_exporter import (
        EXPORT_DIR, OVERRIDE_SOURCE, SOURCES, YELLOW_ATLAS, atlas_filename,
        atlas_source, render_icon, render_square_icon, save_shifts, shift_image,
        strip_slot_guides, update_atlas_definitions,
    )
else:
    from mod_util.editor_widgets import ScrollablePanel
    from promotion_atlas_exporter import (
        EXPORT_DIR, OVERRIDE_SOURCE, SOURCES, YELLOW_ATLAS, atlas_filename,
        atlas_source, render_icon, render_square_icon, save_shifts, shift_image,
        strip_slot_guides, update_atlas_definitions,
    )


ORIGINAL = "Original"
SLOT_BOUND_COLOR = (255, 0, 0, 255)
BADGE_MODES = {"promotion-square": 32, "promotion-circle": 256}
RESCALE_MODES = ("canvas", "artwork", *BADGE_MODES)


def atlas_key(text: str) -> str:
    key = re.sub(r"[^A-Z0-9]+", "_", text.upper()).strip("_")
    if not key:
        raise ValueError(f"{text!r} does not contain a letter or digit.")
    return key


def default_metadata(source: Path, image_size: tuple[int, int]) -> dict:
    width, height = image_size
    cell = next((size for size in (64, 45, 32, 48, 80, 128, 256)
                 if width % size == height % size == 0), math.gcd(width, height))
    return {
        "atlas": atlas_key(source.stem), "cell_size": cell,
        "strip_red_guides": source == YELLOW_ATLAS,
        "sizes": {str(cell): {"rescale": "canvas"}}, "hue_shifts": {},
    }


def load_metadata(source: Path, image_size: tuple[int, int]) -> dict:
    metadata = default_metadata(source, image_size)
    sidecar = source.with_suffix(".json")
    if sidecar.exists():
        data = json.loads(sidecar.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            raise ValueError("Atlas metadata must be a JSON object.")
        metadata.update(data)
    return metadata


def background_path(name: str, folder: Path) -> Path:
    path = (folder / name).resolve()
    if not path.is_relative_to(folder.resolve()) or path.suffix.casefold() != ".png":
        raise ValueError("Backgrounds must be PNG files inside ArtAtlasSources.")
    return path


def atlas_plan(metadata: dict, image: Image.Image, folder: Path) -> dict:
    cell = metadata["cell_size"]
    if type(cell) is not int or cell <= 0 or image.width % cell or image.height % cell:
        raise ValueError("The source cell size must divide the PNG width and height.")
    if metadata["strip_red_guides"] and cell != 64:
        raise ValueError("Promotion red guides are defined for 64 px source cells.")
    atlas = atlas_key(metadata["atlas"])
    sizes = {}
    for label, rule in metadata["sizes"].items():
        size = int(label)
        if size <= 0 or size in sizes:
            raise ValueError("Export sizes must be distinct positive pixel sizes.")
        rescale = rule.get("rescale", "canvas")
        inset = rule.get("inset", 0)
        source_inset = rule.get("source_inset", 0)
        if rescale not in RESCALE_MODES or type(inset) is not int or not 0 <= inset * 2 < size:
            raise ValueError(f"Check the rescaling mode and inset for {size} px.")
        if type(source_inset) is not int or not 0 <= source_inset * 2 < cell:
            raise ValueError(f"Check the source inset for {size} px.")
        background = rule.get("background")
        if rescale in BADGE_MODES and (cell != 64 or size != BADGE_MODES[rescale] or inset
                                     or source_inset or not background):
            raise ValueError(f"{rescale} requires a 64 px source cell, a {BADGE_MODES[rescale]} px "
                             "export, a background PNG, and zero inset.")
        if background:
            with Image.open(background_path(background, folder)) as badge:
                background = badge.convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
        sizes[size] = (rescale, inset, background, source_inset)
    if not sizes:
        raise ValueError("Add at least one export size.")
    shifts = {atlas: (0, 0, 0)}
    for name, shift in metadata["hue_shifts"].items():
        identifier = f"{atlas.removesuffix('_ATLAS')}_{atlas_key(name)}_ATLAS"
        if (name.casefold() == ORIGINAL.casefold() or identifier in shifts
                or not isinstance(shift, (list, tuple)) or len(shift) != 3
                or not all(isinstance(v, (int, float)) and math.isfinite(v) for v in shift)):
            raise ValueError(f"Invalid or duplicate hue shift {name!r}.")
        shifts[identifier] = tuple(shift)
    return {"cell": cell, "sizes": sizes, "shifts": shifts}


def render_slot(tile: Image.Image, size: int, rule: tuple) -> Image.Image:
    rescale, inset, background, source_inset = rule
    if source_inset:
        tile = tile.crop((source_inset, source_inset, tile.width - source_inset, tile.height - source_inset))
    bounds = tile.getchannel("A").getbbox()
    if bounds is None:
        return Image.new("RGBA", (size, size))
    if rescale == "promotion-square":
        return render_square_icon(tile, background)
    if rescale == "promotion-circle":
        return render_icon(tile, size, background)
    if rescale == "canvas" and not inset and background is None:
        return tile.resize((size, size), Image.Resampling.LANCZOS)
    if rescale == "artwork":
        tile = tile.crop(bounds)
    available = size - 2 * inset
    factor = min(available / tile.width, available / tile.height)
    symbol = tile.resize((max(1, round(tile.width * factor)), max(1, round(tile.height * factor))),
                         Image.Resampling.LANCZOS)
    result = background.copy() if background else Image.new("RGBA", (size, size))
    result.alpha_composite(symbol, ((size - symbol.width) // 2, (size - symbol.height) // 2))
    return result


def draw_slot_bounds(image: Image.Image, cell: int) -> Image.Image:
    marked = image.copy()
    draw = ImageDraw.Draw(marked)
    for y in range(0, image.height, cell):
        for x in range(0, image.width, cell):
            draw.rectangle((x, y, x + cell - 1, y + cell - 1), outline=SLOT_BOUND_COLOR)
    return marked


def remove_slot_bounds(image: Image.Image, cell: int) -> tuple[Image.Image, bool]:
    pixels = np.array(image)
    border = np.zeros((cell, cell), dtype=bool)
    border[[0, -1], :] = True
    border[:, [0, -1]] = True
    marked = False
    for y in range(0, image.height, cell):
        for x in range(0, image.width, cell):
            slot = pixels[y:y + cell, x:x + cell]
            red = (slot == SLOT_BOUND_COLOR).all(axis=2) & border
            if red.sum() > border.sum() // 2:
                slot[red] = 0
                marked = True
    return (Image.fromarray(pixels), True) if marked else (image, False)


def export_atlas(image, metadata, folder, output=EXPORT_DIR, override_source=OVERRIDE_SOURCE, *, replace=False):
    plan = atlas_plan(metadata, image, folder)
    cell = plan["cell"]
    image, _ = remove_slot_bounds(image, cell)
    if metadata["strip_red_guides"]:
        image = strip_slot_guides(image)
    columns, rows = image.width // cell, image.height // cell
    definitions = [
        {"Atlas": name, "IconSize": str(size), "Filename": atlas_filename(name, size),
         "IconsPerRow": str(columns), "IconsPerColumn": str(rows)}
        for name in plan["shifts"] for size in plan["sizes"]
    ]
    if not replace and any((output / row["Filename"]).exists() for row in definitions):
        raise FileExistsError("One or more DDS exports already exist.")
    mod = atlas_source(override_source)
    update_atlas_definitions(mod, definitions)
    output.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".atlas-export-", dir=output) as temp:
        staged = Path(temp)
        for name, shift in plan["shifts"].items():
            recolored = shift_image(image, shift)
            for size, rule in plan["sizes"].items():
                sheet = Image.new("RGBA", (columns * size, rows * size))
                for y in range(rows):
                    for x in range(columns):
                        tile = recolored.crop((x * cell, y * cell, (x + 1) * cell, (y + 1) * cell))
                        sheet.paste(render_slot(tile, size, rule), (x * size, y * size))
                sheet.save(staged / atlas_filename(name, size))
        for row in definitions:
            name = row["Filename"]
            (staged / name).replace(output / name)
        mod.save()
    return len(definitions)


class AtlasEditor:
    def __init__(self, root: tk.Tk, folder: Path = SOURCES) -> None:
        self.root, self.folder = root, folder
        self.source = None
        self.changed = False
        self.source_changed = False
        self.copy_from = None
        self.selected = (0, 0)
        self.filename = tk.StringVar(root)
        self.atlas = tk.StringVar(root)
        self.cell = tk.StringVar(root)
        self.guides = tk.BooleanVar(root)
        self.show_slot_bounds = tk.BooleanVar(root)
        self.view = tk.StringVar(root, value=ORIGINAL)
        self.status = tk.StringVar(root)
        root.title("Art Atlas Editor")
        root.geometry("1000x720")
        root.columnconfigure(0, weight=1)
        root.rowconfigure(2, weight=1)
        root.protocol("WM_DELETE_WINDOW", self.close)

        toolbar = ttk.Frame(root, padding=8)
        toolbar.grid(row=0, column=0, sticky="ew")
        self.files = ttk.Combobox(toolbar, textvariable=self.filename, state="readonly", width=33)
        self.files.pack(side="left")
        self.files.bind("<<ComboboxSelected>>", self.open_selected)
        ttk.Button(toolbar, text="Refresh PNG list", command=self.refresh_files).pack(side="left", padx=5)
        ttk.Button(toolbar, text="Save metadata", command=self.save).pack(side="left", padx=5)
        self.copy_button = ttk.Button(toolbar, text="Duplicate icon…", command=self.start_copy)
        self.copy_button.pack(side="left", padx=5)
        ttk.Button(toolbar, text="Save source PNG", command=self.save_source).pack(side="left", padx=5)
        ttk.Button(toolbar, text="Export DDS", command=self.export).pack(side="left", padx=5)
        controls = ttk.Frame(root, padding=(8, 0, 8, 8))
        controls.grid(row=1, column=0, sticky="ew")
        ttk.Label(controls, text="Atlas ID").pack(side="left")
        ttk.Entry(controls, textvariable=self.atlas, width=28).pack(side="left", padx=5)
        ttk.Label(controls, text="Source cell (px)").pack(side="left")
        ttk.Entry(controls, textvariable=self.cell, width=5).pack(side="left", padx=5)
        ttk.Checkbutton(controls, text="Strip promotion guides", variable=self.guides).pack(side="left")
        ttk.Checkbutton(controls, text="Show slot bounds", variable=self.show_slot_bounds,
                        command=self.toggle_bounds).pack(side="left", padx=8)
        self.views = ttk.Combobox(controls, textvariable=self.view, state="readonly", width=17)
        self.views.pack(side="right")
        self.views.bind("<<ComboboxSelected>>", self.refresh_preview)

        body = ttk.Panedwindow(root, orient="horizontal")
        body.grid(row=2, column=0, sticky="nsew", padx=8)
        left = ttk.Frame(body)
        left.columnconfigure(0, weight=1)
        left.rowconfigure(0, weight=1)
        self.canvas = tk.Canvas(left, width=570, background="#232b38", highlightthickness=0)
        self.canvas.grid(sticky="nsew")
        for axis, row, col, sticky in (("x", 1, 0, "ew"), ("y", 0, 1, "ns")):
            bar = ttk.Scrollbar(left, orient="horizontal" if axis == "x" else "vertical",
                                command=getattr(self.canvas, f"{axis}view"))
            bar.grid(row=row, column=col, sticky=sticky)
            self.canvas.configure(**{f"{axis}scrollcommand": bar.set})
        self.canvas.bind("<Button-1>", self.click)
        for key, dx, dy in (("Left", -1, 0), ("Right", 1, 0), ("Up", 0, -1), ("Down", 0, 1)):
            self.canvas.bind(f"<{key}>", lambda _, x=dx, y=dy: self.nudge_icon(x, y))
        self.canvas.bind("<MouseWheel>", lambda e: self.canvas.yview_scroll(-int(e.delta / 120), "units"))
        body.add(left, weight=3)

        right = ttk.Frame(body, padding=(8, 0))
        body.add(right, weight=1)
        ttk.Label(right, text="Export sizes").pack(anchor="w")
        self.rules = ttk.Treeview(right, columns=("size", "rescale", "source_inset", "inset", "background"),
                                  show="headings", height=5, selectmode="browse")
        for name, label, width in (
            ("size", "Size", 45), ("rescale", "Rescale", 100), ("source_inset", "Source inset", 80),
            ("inset", "Output inset", 80), ("background", "Background", 116),
        ):
            self.rules.heading(name, text=label)
            self.rules.column(name, width=width)
        self.rules.pack(fill="x")
        self.rules.bind("<Double-Button-1>", lambda _: self.edit_size(edit=True))
        actions = ttk.Frame(right)
        actions.pack(fill="x", pady=5)
        ttk.Button(actions, text="Add size…", command=self.edit_size).pack(side="left")
        ttk.Button(actions, text="Edit…", command=lambda: self.edit_size(edit=True)).pack(side="left")
        ttk.Button(actions, text="Remove", command=self.remove_size).pack(side="left")
        ttk.Button(right, text="Hue shifts…", command=self.edit_shifts).pack(anchor="w", pady=5)
        self.detail = ttk.Label(right)
        self.detail.pack(anchor="w")
        nudge = ttk.Frame(right)
        nudge.pack(anchor="w", pady=4)
        ttk.Label(nudge, text="Nudge 1 px").pack(side="left", padx=(0, 5))
        for arrow, dx, dy in (("←", -1, 0), ("→", 1, 0), ("↑", 0, -1), ("↓", 0, 1)):
            ttk.Button(nudge, text=arrow, width=3, command=lambda x=dx, y=dy: self.nudge_icon(x, y)).pack(side="left")
        self.preview_panel = ScrollablePanel(right)
        self.preview_panel.pack(fill="both", expand=True)
        ttk.Label(root, textvariable=self.status, padding=8).grid(row=3, column=0, sticky="w")
        for variable in (self.atlas, self.cell, self.guides):
            variable.trace_add("write", self.settings_changed)
        self.refresh_files()
        if YELLOW_ATLAS.name in self.files["values"]:
            self.filename.set(YELLOW_ATLAS.name)
        elif self.files["values"]:
            self.files.current(0)
        self.open_selected()

    def refresh_files(self):
        self.files["values"] = sorted(p.name for p in self.folder.iterdir()
                                      if p.is_file() and p.suffix.lower() == ".png")

    def settings_changed(self, *_):
        if self.source is not None:
            self.cancel_copy()
            self.changed = True
            self.refresh_preview()

    def discard(self):
        return not (self.changed or self.source_changed) or messagebox.askyesno(
            "Unsaved atlas", "Discard unsaved source PNG edits and atlas settings?", parent=self.root
        )

    def close(self):
        if self.discard():
            self.root.destroy()

    def open_selected(self, _event=None):
        if not self.filename.get():
            return
        path = self.folder / self.filename.get()
        if not self.discard():
            self.filename.set(self.source.name)
            return
        try:
            with Image.open(path) as source:
                image = source.convert("RGBA")
            metadata = load_metadata(path, image.size)
            plan = atlas_plan(metadata, image, self.folder)
            image, marked = remove_slot_bounds(image, plan["cell"])
        except (OSError, ValueError, TypeError, KeyError, AttributeError) as error:
            self.status.set(str(error))
            self.filename.set(self.source.name if self.source else "")
            return
        self.source = None
        self.image, self.metadata = image, metadata
        self.atlas.set(metadata["atlas"])
        self.cell.set(metadata["cell_size"])
        self.guides.set(metadata["strip_red_guides"])
        self.show_slot_bounds.set(marked)
        self.source = path
        self.changed = False
        self.source_changed = False
        self.cancel_copy()
        self.selected = (0, 0)
        self.view.set(ORIGINAL)
        self.refresh_settings()

    def config(self):
        return {**self.metadata, "atlas": self.atlas.get(), "cell_size": int(self.cell.get()),
                "strip_red_guides": self.guides.get()}

    def toggle_bounds(self):
        if self.source is not None:
            self.source_changed = True
            self.refresh_preview()

    def refresh_settings(self):
        self.rules.delete(*self.rules.get_children())
        for size, rule in sorted(self.metadata["sizes"].items(), key=lambda item: int(item[0])):
            self.rules.insert("", "end", iid=size, values=(
                size, rule.get("rescale", "canvas"), rule.get("source_inset", 0),
                rule.get("inset", 0), rule.get("background", "")
            ))
        self.views["values"] = (ORIGINAL, *self.metadata["hue_shifts"])
        if self.view.get() not in self.views["values"]:
            self.view.set(ORIGINAL)
        self.refresh_preview()

    def refresh_preview(self, _event=None):
        if self.source is None:
            return
        try:
            config = self.config()
            plan = atlas_plan(config, self.image, self.folder)
            cell = plan["cell"]
        except (OSError, ValueError, TypeError) as error:
            self.status.set(str(error))
            return
        x, y = self.selected
        x, y = min(x // cell * cell, self.image.width - cell), min(y // cell * cell, self.image.height - cell)
        self.selected = x, y
        clean = strip_slot_guides(self.image) if config["strip_red_guides"] else self.image
        shift = config["hue_shifts"].get(self.view.get(), (0, 0, 0))
        shown = self.image if self.view.get() == ORIGINAL else shift_image(clean, shift)
        if self.show_slot_bounds.get():
            shown = draw_slot_bounds(shown, cell)
        self.photo = ImageTk.PhotoImage(shown, master=self.root)
        self.canvas.delete("all")
        self.canvas.create_image(0, 0, image=self.photo, anchor="nw")
        self.canvas.create_rectangle(x, y, x + cell, y + cell, outline="#ffcc66", width=2)
        self.canvas.configure(scrollregion=(0, 0, *shown.size))
        slot = (y // cell) * (shown.width // cell) + x // cell
        self.detail.configure(text=f"Slot {slot} · {self.view.get()}")
        tile = shift_image(clean.crop((x, y, x + cell, y + cell)), shift)
        for child in self.preview_panel.content.winfo_children():
            child.destroy()
        self.previews = []
        for size, rule in sorted(plan["sizes"].items()):
            icon = render_slot(tile, size, rule)
            icon.thumbnail((120, 120))
            photo = ImageTk.PhotoImage(icon, master=self.root)
            self.previews.append(photo)
            ttk.Label(self.preview_panel.content, image=photo, text=f"{size} × {size}",
                      compound="bottom").pack(anchor="w", pady=3)
        self.status.set(f"{self.source.name} · {shown.width // cell} × {shown.height // cell} slots")

    def click(self, event):
        x, y = int(self.canvas.canvasx(event.x)), int(self.canvas.canvasy(event.y))
        if self.source is not None and 0 <= x < self.image.width and 0 <= y < self.image.height:
            self.canvas.focus_set()
            if self.copy_from is not None:
                self.copy_icon(x, y)
                return
            self.selected = x, y
            self.refresh_preview()

    def cancel_copy(self):
        self.copy_from = None
        self.copy_button.configure(text="Duplicate icon…")
        self.canvas.configure(cursor="")

    def nudge_icon(self, dx: int, dy: int) -> str:
        if self.source is None:
            return "break"
        try:
            cell = int(self.cell.get())
            if cell <= 0 or self.image.width % cell or self.image.height % cell:
                raise ValueError
            if self.guides.get() and cell != 64:
                raise ValueError
        except ValueError:
            self.status.set("Set a valid source cell size before nudging.")
            return "break"
        x, y = self.selected
        clean = strip_slot_guides(self.image) if self.guides.get() else self.image
        tile = clean.crop((x, y, x + cell, y + cell))
        bounds = tile.getchannel("A").getbbox()
        if bounds is None:
            self.status.set("Select a filled slot to nudge.")
            return "break"
        left, top, right, bottom = bounds
        if left + dx < 0 or top + dy < 0 or right + dx > cell or bottom + dy > cell:
            self.status.set("The icon is at the slot edge.")
            return "break"
        moved = Image.new("RGBA", (cell, cell))
        moved.paste(tile, (dx, dy))
        self.image.paste(moved, (x, y))
        self.cancel_copy()
        self.source_changed = True
        self.refresh_preview()
        self.status.set("Moved icon by 1 px. Use Save source PNG to keep the edit.")
        return "break"

    def start_copy(self):
        if self.copy_from is not None:
            self.cancel_copy()
            self.refresh_preview()
            return
        if self.source is None:
            return
        try:
            config = self.config()
            cell = atlas_plan(config, self.image, self.folder)["cell"]
        except (OSError, ValueError, TypeError) as error:
            self.status.set(str(error))
            return
        x, y = self.selected
        clean = strip_slot_guides(self.image) if config["strip_red_guides"] else self.image
        tile = clean.crop((x, y, x + cell, y + cell))
        if tile.getbbox() is None:
            self.status.set("Select a filled slot to duplicate.")
            return
        self.copy_from = (self.selected, cell, tile)
        self.copy_button.configure(text="Cancel duplicate")
        self.canvas.configure(cursor="crosshair")
        self.status.set("Click the destination slot.")

    def copy_icon(self, x, y):
        origin, cell, tile = self.copy_from
        destination = x // cell * cell, y // cell * cell
        if origin == destination:
            self.status.set("Choose a different destination slot.")
            return
        x, y = destination
        clean = strip_slot_guides(self.image) if self.guides.get() else self.image
        if (clean.crop((x, y, x + cell, y + cell)).getbbox() and not messagebox.askyesno(
                "Replace icon", "Replace the icon in this slot?", parent=self.root)):
            return
        self.image.paste(tile, destination)
        self.selected = destination
        self.source_changed = True
        self.cancel_copy()
        self.refresh_preview()
        self.status.set("Icon duplicated. Use Save source PNG to keep the edit.")

    def save_source(self):
        if self.source is None or not self.source_changed:
            self.status.set("No unsaved source PNG edits.")
            return
        try:
            image = self.image
            if self.show_slot_bounds.get():
                cell = int(self.cell.get())
                if cell <= 0 or image.width % cell or image.height % cell:
                    raise ValueError("Set a valid source cell size before saving guides.")
                alpha = np.asarray(image.getchannel("A"))
                if any(np.any(edge) for edge in
                       (alpha[::cell], alpha[cell - 1::cell], alpha[:, ::cell], alpha[:, cell - 1::cell])):
                    raise ValueError("Artwork touches a slot edge. Move it inward or turn off bounds before saving.")
                image = draw_slot_bounds(image, cell)
            with NamedTemporaryFile(dir=self.source.parent, suffix=".png", delete=False) as file:
                temporary = Path(file.name)
            try:
                image.save(temporary)
                temporary.replace(self.source)
            finally:
                temporary.unlink(missing_ok=True)
        except (OSError, ValueError) as error:
            self.status.set(str(error))
            return
        self.source_changed = False
        self.status.set(f"Saved {self.source.name}")

    def edit_size(self, *, edit=False):
        selected = self.rules.selection()
        if self.source is None or (edit and not selected):
            return
        old = selected[0] if edit else None
        rule = self.metadata["sizes"].get(old, {})
        dialog = tk.Toplevel(self.root)
        dialog.title("Export size")
        dialog.transient(self.root)
        dialog.grab_set()
        panel = ttk.Frame(dialog, padding=10)
        panel.pack()
        size = tk.StringVar(dialog, value=old or "")
        mode = tk.StringVar(dialog, value=rule.get("rescale", "canvas"))
        inset = tk.StringVar(dialog, value=rule.get("inset", 0))
        source_inset = tk.StringVar(dialog, value=rule.get("source_inset", 0))
        bg = tk.StringVar(dialog, value=rule.get("background", ""))
        for row, (label, var) in enumerate((
            ("Size (px)", size), ("Rescale", mode), ("Output inset (px)", inset),
            ("Source inset (px)", source_inset), ("Background PNG", bg)
        )):
            ttk.Label(panel, text=label).grid(row=row, column=0, sticky="w", padx=(0, 6), pady=3)
            control = (ttk.Combobox(panel, textvariable=var, values=RESCALE_MODES, state="readonly")
                       if var is mode else ttk.Entry(panel, textvariable=var, width=34))
            control.grid(row=row, column=1, sticky="ew")

        def browse():
            filename = filedialog.askopenfilename(parent=dialog, initialdir=self.folder,
                                                  filetypes=[("PNG", "*.png")])
            if filename:
                try:
                    bg.set(Path(filename).resolve().relative_to(self.folder.resolve()).as_posix())
                except ValueError:
                    messagebox.showerror("Background PNG", "Choose a PNG inside ArtAtlasSources.", parent=dialog)

        def apply():
            try:
                key = str(int(size.get()))
                sizes = dict(self.metadata["sizes"])
                if key != old and key in sizes:
                    raise ValueError(f"{key} px already exists.")
                if old:
                    del sizes[old]
                sizes[key] = {"rescale": mode.get(), "inset": int(inset.get()),
                              "source_inset": int(source_inset.get()), "background": bg.get()}
                atlas_plan({**self.config(), "sizes": sizes}, self.image, self.folder)
            except (OSError, ValueError) as error:
                messagebox.showerror("Export size", str(error), parent=dialog)
                return
            self.metadata["sizes"] = sizes
            self.changed = True
            dialog.destroy()
            self.refresh_settings()

        ttk.Button(panel, text="Browse…", command=browse).grid(row=4, column=2, padx=4)
        ttk.Label(panel, text="Source inset trims the cell before resize. Output inset leaves padding.").grid(
            row=5, column=0, columnspan=3, sticky="w", pady=4
        )
        ttk.Button(panel, text="Apply", command=apply).grid(row=6, column=1, sticky="e")

    def remove_size(self):
        selected = self.rules.selection()
        if selected and len(self.metadata["sizes"]) > 1:
            del self.metadata["sizes"][selected[0]]
            self.changed = True
            self.refresh_settings()

    def edit_shifts(self):
        if self.source is None:
            return
        try:
            config = self.config()
            atlas_plan(config, self.image, self.folder)
        except (OSError, ValueError) as error:
            self.status.set(str(error))
            return
        shifts = dict(self.metadata["hue_shifts"])
        dialog = tk.Toplevel(self.root)
        dialog.title("Atlas hue shifts")
        dialog.transient(self.root)
        dialog.grab_set()
        panel = ttk.Frame(dialog, padding=10)
        panel.pack(fill="both")
        saved = ttk.Combobox(panel, state="readonly", values=tuple(shifts))
        saved.grid(row=0, column=0, columnspan=2, sticky="ew")
        name = tk.StringVar(dialog)
        ttk.Label(panel, text="Shift name").grid(row=1, column=0, sticky="w")
        ttk.Entry(panel, textvariable=name).grid(row=1, column=1, sticky="ew")
        values = [tk.DoubleVar(dialog) for _ in range(3)]
        readouts = [tk.StringVar(dialog) for _ in range(3)]
        preview = ttk.Label(panel)
        preview.grid(row=5, column=0, columnspan=2, pady=4)

        clean = strip_slot_guides(self.image) if config["strip_red_guides"] else self.image

        def render(_value=None):
            shift = tuple(var.get() for var in values)
            hue, saturation, value = shift
            readouts[0].set(f"Hue {hue / 3.6:+.1f}% ({hue:+.1f}°)")
            readouts[1].set(f"Saturation {saturation:+.1f} pp")
            readouts[2].set(f"Value {value:+.1f} pp")
            cell = int(self.cell.get())
            x, y = self.selected
            tile = shift_image(clean.crop((x, y, x + cell, y + cell)), shift)
            tile.thumbnail((112, 112))
            preview.photo = ImageTk.PhotoImage(tile, master=dialog)
            preview.configure(image=preview.photo)

        for row, (value, label, limit) in enumerate(zip(values, readouts, (180, 100, 100)), 2):
            ttk.Label(panel, textvariable=label, width=22).grid(row=row, column=0, sticky="w")
            ttk.Scale(panel, from_=-limit, to=limit, orient="horizontal",
                      length=230, variable=value, command=render).grid(row=row, column=1)

        def load(_event=None):
            key = saved.get()
            name.set(key)
            for var, value in zip(values, shifts[key]):
                var.set(value)
            render()

        def store():
            key = name.get().strip()
            try:
                if key.casefold() == ORIGINAL.casefold():
                    raise ValueError("Original is reserved for the source colors.")
                updated = {**shifts, key: tuple(var.get() for var in values)}
                atlas_plan({**self.config(), "hue_shifts": updated}, self.image, self.folder)
            except (OSError, ValueError) as error:
                messagebox.showerror("Hue shift", str(error), parent=dialog)
                return
            shifts.update(updated)
            saved.configure(values=tuple(shifts))
            saved.set(key)

        def import_shifts():
            path = filedialog.askopenfilename(parent=dialog, initialdir=self.folder,
                                              filetypes=[("HSV settings", "*.json")])
            if not path:
                return
            try:
                data = json.loads(Path(path).read_text(encoding="utf-8-sig"))
                if not isinstance(data, dict):
                    raise ValueError("Choose a JSON file with named HSV shifts.")
                imported = data.get("hue_shifts", data)
                if not isinstance(imported, dict) or not imported:
                    raise ValueError("The JSON file has no named HSV shifts.")
                updated = {**shifts, **imported}
                atlas_plan({**config, "hue_shifts": updated}, self.image, self.folder)
            except (OSError, ValueError, TypeError) as error:
                messagebox.showerror("Import shifts", str(error), parent=dialog)
                return
            conflicts = [key for key, shift in imported.items()
                         if key in shifts and tuple(shifts[key]) != tuple(shift)]
            if conflicts and not messagebox.askyesno(
                "Replace shifts", f"Replace these shifts? {', '.join(conflicts)}", parent=dialog
            ):
                return
            shifts.update(imported)
            saved.configure(values=tuple(shifts))
            saved.set(next(iter(imported)))
            load()

        def remove():
            shifts.pop(saved.get(), None)
            saved.configure(values=tuple(shifts))
            saved.set("")
            name.set("")

        def apply():
            if shifts != self.metadata["hue_shifts"]:
                self.metadata["hue_shifts"] = shifts
                self.changed = True
            dialog.destroy()
            self.refresh_settings()

        saved.bind("<<ComboboxSelected>>", load)
        ttk.Button(panel, text="Import shifts…", command=import_shifts).grid(row=0, column=2, padx=(6, 0))
        ttk.Button(panel, text="Save shift", command=store).grid(row=6, column=0, sticky="w")
        ttk.Button(panel, text="Remove selected", command=remove).grid(row=6, column=1, sticky="w")
        ttk.Button(panel, text="Apply shifts", command=apply).grid(row=6, column=1, sticky="e")
        if shifts:
            saved.set(self.view.get() if self.view.get() in shifts else next(iter(shifts)))
            load()
        else:
            render()

    def save(self):
        if self.source is None:
            return
        try:
            config = self.config()
            atlas_plan(config, self.image, self.folder)
            path = self.source.with_suffix(".json")
            save_shifts(path, config)
        except (OSError, ValueError) as error:
            self.status.set(str(error))
        else:
            self.changed = False
            self.status.set(f"Saved {path.name}")

    def export(self):
        if self.source is None:
            return
        try:
            config = self.config()
            try:
                count = export_atlas(self.image, config, self.folder)
            except FileExistsError:
                if not messagebox.askyesno("Replace DDS sheets", "Replace matching atlas exports?",
                                           parent=self.root):
                    return
                count = export_atlas(self.image, config, self.folder, replace=True)
        except (OSError, ValueError, KeyError) as error:
            self.status.set(str(error))
        else:
            self.status.set(f"Exported {count} DDS sheets and updated OverrideSource/GameData/Art.xml.")


def main():
    root = tk.Tk()
    AtlasEditor(root)
    root.mainloop()


if __name__ == "__main__":
    main()
