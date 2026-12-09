# Inventário da pasta Win97\ e dos ativos visuais — Fase 0 (05/10/2026)

> Pedido (Fase 0): listar todas as pastas Win97, classificar cada artefato (pronto, só gerado, incompleto,
> descartável, origem desconhecida), registrar origem e licença de cada ativo visual, sonoro e binário, e
> **mover** (nunca apagar) o incompleto para `_incompleto\`.

## Onde existe trabalho "Win97/Win98" nesta máquina

| Pasta | O que é | Em uso? |
|---|---|---|
| `C:\Projetos\Windows 10 Embeeded\Win97\` | Trabalho da sessão anterior (04/10, 00:49–01:32): ícones, 3 executáveis, logs de um script de montagem de imagem | **Não** — nenhuma referência no Registro (Run, Shell Icons, cursores, temas, classes), em tarefas, em arquivos `.theme` ou em processos |
| `C:\Windows\Win98Icons\` | Pacote de ícones estilo Windows 98 **anterior ao projeto** (2.393 arquivos, 3,2 MB: 626 `.ico`, 1.758 `.png`, 4 `.icl`, 3 `.ani`, 2 `.DS_Store`; datas de arquivo de 1997 a 2018) | **Sim** — os Shell Icons do tema atual (índices 3, 4, 5, 6, 8, 9, 10, 11, 12) apontam para `C:\Windows\Win98Icons\ico\` |
| `C:\WRB\` | Área de trabalho da mesma sessão anterior para montar ISO/WIM (**19,24 GB reais** em 1.488 arquivos; os 40,3 GB da Fase 0 contavam a vista virtual da imagem **ainda montada** em `mount_ro`) | Não (decisão B-11, aprovada em 05/10: mover para `E:\_arquivo_WRB` — `B11-MOVER-WRB.bat`) |
| `Windows 10 Embeeded\_incompleto\` | Pasta vazia criada pela sessão anterior | Não |

Busca feita em `C:\Projetos` e `E:\` (até 4 níveis): nenhuma outra pasta `Win97`.

## Artefatos de `Win97\` — classificação e destino

| Artefato | Qtde / tamanho | Data | Origem | Licença | Classe | Ação na Fase 0 |
|---|---|---|---|---|---|---|
| `payload\retro\icones\w98_*.ico` | 627 / 2,33 MB | 04/10 00:56 | **Cópias renomeadas** (prefixo `w98_`) de `C:\Windows\Win98Icons\ico\` — 626 dos 627 nomes batem | Não registrada; aparência de ícones do Windows 98 (Microsoft) | **Origem desconhecida** | Ficam onde estão (não estão em uso). **Não usar** na Fase 5 sem origem/licença (regra de ativos) |
| `payload\retro\bin\win97tema.exe`, `win97logon.exe`, `win97volume.exe` | 3 / 0,43 MB | 04/10 00:57 | Compilados pela sessão anterior (`compilar.cmd`: `cl.exe` do VS Build Tools); **o código-fonte `.c` não existe mais** | n/a (código gerado) | **Só gerado + incompleto** (não auditável sem fonte; um deles é processo residente) | **Movidos** para `_incompleto\Win97\payload\retro\bin\` |
| `payload\retro\src\compilar.cmd`, `win97volume.rc`, `win97volume.manifest` | 3 / 1,7 KB | 04/10 00:57 | Sessão anterior | n/a | **Incompleto** (faltam `win97tema.c`, `win97logon.c`, `win97volume.c`) | **Movidos** para `_incompleto\Win97\payload\retro\src\` |
| `_logs\E0_Preparar-Base_*.log` | 5 / 91 KB | 04/10 00:49–01:32 | Sessão anterior: transcripts do script `Win97\build\E0_Preparar-Base.ps1` (que não existe mais) montando ISO do Windows 10 22H2, exportando WIM e montando imagem em `C:\WRB` | n/a | **Descartável** (registro histórico) | Mantidos (explicam a origem de `C:\WRB`) |
| `docs\teste_tema_classico_nativo.png` | 1 / 19 KB | 04/10 00:58 | Captura de teste da sessão anterior | do projeto | **Pronto** (prova) | Mantido |
| `docs\teste_15_classico_ao_vivo.png` | 1 / 22 KB | 04/10 10:13 | Captura do teste do módulo 15 | do projeto | **Pronto** (prova) | Mantido |
| `build\`, `lib\` | vazias | 04/10 | Sessão anterior | — | **Descartável** | Mantidas (vazias) |

Não existe `Win97\assets_usuario\` ainda. É lá que o Rafael coloca os ativos que tem direito de usar (Fase 5).

## Ativos visuais EM USO hoje (tema "WinOpt Classico 98" + escolhas do Rafael)

| Ativo | Onde está | Quem pôs | Origem / licença | Observação |
|---|---|---|---|---|
| Ícones de pasta, unidades, disquete, CD, rede, RAM (Shell Icons) | `C:\Windows\Win98Icons\ico\*.ico` | Anterior ao projeto; o módulo 15 só corrigiu índices trocados | Não registrada; pacote da internet com aparência de ícones da Microsoft (os `.DS_Store` mostram que veio de um arquivo montado em Mac) | Regra de ativos da Fase 5: origem desconhecida + aparência proprietária → **B-15** (decisão do Rafael) |
| Cursores "Need For Speed Cursores" (`.cur`/`.ani`) | `C:\Users\voce\OneDrive\Documents\NFSW Cursores\` | Rafael (anterior ao projeto) | Do jogo *Need for Speed World* (EA); licença não registrada | Escolha pessoal, fica. Dois riscos: depende do OneDrive (se o arquivo virar "só na nuvem", o cursor some) e não é portátil (Fase 7) |
| Ícones de sistema (Este Computador, Lixeira, Rede, Painel de Controle) | `imageres.dll` do próprio Windows | Windows | Do sistema instalado | Sem pendência |
| Fundo sólido, paleta Win98, fonte Microsoft Sans Serif | Registro (módulo 15) | Módulo 15 | Fonte e cores do próprio Windows | Sem pendência |

## Mudança no CLAUDE.md que afeta a Fase 5 (05/10/2026)

A seção 13.2 passou a pedir o visual **"idêntico ao Windows 97 … como mod/skin por cima"**, otimizado para
ficar leve, inclusive ícones da barra de tarefas e o Explorer. O pedido da auditoria, por sua vez, proíbe
copiar ícones, logotipos e sons proprietários. Pela regra do pedido, o CLAUDE.md vence. A auditoria fica assim:
- **pode** usar mod/skin (RetroBar, Open-Shell e similares), medindo o custo;
- **não baixa nem extrai** ativos proprietários por conta própria;
- usa os ativos que **o Rafael já tem ou puser** em `Win97\assets_usuario\`, sob responsabilidade dele, e cria originais no estilo da época onde faltar.

O registro completo está em `docs\CONFLITOS.md` (C-01 e C-12).

## Reforço do Rafael (07/10/2026) — vale mais que o texto acima

Aparência do **Windows 97 completa**, com o **menu Iniciar característico** (clássico, faixa lateral), **mesmo que
precise de mods**, tudo **bem otimizado**. Em consequência:
- os ícones de `C:\Windows\Win98Icons\` **ficam em uso** (B-15 resolvida: "usar os seus"); a linha da tabela acima
  que os mandava "sair de uso" está revogada;
- camadas previstas: Open-Shell (Iniciar clássico + skin 9x), RetroBar (barra 95/98), estilo de janela clássico
  (o mais leve que dê quadro chanfrado e título em degradê), paleta 9x autêntica;
- a regra continua só em um ponto: o agente não baixa nem extrai sozinho ativos proprietários de terceiros — usa os
  do Rafael e cria originais no estilo 9x onde faltar.
