#!/usr/bin/env python3
import sys
from pathlib import Path


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: patch_setupcomplete.py ANSWER_SCRIPT")

    answer_script = Path(sys.argv[1])
    source = answer_script.read_text()
    answer_start = "addAnswerFile() {\n"
    answer_end = "\ngenerateAnswerFile() {\n"
    function_start = "stageSetupCompleteWrapper() {\n"
    function_end = "\nstageUnattendLauncher() {\n"

    if (
        source.count(answer_start) != 1
        or source.count(answer_end) != 1
        or source.count(function_start) != 1
        or source.count(function_end) != 1
    ):
        raise SystemExit(f"Unsupported answer script layout: {answer_script}")

    answer_begin = source.index(answer_start)
    answer_finish = source.index(answer_end, answer_begin)
    answer_function = source[answer_begin:answer_finish]
    manual_branch = (
        '  if enabled "$MANUAL"; then\n'
        '    removeGeneratedXML "$asset" || return 1\n'
        "    return 0\n"
        "  fi\n"
    )
    if answer_function.count(manual_branch) != 1:
        raise SystemExit(f"Unsupported manual setup branch in {answer_script}")
    answer_function = answer_function.replace(
        manual_branch,
        '  if enabled "$MANUAL"; then\n'
        '    removeGeneratedXML "$asset" || return 1\n'
        '    if [ -f /oem/SetupComplete.cmd ]; then\n'
        '      stageSetupCompleteWrapper "$stage" || return 1\n'
        "    fi\n"
        "    return 0\n"
        "  fi\n",
        1,
    )

    disk_id_block = (
        '  if ! updateDiskID "$answer" "${DISK_TYPE:-}"; then\n'
        '    error "Failed to adjust the Windows installation disk!"\n'
        "    return 1\n"
        "  fi\n"
    )
    if answer_function.count(disk_id_block) != 1:
        raise SystemExit(f"Unsupported disk setup block in {answer_script}")
    answer_function = answer_function.replace(
        disk_id_block,
        disk_id_block
        + '  if [[ "${BOOT_MODE,,}" == "windows_legacy" ]]; then\n'
        '    if ! python3 /run/pc-free-legacy-partitions.py "$answer"; then\n'
        '      error "Failed to configure an MBR partition layout for BIOS boot."\n'
        "      return 1\n"
        "    fi\n"
        "  fi\n",
        1,
    )
    source = source[:answer_begin] + answer_function + source[answer_finish:]

    prepare_start = "prepareSetupScript() {\n"
    prepare_end = "\nstageSetupCompleteWrapper() {\n"
    if source.count(prepare_start) != 1 or source.count(prepare_end) != 1:
        raise SystemExit(f"Unsupported setup-script preparation in {answer_script}")
    prepare_begin = source.index(prepare_start)
    prepare_finish = source.index(prepare_end, prepare_begin)
    prepare_function = source[prepare_begin:prepare_finish]
    finalize_line = '  finalizeSetupScript "$staged" || return 1\n'
    if prepare_function.count(finalize_line) != 1:
        raise SystemExit(f"Unsupported setup-script finalization in {answer_script}")
    prepare_function = prepare_function.replace(
        finalize_line,
        finalize_line
        + '  if [[ "${asset,,}" == *win10*.xml ]]; then\n'
        + '    if ! python3 /run/pc-free-taskbar-search.py "$staged"; then\n'
        + '      error "Failed to make the Windows taskbar search box visible."\n'
        + "      return 1\n"
        + "    fi\n"
        + "  fi\n",
        1,
    )
    source = source[:prepare_begin] + prepare_function + source[prepare_finish:]

    start = source.index(function_start)
    end = source.index(function_end, start)
    function = source[start:end]
    target_line = '  local target="$stage/\\$OEM\\$/\\$\\$/Setup/Scripts/SetupComplete.cmd"\n'
    if function.count(target_line) != 1:
        raise SystemExit(f"Unsupported SetupComplete wrapper in {answer_script}")

    copy_script = (
        target_line
        + '  local custom="$stage/\\$OEM\\$/\\$\\$/Setup/Scripts/PC-Free-SetupComplete.cmd"\n'
        + '  local install="$stage/\\$OEM\\$/\\$\\$/Setup/Scripts/install.bat"\n'
        + '  local first_login="$stage/\\$OEM\\$/\\$\\$/Setup/Scripts/FirstLogin.bat"\n'
        + '  local winpe="$stage/WinPE-Setup.cmd"\n'
        + '  local source install_source first_login_source winpe_source\n\n'
        + '  mkdir -p "$(dirname "$target")" || return 1\n'
        + '  source=$(find -L /oem -maxdepth 1 -type f -iname SetupComplete.cmd -print -quit) || return 1\n'
        + '  if [ -z "$source" ]; then\n'
        + '    error "Failed to find /oem/SetupComplete.cmd!"\n'
        + '    return 1\n'
        + '  fi\n'
        + '  install_source=$(find -L /oem -maxdepth 1 -type f -iname install.bat -print -quit) || return 1\n'
        + '  if [ -z "$install_source" ]; then\n'
        + '    error "Failed to find /oem/install.bat!"\n'
        + '    return 1\n'
        + '  fi\n'
        + '  first_login_source=$(find -L /oem -maxdepth 1 -type f -iname FirstLogin.bat -print -quit) || return 1\n'
        + '  if [ -z "$first_login_source" ]; then\n'
        + '    error "Failed to find /oem/FirstLogin.bat!"\n'
        + '    return 1\n'
        + '  fi\n'
        + '  winpe_source=$(find -L /oem -maxdepth 1 -type f -iname WinPE-Setup.cmd -print -quit) || return 1\n'
        + '  if [ -z "$winpe_source" ]; then\n'
        + '    error "Failed to find /oem/WinPE-Setup.cmd!"\n'
        + '    return 1\n'
        + '  fi\n'
        + '  cp -L -- "$source" "$custom" || return 1\n'
        + '  cp -L -- "$install_source" "$install" || return 1\n'
        + '  cp -L -- "$first_login_source" "$first_login" || return 1\n'
        + '  cp -L -- "$winpe_source" "$winpe" || return 1\n'
        + '  if ! unix2dos -q "$winpe"; then\n'
        + '    error "Failed to convert WinPE-Setup.cmd to DOS line endings!"\n'
        + '    return 1\n'
        + '  fi\n'
    )
    function = function.replace(target_line, copy_script, 1)

    wrapper_call = 'call "%~dp0Unattend.cmd" setup\n'
    if function.count(wrapper_call) != 1:
        raise SystemExit(f"Unsupported SetupComplete command in {answer_script}")
    function = function.replace(
        wrapper_call,
        'if exist "%~dp0Unattend.cmd" call "%~dp0Unattend.cmd" setup\n'
        + 'if exist "%~dp0PC-Free-SetupComplete.cmd" call "%~dp0PC-Free-SetupComplete.cmd"\n',
        1,
    )

    answer_script.write_text(source[:start] + function + source[end:])


if __name__ == "__main__":
    main()
