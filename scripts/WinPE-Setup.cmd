@echo off
setlocal EnableExtensions
title PC-Free WinPE Setup

set "SCRIPT_DIR=%~dp0"
if not exist "%SCRIPT_DIR%SetupComplete.cmd" (
    if exist "%SCRIPT_DIR%$OEM$\$$\Setup\Scripts\SetupComplete.cmd" (
        set "SCRIPT_DIR=%SCRIPT_DIR%$OEM$\$$\Setup\Scripts\"
    )
)

for %%F in (SetupComplete.cmd install.bat FirstLogin.bat) do (
    if not exist "%SCRIPT_DIR%%%F" (
        echo ERROR: %%F must be beside WinPE-Setup.cmd or in its staged setup-scripts folder.
        exit /b 1
    )
)

if not exist "%SystemRoot%\System32\dism.exe" (
    echo ERROR: DISM is unavailable. Run this from Windows PE.
    exit /b 1
)
if not exist "%SystemRoot%\System32\drvload.exe" (
    echo ERROR: drvload is unavailable. Run this from Windows PE.
    exit /b 1
)

set "VIRTIO_ROOT="
for %%D in (C D E F G H I J K L M N O P Q R S T U V W Y Z) do (
    if not defined VIRTIO_ROOT if exist "%%D:\viostor\w10\amd64\viostor.inf" set "VIRTIO_ROOT=%%D:"
)
if not defined VIRTIO_ROOT (
    set /p "VIRTIO_ROOT=VirtIO DVD drive or folder (for example D:): "
)
if "%VIRTIO_ROOT:~-1%"=="\" set "VIRTIO_ROOT=%VIRTIO_ROOT:~0,-1%"
if not exist "%VIRTIO_ROOT%\viostor\w10\amd64\viostor.inf" (
    echo ERROR: viostor driver was not found under "%VIRTIO_ROOT%".
    exit /b 1
)
if not exist "%VIRTIO_ROOT%\vioscsi\w10\amd64\vioscsi.inf" (
    echo ERROR: vioscsi driver was not found under "%VIRTIO_ROOT%".
    exit /b 1
)

echo Loading VirtIO storage drivers into this WinPE session...
"%SystemRoot%\System32\drvload.exe" "%VIRTIO_ROOT%\viostor\w10\amd64\viostor.inf"
if errorlevel 1 (
    echo ERROR: WinPE could not load the viostor driver.
    exit /b 1
)
"%SystemRoot%\System32\drvload.exe" "%VIRTIO_ROOT%\vioscsi\w10\amd64\vioscsi.inf"
if errorlevel 1 (
    echo ERROR: WinPE could not load the vioscsi driver.
    exit /b 1
)

set "WINDOWS_ROOT="
for %%D in (C D E F G H I J K L M N O P Q R S T U V W Y Z) do (
    if not defined WINDOWS_ROOT if exist "%%D:\Windows\System32\Config\SYSTEM" set "WINDOWS_ROOT=%%D:"
)

if defined WINDOWS_ROOT goto :offline_windows
goto :stage_setup_media

:offline_windows
echo Found offline Windows at %WINDOWS_ROOT%.
echo Adding VirtIO storage drivers to the offline Windows image...
"%SystemRoot%\System32\dism.exe" /Image:%WINDOWS_ROOT%\ /Add-Driver /Driver:"%VIRTIO_ROOT%\viostor\w10\amd64" /Recurse
if errorlevel 1 (
    echo ERROR: DISM failed to add the viostor driver.
    exit /b 1
)
"%SystemRoot%\System32\dism.exe" /Image:%WINDOWS_ROOT%\ /Add-Driver /Driver:"%VIRTIO_ROOT%\vioscsi\w10\amd64" /Recurse
if errorlevel 1 (
    echo ERROR: DISM failed to add the vioscsi driver.
    exit /b 1
)

set "SETUP_SCRIPTS=%WINDOWS_ROOT%\Windows\Setup\Scripts"
if not exist "%SETUP_SCRIPTS%" mkdir "%SETUP_SCRIPTS%"
if not exist "%SETUP_SCRIPTS%" (
    echo ERROR: Could not create "%SETUP_SCRIPTS%".
    exit /b 1
)
copy /y "%SCRIPT_DIR%SetupComplete.cmd" "%SETUP_SCRIPTS%\SetupComplete.cmd" >nul
if errorlevel 1 (
    echo ERROR: Could not copy SetupComplete.cmd to the offline Windows image.
    exit /b 1
)
copy /y "%SCRIPT_DIR%install.bat" "%SETUP_SCRIPTS%\install.bat" >nul
if errorlevel 1 (
    echo ERROR: Could not copy install.bat to the offline Windows image.
    exit /b 1
)
copy /y "%SCRIPT_DIR%FirstLogin.bat" "%SETUP_SCRIPTS%\FirstLogin.bat" >nul
if errorlevel 1 (
    echo ERROR: Could not copy FirstLogin.bat to the offline Windows image.
    exit /b 1
)
if exist "%SCRIPT_DIR%PC-Free-SetupComplete.cmd" (
    copy /y "%SCRIPT_DIR%PC-Free-SetupComplete.cmd" "%SETUP_SCRIPTS%\PC-Free-SetupComplete.cmd" >nul
    if errorlevel 1 (
        echo ERROR: Could not copy PC-Free-SetupComplete.cmd to the offline Windows image.
        exit /b 1
    )
)
echo Offline Windows drivers and PC-Free setup scripts are ready.
call :apply_offline_registry
if errorlevel 1 exit /b 1
echo Offline Windows registry settings are ready.
exit /b 0

:stage_setup_media
echo No offline Windows installation was found.
echo VirtIO drivers are loaded into the current WinPE session for Windows Setup.

set "SETUP_MEDIA="
for %%D in (C D E F G H I J K L M N O P Q R S T U V W Y Z) do (
    if not defined SETUP_MEDIA if exist "%%D:\sources\boot.wim" (
        if exist "%%D:\sources\install.wim" set "SETUP_MEDIA=%%D:"
        if exist "%%D:\sources\install.esd" set "SETUP_MEDIA=%%D:"
    )
)
if not defined SETUP_MEDIA goto :no_setup_media
set "SETUP_SCRIPTS=%SETUP_MEDIA%\sources\$OEM$\$$\Setup\Scripts"
if not exist "%SETUP_SCRIPTS%" mkdir "%SETUP_SCRIPTS%" 2>nul
if not exist "%SETUP_SCRIPTS%" goto :readonly_media
copy /y "%SCRIPT_DIR%SetupComplete.cmd" "%SETUP_SCRIPTS%\SetupComplete.cmd" >nul
if errorlevel 1 goto :readonly_media
copy /y "%SCRIPT_DIR%install.bat" "%SETUP_SCRIPTS%\install.bat" >nul
if errorlevel 1 goto :readonly_media
copy /y "%SCRIPT_DIR%FirstLogin.bat" "%SETUP_SCRIPTS%\FirstLogin.bat" >nul
if errorlevel 1 goto :readonly_media
if exist "%SCRIPT_DIR%PC-Free-SetupComplete.cmd" (
   copy /y "%SCRIPT_DIR%PC-Free-SetupComplete.cmd" "%SETUP_SCRIPTS%\PC-Free-SetupComplete.cmd" >nul
   if errorlevel 1 goto :readonly_media
)
echo PC-Free setup scripts staged on %SETUP_MEDIA%.
exit /b 0

:readonly_media
echo WARNING: Could not write setup scripts to %SETUP_MEDIA%.

:no_setup_media
if not defined SETUP_MEDIA echo No writable Windows installation media was found for staging the scripts.

echo If this is the PC-Free VM installer, its SetupComplete hooks are already staged.
echo After Windows Setup applies the image, run this helper again before the first Windows boot
echo to add drivers, copy the PC-Free scripts, and apply the registry settings.
exit /b 0

:apply_offline_registry
set "OFFLINE_SOFTWARE=HKLM\PCFREE_OFFLINE_SOFTWARE"
set "OFFLINE_SYSTEM=HKLM\PCFREE_OFFLINE_SYSTEM"
set "OFFLINE_SOFTWARE_LOADED="
set "OFFLINE_SYSTEM_LOADED="
set "OFFLINE_DEFAULT_LOADED="

reg load "%OFFLINE_SOFTWARE%" "%WINDOWS_ROOT%\Windows\System32\Config\SOFTWARE" >nul
if errorlevel 1 goto :offline_registry_error
set "OFFLINE_SOFTWARE_LOADED=1"
reg load "%OFFLINE_SYSTEM%" "%WINDOWS_ROOT%\Windows\System32\Config\SYSTEM" >nul
if errorlevel 1 goto :offline_registry_error
set "OFFLINE_SYSTEM_LOADED=1"

set "CURRENT_HEX="
for /f "tokens=3" %%V in ('reg query "%OFFLINE_SYSTEM%\Select" /v Current 2^>nul ^| findstr /i "Current"') do set "CURRENT_HEX=%%V"
if not defined CURRENT_HEX goto :offline_registry_error
set /a CURRENT_NUMBER=%CURRENT_HEX%
if %CURRENT_NUMBER% LSS 10 set "CONTROL_SET=ControlSet00%CURRENT_NUMBER%"
if %CURRENT_NUMBER% GEQ 10 if %CURRENT_NUMBER% LSS 100 set "CONTROL_SET=ControlSet0%CURRENT_NUMBER%"
if %CURRENT_NUMBER% GEQ 100 set "CONTROL_SET=ControlSet%CURRENT_NUMBER%"

set "UAC_KEY=%OFFLINE_SOFTWARE%\Microsoft\Windows\CurrentVersion\Policies\System"
reg add "%UAC_KEY%" /v EnableLUA /t REG_DWORD /d 1 /f >nul || goto :offline_registry_error
reg add "%UAC_KEY%" /v ConsentPromptBehaviorAdmin /t REG_DWORD /d 5 /f >nul || goto :offline_registry_error
reg add "%UAC_KEY%" /v ConsentPromptBehaviorUser /t REG_DWORD /d 3 /f >nul || goto :offline_registry_error
reg add "%UAC_KEY%" /v PromptOnSecureDesktop /t REG_DWORD /d 1 /f >nul || goto :offline_registry_error
reg add "%UAC_KEY%" /v FilterAdministratorToken /t REG_DWORD /d 1 /f >nul || goto :offline_registry_error
reg add "%UAC_KEY%" /v VerboseStatus /t REG_DWORD /d 1 /f >nul || goto :offline_registry_error
reg add "%OFFLINE_SOFTWARE%\Microsoft\Windows\CurrentVersion\Explorer\Serialize" /v StartupDelayInMSec /t REG_DWORD /d 0 /f >nul || goto :offline_registry_error
reg add "%OFFLINE_SOFTWARE%\Microsoft\Windows NT\CurrentVersion\Winlogon" /v AutoAdminLogon /t REG_SZ /d 0 /f >nul || goto :offline_registry_error
reg query "%OFFLINE_SOFTWARE%\Microsoft\Windows NT\CurrentVersion\Winlogon" /v DefaultPassword >nul 2>&1
if not errorlevel 1 (
    reg delete "%OFFLINE_SOFTWARE%\Microsoft\Windows NT\CurrentVersion\Winlogon" /v DefaultPassword /f >nul
    if errorlevel 1 goto :offline_registry_error
)
reg add "%OFFLINE_SYSTEM%\%CONTROL_SET%\Services\UASPStor" /v Start /t REG_DWORD /d 3 /f >nul || goto :offline_registry_error
reg add "%OFFLINE_SYSTEM%\%CONTROL_SET%\Services\USBSTOR" /v Start /t REG_DWORD /d 3 /f >nul || goto :offline_registry_error

if exist "%WINDOWS_ROOT%\Users\Default\NTUSER.DAT" (
    reg load "HKU\PCFREE_OFFLINE_DEFAULT" "%WINDOWS_ROOT%\Users\Default\NTUSER.DAT" >nul
    if errorlevel 1 goto :offline_registry_error
    set "OFFLINE_DEFAULT_LOADED=1"
    reg add "HKU\PCFREE_OFFLINE_DEFAULT\Software\Microsoft\Windows\CurrentVersion\Search" /v SearchboxTaskbarMode /t REG_DWORD /d 2 /f >nul
    if errorlevel 1 goto :offline_registry_error
    reg add "HKU\PCFREE_OFFLINE_DEFAULT\Control Panel\Desktop" /v CursorSuppression /t REG_DWORD /d 0 /f >nul
    if errorlevel 1 goto :offline_registry_error
    reg unload "HKU\PCFREE_OFFLINE_DEFAULT" >nul
    if errorlevel 1 goto :offline_registry_error
    set "OFFLINE_DEFAULT_LOADED="
)

reg unload "%OFFLINE_SYSTEM%" >nul
if errorlevel 1 goto :offline_registry_error
set "OFFLINE_SYSTEM_LOADED="
reg unload "%OFFLINE_SOFTWARE%" >nul
if errorlevel 1 goto :offline_registry_error
set "OFFLINE_SOFTWARE_LOADED="
exit /b 0

:offline_registry_error
if defined OFFLINE_DEFAULT_LOADED reg unload "HKU\PCFREE_OFFLINE_DEFAULT" >nul 2>&1
if defined OFFLINE_SYSTEM_LOADED reg unload "%OFFLINE_SYSTEM%" >nul 2>&1
if defined OFFLINE_SOFTWARE_LOADED reg unload "%OFFLINE_SOFTWARE%" >nul 2>&1
echo ERROR: Could not apply registry settings to the offline Windows installation.
exit /b 1
