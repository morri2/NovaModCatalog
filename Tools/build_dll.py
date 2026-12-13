"""Build the Civ V Win32 game core for a staged NovaMod installation."""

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


def build_dll(destination: Path) -> None:
    if os.name != "nt":
        raise RuntimeError("Building NovaMod from source requires Windows and the v90 toolset.")
    print("Building NovaMod game core (Mod x86)...", flush=True)
    solution = PROJECT / "CvGameCoreDLL_Expansion2.vs2013.sln"
    local = PROJECT.parents[1] / ".toolchain" / "v170"
    options = []
    if (local / "Platforms/Win32/PlatformToolsets/v90/Toolset.props").is_file():
        print("Using workspace VC9 toolchain.", flush=True)
        options = [f"/p:VCTargetsPath={local}/"]
    subprocess.run(
        [find_msbuild(), str(solution), "/p:Configuration=Mod", "/p:Platform=x86",
         "/p:PlatformToolset=v90", "/p:WindowsTargetPlatformVersion=10.0",
         *options, "/v:minimal", "/nologo"],
        cwd=PROJECT, check=True,
    )
    output = PROJECT / "BuildOutput" / "VS2013_ModWin32" / DLL
    destination.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(output, destination / DLL)


if __name__ == "__main__":
    build_dll(Path(sys.argv[1]))
