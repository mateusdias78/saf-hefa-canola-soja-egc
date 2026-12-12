@echo off
setlocal
rem Use um caminho curto para os programas que leem as planilhas.
set "repo=%~dp0"
set "unidade="
for %%L in (Z Y X W V U R Q P O N M L K J I H G F E D) do if not defined unidade (
    subst %%L: "%repo%." >nul 2>&1
    if not errorlevel 1 set "unidade=%%L:"
)
if not defined unidade (
    echo Nao foi possivel criar a unidade temporaria.
    echo Use uma pasta local curta ou confira as letras de unidade disponiveis.
    if "%~1"=="" pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%unidade%\modelo\executar.ps1" %*
set "resultado=%errorlevel%"
subst %unidade% /d
if "%~1"=="" pause
exit /b %resultado%
