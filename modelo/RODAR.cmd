@echo off
rem Mantem o acesso pelo lancador antigo. Prefira o RODAR.cmd da raiz.
call "%~dp0..\RODAR.cmd" %*
exit /b %errorlevel%
