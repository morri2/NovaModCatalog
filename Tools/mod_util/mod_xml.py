from collections.abc import Iterator
from dataclasses import dataclass
from hashlib import sha256
import json
from pathlib import Path
import re
from tempfile import NamedTemporaryFile
from typing import overload
from xml.etree import ElementTree as ET
from xml.etree.ElementTree import Element
from xml.parsers import expat


OVERRIDE_SOURCE = Path(__file__).resolve().parents[2] / "OverrideSource"


@dataclass(frozen=True)
class XmlRow:
    table: str
    element: Element

    @overload
    def field(self, name: str, default: str = "") -> str: ...

    @overload
    def field(self, name: str, default: None) -> str | None: ...

    def field(self, name: str, default: str | None = "") -> str | None:
        """Read a child or attribute. Use the default only for a missing column."""
        value = self.element.findtext(name)
        if value is None:
            value = self.element.get(name, default)
        return value.strip() if value is not None else None


@dataclass(frozen=True)
class IconRegion:
    filename: str
    x: int
    y: int
    size: int


@dataclass(frozen=True)
class IconAtlasVariant:
    filename: str
    size: int
    columns: int
    rows: int

    @property
    def capacity(self) -> int:
        return self.columns * self.rows

    def region(self, index: int) -> IconRegion | None:
        if not 0 <= index < self.capacity:
            return None
        y, x = divmod(index, self.columns)
        return IconRegion(self.filename, x * self.size, y * self.size, self.size)


@dataclass(frozen=True)
class XmlReference:
    table: str
    row: XmlRow
    column: str


@dataclass
class _FileState:
    root: Element
    original_bytes: bytes
    baseline_xml: bytes


def _rebuild_xml(disk: bytes, body: bytes) -> bytes:
    """Replace the GameData root while preserving the original file envelope."""
    # Expat reports byte offsets, even when comments contain literal XML tags.
    parser = expat.ParserCreate()
    starts = []
    ends = []
    encodings = []
    parser.XmlDeclHandler = lambda version, encoding, standalone: encodings.append(encoding)
    parser.StartElementHandler = lambda name, attrs: starts.append(parser.CurrentByteIndex) if name == "GameData" else None
    parser.EndElementHandler = lambda name: ends.append(parser.CurrentByteIndex) if name == "GameData" else None
    parser.Parse(disk, True)
    encoding = encodings[0] if encodings and encodings[0] else "utf-8"
    if disk.startswith((b"\xff\xfe", b"<\x00")):
        encoding = "utf-16-le"
    elif disk.startswith((b"\xfe\xff", b"\x00<")):
        encoding = "utf-16-be"
    delimiter = ">".encode(encoding)
    end = disk.index(delimiter, ends[-1]) + len(delimiter)
    replacement = body.decode("utf-8")
    if "\r\n" in disk.decode(encoding):
        replacement = replacement.replace("\n", "\r\n")
    output = disk[:starts[0]] + replacement.encode(encoding, "xmlcharrefreplace") + disk[end:]
    ET.fromstring(output)
    return output


class ModXml:
    """Index source tables by name and edit their working XML trees in memory."""

    def __init__(self, source: str | Path = OVERRIDE_SOURCE) -> None:
        """Discover XML recursively and raise ValueError for repeated data blocks."""
        self.tables: dict[str, tuple[Path, Element]] = {}
        self._defaults = {}
        self._files: dict[Path, _FileState] = {}
        self._english: dict[str, XmlRow] | None = None
        self._atlas_rows: dict[tuple[str, str], list[XmlRow]] | None = None
        self.source = Path(source).resolve()
        paths = sorted(self.source.rglob("*.xml"))
        if not paths:
            raise ValueError(f"No XML files found in {source}")
        for path in paths:
            data = path.read_bytes()
            parser = ET.XMLParser(target=ET.TreeBuilder(insert_comments=True, insert_pis=True))
            root = ET.fromstring(data, parser)
            if root.tag != "GameData":
                continue
            self._files[path] = _FileState(root, data, ET.tostring(root, encoding="utf-8"))
            for table in root:
                if table.tag == "Table":
                    self._defaults[table.get("name")] = {
                        c.get("name"): (c.get("type", "").lower(), c.get("default"))
                        for c in table.findall("Column") if "default" in c.attrib
                    }
                if not isinstance(table.tag, str) or table.tag == "Table":
                    continue
                if table.tag in self.tables:
                    raise ValueError(f"Duplicate table {table.tag} in {path} (first in {self.source_path(table.tag)})")
                self.tables[table.tag] = path, table

    def table_names(self) -> list[str]:
        """Return the names of the discovered tables."""
        return list(self.tables)

    def column_definitions(self, table_name: str) -> dict[str, dict[str, str]]:
        """Return the declared column attributes for a table."""
        for state in self._files.values():
            for definition in state.root.findall("Table"):
                if definition.get("name") == table_name:
                    return {column.attrib["name"]: dict(column.attrib) for column in definition.findall("Column")}
        return {}

    def field_with_default(self, row: XmlRow, column: str) -> str:
        """Return the explicit value or its non-null XML schema default."""
        value = row.field(column, None)
        if value is not None:
            return value
        _, default = self._defaults.get(row.table, {}).get(column, ("", None))
        return default if default and default.upper() != "NULL" else ""

    def non_default_fields(
        self, row: XmlRow, *, include_autoincrement: bool = True
    ) -> Iterator[tuple[str, str]]:
        """Yield explicit fields, omitting values equal to their declared defaults."""
        defaults = self._defaults.get(row.table, {})
        definitions = {} if include_autoincrement else self.column_definitions(row.table)
        names = dict.fromkeys(row.element.attrib)
        names.update((c.tag, None) for c in row.element if isinstance(c.tag, str))
        for name in names:
            if self._column_flag(definitions.get(name, {}), "autoincrement"):
                continue
            value = row.field(name)
            kind, default = defaults.get(name, ("", None))
            if default is not None and default.upper() != "NULL":
                if value == default:
                    continue
                if kind == "boolean":
                    flags = {"true": True, "1": True, "false": False, "0": False}
                    if value.lower() in flags and flags[value.lower()] == flags.get(default.lower()):
                        continue
                elif kind in ("integer", "real", "float"):
                    try:
                        number = int if kind == "integer" else float
                        if number(value) == number(default):
                            continue
                    except ValueError:
                        pass
            yield name, value

    def source_path(self, table_name: str) -> Path:
        """Return the table's source path. Raise KeyError for an unknown table."""
        return self.tables[table_name][0]

    def rows(self, table_name: str, **columns: str) -> Iterator[XmlRow]:
        """Yield gameplay rows or language replacements that match all column filters."""
        _, table = self.tables[table_name]
        tag = "Replace" if table_name.startswith("Language_") else "Row"
        for element in table.findall(tag):
            row = XmlRow(table_name, element)
            if all(row.field(name, None) == value for name, value in columns.items()):
                yield row

    def row(self, table_name: str, **columns: str) -> XmlRow | None:
        """Return the sole match or None. Raise ValueError for multiple matches."""
        matches = self.rows(table_name, **columns)
        first = next(matches, None)
        if next(matches, None) is not None:
            raise ValueError(f"Multiple rows in {table_name} match {columns}")
        return first

    def find_all_references(self, value: str) -> Iterator[XmlReference]:
        """Yield the working row and column for each exact match."""
        value = value.strip()
        if not value:
            return
        for table in self.tables:
            for row in self.rows(table):
                fields = dict(row.element.attrib)
                fields.update((c.tag, c.text or "") for c in row.element if isinstance(c.tag, str))
                for column, text in fields.items():
                    if text.strip() == value:
                        yield XmlReference(table, row, column)

    def resolve_textcode(self, tag: str) -> str | None:
        """Return the English text for a tag, or None if it is missing."""
        if self._english is None:
            self._english = {}
            if "Language_en_US" in self.tables:
                for row in self.rows("Language_en_US"):
                    key = row.field("Tag", None)
                    if key is not None:
                        self._english.setdefault(key, row)
        match = self._english.get(tag)
        return match.field("Text") if match is not None else None

    def set_textcode(self, tag: str, text: str) -> XmlRow:
        """Update or create an English localization entry in the working XML."""
        if not re.fullmatch(r"TXT_KEY_[A-Za-z0-9_]+", tag):
            raise ValueError(f"Invalid text key: {tag}")
        table = "Language_en_US"
        if table not in self.tables:
            raise ValueError("The source has no English localization table.")
        row = self.row(table, Tag=tag)
        if row is None:
            return self.add_row(table, Tag=tag, Text=text)
        self.set_fields(row, Text=text)
        return row

    def localized_field(self, row: XmlRow, column: str) -> str:
        """Read a field's English text or literal value."""
        value = row.field(column)
        text = self.resolve_textcode(value) if value else None
        if text is not None:
            return text
        return "" if value.startswith("TXT_KEY_") else value

    def textcode_references(self, tag: str) -> Iterator[XmlReference]:
        """Yield XML fields that use a text key, excluding its language definitions."""
        if tag.startswith("TXT_KEY_"):
            for ref in self.find_all_references(tag):
                if not (ref.table.startswith("Language_") and ref.column == "Tag"):
                    yield ref

    def set_localized_field(self, row: XmlRow, column: str, text: str, *,
                            edit_all: bool = False) -> str:
        """Update a record's English text, allocating a private key if needed."""
        if row.element not in self.tables[row.table][1]:
            raise ValueError("This row does not belong to the working table")
        key = row.field(column)
        if not key.startswith("TXT_KEY_") or (not edit_all and any(
            (ref.row.element is not row.element or ref.column != column)
            for ref in self.textcode_references(key)
        )):
            identifier = row.field("Type")
            if not identifier:
                raise ValueError("A Type is required to generate a text key.")
            base = f"TXT_KEY_{identifier}_{column.upper()}_EDITOR"
            key = base
            suffix = 2
            while self.resolve_textcode(key) is not None or any(self.find_all_references(key)):
                key = f"{base}_{suffix}"
                suffix += 1
        self.set_textcode(key, text)
        if key != row.field(column):
            self.set_fields(row, **{column: key})
        return key

    def display_name(self, row: XmlRow) -> str:
        """Resolve the row's Description, falling back to a readable Type."""
        description = row.field("Description")
        text = self.resolve_textcode(description) if description else None
        if text:
            return re.sub(r"\[(?:COLOR_[^\]]+|ENDCOLOR|LINK=[^\]]+|[\\/]LINK)\]", "", text).strip()
        kind = row.field("Type")
        return (kind.partition("_")[2] or kind).replace("_", " ").title() or description

    def resolve_hover_description(self, row: XmlRow) -> str | None:
        """Resolve the written tooltip text, preserving Civ V markup."""
        column = "Description" if row.table == "Builds" else "Help"
        text = row.field(column)
        if not text:
            return None
        translated = self.resolve_textcode(text)
        if translated is not None:
            return translated
        return None if text.startswith("TXT_KEY_") else text

    def resolve_icon(self, row: XmlRow, size: int, *, use_defaults: bool = False) -> IconRegion | None:
        """Resolve a portrait in the working XML for an exact, positive pixel size."""
        atlas = self.field_with_default(row, "IconAtlas") if use_defaults else row.field("IconAtlas")
        portrait = row.field("PortraitIndex")
        if not portrait and row.table == "Builds":
            portrait = row.field("IconIndex")
        if not portrait and use_defaults:
            portrait = self.field_with_default(row, "PortraitIndex")
        if size <= 0 or not atlas or not portrait or "IconTextureAtlases" not in self.tables:
            return None
        try:
            index = int(portrait)
        except ValueError:
            return None
        if index < 0:
            return None
        variant = self.icon_atlas_variant(atlas, size)
        return variant.region(index) if variant else None

    def icon_atlas_variant(self, atlas: str, size: int) -> IconAtlasVariant | None:
        """Find the exact size variant shared by portrait lookup and the icon picker."""
        if size <= 0 or "IconTextureAtlases" not in self.tables:
            return None
        if self._atlas_rows is None:
            self._atlas_rows = {}
            for row in self.rows("IconTextureAtlases"):
                key = row.field("Atlas"), row.field("IconSize")
                self._atlas_rows.setdefault(key, []).append(row)
        definitions = {}
        for definition in self._atlas_rows.get((atlas, str(size)), ()):
            filename = definition.field("Filename")
            try:
                columns = int(definition.field("IconsPerRow"))
                rows = int(definition.field("IconsPerColumn"))
            except ValueError as error:
                raise ValueError(f"Invalid atlas grid for {atlas} at {size} px") from error
            if not filename or columns <= 0 or rows <= 0:
                raise ValueError(f"Invalid atlas definition for {atlas} at {size} px")
            definitions.setdefault((filename.casefold(), columns, rows), filename)
        if not definitions:
            return None
        if len(definitions) > 1:
            raise ValueError(f"Conflicting atlas definitions for {atlas} at {size} px")
        (_, columns, rows), filename = next(iter(definitions.items()))
        return IconAtlasVariant(filename, size, columns, rows)

    # Modify

    @staticmethod
    def _column_flag(definition: dict[str, str], flag: str) -> bool:
        return definition.get(flag, "").lower() in ("true", "1")

    def copy_row(
        self, row: XmlRow, *, prefix: str = "COPY_OF_", overrides: dict[str, str] | None = None
    ) -> XmlRow:
        """Append a copy with fresh text identifiers and database-assigned IDs.

        Supply overrides for required unique columns and non-generated numeric keys.
        Identifiers already used in the working table get a numeric suffix.
        """
        _, table = self.tables[row.table]
        if not any(candidate.element is row.element for candidate in self.rows(row.table)):
            raise ValueError("This row does not belong to the working table")
        if not prefix.strip():
            raise ValueError("The copy prefix must be nonempty")
        definitions = self.column_definitions(row.table)
        overrides = dict(overrides or ())
        columns = dict(row.element.attrib)
        columns.update((child.tag, child.text or "") for child in row.element
                       if isinstance(child.tag, str))
        existing = [XmlRow(row.table, element) for element in table.findall(row.element.tag)]
        for name in dict.fromkeys((*definitions, *columns)):
            definition = definitions.get(name, {})
            if self._column_flag(definition, "autoincrement"):
                if name in overrides:
                    raise ValueError(f"{name} is auto-incrementing")
                columns.pop(name, None)
                continue
            primary = self._column_flag(definition, "primarykey")
            unique = self._column_flag(definition, "unique")
            identifier = (name == "Type" or (name == "Tag" and row.element.tag == "Replace")
                          or (primary and definition.get("type", "").lower() == "text"))
            if not (identifier or primary or unique):
                continue
            used = {value for other in existing if (value := other.field(name, None)) is not None}
            if name in overrides:
                value = overrides[name].strip()
                if definition.get("type", "").lower() == "integer":
                    value = str(int(value))
                    used = {str(int(item)) for item in used}
                if not value or value in used:
                    raise ValueError(f"Supply an unused value for {name}")
            elif identifier and row.field(name):
                base = prefix + row.field(name)
                value = base
                suffix = 2
                while value.strip() in used:
                    value = f"{base}_{suffix}"
                    suffix += 1
                columns[name] = value
            elif primary or identifier or (self._column_flag(definition, "notnull")
                                           and definition.get("default", "NULL").upper() == "NULL"):
                raise ValueError(f"Supply a value for {name} in overrides")
            else:
                columns.pop(name, None)
        columns.update(overrides)
        return self.add_row(row.table, **columns)

    def set_fields(self, row: XmlRow, **columns: str) -> None:
        """Update a row in place, preserving its position and existing column storage."""
        _, table = self.tables[row.table]
        if row.element not in table:
            raise ValueError("This row does not belong to the working table")
        if row.table == "Language_en_US" and "Tag" in columns:
            self._english = None
        if row.table == "IconTextureAtlases":
            self._atlas_rows = None
        for name, value in columns.items():
            child = row.element.find(name)
            if child is not None:
                child.text = value
            elif name in row.element.attrib or (row.element.tag == "Replace" and name == "Tag"):
                row.element.set(name, value)
            else:
                ET.SubElement(row.element, name).text = value

    def add_row(self, table_name: str, *, before: XmlRow | None = None, **columns: str) -> XmlRow:
        """Append a row or insert it before an existing row in the same table."""
        _, table = self.tables[table_name]
        tag = "Replace" if table_name.startswith("Language_") else "Row"
        element = Element(tag)
        if before is None:
            table.append(element)
        else:
            if before.table != table_name:
                raise ValueError("The insertion point belongs to another table")
            table.insert(list(table).index(before.element), element)
        row = XmlRow(table_name, element)
        self.set_fields(row, **columns)
        return row

    def clear_fields(self, row: XmlRow, *columns: str) -> None:
        """Remove explicit column values so the database can use its defaults."""
        _, table = self.tables[row.table]
        if row.element not in table:
            raise ValueError("This row does not belong to the working table")
        if row.table == "Language_en_US" and "Tag" in columns:
            self._english = None
        if row.table == "IconTextureAtlases":
            self._atlas_rows = None
        for name in columns:
            row.element.attrib.pop(name, None)
            for child in row.element.findall(name):
                row.element.remove(child)

    def remove_row(self, row: XmlRow) -> None:
        """Remove the exact row from the working tree, preserving the remaining order."""
        _, table = self.tables[row.table]
        table.remove(row.element)
        if row.table == "Language_en_US":
            self._english = None
        if row.table == "IconTextureAtlases":
            self._atlas_rows = None

    # Save/Discard etc

    def has_changed(self) -> bool:
        """Return whether the working trees differ from the last loaded or saved state."""
        return any(ET.tostring(state.root, encoding="utf-8") != state.baseline_xml
                   for state in self._files.values())

    def discard_changes(self) -> None:
        """Restore the last loaded or saved state and invalidate existing row handles."""
        self._english = None
        self._atlas_rows = None
        for path, state in self._files.items():
            parser = ET.XMLParser(target=ET.TreeBuilder(insert_comments=True, insert_pis=True))
            root = ET.fromstring(state.baseline_xml, parser)
            state.root = root
            for table in root:
                if table.tag in self.tables:
                    self.tables[table.tag] = path, table

    def save_draft(self, destination: Path) -> None:
        """Store changed XML with the source hashes it was edited against."""
        files = {}
        for path, state in self._files.items():
            body = ET.tostring(state.root, encoding="utf-8")
            if body != state.baseline_xml:
                files[path.relative_to(self.source).as_posix()] = {
                    "base": sha256(state.original_bytes).hexdigest(),
                    "xml": body.decode("utf-8"),
                }
        destination.parent.mkdir(parents=True, exist_ok=True)
        path = None
        try:
            with NamedTemporaryFile(dir=destination.parent, mode="w", encoding="utf-8", delete=False) as temp:
                path = Path(temp.name)
                json.dump({"version": 1, "files": files}, temp, ensure_ascii=False)
            path.replace(destination)
        finally:
            if path is not None:
                path.unlink(missing_ok=True)

    def load_draft(self, source: Path) -> None:
        """Apply a draft to a freshly loaded source, checking all files before replacing rows."""
        draft = json.loads(source.read_text(encoding="utf-8"))
        if not isinstance(draft, dict) or draft.get("version") != 1 or not isinstance(draft.get("files"), dict):
            raise ValueError("Unrecognized XML draft.")
        files = {path.relative_to(self.source).as_posix(): (path, state)
                 for path, state in self._files.items()}
        changes = {}
        for name, entry in draft["files"].items():
            if name not in files:
                raise ValueError(f"Draft source file is missing: {name}")
            path, state = files[name]
            if not isinstance(entry, dict) or not isinstance(entry.get("xml"), str):
                raise ValueError(f"Invalid draft entry: {name}")
            if entry.get("base") != sha256(state.original_bytes).hexdigest():
                raise ValueError(f"Source XML changed since this draft was saved: {name}")
            parser = ET.XMLParser(target=ET.TreeBuilder(insert_comments=True, insert_pis=True))
            root = ET.fromstring(entry["xml"], parser)
            table_names = [table.tag for table in root if isinstance(table.tag, str) and table.tag != "Table"]
            if root.tag != "GameData" or table_names != [name for name, (owner, _) in self.tables.items() if owner == path]:
                raise ValueError(f"Draft tables do not match the source: {name}")
            changes[path] = root
        self._english = None
        self._atlas_rows = None
        for path, root in changes.items():
            self._files[path].root = root
            for table in root:
                if table.tag in self.tables:
                    self.tables[table.tag] = path, table

    def save(self) -> None:
        """Write changed files after checking for changes on disk since load or save."""
        pending = {}
        for path, state in self._files.items():
            body = ET.tostring(state.root, encoding="utf-8")
            if body == state.baseline_xml:
                continue
            disk = path.read_bytes()
            if disk != state.original_bytes:
                raise ValueError(f"{path} changed on disk")

            pending[path] = body, _rebuild_xml(disk, body)

        for path, (body, output) in pending.items():
            state = self._files[path]
            with NamedTemporaryFile(dir=path.parent, delete=False) as temp:
                temp_path = Path(temp.name)
            try:
                temp_path.write_bytes(output)
                if path.read_bytes() != state.original_bytes:
                    raise ValueError(f"{path} changed on disk")
                temp_path.replace(path)
            finally:
                temp_path.unlink(missing_ok=True)
            state.original_bytes = output
            state.baseline_xml = body
