@echo off
setlocal

set "OEM_DIR=%SystemDrive%\OEM"
if not exist "%OEM_DIR%" mkdir "%OEM_DIR%"
if not exist "%OEM_DIR%" exit /b 1
set "LOG=%OEM_DIR%\SetupComplete.log"
set "HOOK_RESULT=0"
echo [%date% %time%] Starting PC-Free SetupComplete. > "%LOG%"

set "FIRST_LOGIN_SCRIPT=%SystemRoot%\Setup\Scripts\FirstLogin.bat"
if not exist "%FIRST_LOGIN_SCRIPT%" set "FIRST_LOGIN_SCRIPT=%~dp0FirstLogin.bat"
if not exist "%FIRST_LOGIN_SCRIPT%" (
    echo [%date% %time%] ERROR: FirstLogin.bat was not found. >> "%LOG%"
    set "HOOK_RESULT=1"
) else (
    set "FIRST_LOGIN_COMMAND=%SystemRoot%\System32\cmd.exe /c %FIRST_LOGIN_SCRIPT%"
    reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce" /v "PC-Free-FirstLogin" /t REG_SZ /d "%FIRST_LOGIN_COMMAND%" /f >> "%LOG%" 2>&1
    if errorlevel 1 (
        echo [%date% %time%] ERROR: Could not schedule FirstLogin.bat. >> "%LOG%"
        set "HOOK_RESULT=1"
    ) else (
        echo [%date% %time%] Scheduled FirstLogin.bat for the first user logon. >> "%LOG%"
    )
)

set "INSTALL_SCRIPT=%~dp0install.bat"
if not exist "%INSTALL_SCRIPT%" set "INSTALL_SCRIPT=%SystemDrive%\OEM\install.bat"

if not exist "%INSTALL_SCRIPT%" (
    echo [%date% %time%] ERROR: install.bat was not found beside SetupComplete.cmd or in %SystemDrive%\OEM. >> "%LOG%"
    exit /b 1
)

echo [%date% %time%] Running "%INSTALL_SCRIPT%". >> "%LOG%"
call "%INSTALL_SCRIPT%" >> "%LOG%" 2>&1
set "INSTALL_RESULT=%errorlevel%"
echo [%date% %time%] install.bat finished with exit code %INSTALL_RESULT%. >> "%LOG%"
if not "%INSTALL_RESULT%"=="0" exit /b %INSTALL_RESULT%
echo [%date% %time%] SetupComplete finished with exit code %HOOK_RESULT%. >> "%LOG%"
exit /b %HOOK_RESULT%
