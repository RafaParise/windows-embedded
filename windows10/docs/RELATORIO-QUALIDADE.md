# Relatório de Qualidade — Auditoria do WinOptimizador

> Pedido: `docs\PLANO-AUDITORIA.md`. Ponto atual: `_auditoria\ESTADO.md`. Decisões do dono: seção
> "Decisões B" abaixo e `_logs\decisoes_adiadas.log`. Conflitos: `docs\CONFLITOS.md`.

## IMPEDIMENTOS

**Nenhum.** As duas portas da Fase 0 passaram:
- **Hardware (seção 1.3):** 2 × 8 GB em DIMM_A2 + DIMM_B2 (dual-channel), configurados a **3666 MT/s** (≥ 3200).
- **Integridade:** DISM `/ScanHealth` **sem corrupção** no `_baseline` original (04/10 09:07) e na foto nova da Fase 0.

---

# Antes (Fase 0 — 04 e 05/10/2026)

## 0. Como ler estes números

- O Windows **não foi reiniciado** desde que os módulos 01–15 foram aplicados (último boot: **03/10 23:12**;
  módulos aplicados em 04/10 entre 09:05 e 10:22). Serviços (02), timer (12), métricas do tema (15) e parte das
  políticas só valem depois do reinício.
- Por isso a medição desta sessão é **informativa**. A medição "antes" **oficial** segue o protocolo (logon →
  5 min parado → 3 × 10 min) e roda sozinha depois do próximo reinício: tarefa temporária
  `\WinOptimizador\AUDITORIA-POS-REINICIO`, saída em `_metricas\antes\pos_reinicio_<data>\`.
- O Claude Code ficou aberto durante as medições. As listas por processo **separam** os processos dele; os
  totais do sistema incluem esse custo.
- **Mudança de rumo do CLAUDE.md (05/10, ~00h):** o sistema-alvo passou a ser um Windows 10 IoT/LTSC portátil, e
  esta máquina virou a **base de comparação**. Detalhe em `docs\CONFLITOS.md` (C-13) e na seção 12.

## 1. Sistema e hardware (medido)

| Item | Valor |
|---|---|
| Windows | **Windows 11 Enterprise 25H2, build 26200.8328** (KB5083631, prévia de 30/04/2026), 64 bits, pt-BR, instalação "Client", instalado em 07/05/2026. Não é IoT/LTSC/Embedded |
| Placa e BIOS | ASUS TUF GAMING B550M-PLUS, BIOS 3621 (01/12/2025) |
| CPU / GPU | Ryzen 5 5600G (6c/12t) · Radeon Vega 7 integrada, driver **31.0.21925.1001** (Adrenalin 26.5.2 "Polaris & Vega", 19/05/2026), **WDDM 3.1** |
| RAM | 2 × 8 GB Asgard VMA45UG-MEC1U2AW2 a 3666 MT/s, dual-channel · **11,79 GB visíveis** (UMA de ~4 GB no BIOS) |
| Disco do sistema | NVMe **PCH-ALDPRO-512** (477 GB), controlador **InnoGrit** (PCI `VEN_1DBE&DEV_5236`), saudável, 32 °C, desgaste 0% |
| HDDs | D: ST1000LM024 (932 GB) e G: ST500LM012 (466 GB) — Samsung SpinPoint M8 com marca Seagate |
| SSD USB | E: KODAK SSD X120 PRO 1 TB (ponte JMicron), 6.559 h ligado, 45 °C |
| Rede | **Só Wi-Fi**: Intel AX210 (driver 24.30.1.1), perfil **Público**, DNS 8.8.8.8 / 8.8.4.4 |
| Áudio | JBL Quantum810 Wireless (driver JBL 2.0.0.27) + áudio HD da AMD (HDMI) |
| HAGS | `dxdiag`: **DriverSupportState: AlwaysOff** → o driver da Vega 7 **não suporta** (o `HwSchMode=2` é inerte) |
| MPO | `dxdiag`: **MaxPlanes 1 / Not Supported** → a Vega 7 **não usa MPO** (o `OverlayTestMode=5` é inerte) |
| Timer | Resolução atual **0,5 ms** (mais fina 0,5; mais grossa 15,625) — ISLC + `GlobalTimerResolutionRequests=1` |

## 2. Testes de referência (o que já existia no projeto)

| Teste | Resultado |
|---|---|
| **Regressão: os 15 módulos em DryRun** (`testes\Regressao-DryRun.ps1`, 48 s) | **246 itens no alvo, 0 bloqueios, 0 erros.** Uma deriva: o 05 "faria: desabilitar tarefa `UpdateOrchestrator\Schedule Work`" — o Windows a religou (ver seção 8). O 07 lista as 3 verificações (DISM, SFC, chkdsk), o 09 lista o `AnalyzeComponentStore` e o 14 lista a atualização de assinaturas: são planos de leitura, não deriva |
| DISM `/ScanHealth` | Sem corrupção (baseline original e foto nova) |
| SFC `/verifyonly` (07, 04/10 10:21) | 1 arquivo apontado: `Modules\Appx\pt-BR\Appx.psd1` — já adiado (B-10) |
| Integridade das listas de preservação | Nenhum serviço da seção 4 com início alterado pela regressão; Appx preservados presentes |

## 3. Medições (informativas — sessão sem reinício)

Ferramenta nova: `ferramentas\Medir.ps1` (somente leitura; contadores brutos do WMI, que funcionam no Windows pt-BR).

| Métrica | Janela 1 | Janela 2 | Janela 3 | Validação (2 min, 05/10 05:18) |
|---|---|---|---|---|
| CPU média (p95) | 8,17% (21,3%) | 3,55% (4,83%) | 3,19% (3,92%) | 4,34% (5,17%) — **3,58% sem o Claude Code** |
| % DPC | 0,132% | 0,116% | 0,109% | 0,118% |
| DPCs por segundo | 2.258 | 1.509 | 1.329 | 1.350 |
| Gravação no SSD | **3.653 MB em 10 min** (rajada) | 22 MB (133 MB/h) | 17 MB (100 MB/h) | 166 MB/h |
| Interrupção / trocas de contexto por s | — | — | — | 0,205% / 9.536 |

| Métrica (validação) | Valor |
|---|---|
| Memória em uso | 4.420 MB (**3.990 MB sem o Claude Code**) · standby 779 MB |
| Processos / threads / handles | 146 / 2.134 / 70.360 |
| Serviços rodando / processos svchost | 92 / 39 |
| Tarefas habilitadas / itens de inicialização / tarefas de logon | 205 / 4 / 32 |
| Boot (evento 100, últimos 10 boots) | **mediana 22,7 s** |
| SSD livre | 55,5 GB de 476 GB (11,7%) |
| Pagefile | automático; 3.119 MB alocados, 1.222 MB em uso (pico 3.119) |

**Achados da medição:**
1. **JBL QuantumENGINE é o maior consumo em repouso:** `QuantumEngine` 17% de um núcleo e `JBLQuantumControl`
   5,8% — juntos ~2/3 da CPU ociosa sem o Claude Code. O `QuantumServer` escuta 6 portas UDP na rede toda. É o
   teste que a seção 12.6 pede (sessão com e sem ele) — entra na Fase 4 e no roteiro manual.
2. **Rajada de 3,65 GB gravados no SSD** em 10 min (janela 1), sem repetir nas janelas 2 e 3. O detalhe por
   processo dessa janela se perdeu por um defeito da primeira versão do `Medir.ps1` (corrigido e validado). A
   medição oficial pós-reinício mostra se a rajada se repete e quem a causa.
3. Repouso da janela 3 (a mais calma): **CPU 3,2%, 100 MB/h no SSD**. É a referência informal até a medição oficial.

## 3b. Medição "antes" OFICIAL (pós-reinício, protocolo do plano)

Tarefa `AUDITORIA-POS-REINICIO` (sem elevação): 3 rodadas completas — 05/10 15:53, 05/10 17:18 e **06/10 09:49
(a mais limpa, usada como referência)**; a de 07/10 05:05 foi interrompida (código 0xC000013A, sem dados).
Arquivos: `_metricas\antes\pos_reinicio_*\medicao.json`.

| Métrica (mediana das 3 janelas de 10 min) | 05/10 15:53 | 05/10 17:18 | **06/10 09:49** |
|---|---|---|---|
| CPU média (p95) | 5,8% (12,0%) | 5,3% (11,8%) | **4,0% (7,2%)** |
| % DPC · DPCs/s | 0,103% · 1.671 | 0,156% · 1.770 | **0,111% · 1.348** |
| % interrupção | 0,188% | 0,234% | **0,205%** |
| Trocas de contexto/s | 9.699 | 14.454 | **14.161** |
| Gravação no SSD (MB/h) | 2.142 | 3.000 | **1.820** (janelas: 5.459 · 805 · 1.820) |
| Memória em uso | 2.948 MB | 5.336 MB | **5.137 MB** |

Foto de 06/10: 126 processos · 35 svchost · **80 serviços rodando** · **161 tarefas habilitadas** · 28 tarefas de
logon · 72 portas em escuta. Timer: 15,625 ms no início → 0,5 ms no fim (o ISLC sobe depois do logon).

**O que pesa no repouso (06/10):**
- **JBL** (`JBLQuantumControl` 5,8% + `QuantumEngine` 4,8% de um núcleo lógico) — o maior consumo fixo, em toda janela.
- **O Edge estava aberto** durante a medição (o protocolo pede nada aberto): seus processos gravaram 120–230 MB por
  janela no SSD. Contamina a gravação em disco; na medição "depois" o Edge precisa estar fechado.
- **Defender (`MsMpEng`) gravou 580 MB na 1ª janela** (assinaturas/varredura pós-boot) — junto com o Edge, explica a
  "rajada" no SSD vista na Fase 0.
- `dwm` ~4–5%, `explorer` 6,5% só na 1ª janela, `System` ~3%.
- O evento de tempo de boot (ID 100) não pode ser lido sem elevação (registrado pela própria ferramenta).

Ainda faltam, do roteiro (parte manual): LatencyMon e a gravação de referência no OBS (`_metricas\manual\` vazio).

## 4. Drivers e dispositivos

| Classe | Dispositivo | Versão | Data |
|---|---|---|---|
| Vídeo | AMD Radeon(TM) Graphics | 31.0.21925.1001 | 19/05/2026 |
| Áudio | JBL Quantum810 Wireless (Game e Chat) | 2.0.0.27 (JBL) | 21/06/2026 |
| Áudio | AMD High Definition Audio Device · AMD Streaming Audio | 10.0.1.30 · 1.0.0.9 | 2025 · 2024 |
| Rede | Intel Wi-Fi 6E AX210 | 24.30.1.1 | 02/03/2026 |
| Armazenamento | Standard NVM Express Controller (Microsoft) · UAS Mass Storage (Microsoft) | 10.0.26100.8328 | — |
| Chipset AMD | GPIO 2.0.1.0 · SMBus 5.12.0.38 · Crash Defender 23.19.0.6 · Link Controller Emulation 23.19.0.1 | — | 2017–2026 |

- **Drivers de terceiros no repositório:** 29 (AMD 15, NVIDIA 4, Microsoft 4, Intel 2, JBL 2, Npcap 1, Samsung 1).
  **Os 4 da NVIDIA são sobras** (não existe GPU NVIDIA; nenhum dispositivo, presente ou desconectado, os usa) →
  Fase 2, lote L04. **Correção de 05/10:** o da **Samsung** (`oem14.inf`, `sm733nw.inf`) **não é sobra** — é o
  driver do **monitor SyncMaster 733NW em uso**. Fica.
- **Dispositivos "com erro":** 3, todos **desativados** (código 22), e nenhum com falha: Timer de eventos de alta
  precisão/HPET (B-17), AMD Crash Defender e AURA LED Controller.
- **Candidatos a latência DPC (seção 12.6):** drivers de terceiros no kernel — `amdfendr` (Crash Defender, ativo
  mesmo com o dispositivo desativado), `AMDRyzenMasterDriverV20`, `AMDSAFD`, `AMDXE`, `amdwddmg`,
  `AtiHDAudioService`, `HarmanAudioService` (JBL), **`EUDCPEPM` e `EUEDKEPM` (EaseUS, sempre carregados)**,
  `Netwtw14` (Wi-Fi Intel) e **`npcap`** (captura de pacotes, com tarefa de boot). LatencyMon decide (roteiro manual).

## 5. Armazenamento

| Item | Valor |
|---|---|
| TRIM | **Ligado** (`DisableDeleteNotify = 0` em NTFS e ReFS) |
| Mídia | C: SSD NVMe · D:/G: HDD SATA · E: SSD por USB |
| Espaço | C: 55,5 GB livres (11,7%) · **D: 14,8 GB (1,6%)** · **G: 0,3 GB (0,1%)** · E: 184 GB (19,4%). **Depois da B-11 (05/10 14:03): C: 82,3 GB livres** |
| Hibernação | Desligada (`HibernateEnabled=0`, sem `hiberfil.sys`); Fast Startup desligado |
| Pagefile | Automático no C: (3,1 GB) |
| Restauração | Ligada no C:, cota **5% (23,8 GB)**, 2,49 GB usados; pontos **#86, #87 e #88 ("Antes da auditoria", 04/10 12:37 — feito pelo Rafael)**. `SystemRestorePointCreationFrequency = 0` (já estava assim antes da auditoria: é o valor a devolver no fim) |
| Armazenamento reservado | Desabilitado |
| WinSxS | 11,36 GB reais (7,66 GB compartilhados com o Windows); **3,46 GB recuperáveis**; limpeza recomendada (B-08) |
| Maiores pastas do C: | `C:\Projetos` **279,5 GB** · `C:\Users` 68,1 GB · **`C:\WRB` 19,24 GB reais** (B-11; a Fase 0 contou 40,3 GB porque somou a vista virtual da imagem montada em `mount_ro`) · `C:\Windows` 28,2 GB · jogos na raiz do C: ~35 GB (GTA SA 14,2; Baldur's Gate EE 8,3; Batman AA 7,9; GTA VC 4,2; GTA 3 1,2) · Program Files 9,2 + 10,6 GB |

**SSD USB E: (KODAK X120 PRO 1 TB, ponte JMicron JMS578) — testes só de leitura de 05/10 ~11:20**, feitos com a
autorização do Rafael ("total autonomia para acessar … discos removíveis … para realizar as etapas e testes"):

| Teste | E: (USB) | C: (NVMe) | Leitura |
|---|---|---|---|
| Saúde (contadores de confiabilidade) | Healthy · 0 erros de leitura · 45 °C · 6.579 h ligado | Healthy · 31 °C | Pode guardar a cópia da B-11 |
| Ponte e protocolo | **UASP** (`UASPStor`, VID_152D PID_0578) | NVMe | O melhor modo possível por USB |
| TRIM | Suportado | Suportado | — |
| **Alinhamento da partição** | **Não alinhada**: E: começa em 228.588.544 bytes (sobra 3.072 por 4 KiB); MSR e recuperação também | Alinhada (1 MiB) | Herança do clone. Em SSD, cada escrita que cruza a borda de 4 KiB vira duas (mais desgaste e escrita mais lenta). Corrigir só pelo EaseUS (seção 12) → **B-19** |
| **Tipo de mídia visto pelo Windows** | **"Unspecified" + "Executa busca normal"** (a ponte não informa que é SSD) | SSD, sem penalidade de busca | O "Otimizar Unidades" decide entre TRIM e desfragmentar por essa informação |
| Leitura sequencial (WinSAT, 64 KiB) | **394,6 MB/s** | 2.274,8 MB/s | USB **5,8× mais lento** (perto do teto do USB 3.0) |
| Leitura aleatória (WinSAT, 16 KiB) | **107,0 MB/s** | 719,0 MB/s | USB **6,7× mais lento**: é o que pesa no carregamento de jogos e caches de shader |

Arquivo bruto: `_metricas\disco_usb\winsat_leitura_20261005_1119.txt`. Sem teste de escrita (o E: é o clone/backup).

**Para a Fase 4 (dono: módulo 09):** a tarefa `ScheduledDefrag` roda `defrag.exe -e D: G: -h -o -$` (os HDDs ficam com
o Defraggler, como manda a seção 12), mas **não exclui o E:**. Como o Windows enxerga o E: com penalidade de busca, a
manutenção automática pode **desfragmentá-lo como HD** em vez de só fazer TRIM. A tarefa ainda não rodou depois do
módulo 09 (última execução "nunca"; o log do Agendador está desligado). Conferir na tela "Otimizar Unidades" (coluna
"Tipo de mídia") e, se aparecer "Unidade de disco rígido", excluir o E: também — sem desligar o agendamento (11.2).
Mesmo cuidado na Fase 7: rodando o Windows pelo USB, o disco do sistema seria esse.

Observação de espaço (prioridade 5 da seção 1.2): os jogos GTA SA, Batman AA e GTA VC existem **duas vezes**
(na raiz do C: e dentro de `C:\Projetos\Windows 10 Embeeded`). A regra 2 proíbe apagar jogos: fica só o registro.

## 6. Inventário completo (com dono da camada)

Dados completos (um JSON por área) em `_auditoria\fase0\inventario\`, gerados por `ferramentas\Inventario.ps1`.

| Área | Contagem | Destaques |
|---|---|---|
| Serviços | 278 · 91 rodando · 56 automáticos | Rodando por dono: Windows 45 · preservados da seção 4 = 31 · privacidade/telemetria 6 · Hyper-V 2 · Defender/Firewall 2 · AMD 1 · **JBL 1** · Process Lasso 1 · Wi-Fi 1 · Search 1 · Update 1. Automáticos parados: `AppXSvc`, `edgeupdate`, `sppsvc` (normais) e **`ElevExec` (EaseUS)** |
| Processos (foto) | 144 · 40 svchost | Maiores em RAM: Edge (~880 MB somando os processos), Claude Code (~795 MB), Defender (367 MB), Explorer (173 MB), **JBL (188 MB)** |
| Tarefas agendadas | 265 · **205 habilitadas** | Por dono: Windows 151 · **privacidade/telemetria ainda habilitadas: 28** · AMD 6 · Defender 5 · Update 4 · Edge 2 · Process Lasso 2 · ISLC, ParkControl, Npcap, Otimizar Unidades, WinOptimizador, **Wise**, **X-Mouse** (1 cada). **37 das tarefas listadas como candidatas pelo 03 continuam habilitadas** |
| Inicialização | Run/pastas: 4 · tarefas de logon: 32 | Ligado: **JBL QuantumENGINE**. Desligados: Steam, ícone da Segurança do Windows, AMD Noise Suppression. Tarefas de logon de terceiros: **X-Mouse Button Control** (ferramenta fora da tabela da seção 12), ISLC, Process Lasso (2), ParkControl, **Wise Memory Optimizer (rodando: desvio 10.3/12.2)**, AMD (StartCN, **StartDVR** = gravador da AMD, ModifyLinkUpdate), Edge Update |
| Appx | 85 do usuário · 20 provisionados | 43 do sistema, 24 frameworks, 13 preservados (4.1), manter (12.8: Notepad, Calculadora, Terminal, Store, Edge, **GameSir Nexus**, Notepad++). **Candidatos: Paint (B-04) e Python 3.13 da Store**. Game Bar ausente (B-03) |
| Capabilities | 39 instaladas | Candidatas (11.1 item 6): **23 pacotes de driver de Wi-Fi e Ethernet de outros fabricantes** (Broadcom, Qualcomm, Realtek, Marvell, Ralink, Intel antigos, VMware), MathRecognizer, Wallpapers.Extended, OneSync, Handwriting/OCR/Speech pt-BR (avaliar), VBScript (avaliar), `Sense.Client` (Defender for Endpoint, não usado — componente de segurança: Classe B) |
| Recursos opcionais | 18 ligados | **Hyper-V completo** (hipervisor desligado: vmms, HNS, `vEthernet (Default Switch)`, porta 2179, proxy DNS UDP 53), WorkFolders-Client, SmbDirect, MSRDC-Infrastructure, WCF (2) — candidatos. Manter: NetFx3 (jogos antigos), DirectPlay/LegacyComponents (jogos antigos), MediaPlayback, Search |
| Rede | 1 adaptador físico (Wi-Fi) + `vEthernet (Default Switch)` do Hyper-V ativo | Wi-Fi em perfil **Público** |
| Firewall | 3 perfis ligados · 456 regras (237 ligadas; 163 de entrada liberada) | **63 regras de programas que não existem mais** (Media Center, p2phost, o ARENA antigo no OneDrive). Regras de entrada do Hyper-V ligadas em todos os perfis |
| Portas em escuta na rede toda | 62 pontos (TCP+UDP) | **445 (SMB, servidor de arquivos)** · **2179 (Hyper-V vmms)** · 5040/UDP 5050 (CDPSvc) · **UDP 53 (proxy DNS do HNS/compartilhamento)** · 135 e 49664–49668 (RPC, normais) · UDP 5353/5355 (mDNS/LLMNR) · **6 portas UDP do JBL QuantumServer** |
| Políticas aplicadas | 445 valores | Privacidade 152 (13 + O&O) · **Edge 151** · Update 38 · UAC 8 · Defender 4 · anteriores ao projeto sem dono: 48 + **Brave 24** + Área de Trabalho Remota 14 + NCSI 2 + **QoS/Psched 2** + **Restrição de software (SRP) 2** |
| Associações | Visualizador de Fotos clássico | Ver `_auditoria\fase0\inventario\associacoes.json` (`PhotoViewer.dll` presente; extensões que apontam para ele) |
| Atalhos e ícones | Área de trabalho, Iniciar, barra | 1 atalho quebrado (`Texmod.exe` no OneDrive); Shell Icons → `C:\Windows\Win98Icons` (B-15); cursores NFS no OneDrive |

## 7. Toda chave de Registro que o projeto toca

176 chaves, lidas dos transcripts dos módulos em DryRun + valor atual do Registro: **Anexo A** (gerado por
`testes\Regressao-DryRun.ps1`; cópia em `_auditoria\fase0\regressao\REGISTRO-ATUAL.md`). Nenhuma em deriva.
Pela pesquisa da Fase 1, três delas **não fazem nada nesta máquina**: `HwSchMode` (driver não suporta HAGS),
`OverlayTestMode` (Vega sem MPO) e três valores da tarefa MMCSS "Games" (GPU Priority, SFIO Priority e Priority
com categoria High — "não usados" pela documentação). E uma **faz o contrário do pretendido**:
`SystemResponsiveness = 10` reserva **menos** CPU ao que não é MMCSS (o x264 do OBS) do que o original 0, que a
documentação trata como 20 (C-07).

## 8. Mudanças órfãs e itens revertidos

Ferramenta nova: `ferramentas\Comparar-Baseline.ps1` → `_auditoria\fase0\comparacao\COMPARACAO.md`.

- **Mudanças órfãs desde o `_baseline` (04/10 09:05): nenhuma.** Toda divergência tem módulo, log ou é ruído
  (228 diferenças voláteis ignoradas: diagnóstico do VSS, saúde do TCP, contadores). As regras de firewall novas
  da Store são efeito do registro da Store pelo módulo 01.
- **Itens que os módulos mudaram (230):** 119 seguem mudados · 109 já estavam no alvo · **1 REVERTIDO pelo
  Windows: a tarefa `\Microsoft\Windows\UpdateOrchestrator\Schedule Work`** (o 05 desativou às 09:36; às 10:20 ainda
  estava desativada; hoje está "Ready"). Desvio da 9.1. **Quem religa:** o arquivo da tarefa
  (`C:\Windows\System32\Tasks\Microsoft\Windows\UpdateOrchestrator\Schedule Work`) foi **reescrito pelo próprio
  Windows em 05/10 às 05:28:35** — o Orquestrador de Atualização/Medic recria a tarefa (o log operacional do
  Agendador está desligado, por isso não há o autor exato). Desativar a tarefa **não é durável**; travar o arquivo
  exigiria mexer em ACL dentro de `System32` (proibido, seção 3). A trava efetiva continua sendo a camada de
  política (`NoAutoUpdate=1`, `AUOptions=2`, `NoAutoRebootWithLoggedOnUsers=1`). Fase 2: provar, depois do
  reinício, que nada é baixado nem instalado sozinho (log do Windows Update) e decidir se o 05 deixa de mirar
  essa tarefa (para não acusar deriva toda vez).
- **Ajustes anteriores ao projeto, sem módulo** (não são "órfãos" pela definição, porque já estavam no
  `_baseline`; ficam para as Fases 2–4, com fonte): HPET desativado; AMD Crash Defender e AURA desativados;
  `bcdedit disabledynamictick/useplatformtick`; políticas QoS/Psched, NCSI, SRP, Brave e Área de Trabalho Remota;
  Edge com `SmartScreenEnabled=0` e `BrowserSignin=0`; exclusões do Defender para pastas de jogos; DNS 8.8.8.8 fixo;
  `DisableWindowsUpdateAccess=1`.

## 9. Pasta Win97 e ativos visuais

Detalhe em `docs\INVENTARIO-WIN97.md`. Resumo: nada da `Win97\` está em uso. Os 3 executáveis sem código-fonte e os
fragmentos de fonte foram **movidos** (não apagados) para `_incompleto\Win97\payload\retro\`. Os 627 ícones da
`Win97\` são cópias renomeadas de `C:\Windows\Win98Icons\` — esta sim **em uso** pelos Shell Icons, com origem não
registrada (B-15).

## 10. Desvios da seção 9 (só registro; correção Classe A na Fase 2)

| Item | Esperado | Atual | Desvio? |
|---|---|---|---|
| Defender: tempo real · modo · assinaturas | ligado · Normal · ≤ 2 dias | ligado · Normal · 0 dia (1.459.547.0) | não |
| Defender: fonte independente do WU | `SignatureFallbackOrder` com MMPC | MMPC | não |
| Defender: tarefa MMPC | roda todo dia | rodou em 05/10 06:00 com resultado 0 (conferido em 05/10 ~15h) | não |
| **Tamper Protection** | ligado (9.3) | desligado na Fase 0 → **ligado pelo Rafael em 05/10** (B-09) | resolvido |
| Exclusões | sem unidade inteira nem extensão | nenhuma unidade nem extensão; **pastas de jogos e a pasta inteira do projeto** | parcial (B-16) |
| Windows Update | serviço vivo; `NoAutoUpdate=1`; `AUOptions=2`; build fixada 25H2 | tudo conforme | não |
| Reinício automático | tarefas do Update Orchestrator desativadas | **`Schedule Work` religada pelo Windows** | **sim** |
| UAC | `EnableLUA=1`, `ConsentPromptBehaviorAdmin=0` | conforme | não |
| Firewall | 3 perfis ligados | conforme | não |

## 11. O que depende de internet (visto em repouso)

Conexões de saída na validação de 2 min: **Edge** (2 destinos HTTPS), **svchost** (HTTPS para 172.172.255.218 e
**8.8.4.4:443** — DNS sobre HTTPS do Google) e o **Claude Code** (sessão da auditoria). Nenhuma conexão de telemetria
aberta nos 2 min. A lista completa por processo e destino, com os nomes DNS resolvidos, vem na medição oficial
de 3 × 10 min (`conexoes_saida` e `dns_resolvidos_na_janela` em `medicao.json`).

## 12. Decisões B (o dono decide; passo a passo em `_logs\decisoes_adiadas.log`)

| ID | Decisão | Origem |
|---|---|---|
| B-01 | Desvincular a Conta Microsoft / bloquear contas MS | 13 (04/10) |
| B-02 | Voltar `disabledynamictick`/`useplatformtick` ao padrão | 10 (04/10) |
| B-03 | Reinstalar o Xbox Game Bar | 01 (04/10) |
| B-04 | Remover o Paint | 01 (04/10) |
| B-05 | Wi-Fi como conexão limitada | 05 (04/10) |
| B-06 | Conta Administrador de resgate | 06 (04/10) |
| B-07 | Reparo offline com ISO do 25H2 | 07 (04/10) |
| B-08 | Limpeza do WinSxS (3,46 GB) | 09 (04/10) |
| B-09 | Ligar o Tamper Protection — **FEITA pelo Rafael em 05/10** (conferido: ligado) | 14 (04/10) |
| B-10 | Reparar o `Appx.psd1` apontado pelo SFC | 07 (04/10) |
| B-11 | `C:\WRB` (19,24 GB reais, imagem WIM ainda montada): desmontar e mover para `E:\_arquivo_WRB` — **FEITA pelo Rafael em 05/10 13:55–14:03** (`B11-MOVER-WRB.bat`: 11 etapas OK, 0 erro, **19,77 GB liberados**; cópia conferida de novo pelo agente: 1.488 arquivos iguais ao manifesto). O agente não executou porque o Claude Code bloqueia apagar pasta na raiz do C: (regra 10; `docs\CONFLITOS.md` seção 3) | Fase 0 |
| B-12 | Atualizar além da 26200.8328 (riscos: `inpoutx64.sys`, áudio USB, AC-3, cursores) | Fase 1 |
| B-13 | Religar o SmartScreen do Edge | Fase 0 |
| B-14 | `BrowserSignin=0` no Edge — **aprovada 05/10 e APLICADA (lote L01)**: `16_Edge.ps1` tirou o valor de HKLM e HKCU; reversão provada (`RB_16_Edge` → voltou a 0 → reaplicado → 4ª rodada idempotente); pontos #96–#98 | Fase 0 |
| B-15 | Ícones Win98 em uso: manter os seus ou trocar por originais — **RESOLVIDA pelo Rafael em 07/10: usar os seus** (aparência Windows 97 completa, mods permitidos) | Fase 0 |
| B-16 | Estreitar as exclusões do Defender | Fase 0 |
| B-17 | HPET desativado no Gerenciador de Dispositivos | Fase 0 |
| B-18 | Migrar para Windows 10 IoT/LTSC portátil em SSD USB (rumo novo do CLAUDE.md) — **aprovada 05/10; feito o possível sem licença, sem formatar e sem BIOS**: E: inspecionado (clone/backup, não mexido), `MEDIR-PORTATIL.bat`, passo a passo B/C/D no roteiro (Parte 4); custo do USB medido na leitura (seção 5: 5,8× a 6,7× mais lento que o NVMe) | Fase 1 (pesquisa R4) |
| B-19 | Alinhar as partições do SSD USB E: a 4 KiB/1 MiB (hoje desalinhadas: herança do clone) — **só pelo EaseUS** (seção 12), com o E: em backup; só faz sentido se o sistema portátil for o clone (B-18, opção C). O Rafael esclareceu (05/10) que alinhou a **origem** antes de clonar: a origem (C:) está alinhada; a ferramenta de clonagem deslocou as partições do E: em 2.046 setores (medido duas vezes) | 05/10 (testes do E:) |
| B-20 | Apagar o relatório de travamento de **3,26 GB** `C:\Windows\LiveKernelReports\WATCHDOG-20260926-0349.dmp` (os 6 pequenos, 0,4 MB cada, ficam para diagnóstico) | 05/10 (revisão de pendências) |
| B-21 | `DisableWindowsUpdateAccess=1` (anterior ao projeto; trava a tela do Windows Update): manter a trava e usar o procedimento da seção 8 do `_logs\RELATORIO_FINAL.md`, ou tirar | 05/10 (revisão de pendências) |
| B-22 | Python 3.13 da Store (o comando `python3` aponta para ele; há também o Python 3.14 em `C:\Python314`, primeiro no PATH) | 05/10 (revisão de pendências) |

Revisão de todas as pendências (05/10/2026): `docs\PENDENCIAS.md`. Lista de limpeza da Fase 2 com prova e lotes
prontos (L03–L05): `docs\FASE2-LIMPEZA.md`.

---

## Anexo A — Toda chave de Registro que o projeto toca (176)

Gerado por `testes\Regressao-DryRun.ps1` (05/10/2026): chaves lidas dos transcripts dos módulos em DryRun; valor atual lido do Registro. "Padrão do Windows": política ausente = sem política; valor de usuário = perfil `HKU\.DEFAULT` quando existe; "— R3" = pesquisa da Fase 1 (fonte em `docs\PESQUISA-OTIMIZACOES.md`); "a confirmar" = sem fonte ainda (não se inventa padrão).

| Chave | Valor | Atual | Alvo do módulo | Padrão do Windows | Dono da camada | Módulo | Situação |
|---|---|---|---|---|---|---|---|
| `HKCU:\Control Panel\Colors` | `ActiveBorder` | 192 192 192 | 192 192 192 | 180 180 180 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `ActiveTitle` | 0 0 128 | 0 0 128 | 153 180 209 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `AppWorkspace` | 128 128 128 | 128 128 128 | 171 171 171 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `Background` | 0 128 128 | 0 128 128 | 0 0 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `ButtonAlternateFace` | 192 192 192 | 192 192 192 | 0 0 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `ButtonDkShadow` | 0 0 0 | 0 0 0 | 105 105 105 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `ButtonFace` | 192 192 192 | 192 192 192 | 240 240 240 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `ButtonHilight` | 255 255 255 | 255 255 255 | 255 255 255 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `ButtonLight` | 192 192 192 | 192 192 192 | 227 227 227 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `ButtonShadow` | 128 128 128 | 128 128 128 | 160 160 160 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `ButtonText` | 0 0 0 | 0 0 0 | 0 0 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `GradientActiveTitle` | 16 132 208 | 16 132 208 | 185 209 234 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `GradientInactiveTitle` | 192 192 192 | 192 192 192 | 215 228 242 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `GrayText` | 128 128 128 | 128 128 128 | 109 109 109 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `Hilight` | 0 0 128 | 0 0 128 | 0 120 212 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `HilightText` | 255 255 255 | 255 255 255 | 255 255 255 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `HotTrackingColor` | 0 0 128 | 0 0 128 | 0 102 204 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `InactiveBorder` | 192 192 192 | 192 192 192 | 244 247 252 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `InactiveTitle` | 128 128 128 | 128 128 128 | 191 205 219 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `InactiveTitleText` | 192 192 192 | 192 192 192 | 0 0 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `InfoText` | 0 0 0 | 0 0 0 | 0 0 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `InfoWindow` | 255 255 225 | 255 255 225 | 255 255 225 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `Menu` | 192 192 192 | 192 192 192 | 240 240 240 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `MenuBar` | 192 192 192 | 192 192 192 | 240 240 240 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `MenuHilight` | 0 0 128 | 0 0 128 | 0 120 212 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `MenuText` | 0 0 0 | 0 0 0 | 0 0 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `Scrollbar` | 192 192 192 | 192 192 192 | 200 200 200 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `TitleText` | 255 255 255 | 255 255 255 | 0 0 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `Window` | 255 255 255 | 255 255 255 | 255 255 255 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `WindowFrame` | 0 0 0 | 0 0 0 | 100 100 100 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Colors` | `WindowText` | 0 0 0 | 0 0 0 | 0 0 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop` | `AutoColorization` | 0 | 0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `CaptionFont` | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,188,2,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,188,2,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 244,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,5,0,83,0,101,0,103,0,111,0,101,0,32,0,85,0,73,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `CaptionHeight` | -270 | -270 | -330 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `CaptionWidth` | -270 | -270 | -330 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `IconFont` | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 244,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,5,0,83,0,101,0,103,0,111,0,101,0,32,0,85,0,73,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `MenuFont` | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 244,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,5,0,83,0,101,0,103,0,111,0,101,0,32,0,85,0,73,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `MenuHeight` | -270 | -270 | -285 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `MenuWidth` | -270 | -270 | -285 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `MessageFont` | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 244,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,5,0,83,0,101,0,103,0,111,0,101,0,32,0,85,0,73,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `ScrollHeight` | -240 | -240 | -255 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `ScrollWidth` | -240 | -240 | -255 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `SmCaptionFont` | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,188,2,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,188,2,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 244,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,5,0,83,0,101,0,103,0,111,0,101,0,32,0,85,0,73,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `SmCaptionHeight` | -225 | -225 | -330 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `SmCaptionWidth` | -225 | -225 | -330 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Control Panel\Desktop\WindowMetrics` | `StatusFont` | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 245,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,3,0,77,0,105,0,99,0,114,0,111,0,115,0,111,0,102,0,116,0,32,0,83,0,97,0,110,0,115,0,32,0,83,0,101,0,114,0,105,0,102,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 | 244,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,144,1,0,0,0,0,0,1,0,0,5,0,83,0,101,0,103,0,111,0,101,0,32,0,85,0,73,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\input\Settings` | `InsightsEnabled` | 0 | 0 | a confirmar | a confirmar | 13_Privacidade | no alvo |
| `HKCU:\SOFTWARE\Microsoft\InputPersonalization` | `RestrictImplicitInkCollection` | 1 | 1 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\SOFTWARE\Microsoft\InputPersonalization` | `RestrictImplicitTextCollection` | 1 | 1 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\SOFTWARE\Microsoft\InputPersonalization\TrainedDataStore` | `HarvestContacts` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\SOFTWARE\Microsoft\Siuf\Rules` | `NumberOfSIUFInPeriod` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy` | `HasAccepted` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo` | `Enabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications` | `GlobalUserDisabled` | 1 | 1 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone` | `Value` | Allow | Allow | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone\NonPackaged` | `Value` | Allow | Allow | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `RotatingLockScreenOverlayEnabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SilentInstalledAppsEnabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SoftLandingEnabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SubscribedContent-310093Enabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SubscribedContent-338387Enabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SubscribedContent-338388Enabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SubscribedContent-338389Enabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SubscribedContent-338393Enabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SubscribedContent-353694Enabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SubscribedContent-353696Enabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager` | `SystemPaneSuggestionsEnabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent` | `AccentColorMenu` | -8388608 | 4286578688 | -2656256 (HKU\.DEFAULT) | a confirmar | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent` | `AccentPalette` | 166,166,227,0,102,102,194,0,51,51,163,0,0,0,128,0,0,0,107,0,0,0,82,0,0,0,56,0,247,99,12,0 | 166,166,227,0,102,102,194,0,51,51,163,0,0,0,128,0,0,0,107,0,0,0,82,0,0,0,56,0,247,99,12,0 | 153,235,255,0,76,194,255,0,0,145,248,0,0,120,212,0,0,103,192,0,0,62,146,0,0,26,104,0,247,99,12,0 (HKU\.DEFAULT) | a confirmar | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent` | `StartColorMenu` | -9764864 | 4285202432 | -4563200 (HKU\.DEFAULT) | a confirmar | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` | `ShowSyncProviderNotifications` | 0 | 0 | a confirmar | Aparência — módulo 15 | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` | `Start_AccountNotifications` | 0 | 0 | a confirmar | Aparência — módulo 15 | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` | `Start_IrisRecommendations` | 0 | 0 | a confirmar | Aparência — módulo 15 | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` | `Start_TrackProgs` | 0 | 0 | a confirmar | Aparência — módulo 15 | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` | `TaskbarGlomLevel` | 2 | 2 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` | `UseCompactMode` | 1 | 1 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel` | `{20D04FE0-3AEA-1069-A2D8-08002B30309D}` | 0 | 0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel` | `{59031a47-3f72-44a7-89c5-5595fe6b30ee}` | 0 | 0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel` | `{645FF040-5081-101B-9F08-00AA002F954E}` | 0 | 0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel` | `{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}` | 0 | 0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy` | `TailoredExperiencesWithDiagnosticDataEnabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications` | `ToastEnabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Run` | `OOShutUp10` | (ausente) | (ausente) | a confirmar | a confirmar | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Search` | `BingSearchEnabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` | `AppsUseLightTheme` | 1 | 1 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` | `ColorPrevalence` | 0 | 0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize` | `SystemUsesLightTheme` | 1 | 1 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement` | `ScoobeSystemSettingEnabled` | 0 | 0 | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Microsoft\Windows\DWM` | `AccentColor` | -8388608 | 4286578688 | -2852864 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\DWM` | `ColorizationAfterglow` | -1006632832 | 3288334464 | -1006602028 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\DWM` | `ColorizationColor` | -1006632832 | 3288334464 | -1006602028 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\DWM` | `ColorPrevalence` | 1 | 1 | 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Microsoft\Windows\DWM` | `EnableWindowColorization` | 1 | 1 | 0 (HKU\.DEFAULT) | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKCU:\Software\Policies\Microsoft\Windows\CloudContent` | `DisableSoftLanding` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Policies\Microsoft\Windows\CloudContent` | `DisableTailoredExperiencesWithDiagnosticData` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Policies\Microsoft\Windows\CloudContent` | `DisableWindowsSpotlightFeatures` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKCU:\Software\Policies\Microsoft\Windows\Explorer` | `DisableSearchBoxSuggestions` | 1 | 1 | ausente (sem política) | a confirmar | 13_Privacidade | no alvo |
| `HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot` | `TurnOffWindowsCopilot` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile` | `NetworkThrottlingIndex` | 10 | 10 | 10 — R3 | Agendamento/MMCSS — módulo 03 | 03_Registro | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile` | `SystemResponsiveness` | 10 | 10 | 20 (doc MMCSS: abaixo de 10 vira 20) — R3 | Agendamento/MMCSS — módulo 03 | 03_Registro | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` | `GPU Priority` | 8 | 8 | 8 ("not yet used" pela doc) — R3 | Agendamento/MMCSS — módulo 03 | 03_Registro | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` | `Priority` | 6 | 6 | 2 (com High é sempre 2) — R3 | Agendamento/MMCSS — módulo 03 | 03_Registro | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` | `Scheduling Category` | High | High | Medium — R3 | Agendamento/MMCSS — módulo 03 | 03_Registro | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games` | `SFIO Priority` | High | High | Normal ("not used") — R3 | Agendamento/MMCSS — módulo 03 | 03_Registro | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location` | `Value` | Deny | Deny | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone` | `Value` | Allow | Allow | a confirmar | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons` | `10` | C:\WINDOWS\Win98Icons\ico\network_drive_unavailable.ico,0 | C:\WINDOWS\Win98Icons\ico\network_drive_unavailable.ico,0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons` | `5` | C:\WINDOWS\Win98Icons\ico\floppy_drive_5-25.ico,0 | C:\WINDOWS\Win98Icons\ico\floppy_drive_5-25.ico,0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons` | `6` | C:\WINDOWS\Win98Icons\ico\floppy_drive_3-5.ico,0 | C:\WINDOWS\Win98Icons\ico\floppy_drive_3-5.ico,0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons` | `8` | C:\WINDOWS\Win98Icons\ico\hard_disk_drive.ico,0 | C:\WINDOWS\Win98Icons\ico\hard_disk_drive.ico,0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons` | `9` | C:\WINDOWS\Win98Icons\ico\network_drive.ico,0 | C:\WINDOWS\Win98Icons\ico\network_drive.ico,0 | a confirmar | Aparência — módulo 15 | 15_Classico | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection` | `AllowTelemetry` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` | `ConsentPromptBehaviorAdmin` | 0 | 0 | 5 (padrão de instalação) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 06_Acesso | no alvo |
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` | `EnableLUA` | 1 | 1 | 1 (padrão de instalação) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 06_Acesso | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Dsh` | `AllowNewsAndInterests` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Edge` | `BackgroundModeEnabled` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Edge` | `DiagnosticData` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Edge` | `EdgeShoppingAssistantEnabled` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Edge` | `HubsSidebarEnabled` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Edge` | `PersonalizationReportingEnabled` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Edge` | `ShowRecommendationsEnabled` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Edge` | `StartupBoostEnabled` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Edge` | `UserFeedbackAllowed` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice` | `AllowFindMyDevice` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\InputPersonalization` | `AllowInputPersonalization` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows` | `CEIPEnable` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection` | `DisableRealtimeMonitoring` | (ausente) | (ausente) | ausente (sem política) | Defender — módulo 14 (9.3) | 14_Defender | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo` | `DisabledByGroupPolicy` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat` | `AITEnable` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat` | `DisableInventory` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat` | `DisableUAR` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy` | `LetAppsRunInBackground` | 2 | 2 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent` | `DisableCloudOptimizedContent` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent` | `DisableWindowsConsumerFeatures` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection` | `AllowDeviceNameInTelemetry` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection` | `AllowTelemetry` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection` | `DisableOneSettingsDownloads` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection` | `DoNotShowFeedbackNotifications` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection` | `LimitDiagnosticLogCollection` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection` | `LimitDumpCollection` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization` | `DODownloadMode` | 0 | 0 | ausente (sem política) | Windows Update — módulo 05 | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\HandwritingErrorReports` | `PreventHandwritingErrorReports` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors` | `DisableLocation` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors` | `DisableLocationScripting` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors` | `DisableWindowsLocationProvider` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization` | `NoLockScreenCamera` | 1 | 1 | ausente (sem política) | a confirmar | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync` | `DisableSettingSync` | 2 | 2 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync` | `DisableSettingSyncUserOverride` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System` | `AllowClipboardHistory` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System` | `AllowCrossDeviceClipboard` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System` | `EnableActivityFeed` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System` | `PublishUserActivities` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\System` | `UploadUserActivities` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\TabletPC` | `PreventHandwritingDataSharing` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting` | `Disabled` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search` | `AllowCloudSearch` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search` | `AllowCortana` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search` | `ConnectedSearchUseWeb` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search` | `DisableWebSearch` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search` | `EnableDynamicContentInWSB` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI` | `AllowRecallEnablement` | 0 | 0 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI` | `DisableAIDataAnalysis` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI` | `DisableClickToDo` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot` | `TurnOffWindowsCopilot` | 1 | 1 | ausente (sem política) | Privacidade — O&O ShutUp10 (nativo no módulo 13) | 13_Privacidade | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `DeferFeatureUpdates` | 1 | 1 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `DeferFeatureUpdatesPeriodInDays` | 365 | 365 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `DeferQualityUpdates` | 1 | 1 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `DeferQualityUpdatesPeriodInDays` | 7 | 7 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `ProductVersion` | Windows 11 | Windows 11 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `TargetReleaseVersion` | 1 | 1 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` | `TargetReleaseVersionInfo` | 25H2 | 25H2 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` | `AUOptions` | 2 | 2 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` | `NoAutoRebootWithLoggedOnUsers` | 1 | 1 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU` | `NoAutoUpdate` | 1 | 1 | ausente (sem política) | Windows Update — módulo 05 | 05_Update | no alvo |
| `HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl` | `Win32PrioritySeparation` | 38 | 38 | 0x2 (doc; em cliente equivale a 0x26) — R3 | Agendamento/MMCSS — módulo 03 | 03_Registro | no alvo |
| `HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power` | `HiberbootEnabled` | 0 | 0 | 1 — R3 | Energia — módulo 04 | 04_Energia | no alvo |
