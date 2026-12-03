#!/usr/bin/env python3
import sys
from pathlib import Path


ANCHOR = '    var observer = new MutationObserver(function () {'
HANDLER = (
    '    document.addEventListener("visibilitychange", function () {\n'
    '      if (\n'
    '        document.visibilityState !== "visible" ||\n'
    '        cb.disabled ||\n'
    '        !cb.checked ||\n'
    '        !ctx ||\n'
    '        ctx.state === "running"\n'
    '      ) {\n'
    '        return;\n'
    '      }\n'
    '\n'
    '      ctx.resume().catch(function (error) {\n'
    '        console.error("Could not resume noVNC audio:", error);\n'
    '      });\n'
    '    });\n\n'
)


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: patch_audio_visibility.py AUDIO_SCRIPT")

    audio_script = Path(sys.argv[1])
    source = audio_script.read_text()

    if HANDLER in source:
        return
    if source.count(ANCHOR) != 1:
        raise SystemExit(
            f"Expected one audio observer anchor in {audio_script}, "
            f"found {source.count(ANCHOR)}"
        )

    audio_script.write_text(source.replace(ANCHOR, HANDLER + ANCHOR, 1))


if __name__ == "__main__":
    main()
