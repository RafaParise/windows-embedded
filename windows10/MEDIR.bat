@echo off
rem ==========================================================================
rem  MEDIR.bat - mede o Windows em repouso (auditoria do WinOptimizador)
rem  Uso: MEDIR.bat [nome_do_lote]   (padrao: manual)
rem  Funciona com qualquer letra de unidade: usa a pasta deste arquivo (%~dp0).
rem  Somente leitura. Leva ~35 min (espera 5 min + 3 janelas de 10 min).
rem  Resultado: _metricas\<lote>\<data>\medicao.json
rem ==========================================================================
setlocal
set "LOTE=%~1"
if "%LOTE%"=="" set "LOTE=manual"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
echo.
echo  Medindo o repouso deste Windows (lote: %LOTE%).
echo  NAO abra nenhum programa nos proximos 35 minutos.
echo.
"%PS%" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0ferramentas\Medir.ps1" -Apply -Saida "%~dp0_metricas\%LOTE%\{data}"
echo.
echo  Pronto. Resultado em: %~dp0_metricas\%LOTE%\
pause
endlocal
