@echo off
rem ============================================================================================================
rem  Restaurar a copia deste PC (WinPE do instalador H: do Kodak; gerado pelo 28_Kodak_Restaurador.ps1)
rem  Copia o Windows da particao KODAK-WINDOWS do Kodak (a copia do PC feita pelo 27_Kodak_Clone) para o disco
rem  INTERNO escolhido (APAGA esse disco). O Windows portatil do Kodak se refaz pelo PC (27 -Etapa Atualizar).
rem  Sem acentos de proposito: o console do WinPE nao mostra acento direito.
rem ============================================================================================================
setlocal enabledelayedexpansion
title Restaurar a copia deste PC
set WIM=X:\Windows\System32\wimlib-imagex.exe
set SRC=
for %%L in (C D E F G I J K L M N O P Q R T U V Y Z) do (
  vol %%L: 2> nul | find /i "KODAK-WINDOWS" > nul && if exist %%L:\Windows\System32\config\SYSTEM set SRC=%%L:
)
if "%SRC%"=="" (
  echo.
  echo Nao achei a particao KODAK-WINDOWS com o Windows. O SSD Kodak esta ligado e ja foi atualizado pelo PC?
  pause & wpeutil reboot & exit /b 1
)

:menu
cls
echo ==============================================================
echo   RESTAURAR A COPIA DESTE PC      (origem: %SRC% KODAK-WINDOWS)
echo ==============================================================
echo   1 = Reinstalar no disco INTERNO (apaga o disco escolhido)
echo   2 = Sair (reiniciar)
echo.
set OP=
set /p OP=Escolha 1 ou 2:
if "%OP%"=="2" ( wpeutil reboot & exit /b 0 )
if not "%OP%"=="1" goto menu

echo list disk> X:\ld.txt
diskpart /s X:\ld.txt
echo.
set D=
set /p D=Numero do disco INTERNO onde reinstalar (sera APAGADO):
if "%D%"=="" goto menu
rem nunca o disco onde esta a origem (o Kodak)
(echo select disk %D%& echo detail disk)> X:\dd.txt
diskpart /s X:\dd.txt > X:\dd_out.txt
findstr /R /C:"Volume [0-9]* *%SRC:~0,1% " X:\dd_out.txt > nul && ( echo. & echo Esse disco e o Kodak ^(tem a origem^). Recusado. & pause & goto menu )
rem disco com volume de DADOS (letra sem \Windows\System32, como o D: e o G: do PC) nunca e apagado (revisao 29/11)
set DADOSNODISCO=
for %%L in (C D E F G H I J K L M N O P Q R S T U V W Y Z) do (
  findstr /R /C:"Volume [0-9]* *%%L " X:\dd_out.txt > nul && if not exist %%L:\Windows\System32 set DADOSNODISCO=%%L:
)
if not "%DADOSNODISCO%"=="" ( echo. & echo Esse disco tem dados ^(%DADOSNODISCO% sem Windows^). Recusado: escolha o disco do Windows. & pause & goto menu )
type X:\dd_out.txt
set D2=
set /p D2=Digite o numero do disco DE NOVO para confirmar:
if not "%D2%"=="%D%" ( echo Numeros diferentes. Nada foi feito. & pause & goto menu )
set OK=
set /p OK=Tudo no disco %D% sera APAGADO. Digite APAGAR para seguir:
if /i not "%OK%"=="APAGAR" ( echo Nada foi feito. & pause & goto menu )
(
echo select disk %D%
echo clean
echo convert gpt
echo create partition efi size=260
echo format quick fs=fat32 label=System
echo assign letter=S
echo create partition msr size=16
echo create partition primary
echo format quick fs=ntfs label=Windows
echo assign letter=W
)> X:\part.txt
diskpart /s X:\part.txt || ( echo O diskpart falhou. & pause & goto menu )
echo Copiando o Windows (pode levar mais de uma hora)...
set CFG=
if exist X:\Windows\System32\excluir.ini set CFG=--config=X:\Windows\System32\excluir.ini
"%WIM%" capture %SRC%\ - --pipable --norpfix --compress=none %CFG% | "%WIM%" apply - 1 W:\
if errorlevel 1 ( echo A copia falhou. & pause & goto menu )
rem disco novo = particao nova: sai so o C: antigo (apontava para o Kodak), e o Windows que da boot fica com o C:
rem livre; D:, G: e as outras letras do PC ficam como estavam. E o Windows deixa de ser portatil.
reg load HKLM\RST W:\Windows\System32\config\SYSTEM || ( echo Nao consegui abrir o registro da copia. O Windows foi copiado mas NAO esta pronto: nao reinicie, chame ajuda. & pause & goto menu )
set CS=1
for /f "tokens=3" %%a in ('reg query HKLM\RST\Select /v Current ^| find "REG_DWORD"') do set /a CS=%%a
reg delete HKLM\RST\MountedDevices /v "\DosDevices\C:" /f
reg add HKLM\RST\ControlSet00%CS%\Control /v PortableOperatingSystem /t REG_DWORD /d 0 /f
reg delete HKLM\RST\ControlSet00%CS%\Control /v BootDriverFlags /f 2> nul
reg unload HKLM\RST || ( echo Nao consegui fechar o registro da copia. & pause & goto menu )
bcdboot W:\Windows /s S: /f UEFI || ( echo O bcdboot falhou. & pause & goto menu )
echo.
echo Pronto: o Windows foi reinstalado no disco %D%. Tire o Kodak e reinicie.
pause
wpeutil reboot
