@echo off
rem ===========================================================================
rem Script de compilation TASM 5 pour vbscrypt.asm (Win32 GUI)
rem Ajustez TASM_DIR si TASM 5 est installe dans un autre dossier.
rem ===========================================================================

set TASM_DIR=C:\TASM
if exist "%TASM_DIR%\BIN\tasm32.exe" (
    set PATH=%TASM_DIR%\BIN;%PATH%
)

echo [1/3] Compilation des ressources...
brcc32 vbscrypt.rc
if errorlevel 1 goto err

echo [2/3] Assemblage de vbscrypt.asm...
tasm32 /ml /m3 /z vbscrypt.asm
if errorlevel 1 goto err

echo [3/3] Edition de liens...
tlink32 /Tpe /aa /c /x vbscrypt.obj,,,import32.lib,,vbscrypt.res
if errorlevel 1 goto err

if exist vbscrypt.obj del vbscrypt.obj
if exist vbscrypt.res del vbscrypt.res

echo.
echo Succes : vbscrypt.exe a ete cree.
goto end

:err
echo.
echo Echec de la compilation. Verifiez que tasm32, tlink32 et import32.lib sont accessibles.
exit /b 1

:end