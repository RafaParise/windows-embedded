# Módulo 11 — Parte D: checklist de configuração manual (NÃO vira script)

> Regra do módulo: **não existe "valor ideal" inventado aqui.** Item marcado **MEDIR** só é
> decidido comparando duas sessões iguais de 20 min (mesma cena, mesmo perfil de OBS):
> `skipped frames due to encoding lag`, `frames missed due to rendering lag` (log do OBS) e
> o **1% low** do frame time. Anote cada teste em `_metricas\`.
>
> **Valor atual** = lido desta máquina em 04/10/2026.

## Protocolo do portão final (seção 10.1)

1. Feche Wise Memory Optimizer (ver `12_Ferramentas.md` §1) e confira que o ISLC está rodando.
2. `NoDamage.bat rpcs3 A` → mesma cena de God of War, 20 min gravando (Home inicia / End para).
3. Reiniciar o PC. `NoDamage.bat rpcs3 B` → mesma cena, 20 min.
4. OBS → Ajuda → Arquivos de log → **Mostrar arquivo de log atual** (de cada sessão).
5. Perfil com qualquer valor > 0 em encoding lag **ou** rendering lag está descartado.
   Se os dois zerarem, **fica o A (x264)**. Se nenhum zerar, o gargalo não é o encoder: volte ao
   item UMA abaixo e ao `12_Ferramentas.md` (Wise/ISLC/Adrenalin) antes de mexer no Windows.

> Espaço: `D:` tem ~14,8 GB livres. As duas sessões de teste devem caber (≈ 3–6 GB cada),
> mas **libere espaço no HDD** antes de gravar runs longas. `G:` está cheio (0,3 GB).

## RPCS3 (`C:\Projetos\Criador De Apps Pedagógicos\ARENA\ARENA-unificado\emuladores\RPCS3\RPCS3`)

| Item | Onde fica | Valor atual | Alvo | Efeito esperado |
|---|---|---|---|---|
| Renderizador | Configuração → GPU → Renderer | **Vulkan** | Vulkan ✔ | Melhor frame pacing na Vega 7 |
| Shader Mode | GPU → Shader Mode | Async Recompiler with Shader Interpreter | Manter ✔ | Menos travada na 1ª vez que um shader aparece |
| Resolução | GPU → Resolution Scale | 100% (720p nativo) | 100% — bate com o canvas 1280×720 do OBS | Upscale custaria GPU que a captura também usa |
| VSync / Frame limit | GPU | VSync **desligado** / Frame limit **Auto** | **MEDIR** VSync on × off | Tearing × input lag; Frame limit Auto mantém 30/60 do jogo |
| Thread Scheduler | CPU → Thread Scheduler | **Operating System** | **MEDIR**: Operating System × RPCS3 Scheduler × RPCS3 Alternative | Zen 3 de CCX único: nenhuma opção é óbvia — decide o 1% low |
| SPU Block Size | CPU → SPU Block Size | **Safe** | **MEDIR por jogo** (Safe × Mega) — God of War costuma ter recomendação específica na wiki de compatibilidade do RPCS3 | Mega pode render mais fps e também causar travamento/bug |
| Preferred SPU Threads | CPU → Preferred SPU Threads | 0 (auto) | **MEDIR** (0 × 1 × 2) | Pode reduzir disputa de CPU com o OBS em 6 núcleos |
| Multithreaded RSX | Advanced/GPU | desligado | **MEDIR** | Em 6c/12t pode ajudar ou piorar o 1% low |
| Configuração por jogo | Clique direito no jogo → Create Custom Configuration | — | Usar para os ajustes acima | Não contamina outros jogos |

## PCSX2 (`C:\Projetos\Criador De Apps Pedagógicos\ARENA\ARENA-unificado\emuladores\PCSX2\PCSX2`, modo portátil)

| Item | Onde fica | Valor atual | Alvo | Efeito esperado |
|---|---|---|---|---|
| Renderizador | Configurações → Gráficos → Renderizador | **Automático** (`Renderer = -1`) | **Vulkan** (exigência do CLAUDE.md, seção 1.1) | Frame pacing previsível; mesmo backend do RPCS3 |
| Lista de jogos | Configurações → Lista de jogos | aponta para `C:\ARENA\jogos\pessoais` — **essa pasta não existe** | Apontar para `C:\Projetos\Criador De Apps Pedagógicos\ARENA\ARENA-unificado\jogos\pessoais\...` | Biblioteca volta a aparecer |
| Upscale | Gráficos → Renderização → Multiplicador | 1× (nativo) | **MEDIR** 1× × 2× | 2× fica perto de 720p (canvas do OBS); custa GPU da APU |
| VSync | Gráficos → Exibição → VSync | **ligado** | **MEDIR** | Input lag × tearing |
| MTVU (VU1 em thread própria) | Configurações → Emulação → Speedhacks → MTVU | (padrão) | **MEDIR** | Usa mais 1 thread; ajuda jogos pesados de VU1 |
| Threads EE/GS | — | o PCSX2 usa EE+VU e GS em threads separadas | Nada a configurar | O CPU Set do Process Lasso (0;2;4;6) dá 1 núcleo físico por thread pesada |

## AMD Adrenalin

Itens, onde ficam e o que medir: ver **`12_Ferramentas.md` §6** (Anti-Lag, Enhanced Sync, cache de
shader, Chill/Boost, Record & Stream, perfis por aplicativo de `rpcs3.exe`/`pcsx2-qt.exe`).
Não duplicado aqui para manter um só lugar de verdade.

## UMA Frame Buffer (BIOS ASUS TUF GAMING B550M-PLUS, BIOS 3621) — seção 10.4

| Item | Onde fica | Valor atual | Alvo | Efeito esperado |
|---|---|---|---|---|
| UMA Frame Buffer Size | BIOS (Del) → Advanced → NB Configuration → UMA Frame Buffer Size | ~**4 GB** reservados (16 GB instalados, 11,79 GB visíveis ao Windows) | **MEDIR** 4 GB × 2 GB | 2 GB devolve ~2 GB de RAM ao sistema (RPCS3 + OBS + Shotcut); a Vega 7 aloca dinamicamente além da reserva. Maior **não** é automaticamente melhor |
| Como decidir | Gerenciador de Tarefas → Desempenho → Memória durante a sessão | — | Se "Em uso" passar de ~85% com 4 GB, testar 2 GB | Menos pressão de RAM = menos paginação no meio da run |
| Memória | — | **Dual-channel OK** (DIMM_A2 + DIMM_B2, 3666 MT/s) | Nada a fazer ✔ | Banda de memória já no alvo (seção 1.3) |

## OBS — itens da cena (conteúdo seu, não mexido por script)

| Item | Onde fica | Valor atual | Alvo | Efeito esperado |
|---|---|---|---|---|
| Fonte "Captura de monitor" | Cena "SyncMaster 733nw" | existe junto com a "Captura de jogo" | **Ocultar/remover** quando usar Captura de jogo | Duas capturas = trabalho dobrado de GPU na APU (rendering lag) |
| Captura de jogo | Fonte "NFS U2" | presa à janela do NFS U2 | Criar uma fonte de captura de jogo para a janela do emulador | Captura direta e barata |
| Microfone (Mic/Aux) | Mixer de áudio | depende do acesso ao microfone | O módulo 13 liberou o microfone no nível do dispositivo para apps desktop | Faixa de voz deixa de gravar silêncio |
| Perfil ativo | Perfil → WinOpt A / WinOpt B | "Sem nome" (gravava em `C:\Users\voce\Videos`, no SSD) | Usar A ou B (gravam em `D:\Gravacoes OBS`) | Gravação fora do SSD do sistema |
| Faixa de cor | Configurações → Avançado → Vídeo | perfis A/B usam **Parcial** (o "Sem nome" usava Completa) | Parcial (padrão de vídeo) | Evita preto lavado/esmagado no Shotcut e no YouTube |
