"""Build the Civ V Win32 game core for a staged NovaMod installation."""

import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys


PROJECT = Path(__file__).resolve().parents[1] / "DLL" / "CvGameCoreDLL_Expansion2"
DLL = "CvGameCore_Expansion2.dll"


def find_msbuild() -> str:
    vswhere = Path(os.environ["ProgramFiles(x86)"]) / "Microsoft Visual Studio/Installer/vswhere.exe"
    if vswhere.is_file():
        paths = subprocess.check_output(
            [str(vswhere), "-latest", "-products", "*", "-requires",
             "Microsoft.Component.MSBuild", "-find", r"MSBuild\**\Bin\MSBuild.exe", "-utf8"],
            encoding="utf-8",
        ).splitlines()
        if paths:
            return paths[0]
    executable = shutil.which("MSBuild.exe")
    if not executable:
        raise RuntimeError("Install Visual Studio C++ Build Tools and the v90 toolset. See README.md.")
    return executable


def build_fingerprint(toolset: Path) -> str:
    digest = hashlib.sha256(Path(__file__).read_bytes())
    for folder, dirs, names in os.walk(PROJECT):
        dirs[:] = sorted(d for d in dirs if d not in {"BuildOutput", "BuildTemp", ".vs"})
        for name in sorted(names):
            path = Path(folder) / name
            digest.update(path.relative_to(PROJECT).as_posix().encode() + b"\0")
            digest.update(hashlib.sha256(path.read_bytes()).digest())
    for name in ("Toolset.props", "Toolset.targets"):
        path = toolset / name
        if path.is_file():
            digest.update(path.read_bytes())
    return digest.hexdigest()


def compile_dll(options: list[str]) -> None:
    solution = PROJECT / "CvGameCoreDLL_Expansion2.vs2013.sln"
    log = PROJECT / "BuildOutput" / "msbuild.log"
    result = subprocess.run(
        [find_msbuild(), str(solution), "/p:Configuration=Mod", "/p:Platform=x86",
         "/p:PlatformToolset=v90", "/p:WindowsTargetPlatformVersion=10.0",
         *options, "/v:minimal", "/nologo", "/fl",
         f"/flp:LogFile={log};Encoding=UTF-8;Verbosity=normal"],
        cwd=PROJECT,
    )
    if result.returncode:
        message = f"MSBuild failed (exit {result.returncode})."
        if log.is_file():
            lines = log.read_text(encoding="utf-8-sig", errors="replace").splitlines()
            errors = [line.strip() for line in lines if "error " in line.lower()]
            message += "\n" + "\n".join(dict.fromkeys(errors[:3])) + f"\nBuild log: {log}"
        raise RuntimeError(message)


def build_stamp(fingerprint: str, output: Path) -> bytes:
    dll_hash = hashlib.sha256(output.read_bytes()).hexdigest()
    return f"{fingerprint}\n{dll_hash}\n".encode("ascii")


def build_dll(destination: Path) -> None:
    if os.name != "nt":
        raise RuntimeError("Building NovaMod from source requires Windows and the v90 toolset.")
    import msvcrt

    local = PROJECT.parents[1] / ".toolchain" / "v170"
    toolset = local / "Platforms/Win32/PlatformToolsets/v90"
    cache = PROJECT / "BuildOutput"
    cache.mkdir(exist_ok=True)
    output = cache / "VS2013_ModWin32" / DLL
    stamp = cache / "nova-build.sha256"

    # The launcher and standalone builder share the same MSBuild output.
    with (cache / "nova-build.lock").open("a+b") as lock:
        msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        fingerprint = build_fingerprint(toolset)
        if stamp.is_file() and output.is_file() and stamp.read_bytes() == build_stamp(fingerprint, output):
            print("Reusing cached NovaMod game core.", flush=True)
        else:
            options = []
            if (toolset / "Toolset.props").is_file():
                print("Using workspace VC9 toolchain.", flush=True)
                options = [f"/p:VCTargetsPath={local}/"]
            print("Building DLL...", flush=True)
            compile_dll(options)
            if fingerprint != build_fingerprint(toolset):
                raise RuntimeError("DLL inputs changed during compilation. Run the build again.")
            stamp.write_bytes(build_stamp(fingerprint, output))

        destination.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(output, destination / DLL)


if __name__ == "__main__":
    build_dll(Path(sys.argv[1]))
