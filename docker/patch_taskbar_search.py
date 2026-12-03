#!/usr/bin/env python3
import re
import sys
from pathlib import Path


VALUE = "SearchboxTaskbarMode"
OEM_BLOCK = re.compile(
    r"(?ims)^rem BEGIN OEM_SCRIPT\r?\n.*?^rem END OEM_SCRIPT[ \t]*"
)


def patch_script(path: Path) -> bool:
    with path.open("r", newline="") as stream:
        text = stream.read()
    pattern = re.compile(
        rf'(?im)^(?P<prefix>\s*reg(?:\.exe)?\s+add\s+"HKCU\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Search"'
        rf'\s+/v\s+"{VALUE}"\s+/t\s+REG_DWORD\s+/d\s+)(?P<mode>[0-2])(?P<suffix>\s+/f\s*)$'
    )
    match = list(pattern.finditer(text))
    if len(match) != 1:
        raise SystemExit(f"Expected one {VALUE} setting in {path}, found {len(match)}")
    text = pattern.sub(r"\g<prefix>2\g<suffix>", text, count=1)
    text = re.sub(
        r"(?im)^rem Remove Search from the Taskbar\.[ \t]*$",
        "rem Show the Search box on the Taskbar.",
        text,
        count=1,
    )

    newline = "\r\n" if "\r\n" in text else "\n"
    specialize = re.compile(r"(?ims)^:specialize[ \t]*\r?\n.*?^:setup[ \t]*\r?$")

    def add_specialize_fallback(match: re.Match[str]) -> str:
        block = match.group(0)
        setup_complete = r'"%SystemRoot%\Setup\Scripts\SetupComplete.cmd"'
        invocation = f"if exist {setup_complete} call {setup_complete}"
        if block.count(invocation) == 1:
            return block
        if block.count(invocation) > 1:
            raise SystemExit(f"Found duplicate specialize SetupComplete calls in {path}")
        if block.count("exit /b 0") != 1:
            raise SystemExit(f"Expected one specialize exit in {path}")
        return block.replace(
            "exit /b 0",
            newline.join(
                (
                    "rem Run PC-Free setup during specialize if Windows skipped SetupComplete.",
                    invocation,
                    "exit /b 0",
                )
            ),
            1,
        )

    text, specialize_count = specialize.subn(
        add_specialize_fallback,
        text,
    )
    if specialize_count != 1:
        raise SystemExit(f"Expected one specialize block in {path}, found {specialize_count}")

    retry = (
        "rem BEGIN OEM_SCRIPT\n"
        "rem Run SetupComplete at first logon if Windows skipped its SetupComplete phase.\n"
        'if exist "%SystemRoot%\\Setup\\Scripts\\SetupComplete.cmd" call "%SystemRoot%\\Setup\\Scripts\\SetupComplete.cmd"\n'
        'if not exist "%SystemRoot%\\Setup\\Scripts\\SetupComplete.cmd" echo SetupComplete.cmd was not staged under %SystemRoot%\\Setup\\Scripts. > "%SystemRoot%\\Temp\\PC-Free-SetupComplete-missing.log"\n'
        "rem Run first-login account and Explorer tweaks after SetupComplete.\n"
        'if exist "%SystemRoot%\\Setup\\Scripts\\FirstLogin.bat" call "%SystemRoot%\\Setup\\Scripts\\FirstLogin.bat"\n'
        'if not exist "%SystemRoot%\\Setup\\Scripts\\FirstLogin.bat" echo FirstLogin.bat was not staged under %SystemRoot%\\Setup\\Scripts. > "%SystemRoot%\\Temp\\PC-Free-FirstLogin-missing.log"\n'
        "rem END OEM_SCRIPT"
    )
    retry = retry.replace("\n", newline)
    text, retry_count = OEM_BLOCK.subn(lambda _: retry, text)
    if retry_count != 1:
        raise SystemExit(f"Expected one OEM_SCRIPT block in {path}, found {retry_count}")

    with path.open("w", newline="") as stream:
        stream.write(text)
    return True


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: patch_taskbar_search.py ASSET_DIRECTORY")

    assets = Path(sys.argv[1])
    scripts = sorted(assets.glob("win10*.cmd")) if assets.is_dir() else [assets]
    if not scripts:
        raise SystemExit(f"No Windows 10 setup scripts found in {assets}")

    patched = [path for path in scripts if patch_script(path)]
    if not patched:
        raise SystemExit(f"No hidden taskbar search setting found in {assets}")

    print(f"Made the taskbar search box visible in {len(patched)} Windows 10 setup script(s).")


if __name__ == "__main__":
    main()
