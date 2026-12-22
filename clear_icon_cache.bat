@echo off
echo Nettoyage du cache d'icones Windows...
ie4uinit.exe -ClearIconCache
taskkill /f /im explorer.exe >nul 2>&1
del /a /q "%localappdata%\IconCache.db" >nul 2>&1
start explorer.exe
echo Termine !
pause
