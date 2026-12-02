@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1

set "folders=art locales lua ui vehicles"
set "output=dist\un1corn_qlourie_astral_r.zip"
set "archive="
for %%D in (%folders%) do (
    if not exist "%%D\." (
        echo Missing release folder: %%D 1>&2
        goto failed
    )
)
if not exist "dist\." mkdir "dist"
if not exist "dist\." goto failed
if exist "%output%\." goto failed

:choose_temp
set "archive=dist\Astral-%RANDOM%-%RANDOM%.tmp"
if exist "%archive%" goto choose_temp

echo Packing the Astral release...
tar.exe -cf "%archive%" --format zip --exclude "*.reapeaks" %folders%
if errorlevel 1 goto failed
tar.exe -tf "%archive%" >nul
if errorlevel 1 goto failed
move /y "%archive%" "%output%" >nul
if errorlevel 1 goto failed

echo Created "%CD%\%output%"
popd
exit /b 0

:failed
if defined archive if exist "%archive%" del /q "%archive%"
echo Release packaging failed. 1>&2
popd
pause
exit /b 1
