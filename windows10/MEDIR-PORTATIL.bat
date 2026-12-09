@echo off
rem ==========================================================================
rem  MEDIR-PORTATIL.bat - decisao B-18, opcao C: medir o Windows rodando do SSD USB
rem  Rode isto DEPOIS de dar boot pelo SSD USB, logar e esperar 5 minutos parado.
rem  O resultado vai para _metricas\portatil_C\ desta pasta (disco interno).
rem ==========================================================================
call "%~dp0MEDIR.bat" portatil_C
