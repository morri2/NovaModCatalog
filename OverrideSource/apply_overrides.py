"""Build the gameplay and localization XML files for NovaMod."""

from pathlib import Path
from shutil import copyfile
from xml.dom import Node, minidom

ROOT = Path(__file__).resolve().parent


def merge_gameplay(source):
    paths = sorted(source.glob("*.xml"), key=lambda path: path.name.casefold())
    if not paths:
        raise ValueError(f"No gameplay XML files in {source}")

    result = minidom.Document()
    root = result.appendChild(result.createElement("GameData"))
    for path in paths:
        document = minidom.parse(str(path))
        block = document.documentElement
        if block is None or block.tagName != "GameData":
            raise ValueError(f"Expected GameData in {path}")
        for node in list(document.childNodes):
            if node.nodeType == Node.COMMENT_NODE:
                result.insertBefore(node, root)
        for node in list(block.childNodes):
            root.appendChild(node)
    return result.toxml(encoding="utf-8")


def build_mod_xml(override: Path) -> None:
    source = ROOT
    gameplay = merge_gameplay(source / "GameData")
    (override / "CIV5Units.xml").write_bytes(gameplay)
    copyfile(source / "textcodes.xml", override / "CIV5Units_Mongol.xml")


if __name__ == "__main__":
    build_mod_xml(ROOT.parent / "NovaMod" / "Override")
