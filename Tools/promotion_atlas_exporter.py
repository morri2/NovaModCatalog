"""Tune, save, preview and export HSV shifts for the yellow promotion atlas."""

import csv
import json
import math
import re
import tkinter as tk
from pathlib import Path
from tempfile import NamedTemporaryFile, TemporaryDirectory
from tkinter import filedialog, messagebox, simpledialog, ttk
from xml.etree import ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw, ImageTk

if __package__:
    from .mod_util.editor_widgets import ScrollablePanel
    from .mod_util.mod_xml import OVERRIDE_SOURCE, ModXml
else:
    from mod_util.editor_widgets import ScrollablePanel
    from mod_util.mod_xml import OVERRIDE_SOURCE, ModXml


ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "ArtAtlasSources"
YELLOW_ATLAS = SOURCES / "NOVA_PROMOTIONS_ATLAS.png"
SLOT_MAP = SOURCES / "yellow_promotion_slots.csv"
SHIFT_FILE = SOURCES / "promotion_hue_shifts.json"
EXPORT_DIR = ROOT / "NovaMod" / "Art" / "NovaModArt"
BACKGROUNDS = SOURCES / "Backgrounds"
SIZE = 64
SQUARE_SOURCE_INSET = 5
SIZES = (256, 64, 45, 32)
GUIDE_COLOR = (255, 0, 0, 255)
# The existing sprites, including translucent edges, fit inside this 44 px area.
GUIDE_INSET = 9
ZOOM_SIZES = (32, 48, 64, 96, 128)
ORIGINAL = "Original"
DRAFT = "Current sliders"
# Fitted offsets are in degrees and percentage points.
PRESETS = {
    "Neutral": (0, 0, 0),
    "Yellow to Red": (-36 * 360 / 255, -64 * 100 / 255, 0),
    "Yellow to Blue": (86 * 360 / 255, -97 * 100 / 255, -24 * 100 / 255),
}


def slot_positions(image: Image.Image):
    for y in range(0, image.height, SIZE):
        for x in range(0, image.width, SIZE):
            yield x, y


def strip_slot_guides(image: Image.Image) -> Image.Image:
    """Clear the reserved one-pixel red guide, retaining any art inside it."""
    guides = []
    for inset in (GUIDE_INSET, 1):  # Also recognize the original full-cell guides.
        guide = np.zeros((SIZE, SIZE), dtype=bool)
        a, b = inset, SIZE - 1 - inset
        guide[[a, b], a:b + 1] = True
        guide[a:b + 1, [a, b]] = True
        guides.append((guide, np.count_nonzero(guide) // 2))
    pixels = np.array(image)
    for x, y in slot_positions(image):
        slot = pixels[y:y + SIZE, x:x + SIZE]
        red = (slot == GUIDE_COLOR).all(axis=2)
        for guide, threshold in guides:
            marked = red & guide
            if np.count_nonzero(marked) > threshold:
                slot[marked] = 0
    return Image.fromarray(pixels)


def draw_slot_guides(image: Image.Image, positions) -> Image.Image:
    result = image.copy()
    draw = ImageDraw.Draw(result)
    a, b = GUIDE_INSET, SIZE - 1 - GUIDE_INSET
    for x, y in positions:
        draw.rectangle((x + a, y + a, x + b, y + b), outline=GUIDE_COLOR)
    return result


def shift_image(image: Image.Image, shift: tuple[float, float, float]) -> Image.Image:
    if not any(shift):
        return image
    hue, saturation, value = shift
    pixels = np.array(image, dtype=np.uint8)
    if not hue and not saturation:
        # Value-only edits can preserve the original RGB ratios exactly.
        rgb = pixels[:, :, :3].astype(float)
        peak = rgb.max(axis=2)
        raised = np.clip(peak + value * 255 / 100, 0, 255)
        ratio = np.divide(raised, peak, out=np.zeros_like(peak), where=peak != 0)
        pixels[:, :, :3] = np.rint(np.where(peak[:, :, None] != 0, rgb * ratio[:, :, None],
                                           raised[:, :, None]))
        return Image.fromarray(pixels)
    hsv = np.asarray(image.convert("HSV"), dtype=float) / 255
    h = (hsv[:, :, 0] + hue / 360) % 1
    s = np.clip(hsv[:, :, 1] + saturation / 100, 0, 1)
    v = np.clip(hsv[:, :, 2] + value / 100, 0, 1)
    # Keep hue fractional through RGB conversion, even between 8-bit HSV steps.
    sectors = (h[:, :, None] * 6 + np.array([5, 3, 1])) % 6
    mix = np.clip(np.minimum(sectors, 4 - sectors), 0, 1)
    pixels[:, :, :3] = np.rint(v[:, :, None] * (1 - s[:, :, None] * mix) * 255)
    return Image.fromarray(pixels)


def atlas_id(name: str) -> str:
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9 _-]{0,39}", name):
        raise ValueError("Start the shift name with a letter and use up to 40 letters, digits, spaces, or hyphens.")
    if name.casefold() in {ORIGINAL.casefold(), DRAFT.casefold()}:
        raise ValueError("Choose a name other than Original or Current sliders.")
    color = re.sub(r"[ -]+", "_", name).upper()
    if "_ON_" in color or color.endswith("_ON"):
        raise ValueError("The name cannot contain the reserved background suffix _ON_.")
    return "NOVA_PROMOTIONS" + ("" if color == "YELLOW" else f"_{color}") + "_ATLAS"


def load_shifts(path: Path) -> dict[str, tuple[float, float, float]]:
    if not path.exists():
        return {}
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise ValueError("The saved shift file must contain named HSV shifts.")
    shifts = {}
    identifiers = set()
    for name, shift in data.items():
        identifier = atlas_id(name)
        if (identifier in identifiers or not isinstance(shift, list) or len(shift) != 3
                or not all(isinstance(v, (int, float)) and math.isfinite(v) for v in shift)):
            raise ValueError(f"Invalid saved shift {name}")
        identifiers.add(identifier)
        shifts[name] = tuple(shift)
    return shifts


def save_shifts(path: Path, shifts: dict) -> None:
    with NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as file:
        temporary = Path(file.name)
    try:
        temporary.write_text(json.dumps(shifts, indent=2) + "\n", encoding="utf-8")
        temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def export_plan(shifts: dict) -> dict:
    colors = {atlas_id(name): shift for name, shift in shifts.items()}
    colors.setdefault(atlas_id("Yellow"), (0, 0, 0))
    return colors


def export_files(plan: dict) -> list[str]:
    return [
        atlas_filename(identifier, size) for identifier in plan for size in SIZES
    ]


def atlas_filename(identifier: str, size: int) -> str:
    return f"{identifier.removesuffix('_ATLAS')}_{size}_ATLAS.dds"


def update_atlas_definitions(mod: ModXml, definitions: list[dict[str, str]]) -> None:
    table = "IconTextureAtlases"
    existing = {}
    for row in mod.rows(table):
        existing.setdefault((row.field("Atlas"), row.field("IconSize")), []).append(row)
    first = next(mod.rows(table), None)
    for fields in definitions:
        matches = existing.get((fields["Atlas"], fields["IconSize"]), [])
        if matches:
            mod.set_fields(matches[0], **fields)
            for duplicate in matches[1:]:
                mod.remove_row(duplicate)
        else:
            row = mod.add_row(table, before=first, **fields)
            ET.indent(row.element, space="\t", level=2)
            row.element.tail = "\n\t\t" if first is not None else "\n\t"


def atlas_source(source: Path) -> ModXml:
    mod = ModXml(source)
    if mod.source_path("IconTextureAtlases").resolve() != (source / "GameData" / "Art.xml").resolve():
        raise ValueError("IconTextureAtlases must be in OverrideSource/GameData/Art.xml.")
    return mod


def render_square_icon(tile: Image.Image, badge: Image.Image) -> Image.Image:
    result = badge.copy()
    inset = SQUARE_SOURCE_INSET
    symbol = tile.crop((inset, inset, tile.width - inset, tile.height - inset))
    result.alpha_composite(symbol.resize(badge.size, Image.Resampling.LANCZOS))
    return result


def render_icon(tile: Image.Image, size: int, badge: Image.Image | None) -> Image.Image:
    if badge is None:
        return tile.resize((size, size), Image.Resampling.LANCZOS)
    left, top, right, bottom = tile.getchannel("A").getbbox()
    center = SIZE // 2
    extent = max(center - left, center - top, right - center, bottom - center)
    symbol_size = min(size, round(size * 0.25 * SIZE / extent))
    symbol = tile.resize((symbol_size, symbol_size), Image.Resampling.LANCZOS)
    result = badge.copy()
    offset = (size - symbol_size) // 2
    result.alpha_composite(symbol, (offset, offset))
    return result


def export_atlases(
    image: Image.Image, shifts: dict, output: Path, *, replace: bool = False,
    override_source: Path = OVERRIDE_SOURCE,
) -> None:
    image = strip_slot_guides(image)
    plan = export_plan(shifts)
    files = export_files(plan)
    if not replace and any((output / name).exists() for name in files):
        raise FileExistsError(f"Promotion atlas export already exists in {output}")
    columns, rows = image.width // SIZE, image.height // SIZE
    mod = atlas_source(override_source)
    definitions = [
        {"Atlas": identifier, "IconSize": str(size), "Filename": atlas_filename(identifier, size),
         "IconsPerRow": str(columns), "IconsPerColumn": str(rows)}
        for identifier in plan for size in SIZES
    ]
    update_atlas_definitions(mod, definitions)
    output.mkdir(parents=True, exist_ok=True)
    badges = {}
    for size in (32, 256):
        with Image.open(BACKGROUNDS / f"Regular{size}.png") as badge:
            badges[size] = badge.convert("RGBA")
    with TemporaryDirectory(prefix=".promotion-shifts-", dir=output) as temp:
        destination = Path(temp)
        for identifier, shift in plan.items():
            recolored = shift_image(image, shift)
            for size in SIZES:
                sheet = Image.new("RGBA", (columns * size, rows * size))
                for y in range(rows):
                    for x in range(columns):
                        tile = recolored.crop((x * SIZE, y * SIZE, (x + 1) * SIZE, (y + 1) * SIZE))
                        if tile.getchannel("A").getbbox():
                            icon = (render_square_icon(tile, badges[32]) if size == 32
                                    else render_icon(tile, size, badges.get(size)))
                            sheet.paste(icon, (x * size, y * size))
                sheet.save(destination / atlas_filename(identifier, size))
        for name in files:
            (destination / name).replace(output / name)
        mod.save()


class ShiftAtlasApp:
    def __init__(
        self, root: tk.Tk, atlas_path: Path = YELLOW_ATLAS, slots_path: Path = SLOT_MAP,
        shift_path: Path = SHIFT_FILE,
    ) -> None:
        self.root = root
        self.shift_path = shift_path
        self.atlas_path = atlas_path
        self.source_changed = False
        self.copy_source = None
        with Image.open(atlas_path) as source:
            self.original = source.convert("RGBA")
        if self.original.width % SIZE or self.original.height % SIZE:
            raise ValueError("The yellow atlas dimensions must be multiples of 64.")
        self.original = strip_slot_guides(self.original)
        self.names = dict.fromkeys(slot_positions(self.original))
        self.empty_slots = {
            (x, y) for x, y in self.names
            if not self.original.crop((x, y, x + SIZE, y + SIZE)).getchannel("A").getbbox()
        }
        if slots_path.is_file():
            with slots_path.open(encoding="utf-8-sig", newline="") as stream:
                for row in csv.DictReader(stream):
                    position = int(row["YellowX"]), int(row["YellowY"])
                    if position in self.names and row["PromotionName"]:
                        names = self.names[position] or []
                        if row["PromotionName"] not in names:
                            names.append(row["PromotionName"])
                        self.names[position] = names
        self.saved = load_shifts(shift_path)
        self.base = PRESETS["Neutral"]
        self.position = None
        self.zoom = ZOOM_SIZES.index(SIZE)
        self.preview_job = None
        self.gallery_images = []
        self.view = tk.StringVar(root, value=DRAFT)
        self.preset = tk.StringVar(root, value="Neutral")
        self.status = tk.StringVar(root)
        self.controls = [tk.DoubleVar(root) for _ in range(3)]

        root.title("Promotion Atlas HSV Editor")
        root.geometry("1000x760")
        root.minsize(830, 500)
        root.protocol("WM_DELETE_WINDOW", self.close)
        root.bind("<Escape>", lambda _: self.cancel_copy())
        root.columnconfigure(0, weight=1)
        root.rowconfigure(0, weight=1)
        frame = ttk.Frame(root, padding=12)
        frame.grid(sticky="nsew")
        frame.columnconfigure(1, weight=1)
        frame.rowconfigure(2, weight=1)

        toolbar = ttk.Frame(frame)
        toolbar.grid(row=0, column=0, columnspan=2, sticky="w")
        ttk.Label(toolbar, text="Atlas view").grid(row=0, column=0, padx=(0, 6))
        self.views = ttk.Combobox(toolbar, textvariable=self.view, state="readonly", width=22)
        self.views.grid(row=0, column=1, padx=(0, 6))
        self.views.bind("<<ComboboxSelected>>", lambda _: self.refresh_atlas())
        ttk.Button(toolbar, text="Load selected shift", command=self.load_selected).grid(row=0, column=2)
        ttk.Button(toolbar, text="Save shift…", command=self.prompt_save).grid(row=0, column=3, padx=6)
        ttk.Button(toolbar, text="Export saved atlases…", command=self.prompt_export).grid(row=0, column=4)
        ttk.Button(toolbar, text="−", width=3, command=lambda: self.change_zoom(-1)).grid(
            row=0, column=5, padx=(8, 2)
        )
        ttk.Button(toolbar, text="+", width=3, command=lambda: self.change_zoom(1)).grid(row=0, column=6)
        self.zoom_label = ttk.Label(toolbar, text="100%")
        self.zoom_label.grid(row=0, column=7, padx=(4, 0))

        tuning = ttk.Frame(frame, padding=(0, 8))
        tuning.grid(row=1, column=0, columnspan=2, sticky="w")
        ttk.Label(tuning, text="HSV preset").grid(row=0, column=0, sticky="w")
        presets = ttk.Combobox(tuning, textvariable=self.preset, values=tuple(PRESETS),
                               state="readonly", width=17)
        presets.grid(row=1, column=0, padx=(0, 10))
        presets.bind("<<ComboboxSelected>>", lambda _: self.load_controls(PRESETS[self.preset.get()]))
        self.control_labels = []
        for index, length in enumerate((300, 170, 170)):
            column = index + 1
            label = ttk.Label(tuning)
            label.grid(row=0, column=column, sticky="w")
            self.control_labels.append(label)
            if index == 0:
                hue_controls = ttk.Frame(tuning)
                hue_controls.grid(row=1, column=column, padx=(0, 10))
                ttk.Button(hue_controls, text="◀", width=2,
                           command=lambda: self.step_hue(-1)).pack(side="left")
                slider = tk.Scale(hue_controls, from_=-50, to=50, resolution=.1, orient="horizontal",
                                  showvalue=False, length=length, variable=self.controls[index],
                                  command=self.queue_preview)
                slider.pack(side="left")
                slider.bind("<Left>", lambda _: self.step_hue(-1))
                slider.bind("<Right>", lambda _: self.step_hue(1))
                ttk.Button(hue_controls, text="▶", width=2,
                           command=lambda: self.step_hue(1)).pack(side="left")
            else:
                slider = ttk.Scale(tuning, from_=-100 if index == 1 else -25, to=25, length=length,
                                   variable=self.controls[index], command=self.queue_preview)
                slider.grid(row=1, column=column, padx=(0, 10))
                if index == 1:
                    self.saturation_slider = slider

        left = ttk.Frame(frame)
        left.grid(row=2, column=0, sticky="ns")
        left.rowconfigure(0, weight=1)
        self.canvas = tk.Canvas(left, width=self.original.width, background="#232b38",
                                highlightthickness=0, scrollregion=(0, 0, *self.original.size))
        self.canvas.grid(row=0, column=0, sticky="ns")
        scroll = ttk.Scrollbar(left, command=self.canvas.yview)
        scroll.grid(row=0, column=1, sticky="ns")
        horizontal = ttk.Scrollbar(left, orient="horizontal", command=self.canvas.xview)
        horizontal.grid(row=1, column=0, sticky="ew")
        self.canvas.configure(yscrollcommand=scroll.set, xscrollcommand=horizontal.set)
        self.canvas.bind("<MouseWheel>", lambda e: self.canvas.yview_scroll(-int(e.delta / 120), "units"))
        self.canvas.bind("<Button-1>", self.click)
        self.atlas_item = self.canvas.create_image(0, 0, anchor="nw")
        self.selection = self.canvas.create_rectangle(0, 0, 0, 0, outline="#ffc968", width=2)

        sidebar = ttk.Frame(frame, padding=(12, 0, 0, 0))
        sidebar.grid(row=2, column=1, sticky="nsew")
        sidebar.columnconfigure(0, weight=1)
        sidebar.rowconfigure(2, weight=1)
        self.selection_title = ttk.Label(sidebar, wraplength=265)
        self.selection_title.grid(row=0, column=0, sticky="w", pady=(0, 6))
        slot_actions = ttk.Frame(sidebar)
        slot_actions.grid(row=1, column=0, sticky="w", pady=(0, 6))
        self.copy_button = ttk.Button(slot_actions, text="Duplicate icon…", command=self.start_copy)
        self.copy_button.pack(side="left")
        self.save_source_button = ttk.Button(slot_actions, text="Save source PNG…",
                                             command=self.save_source, state="disabled")
        self.save_source_button.pack(side="left", padx=(6, 0))
        gallery = ScrollablePanel(sidebar, canvas_options={"width": 260})
        gallery.grid(row=2, column=0, sticky="nsew")
        self.gallery = gallery.content
        ttk.Label(frame, textvariable=self.status, wraplength=770).grid(
            row=3, column=0, columnspan=2, sticky="w", pady=(8, 0)
        )
        self.refresh_view_choices()
        self.label_controls()
        self.refresh_atlas()
        if self.names:
            self.select(next(iter(self.names)))

    def current_shift(self) -> tuple[float, float, float]:
        h, s, v = (control.get() for control in self.controls)
        return h * 3.6, self.base[1] + s, self.base[2] + v

    def step_hue(self, direction: int) -> str:
        hue = self.controls[0]
        step = round(hue.get() * 10) + direction
        hue.set(max(-500, min(500, step)) / 10)
        self.queue_preview()
        return "break"

    def label_controls(self) -> None:
        for label, name, value, unit in zip(
            self.control_labels, ("Hue", "Saturation offset", "Value offset"),
            (self.controls[0].get(), *self.current_shift()[1:]), ("%", " pp", " pp"),
        ):
            label.configure(text="Saturation 0% (gray)" if name == "Saturation offset" and value <= -100
                            else f"{name} {value:+.1f}{unit}")

    def load_controls(self, shift: tuple[float, float, float]) -> None:
        self.base = shift
        self.saturation_slider.configure(from_=min(0, -100 - shift[1]))
        for control, value in zip(self.controls, (round(shift[0] / 3.6, 1), 0, 0)):
            control.set(value)
        self.queue_preview()

    def load_selected(self) -> None:
        if self.view.get() in self.saved:
            self.preset.set("")
            self.load_controls(self.saved[self.view.get()])
        else:
            self.status.set("Choose a saved shift in Atlas view to load its sliders.")

    def queue_preview(self, _value=None) -> None:
        self.view.set(DRAFT)
        self.label_controls()
        if self.preview_job is not None:
            self.root.after_cancel(self.preview_job)
        self.preview_job = self.root.after(70, self.finish_preview)

    def finish_preview(self) -> None:
        self.preview_job = None
        self.refresh_atlas()
        self.refresh_gallery()

    def refresh_view_choices(self) -> None:
        self.views.configure(values=(ORIGINAL, DRAFT, *self.saved))

    def refresh_atlas(self) -> None:
        view = self.view.get()
        shift = self.current_shift() if view == DRAFT else self.saved.get(view, (0, 0, 0))
        atlas = draw_slot_guides(shift_image(self.original, shift), self.empty_slots)
        size = ZOOM_SIZES[self.zoom]
        dimensions = (atlas.width // SIZE * size, atlas.height // SIZE * size)
        self.atlas_image = ImageTk.PhotoImage(
            atlas.resize(dimensions, Image.Resampling.NEAREST), master=self.root
        )
        self.canvas.configure(scrollregion=(0, 0, *dimensions))
        self.canvas.itemconfigure(self.atlas_item, image=self.atlas_image)

    def change_zoom(self, step: int) -> None:
        zoom = min(len(ZOOM_SIZES) - 1, max(0, self.zoom + step))
        if zoom == self.zoom:
            return
        self.zoom = zoom
        size = ZOOM_SIZES[zoom]
        self.zoom_label.configure(text=f"{size / SIZE:.0%}")
        self.refresh_atlas()
        if self.position is not None:
            self.select(self.position)
            x, y = self.position
            self.canvas.xview_moveto(x / self.original.width)
            self.canvas.yview_moveto(y / self.original.height)

    def click(self, event) -> None:
        size = ZOOM_SIZES[self.zoom]
        point = (int(self.canvas.canvasx(event.x)) // size * SIZE,
                 int(self.canvas.canvasy(event.y)) // size * SIZE)
        if point in self.names:
            if self.copy_source is None:
                self.select(point)
            else:
                self.copy_icon(point)

    def slot_index(self, position: tuple[int, int]) -> int:
        x, y = position
        return (y // SIZE) * (self.original.width // SIZE) + x // SIZE

    def start_copy(self) -> None:
        if self.copy_source is not None:
            self.cancel_copy()
        elif self.position is not None and self.position not in self.empty_slots:
            self.copy_source = self.position
            self.copy_button.configure(text="Cancel duplicate")
            self.canvas.configure(cursor="crosshair")
            self.status.set(f"Click a destination for slot {self.slot_index(self.position)}.")

    def cancel_copy(self) -> None:
        if self.copy_source is not None:
            self.copy_source = None
            self.copy_button.configure(text="Duplicate icon…")
            self.canvas.configure(cursor="")
            self.status.set("Duplication cancelled.")

    def copy_icon(self, destination: tuple[int, int]) -> None:
        source = self.copy_source
        if source is None or destination == source:
            self.status.set("Choose a different destination slot.")
            return
        index = self.slot_index(destination)
        if destination not in self.empty_slots and not messagebox.askyesno(
            "Replace icon", f"Replace the icon in slot {index}?", parent=self.root
        ):
            return
        x, y = source
        self.original.paste(self.original.crop((x, y, x + SIZE, y + SIZE)), destination)
        self.empty_slots.discard(destination)
        self.cancel_copy()
        self.source_changed = True
        self.save_source_button.configure(state="normal")
        self.refresh_atlas()
        self.select(destination)
        self.status.set(f"Duplicated slot {self.slot_index(source)} into slot {index}.")

    def save_source(self) -> bool:
        name = filedialog.asksaveasfilename(
            parent=self.root, title="Save source atlas", initialdir=self.atlas_path.parent,
            initialfile=self.atlas_path.name, defaultextension=".png", filetypes=(("PNG image", "*.png"),))
        if not name:
            return False
        path = Path(name)
        try:
            with NamedTemporaryFile(dir=path.parent, suffix=".png", delete=False) as file:
                temporary = Path(file.name)
            try:
                draw_slot_guides(self.original, self.empty_slots).save(temporary)
                temporary.replace(path)
            finally:
                temporary.unlink(missing_ok=True)
        except OSError as error:
            self.status.set(str(error))
            return False
        self.atlas_path = path
        self.source_changed = False
        self.save_source_button.configure(state="disabled")
        self.status.set(f"Saved source atlas to {path}.")
        return True

    def close(self) -> None:
        if self.source_changed:
            answer = messagebox.askyesnocancel(
                "Unsaved source atlas", "Save changes to the source PNG before closing?", parent=self.root)
            if answer is None or (answer and not self.save_source()):
                return
        self.root.destroy()

    def select(self, position: tuple[int, int]) -> None:
        self.position = position
        x, y = position
        index = self.slot_index(position)
        size = ZOOM_SIZES[self.zoom]
        zx, zy = x // SIZE * size, y // SIZE * size
        self.canvas.coords(self.selection, zx + 1, zy + 1, zx + size - 1, zy + size - 1)
        names = ", ".join(self.names[position] or ())
        if position in self.empty_slots:
            names = "Empty drawing slot"
        if self.copy_source is None:
            self.copy_button.configure(state="disabled" if position in self.empty_slots else "normal")
        self.selection_title.configure(text=f"Slot {index}  ·  {names}" if names else f"Slot {index}")
        self.refresh_gallery()

    def refresh_gallery(self) -> None:
        if self.position is None:
            return
        for widget in self.gallery.winfo_children():
            widget.destroy()
        self.gallery_images.clear()
        x, y = self.position
        icon = self.original.crop((x, y, x + SIZE, y + SIZE))
        items = [(ORIGINAL, (0, 0, 0)), (DRAFT, self.current_shift()), *self.saved.items()]
        size = ZOOM_SIZES[self.zoom]
        columns = 3 if size <= SIZE else 2
        for i, (name, shift) in enumerate(items):
            shifted = shift_image(icon, shift).resize((size, size), Image.Resampling.NEAREST)
            image = ImageTk.PhotoImage(shifted, master=self.root)
            self.gallery_images.append(image)
            row, column = divmod(i, columns)
            ttk.Label(self.gallery, image=image, text=name, compound="top", wraplength=75,
                      justify="center").grid(row=row, column=column, sticky="n", padx=3, pady=4)

    def store_shift(self, name: str) -> None:
        identifier = atlas_id(name)
        if any(other != name and atlas_id(other) == identifier for other in self.saved):
            raise ValueError("This name conflicts with another saved atlas name.")
        shifts = {**self.saved, name: self.current_shift()}
        save_shifts(self.shift_path, shifts)
        self.saved = shifts
        self.refresh_view_choices()
        self.view.set(name)
        self.refresh_atlas()
        self.refresh_gallery()
        self.status.set(f"Saved shift {name}.")

    def prompt_save(self) -> None:
        current = self.view.get()
        name = simpledialog.askstring("Save HSV shift", "Shift name", parent=self.root,
                                      initialvalue=current if current in self.saved else "")
        if not name or not name.strip():
            return
        name = name.strip()
        if name in self.saved and not messagebox.askyesno(
            "Replace shift", f"Replace the saved shift {name}?", parent=self.root
        ):
            return
        try:
            self.store_shift(name)
        except (OSError, ValueError) as error:
            self.status.set(str(error))

    def prompt_export(self) -> None:
        output = EXPORT_DIR
        plan = export_plan(self.saved)
        replace = any((output / name).exists() for name in export_files(plan))
        if replace and not messagebox.askyesno(
            "Replace exported promotion atlases", f"Replace matching promotion atlas files in {output}?",
            parent=self.root,
        ):
            return
        try:
            export_atlases(self.original, self.saved, output, replace=replace)
        except (OSError, ValueError, KeyError, ET.ParseError) as error:
            self.status.set(str(error))
        else:
            self.status.set(f"Exported {len(plan)} atlases and updated OverrideSource/GameData/Art.xml.")


def main() -> None:
    root = tk.Tk()
    try:
        ShiftAtlasApp(root)
    except (OSError, ValueError, KeyError) as error:
        messagebox.showerror("Could not open promotion atlas editor", str(error), parent=root)
        root.destroy()
        return
    root.mainloop()


if __name__ == "__main__":
    main()
