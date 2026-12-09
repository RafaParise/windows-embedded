# Módulo 12 — Camada de ferramentas (CHECKLIST, não script)

> **Por que não é script:** cada ferramenta abaixo tem configuração e rollback próprios.
> Um script escrevendo nas mesmas chaves criaria um segundo dono para a camada e
> quebraria a auditoria do rollback (seção 12, "uma camada, um dono").
> O único ponto desta camada que exige Registro é `12_TimerResolution.ps1`.
>
> **Status observado** = o que foi lido desta máquina em 04/10/2026 durante a geração.
> Ordem sugerida: faça os itens marcados **[PRIORIDADE]** antes de qualquer teste de gravação.

---

## 1. Wise Memory Optimizer (seção 12.2) — **[PRIORIDADE MÁXIMA]**

**Status observado:** `MemoryConfig.ini` com `AutoRun=1` (inicia com o Windows pela tarefa
`Wise Memory Optimizer Task.job`), **`LowmemOpt=1` + `LowMem=30`** (otimiza sozinho quando a
memória livre fica abaixo de 30%) e `ClearStandy=1` (limpa a standby list).
Com 11,8 GB visíveis, RPCS3 + OBS derrubam a memória livre abaixo de 30% → o Wise dispara
**no meio da gameplay** e despeja o cache de shader da Vega 7 = stutter (seção 10.3).

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| Otimização automática por memória baixa | Wise → ⚙ Configurações → "Otimizar automaticamente quando a memória livre estiver abaixo de 30%" | **Desligado** | Fim das limpezas de standby/working set durante o jogo | Religar a mesma caixa |
| Iniciar com o Windows | Wise → ⚙ Configurações → "Executar ao iniciar o Windows" | **Desligado** | Remove a tarefa `Wise Memory Optimizer Task.job`; Wise só roda quando você abre | Religar a caixa |
| Otimização periódica | Wise → ⚙ → "Otimizar a cada N minutos" | **Desligado** (já está: `periodOpt=0`) | — | — |
| Uso correto | Abrir → "Otimizar" → fechar | **Só ANTES** de abrir jogo/OBS | RAM livre no início sem tocar no cache durante a sessão | — |

## 2. ISLC — Intelligent Standby List Cleaner (seção 12.1) — **[PRIORIDADE]**

**Status observado:** roda pela tarefa agendada `\Intelligent StandbyList Cleaner` (ao logon). É o
**dono** da memória durante a sessão. RAM total visível: 11,79 GB → 1/8 ≈ **1509 MB**.

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| The list size is at least | Janela principal do ISLC | **1024 MB** | Só limpa quando a standby passa de 1 GB | Voltar ao valor anterior |
| Free memory is lower than | Janela principal | **1509 MB** (1/8 da RAM) | Só limpa quando a RAM livre está realmente baixa | Voltar ao valor anterior |
| Start ISLC minimized and auto-Start monitoring | Janela principal | **Ligado** | Monitoramento ativo desde o boot | Desmarcar |
| Launch ISLC on user logon | Janela principal | **Ligado** (já existe a tarefa) | Sobe elevado e minimizado | Desmarcar |
| Enable custom timer resolution / Wanted timer resolution | Janela principal | **0,50 ms — MEDIR ligado e desligado** | Global só com `GlobalTimerResolutionRequests=1` (hoje = 1, ver `12_TimerResolution.ps1`). Efeito na Vega 7 é desconhecido | Desmarcar |

## 3. O&O ShutUp10 (seção 12.3)

**Status observado:** o executável **foi removido** (`C:\Program Files\OO Software\ShutUp10` não existe),
mas sobraram: a configuração com o perfil personalizado **"Rafael Parise Passos"**
(`%LOCALAPPDATA%\OO Software\OO ShutUp10\OOSU10PE.cfg`) e uma **entrada órfã de autostart**
(`HKCU\...\Run\OOShutUp10`). As políticas que ele gravou continuam valendo no Registro.
**Decisão do modo autônomo:** a camada de telemetria passou a ter como dono o módulo nativo
`13_Privacidade.ps1` (seção 13.3: "tornar esse efeito nativo"). A config do O&O foi copiada para
`_baseline\oo_shutup10.cfg` como referência/rollback desta camada.

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| Reinstalar o O&O? | oo-software.com | **Opcional** — não é necessário | `13_Privacidade` já aplica o efeito de forma nativa | — |
| Se reinstalar: ponto de restauração | O&O → Ações → "Criar ponto de restauração" | Sempre antes de aplicar | Volta segura | Restauração do Sistema |
| Se reinstalar: importar perfil | O&O → Arquivo → Importar → `_baseline\oo_shutup10.cfg` | Só opções **verdes** | Mesmo perfil de antes | O&O → Ações → Desfazer |
| Seção "Windows Update" do O&O | O&O | **Não tocar** | Território do módulo 05 (build fixada) | — |
| Dono único | — | Usar **ou** O&O **ou** `13_Privacidade`, não os dois aplicando opções diferentes | Rollback auditável | `RB_13_Privacidade.ps1` desfaz só o que o 13 fez |

## 4. Steam (seção 12.5)

**Status observado:** inicia com o Windows (`steam.exe -silent`); biblioteca única em `C:\Program Files (x86)\Steam`.

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| Sobreposição Steam | Steam → Configurações → **Durante o jogo** → "Ativar a sobreposição Steam durante o jogo" | **Desligado** | Menos input lag; sem conflito com o Game Capture do OBS | Religar |
| Downloads durante o jogo | Steam → Configurações → **Downloads** → "Permitir downloads durante o jogo" | **Desligado** | Sem I/O/rede concorrendo na sessão | Religar |
| Atualização por jogo | Biblioteca → jogo → Propriedades → **Atualizações** → "Atualizar este jogo somente ao iniciá-lo" | **Ligado** em cada jogo | Nada de patch surpresa em segundo plano | "Sempre manter atualizado" |
| Pré-cache de shaders | Steam → Configurações → **Pré-cache de shaders** → "Ativar pré-cache de shaders" | **Ligado** | Menos compilação de shader em Vulkan/DX12 na Vega 7 | Desligar |
| Processamento de shaders Vulkan em 2º plano | Mesma tela → "Permitir processamento em segundo plano de shaders Vulkan" | **Desligado** — *recomendação, medir* | Evita CPU roubada quando o Steam está aberto durante sessão de **emulador** (RPCS3/PCSX2 não são jogos Steam) | Religar |
| Modo de baixo desempenho da biblioteca | Steam → Configurações → **Biblioteca** → "Modo de baixo desempenho" | **Ligado** | Menos CPU/GPU gastos pela interface (CEF) | Desligar |

## 5. Defraggler — somente HDDs Samsung (seção 12, tabela de donos)

**Status observado:** HDDs `D:` (ST1000LM024, **98% cheio — 14,8 GB livres**) e `G:` (ST500LM012, **99,9% cheio — 0,3 GB livres**).
Desfragmentar disco tão cheio é inútil e lento: **libere espaço primeiro** (alvo ≥ 15% livre).
O Windows "Otimizar Unidades" fica responsável **só** pelo TRIM do NVMe `C:` (ver módulo 09).

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| Substituir o desfragmentador do Windows | Defraggler → Configurações → Opções → "Substituir o Desfragmentador de Disco do Windows" | **Desligado** | O agendamento nativo continua fazendo TRIM no NVMe (11.2) | — |
| Agendamento | Defraggler → Configurações → Agendar | Semanal, **só D: e G:**, quando ocioso | HDD de gravação contíguo = escrita sequencial estável | Excluir o agendamento |
| Nunca no SSD | Agendamento | **Nunca** `C:` (NVMe) nem `E:` (SSD USB) | Sem desgaste inútil de SSD | — |
| Prioridade no Process Lasso | Process Lasso → regra de `defraggler*.exe` | Hoje está **High** — recomendado **Abaixo do normal** | Desfrag nunca compete com sessão | Voltar para High |

## 6. AMD Adrenalin (driver 31.0.21925.1001 / Software 26.5.2)

> **Não há valor ideal inventado aqui.** Cada item marcado **MEDIR** exige 2 sessões iguais de 20 min
> (ligado × desligado) comparando no log do OBS `skipped frames due to encoding lag`,
> `frames missed due to rendering lag` e o **1% low** do frame time. Registrar em `_metricas\`.

| Ajuste | Onde fica | Valor alvo | Efeito esperado / métrica que muda | Como reverter |
|---|---|---|---|---|
| **Record & Stream / Instant Replay** | Adrenalin → Gravação e streaming | **Desligado** | Ele usa o mesmo VCN e a mesma banda de RAM que o perfil B do OBS. Duplicar captura numa APU = rendering lag | Religar |
| Overlay de métricas (Ctrl+Shift+O) | Adrenalin → Desempenho → Métricas | **Desligado** durante gravação | Overlay é capturado pelo OBS e custa GPU | Religar |
| Radeon Chill | Adrenalin → Jogos → Gráficos (global e por app) | **Desligado** | Chill varia o fps de propósito = frame pacing irregular | Religar |
| Radeon Boost | Mesma tela | **Desligado** | Resolução dinâmica quebra a nitidez da gravação | Religar |
| Radeon Anti-Lag | Mesma tela (global e por app) | **MEDIR** | Muda input lag e pode piorar o 1% low em alguns jogos. Confirmar se o jogo/API é suportado | Inverter |
| Enhanced Sync | Mesma tela | **MEDIR** (ponto de partida: desligado) | Monitor 60 Hz sem FreeSync (SyncMaster 733nw): pode gerar judder quando o fps cai abaixo de 60 | Inverter |
| Aguardar atualização vertical | Mesma tela | **MEDIR** ("Desligado, a menos que o app especifique" × "Sempre ligado") | Tearing × latência; emuladores controlam VSync internamente | Inverter |
| Cache de shader | Adrenalin → Gráficos → Avançado | **Otimizado pela AMD** (ligado) | Menos recompilação. **Só "Redefinir cache" para diagnóstico, nunca antes de gravar** | — |
| Supressão de ruído AMD (`AMDNoiseSuppression.exe` no Run) | Adrenalin → Áudio e vídeo | **MEDIR** — se não usa, **desligar** | Processo residente de IA de áudio: candidato a CPU/DPC (LatencyMon) | Religar |
| Perfil por app: `rpcs3.exe` e `pcsx2-qt.exe` | Adrenalin → Jogos → Adicionar → apontar os .exe em `C:\Projetos\Criador De Apps Pedagógicos\ARENA\ARENA-unificado\emuladores\...` (os perfis antigos apontavam para o E:, que não tem mais os emuladores — refazer) | Chill **off**, Boost **off**, Anti-Lag **MEDIR**, Enhanced Sync **MEDIR** | Configuração isolada por emulador | Remover o perfil |

## 7. USBDeview + GInput (dispositivos e entrada)

**Status observado:** controle `Dispositivo de Jogo do Xbox` (GameSir G7 HE, XInput/GIP), dongle
`JBL Quantum810 Wireless`, e **`AURA LED Controller` em estado de ERRO** (controlador RGB USB da
placa sem software). **GInput não foi localizado como programa instalado**; o serviço Microsoft
`GameInputSvc` está ativo e preservado (seção 4.1). Bluetooth: nenhum adaptador enumerado (`bthserv` desabilitado).

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| Dispositivos fantasmas | USBDeview → Opções → "Mostrar dispositivos desconectados" → selecionar só os **desconectados** antigos → Desinstalar | Limpar entradas velhas | Menos enumeração/ruído de PnP | Reconectar o dispositivo (o Windows reinstala) |
| Porta do controle e do dongle | Painel traseiro da B550M | Portas USB **diretas da placa**, sem hub/painel frontal | Menos latência e menos desconexões | Trocar de porta |
| AURA LED Controller em erro | Gerenciador de Dispositivos → Dispositivos USB → AURA LED Controller → **Desabilitar** (se não usa RGB) — *MEDIR no LatencyMon* | Desabilitado | Dispositivo em erro pode gerar tentativas de reenumeração (DPC) | Habilitar |
| Suspensão seletiva USB | — | Cuidado pelo **módulo 04** (plano de energia) | — | `RB_04_Energia.ps1` |
| GInput | — | Confirmar o que é "GInput" na sua máquina | — | — |

## 8. JBL QuantumENGINE (seção 12.6)

**Status observado:** sobe com o Windows (`QuantumEngine.exe -AutoStart` no Run) e o serviço
`QuantumService` está em Automático/Executando. Instala driver de áudio virtual → **candidato a DPC**.

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| Teste de DPC | LatencyMon 10 min com o QuantumENGINE aberto × fechado | **MEDIR** | Se `Quantum*` aparecer no topo de "highest execution", sessões sem ele | — |
| Áudio espacial (QuantumSURROUND / DTS) | QuantumENGINE → Áudio | Desligado se não usa — **MEDIR** | Menos processamento no caminho de áudio | Religar |
| Rodar sem ele na sessão | Fechar o app pela bandeja antes do `NoDamage.bat` | Se o LatencyMon acusar | Menos latência; a mixagem Game/Chat volta ao padrão | Abrir de novo |

## 9. Process Lasso Pro (dono de afinidade/prioridade — seção 12)

**Status observado (`C:\ProgramData\ProcessLasso\config\prolasso.ini`):**
- **SmartTrim LIGADO** (`SmartTrimIsEnabled=true`) → conflita com o ISLC (dono da memória). → **Desligar**.
- **Máscaras RÍGIDAS** de afinidade (`DefaultAffinitiesEx`) para OBS (`8-11`) e PCSX2 (`0-1`): **proibido pela seção 10.2**.
  Somadas aos CPU Sets, o PCSX2 ficava efetivamente em **1 núcleo lógico** e o OBS em 2. → **o módulo 11 removeu
  essas duas** (com backup) e definiu CPU Sets + prioridades da sessão (emulador High, OBS Above Normal).
- `msedge.exe` em prioridade **High** (+ I/O alta) → compete com o emulador quando o navegador está aberto. → **Normal**.
- `audiodg.exe` com afinidade rígida `0-7;9-11` → recomendado remover (áudio sem máscara).
- Lista `EfficiencyMode` inclui OBS, PCSX2 e jogos → **conferir na GUI** que está "Desligado/Nunca" para eles
  (Modo de Eficiência = EcoQoS = clock reduzido).

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| SmartTrim | Process Lasso → Memória → SmartTrim | **Desligado** | Um dono só para memória (ISLC) | Religar |
| Prioridade do Edge | Clique direito em `msedge.exe` → Prioridade da CPU → Sempre → Normal | **Normal** | Emulador não divide a classe High com o navegador | Voltar para High |
| Afinidade do `audiodg.exe` | Clique direito → Afinidade da CPU → Sempre → Redefinir | **Sem máscara** | Áudio não fica preso a um subconjunto de núcleos | Reaplicar |
| Modo de Eficiência | Clique direito no processo → Modo de eficiência | **Desligado** para OBS, emuladores e jogos | Sem EcoQoS derrubando clock | Inverter |
| Regras da sessão (OBS/RPCS3/PCSX2) | Feitas pelo **módulo 11** | — | — | `RB_11_Perfis.ps1` restaura o `.ini` original |

## 10. ParkControl Pro (plano de energia em runtime)

**Status observado:** **Dynamic Boost ligado** — ativo = *Bitsum Highest Performance*; ocioso (300 s) = *Alto desempenho*
(`d1823d9c…`). Process Lasso também inicia com *Bitsum Highest Performance*. Existem **13 cópias** do plano
"Desempenho Máximo" criadas por execuções anteriores. O módulo 04 criou o *WinOpt Ultimate (modulo 04)*
(`37096392-…`) como linha de base; o ParkControl trocou de volta em minutos (comportamento esperado: ele é o dono).

> **Atenção — controle × ociosidade:** o Dynamic Boost decide "ocioso" pela última entrada de **teclado/mouse**.
> Controle XInput (GameSir G7 HE) **não conta**. Numa run jogada só no controle, após 300 s ele pode trocar para o
> plano de ocioso **no meio da gameplay** (troca de plano = possível micro-travada). Por isso o item abaixo é
> **[PRIORIDADE]**. O `ParkControl -setactive` do `NoDamage.bat` não resolve isso: com o Boost ligado, o
> ParkControl reassume o plano dele (testado em 04/10/2026: o comando retorna 0, mas o plano não muda).

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| **[PRIORIDADE]** Plano de "ocioso" do Boost | ParkControl → Dynamic Boost → plano de ocioso | **O mesmo plano do "ativo"** (ou desligar o Dynamic Boost durante as sessões) | Sem troca de plano no meio da run jogada no controle | Voltar ao *Alto desempenho* |
| Dynamic Boost | ParkControl → Dynamic Boost | Ligado só se o ocioso = ativo; senão **desligado** nas sessões | ParkControl continua dono do plano em runtime | Religar |
| Plano "ativo" do Boost | ParkControl → Dynamic Boost → plano ativo | *Bitsum Highest Performance* **ou** *WinOpt Ultimate (modulo 04)* — **MEDIR** | O módulo 04 só define a linha de base; o runtime é do ParkControl | Voltar ao Bitsum |
| Cópias duplicadas de "Desempenho Máximo" | `powercfg /list` → `powercfg /delete <GUID>` nas que **não** estão em uso | Opcional | Lista de planos limpa | Recriar com `powercfg -duplicatescheme` |

## 11. Xbox Game Bar (seção 4.1)

**Status observado:** o pacote `Microsoft.XboxGamingOverlay` **não está instalado** (nem provisionado) — removido por um debloat anterior.
O Modo de Jogo continua sendo do sistema; o app é só a interface (`Win+G`).

| Ajuste | Onde fica | Valor alvo | Efeito esperado | Como reverter |
|---|---|---|---|---|
| Reinstalar o Game Bar (se quiser `Win+G`) | Microsoft Store → "Xbox Game Bar" → Obter | Opcional | Volta o painel `Win+G`; Game DVR continua desligado pelo módulo 10 | Desinstalar pela Store |
