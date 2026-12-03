@echo off
setlocal
title Windows VM Install Tweaks

set "PCFREE_MARKER=%ProgramData%\PC-Free\install.complete"
set "UAC_KEY=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"
if not exist "%ProgramData%\PC-Free" mkdir "%ProgramData%\PC-Free" || exit /b 1

echo Enforcing UAC settings...
reg add "%UAC_KEY%" /v EnableLUA /t REG_DWORD /d 1 /f || exit /b 1
reg add "%UAC_KEY%" /v ConsentPromptBehaviorAdmin /t REG_DWORD /d 5 /f || exit /b 1
reg add "%UAC_KEY%" /v ConsentPromptBehaviorUser /t REG_DWORD /d 3 /f || exit /b 1
reg add "%UAC_KEY%" /v PromptOnSecureDesktop /t REG_DWORD /d 1 /f || exit /b 1
reg add "%UAC_KEY%" /v FilterAdministratorToken /t REG_DWORD /d 1 /f || exit /b 1
reg add "HKLM\SYSTEM\CurrentControlSet\Services\UASPStor" /v Start /t REG_DWORD /d 3 /f || exit /b 1
reg add "HKLM\SYSTEM\CurrentControlSet\Services\USBSTOR" /v Start /t REG_DWORD /d 3 /f || exit /b 1
bcdedit /timeout 20 || exit /b 1

if exist "%PCFREE_MARKER%" exit /b 0

echo Applying install tweaks...

:: Enable verbose startup/shutdown messages
reg add "%UAC_KEY%" /v VerboseStatus /t REG_DWORD /d 1 /f || exit /b 1

:: Disable Explorer startup delay
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Serialize" /v StartupDelayInMSec /t REG_DWORD /d 0 /f || exit /b 1

:: Enable built-in Administrator account
net user Administrator /active:yes || exit /b 1

echo Install complete.
> "%PCFREE_MARKER%" echo complete

endlocal
exit /b 0
