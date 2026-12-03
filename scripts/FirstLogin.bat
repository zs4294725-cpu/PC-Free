@echo off
title First Login Tweaks

set "FIRST_LOGIN_MARKER=%LOCALAPPDATA%\PC-Free\first-login.complete"
if exist "%FIRST_LOGIN_MARKER%" exit /b 0
if not exist "%LOCALAPPDATA%\PC-Free" mkdir "%LOCALAPPDATA%\PC-Free" || exit /b 1

echo Running first login setup...

reg add "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" /v SearchboxTaskbarMode /t REG_DWORD /d 2 /f || exit /b 1
reg add "HKCU\Control Panel\Desktop" /v CursorSuppression /t REG_DWORD /d 0 /f || exit /b 1

set "UAC_KEY=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"

:: Keep UAC enabled with standard administrator prompts
reg add "%UAC_KEY%" /v EnableLUA /t REG_DWORD /d 1 /f || exit /b 1
reg add "%UAC_KEY%" /v ConsentPromptBehaviorAdmin /t REG_DWORD /d 5 /f || exit /b 1
reg add "%UAC_KEY%" /v ConsentPromptBehaviorUser /t REG_DWORD /d 3 /f || exit /b 1
reg add "%UAC_KEY%" /v PromptOnSecureDesktop /t REG_DWORD /d 1 /f || exit /b 1
reg add "%UAC_KEY%" /v FilterAdministratorToken /t REG_DWORD /d 1 /f || exit /b 1
reg add "HKLM\SYSTEM\CurrentControlSet\Services\UASPStor" /v Start /t REG_DWORD /d 3 /f || exit /b 1
reg add "HKLM\SYSTEM\CurrentControlSet\Services\USBSTOR" /v Start /t REG_DWORD /d 3 /f || exit /b 1

:: Disable Explorer startup delay
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Serialize" /v StartupDelayInMSec /t REG_DWORD /d 0 /f || exit /b 1
:: Disable Windows automatic login
reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v AutoAdminLogon /t REG_SZ /d 0 /f

reg delete "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v DefaultPassword /f

echo Auto login disabled
echo First login complete > "%FIRST_LOGIN_MARKER%"

exit /b 0
