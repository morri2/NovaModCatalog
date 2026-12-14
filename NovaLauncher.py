import json
from http.client import HTTPException
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path
from typing import Any, BinaryIO, Literal

REPO = "morri2/NovaModCatalog"
SCRIPT_DIR = Path(__file__).resolve().parent
CONFIG = SCRIPT_DIR / ".NovaLauncher_config.json"

PATTERN = re.compile(r"^(HexMap|NovaMod)(?:-([\w.-]+))?_v\d+\.\d+$")

Kind = Literal["Map", "Mod"]
Release = tuple[str, str, bool, str]
Choice = (
    tuple[Literal["release"], str, str]
    | tuple[Literal["local"], Path]
    | tuple[Literal["skip", "vanilla"]]
)
MenuOption = tuple[str, Choice]


def load_config() -> tuple[Path, str, bool, bool]:
    settings = json.loads(CONFIG.read_text(encoding="utf-8")) if CONFIG.exists() else {}
    if not isinstance(settings, dict):
        raise ValueError(f"{CONFIG.name} must contain a JSON object.")
    original = settings.copy()
    repo = settings.setdefault("repo_name", REPO)
    launch = settings.setdefault("launch_game", True)
    build_local = settings.setdefault("build_dll", False)
    if not isinstance(repo, str) or not re.fullmatch(r"[\w.-]+/[\w.-]+", repo):
        raise ValueError("repo_name must be a GitHub owner/repository.")
    if not isinstance(launch, bool):
        raise ValueError("launch_game must be true or false.")
    if not isinstance(build_local, bool):
        raise ValueError("build_dll must be true or false.")

    value = settings.get("game_dir")
    while not isinstance(value, str) or not value or not Path(value).expanduser().is_dir():
        value = input("Enter Civilization V install folder: ").strip().strip('"')
    path = Path(value).expanduser().resolve()
    settings["game_dir"] = str(path)
    if settings != original:
        CONFIG.write_text(json.dumps(settings, indent=2) + "\n", encoding="utf-8")
    return path, repo, launch, build_local


def read_key() -> str | None:
    if os.name == "nt":
        import msvcrt

        key = msvcrt.getch()
        if key in (b"\x00", b"\xe0"):
            return {b"H": "up", b"P": "down"}.get(msvcrt.getch())

        return {b"\r": "enter", b"\x1b": "esc"}.get(key)

    import select
    import termios
    import tty

    fd = sys.stdin.fileno()
    old = termios.tcgetattr(fd)

    try:
        tty.setraw(fd)
        key = sys.stdin.read(1)

        if key == "\x1b" and select.select([sys.stdin], [], [], 0.1)[0]:
            key += sys.stdin.read(2)
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)

    return {
        "\x1b[A": "up",
        "\x1b[B": "down",
        "\x1bOA": "up",
        "\x1bOB": "down",
        "\r": "enter",
        "\x1b": "esc"
    }.get(key)


def choose(
    title: str,
    options: list[MenuOption],
    mod_name: str | None = None
) -> Choice | None:
    selected = 0

    while True:
        os.system("cls" if os.name == "nt" else "clear")
        print(f"NovaLauncher - {title}\n")
        print("↑/↓ Navigate   Enter Select   Esc Exit")

        if mod_name is not None:
            print(f"(Mod: {mod_name})")

        print()

        for i, (label, _) in enumerate(options):
            print(("> " if i == selected else "  ") + label)

        key = read_key()

        if key == "up":
            selected = (selected - 1) % len(options)
        elif key == "down":
            selected = (selected + 1) % len(options)
        elif key == "enter":
            return options[selected][1]
        elif key == "esc":
            return None


def install_directory(kind: Kind, game_dir: Path) -> Path:
    return game_dir / "Assets" / ("Maps" if kind == "Map" else "DLC")


def get_options(
    kind: Kind,
    releases: dict[Kind, list[Release]],
    game_dir: Path
) -> list[MenuOption]:
    destination = install_directory(kind, game_dir)

    installed = {
        p.name for p in destination.iterdir() if p.is_dir()
    } if destination.exists() else set()

    options: list[MenuOption] = [
        (("* " if name in installed else "") + name,
         ("release", name, url))
        for name, url, _, _ in releases[kind]
    ]

    local = SCRIPT_DIR / ("HexMap" if kind == "Map" else "NovaMod")

    if local.is_dir():
        options.insert(0, (
            ("* " if installed.intersection({local.name, f"{local.name}_DEV"}) else "") + "dev",
            ("local", local)
        ))

    options.append(("skip", ("skip",)))
    options.append(("Vanilla", ("vanilla",)))
    return options


def download(url: str, file: BinaryIO) -> None:
    request = urllib.request.Request(
        url, headers={"User-Agent": "ModSync"}
    )

    with urllib.request.urlopen(request) as response:
        total = int(response.headers.get("Content-Length", 0) or 0)
        downloaded = 0
        width = 15

        while True:
            chunk = response.read(64 * 1024)
            if not chunk:
                break

            file.write(chunk)
            downloaded += len(chunk)

            if total:
                percent = min(downloaded / total, 1)
                filled = int(width * percent)
                bar = "#" * filled + "-" * (width - filled)
                size = f"{downloaded / 1048576:.1f}/{total / 1048576:.1f} MB"

                sys.stdout.write(
                    f"\r[{bar}] {percent:6.1%}  {size}"
                )
            else:
                sys.stdout.write(
                    f"\rDownloaded {downloaded / 1048576:.1f} MB"
                )

            sys.stdout.flush()

    print()


def clear_installation(
    kind: Kind, destination: Path, *, staging: Path | None = None, launcher_only: bool = False
) -> None:
    pack_name = "HexMap" if kind == "Map" else "NovaMod"
    for folder in destination.iterdir():
        if folder == staging or not folder.is_dir():
            continue
        if launcher_only:
            release = PATTERN.fullmatch(folder.name)
            if folder.name not in {pack_name, f"{pack_name}_DEV"} and (
                release is None or release.group(1) != pack_name
            ):
                continue
        elif kind.casefold() not in folder.name.casefold():
            continue
        if folder.is_symlink():
            folder.unlink()
        else:
            shutil.rmtree(folder)


def install(kind: Kind, choice: Choice, game_dir: Path, *, build_local: bool = False) -> None:
    if choice == ("skip",):
        return

    if os.name == "nt":
        processes = subprocess.check_output(
            ["powershell.exe", "-NoProfile", "-Command",
             "(Get-Process -Name 'CivilizationV*' -ErrorAction SilentlyContinue).ProcessName; exit 0"],
            text=True,
        )
        if processes.strip():
            raise RuntimeError("Error: Civ5 is running.")

    destination = install_directory(kind, game_dir)
    if choice == ("vanilla",):
        if destination.exists():
            clear_installation(kind, destination, launcher_only=True)
        return

    destination.mkdir(parents=True, exist_ok=True)
    match choice:
        case ("local", source):
            target = destination / f"{source.name}_DEV"
            with tempfile.TemporaryDirectory(dir=destination) as staging:
                pack = Path(staging) / source.name
                shutil.copytree(source, pack)
                if kind == "Mod":
                    from runpy import run_path

                    if os.environ.get("NOVA_BUILD_DLL", "1" if build_local else "0") == "1":
                        from Tools.build_dll import build_dll

                        build_dll(pack)
                    elif not (pack / "CvGameCore_Expansion2.dll").is_file():
                        raise RuntimeError("Missing NovaMod DLL. Pull the latest build or enable build_dll in the config.")
                    print("Building gameplay and localization XML...")
                    builder = run_path(str(SCRIPT_DIR / "OverrideSource" / "apply_overrides.py"))
                    builder["build_mod_xml"](pack / "Override")
                clear_installation(kind, destination, staging=Path(staging))
                pack.rename(target)
            print(f"Installed {kind}: {target}")

        case ("release", name, url):
            print(f"\nDownloading {name}...")

            with tempfile.TemporaryFile(mode="w+b") as file:
                download(url, file) #type: ignore
                file.seek(0)

                with zipfile.ZipFile(file) as archive:
                    if archive.testzip():
                        raise ValueError("Downloaded ZIP is corrupted.")

                    base = destination.resolve()

                    for item in archive.infolist():
                        target = (destination / item.filename).resolve()
                        if target != base and base not in target.parents:
                            raise ValueError("Unsafe path in ZIP.")

                    clear_installation(kind, destination)
                    archive.extractall(destination)

            print(f"Installed {name}")


def get_releases(repo: str) -> dict[Kind, list[Release]]:
    url = f"https://api.github.com/repos/{repo}/releases?per_page=100"
    request = urllib.request.Request(
        url, headers={"User-Agent": "ModSync"}
    )

    with urllib.request.urlopen(request, timeout=8) as response:
        data: Any = json.load(response)

    if not isinstance(data, list):
        raise ValueError("Invalid GitHub API response.")

    items: dict[Kind, list[Release]] = {"Map": [], "Mod": []}

    for release in data:
        if not isinstance(release, dict):
            continue

        name = release.get("name")
        if not isinstance(name, str):
            continue

        match = PATTERN.fullmatch(name)
        if not match:
            continue

        assets = release.get("assets", [])
        if not isinstance(assets, list):
            continue

        asset_url = next(
            (
                asset.get("browser_download_url")
                for asset in assets
                if isinstance(asset, dict)
                and asset.get("name") == name + ".zip"
                and isinstance(asset.get("browser_download_url"), str)
            ),
            None
        )

        if not isinstance(asset_url, str):
            continue

        kind: Kind = "Map" if match.group(1) == "HexMap" else "Mod"
        published = release.get("published_at")

        items[kind].append((
            name,
            asset_url,
            bool(match.group(2)),
            published if isinstance(published, str) else ""
        ))

    for kind in items:
        items[kind].sort(key=lambda item: item[3], reverse=True)
        items[kind].sort(key=lambda item: item[2])

    return items


def main() -> None:
    game_dir, repo, launch, build_local = load_config()
    title = "Select a mod"
    try:
        releases: dict[Kind, list[Release]] = get_releases(repo)
    except (OSError, HTTPException, ValueError):
        releases = {"Map": [], "Mod": []}
        title += " (GitHub releases unavailable)"

    mod = choose(
        title,
        get_options("Mod", releases, game_dir)
    )

    if mod is None:
        return

    if mod[0] == "release":
        mod_name = mod[1]
    elif mod[0] == "local":
        mod_name = "dev"
    elif mod[0] == "vanilla":
        mod_name = "Vanilla"
    else:
        mod_name = "None"

    map_choice = choose(
        "Select a map",
        get_options("Map", releases, game_dir),
        mod_name
    )

    if map_choice is None:
        return

    install("Mod", mod, game_dir, build_local=build_local)
    install("Map", map_choice, game_dir)

    if launch and os.name == "nt":
        os.startfile("steam://rungameid/8930")
    elif launch:
        executable = game_dir / "CivilizationV_DX11.exe"
        if not executable.is_file():
            executable = game_dir / "CivilizationV.exe"
        subprocess.Popen([str(executable)], cwd=game_dir)

    print("\nNovaLauncher finished.")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        sys.exit(f"\nError: {error}")
