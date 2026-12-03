#!/usr/bin/env python3
import sys
from pathlib import Path


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: patch_manual_install.py INSTALL_SCRIPT")

    install_script = Path(sys.argv[1])
    source = install_script.read_text()

    cleanup_install_start = (
        'cleanupInstall() {\n\n'
        '  local iso="$1"\n'
        '  local previousBase="$2"\n'
    )
    cleanup_install_replacement = (
        cleanup_install_start
        + '\n'
        + '  if enabled "${MANUAL:-}" && hasDisk; then\n'
        + '    info "Manual setup is in progress; preserving the existing VM disk."\n'
        + '    return 0\n'
        + '  fi\n'
    )
    if source.count(cleanup_install_start) != 1:
        raise SystemExit(f"Unsupported cleanupInstall function in {install_script}")
    source = source.replace(
        cleanup_install_start, cleanup_install_replacement, 1
    )

    cleanup_storage_start = (
        'cleanupStorage() {\n\n'
        '  local boot="$1"\n'
    )
    cleanup_storage_replacement = (
        cleanup_storage_start
        + '\n'
        + '  if enabled "${MANUAL:-}" && hasDisk; then\n'
        + '    info "Manual setup is in progress; preserving persistent VM storage."\n'
        + '    return 0\n'
        + '  fi\n'
    )
    if source.count(cleanup_storage_start) != 1:
        raise SystemExit(f"Unsupported cleanupStorage function in {install_script}")
    source = source.replace(
        cleanup_storage_start, cleanup_storage_replacement, 1
    )

    install_script.write_text(source)


if __name__ == "__main__":
    main()
