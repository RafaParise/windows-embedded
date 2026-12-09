@echo off
rem ==========================================================================
rem  B11-MOVER-WRB.bat - decisao B-11 (aprovada pelo Rafael em 05/10/2026)
rem  Move os restos do laboratorio C:\WRB (ISO do Windows 10 22H2, WIMs,
rem  drivers exportados, atualizacoes: 19,24 GB em 1488 arquivos) para
rem  E:\_arquivo_WRB. Confere tamanho e SHA-256 de cada arquivo ANTES de tirar
rem  qualquer coisa do C:. Script revisado e provado em teste (ida, volta, ida,
rem  volta): decisoes\B11_RestosWRB.ps1.
rem  Por que voce roda, e nao o agente: o Claude Code bloqueia apagar pasta na
rem  raiz do C:, e a regra 10 da auditoria proibe contornar esse bloqueio.
rem  Uso: botao direito neste arquivo > Executar como administrador.
rem  Leva ~10 a 20 min. Primeiro simula (nada muda); so aplica se voce apertar S.
rem  Desfazer: docs\ROTEIRO-MANUAL.md, Parte 5.
rem  Codigos de saida negativos (ex.: o powershell.exe nao achou o script)
rem  escapam do "if errorlevel 1"; por isso toda conferencia usa %errorlevel%.
rem ==========================================================================
setlocal
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "SCRIPT=%~dp0decisoes\B11_RestosWRB.ps1"
rem fltmc so funciona elevado (nao depende do servico Servidor, como o net session)
fltmc >nul 2>&1
if %errorlevel% neq 0 goto :sem_admin
rem O destino tem de ser o SSD USB KODAK; se a letra E: mudou de disco, nada e feito
"%PS%" -NoProfile -Command "if ((Get-Volume -DriveLetter E -ErrorAction SilentlyContinue).FileSystemLabel -ne 'KODAK SSD X120 PRO 1TB') { exit 1 }"
if %errorlevel% neq 0 goto :sem_kodak
echo.
echo  Passo 1 de 2: simulacao - nada e alterado.
"%PS%" -NoProfile -ExecutionPolicy RemoteSigned -File "%SCRIPT%"
if %errorlevel% neq 0 goto :erro_simulacao
echo.
choice /C SN /M " Passo 2 de 2: copiar para o E:, conferir SHA-256 e so entao tirar C:\WRB do C:. Aplicar"
rem So a resposta S (codigo 1) segue; N (2), erro (255) ou Ctrl+C (0) param
if not "%errorlevel%"=="1" goto :cancelado
"%PS%" -NoProfile -ExecutionPolicy RemoteSigned -File "%SCRIPT%" -Apply
if %errorlevel% neq 0 goto :erro_aplicar
echo.
echo  Pronto: C:\WRB foi conferido em E:\_arquivo_WRB e saiu do C:.
echo  Ultimo passo: apague no Explorer a pasta de teste C:\teste_B11 - 5 MB de dados falsos.
goto :fim
:sem_admin
echo.
echo  Precisa de administrador: botao direito neste arquivo, Executar como administrador.
goto :fim
:sem_kodak
echo.
echo  A unidade E: nao e o SSD USB KODAK X120 PRO: nada foi feito.
echo  Conecte o SSD KODAK e confira se ele ficou com a letra E:.
goto :fim
:erro_simulacao
echo.
echo  A simulacao acusou erro: nada foi feito. Log em %~dp0_logs\
goto :fim
:cancelado
echo.
echo  Nada foi feito.
goto :fim
:erro_aplicar
echo.
echo  ERRO: o script parou na etapa que falhou e nenhuma etapa depois dela rodou.
echo  Os arquivos so saem do C: depois da copia conferida. Log em %~dp0_logs\
echo  Para voltar ao estado de antes: docs\ROTEIRO-MANUAL.md, Parte 5.
:fim
echo.
pause
endlocal
