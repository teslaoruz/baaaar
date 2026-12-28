@echo off
rem Tries baaaar from this folder. It needs Python 3.10 or newer from python.org; the first start downloads Qt, about 95 MB.
set "V=%LOCALAPPDATA%\baaaar-venv"
if not exist "%V%\ready" (
    py -3 -m venv "%V%" || (echo Install Python from https://www.python.org first. & pause & exit /b 1)
    "%V%\Scripts\python.exe" -m pip install --require-hashes -r "%~dp0requirements.lock" || (pause & exit /b 1)
    "%V%\Scripts\python.exe" "%~dp0font.py" || (pause & exit /b 1)
    echo.> "%V%\ready"
)
start "baaaar" /min cmd /c ""%V%\Scripts\python.exe" "%~dp0host.py" %* > "%TEMP%\baaaar-log.txt" 2>&1"
