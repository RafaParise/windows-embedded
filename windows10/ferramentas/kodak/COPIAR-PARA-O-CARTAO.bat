@echo off
rem Copia para o cartao SD do celular o que falta das pastas do Kodak (so com a tela do celular apagada).
rem Janela propria: o Claude Code para tarefas dele quando falta memoria no PC; esta janela nao e parada.
rem Pode fechar a janela a qualquer momento: na proxima vez continua (o que ja foi para o cartao nao vai de novo).
chcp 65001 > nul
title Copiando o Kodak para o cartao SD (deixe o celular bloqueado e no cabo)
cd /d "%~dp0"
python -u sd_fila.py
echo.
echo Terminou. Pode fechar esta janela.
pause
