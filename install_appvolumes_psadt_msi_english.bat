@echo off
rem Created by https://github.com/altiris4ever/
setlocal EnableExtensions EnableDelayedExpansion
rem ========================= BASIC CONFIG =========================
set "APPCAPTURE=C:\Program Files\Omnissa\AppVolumes\Agent\appcapture.exe"
set "PKG_BASE=C:\Temp\Packages"
set "INCLUDE_VERSION_IN_NAME=0"  rem 1 to append version to AppName
rem =================================================================
rem --- Resolve script dir (keep trailing backslash)
set "SCRIPT_DIR=%~dp0"
echo [DBG] SCRIPT_DIR=%SCRIPT_DIR%
rem --- Timestamp tip
for /F "tokens=1-3 delims=/:. " %%a in ("%date% %time%") do set "STAMP=%%a_%%b%%c"
echo [DBG] STAMP=%STAMP%
echo [DBG] Log like: %~nx0 ^> run_%STAMP%.log 2^>^&1
rem --- Admin check
echo [DBG] Checking admin...
net session 1>nul 2>&1
if not "%errorlevel%"=="0" (
 echo [FATAL] Please run this script as Administrator.
 exit /b 1
)
rem --- appcapture present?
echo [DBG] APPCAPTURE=%APPCAPTURE%
if not exist "%APPCAPTURE%" (
 echo [FATAL] appcapture.exe not found at "%APPCAPTURE%"
 dir /b /s "%APPCAPTURE%"
 exit /b 2
)
rem --- Decide mode: PSADT if Deploy-Application.exe present, else MSI
if exist "%SCRIPT_DIR%Deploy-Application.exe" (set "INSTALL_MODE=PSADT") else (set "INSTALL_MODE=MSI")
echo [INFO] Mode: %INSTALL_MODE%
echo [DBG] INSTALL_MODE=%INSTALL_MODE%
rem ===================== PSADT NAME/VERSION PARSE =====================
set "APP_NAME="
set "APP_VER="
if /I "%INSTALL_MODE%"=="PSADT" (
 call :PARSE_PSADT "%SCRIPT_DIR%" APP_NAME APP_VER
 if not defined APP_NAME (
   echo [WARN] Could not parse app name from Deploy-Application.ps1, using PSADTApp
   set "APP_NAME=PSADTApp"
 )
)
rem ===================== MSI: locate installer if needed =====================
rem NOTE: This whole block is skipped when INSTALL_MODE=PSADT
set "MSI_PATH="
if /I "%INSTALL_MODE%"=="MSI" (
 if not "%~1"=="" (
   set "MSI_PATH=%~1"
   echo [DBG] MSI from arg: %MSI_PATH%
 ) else (
   echo [DBG] Searching for single MSI in %SCRIPT_DIR%
   set /a found=0
   for %%F in ("%SCRIPT_DIR%*.msi") do (
     set /a found+=1
     set "MSI_PATH=%%~fF"
     echo [DBG] Candidate MSI: %%~fF
   )
   echo [DBG] MSI found count=!found!
   if "!found!"=="0" (
     echo [FATAL] No MSI found beside the script and no MSI path provided.
     echo         Usage: %~nx0 ^<msi_path^> [INSTALLDIR]
     exit /b 3
   )
   if not "!found!"=="1" (
     echo [FATAL] Multiple MSIs found. Keep only one or pass the desired path as arg1.
     exit /b 4
   )
 )
 if not exist "%MSI_PATH%" (
   echo [FATAL] Resolved MSI does not exist: %MSI_PATH%
   exit /b 5
 )
 echo [DBG] MSI_PATH=%MSI_PATH%
 if not defined APP_NAME (for %%N in ("%MSI_PATH%") do set "APP_NAME=%%~nN")
)
rem =============== finalize app display name (sanitize safely) ===============
echo [DBG] Raw APP_NAME=%APP_NAME%  APP_VER=%APP_VER%
if "%INCLUDE_VERSION_IN_NAME%"=="1" if defined APP_VER set "APP_NAME=%APP_NAME% %APP_VER%"
set "SAN_TMP=%APP_NAME%"
set "SAN_TMP=%SAN_TMP:\=%"
set "SAN_TMP=%SAN_TMP:/=%"
set "SAN_TMP=%SAN_TMP::=%"
set "SAN_TMP=%SAN_TMP:<=%"
set "SAN_TMP=%SAN_TMP:>=%"
set "SAN_TMP=%SAN_TMP:|=%"
set "SAN_TMP=%SAN_TMP:?=%"
set "SAN_TMP=%SAN_TMP:"=%"   rem remove double quotes
set "APP_NAME=%SAN_TMP%"
echo [DBG] Sanitized APP_NAME=%APP_NAME%
rem ---------------------- create output folders ---------------------
echo [DBG] Ensuring base path: %PKG_BASE%
if not exist "%PKG_BASE%" mkdir "%PKG_BASE%"
echo [DBG] Ensuring app path: %PKG_BASE%\%APP_NAME%
if not exist "%PKG_BASE%\%APP_NAME%" mkdir "%PKG_BASE%\%APP_NAME%"
if not exist "%PKG_BASE%" (
 echo [FATAL] Failed to create base dir: %PKG_BASE%
 exit /b 6
)
if not exist "%PKG_BASE%\%APP_NAME%" (
 echo [FATAL] Failed to create app dir: %PKG_BASE%\%APP_NAME%
 exit /b 7
)
rem ========================= START CAPTURE =========================
echo [STEP] appcapture /new "%APP_NAME%"
"%APPCAPTURE%" /new "%APP_NAME%" /o "%PKG_BASE%\%APP_NAME%" /novmdk /msi
set "_rc=%errorlevel%"
echo [STEP] appcapture /new exit code: %_rc%
if not "%_rc%"=="0" (
 echo [FATAL] appcapture /new failed.
 exit /b %_rc%
)
rem ========================= INSTALL PAYLOAD =========================
if /I "%INSTALL_MODE%"=="PSADT" (
  echo [STEP] Running Deploy-Application.exe (PSADT)
  pushd "%SCRIPT_DIR%"
  "%SCRIPT_DIR%Deploy-Application.exe" 1>>"%PKG_BASE%\%APP_NAME%\deploy_%STAMP%.log" 2>&1
  set "_rc=%errorlevel%"
  popd
  echo [STEP] Deploy-Application exit code: %_rc%
  if not "%_rc%"=="0" (
    echo [WARN] Deploy-Application returned %_rc% (continuing to finalize capture)
  )
  goto :FINALIZE_CAPTURE )
) else (
 rem MSI mode ONLY if no PSADT
 set "INSTALLDIR_ARG="
 if not "%~2"=="" set "INSTALLDIR_ARG=INSTALLDIR=%~2"
 echo [STEP] msiexec /i "%MSI_PATH%" /qr ALLUSERS=1 %INSTALLDIR_ARG%
 msiexec /i "%MSI_PATH%" /qr ALLUSERS=1 %INSTALLDIR_ARG%
 set "_rc=%errorlevel%"
 echo [STEP] msiexec exit code: %_rc%
 if not "%_rc%"=="0" (
   echo [WARN] msiexec returned %_rc% (continuing to finalize capture)
 )
)
:FINALIZE_CAPTURE
rem ========================= FINALIZE CAPTURE =========================
echo [STEP] appcapture /end
"%APPCAPTURE%" /end
set "_rc=%errorlevel%"
echo [STEP] appcapture /end exit code: %_rc%
if not "%_rc%"=="0" (
  echo [FATAL] appcapture /end failed (you may need to revert or run /resume).
  exit /b %_rc%
)

echo [OK] Capture complete. Output(s) should be under:
echo      %PKG_BASE%\%APP_NAME%
exit /b 0

:: -----------------------------------------------------------------
:: Subroutine: PARSE_PSADT  (scriptDir, outNameVar, outVerVar)
:: Extracts $appName and $appVersion from Deploy-Application.ps1 safely.
:: -----------------------------------------------------------------
:: Created by https://github.com/altiris4ever/
:PARSE_PSADT
setlocal
echo [DBG] :PARSE_PSADT entering, SCRIPT_DIR=%SCRIPT_DIR%
set "SD=%~1"
if not exist "%SD%\Deploy-Application.ps1" (
 echo [WARN] Deploy-Application.ps1 not found in %SD%
 endlocal & set "%2=" & set "%3=" & goto :eof
)
rem choose powershell path
if exist "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" (
 set "PSBIN=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
) else (
 set "PSBIN=powershell.exe"
)
echo [DBG] PSBIN=%PSBIN%
set "PS_PARSE=%TEMP%\psadt_parse_%random%%random%.ps1"
set "PS_OUT=%TEMP%\psadt_out_%random%%random%.txt"
echo [DBG] PS_PARSE=%PS_PARSE%
echo [DBG] PS_OUT=%PS_OUT%
> "%PS_PARSE%" echo $ErrorActionPreference='Stop'
>>"%PS_PARSE%" echo $p = Join-Path '%SD%' 'Deploy-Application.ps1'
>>"%PS_PARSE%" echo if (Test-Path -LiteralPath $p) { $c = Get-Content -Raw -LiteralPath $p } else { $c = '' }
rem --- use non-greedy groups, robust to whitespace
>>"%PS_PARSE%" echo $n = [regex]::Match($c,'\$appName\s*=\s*''(.*?)''').Groups[1].Value
>>"%PS_PARSE%" echo $v = [regex]::Match($c,'\$appVersion\s*=\s*''(.*?)''').Groups[1].Value
>>"%PS_PARSE%" echo if (-not $n -or [string]::IsNullOrWhiteSpace($n)) { $n = 'PSADTApp' }
>>"%PS_PARSE%" echo Write-Host "$($n)^|$($v)"
echo [DBG] --- PS script content ---
type "%PS_PARSE%"
echo [DBG] --------------------------
"%PSBIN%" -NoProfile -ExecutionPolicy Bypass -File "%PS_PARSE%" 1>"%PS_OUT%" 2>&1
echo [DBG] Powershell RC=%errorlevel%
echo [DBG] PS_OUT contents:
type "%PS_OUT%"
set "PAIR="
set /p "PAIR=" 0<"%PS_OUT%"

rem --- strip stray carets (^) that sneak in from PowerShell output
set "PAIR=%PAIR:^=%"

for /F "tokens=1,2 delims=|" %%A in ("%PAIR%") do (
  set "NAME=%%~A"
  set "VER=%%~B"
)

del /q "%PS_PARSE%" "%PS_OUT%" 1>nul 2>&1
endlocal & set "%2=%NAME%" & set "%3=%VER%"
echo [DBG] :PARSE_PSADT result NAME=!%2! VER=!%3!
goto :eof
