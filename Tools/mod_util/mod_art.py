"""Load portrait textures from a NovaMod folder or a Civ V installation."""

import io
import json
import struct
from collections import defaultdict
from functools import cached_property, lru_cache
from pathlib import Path

import numpy as np
from PIL import Image

from .mod_xml import IconRegion


DDS_HEADER_SIZE = 128
NOVAMOD = Path(__file__).resolve().parents[2] / "NovaMod"
LOAD_ERRORS = (OSError, ValueError, NotImplementedError)


def fpk_directory(stream):
    header = stream.read(14)
    if header[:8] != b"\x06\x00\x00\x00FPK_":
        raise ValueError(f"Unknown FPK format in {stream.name}")
    files = {}
    for _ in range(struct.unpack_from("<I", header, 10)[0]):
        length, = struct.unpack("<I", stream.read(4))
        name = stream.read(length).decode("ascii").lower()
        padding, = struct.unpack("<I", stream.read(4))
        stream.read(padding)
        _, size, offset = struct.unpack("<III", stream.read(12))
        files[name] = (offset, size)
    return files


def fpk_read(stream, entry):
    offset, size = entry
    stream.seek(offset)
    data = stream.read(size)
    if len(data) != size or not data.startswith(b"DDS "):
        raise ValueError(f"Invalid DDS entry at {offset} in {stream.name}")
    return data


def decode_indexed_dds(dictionary, index):
    """Expand the game's row-major tile dictionary using 8- or 16-bit indices."""
    texture = IndexedTexture(dictionary, index)
    return texture.crop((0, 0, *texture.size))


def decode_dds(data: bytes) -> Image.Image:
    """Use Pillow's native raw decoder for the common uncompressed BGRA layout."""
    if len(data) >= DDS_HEADER_SIZE and data[:4] == b"DDS ":
        masks = struct.unpack_from("<8I", data, 76)
        if masks == (32, 65, 0, 32, 0xFF0000, 0xFF00, 0xFF, 0xFF000000):
            flags, height, width, pitch = struct.unpack_from("<4I", data, 8)
            stride = pitch if flags & 8 else width * 4
            if width and height and stride >= width * 4 and len(data) >= DDS_HEADER_SIZE + stride * height:
                return Image.frombytes("RGBA", (width, height), data[DDS_HEADER_SIZE:],
                                       "raw", "BGRA", stride, 1)
    with Image.open(io.BytesIO(data)) as texture:
        return texture.convert("RGBA")


class IndexedTexture:
    """Keep the packed tile grid in memory and expand only the requested region."""

    def __init__(self, dictionary: bytes, index: bytes) -> None:
        self.tile, self.slots, self.tiles = read_indexed_dds(dictionary, index)
        rows, columns = self.slots.shape
        self.size = columns * self.tile, rows * self.tile

    def crop(self, box: tuple[int, int, int, int]) -> Image.Image:
        x0, y0, x1, y1 = box
        tile = self.tile
        slots = self.slots[y0 // tile:(y1 + tile - 1) // tile,
                           x0 // tile:(x1 + tile - 1) // tile]
        rows, columns = slots.shape
        rgba = self.tiles[slots].transpose(0, 2, 1, 3, 4)
        image = Image.fromarray(rgba.reshape(rows * tile, columns * tile, 4))
        left, top = x0 % tile, y0 % tile
        return image.crop((left, top, left + x1 - x0, top + y1 - y0))


def read_indexed_dds(dictionary: bytes, index: bytes) -> tuple[int, np.ndarray, np.ndarray]:
    tile = int(dictionary[118:121])
    dict_height, dict_width = struct.unpack_from("<II", dictionary, 12)
    rows, columns = struct.unpack_from("<II", index, 12)
    bits, = struct.unpack_from("<I", index, 88)
    if (
        not tile or not dict_height or not dict_width or not rows or not columns
        or dict_height % tile or dict_width % tile or bits not in (8, 16)
        or dictionary[116:121] != index[116:121]
        or len(index) != DDS_HEADER_SIZE + rows * columns * (bits // 8)
    ):
        raise ValueError("Invalid tile dictionary or index dimensions")

    slots = np.frombuffer(index, dtype="u1" if bits == 8 else "<u2",
                          offset=DDS_HEADER_SIZE).reshape(rows, columns)
    pixels = np.asarray(decode_dds(dictionary))
    tiles = (
        pixels.reshape(dict_height // tile, tile, dict_width // tile, tile, 4)
        .transpose(0, 2, 1, 3, 4)
        .reshape(-1, tile, tile, 4)
    )
    if slots.max() >= len(tiles):
        raise ValueError("Tile index exceeds dictionary size")
    return tile, slots, tiles


class IconAssets:
    """Find texture files by name, preferring NovaMod art over stock Civ V."""

    def __init__(
        self, game: str | Path | None = None, *, mod: str | Path = NOVAMOD
    ) -> None:
        self.game = Path(game) if game is not None else None
        self.mod = Path(mod)

    @classmethod
    def from_launcher(cls, *, mod: Path = NOVAMOD):
        config_path = mod.parent / ".NovaLauncher_config.json"
        try:
            config = json.loads(config_path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            config = {}
        return cls(config.get("game_dir") if isinstance(config, dict) else None, mod=mod)

    @cached_property
    def _mod_dds(self) -> dict[str, list[Path]]:
        return self._index_loose(self.mod)

    @cached_property
    def _game_dds(self) -> dict[str, list[Path]]:
        return self._index_loose(self.game / "Assets", stock_only=True) if self.game else {}

    @staticmethod
    def _index_loose(root: Path, *, stock_only: bool = False) -> dict[str, list[Path]]:
        files = defaultdict(list)
        for path in sorted(root.rglob("*.dds")):
            parts = path.relative_to(root).parts
            if stock_only and len(parts) > 2 and parts[0].casefold() == "dlc":
                if parts[1].casefold().startswith(("novamod", "lekmod")):
                    continue
            if path.is_file():
                files[path.name.casefold()].append(path)
        return files

    @cached_property
    def _archives(self) -> dict[Path, dict[str, tuple[int, int]]]:
        archives = {}
        if self.game is not None:
            for path in sorted((self.game / "Resource" / "DX9").glob("*.fpk")):
                with path.open("rb") as stream:
                    archives[path] = fpk_directory(stream)
        return archives

    @lru_cache(maxsize=12)
    def _texture(self, filename: str) -> Image.Image | IndexedTexture:
        name = filename.casefold()
        companion = Path(name).stem + "-index.dds"
        loose = self._mod_dds.get(name) or self._game_dds.get(name)
        if loose:
            candidates = (
                (path, path.read_bytes(), self._loose_index(path, companion))
                for path in loose
            )
        else:
            candidates = self._packed_candidates(name, companion)

        selected = next(candidates, None)
        if selected is None:
            raise FileNotFoundError(f"Could not find icon texture {filename}")
        source, data, index = selected
        for other, other_data, other_index in candidates:
            if (data, index) != (other_data, other_index):
                raise ValueError(f"Conflicting icon textures for {filename}: {source}, {other}")
        if data[116:118] == b"BC":
            if index is None:
                raise FileNotFoundError(f"Missing index companion for {filename} in {source}")
            return IndexedTexture(data, index)
        return decode_dds(data)

    @staticmethod
    def _loose_index(path: Path, name: str) -> bytes | None:
        companion = path.with_name(name)
        return companion.read_bytes() if companion.is_file() else None

    def _packed_candidates(self, name: str, companion: str):
        for path, files in self._archives.items():
            if name in files:
                with path.open("rb") as stream:
                    data = fpk_read(stream, files[name])
                    index = fpk_read(stream, files[companion]) if companion in files else None
                yield path, data, index

    def load_icon(self, region: IconRegion) -> Image.Image:
        """Return a detached RGBA crop for a region resolved from XML."""
        texture = self._texture(region.filename.casefold())
        right, bottom = region.x + region.size, region.y + region.size
        width, height = texture.size
        if (region.size <= 0 or region.x < 0 or region.y < 0
                or right > width or bottom > height):
            raise ValueError(f"Icon region {region} exceeds the {texture.size} texture")
        return texture.crop((region.x, region.y, right, bottom))


