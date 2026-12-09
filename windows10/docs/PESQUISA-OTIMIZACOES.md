# Pesquisa de otimizações recentes — Fase 1 (consolidado)

> Data das pesquisas: 04 e 05/10/2026. Janela: out/2025 a out/2026 (documentação primária mais antiga só quando
> ainda vigente, marcada). Feita por 4 subagentes **só de leitura** (nada aplicado no sistema), com rascunhos em
> `_auditoria\trabalho\pesquisa_R*.md`, consolidados aqui sem alteração de conteúdo nas Partes R1–R4.
> Regra do pedido (12): pesquisa só vira ação com fonte, data **e medição nesta máquina**. Por isso nenhum item
> está "Adotado": os status são **Candidata**, **Rejeitada** ou **Aguardando medição**.
> Todas as tabelas seguem as colunas pedidas: item | fonte (URL) | data | alegação | vale para 5600G/Vega 7? |
> risco | reversível? | status | métrica que prova.

## O que mais importa para esta máquina (síntese do coordenador)

1. **HAGS e MPO não existem nesta Vega 7** — confirmado localmente com `dxdiag /t` (05/10):
   `Hardware Scheduling: DriverSupportState:AlwaysOff` e `MPO MaxPlanes: 1 / Not Supported`. Os valores
   `HwSchMode=2` e `OverlayTestMode=5` são **inertes**; não há A/B a fazer (C-05, C-09).
2. **Driver:** a Vega 7 está no ramo de manutenção "Polaris & Vega" (26.5.2 = o último). Não virá otimização
   nova pelo driver; o Anti-Lag não age em Vulkan e o Anti-Lag 2 não existe para Vega (R1-16, R2-01, R2-03).
3. **Alavanca nº 1 com mecanismo comprovado contra "rendering lag": rodar o OBS como administrador** — o código
   do OBS 32.1.2 pede prioridade de GPU REALTIME (só HIGH com HAGS ligado; aqui o HAGS nem existe) — mais
   **limitar o fps do jogo** (KB do OBS). Medir pelo log (R1-15, R2-12, R2-25).
4. **MMCSS:** o módulo 03 mudou `SystemResponsiveness` de 0 para 10, mas a documentação trata 0 como **20**: a
   reserva para o que não é MMCSS (o x264 do OBS) **caiu de 20% para 10%**. Medir 20 × 10. Três valores da tarefa
   "Games" não têm efeito pela documentação (R3; C-07).
5. **Perfis do OBS:** o B (AMF CQP 18, quality, bf 0) está exatamente no que o OBS recomenda e no limite do hardware
   (sem B-frames antes da RDNA2); o A (x264 CRF 19 veryfast) está na faixa oficial. A escolha continua pelo log
   de 20 min (seção 10.1).
6. **Folclore rejeitado** (sem fonte vigente e sem medição): `NetworkThrottlingIndex`, `SvcHostSplitThresholdInKB`,
   `DisablePagingExecutive`, `LargeSystemCache`, `MouseDataQueueSize`/`KeyboardDataQueueSize`, `TcpAckFrequency`,
   `TCPNoDelay`, `AutoEndTasks` e tempos de desligamento, `OverlayMinFPS=0`, `DisableOverlays`.
7. **Timer:** `GlobalTimerResolutionRequests` não tem documentação da Microsoft, e no Windows 11 o ISLC minimizado
   é processo "ocluso" (sem garantia de resolução). Medir ligado × desligado com `powercfg /energy` (R2-24, R3).
8. **Build:** a 26200.8328 (abril/2026) já tem tudo que o Windows entregou para jogos em 2025; Xbox mode presente,
   sem ganho em desktop; Advanced Shader Delivery não vale para Vega. Atualizar é Classe B, com riscos concretos
   aqui (`inpoutx64.sys`, áudio USB, AC-3, cursores pt-BR) e o Memory Integrity ligando sozinho a partir de out/2026
   (B-12; R1-7, R1-9, R1-20 a R1-23).
9. **Edge:** nomes oficiais conferidos; várias políticas não valem em perfil com Conta Microsoft pessoal;
   `BrowserSignin=0` (já aplicado antes do projeto) pode atrapalhar SSO (B-14) (R3).
10. **Visual por cima (rumo novo da 13.2):** RetroBar 1.22.122 (Apache-2.0; checagem de atualização a cada 24 h —
    desligar; bug aberto: a 1.22.122 não inicia), Open-Shell 4.4.198 (MIT; atualizador opcional; issues no 25H2) e
    SecureUxTheme 4.0.0 (LGPL; 25H2 não testado, loop de login) (R3). **Atualizado em 07/10/2026 pelo reforço do
    Rafael** ("aparência do Windows 97 completa, como o menu Iniciar característico, mesmo que precise de mods; bem
    otimizado"): os três passam a **Candidata para adoção na Fase 5** — critério = otimizar (versão estável anterior
    se a mais nova falhar; atualizadores e checagens de rede desligados; tema sem animação), não rejeitar. O risco
    de loop de login do SecureUxTheme é tratado com plano de recuperação testado antes de aplicar. O item 6 da
    seção R3 abaixo ("conflita com a 13.2: nativa") está superado: a 13.2 atual pede mod/skin.
11. **Emuladores:** PCSX2 2.8 usa D3D12 como padrão em AMD (o CLAUDE.md manda Vulkan: C-06); o RPCS3 registra uma
    regressão do driver AMD em "FBO loops" que pode causar crash (R2-02, R2-19).
12. **Bitsum:** o controle (gamepad) não conta como atividade para o Dynamic Boost do ParkControl; SmartTrim,
    IdleSaver e Performance Mode do Process Lasso seriam segundos donos de camadas que já têm dono → desligados (R2).
13. **Rumo novo do CLAUDE.md — Windows 10 portátil (R4):** o único Windows 10 com correções depois de 2027 é o
    **IoT Enterprise LTSC 2021** (até 13/01/2032; licença só por distribuidor OEM autorizado ou VL; ISO não pública;
    avaliação de 90 dias não vira licença). Enterprise LTSC 2021 acaba em 12/01/2027; LTSC 2019 fica abaixo do
    mínimo do PCSX2. Na LTSC, Store, Game Bar e GameSir Nexus não têm caminho oficial. **Não há teste com método
    mostrando Windows 10 melhor que o 11 25H2** (o único dado, TechSpot, põe o 11 ~4–5% à frente). Windows To Go
    saiu no 2004; o modo do Rufus não tem suporte oficial (discos internos offline; travamento se o cabo soltar).
    **Achado local (05/10):** o SSD USB **E: já tem um Windows bootável** (kernel 10.0.26100.8328, partições EFI e de
    recuperação, pastas iguais às do C:) — a cópia portátil do sistema atual parece já existir. Leitura técnica do
    R4: medir A (atual no NVMe) → C (mesmo sistema no USB: custo do USB) → B/D (efeito do SO), com licença legítima;
    imagens modificadas (inclusive a mídia NTLite da pasta) e ativadores ficam rejeitados. Decisão: **B-18**.

## Hipóteses do pedido

- **H1 (dez/2025: memória unificada em APUs Ryzen e menos CPU em 2º plano)** — *parcialmente confirmada*: a frase
  existe, sem build, número nem método; a parte de UMA vem por driver do ramo RDNA, que não atende a Vega 7. Nada a
  ganhar atualizando por esse motivo (detalhe na Parte R1, seção 2).
- **H2 (Windows 11 25H2 pouco à frente do Windows 10, com VBS desligado)** — *confirmada pela fonte* (TechSpot,
  27/01/2026: ~4–5% em 14 jogos, 9800X3D + RTX 5090, VBS/antivírus/virtualização desligados). Não se transfere para
  APU; o custo do VBS aqui só medindo (Parte R1, seção 3).

## Confirmações locais feitas na Fase 0/1

| Item | Como | Resultado |
|---|---|---|
| HAGS | `dxdiag /t` (`_auditoria\fase0\dxdiag.txt`) | Driver: **AlwaysOff** → não suportado |
| MPO | `dxdiag /t` | **MaxPlanes 1, Not Supported** |
| Timer | `ferramentas\Medir.ps1` (NtQueryTimerResolution) | Atual 0,5 ms (mais fina 0,5; mais grossa 15,625) |
| JBL QuantumENGINE | `ferramentas\Medir.ps1` (CPU por processo) | ~23% de um núcleo em repouso (`QuantumEngine` 17% + `JBLQuantumControl` 5,8%) |

---

# Parte R1 — Windows 11 recente, pilha gráfica e APU

> Rascunho original: `_auditoria\trabalho\pesquisa_R1_windows.md` (conteúdo abaixo sem alteração, só com os títulos um nível abaixo).

## Pesquisa R1: Windows 11 recente, pilha gráfica e APU (Ryzen 5 5600G + Vega 7)

**Fase 1 da auditoria. Rascunho somente-leitura: nada foi alterado no sistema.**

- **Data da pesquisa:** 04/10/2026. **Janela:** out/2025 a out/2026. Fontes anteriores à janela entram só quando ainda são a documentação primária em vigor (marcadas "anterior à janela").
- **Escopo:**
  - (a) builds recentes do Windows 11: segundo plano, energia/escalonador, pilha gráfica, memória unificada em APU;
  - (b) VBS/HVCI, MPO, HAGS, Game Mode, otimizações para jogos em janela;
  - (f) Xbox mode (antigo "Xbox Full Screen Experience") e Advanced Shader Delivery.
- **Critério:** fonte primária primeiro (Microsoft Learn/Support/blogs oficiais, AMD, projeto OBS). Teste independente só vale com método descrito. Sites que bloqueiam leitura direta (TechSpot, ComputerBase, PCGH, BleepingComputer, Windows Latest, AMD) foram lidos por leitor de texto (r.jina.ai). O TechRadar não abriu por nenhuma via.

### 0. Contexto confirmado em fonte primária (não é a tabela de itens)

| Fato | Fonte |
|---|---|
| **26200.8328 = KB5083631**, prévia opcional "2026-04 D" de **30/04/2026** | Learn: Windows 11 release information |
| Depois dela saíram: 8457 (mai B), 8524 (mai D, KB5089573), 8655 (jun B), 8737 (jun D), 8875 (jul B), 8894 (jul OOB), 8973 (jul D), 9168 (ago B, KB5121003), 9278 (ago D, KB5120998), 9445 (set B, KB5124008), 9457 (set OOB, KB5129195), **9550 (set D, KB5124010, 22/09/2026)**. A máquina está ~5 meses atrás. | idem |
| **26H2 (build 26300.9550) saiu em 29/09/2026**, como pacote de habilitação sobre 24H2/25H2 (mesmo código-base). 26H1 (build 28000) só vale para dispositivos novos. | Learn + Windows IT Pro Blog |
| 25H2 Enterprise recebe atualização até 10/10/2028 (24H2 Home/Pro termina em 13/10/2026). | Learn |
| Driver instalado **31.0.21925.1001 = "AMD Software: Adrenalin Edition 26.5.2 for Polaris & Vega"** (21/05/2026). É o ramo separado de manutenção, não o ramo RDNA. | Notas de versão da AMD |

### 1. Tabela de itens

| item | fonte (URL) | data | alegação | vale para 5600G/Vega 7? | risco | reversível? | status | métrica que prova |
|---|---|---|---|---|---|---|---|---|
| 1. Post da MS de dez/2025: memória unificada em APUs Ryzen + menos CPU em 2º plano | https://blogs.windows.com/windowsexperience/2025/12/09/windows-pc-gaming-in-2025-handheld-innovation-arm-progress-and-directx-advances/ | 09/12/2025 | "More efficient unified memory behavior on Ryzen APUs, reducing frame-time variance and memory contention". "AMD shipped driver optimizations, improved UMA performance…". "began with handhelds but now benefit the broader Windows ecosystem". Sem build, KB, número ou método. | Não demonstrado. O contexto é o ROG Xbox Ally (RDNA), e a parte AMD chega por driver do ramo RDNA; a Vega 7 está no ramo Polaris/Vega. O que o Windows entregou em 2025 já está na 8328, porque a atualização é cumulativa. | n.a. | n.a. | **Rejeitada** (promessa sem número nem método; não há o que buscar via update) | n.a. Se um dia for testada: variância de frame time (CapFrameX) com o OBS gravando |
| 2. Escalonador: melhor tratamento de C-states | https://blogs.windows.com/windows-insider/2026/05/01/windows-quality-update-progress-weve-made-since-march/ | 01/05/2026 | "By better handling processor power states (C-states), we improve user-perceived responsiveness in everyday use. This optimization is beginning to become available in retail". Ajustes de desempenho/energia em andamento desde meados de março. Sem build, KB ou números. | Incerto. O foco é a responsividade do dia a dia, não jogo, e não se sabe se a 8328 já tem. C-states pesam na DPC. | Baixo | Só desinstalando a cumulativa | **Rejeitada** (sem build e sem medida). Reabrir se o dono atualizar | Se atualizar: DPC máximo e ISR/DPC no LatencyMon (10 min ocioso), antes × depois |
| 3. "[General Performance]": abre apps e o shell mais rápido ("perfil de baixa latência") | https://learn.microsoft.com/en-us/windows-insider/release-notes/release-preview-24h2-25h2/build-26100-8514-26200-8514 (secundário: https://www.windowslatest.com/2026/05/15/windows-11-low-latency-mode-that-makes-apps-launches-faster-is-rolling-out-in-june-2026/) | 14/05/2026 (Release Preview). Entra no KB5089573 (26200.8524, 26/05/2026) e na jun B (26200.8655) | Microsoft: "This update accelerates app launch and core shell experiences such as Start menu, Search, and Action Center" (liberação gradual). Windows Latest (não-primário): rajadas de 1–3 s na frequência máxima da CPU, testado só em VM. | Não se espera ganho aqui. O plano do módulo 04 já fixa a CPU em mín. 100%, e o recurso é para o shell, não para jogo. A 8328 não tem. | Baixo | Só desinstalando a cumulativa | **Rejeitada** (sem alegação nem método para jogo ou gravação) | n.a. (nenhuma métrica do projeto mede abertura de app) |
| 4. Xbox mode (antigo Full Screen Experience) em desktop | https://support.microsoft.com/help/5083631, https://news.xbox.com/en-us/2026/04/30/xbox-mode-pc-windows-11/ e https://support.microsoft.com/en-us/topic/windows-gaming-full-screen-experience-67fb8d12-5467-4a95-8adf-0a10789576ab | 30/04/2026 (KB e Xbox Wire) | **Já está na 26200.8328**, em liberação gradual: "Xbox mode is available on Windows 11 PCs, including laptops, desktops, and tablets" (Win+F11 ou app Xbox). Exige 24H2+ e "supported markets"; não é Insider. Liga em Configurações > Jogos > Xbox mode e alterna com a área de trabalho (não troca o shell). A frase "Windows limits background processes to improve performance while gaming" vale **só para portáteis**, com "Enter Xbox mode on startup". A biblioteca agrega jogos de "leading PC storefronts" (a Steam não é citada). Emuladores e conta Microsoft: não documentado. | Parcial. Funciona, mas em desktop não há nenhuma alegação de desempenho. Depende do Game Bar/app Xbox, e o Game Bar foi removido desta máquina. O Brasil não está confirmado como mercado. Políticas de WU seguram alguns recursos novos (controle temporário para empresas), mas o Xbox mode não está na lista publicada (página de 17/10/2025). O visual clássico nativo (módulo 15) não conflita. Shell de terceiros: não documentado. | Baixo (mais processos do app Xbox/Game Bar) | Sim (desligar em Configurações) | **Rejeitada** como otimização (pode ser testado só como interface "console") | Se testar: processos ativos, CPU em repouso e RAM confirmada, com e sem o modo; frames perdidos no log do OBS |
| 5. Advanced Shader Delivery (ASD) | https://devblogs.microsoft.com/directx/advanced-shader-delivery-expands-public-preview-with-amd/ e https://devblogs.microsoft.com/directx/advanced-shader-delivery-whats-new-at-gdc-2026/ | 12/03/2026; 15/05/2026 (atualizado em 11/06/2026) | Shaders pré-compilados chegam junto com o download. Na AMD: "RDNA 1, RDNA 2, RDNA 3, RDNA 3.5, RDNA 4", "Adrenalin 26.6.1 or higher", Windows 11 24H2+, Xbox Gaming Services. Disponível de vez só no app Xbox (11/06/2026), só em DirectX 12. NVIDIA "later this year". | Não. A Vega 7 é GCN5, no ramo legado, com driver 26.5.2 (abaixo de 26.6.1). Os emuladores usam Vulkan e compilam o próprio cache. A Steam não é suportada. | n.a. | n.a. | **Rejeitada** | n.a. |
| 6. 26H2 (build 26300) via pacote de habilitação | https://techcommunity.microsoft.com/blog/windows-itpro-blog/an-it-pro%E2%80%99s-guide-to-windows-11-version-26h2/4559760 e https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information | 29/09/2026 | Pacote de habilitação para 24H2/25H2 que "bundles features and enhancements gradually rolled out over the last year". Não cita nenhum item de jogo, gráfico, escalonador ou memória. | Sim (mesmo código), mas sem ganho de jogo alegado. Exige mudar `TargetReleaseVersionInfo` (módulo 05). | Médio (mudança de versão) | Em geral sim (pacote de habilitação); não confirmado nesta pesquisa | **Rejeitada** como otimização. A decisão de versão é Classe B | n.a. para desempenho |
| 7. Atualizar a cumulativa do 25H2 até 26200.9550, sem mudar de versão | https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information e https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2 | 22/09/2026 (9550); página de problemas de 02/10/2026 | Traria os itens 2 e 3 e as correções de segurança. A página de problemas conhecidos, porém, lista riscos que atingem esta máquina (itens 20–23). | Sim | Médio a alto (ver 20–23) | Parcial: a cumulativa pode ser desinstalada; criar ponto de restauração antes | **Aguardando medição** (Classe B: o dono decide) | Antes × depois, mesma cena de 20 min: frames perdidos (encoding/rendering) no log do OBS, 1% low no CapFrameX, DPC no LatencyMon |
| 8. VBS/HVCI (Memory Integrity) desligado (estado atual) | https://learn.microsoft.com/en-us/windows/security/hardware-security/enable-virtualization-based-protection-of-code-integrity e Microsoft Support "Options to optimize gaming performance in Windows 11" (lido via resumo de busca) | Learn atualizado em 14/08/2026; Support de 2022 (anterior à janela) | Learn: "Memory integrity works better with … AMD Zen 2 and higher processors with Guest Mode Execute Trap … Older processors rely on an emulation … bigger impact on performance". Support: pode haver impacto em jogo, e a opção é desligar para jogar e religar depois. Medições: **nenhuma em APU ou iGPU AMD na janela**. O TechSpot (jan/2026) desligou o VBS nos dois sistemas e não comparou ligado × desligado. ComputerBase (2024, 9700X, limite de CPU): ~4% (lido via resumo, fora da janela). | Sim, mas o tamanho do efeito é desconhecido. O Zen 3 tem GMET, então o custo fica abaixo do das CPUs antigas. Na APU o gargalo é a banda de memória, e isso não foi testado. | Segurança (custo já aceito na seção 10.5) | Sim (`bcdedit hypervisorlaunchtype auto` + chave HVCI; reiniciar) | **Aguardando medição** | VBS ligado × desligado, mesma cena: frames perdidos no OBS, 1% low no CapFrameX/PresentMon, DPC no LatencyMon. Estado conferido em `Win32_DeviceGuard` (VirtualizationBasedSecurityStatus 0/1/2) |
| 9. Memory Integrity ligado automaticamente por atualização de qualidade (a partir de out/2026) | https://techcommunity.microsoft.com/blog/windows-itpro-blog/expanding-memory-integrity-protection-across-windows-devices/4551984 e https://learn.microsoft.com/en-us/windows-hardware/design/device-experiences/oem-hvci-enablement | 01/09/2026 (MC1465669); doc OEM atualizado em 12/06/2026 | "Windows quality updates will begin enabling memory integrity protection on eligible devices" e "devices where memory integrity has already been disabled won't be automatically changed". Requisitos de hardware (doc OEM): AMD Zen 2+, 8 GB, SSD ≥ 64 GB, drivers compatíveis, virtualização no BIOS. Não é detalhado o que conta como "já desligado", nem o comportamento com `hypervisorlaunchtype off`. | Sim. A máquina é elegível pelo hardware e só fica de fora se o desligamento atual for reconhecido. A 8328 (abril) ainda não tem essa rotina. | Médio (perda de desempenho silenciosa após um update) | Sim | **Candidata** (rotina: conferir o estado depois de qualquer atualização) | `Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard` (VirtualizationBasedSecurityStatus, SecurityServicesRunning), msinfo32, `HKLM\SYSTEM\CurrentControlSet\Control\CI\State\HVCIEnabled` |
| 10. HAGS ligado (estado atual): o driver da Vega 7 suporta? | https://www.amd.com/en/support/kb/release-notes/rn-rad-win-23-12-1 e https://learn.microsoft.com/en-us/windows-hardware/drivers/ddi/d3dkmdt/ns-d3dkmdt-d3dkmt_wddm_2_9_caps | AMD 05/12/2023 (anterior à janela); Learn 2021/2024 | A AMD só declarou "Support for Hardware Accelerated GPU Scheduling for Radeon RX 7900/7800/7700 series GPUs on Windows 11 version 22H2 and newer". A Microsoft explica que o driver informa HwSchSupportState, e ALWAYS_OFF significa que ele não suporta. Nenhuma nota da AMD estende o HAGS ao ramo Polaris/Vega. | **Provavelmente não suportado.** Nesse caso o "HAGS LIGADO" no Registro não faz nada, e o teste A/B planejado não mediria nada. | Baixo | Sim | **Aguardando medição** (antes, confirmar o suporte) | `dxdiag /t` → linha "Hardware Scheduling: DriverSupportState:… Enabled:…". Se AlwaysOff/Enabled:False, encerrar o item sem A/B. Se Stable, fazer o A/B com log do OBS + CapFrameX |
| 11. MPO desligado por `OverlayTestMode=5` (estado atual) | https://nvidia.custhelp.com/app/answers/detail/a_id/5157/ (via resumo de busca) e https://learn.microsoft.com/en-us/windows-hardware/drivers/display/multiplane-overlay-support | NVIDIA 2021 (anterior à janela) | A chave vem do .reg da NVIDIA contra cintilação e travadas em apps de desktop. A Microsoft documenta o MPO só para quem escreve driver (WDDM 1.3+; o DWM volta à composição quando o plano não é suportado) e não publica a chave como configuração suportada. | Incerto. A Vega usa MPO e há relatos de travadas em iGPU AMD, mas sem fonte primária da AMD. Também não há confirmação primária de que a chave ainda é lida no 24H2/25H2. | Baixo (sem MPO, janelas fora de tela cheia passam pela composição, com possível aumento de latência) | Sim (apagar o valor e reiniciar) | **Aguardando medição** | PresentMon, coluna PresentMode: com MPO ativo aparece "Hardware Composed: Independent Flip". Se isso ainda aparecer com a chave aplicada, ela não está agindo. Conferir também cintilação na captura e frames perdidos por renderização no OBS |
| 12. "`DisableOverlays=1` substitui `OverlayTestMode` no 24H2/25H2" | Sites de dicas (ex.: https://www.minitool.com/news/disable-windows-mpo.html) | 2025–2026 | A chave antiga "não seria mais lida", e a nova ficaria em `…\Control\GraphicsDrivers`. | Desconhecido | Baixo | Sim | **Rejeitada** (sem fonte primária da Microsoft ou da AMD; não aplicar às cegas. Se o item 11 mostrar que a chave atual não age, achar fonte primária antes) | n.a. |
| 13. Otimizações para jogos em janela (ligado) | https://support.microsoft.com/en-us/topic/3f006843-2c7e-4ed0-9a5e-f9389e535952 | sem data na página (recurso do Win11 22H2) | "Improves gaming performance for DirectX 10 and DirectX 11 games running in windowed and borderless windowed modes". Troca o modelo blt pelo flip, "reducing frame latency". Desliga por app. | Sim para jogos de PC em DX10/11 em janela sem borda (conferir a API de cada jogo). Não se aplica a Vulkan (RPCS3/PCSX2) nem a DX12. | Baixo | Sim (por app) | **Candidata** (manter ligado, como já está) | PresentMon num jogo DX11 sem borda: PresentMode "Hardware: Independent Flip" (e não "Composed: Copy…"). Latência e 1% low no CapFrameX |
| 14. Game Mode (padrão = ligado) | https://support.microsoft.com/en-us/help/4028293/windows-using-game-mode-on-your-pc (via resumo de busca) | sem data | "prevents Windows Update from performing driver installations and sending restart notifications, and helps achieve a more stable frame rate depending on the specific game and system". Ligado por padrão. | Sim. A Microsoft não documenta o efeito com o OBS gravando na mesma iGPU. Está na lista de preservação (4.1). | Baixo | Sim | **Aguardando medição** | Ligado × desligado, OBS gravando 20 min: frames perdidos (encoding/rendering) e 1% low |
| 15. OBS como administrador + limite de fps do jogo, contra "rendering lag" | https://obsproject.com/kb/encoding-performance-troubleshooting | 12/06/2021 (anterior à janela; orientação ainda em vigor do projeto OBS) | Como administrador, "OBS Studio can ask Windows to reserve some GPU capacity for its use". Limitar o fps do jogo à taxa do monitor, ou usar V-Sync, serve para "free up processing power for OBS Studio to composite". | **Sim, é exatamente o caso desta máquina:** o jogo e o compositor do OBS disputam a mesma Vega 7. | Baixo (OBS elevado; a elevação já é sem prompt pela 9.2) | Sim | **Candidata** | "frames missed due to rendering lag" no log do OBS: admin × não-admin, e com × sem limite de fps |
| 16. Driver AMD da máquina = ramo "Polaris & Vega" (manutenção) | https://www.amd.com/en/resources/support-articles/release-notes/RN-RAD-WIN-26-5-2-POLARIS-VEGA.html e declaração da AMD de nov/2023 (via https://www.tomshardware.com/pc-components/gpus/its-curtains-for-polaris-and-vega-as-amd-reduces-driver-support, resumo de busca) | 21/05/2026; nov/2023 | 26.5.2 = "Windows Driver Store Version 31.0.21925.1001", idêntico ao instalado; cobre "AMD Ryzen Processors with Radeon Graphics". AMD (2023): Polaris/Vega recebem "critical updates … including important security and functionality updates as available", sem as otimizações das arquiteturas novas. | Sim, é o driver em uso. Por isso as melhorias de UMA/CPU do ramo RDNA (item 1) não chegam aqui. | Baixo | Sim (voltar ao driver anterior) | **Candidata** (ficar no ramo Polaris/Vega, não usar o pacote só-RDNA, atualizar só por correção de segurança) | Versão no Gerenciador de Dispositivos. Depois de qualquer troca: log do OBS + CapFrameX + LatencyMon |
| 17. AMD Variable Graphics Memory (VGM) | https://www.amd.com/en/blogs/2025/faqs-amd-variable-graphics-memory-vram-ai-model-sizes-quantization-mcp-more.html | 29/07/2025 (pouco antes da janela) | "BIOS-level feature introduced in AMD Ryzen AI 300 series processors (and beyond)". A RAM convertida vira memória dedicada e "will no longer be available for use as system RAM". | Não (o Cezanne não tem VGM). O equivalente aqui é o UMA Frame Buffer do BIOS (seção 10.4). | n.a. | n.a. | **Rejeitada** | Para o UMA: RAM confirmada, falhas de página e 1% low com UMA de 4 GB × 2 GB |
| 18. Avanços DirectX 2025–2026 (DXR 1.2, SER, OMM, Agility SDK 1.619, DirectStorage 1.4 com zstd) | https://blogs.windows.com/windowsexperience/2025/12/09/windows-pc-gaming-in-2025-handheld-innovation-arm-progress-and-directx-advances/ e https://blogs.windows.com/windowsdeveloper/2026/03/11/gdc-2026-announcing-new-tools-and-platform-updates-for-windows-pc-game-developers/ | 09/12/2025; 11/03/2026 | "up to 2.3× performance gains" em ray tracing, "on compatible hardware". DirectStorage passa a aceitar zstd. | Não. A Vega 7 não tem RT, os emuladores usam Vulkan, o OBS usa D3D11, e o ganho depende de o jogo adotar o recurso. | n.a. | n.a. | **Rejeitada** | n.a. |
| 19. Teste TechSpot: Windows 11 25H2 × Windows 10 22H2 | https://www.techspot.com/article/3081-windows-11-vs-windows-10-gaming/ | 27/01/2026 | 14 jogos, média geométrica: W11 ~4% à frente em 1080p e ~5% em 1440p/4K. VBS, Memory Integrity, isolamento de núcleo e antivírus desligados; virtualização desligada no BIOS. | Não se transfere: 9800X3D + RTX 5090, nenhuma APU, Defender desligado (contra a 9.3). Na RX 9070 XT (1 jogo), deu empate. | n.a. | n.a. | **Rejeitada** como evidência para esta APU (o método é bom; o hardware não se compara) | n.a. A pergunta que importa aqui é o VBS (item 8) |
| 20. KB5121003 (ago/2026): jogos travando por mudança no `inpoutx64.sys` (software de RGB) | https://bleepingcomputer.com/news/microsoft/microsoft-august-windows-updates-may-cause-gaming-issues-reboots | 20/08/2026 | A Microsoft confirmou que investiga "issues involving inability to run games as expected" após 11/08/2026, no 24H2/25H2: congelamento, fechamento, EXCEPTION_ACCESS_VIOLATION e reinícios. A Embark atribui o problema ao driver `inpoutx64.sys`. O caso não aparece na página de problemas do 25H2 (02/10/2026), e não há KB de correção confirmado. | Possível. A máquina tem RGB (ASUS AURA, Wraith Prism), e o risco só existe se algum desses programas instalou o `inpoutx64`. A 8328 não tem essa mudança. | Alto, se atualizar com o driver presente | Parcial (desinstalar a cumulativa) | **Aguardando medição** (checar antes de qualquer atualização) | `sc query inpoutx64` e existência de `C:\Windows\System32\drivers\inpoutx64.sys`. Depois de atualizar: jogos e emuladores abrem e rodam 20 min sem fechar |
| 21. KB5124008 (08/09/2026): dispositivos USB Audio Class 1.0 sem som / Código 10 | https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2 | aberto em 25/09/2026; "Mitigated" em 29/09/2026 | Dispositivos UAC 1.0 falham. O OOB KB5129195 (14/09) corrige só o modo multicanal; os outros sintomas continuam em aberto. | Possível: o headset JBL Quantum é USB, e a classe UAC dele não foi verificada. O áudio é item da seção 4.3. | Alto para o OBS (gravação sem áudio) | Parcial | **Aguardando medição** (checar antes de atualizar) | Gerenciador de Dispositivos → driver do JBL: `usbaudio.sys` (UAC 1.0, afetado) ou `usbaudio2.sys` (UAC 2.0). Depois de atualizar: nível de áudio no OBS |
| 22. KB5124010 (22/09/2026): apps que decodificam AC-3 fecham | https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2 | 02/10/2026 (confirmado, sem correção) | Apps legados que usam o decodificador AC-3 do Windows podem fechar, incluindo jogos e players. | Possível em jogos antigos e players; emuladores costumam ter decodificador próprio. | Médio | Parcial | **Aguardando medição** (só se atualizar até a 9550) | Abrir os jogos e players usados e tocar áudio Dolby Digital sem que fechem |
| 23. KB5120998 (27/08/2026): cursores personalizados voltam ao padrão em Windows não-inglês | https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2 | resolvido em 08/09/2026 (KB5124008) | Cursores e animações voltam ao padrão em idiomas que não são inglês. Resolvido a partir da 26200.9445. | Sim: Windows pt-BR, com os cursores NFS do tema "WinOpt Classico 98". | Baixo | Sim | **Candidata** (se atualizar, não parar na 26200.9278: ir direto a ≥ 26200.9445) | Cursores do tema mantidos após reiniciar |

### 2. Hipótese 1: "A Microsoft informou em dez/2025 melhorias de memória unificada em APUs Ryzen e menos sobrecarga de CPU em segundo plano, nascidas nos handhelds e já úteis ao ecossistema"

**O que a fonte diz de verdade.** Post de Ian LeGrow (CVP, Windows + Devices) de 09/12/2025, seção "System-level performance":
> "The ROG Xbox Ally also pushed us to deliver console-style performance on Windows 11 […] In 2025, this included: […] More efficient unified memory behavior on Ryzen APUs, reducing frame-time variance and memory contention; Lower CPU overhead across controller input, RGB lighting services, graphics drivers and background processes."
>
> "Much of this shipped jointly with AMD and ASUS. AMD shipped driver optimizations, improved UMA performance, reduced CPU overhead in the graphics stack and provided game-specific fixes through driver releases. These improvements began with handhelds but now benefit the broader Windows ecosystem."

No mesmo post, a redução de atividade em segundo plano do FSE ("minimizing background activity and deferring non-essential tasks") aparece no contexto do portátil. A documentação atual do Xbox mode confirma: limitar processos em segundo plano só vale em portáteis, com "Enter Xbox mode on startup" (item 4).

**Veredito: parcialmente confirmada.** A frase existe e está no passado ("shipped", "In 2025"). Três ressalvas:
1. Não há build, KB, número nem método.
2. O contexto é o ROG Xbox Ally (APUs Z2, gráficos RDNA), e a parte de "UMA" é atribuída a drivers AMD. A Vega 7 usa outro ramo de driver (Polaris/Vega, item 16), que a própria AMD descreve como de atualizações críticas.
3. "Benefit the broader Windows ecosystem" não diz quais PCs se beneficiam nem quanto.

**Build em que chega:** não informada. **A 26200.8328 tem?** O que foi entregue pelo lado do Windows em 2025 sim, porque a atualização é cumulativa e a 8328 é de 30/04/2026. A parte de driver AMD provavelmente não, porque fica no ramo RDNA. O trabalho posterior a dezembro (C-states, item 2; "General Performance" a partir da 26200.8524/8655, item 3) não faz parte desta alegação e não está, ou não se sabe se está, na 8328.

**Classe B:** atualizar além da 8328 é decisão do dono, e esta alegação não a justifica. Hoje essa atualização traz riscos concretos para esta máquina (itens 20–23 e 9).

### 3. Hipótese 2: "Testes independentes recentes mostram o Windows 11 25H2 pouco à frente do Windows 10 em jogos, com VBS desligado nos testes"

**Teste original:** TechSpot, "Windows 11 25H2 vs Windows 10: Which is Faster for Gaming?", 27/01/2026. Os resumos atribuem a autoria a Steven Walton; o texto lido não exibia o autor. TechRadar e Notebookcheck só repercutiram. O TechRadar não abriu, então o "BSOD" do título **não pôde ser conferido**.

**Método (do texto):**
- Ryzen 7 9800X3D, RTX 5090 (Asus ROG Astral OC), 32 GB DDR5-6000 CL30, Gigabyte X670E Master (BIOS F39).
- Um NVMe T-Force G50 2 TB para cada sistema.
- Windows 11 25H2 × Windows 10 22H2, GeForce 591.74.
- 14 jogos em 1080p, 1440p e 4K, com checagens extras usando Ryzen 7 9700X e Radeon RX 9070 XT.
- Sobre o VBS: "we disabled virus scanning and virtualization-based security (VBS), including features like memory integrity and core isolation. To ensure these were truly disabled, virtualization was also turned off at the BIOS level."

**Resultado:**
- Média geométrica dos 14 jogos: W11 ~4% à frente em 1080p e ~5% em 1440p e 4K.
- O 1% low não foi comparado de forma sistemática, e os exemplos vão para os dois lados (Mafia: +14% no W11; The Last of Us Part II: +12% no W10, ambos em 1080p).
- Com a RX 9070 XT, Spider-Man 2 deu "identical results, with no measurable deviation".
- Conclusão do autor: "Windows 11 25H2 edges ahead of Windows 10 in gaming performance, though your mileage will vary […] gaming performance between the two Windows versions remains remarkably close."

**Veredito: confirmada pela fonte.** O 25H2 fica "pouco à frente" (4–5%), com VBS desligado nos dois sistemas. Também estavam desligados o antivírus e a virtualização no BIOS.

**O que o teste diz, e o que não diz, para esta APU:**
- Não diz nada sobre iGPU/APU, memória compartilhada, gravação com OBS ou o custo do VBS: a comparação ligado × desligado não foi feita.
- O ambiente difere em pontos que pesam aqui. O Defender estava desligado (aqui fica ligado, pela seção 9.3). A virtualização estava desligada no BIOS (aqui é `hypervisorlaunchtype off`, e o SVM do BIOS não foi verificado). E a placa de vídeo era dedicada e topo de linha.
- A máquina já está no 25H2, então sobra uma pergunta: quanto o VBS custa nesta APU. A resposta só sai medindo aqui, ligado × desligado (item 8: log do OBS, CapFrameX/PresentMon, LatencyMon).
- O teste não informa a revisão da build. Não dá para dizer se equivale à 26200.8328.

### 4. Fontes consultadas (todas acessadas em 04/10/2026)

**Primárias, Microsoft**
1. "Windows PC gaming in 2025: handheld innovation, Arm progress and DirectX advances": Windows Experience Blog (Ian LeGrow). https://blogs.windows.com/windowsexperience/2025/12/09/windows-pc-gaming-in-2025-handheld-innovation-arm-progress-and-directx-advances/. Publicado em 09/12/2025.
2. "Windows 11 - release information": Microsoft Learn. https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information. Atualizado em 29–30/09/2026.
3. "Windows 11, version 25H2 known issues and notifications": Microsoft Learn. https://learn.microsoft.com/en-us/windows/release-health/status-windows-11-25h2. Atualizado em 02/10/2026.
4. "April 30, 2026—KB5083631 (OS Builds 26200.8328 and 26100.8328) Preview": Microsoft Support. https://support.microsoft.com/help/5083631. Publicado em 30/04/2026.
5. "May 26, 2026—KB5089573 (OS Builds 26200.8524 and 26100.8524) Preview": Microsoft Support. https://support.microsoft.com/help/5089573. Publicado em 26/05/2026. Leitura resumida, não conferida item a item.
6. "Release Preview Build 26100.8521/26200.8521": Microsoft Learn (Windows Insider). https://learn.microsoft.com/en-us/windows-insider/release-notes/release-preview-24h2-25h2/build-26100-8514-26200-8514. Publicado em 14/05/2026, atualizado em 19/05/2026.
7. "Our commitment to Windows quality": Windows Insider Blog (Pavan Davuluri). https://blogs.windows.com/windows-insider/2026/03/20/our-commitment-to-windows-quality/. Publicado em 20/03/2026.
8. "Windows quality update: Progress we've made since March": Windows Insider Blog (Marcus Ash). https://blogs.windows.com/windows-insider/2026/05/01/windows-quality-update-progress-weve-made-since-march/. Publicado em 01/05/2026.
9. "Windows quality update: May": Windows Insider Blog (Marcus Ash). https://blogs.windows.com/windows-insider/2026/05/29/windows-quality-update-may/. Publicado em 29/05/2026.
10. "Windows quality: an update on the commitment we made in March": Windows Insider Blog (Pavan Davuluri). https://blogs.windows.com/windows-insider/2026/07/31/windows-quality-an-update-on-the-commitment-we-made-in-march/. Publicado em 31/07/2026.
11. "GDC 2026: Announcing new tools and platform updates for Windows PC game developers": Windows Developer Blog (Ian LeGrow). https://blogs.windows.com/windowsdeveloper/2026/03/11/gdc-2026-announcing-new-tools-and-platform-updates-for-windows-pc-game-developers/. Publicado em 11/03/2026.
12. Xbox Wire, Xbox mode em PCs com Windows 11 (Jason Ronald). https://news.xbox.com/en-us/2026/04/30/xbox-mode-pc-windows-11/. Publicado em 30/04/2026.
13. "Windows Gaming: Full screen experience" (Xbox mode): Microsoft Support. https://support.microsoft.com/en-us/topic/windows-gaming-full-screen-experience-67fb8d12-5467-4a95-8adf-0a10789576ab. Criado em 20/10/2025 (KB5070297); o texto atual já usa o nome "Xbox mode".
14. "Advanced Shader Delivery: What's New at GDC 2026": DirectX Developer Blog (Wendy Ho). https://devblogs.microsoft.com/directx/advanced-shader-delivery-whats-new-at-gdc-2026/. Publicado em 12/03/2026.
15. "Advanced Shader Delivery expands Public Preview with AMD": DirectX Developer Blog (Wendy Ho). https://devblogs.microsoft.com/directx/advanced-shader-delivery-expands-public-preview-with-amd/. Publicado em 15/05/2026, atualizado em 11/06/2026.
16. "An IT pro's guide to Windows 11, version 26H2": Windows IT Pro Blog. https://techcommunity.microsoft.com/blog/windows-itpro-blog/an-it-pro%E2%80%99s-guide-to-windows-11-version-26h2/4559760. Publicado em 29/09/2026. Lido via r.jina.ai.
17. "Enterprise feature control in Windows 11": Microsoft Learn. https://learn.microsoft.com/en-us/windows/whats-new/temporary-enterprise-feature-control. ms.date 04/08/2025, atualizado em 17/10/2025.
18. "Expanding memory integrity protection across Windows devices": Windows IT Pro Blog (Peter Waxman). https://techcommunity.microsoft.com/blog/windows-itpro-blog/expanding-memory-integrity-protection-across-windows-devices/4551984. Publicado em 01/09/2026. Lido via r.jina.ai.
19. "Memory integrity enablement": Microsoft Learn (OEM). https://learn.microsoft.com/en-us/windows-hardware/design/device-experiences/oem-hvci-enablement. Atualizado em 12/06/2026.
20. "Enable memory integrity": Microsoft Learn. https://learn.microsoft.com/en-us/windows/security/hardware-security/enable-virtualization-based-protection-of-code-integrity. ms.date 14/08/2026.
21. "D3DKMT_WDDM_2_9_CAPS": Microsoft Learn. https://learn.microsoft.com/en-us/windows-hardware/drivers/ddi/d3dkmdt/ns-d3dkmdt-d3dkmt_wddm_2_9_caps. De 2021, atualizado em 22/02/2024.
22. "Multiplane overlay support": Microsoft Learn. https://learn.microsoft.com/en-us/windows-hardware/drivers/display/multiplane-overlay-support. Lido só via resumo de busca.
23. "Optimizations for windowed games in Windows 11": Microsoft Support. https://support.microsoft.com/en-us/topic/3f006843-2c7e-4ed0-9a5e-f9389e535952. Sem data visível.
24. "Use Game Mode while gaming on your Windows device": Microsoft Support. https://support.microsoft.com/en-us/help/4028293/windows-using-game-mode-on-your-pc. Lido só via resumo de busca.
25. "Options to optimize gaming performance in Windows 11": Microsoft Support (2022). Lido só via resumo de busca; a URL direta caiu na página inicial.

**Primárias, AMD**

26. "AMD Software: Adrenalin Edition 26.5.2 for Polaris & Vega Release Notes": https://www.amd.com/en/resources/support-articles/release-notes/RN-RAD-WIN-26-5-2-POLARIS-VEGA.html. Publicado em 21/05/2026. Lido via r.jina.ai.
27. "AMD Software: Adrenalin Edition 23.12.1 Release Notes": https://www.amd.com/en/support/kb/release-notes/rn-rad-win-23-12-1. Publicado em 05/12/2023 (anterior à janela).
28. "FAQs: AMD Variable Graphics Memory, VRAM, AI Model Sizes…": blog da AMD. https://www.amd.com/en/blogs/2025/faqs-amd-variable-graphics-memory-vram-ai-model-sizes-quantization-mcp-more.html. Publicado em 29/07/2025.
29. Declaração da AMD sobre o ramo Polaris/Vega (nov/2023), via Tom's Hardware: https://www.tomshardware.com/pc-components/gpus/its-curtains-for-polaris-and-vega-as-amd-reduces-driver-support (e VideoCardz). Só resumo de busca, página não aberta.

**Outras (fornecedor, teste com método e imprensa)**

30. OBS Project KB, "Encoding Performance Troubleshooting": https://obsproject.com/kb/encoding-performance-troubleshooting. Publicado em 12/06/2021.
31. NVIDIA KB 5157 (desligar MPO): https://nvidia.custhelp.com/app/answers/detail/a_id/5157/. Só resumo de busca.
32. TechSpot, "Windows 11 25H2 vs Windows 10: Which is Faster for Gaming?": https://www.techspot.com/article/3081-windows-11-vs-windows-10-gaming/. Publicado em 27/01/2026. Lido via r.jina.ai (acesso direto deu 403).
33. TechRadar, "'Windows 11 25H2 edges ahead of Windows 10…' … elephant-sized BSOD": https://www.techradar.com/computing/windows/windows-11-25h2-edges-ahead-of-windows-10-in-gaming-performance-testing-proves-newer-os-is-faster-but-theres-an-elephant-sized-bsod-in-the-room. **Não lido** (bloqueado por todas as vias).
34. BleepingComputer, "Microsoft: August Windows updates may cause gaming issues, reboots": https://bleepingcomputer.com/news/microsoft/microsoft-august-windows-updates-may-cause-gaming-issues-reboots. Publicado em 20/08/2026. Lido via r.jina.ai.
35. Windows Latest, perfil de baixa latência: https://www.windowslatest.com/2026/05/15/windows-11-low-latency-mode-that-makes-apps-launches-faster-is-rolling-out-in-june-2026/. Publicado em 15/05/2026. Secundário.
36. Pureinfotech, chegada do Xbox mode: https://pureinfotech.com/xbox-mode-windows-11-pc-rollout/. Publicado em 01/05/2026. Secundário, usado só para achar o link do Xbox Wire.
37. ComputerBase, HVCI para todos os sistemas: https://www.computerbase.de/news/betriebssysteme/kann-gaming-leistung-mindern-hvci-kommt-jetzt-fuer-alle-windows-11-systeme.99217/. Publicado em 03/09/2026. Secundário.
38. PCGH, "Microsoft Security Level 2" em BIOS MSI: https://www.pcgameshardware.de/Mainboard-Hardware-154107/News/microsoft-security-level-2-msi-bios-agesa-performance-1555362/. Publicado em 30/09/2026. Secundário, sem A/B isolado e só MSI AM5; **não entrou na tabela**.
39. Help Net Security (03/09/2026) e MakeUseOf (02/09/2026): secundários, usados só para chegar ao post primário do Memory Integrity.

#### Limites desta pesquisa
- Não achei, na janela, nenhuma medição independente com método de VBS ligado × desligado em APU ou iGPU AMD.
- Não está confirmado se a mudança de C-states (item 2) já está na 8328.
- Não está confirmado se o Brasil é "supported market" do Xbox mode.
- Não há fonte primária sobre o estado da chave `OverlayTestMode` no 24H2/25H2, nem para confirmar nem para negar.
- Os itens 14, 22 e 25 e a NVIDIA KB foram lidos só por resumo de busca.
- Fora do escopo, mas útil para o módulo 05: o post de 31/07/2026 diz que em abril/2026 chegaram controles de update menos disruptivos ("ability to skip updates", pausas maiores). Não verifiquei se estão na 8328.

### 5. O que mais importa para esta máquina
1. A 26200.8328 já tem tudo o que o Windows entregou em 2025 e já traz o Xbox mode (em liberação gradual). As melhorias de UMA/CPU do post de dez/2025 vêm por driver do ramo RDNA, e a Vega 7 está no ramo Polaris/Vega (26.5.2). Não há nada a ganhar atualizando por esse motivo.
2. Rodar `dxdiag /t` antes do A/B de HAGS. A AMD só declarou HAGS para RX 7700–7900, então na Vega 7 o "ligado" provavelmente não tem efeito.
3. Para a métrica nº 1 numa iGPU, a alavanca com fonte primária é o OBS como administrador junto com o limite de fps do jogo. VBS, MPO e Game Mode exigem A/B local (log do OBS, CapFrameX/PresentMon, LatencyMon).
4. Atualizar além da 8328 é Classe B e hoje custa caro aqui:
   - `inpoutx64.sys`/RGB (agosto);
   - áudio USB UAC 1.0 (setembro);
   - AC-3 (setembro, em aberto);
   - cursores em pt-BR (agosto, resolvido em setembro);
   - Memory Integrity automático a partir de out/2026.

   Se for atualizar: ir direto à última build, checar antes o JBL e o `inpoutx64`, e conferir o VBS depois.
5. ASD, VGM, DXR/DirectStorage e Xbox mode não têm ganho comprovado para Vega 7 com emuladores em Vulkan. Ficam descartados como otimização.


---

# Parte R2 — Driver AMD, OBS, RPCS3/PCSX2 e Process Lasso/ParkControl/ISLC

> Rascunho original: `_auditoria\trabalho\pesquisa_R2_amd_obs_emuladores.md` (conteúdo abaixo sem alteração, só com os títulos um nível abaixo).

## Pesquisa R2: driver AMD, OBS (AMF/x264), RPCS3/PCSX2 e Process Lasso/ParkControl/ISLC

- **Fase:** 1 (pesquisa, só leitura). Nada foi aplicado no sistema.
- **Escopo:** (c) driver AMD na APU Ryzen 5000G/Vega; (d) OBS com AMF e x264 na APU; (e) RPCS3 e PCSX2 numa iGPU Vega; (extra) Process Lasso, ParkControl, ISLC e resolução do timer.
- **Data da pesquisa:** 04/10/2026. **Janela:** out/2025 a out/2026. Documentação oficial mais antiga que continua valendo aparece com a própria data e a marca "vigente".
- **Máquina:** Win11 Enterprise 25H2 26200.8328; Ryzen 5 5600G com Vega 7 (UMA de ~4 GB; 2×8 GB DDR4 3666 em dual-channel); Adrenalin 26.5.2 com driver 31.0.21925.1001; OBS 32.1.2; PCSX2 2.8.2; Process Lasso 18.1.0.44; ParkControl 5.5.3.4; ISLC 1.0.4.5.
- **Status:** só **Candidata**, **Rejeitada** ou **Aguardando medição**. Nenhum item está "Adotado": quem decide é a medição.
- **Limites de acesso (para ser honesto):**
  - Todas as leituras diretas do `amd.com` estouraram o tempo. O conteúdo da AMD veio do resumo que o buscador faz da própria página oficial e está marcado **(via buscador)**.
  - A wiki do RPCS3 e o fórum da Wagnardsoft (ISLC) recusaram a leitura (HTTP 403).
  - O código-fonte do OBS foi lido direto do GitHub, nas tags 30.2.3 e 32.1.2.

### Tabela de achados

| item | fonte (URL) | data | alegação | vale para 5600G/Vega 7? | risco | reversível? | status | métrica que prova |
|---|---|---|---|---|---|---|---|---|
| **R2-01** A Vega 7 usa o ramo separado de driver "Polaris & Vega" | https://www.amd.com/en/resources/support-articles/release-notes/RN-RAD-WIN-26-5-2-POLARIS-VEGA.html (via buscador); https://hwcooling.net/en/end-of-polaris-and-vega-gpu-support-amd-provides-a-redux-driver | 21/05/2026; 14/11/2023 (contexto, fora da janela) | O pacote 26.5.2 para Polaris & Vega traz o driver 23.19.25.01 (**Driver Store 31.0.21925.1001**) e é compatível com "Ryzen Processors with Radeon Graphics". A única correção listada é para Apex Legends em RX 400/500. Desde o 23.11.1, todas as APUs até a Ryzen 5000 estão nesse ramo, que recebe correções críticas e de segurança, sem otimizações novas | **Sim.** É exatamente o driver instalado. Não achei pacote "Polaris & Vega" mais novo até 04/10/2026, mas não achar na busca não prova que não exista | Baixo (manter) | Sim | **Candidata.** Manter. Não instalar driver do ramo principal nem pacote modificado de terceiros. Não esperar ganho vindo do driver | Versão no Gerenciador de Dispositivos = 31.0.21925.1001. Conferir a página da AMD uma vez por trimestre |
| **R2-02** Bugs do driver AMD em Vulkan já conhecidos pelo RPCS3 | https://github.com/RPCS3/rpcs3/wiki/Graphics-Driver-Issues | editada em 22/09/2026 | Adrenalin/AMDVLK têm uma regressão em "FBO loops": corrupção visual e crash do driver, sem workaround no RPCS3. Desligar `VK_IMAGE_LAYOUT_ATTACHMENT_FEEDBACK_LOOP_OPTIMAL_EXT` resolve, mas viola a especificação. A "Vulkan depth buffer comparison" no AMD Windows foi corrigida no Adrenalin **25.11.1** | **Parcial.** A tabela não separa por arquitetura, e a correção do 25.11.1 é do ramo principal. Não há evidência de que ela chegou ao ramo Vega (23.19.x) | Médio (crash ou TDR no meio da run) | n/a (é uma observação) | **Aguardando medição** | 20 min de God of War sem TDR (Visualizador de Eventos → Sistema, origem *Display*, ID 4101), sem artefato visível na gravação e sem erro de Vulkan no log do RPCS3 |
| **R2-03** Anti-Lag e Anti-Lag 2 nos emuladores em Vulkan | https://www.amd.com/en/products/software/adrenalin/radeon-software-anti-lag.html ; https://www.amd.com/en/resources/support-articles/faqs/DH-033.html (via buscador) | n/d (páginas vigentes) | O Anti-Lag original cobre **DirectX 9/11/12**, em APUs Ryzen 2000 ou mais novas, sem multi-GPU. Vulkan só entra no **Anti-Lag 2**, que depende de integração no jogo e de GPU RDNA. Pelo resumo do buscador (recorte da Vega vindo de fonte secundária), a Vega fica só com o Anti-Lag antigo | **Não.** RPCS3 e PCSX2 em Vulkan ficam fora do Anti-Lag, e o Anti-Lag 2 não existe para a Vega 7 | Baixo | Sim | **Rejeitada.** Ligar o Anti-Lag nos perfis de `rpcs3.exe` e `pcsx2-qt.exe` em Vulkan não faz nada. Tirar o "MEDIR" desses perfis no 12_Ferramentas §6. Se o PCSX2 ficar em D3D12 (R2-19), o PCSX2 passa para a R2-04 | Nenhuma (não aplicar) |
| **R2-04** Anti-Lag original nos jogos de PC em DirectX | mesmas da R2-03 | n/d | Reduz a latência de entrada em DX9/11/12 nas APUs Ryzen 2000 ou mais novas. A AMD não publica o efeito no frame pacing | **Sim** nos jogos de PC: NFS Underground 2 é DX9; os Batman: Arkham são DX9/DX11. O suporte a DX12 na Vega não foi confirmado | Baixo | Sim | **Aguardando medição**, jogo a jogo | 1% low e rendering lag do OBS com o Anti-Lag ligado e desligado; input lag, se houver como medir |
| **R2-05** Radeon Boost | https://www.amd.com/en/products/software/adrenalin/radeon-boost.html (via buscador) | n/d | Baixa a resolução do quadro inteiro quando detecta movimento rápido pela entrada do usuário. Só funciona em títulos selecionados, com RX 400 ou mais nova e Ryzen 2000 ou mais novo | **Parcial.** Só nos títulos da lista; nos emuladores, não | Médio: a gravação perde nitidez justamente na ação rápida | Sim | **Rejeitada.** Vai contra o objetivo da gravação. Manter desligado | Nenhuma |
| **R2-06** Radeon Chill | https://www.amd.com/en/products/software/adrenalin/radeon-software-chill.html (via buscador) | n/d | Ajusta o fps dinamicamente conforme o movimento na tela. Cobre DX9/10/11/12 **e Vulkan**. A AMD cita RX 400 ou mais nova; APU não aparece explicitamente | **Sim.** Como cobre Vulkan, afeta os emuladores se estiver ligado | Médio: fps variável de propósito estraga o frame pacing de uma gravação a 60 | Sim | **Candidata.** Desligado, no global e em cada app | Frame time estável e 1% low; rendering lag = 0 |
| **R2-07** Enhanced Sync | https://www.amd.com/en/products/software/adrenalin/software-enhancedsync.html (via buscador) | n/d | Tira o tearing com baixa latência quando o fps passa da taxa do monitor. **Abaixo da taxa, age como VSync desligado** (com tearing). Polaris ou mais nova; DX9/11/12 e Vulkan | **Parcial.** O monitor é de 60 Hz sem FreeSync, e os emuladores travados em 30 ou 60 quase nunca passam de 60 | Baixo | Sim | **Aguardando medição.** Partir de desligado | 1% low, tearing visível na gravação, rendering lag |
| **R2-08** Cache de shader do driver | https://www.amd.com/en/resources/support-articles/faqs/DH3-012.html (via buscador) | n/d | O padrão é "AMD Optimized": compila e guarda os shaders para o jogo carregar mais rápido e gastar menos CPU. "Reset Shader Cache" apaga tudo e serve para diagnóstico. Não achei limite de tamanho configurável documentado | **Sim.** Vale para DX e Vulkan; os emuladores têm caches próprios além deste | Baixo para manter. Resetar antes de gravar faz o jogo recompilar os shaders, e isso dá engasgo | Sim | **Candidata.** Manter "AMD Optimized". Resetar só para diagnóstico, nunca antes de uma sessão | Picos de frame time nos primeiros minutos de jogo (1% low), só se for testar um reset |
| **R2-09** Record & Stream e Instant Replay do Adrenalin | https://www.amd.com/en/resources/support-articles/faqs/DH3-023.html (via buscador) | n/d | A AMD diz que gravar tem "impacto mínimo" no fps, mas não publica o método. O Instant Replay grava sem parar (até 20 min) | **Sim.** Na APU ele usa o mesmo VCN e a mesma banda de RAM do perfil B | Baixo (desligar) | Sim | **Candidata.** Desligado. A frase "impacto mínimo" não serve de prova, porque não tem método | Perfil B com encoding lag = 0; no Gerenciador de Tarefas → GPU → "Video Encode", só o OBS usando o encoder |
| **R2-10** UMA Frame Buffer no BIOS | https://www.amd.com/en/resources/support-articles/faqs/PA-280.html (via buscador) | n/d | A recomendação é **Auto**, que escala com a RAM. Com **8 GB ou mais**, pode-se usar **1 GB ou 2 GB**. Aumentar pode ajudar jogos com textura faltando ou aviso de pouca VRAM. **4 GB não aparece na orientação** | **Sim.** APU de desktop com 16 GB; hoje são ~4 GB reservados e 11,79 GB visíveis | Médio: mexe no BIOS e no heap de VRAM que o Vulkan enxerga | Sim (pelo BIOS) | **Aguardando medição:** 4 GB contra 2 GB, com Auto como referência. Não achei benchmark com método para o 5600G | RAM em uso no pico (RPCS3 + OBS) e falhas de página graves por segundo; 1% low; rendering lag |
| **R2-11** Driver de chipset AMD para B550 | https://www.amd.com/pl/support/chipsets/amd-socket-am4/b550 (via buscador) | 14/08/2026 (versão **8.08.12.551**) | As notas são genéricas ("bug fixes and new program support"). Problema conhecido: depois de instalar uma 7.xx, só se volta para a 6.xx desinstalando e apagando a pasta `Qt_Dependencies`. Nada específico do Cezanne nas notas lidas | **Sim.** Cobre B550 e Ryzen 5000G | Baixo a médio: é driver de plataforma e o downgrade dá trabalho | Parcial | **Candidata.** Conferir a versão instalada (não está no contexto desta pesquisa). Atualizar só se estiver antiga, com ponto de restauração antes | LatencyMon com DPC < 100 µs e nenhum driver AMD no topo; CPU em repouso |
| **R2-12** OBS como administrador, para ter prioridade de GPU | https://obsproject.com/kb/encoding-performance-troubleshooting ; https://github.com/obsproject/obs-studio/blob/32.1.2/libobs-d3d11/d3d11-subsystem.cpp | 12/06/2021 (KB, vigente); 21/04/2026 (código da tag 32.1.2) | KB: "o OBS pode pedir ao Windows para reservar capacidade de GPU; muitas vezes a sobrecarga de GPU se resolve rodando o OBS como administrador". No código: em GPU que não é Intel, o OBS chama `D3DKMTSetProcessSchedulingPriorityClass` com **REALTIME** se o HAGS estiver desligado, ou **HIGH** se estiver ligado, e depois `SetGPUThreadPriority`. No log aparece "D3D11 GPU priority setup success" ou "...failed (not admin?)" | **Sim.** A Vega 7 não é Intel, e jogo e OBS disputam a mesma iGPU, que é onde nasce o rendering lag | Baixo: o OBS fica elevado, e o UAC não pergunta por causa da seção 9.2. Efeito colateral possível: o jogo perde um pouco de GPU, então medir o 1% low junto | Sim | **Candidata** | A linha "D3D11 GPU priority setup success" no log e `frames missed due to rendering lag` = 0, junto com o 1% low do jogo |
| **R2-13** HAGS e o OBS | Mesmo código da R2-12; analisador de log do OBS: https://obsproject.com/tools/analyzer | 21/04/2026; analisador sem data | O OBS registra no log o "HAGS Status" do adaptador, incluindo o suporte do driver, e um aviso quando o HAGS está ligado. Com o HAGS ligado, o OBS só consegue prioridade de GPU HIGH, não REALTIME. O analisador diz que o HAGS é "conhecido por causar problemas de desempenho e de captura" e recomenda desligar, sem método publicado | **Parcial.** O ramo de driver da Vega pode nem oferecer HAGS, e o próprio log do OBS mostra isso | Baixo | Sim (com reinício) | **Aguardando medição.** A seção 10.5 já manda medir; partir de desligado | A linha "HAGS Status" no log; rendering lag e 1% low nos dois estados. Se o driver não suportar HAGS, o item sai do módulo 10 |
| **R2-14** Prioridade de CPU do OBS com um dono só, e Modo de Eficiência | https://github.com/obsproject/obs-studio/blob/32.1.2/frontend/OBSApp.cpp ; https://github.com/obsproject/obs-studio/blob/32.1.2/frontend/settings/OBSBasicSettings.cpp ; https://github.com/obsproject/obs-studio/blob/30.2.3/UI/window-basic-main.cpp ; https://github.com/obsproject/obs-studio/issues/12982 | 21/04/2026 (32.1.2); 03/01/2026 (issue) | No código, a prioridade padrão do OBS é "Normal". Se outro valor for escolhido, o OBS aplica esse valor só enquanto grava ou transmite e volta para Normal ao parar; com "Normal", o OBS não mexe na prioridade. Issue #12982 (Windows 11 build 26200, OBS 32.0.2): o Windows põe `obs-browser-page.exe` em Modo de Eficiência quando o OBS perde o foco, e as fontes de navegador engasgam. A issue está aberta, sem resposta da equipe | **Sim.** É o mesmo build 26200. A issue só pesa se a cena tiver fonte de navegador | Baixo | Sim | **Candidata.** No OBS, deixar "Prioridade do processo" em **Normal**, para o Process Lasso ser o único dono do Above Normal. Modo de Eficiência desligado para `obs64`, `obs-browser-page` e os emuladores | Prioridade estável em Above Normal durante a gravação, sem idas e voltas no log do Process Lasso; coluna "Modo de eficiência" vazia; rendering lag = 0 |
| **R2-15** Captura de jogo em vez de Captura de monitor | https://obsproject.com/kb/game-capture-source | 11/01/2022 (vigente) | "A Captura de jogo é a forma mais eficiente de colocar jogos no OBS Studio." Ela usa textura compartilhada; a captura por memória (modo SLI/Crossfire) é menos eficiente. A KB só fala em DirectX e OpenGL; o hook de Vulkan existe desde o OBS 26.1, o que não reconfirmei nesta rodada | **Sim.** Uma iGPU só, sem multi-GPU | Baixo | Sim | **Candidata.** Captura de jogo da janela do emulador; Captura de monitor oculta ou removida (já está no checklist) | Rendering lag = 0; menos uso de GPU 3D com a mesma cena; o log mostra o hook no processo do emulador |
| **R2-16** AMF: B-frames e Pre-Analysis | https://github.com/obsproject/obs-studio/wiki/amf-hw-encoder-options-and-information ; https://github.com/obsproject/obs-studio/wiki/amf-options | 12/01/2024 e 10/12/2024 (vigentes) | "Só RDNA2 em diante (RX 6000 ou mais nova) tem B-frames." O Pre-Analysis vem desligado e "tem algum impacto no desempenho da GPU; rodando jogo + OBS, o jogo perde mais desempenho se ele estiver ligado" | **Sim.** A Vega (GCN5) não tem B-frames no AMF, e a GPU é compartilhada | Baixo | Sim | **Candidata.** Manter bf = 0 e o Pre-Analysis desligado; o perfil B já está assim | O log do OBS com os parâmetros efetivos do AMF e encoding lag = 0 |
| **R2-17** Contêiner Hybrid MP4, padrão desde o OBS 32.0 | https://github.com/obsproject/obs-studio/releases/tag/32.0.0 ; https://github.com/obsproject/obs-studio/releases/tag/32.1.0 | 23/09/2025; 11/03/2026 | O 32.0 fez do Hybrid MP4/MOV o formato padrão dos perfis novos e corrigiu erros na divisão de arquivo. O 32.1 corrigiu os marcadores de capítulo com divisão de arquivo. A resistência a queda sem remux vem do OBS 30.2, o que não reconfirmei nesta rodada | **Sim.** É só o contêiner; não pesa no hardware | Baixo a médio: o formato é mais novo e a abertura no Shotcut precisa de teste | Sim | **Aguardando medição.** É opcional: o MKV com remux de hoje já é seguro | Arquivo íntegro depois de encerrar o OBS à força num teste; importação sem erro no Shotcut; sem rajada de escrita no HDD ao parar, que é o remux |
| **R2-18** RPCS3 por jogo (God of War): SPU Block Size e Preferred SPU Threads | https://wiki.rpcs3.net/index.php?title=God_of_War_III ; https://wiki.rpcs3.net/index.php?title=Help:Default_Settings (via buscador; a leitura direta deu 403) | n/d | God of War III: o SPU Block Size em "Mega" melhora o desempenho. Preferred SPU Threads vem em Auto; um valor menor pode melhorar o desempenho e reduzir engasgos em alguns jogos, mas depende do jogo e da CPU. Para Multithreaded RSX e modo de shader **não li fonte primária nesta rodada** | **Sim.** São 6c/12t divididos com o OBS | Médio: valor errado pode causar engasgo ou bug em um jogo específico | Sim (configuração personalizada por jogo) | **Aguardando medição** | 1% low e engasgos no RPCS3; encoding lag do OBS no perfil A, porque o x264 disputa a CPU |
| **R2-19** PCSX2 2.8: renderizador D3D12 ou Vulkan | https://pcsx2.net/blog/2026/pcsx2-2.8/ ; https://pcsx2.net/docs/setup/requirements/ | 28/08/2026 (os requisitos sugeridos foram revertidos em 03/09/2026) | "O D3D12 recebeu melhorias de desempenho e compatibilidade, agora está em paridade com o Vulkan, e por isso passa a ser o padrão no Windows para a maioria das placas" (NVIDIA e AMD). O D3D11 virou legado. Os Enhanced Barriers trazem "benefício mínimo" em AMD RDNA2 e anteriores. Nos *depth feedback loops*, "só o Vulkan funcionou de forma consistente"; D3D12 e OpenGL copiam a textura | **Sim.** O "Automático" que o PCSX2 usa hoje (`Renderer = -1`) agora cai em D3D12, e a Vega é AMD anterior à RDNA2. A CPU (6c/12t com AVX2) atende o nível mais alto de núcleos; a nota single-thread falta conferir. A GPU deve ficar entre o mínimo (G3D ≥ 600) e o moderado (G3D ≥ 6000); falta conferir o G3D da Vega 7 | Baixo | Sim | **Aguardando medição.** Conflito a registrar: a seção 1.1 do CLAUDE.md manda usar Vulkan, e a equipe do PCSX2 hoje usa D3D12 como padrão. Hipótese não confirmada: o Vulkan do PCSX2 usa o tipo de *feedback loop* que a R2-02 aponta com regressão no Adrenalin | Mesma cena: 1% low, GPU 3D em %, rendering lag do OBS com Vulkan e com D3D12 |
| **R2-20** Process Lasso: CPU Sets em vez de afinidade | https://bitsum.com/apps/process-lasso/docs/rules/cpu-affinities/ (via buscador) | n/d | CPU Sets são uma afinidade "suave": indicam núcleos preferidos, e o Windows pode agendar fora deles quando precisa. "Para ajuste de desempenho, CPU Sets costumam ser preferíveis; para limite rígido, afinidade" | **Sim.** Confirma a regra 10.2 para CCX único | Baixo | Sim | **Candidata.** Manter os CPU Sets (OBS em 1;3;5;7-11, PCSX2 em 0;2;4;6) sem máscara rígida | Encoding lag no perfil A = 0; 1% low |
| **R2-21** Process Lasso: SmartTrim | https://bitsum.com/apps/process-lasso/docs/algorithms/ (via buscador) | n/d | O SmartTrim apara de tempos em tempos o working set dos processos que usam muita memória e/ou limpa a standby list | **Sim.** Faz o mesmo trabalho do ISLC, que é o dono da standby, e faz o trim que a seção 10.3 proíbe durante a sessão | Baixo (desligar) | Sim | **Candidata.** Desligado (já está no 12_Ferramentas §9) | Nenhum pico de frame time ligado a limpeza de memória; falhas de página graves por segundo estáveis |
| **R2-22** Process Lasso: ProBalance contendo o OBS em segundo plano | https://bitsum.com/apps/process-lasso/docs/algorithms/ (via buscador) | n/d | O ProBalance ajusta dinamicamente a prioridade dos processos em segundo plano quando a CPU está muito carregada, para manter o sistema respondendo | **Sim.** Na run, o OBS fica em segundo plano e gasta CPU com o x264. A doc lida não diz se uma regra de prioridade fixa protege o processo; isso é inferência minha | Médio: OBS contido significa encoding lag | Sim | **Aguardando medição.** Se aparecer contenção, excluir `obs64`, `rpcs3` e `pcsx2-qt` do ProBalance | Log de ações do Process Lasso sem contenção do ProBalance nesses processos durante a sessão; encoding lag = 0 |
| **R2-23** Plano de energia durante a sessão: Dynamic Boost e controle; IdleSaver e Performance Mode | https://bitsum.com/parkcontrol/ ; https://bitsum.com/apps/process-lasso/docs/algorithms/ (via buscador) | n/d | O Dynamic Boost troca de plano conforme a atividade do usuário, e "a entrada do controle não é tratada pelo sistema como teclado/mouse: ela não zera o temporizador de ociosidade". O IdleSaver do Process Lasso troca de plano quando o PC fica ocioso. O Performance Mode põe o hardware no estado de maior desempenho, o que também troca o plano | **Sim.** As runs são jogadas só no controle GameSir | Médio: troca de plano no meio da run | Sim | **Candidata.** No Boost, plano de ocioso igual ao plano ativo, ou Boost desligado durante a sessão. IdleSaver e Performance Mode do Process Lasso desligados, porque o dono do plano é o ParkControl | Nenhuma troca de plano numa sessão de 20 min ou mais jogada só no controle (aviso do ParkControl, log do Process Lasso, `powercfg /getactivescheme` no começo e no fim) |
| **R2-24** Resolução do timer: regra do Windows 11, ISLC minimizado e `GlobalTimerResolutionRequests` | https://learn.microsoft.com/en-us/windows/win32/api/timeapi/nf-timeapi-timebeginperiod ; https://github.com/valleyofdoom/TimerResolution (comunidade, via buscador) ; https://www.wagnardsoft.com/forums/viewtopic.php?p=10874 (ISLC, deu 403) | 22/02/2024 (Microsoft, vigente); as demais sem data | Microsoft: desde o Windows 10 2004, o pedido de resolução deixou de ser global. "A partir do Windows 11, se um processo dono de janela fica totalmente oculto, minimizado ou invisível/inaudível, o Windows não garante resolução maior que a padrão." Resolução alta "pode reduzir o desempenho geral" e impedir a economia de energia. A chave **não aparece** na documentação da Microsoft lida; quem a descreve é a comunidade (Windows 11 e Server 2022 ou mais novos, com reinício). Existem ISLC mais novos que o instalado (1.0.4.6 e 1.0.4.7, nos tópicos oficiais da Wagnardsoft, um deles sobre "use GlobalTimerResolutionRequests"), mas não li o changelog | **Parcial.** O ISLC roda minimizado, e a regra de oclusão pode anular o pedido dele; não há documentação dizendo se a chave contorna isso. Os emuladores em primeiro plano não caem nessa regra | Baixo a médio: CPU em repouso e consumo de energia | Sim (chave e reinício) | **Aguardando medição.** A alegação da comunidade não tem fonte primária e não serve de prova; quem decide é a medição local | `powercfg /energy` (seção "Platform Timer Resolution": resolução atual e quem pediu) com a chave em 0 e em 1, e com o ISLC ligado e desligado; DPC no LatencyMon; CPU em repouso; 1% low |
| **R2-25** Limitar o fps do jogo para sobrar GPU ao OBS | https://obsproject.com/kb/encoding-performance-troubleshooting | 12/06/2021 (vigente) | "Se a GPU trabalha no limite para o jogo rodar, sobra muito pouco processamento de GPU para o OBS." A KB manda limitar o fps do jogo à taxa do monitor ou ligar o VSync | **Sim.** A iGPU é compartilhada e o monitor é de 60 Hz | Baixo; o VSync pode somar input lag, então medir | Sim | **Candidata.** Limite de 60 fps nos jogos de PC; nos emuladores, o limitador interno já segura 30 ou 60 | Rendering lag = 0; GPU 3D abaixo de 100% durante o jogo; 1% low |

### Perfis A e B do OBS

> A escolha entre os perfis vem do log: mesma cena, 20 min cada, comparando `skipped frames due to encoding lag` e `frames missed due to rendering lag`. Pela seção 10.1, perfil com qualquer valor acima de zero está descartado. Esta seção não decide nada.

#### Perfil A: x264, CRF 19, veryfast, high, keyframe a cada 2 s, 1280×720 a 60 fps
- **O que a documentação oficial diz:** a KB do OBS *Advanced Recording Settings Guide* (30/11/2023, vigente) recomenda, para gravação com x264: CRF na faixa **16–23**, preset **veryfast** e keyframe **2**. Os valores atuais estão dentro do recomendado.
- **O que pesa nesta máquina:**
  - O x264 consome CPU e banda de RAM, e a Vega 7 usa essa mesma RAM (seção 1.3).
  - O CPU Set do OBS (1;3;5;7-11, ou seja, 8 threads lógicas preferidas) é suave (R2-20).
  - O ProBalance pode conter o OBS quando ele está em segundo plano (R2-22).
  - O RPCS3 disputa a mesma CPU (R2-18).
- **O que vale testar, sem decidir:**
  1. O mesmo perfil com o OBS como administrador e sem (R2-12).
  2. Se aparecer encoding lag acima de zero, o próprio aviso do OBS ("Encoding overloaded! Consider turning down video settings or using a faster encoding preset") aponta para um preset mais rápido. Uma variante A′ (superfast, mesmo CRF) seria um terceiro teste opcional, não um substituto do A medido.
- **`tune` e `x264opts`:** não achei nenhuma orientação oficial para este caso. Deixar vazios, como estão.

#### Perfil B: AMF H.264, CQP 18, preset quality, high, keyframe a cada 2 s, bf = 0
- **O que a documentação oficial diz:** a mesma KB recomenda para AMD **CQP na faixa 16–23, preset Quality, profile High, Max B-frames 0 e keyframe 2**. O perfil B está exatamente no recomendado.
- **bf = 0 não é escolha:** a Vega não tem B-frames no AMF; só RDNA2 em diante tem (R2-16).
- **Queda automática de preset:** a wiki do OBS diz que o AMF **cai sozinho para um preset mais rápido** quando a GPU não aguenta o Quality, e que isso **aparece no log**. Em 720p60 é improvável, mas é a primeira linha a conferir.
- **Pre-Analysis:** manter desligado, porque custa GPU com o jogo rodando (R2-16).
- **Padrões AMD mudaram:** o OBS 32.0 atualizou os padrões dos encoders AMD. O `recordEncoder.json` grava valores explícitos, mas vale confirmar no log os parâmetros efetivos depois de carregar o perfil.
- **Durante os testes do B:** deixar o Record & Stream e o Instant Replay do Adrenalin desligados, porque usam o mesmo VCN (R2-09).
- **O que vale testar, sem decidir:**
  - O OBS como administrador (R2-12).
  - O estado do HAGS, lido no próprio log (R2-13).

#### Comum aos dois perfis
- **Linhas do log a anotar em cada sessão:**
  - "D3D11 GPU priority setup success" ou "failed (not admin?)";
  - "HAGS Status";
  - os parâmetros efetivos do encoder;
  - as duas linhas de lag.
- **Mesmas condições nos dois testes:**
  - prioridade do processo **Normal** dentro do OBS, porque o Process Lasso é o dono (R2-14);
  - Captura de jogo, sem a Captura de monitor junto (R2-15);
  - limite de fps no jogo de PC (R2-25).
- **Contêiner:** o MKV com remux está correto. O Hybrid MP4 é uma opção (R2-17) e não muda o desempenho.
- **Novidades do OBS 31 e 32 que importam para gravação local:**
  - **31.0 (dez/2024):** corrigiu um crash na captura de jogos D3D12; a Captura de monitor e a Captura de janela deixaram de pegar a primeira tela ou janela sozinhas.
  - **32.0 (23/09/2025):** Hybrid MP4 virou o padrão; os padrões dos encoders AMD foram atualizados; corrigiu o aumento de latência da saída depois que o encoder trava.
  - **32.1 (11/03/2026) e 32.1.2 (21/04/2026):** mixer de áudio novo e correções de interface. Nada de encoder ou de captura.

### Conflitos e lacunas para o coordenador
1. **PCSX2 2.8 usa D3D12 como padrão para AMD** (R2-19), enquanto a seção 1.1 do CLAUDE.md manda Vulkan. Registrar o conflito e decidir pela medição.
2. **O 12_Ferramentas §6 manda medir o Anti-Lag nos perfis do RPCS3 e do PCSX2**, mas em Vulkan ele não age (R2-03). O "MEDIR" só faz sentido nos jogos de PC em DirectX e no PCSX2 se ele ficar em D3D12.
3. **Lacunas desta rodada:**
   - Multithreaded RSX e modo de shader do RPCS3, e MTVU do PCSX2: não li fonte primária.
   - A versão instalada do driver de chipset não está no contexto.
   - O G3D da Vega 7 não foi conferido.
   - Não li o changelog dos ISLC 1.0.4.6 e 1.0.4.7.

### Fontes (data de publicação → acesso em 04/10/2026)

**AMD**
1. AMD, *Adrenalin Edition 26.5.2 for Polaris & Vega – Release Notes*: https://www.amd.com/en/resources/support-articles/release-notes/RN-RAD-WIN-26-5-2-POLARIS-VEGA.html. Publicação 21/05/2026; lido via buscador.
2. Hardware Cooling, *End of Polaris and Vega GPU support…*: https://hwcooling.net/en/end-of-polaris-and-vega-gpu-support-amd-provides-a-redux-driver. Publicação 14/11/2023; fonte secundária, usada só como contexto.
3. AMD, *Radeon Anti-Lag*: https://www.amd.com/en/products/software/adrenalin/radeon-software-anti-lag.html. Sem data; via buscador.
4. AMD, FAQ DH-033 (Chill e Anti-Lag): https://www.amd.com/en/resources/support-articles/faqs/DH-033.html. Sem data; via buscador.
5. AMD, *Radeon Boost*: https://www.amd.com/en/products/software/adrenalin/radeon-boost.html. Sem data; via buscador.
6. AMD, *Radeon Chill*: https://www.amd.com/en/products/software/adrenalin/radeon-software-chill.html. Sem data; via buscador.
7. AMD, *Enhanced Sync*: https://www.amd.com/en/products/software/adrenalin/software-enhancedsync.html. Sem data; via buscador.
8. AMD, FAQ DH3-012 (configurações gráficas e cache de shader): https://www.amd.com/en/resources/support-articles/faqs/DH3-012.html. Sem data; via buscador.
9. AMD, FAQ DH3-023 (Record): https://www.amd.com/en/resources/support-articles/faqs/DH3-023.html. Sem data; via buscador.
10. AMD, FAQ PA-280 (UMA Frame Buffer): https://www.amd.com/en/resources/support-articles/faqs/PA-280.html. Sem data; via buscador.
11. AMD, drivers de chipset B550: https://www.amd.com/pl/support/chipsets/amd-socket-am4/b550. Versão 8.08.12.551 de 14/08/2026; via buscador.

**OBS**

12. OBS, KB *Advanced Recording Settings Guide*: https://obsproject.com/kb/advanced-recording-settings-guide. Atualizada em 30/11/2023.
13. OBS, KB *Encoding Performance Troubleshooting*: https://obsproject.com/kb/encoding-performance-troubleshooting. Atualizada em 12/06/2021.
14. OBS, KB *Game Capture Source*: https://obsproject.com/kb/game-capture-source. Atualizada em 11/01/2022.
15. OBS, wiki *AMF HW Encoder Options And Information*: https://github.com/obsproject/obs-studio/wiki/amf-hw-encoder-options-and-information. Editada em 12/01/2024.
16. OBS, wiki *AMF Options*: https://github.com/obsproject/obs-studio/wiki/amf-options. Editada em 10/12/2024.
17. OBS, notas da versão 32.0.0: https://github.com/obsproject/obs-studio/releases/tag/32.0.0. Publicação 23/09/2025.
18. OBS, notas da versão 32.1.0: https://github.com/obsproject/obs-studio/releases/tag/32.1.0. Publicação 11/03/2026. A 32.1.2 é de 21/04/2026.
19. OBS, código-fonte da tag 32.1.2: `libobs-d3d11/d3d11-subsystem.cpp`, `frontend/OBSApp.cpp` e `frontend/settings/OBSBasicSettings.cpp` (https://github.com/obsproject/obs-studio/tree/32.1.2). Tag de 21/04/2026.
20. OBS, código-fonte da tag 30.2.3: `UI/window-basic-main.cpp` (https://github.com/obsproject/obs-studio/blob/30.2.3/UI/window-basic-main.cpp). Lógica de aplicar e limpar a prioridade.
21. OBS, issue #12982: https://github.com/obsproject/obs-studio/issues/12982. Aberta em 03/01/2026.
22. OBS, analisador de log: https://obsproject.com/tools/analyzer. Sem data; o texto sobre o HAGS foi visto citado no fórum oficial.

**Emuladores**

23. RPCS3, wiki *Graphics Driver Issues*: https://github.com/RPCS3/rpcs3/wiki/Graphics-Driver-Issues. Editada em 22/09/2026.
24. RPCS3, wiki *God of War III* e *Help:Default Settings*: https://wiki.rpcs3.net/index.php?title=God_of_War_III e https://wiki.rpcs3.net/index.php?title=Help:Default_Settings. Sem data; via buscador, porque a leitura direta deu 403.
25. PCSX2, *PCSX2 2.8.0 is now out!*: https://pcsx2.net/blog/2026/pcsx2-2.8/. Publicação 28/08/2026, com nota de 03/09/2026.
26. PCSX2, *System Requirements*: https://pcsx2.net/docs/setup/requirements/. Sem data.

**Bitsum, Microsoft e comunidade**

27. Bitsum, *CPU Affinities* (documentação do Process Lasso): https://bitsum.com/apps/process-lasso/docs/rules/cpu-affinities/. Sem data; via buscador.
28. Bitsum, *Algorithms* (ProBalance, SmartTrim, IdleSaver, Performance Mode): https://bitsum.com/apps/process-lasso/docs/algorithms/. Sem data; via buscador.
29. Bitsum, *ParkControl* (Dynamic Boost e controle): https://bitsum.com/parkcontrol/. Sem data; via buscador.
30. Microsoft Learn, *timeBeginPeriod function*: https://learn.microsoft.com/en-us/windows/win32/api/timeapi/nf-timeapi-timebeginperiod. Atualizada em 22/02/2024.
31. Comunidade, valleyofdoom/TimerResolution: https://github.com/valleyofdoom/TimerResolution. Sem data; via buscador; não é fonte primária para a chave.
32. Wagnardsoft, tópicos de lançamento do ISLC 1.0.4.6 e 1.0.4.7: https://www.wagnardsoft.com/forums/viewtopic.php?p=10777 e https://www.wagnardsoft.com/forums/viewtopic.php?p=10874. Sem data; a leitura deu 403 e só os títulos foram vistos.

### O que mais importa para esta máquina
- **Driver:** a Vega 7 está no ramo separado "Polaris & Vega" (26.5.2 = 23.19.25.01 / 31.0.21925.1001, de 21/05/2026). O driver instalado já é o último para este hardware, então não virá otimização nova. O Anti-Lag não age nos emuladores em Vulkan, e o Anti-Lag 2 não existe para a Vega. O ganho vem de configuração e de medição, não do driver.
- **Rendering lag:** o único ajuste com mecanismo comprovado no código do OBS é rodar o OBS **como administrador**. Assim ele ganha prioridade de GPU REALTIME, ou só HIGH se o HAGS estiver ligado. O log confirma nas linhas "D3D11 GPU priority setup success" e "HAGS Status".
- **Perfis:** o B já está exatamente no que o OBS recomenda e no limite do hardware, porque B-frames só existem a partir da RDNA2. O A também está dentro da faixa oficial. A escolha é só pelo log de 20 min.
- **PCSX2:** o 2.8 passou a usar D3D12 como padrão em AMD, "em paridade com o Vulkan". Isso conflita com a regra de Vulkan do CLAUDE.md; decidir pelo 1% low e pelo log do OBS.
- **ParkControl:** a Bitsum confirma que o controle não conta como atividade para o Dynamic Boost. Nas runs, o plano de ocioso deve ser igual ao ativo, e o ParkControl deve ser o único dono do plano: IdleSaver e Performance Mode do Process Lasso desligados.


---

# Parte R3 — Registro (documentado × folclore), políticas do Edge e ferramentas do visual

> Rascunho original: `_auditoria\trabalho\pesquisa_R3_registro_edge_visual.md` (conteúdo abaixo sem alteração, só com os títulos um nível abaixo).

## Pesquisa R3 — Registro (documentado × folclore), políticas do Edge e ferramentas do visual clássico

**Fase 1 da auditoria — pesquisa, somente leitura. Data: 04/10/2026.**
Nada foi alterado no sistema e nenhum binário foi baixado. Só foram lidas páginas web e os scripts do projeto
(`03_Registro.ps1`, `10_Grafico.ps1`, `12_TimerResolution.ps1`, `13_Privacidade.ps1`, `15_Classico.ps1`,
`_logs\10_Grafico_*.log`, `_logs\RELATORIO_FINAL.md`, `_baseline\hardware.txt`).

- **Máquina:** Windows 11 Enterprise 25H2, build 26200.8328 · Ryzen 5 5600G + Radeon Vega 7 (driver 31.0.21925.1001, segundo `_baseline\hardware.txt`) · Edge 154.0.4258.53.
- **Escopo:** (1) chaves de Registro "de desempenho": fonte oficial × folclore; (2) nomes oficiais das políticas do Edge; (3) RetroBar, Open-Shell e SecureUxTheme (só levantamento; a decisão é da Fase 5).
- **Níveis:** **1** = documentado pela Microsoft ou pelo fabricante · **2** = medido nesta máquina com ganho acima do ruído (nenhum item tem medição ainda) · **3** = sem fonte e sem medição → Rejeitado.
- **Status usados:** Candidata · Rejeitada · Aguardando medição. Nenhum item está "Adotado".
- **Limitações:** a página de suporte da NVIDIA (KB 5157), o guru3d, o techpowerup e o elevenforum devolveram HTTP 403, e a nota de versão AMD 23.12.1 deu timeout. Quando o conteúdo veio só de resultado de busca, a fonte está marcada **(secundária)** ou **(via busca)**.

---

### 0. Achados que mudam decisões já tomadas (ler primeiro)

1. **SystemResponsiveness — a premissa do `03_Registro.ps1` está invertida.** A documentação oficial do MMCSS (atualizada em 14/07/2025) diz: *"Values below 10 and above 100 are clamped to 20."* O valor original da máquina (0) valia, na prática, **20%** de CPU reservados a tarefas que não são MMCSS. O módulo 03 mudou para 10 achando que estava reservando CPU para o OBS. Na verdade, **reduziu a reserva de 20% para 10%**, e o encoder x264 do OBS não é thread MMCSS. → Aguardando medição (20 × 10).
2. **Tarefa MMCSS "Games": três dos quatro valores não fazem nada, segundo a documentação.** *"GPU Priority … This priority is not yet used"*, *"SFIO Priority … This value is not used"* e, para Priority, *"For tasks with a Scheduling Category of High, this value is always treated as 2"*. O único valor com efeito real é Scheduling Category = High: as threads registradas na tarefa sobem para a faixa de prioridade 23–26, *"designed for Pro Audio"*. Isso pode tirar CPU do OBS.
3. **OverlayTestMode = 5 (desligar MPO) não tem documentação da Microsoft.** Só a NVIDIA documenta, e para GPUs NVIDIA. Relatos em fóruns dizem que o valor deixou de funcionar no 24H2, e o 25H2 é o mesmo código-base (pacote de habilitação). O único valor de DWM que a Microsoft documenta, **OverlayMinFPS, faz o contrário**: com 0, o overlay fica *mais* provável. O "MPO desligado" dos logs do módulo 10 é só a leitura do valor, não um efeito comprovado. Precisa ser verificado com dxdiag/PresentMon. Conflita com a seção 10.5 do CLAUDE.md ("alta prioridade").
4. **HAGS (HwSchMode = 2, "mantido LIGADO") provavelmente é inerte na Vega 7.** A AMD anunciou suporte a HAGS só para RX 7900/7800/7700 (Adrenalin 23.12.1) e, em 2020, um beta para RX 5600/5700. Nenhuma fonte encontrada lista Vega/GCN5. Confirmar em `dxdiag` (linha "Hardware Scheduling: DriverSupportState").
5. **Edge: desde a versão 116, várias políticas NÃO valem para um perfil logado com conta Microsoft pessoal (MSA).** Entram nessa lista HubsSidebarEnabled, SyncDisabled, EdgeShoppingAssistantEnabled, ShowMicrosoftRewards, ShowRecommendationsEnabled, NewTabPageContentEnabled e todas as de Copilot. Além disso, **desde o Edge 141 o HubsSidebarEnabled não controla mais o ícone do Copilot**. O único controle passou a ser Microsoft365CopilotChatIconEnabled, que só vale para perfil Entra ID. Ou seja, num perfil MSA não existe política oficial que esconda o Copilot da barra.
6. **As três ferramentas do visual rodam "por cima" do Windows.** O RetroBar é uma barra substituta residente (.NET 10). O Open-Shell carrega código dentro do Explorer. O SecureUxTheme se injeta via IFEO em winlogon/LogonUI. Isso conflita com a seção 13.2 ("nativa, não mod/skin"). O SecureUxTheme declara suporte só até o 24H2 (25H2 "untested"), não tem release há mais de 15 meses e tem issues abertas de tela preta e de tema perdido no 25H2.

---

### 1. Tabela principal

| item | fonte (URL) | data | alegação | vale para 5600G/Vega 7? | risco | reversível? | status | métrica que prova |
|---|---|---|---|---|---|---|---|---|
| Win32PrioritySeparation = 0x26 (manter o atual) | <https://learn.microsoft.com/en-us/previous-versions/cc976120(v=technet.10)> ; <https://github.com/djdallmann/GamingPCSetup/blob/master/CONTENT/RESEARCH/WINKERNEL/README.md> | 10/09/2008 (doc arquivada, Win2000); pesquisa sem data | Máscara AABBCC: 0x26 = intervalo curto, variável, 1º plano 3:1 (botão "Programas"). O padrão 0x2 tem o mesmo comportamento em edição cliente. A mudança vale em tempo real (verificado com WinDBG por djdallmann) | Sim (não depende de CPU/GPU) | Baixo | Sim, imediato | Candidata (manter) | Linha de base: frames perdidos no log do OBS + 1% low |
| Win32PrioritySeparation = 0x28 (alternativa) | mesma doc cc976120 | 10/09/2008 | 0x28 = curto, fixo, sem bônus de 1º plano (bits "00 … overrides … variable-length"). Devolve fatia de CPU ao OBS em 2º plano | Sim | Médio: tira o bônus do jogo em 1º plano (pode piorar 1% low e input lag) | Sim, imediato | Aguardando medição | "skipped frames due to encoding lag" + 1% low, 20 min na mesma cena, 0x26 × 0x28 |
| SystemResponsiveness = 10 (atual) × 20 (padrão) | <https://learn.microsoft.com/en-us/windows/win32/procthread/multimedia-class-scheduler-service> | 14/07/2025 | % de CPU garantido a tarefas de baixa prioridade enquanto há threads MMCSS. Arredonda para múltiplo de 10; abaixo de 10 ou acima de 100 vira 20; 100 desliga o MMCSS | Sim | Médio: 10 reduz de 20% para 10% a fatia do que não é MMCSS (o x264 do OBS), o oposto do que o comentário do 03 supõe | Sim (reinício recomendado) | Aguardando medição | Encoding lag do OBS + LatencyMon com 20 e com 10 |
| SystemResponsiveness = 0 (ajuste popular) | mesma doc do MMCSS | 14/07/2025 | "0 = CPU inteira para multimídia" | — | Nenhum efeito: a doc trata 0 como 20 | Sim | Rejeitada (efeito nulo segundo a doc) | — |
| NetworkThrottlingIndex = 0xFFFFFFFF | KB948066 (removida; `support.microsoft.com/kb/948066` = 404); cópia em <https://wiert.me/2010/02/09/windows-vista7-solution-for-multimedia-flash-throttles-your-network-networkthrottlingindex/> (secundária) | 2008 (KB); 2010 (cópia) | Desliga o limite de 10 pacotes/ms aplicado durante reprodução de multimídia | Sem ganho esperado: a gravação é local e a rede é Wi-Fi AX210 | Médio (DPC de rede concorrendo com áudio/vídeo) | Sim (reinício) | Rejeitada (sem doc vigente e sem medição; manter 10) | Só se houver suspeita: LatencyMon (ndis.sys / driver Wi-Fi) |
| Tarefa MMCSS "Games": GPU Priority, SFIO Priority e Priority (com Scheduling Category = High) | doc do MMCSS | 14/07/2025 | "GPU Priority … not yet used"; "SFIO Priority … not used"; com High, Priority "always treated as 2" | — | Nenhum efeito: os valores atuais 8/High/6 não fazem nada | Sim | Rejeitada (efeito nulo; voltar ao padrão é só higiene) | — |
| Tarefa "Games": Scheduling Category = High | doc do MMCSS | 14/07/2025 | High = prioridade 23–26 ("Pro Audio"); Medium = 16–22 (padrão de instalação: Medium) | Só afeta threads que se registram na tarefa "Games". Ainda não se sabe se algum jogo/emulador da máquina registra | Médio: thread de jogo em faixa quase tempo-real pode tirar CPU do OBS e do encoder | Sim | Aguardando medição | WPA/xperf (provedor ETW do MMCSS) para ver quem registra; depois encoding lag com High × Medium |
| GlobalTimerResolutionRequests = 1 | <https://learn.microsoft.com/en-us/windows/win32/api/timeapi/nf-timeapi-timebeginperiod> ; <https://randomascii.wordpress.com/2020/10/04/windows-timer-resolution-the-great-rule-change/> ; <https://github.com/valleyofdoom/TimerResolution> | 22/02/2024; 04/10/2020 | Doc oficial: desde o 2004 a resolução pedida vale só para o processo que pediu; no Win11, processo minimizado ou ocluso não tem garantia de resolução maior. O valor 1 não tem doc (veio de um comentário anônimo) e restauraria o comportamento global no Win11/Server 2022+ | CPU sim; efeito na Vega 7 desconhecido. Atenção: o ISLC minimizado é um processo ocluso, então a doc não garante a resolução nem para ele | Baixo–médio (energia, mais interrupções de relógio) | Sim (reinício) | Aguardando medição (já previsto no 12_TimerResolution) | ClockRes (Sysinternals) ou `powercfg /energy` (seção "Platform Timer Resolution") + 1% low + LatencyMon, ligado × desligado |
| SvcHostSplitThresholdInKB (reagrupar processos svchost) | <https://learn.microsoft.com/en-us/windows/application-management/svchost-service-refactoring> | 20/07/2017 (atual. 24/09/2025) | A doc cita só o limiar de 3,5 GB e o valor por serviço SvcHostSplitDisable; o nome SvcHostSplitThresholdInKB não aparece. Lista benefícios do split: confiabilidade, segurança e diagnóstico | Sem ganho documentado nem medido | Médio (perde isolamento entre serviços) | Sim (reinício) | Rejeitada | — |
| HwSchMode = 2 (HAGS) | <https://devblogs.microsoft.com/directx/hardware-accelerated-gpu-scheduling/> ; <https://learn.microsoft.com/en-us/windows-hardware/drivers/ddi/d3dkmdt/ns-d3dkmdt-d3dkmt_wddm_2_9_caps> ; AMD 23.12.1: <https://www.neowin.net/news/amd-finally-brings-windows-hardware-accelerated-gpu-scheduling-to-rx-7900-7800-7000-series/> (secundária) | 30/06/2020; 28/07/2021; 12/2023 | Microsoft: a opção só aparece se a GPU e o driver suportam, e o usuário "should not notice any significant changes". AMD: suporte para RX 7900/7800/7700 (23.12.1); RX 5600/5700 só em beta em 2020 | Provavelmente NÃO: nenhuma fonte lista Vega/GCN5 (inferência a confirmar) | Baixo | Sim (reinício) | Aguardando medição (1º confirmar suporte; se o driver não suportar, o valor é inerte e vira Rejeitada) | `dxdiag /t` → "Hardware Scheduling: DriverSupportState / Enabled". Se houver suporte: 1% low + "rendering lag" do OBS nos dois estados |
| OverlayTestMode = 5 (desligar MPO) | NVIDIA KB 5157 <https://nvidia.custhelp.com/app/answers/detail/a_id/5157/> (403; via busca) ; <https://learn.microsoft.com/en-us/windows/win32/dwm/registry-values> ; relatos: <https://forums.guru3d.com/threads/disabling-mpo-multiplane-overlay-in-2025.455222/> , <https://macmyths.com/how-to-disable-mpo-multiplane-overlay-in-2025/> (secundárias) | KB sem data visível; doc DWM 15/04/2024; relatos 2024–2025 | NVIDIA: desliga o MPO para corrigir flicker e tela preta (em GPU NVIDIA). A Microsoft não documenta OverlayTestMode. Fóruns: deixou de funcionar no 24H2 | Desconhecido: confirmar se a Vega 7 expõe MPO e se o valor ainda é lido no build 26200 | Baixo | Sim (reinício) | Aguardando medição | `dxdiag /t` (linhas "MPO MaxPlanes" / "MPO Caps") e PresentMon (PresentMode "Hardware Composed: Independent Flip" = MPO em uso), com o valor presente × ausente |
| OverlayMinFPS = 0 (apontado por blogs como "a metade que falta" no 24H2) | <https://learn.microsoft.com/en-us/windows/win32/dwm/registry-values> (texto em github.com/MicrosoftDocs/win32) | 15/04/2024 | Microsoft: com 0, o DWM remove o FPS mínimo para atribuir swap chain a plano de overlay; o swap chain fica "more likely … assigned … to an overlay plane". O valor "may be modified or removed" | — | Contraria o objetivo (mais MPO, não menos) | Sim | Rejeitada | — |
| NTFS "último acesso" desligado (`fsutil behavior set disablelastaccess 1`) | <https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/fsutil-behavior> | 16/10/2017 (atual. 16/02/2026) | "Disabling the Last Access Time feature improves the speed of file and directory access"; "can affect programs such as Backup and Remote Storage"; exige reinício | Sim (SSD e HDDs) | Baixo | Sim (o RB_10 devolve o valor lido, 2) | Candidata (já aplicado: 2 → 1) | Nenhuma regressão em backup/Defraggler. O ganho não aparece nas métricas 1–4: é decisão por doc |
| NtfsDisable8dot3NameCreation = 1 (outro ajuste popular com fonte) | doc do fsutil behavior | 16/02/2026 | Sem nomes 8.3, criar arquivos em diretórios grandes fica mais rápido | Fora das métricas do projeto | Médio (programas e instaladores antigos que usam nome curto) | Parcial (nomes 8.3 já criados permanecem) | Rejeitada (fora das métricas) | — |
| DisablePagingExecutive = 1 | <https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-2000-server/cc959492(v=technet.10)> ; <https://learn.microsoft.com/en-us/archive/blogs/irenak/sysk-318-registry-key-that-controls-device-driver-and-system-code-pagination-to-disk> | 04/03/2010; 30/03/2007 | 1 = drivers e kernel sempre na RAM. Dica oficial: "useful when debugging drivers". Blog: o ganho "would depend on the installed applications" | A RAM é dividida com a iGPU (11,79 GB visíveis) | Baixo–médio | Sim (reinício) | Rejeitada (sem ganho documentado nem medido) | — |
| LargeSystemCache = 1 | <https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-2000-server/cc938581(v=technet.10)> (via busca) | arquivo do Win2000 | 1 = modo servidor: maximiza o cache de arquivos. 0 (padrão) favorece os working sets dos processos | Contraproducente em desktop com iGPU de memória compartilhada | Médio | Sim (reinício) | Rejeitada | — |
| PowerThrottlingOff = 1 (política "Turn off Power Throttling") | <https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-power> ; <https://learn.microsoft.com/en-us/windows/win32/procthread/quality-of-service> | 12/03/2025; 14/07/2025 | Política oficial (Power.admx, Win11 21H2+, Pro/Enterprise). Doc de QoS: os efeitos de Low/Utility são descritos "On battery"; Eco "Always selects most efficient CPU frequency" | Desktop na tomada: efeito provável só em processo marcado EcoQoS ("modo de eficiência") | Baixo (consumo) | Sim | Aguardando medição (prioridade baixa; a camada de energia é do 04 + ParkControl) | Coluna "Modo de eficiência" no Gerenciador de Tarefas para OBS e jogo; 1% low com o OBS minimizado |
| DisableUserPresenceQos = 1 (valor novo, documentado) | doc de QoS | 14/07/2025 (atual. 09/12/2025) | Evita rebaixar o app em 1º plano após inatividade; vale "on battery only" | Não se aplica (desktop sem bateria) | — | Sim | Rejeitada (não se aplica) | — |
| HiberbootEnabled = 0 (Fast Startup desligado) | <https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/customize/hibernate-once-resume-many-horm> (via busca) | sem data | 0 = desligado, 1 = ligado | Sim | Baixo (boot frio um pouco mais lento) | Sim | Candidata (já aplicado) | "Tempo de atividade" zera ao desligar; LatencyMon após boot frio |
| WaitToKillServiceTimeout / HungAppTimeout / WaitToKillAppTimeout reduzidos | <https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-2000-server/cc976045(v=technet.10)> ; `…/cc978614(v=technet.10)` ; `…/cc978624(v=technet.10)` | 10/09/2008 | Só mudam os tempos de espera no desligamento e no "Finalizar tarefa" | Fora das métricas | Médio (serviço ou app encerrado antes de salvar o estado) | Sim | Rejeitada | — |
| AutoEndTasks = 1 | `…/windows-2000-server/cc978604(v=technet.10)` | 10/09/2008 | 1 = encerra processos automaticamente no logoff/desligamento | Fora das métricas | Alto para o projeto: pode encerrar o OBS antes de fechar o arquivo de gravação (inferência) | Sim | Rejeitada | — |
| MenuShowDelay baixo | <https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-systemparametersinfow> (SPI_SETMENUSHOWDELAY) | 27/03/2024 | Atraso, em ms, para abrir submenu | Fora das métricas (cosmético) | Nenhum | Sim | Rejeitada (como ajuste de "desempenho") | — |
| MouseDataQueueSize / KeyboardDataQueueSize reduzidos | <https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2003/cc775532(v=ws.10)> ; <https://github.com/djdallmann/GamingPCSetup/blob/master/CONTENT/RESEARCH/WINDRIVERS/README.md> | 08/10/2009 | Doc: é o tamanho do buffer de eventos (padrão 100) e só se aumenta se houver estouro ("ring buffer … overflowed"). Nenhuma fonte oficial liga o valor à latência; djdallmann só mediu alocação de memória (poolmon) | — | Médio (eventos de entrada perdidos se o buffer for pequeno demais) | Sim (reinício) | Rejeitada (folclore de input lag) | — |
| Suspensão seletiva USB desligada (plano de energia) | <https://support.microsoft.com/en-gb/windows/-change-selective-suspend-settings-a2312cb1-56ae-4174-9eb3-7c66461c6c19> (via busca) ; <https://learn.microsoft.com/en-us/windows-hardware/drivers/usbcon/winusb-power-management> (via busca) | sem data | O suporte Microsoft indica desligar como passo de solução de problemas USB | Sim (GameSir, dongle JBL) | Baixo (consumo) | Sim | Candidata (já aplicado no 04) | Nenhuma desconexão; LatencyMon (USBXHCI) |
| TcpAckFrequency = 1 | <https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/registry-entry-control-tcp-acknowledgment-behavior> | 12/02/2026 | Padrão 2; "Microsoft does not recommend changing the default value without careful study"; 0 é inválido e vira 2 | Sem ganho para gravação local; jogos online usam sobretudo UDP (inferência) | Médio | Sim | Rejeitada | — |
| TCPNoDelay em Tcpip\…\Interfaces | sem fonte oficial (a doc de TCPNoDelay é do MSMQ: <https://support.microsoft.com/en-us/help/235624/fix-tcp-ip-nagle-algorithm-for-microsoft-message-queue-server-can-be-d>, via busca) | — | "Desliga o Nagle para jogos" | — | — | Sim | Rejeitada (nível 3) | — |
| Game DVR desligado (política AllowGameDVR = 0) | <https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-applicationmanagement> | 27/02/2026 | "If you disable this setting, Windows Game Recording won't be allowed"; padrão 1 | Sim | Baixo (Game Bar e Modo de Jogo continuam) | Sim | Candidata (já aplicado. Os valores HKCU GameDVR_Enabled/AppCaptureEnabled não têm doc e são redundantes) | Captura do Game Bar indisponível; nenhuma captura duplicada com o OBS |
| Otimizações para jogos em janela (SwapEffectUpgradeEnable=1) | <https://support.microsoft.com/en-us/topic/3f006843-2c7e-4ed0-9a5e-f9389e535952> ; blog DirectX <https://devblogs.microsoft.com/directx/updates-in-graphics-and-gaming/> (via busca) | sem data; 16/02/2022 | DX10/DX11 em janela ou borderless: troca blt por flip, com menor latência. Liga junto se o Auto HDR estiver ligado | Só DX10/11 (God of War PC; Batman Arkham em DX11). NÃO afeta Vulkan (RPCS3, PCSX2) nem DX9 (NFSU2) | Baixo (tearing sem v-sync) | Sim | Candidata (manter. A string `DirectXUserGlobalSettings` não tem doc: preferir o botão em Configurações) | PresentMon: PresentMode muda de "Composed: Copy with GPU GDI" para "…Flip" |
| VBS/HVCI desligado | <https://support.microsoft.com/en-us/windows/options-to-optimize-gaming-performance-in-windows-11-a255f612-2949-4373-a566-ff6f3f474613> (2022; hoje redireciona para a home do suporte) ; <https://www.ghacks.net/?p=181143> (secundária) | 2022 | Microsoft: Memory Integrity e VMP podem reduzir o desempenho em alguns jogos; desligar deixa o PC mais vulnerável | Sim | Alto (segurança), já aceito na seção 10.5 | Sim | Candidata (já aplicado; ganho nesta máquina não medido) | LatencyMon + 1% low (comparar religado só se houver dúvida) |
| Edge: StartupBoostEnabled = 0 | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/startupboostenabled> | 20/05/2026 | Sem processos do Edge no logon e sem reinício em 2º plano | Sim (RAM/CPU no boot) | Nenhum para login | Sim (apagar o valor) | Candidata | Edge ausente no Gerenciador de Tarefas após o logon; `edge://policy` = OK |
| Edge: BackgroundModeEnabled = 0 | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/backgroundmodeenabled> | 20/05/2026 | O Edge não continua rodando após fechar a última janela | Sim | Baixo: cookies de sessão terminam ao fechar o Edge (comportamento normal) | Sim | Candidata | Nenhum msedge.exe após fechar; `edge://policy` = OK |
| Edge: HubsSidebarEnabled = 0 | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/hubssidebarenabled> | 20/05/2026 | A barra lateral nunca aparece. Desde o 141 NÃO controla o Copilot. Não vale para perfil MSA | Sim | Nenhum | Sim | Candidata (só perfis não-MSA) | `edge://policy` = OK no perfil em uso |
| Edge: Copilot (Microsoft365CopilotChatIconEnabled = 0; CopilotAddressBarSuggestionsEnabled = 0) | `…/microsoft-edge-policies/microsoft365copilotchaticonenabled` ; `…/copilotaddressbarsuggestionsenabled` | 20/05/2026; 14/07/2026 | Escondem o ícone do M365 Copilot Chat (só perfil Entra ID) e as sugestões do Copilot na barra de endereço. EdgeCopilotEnabled não existe no Windows (só Android/iOS) | Sim | Nenhum | Sim | Candidata (efeito só em perfil Entra/não-MSA) | `edge://policy`; ícone ausente |
| Edge: compras, Rewards, recomendações, Spotlight, conteúdo da nova guia | ver tabela 3 | 20/05/2026 | Desligam promoções e notificações | Sim | Nenhum | Sim | Candidata | `edge://policy` = OK |
| Edge: DiagnosticData = 0 (ou 1) | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/diagnosticdata> | 20/05/2026 | 0 = "Off (Not recommended)"; 1 = só dados obrigatórios; no Windows vale a partir do 122 | Sim | Nenhum para login; 0 desliga também os dados que a MS diz manterem o Edge "secure, up to date" | Sim | Candidata (decidir entre 0 e 1 na Fase 2) | `edge://policy` = OK |
| Edge: SyncDisabled = 1 | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/syncdisabled> | 20/05/2026 | Desliga a sincronização; não vale para perfil MSA | Sim | Baixo: senhas e favoritos param de sincronizar (continuam locais) | Sim | Candidata | `edge://settings/profiles/sync` |
| Edge: BrowserSignin = 0 / ImplicitSignInEnabled = 0 | `…/browsersignin` ; `…/implicitsigninenabled` | 02/07/2026; 20/05/2026 | Desligam o login no navegador, o SSO e o login implícito com a conta do Windows | Sim | **Alto: quebra SSO e login automático (YouTube, conta escolar)** | Sim | Rejeitada (NÃO aplicar) | — |
| RetroBar 1.22.122 | <https://github.com/dremin/RetroBar/releases/tag/v1.22.122> | 02/08/2026 | Barra de tarefas estilo Win9x/XP sobre o Win11 | Sim (não depende de GPU) | Médio: processo .NET 10 residente; issue #881 (a barra não some em jogo borderless) e #1475 (a versão 1.22.122 não inicia) | Sim (fechar ou desinstalar) | Aguardando medição | CPU/RAM/DPC ociosos com e sem; PresentMon em jogo borderless com a barra visível; "rendering lag" do OBS |
| Open-Shell 4.4.198 (estável) | <https://github.com/Open-Shell/Open-Shell-Menu/releases/tag/v4.4.198> | 12/05/2026 | Menu Iniciar clássico (98/XP/7) | Sim | Médio: código dentro do explorer.exe; issues abertas no 25H2 (#2365, #2359, #2376) | Sim (desinstalar) | Aguardando medição | Falhas de explorer.exe no Visualizador de Eventos; RAM/DPC com e sem |
| SecureUxTheme 4.0.0 | <https://github.com/namazso/SecureUxTheme/releases/tag/v4.0.0> | 24/06/2025 | Libera temas .msstyles não assinados (visual 9x completo nas janelas) | Sim | Alto: injeção via IFEO em winlogon/LogonUI; loop de login documentado; 25H2 "untested"; issues abertas de tela preta e de tema perdido no 25H2; sem release há 15 meses | Sim, mas a recuperação pode exigir WinRE + Registro offline | Rejeitada (recomendação da pesquisa; decisão final na Fase 5) | — |

---

### 2. Tabela extra — Chaves de Registro

| chave | valor de Registro e caminho | padrão do Windows 11 (valor quando a chave não existe) | o que a fonte oficial diz | fonte | nível de confiança |
|---|---|---|---|---|---|
| Win32PrioritySeparation | `HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl\Win32PrioritySeparation` (REG_DWORD 0x0–0x3F) | 0x2 (doc). Em cliente equivale a 0x26 (curto/variável/3:1). Nesta máquina: 0x26 | Máscara AABBCC; "Programas" grava 100110 (0x26); "Serviços em segundo plano" grava 011000 (0x18) | cc976120 (Win2000, arquivada) + djdallmann (atualização em tempo real) | 1 (semântica); mudar para 0x28 = 2-a medir |
| SystemResponsiveness | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\SystemResponsiveness` (DWORD) | 20 | % reservado a baixa prioridade; múltiplo de 10; <10 ou >100 → 20; 100 desliga o MMCSS | doc do MMCSS (14/07/2025) | 1; o valor 10 = 2-a medir; o valor 0 = efeito nulo |
| NetworkThrottlingIndex | `…\Multimedia\SystemProfile\NetworkThrottlingIndex` (DWORD 1–70 ou 0xFFFFFFFF) | 10 | KB948066 (Vista): 10 pacotes/ms durante multimídia; FFFFFFFF desliga; usar só "after you fully understand the tradeoff" | KB948066 (fora do ar; cópia secundária) | 1 só histórico (sem doc vigente); mudar = 3 |
| Tasks\Games\GPU Priority | `…\SystemProfile\Tasks\Games\GPU Priority` (DWORD 0–31) | 8 (padrão de instalação, não está na doc) | "This priority is not yet used" | doc do MMCSS | 1 (sem efeito) → ajuste Rejeitado |
| Tasks\Games\Priority | `…\Tasks\Games\Priority` (DWORD 1–8) | 2 (padrão de instalação) | Com Scheduling Category High, "always treated as 2" | doc do MMCSS | 1 |
| Tasks\Games\Scheduling Category | `…\Tasks\Games\Scheduling Category` (REG_SZ High/Medium/Low) | Medium (padrão de instalação) | High 23–26 (Pro Audio); Medium 16–22; Low 8–15 | doc do MMCSS | 1 (efeito existe) → 2-a medir |
| Tasks\Games\SFIO Priority | `…\Tasks\Games\SFIO Priority` (REG_SZ) | Normal (padrão de instalação) | "This value is not used" | doc do MMCSS | 1 (sem efeito) → ajuste Rejeitado |
| Tasks\Games\Clock Rate | `…\Tasks\Games\Clock Rate` (DWORD, unidades de 100 ns) | 10000 (padrão de instalação) | Garantia de clock removida a partir do Windows 7 | doc do MMCSS | 1 (sem efeito) |
| GlobalTimerResolutionRequests | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel\GlobalTimerResolutionRequests` (DWORD 1) | ausente = resolução por processo (desde o 2004) | Sem doc do valor. A doc oficial descreve o comportamento por processo e a regra de processo ocluso no Win11 | timeBeginPeriod (22/02/2024); randomascii (comentário anônimo); valleyofdoom | 2-a medir |
| SvcHostSplitThresholdInKB | `HKLM\SYSTEM\CurrentControlSet\Control\SvcHostSplitThresholdInKB` (DWORD, KB) | Limiar de ~3,5 GB (0x380000 = 3.670.016 KB, secundária) | A doc fala do limiar de 3,5 GB e de SvcHostSplitDisable por serviço; não cita este nome | doc de agrupamento do svchost | 3 |
| HwSchMode | `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\HwSchMode` (DWORD: 2 = ligado, 1 = desligado; secundária) | Depende do driver (botão em Configurações > Sistema > Tela > Gráficos) | O valor não é documentado. A doc do WDDM 2.9 descreve HwSchSupportState/HwSchEnabled; o blog DirectX diz que a opção só aparece com GPU+driver compatíveis | blog DirectX (2020); D3DKMT_WDDM_2_9_CAPS | 2-a medir (Vega: provavelmente sem suporte) |
| OverlayTestMode | `HKLM\SOFTWARE\Microsoft\Windows\Dwm\OverlayTestMode` (DWORD 5) | ausente | A Microsoft não documenta. A NVIDIA documenta para as GPUs dela | NVIDIA KB 5157 (via busca) | 2-a medir (pode ser ignorado no 26200) |
| OverlayMinFPS | `HKLM\SOFTWARE\Microsoft\Windows\Dwm\OverlayMinFPS` (DWORD 0) | ausente | 0 = overlay MAIS provável; "may be modified or removed" | DWM Registry Values (15/04/2024) | 1, mas oposto ao objetivo → Rejeitado |
| NtfsDisableLastAccessUpdate | `HKLM\SYSTEM\CurrentControlSet\Control\FileSystem\NtfsDisableLastAccessUpdate` (via `fsutil behavior set disablelastaccess`) | "System Managed" (0x80000002 = gerenciado, ligado; secundária). Nesta máquina era 2 | Melhora o acesso a arquivos; afeta Backup/Remote Storage; exige reinício | fsutil behavior (atual. 16/02/2026) | 1 |
| NtfsDisable8dot3NameCreation | `HKLM\SYSTEM\CurrentControlSet\Control\FileSystem\NtfsDisable8dot3NameCreation` | não conferido nesta sessão | 8.3 ligado = segunda entrada por arquivo e busca extra na criação | fsutil behavior | 1 (fora das métricas) |
| DisablePagingExecutive | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\DisablePagingExecutive` (DWORD) | 0 | 1 = kernel e drivers residentes; "useful when debugging drivers" | cc959492 (arquivada); blog MSDN 2007 | 1 (semântica); ganho = 3 |
| LargeSystemCache | `…\Memory Management\LargeSystemCache` (DWORD) | 0 | 1 = modo servidor (maximiza o cache de arquivos) | cc938581 (arquivada, via busca) | 1 (semântica); uso = Rejeitado |
| PowerThrottlingOff | `HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling\PowerThrottlingOff` (DWORD 1) | ausente (throttling ativo) | Política "Turn off Power Throttling" (Power.admx; Win11 21H2+) | ADMX_Power Policy CSP (12/03/2025) | 1; efeito no desktop = 2-a medir |
| DisableUserPresenceQos | `…\Power\PowerThrottling\DisableUserPresenceQos` (DWORD) | 0/ausente (recurso ativo) | Desliga o rebaixamento de QoS por inatividade (só na bateria) | doc de QoS (2025) | 1 (não se aplica a desktop) |
| HiberbootEnabled | `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power\HiberbootEnabled` (DWORD) | 1 com hibernação disponível (padrão de instalação; a doc só define 0/1) | 0 = Fast Startup desligado; 1 = ligado | doc do HORM (via busca) | 1 |
| WaitToKillServiceTimeout | `HKLM\SYSTEM\CurrentControlSet\Control\WaitToKillServiceTimeout` (REG_SZ, ms) | 5000 no Win10/11 (secundária); a doc do Win2000 diz 20000 | Tempo para os serviços pararem no desligamento | cc976045 | 1 (fora das métricas) |
| HungAppTimeout | `HKCU\Control Panel\Desktop\HungAppTimeout` (REG_SZ, ms) | 5000 | Espera do "Finalizar tarefa" | cc978614 | 1 (fora das métricas) |
| WaitToKillAppTimeout | `HKCU\Control Panel\Desktop\WaitToKillAppTimeout` (REG_SZ, ms) | 20000 (doc) | Espera no logoff/desligamento | cc978624 | 1 (fora das métricas) |
| AutoEndTasks | `HKCU\Control Panel\Desktop\AutoEndTasks` (REG_SZ 0 ou 1) | 0 | 1 = encerra os apps sem perguntar | cc978604 | 1 → Rejeitado |
| MenuShowDelay | `HKCU\Control Panel\Desktop\MenuShowDelay` (REG_SZ, ms) | 400 (secundária) | Atraso do submenu (SPI_SETMENUSHOWDELAY) | SystemParametersInfo (27/03/2024) | 1 (cosmético) |
| MouseDataQueueSize | `HKLM\SYSTEM\CurrentControlSet\Services\mouclass\Parameters` (USB/HID) ou `…\i8042prt\Parameters` (PS/2) (DWORD) | 100 | Tamanho do buffer de eventos; aumentar se estourar | cc775532 (Server 2003, arquivada) | 1 (semântica); latência = 3 |
| KeyboardDataQueueSize | `…\Services\kbdclass\Parameters` ou `…\i8042prt\Parameters` (DWORD) | 100 (não reconferido em doc nesta sessão) | Análogo ao do mouse | — | 3 para latência |
| Suspensão seletiva USB | Plano de energia: subgrupo `2a737441-1930-4402-8d77-b2bebba308a3`, configuração `48e6b7a6-50f5-4782-a5d4-53bb8f07e226` (powercfg, não é Registro avulso) | Habilitada no plano Equilibrado (não reconferido em doc) | Desligar é passo de solução de problemas USB | suporte Microsoft (via busca) | 1 |
| TcpAckFrequency | `HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\{GUID}\TcpAckFrequency` (DWORD 0–255) | 2 | Não mudar sem estudo; 0 vira 2 | KB 328890 (12/02/2026) | 1 → Rejeitado |
| TCPNoDelay | `…\Tcpip\Parameters\Interfaces\{GUID}\TCPNoDelay` | — | Sem doc para Tcpip (a doc existente é do MSMQ, `HKLM\SOFTWARE\Microsoft\MSMQ\Parameters`) | KB 235624 (MSMQ, via busca) | 3 |
| AllowGameDVR | `HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR\AllowGameDVR` (DWORD 0) | 1 (permitido) | Desliga a gravação e a transmissão de jogos do Windows | Policy CSP ApplicationManagement (27/02/2026) | 1 |
| GameDVR_Enabled / AppCaptureEnabled / HistoricalCaptureEnabled | `HKCU\System\GameConfigStore\GameDVR_Enabled` ; `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR\…` | Dependem da conta | Sem doc (espelham os botões de Configurações > Jogos > Capturas) | — | 3 isoladamente (redundantes com a política) |
| DirectXUserGlobalSettings (SwapEffectUpgradeEnable) | `HKCU\Software\Microsoft\DirectX\UserGpuPreferences\DirectXUserGlobalSettings` (REG_SZ "SwapEffectUpgradeEnable=1;") | Não confirmado nesta sessão | O recurso é documentado (DX10/11); a string não é | artigo de suporte "Optimizations for windowed games" | 1 (recurso); string = 3 → usar o botão de Configurações |
| VBS/HVCI | `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity\Enabled` (DWORD 0) | Depende do hardware e da instalação (não reconferido) | Pode custar desempenho em jogos; troca de segurança | suporte Microsoft 2022 (página hoje redireciona) | 1 |

---

### 3. Tabela extra — Políticas do Edge

**Regras gerais (doc oficial):**
- Todas usam o caminho obrigatório `HKLM\SOFTWARE\Policies\Microsoft\Edge` (algumas aceitam também `…\Edge\Recommended`), tipo **REG_DWORD**. Booleanas: 0 ou 1. Inteiras: enumeração.
- O Edge instalado (154.0.4258.53) atende a todas as versões mínimas abaixo. O índice oficial foi atualizado em 01/10/2026 e já cita o Edge 156.
- **"Starting in Microsoft Edge version 116, certain policies will not be applied to a profile that is signed in with a Microsoft account."** A coluna "efeito" indica "MSA: não" quando a política não vale para perfil MSA. Explicação da Microsoft (Kelly_Y, 23/08/2023): o Edge for Business passou a vir ligado, e algumas políticas valem só no perfil de trabalho.
- Nesta máquina já existem 151 valores em `HKLM\SOFTWARE\Policies\Microsoft\Edge` (anteriores à auditoria; dado do coordenador). Esta tabela só confirma os nomes oficiais pedidos.

| política | caminho e tipo | valor | efeito | versão mínima | risco para login | fonte |
|---|---|---|---|---|---|---|
| StartupBoostEnabled | `HKLM\SOFTWARE\Policies\Microsoft\Edge` · REG_DWORD (booleana) | 0 | Desliga a inicialização antecipada: o Edge não abre processos no logon nem reinicia em 2º plano. MSA: sim | Windows ≥ 88 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/startupboostenabled> |
| BackgroundModeEnabled | idem · REG_DWORD (booleana) | 0 | O Edge não continua rodando após fechar a última janela. MSA: sim | ≥ 77 | Baixo: cookies de sessão acabam ao fechar o Edge (normal); logins persistentes não mudam | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/backgroundmodeenabled> |
| HubsSidebarEnabled | idem · REG_DWORD (booleana) | 0 | A barra lateral nunca aparece. **Desde o Edge 141 não controla mais o Copilot.** MSA: **não** | ≥ 99 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/hubssidebarenabled> |
| Microsoft365CopilotChatIconEnabled | idem · REG_DWORD (booleana) | 0 | Esconde o ícone do M365 Copilot Chat na barra; vale só em perfil Entra ID ("the only means of controlling the display of Copilot in the toolbar" desde o 141). MSA: **não** | ≥ 139 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/microsoft365copilotchaticonenabled> |
| CopilotAddressBarSuggestionsEnabled | idem · REG_DWORD (booleana) | 0 | Sem sugestões do Copilot na barra de endereço. MSA: **não** | ≥ 149 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/copilotaddressbarsuggestionsenabled> |
| CopilotNewTabPageEnabled | idem · REG_DWORD (booleana) | 0 (ou não configurar: já fica desligada) | Nova guia do Copilot só para perfil Entra ID ("does not apply … on MSA profiles") | ≥ 148 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/copilotnewtabpageenabled> |
| AllowBrowsingWithCopilot | idem · REG_DWORD (booleana) | 0 (ou não configurar: já fica desligada) | "Browsing with Copilot" exige licença M365 Copilot. MSA: **não** | ≥ 148 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/allowbrowsingwithcopilot> |
| EdgeCopilotEnabled | — | não usar | **Não suportada no Windows** (só Android/iOS ≥ 123) | — | — | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/edgecopilotenabled> |
| EdgeShoppingAssistantEnabled | idem · REG_DWORD (booleana) | 0 | Sem comparação de preço, cupons e "express checkout". MSA: **não** | ≥ 87 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/edgeshoppingassistantenabled> |
| ShowMicrosoftRewards | idem · REG_DWORD (booleana) | 0 | Sem a experiência Rewards; exige reiniciar o navegador. MSA: **não** (a própria doc é contraditória, porque Rewards só existe para MSA) | ≥ 88 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/showmicrosoftrewards> |
| DiagnosticData | idem · REG_DWORD (inteira) | 0 = Off ("Not recommended") · 1 = RequiredData · 2 = OptionalData | Relatórios de uso e diagnóstico do navegador; exige reiniciar. MSA: sim | Windows ≥ 122 (antes disso valia a política de diagnóstico do Windows) | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/diagnosticdata> |
| PersonalizationReportingEnabled | idem · REG_DWORD (booleana) | 0 | Não envia histórico, favoritos e uso para personalizar anúncios, notícias e busca. MSA: sim | ≥ 80 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/personalizationreportingenabled> |
| UserFeedbackAllowed | idem · REG_DWORD (booleana) | 0 | Desliga o "Edge Feedback"; exige reiniciar. MSA: sim | ≥ 77 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/userfeedbackallowed> |
| SyncDisabled | idem · REG_DWORD (booleana) | 1 | Desliga a sincronização com a conta e o pedido de consentimento. MSA: **não** | ≥ 77 | Baixo: não bloqueia login no navegador nem nos sites; senhas e favoritos deixam de sincronizar (ficam locais) | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/syncdisabled> |
| ShowRecommendationsEnabled | idem · REG_DWORD (booleana) | 0 | Sem recomendações de recursos e notificações de "assistência" do Edge. MSA: **não** | ≥ 89 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/showrecommendationsenabled> |
| SpotlightExperiencesAndRecommendationsEnabled | idem · REG_DWORD (booleana) | 0 | Sem imagens, sugestões, notificações e dicas de serviços Microsoft; exige reiniciar. MSA: sim | ≥ 86 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/spotlightexperiencesandrecommendationsenabled> |
| NewTabPageContentEnabled | idem · REG_DWORD (booleana) | 0 | Nova guia sem conteúdo Microsoft (notícias/novidades). A doc se contradiz: o texto diz "all profile types", inclusive MSA, mas a ficha diz MSA: não → conferir em `edge://policy` | ≥ 91 | Nenhum | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/newtabpagecontentenabled> |
| BrowserSignin | idem · REG_DWORD (inteira) | **NÃO usar 0** (0 = Disable, 1 = Enable, 2 = Force) | 0 desliga o login no navegador e os "account-related services like sync and single sign-on (SSO)". MSA: sim | ≥ 77 | **Alto: quebra SSO e login automático** | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/browsersignin> |
| ImplicitSignInEnabled | idem · REG_DWORD (booleana) | **NÃO usar 0** | 0 impede o Edge de entrar no perfil com a conta usada no Windows. MSA: sim | ≥ 93 | **Médio: SSO em sites Microsoft/Entra pode passar a pedir login manual** | <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/implicitsigninenabled> |

**Sobre o login:** nenhuma política de privacidade ou desempenho da lista pedida mexe em cookies ou em autenticação. As que mexem são BrowserSignin e ImplicitSignInEnabled, e devem ficar sem configurar. Segundo uma fonte secundária (<https://www.itatiaia.com.br/educacao/saiba-o-que-e-o-aplicativo-sala-do-futuro-e-como-acessar/>), o Sala do Futuro autentica professores via Gov.br. Mesmo assim, o `13_Privacidade.ps1` registra uma conta escolar em "Acessar trabalho ou escola", e o SSO dela depende do login no perfil do Edge.

---

### 4. Tabela extra — Ferramentas do visual

| ferramenta | versão/data | licença | release oficial | hash publicado? | rede/telemetria | compatível com 25H2? | riscos e recuperação | fonte |
|---|---|---|---|---|---|---|---|---|
| RetroBar | **1.22.122 — 02/08/2026** (anterior: 1.21.32, 19/10/2025). A 1.22 passou para **.NET 10** | Apache-2.0 | <https://github.com/dremin/RetroBar/releases/tag/v1.22.122> (RetroBar.Installer.zip e RetroBar.Portable.zip) | Não há arquivo de hash do autor. O GitHub exibe o digest SHA-256 de cada asset: Installer.zip `6499a3b4411166c44a921546237033697a05cab61d69482a6339df1e9dd5849f`; Portable.zip `6ab0d0972535e5efedc13c83403b52883edb06881d2d6aa18bf8af379bc7a128`. Conferir com `Get-FileHash -Algorithm SHA256` | **Verificação de atualização ligada por padrão** (`CheckForUpdates = true` em Settings.cs). O app consulta `https://dremin.github.io/updates/retrobar.json` 10 s após iniciar e a cada 24 h; só notifica, não baixa (Updater.cs); pode ser desligada nas Propriedades. O instalador consulta o mesmo JSON e baixa o .NET Desktop Runtime de `dotnetcli.azureedge.net` **sem conferir SHA-256** (installer.iss). Nenhuma telemetria encontrada no código lido | O README diz "Windows 7 SP1, 8.1, 10 ou 11", sem build específico. Issues abertas: #1184 (24H2: ícone de rede/data), #1389/#902/#984/#817 (ícone de Wi-Fi), #1154 (quebra a Ferramenta de Captura), **#881 (não some em tela cheia borderless)**, **#1475 (1.22.122 não inicia: faltam runtimeconfig.json, Languages e Themes no instalador; 02/09/2026, sem resposta)** | Processo .NET residente, o que conflita com a seção 13.2 ("sem programa residente"). A barra sempre visível sobre jogo borderless (#881) pode impedir o flip independente e aparecer na captura (inferência, medir com PresentMon). Recuperação: fechar ou desinstalar; a barra do Explorer volta (esperado; não testado aqui). Não altera arquivos de sistema | API de releases, README, installer.iss, Updater.cs, Settings.cs e issues em github.com/dremin/RetroBar |
| Open-Shell | **4.4.198 — 12/05/2026** (última estável). Pré-releases: 4.4.199 (15/07/2026), 4.4.200 (19/07/2026), 4.4.201 (15/09/2026) | MIT | <https://github.com/Open-Shell/Open-Shell-Menu/releases/tag/v4.4.198> (OpenShellSetup_4_4_198.exe) | Não há arquivo de hash do autor. O GitHub exibe o digest SHA-256: OpenShellSetup_4_4_198.exe `a4d2d4459de55b5e962ba2a14f7bb794170511649138173dfa72949837b48c3f`. As notas das pré-releases 4.4.199/4.4.200 dizem que os binários passaram a ser assinados via SignPath (conferir com `Get-AuthenticodeSignature`) | Componente **opcional** "Update", desmarcável na instalação. Se instalado, consulta `api.github.com/repos/Open-Shell/Open-Shell-Menu/releases` a cada 7 dias, ligado por padrão. O código tem WinVerifyTrust, mas a verificação do assinante está comentada (DownloadHelper.cpp). Nenhuma telemetria encontrada | As notas não declaram 25H2; a 4.4.198 corrige "open/save file dialog getting stuck after Windows 11 update". Issues abertas: **#2365 (Classic Explorer Bar some no 25H2, 122 comentários)**, #2406, #2376 (transparência, 25H2), **#2359 (não inicia com o Windows no 25H2)**, #2081 (barra some ao voltar da suspensão, 24H2), #2539 (regressão da 4.4.201: Explorer em branco), #2532 (4.4.200) | Código dentro do explorer.exe, com travamentos possíveis (ex.: #2485, conflito com OneDrive). Conflita com a seção 13.2. Recuperação: desinstalar em Aplicativos; o Explorer volta ao menu nativo. O Utility.exe vem publicado junto (função não conferida aqui) | releases/latest via API, DownloadHelper.cpp e issues em github.com/Open-Shell/Open-Shell-Menu |
| SecureUxTheme | **4.0.0 — 24/06/2025** (última; nada depois). Issue #284 de 30/07/2026: "Is this still being worked on?" | LGPL-2.1 | <https://github.com/namazso/SecureUxTheme/releases/tag/v4.0.0> (MSI x64/x86/ARM64) | Não há arquivo de hash do autor. Digest SHA-256 do GitHub: SecureUxTheme_x64.msi `af6ab67e0a283a0138b827b6731d5bb1f4ffc59e6d905f1c41567eb3305a9537`. A assinatura do MSI v4 não foi conferida (a v2.2.0 dizia "signed binaries") | Nenhum atualizador nem telemetria descritos no README; distribuído por GitHub, Scoop e WinGet | **Não declarado.** O README diz "Windows 11 (RTM -> 24H2)" e "Future versions (untested)". Issues abertas: **#270 (25H2: tema desmarcado após reiniciar)**, **#289 (para de funcionar; build 26200.9168)**, **#282 (25H2 ARM64: tela preta após a atualização de junho/2026, Windows reinstalado)**, #269, #278, #287 | README: "Secure boot compatible", "No system file modifications", "No driver needed". **Mecanismo, revelado pelo procedimento oficial de recuperação:** valores `VerifierDlls` e `GlobalFlag` em IFEO de winlogon.exe, LogonUI.exe, explorer.exe e systemsettings.exe. **Loop de login após instalar:** WinRE → prompt → `regedit` → Carregar Hive `%windir%\system32\config\SOFTWARE` da instalação → apagar `VerifierDlls` e `GlobalFlag` desses 4 processos em `Microsoft\Windows NT\CurrentVersion\Image File Execution Options` → reiniciar → desinstalar. **Loop após aplicar tema:** Modo Seguro → tema padrão → reiniciar. Atualizar a partir de versão < 4 exige desinstalar antes com o ThemeTool antigo. Conflita com a seção 13.2 | README, wiki "Help: Login loop after installing SecureUxTheme" e "… after setting a theme", releases e issues em github.com/namazso/SecureUxTheme |

Observação: o 25H2 (26200) é o 24H2 (26100) com pacote de habilitação, na mesma ramificação de serviço (secundária: <https://pureinfotech.com/windows-11-25h2-enablement-package-iso-direct-download/>). Por isso, "testado no 24H2" é um bom indício para o 25H2, mas não garantia: as issues #270/#289 do SecureUxTheme são justamente do 25H2.

---

### 5. Pontos para a Fase 2 (verificações só de leitura; nada foi feito agora)

1. `dxdiag /t <arquivo>` → ler "Hardware Scheduling: DriverSupportState/Enabled" (HAGS) e as linhas "MPO …" (MPO). Isso decide se HwSchMode e OverlayTestMode têm algum efeito nesta Vega 7.
2. `edge://policy` → status de cada política (OK ou ignorada). `edge://settings/profiles` → tipo do perfil em uso (MSA, Entra ID ou local). Entre os 151 valores pré-existentes, procurar `BrowserSignin = 0` e `ImplicitSignInEnabled = 0` (risco de login).
3. SystemResponsiveness (0 = 20 pela doc) e a tarefa "Games" (três valores sem efeito pela doc): registrar como conflito com os comentários do `03_Registro.ps1`, para decidir com medição.
4. MPO "alta prioridade" (CLAUDE.md 10.5) × falta de doc e relatos de valor ignorado no 24H2+: registrar o conflito.
5. Timer: medir com ClockRes (Sysinternals) ou `powercfg /energy`, lembrando que o ISLC minimizado é um processo ocluso na regra do Win11.

---

### 6. Fontes (todas acessadas em 04/10/2026)

**Microsoft — documentação vigente**
1. MMCSS — <https://learn.microsoft.com/en-us/windows/win32/procthread/multimedia-class-scheduler-service> (ms.date 14/07/2025)
2. timeBeginPeriod — <https://learn.microsoft.com/en-us/windows/win32/api/timeapi/nf-timeapi-timebeginperiod> (atual. 22/02/2024)
3. Agrupamento do svchost — <https://learn.microsoft.com/en-us/windows/application-management/svchost-service-refactoring> (20/07/2017; atual. 24/09/2025)
4. D3DKMT_WDDM_2_9_CAPS — <https://learn.microsoft.com/en-us/windows-hardware/drivers/ddi/d3dkmdt/ns-d3dkmdt-d3dkmt_wddm_2_9_caps> (28/07/2021)
5. DWM Registry Values — <https://learn.microsoft.com/en-us/windows/win32/dwm/registry-values> (15/04/2024; texto completo em github.com/MicrosoftDocs/win32, `desktop-src/dwm/registry-values.md`)
6. fsutil behavior — <https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/fsutil-behavior> (atual. 16/02/2026)
7. ADMX_Power Policy CSP (PowerThrottlingTurnOff) — <https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-power> (12/03/2025)
8. Quality of Service — <https://learn.microsoft.com/en-us/windows/win32/procthread/quality-of-service> (14/07/2025; atual. 09/12/2025)
9. HORM (HiberbootEnabled) — <https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/customize/hibernate-once-resume-many-horm> (via busca)
10. SystemParametersInfo — <https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-systemparametersinfow> (27/03/2024)
11. TcpAckFrequency (KB 328890) — <https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/registry-entry-control-tcp-acknowledgment-behavior> (12/02/2026)
12. Policy CSP ApplicationManagement (AllowGameDVR) — <https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-applicationmanagement> (27/02/2026)
13. Optimizations for windowed games — <https://support.microsoft.com/en-us/topic/3f006843-2c7e-4ed0-9a5e-f9389e535952> (sem data)
14. Suspensão seletiva USB — <https://support.microsoft.com/en-gb/windows/-change-selective-suspend-settings-a2312cb1-56ae-4174-9eb3-7c66461c6c19> e <https://learn.microsoft.com/en-us/windows-hardware/drivers/usbcon/winusb-power-management> (via busca)
15. Blog DirectX, HAGS — <https://devblogs.microsoft.com/directx/hardware-accelerated-gpu-scheduling/> (30/06/2020)
16. Blog DirectX, jogos em janela — <https://devblogs.microsoft.com/directx/updates-in-graphics-and-gaming/> (16/02/2022; via busca)

**Microsoft — documentação arquivada ou retirada**
17. Win32PrioritySeparation — <https://learn.microsoft.com/en-us/previous-versions/cc976120(v=technet.10)> (10/09/2008)
18. DisablePagingExecutive — <https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-2000-server/cc959492(v=technet.10)> (04/03/2010); blog SYSK 318 — <https://learn.microsoft.com/en-us/archive/blogs/irenak/sysk-318-registry-key-that-controls-device-driver-and-system-code-pagination-to-disk> (30/03/2007)
19. LargeSystemCache — <https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-2000-server/cc938581(v=technet.10)> (via busca)
20. WaitToKillServiceTimeout — <https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-2000-server/cc976045(v=technet.10)>; HungAppTimeout — `…/cc978614(v=technet.10)`; WaitToKillAppTimeout — `…/cc978624(v=technet.10)`; AutoEndTasks — `…/cc978604(v=technet.10)` (todas de 10/09/2008)
21. MouseDataQueueSize — <https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2003/cc775532(v=ws.10)> (08/10/2009)
22. TcpAckFrequency no Vista (hotfix) — <https://support.microsoft.com/en-gb/topic/the-behavior-of-tcp-acknowledgments-acks-does-not-change-after-you-modify-the-tcpackfrequency-registry-entry-in-windows-vista-90a95554-9f8f-3d2e-4cb0-ce9337f640b4>
23. TCPNoDelay do MSMQ (KB 235624) — <https://support.microsoft.com/en-us/help/235624/fix-tcp-ip-nagle-algorithm-for-microsoft-message-queue-server-can-be-d> (via busca)
24. KB948066 (NetworkThrottlingIndex) — `https://support.microsoft.com/kb/948066` → **404**; cópia secundária: <https://wiert.me/2010/02/09/windows-vista7-solution-for-multimedia-flash-throttles-your-network-networkthrottlingindex/>
25. Options to optimize gaming performance in Windows 11 (2022) — <https://support.microsoft.com/en-us/windows/options-to-optimize-gaming-performance-in-windows-11-a255f612-2949-4373-a566-ff6f3f474613> → hoje redireciona para a home do suporte; cobertura secundária: <https://www.ghacks.net/?p=181143>

**Microsoft Edge (políticas)**
26. Índice — <https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies> (atual. 01/10/2026; nota do Edge 116 sobre perfis MSA)
27. Páginas individuais em `https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/<nome>`: startupboostenabled, backgroundmodeenabled, hubssidebarenabled, microsoft365copilotchaticonenabled, edgecopilotenabled, edgeshoppingassistantenabled, showmicrosoftrewards, diagnosticdata, syncdisabled, showrecommendationsenabled, spotlightexperiencesandrecommendationsenabled, newtabpagecontentenabled, personalizationreportingenabled (todas ms.date 20/05/2026); userfeedbackallowed (11/09/2026); browsersignin (02/07/2026); implicitsigninenabled (20/05/2026); copilotnewtabpageenabled, allowbrowsingwithcopilot, copilotaddressbarsuggestionsenabled (14/07/2026)
28. Explicação do Edge 116 e MSA (Kelly_Y, Microsoft) — <https://techcommunity.microsoft.com/discussions/edgeinsiderenterprise/edge-116-does-not-work-ie-mode-by-enterprise-site-listwhen-login-edge-proflie/3905704> (23/08/2023)

**Fabricantes de GPU**
29. NVIDIA KB 5157 (MPO) — <https://nvidia.custhelp.com/app/answers/detail/a_id/5157/> (HTTP 403; conteúdo via busca)
30. AMD Adrenalin 23.12.1 (HAGS RX 7900/7800/7700) — <https://www.amd.com/en/resources/support-articles/release-notes/RN-RAD-WIN-23-12-1.html> (timeout); secundárias: <https://www.neowin.net/news/amd-finally-brings-windows-hardware-accelerated-gpu-scheduling-to-rx-7900-7800-7000-series/>, <https://www.techpowerup.com/316416/amd-radeon-software-adrenalin-23-12-1-whql-released>; beta de 2020 para RX 5600/5700: <https://www.pcgameshardware.de/Radeon-RX-5700-XT-Grafikkarte-274775/News/Hardware-Accelerated-GPU-Scheduling-HAGS-Adrenalin-Software-Treiber-1353155/>

**Pesquisa independente e comunidade**
31. Bruce Dawson, "Windows Timer Resolution: The Great Rule Change" — <https://randomascii.wordpress.com/2020/10/04/windows-timer-resolution-the-great-rule-change/> (04/10/2020)
32. valleyofdoom/TimerResolution — <https://github.com/valleyofdoom/TimerResolution>
33. djdallmann/GamingPCSetup (WINKERNEL, WINSERVICES, WINDRIVERS) — <https://github.com/djdallmann/GamingPCSetup/tree/master/CONTENT/RESEARCH> (sem data)
34. Relatos de MPO no 24H2 — <https://forums.guru3d.com/threads/disabling-mpo-multiplane-overlay-in-2025.455222/> (403), <https://macmyths.com/how-to-disable-mpo-multiplane-overlay-in-2025/>, <https://www.sweclockers.com/forum/trad/1738707> (403), <https://learn.microsoft.com/en-nz/answers/questions/5579828/rendering-lag-delay-24h2-25h2> (09/10/2025; consultor independente, não é funcionário Microsoft)
35. NTFS "System Managed" — <https://winaero.com/disable-ntfs-last-access-time-updates-in-windows-10> (secundária)
36. WaitToKillServiceTimeout = 5000 no Win11 — <https://www.elevenforum.com/t/change-waittokillservicetimeout-value-in-windows-11.23092/> (secundária, via busca)
37. 25H2 como pacote de habilitação — <https://pureinfotech.com/windows-11-25h2-enablement-package-iso-direct-download/> (secundária)
38. Login do Sala do Futuro via Gov.br — <https://www.itatiaia.com.br/educacao/saiba-o-que-e-o-aplicativo-sala-do-futuro-e-como-acessar/> (secundária)

**Ferramentas do visual (GitHub)**
39. RetroBar — <https://api.github.com/repos/dremin/RetroBar/releases>, <https://github.com/dremin/RetroBar/releases/tag/v1.22.122>, README, `installer.iss`, `RetroBar/Utilities/Updater.cs`, `RetroBar/Utilities/Settings.cs`, PR #1119 (03/05/2025), issues (#881, #1154, #1184, #1389, #1475 etc.)
40. Open-Shell — <https://api.github.com/repos/Open-Shell/Open-Shell-Menu/releases/latest>, releases 4.4.199–4.4.201, `Src/Lib/DownloadHelper.cpp`, issues (#2081, #2359, #2365, #2376, #2406, #2485, #2532, #2539)
41. SecureUxTheme — <https://github.com/namazso/SecureUxTheme> (README), wiki <https://github.com/namazso/SecureUxTheme/wiki/Help:-Login-loop-after-installing-SecureUxTheme> e <https://github.com/namazso/SecureUxTheme/wiki/Help:-Login-loop-after-setting-a-theme>, releases (v2.2.0, v3.0.0, v4.0.0), issues abertas (#262–#289)


---

# Parte R4 — Windows 10 IoT/LTSC portátil (rumo novo do CLAUDE.md)

> Rascunho original: `_auditoria\trabalho\pesquisa_R4_windows10_portatil.md` (conteúdo abaixo sem alteração, só com os títulos um nível abaixo).

## Pesquisa R4: Windows 10 (LTSC/IoT) portátil em SSD USB × Windows 11 25H2 atual

**Fase 1 da auditoria. Rascunho somente leitura: nada foi alterado no sistema.** Na máquina rodei só consultas `Get-*` (disco USB, driver, partições, versão de arquivo) e li arquivos da Fase 0.

- **Data:** 05/10/2026.
- **Escopo:** as perguntas 1 a 6 do pedido:
  1. qual Windows 10 serve (ciclo de vida e licença);
  2. o que cada um tem;
  3. compatibilidade oficial dos apps;
  4. evidência de desempenho;
  5. boot de SSD SATA por adaptador USB 3.0;
  6. "união do melhor de cada versão".
- **Base de comparação:** Windows 11 Enterprise 25H2 (26200.8328) no NVMe, já otimizado. O próprio CLAUDE.md §12.9 diz que **o alvo principal de desempenho é o NVMe** e que o SSD USB é a cópia portátil.
- **Critério:** fonte primária primeiro (Microsoft Learn/Lifecycle, AMD, OBS, PCSX2, Rufus).
  - Resposta do Microsoft Q&A = fórum, não norma.
  - **"De memória"** = fato que não reli nesta rodada e que não serve de prova.
  - Foram 17 chamadas web. O rpcs3.net recusou a leitura duas vezes (403 e captcha).
- **Achados locais (consulta somente leitura, 05/10/2026):**
  - **Adaptador USB já conectado:** ponte **JMicron JMS578** (VID_152D/PID_0578) com driver **UASPStor**, ou seja, UAS ativo. Está direto no root hub USB 3.0 do controlador **1022:43EE**. Pela base pública de IDs PCI (de memória), esse é o USB do chipset B550. Os dois controladores **1022:1639** (USB da CPU) estão livres para teste.
  - **Disco nesse adaptador:** volume "KODAK SSD X120 PRO 1TB", com 954 GB e tabela GPT (EFI 200 MB + MSR + NTFS 952,9 GB + Recuperação 0,7 GB).
    - Tem **~769 GB usados** e **um Windows instalado** (`ntoskrnl` 10.0.26100.8328, família 24H2/25H2), além de jogos e pastas pessoais.
    - **Qualquer criação "Windows To Go" apaga tudo nele.**
    - O MediaType aparece como "Unspecified".
  - **Pendrive:** há também um de 29 GB (Alcor, modo BOT/USBSTOR). Não serve para sistema.
  - **dxdiag da Fase 0:** "Driver Model: WDDM 3.1", "Hardware Scheduling: DriverSupportState:AlwaysOff" e "MPO Caps: Not Supported". Feature levels até 12_1.

### 1. Tabela de itens

| item | fonte (URL) | data | alegação | vale para 5600G/Vega 7? | risco | reversível? | status | métrica que prova |
|---|---|---|---|---|---|---|---|---|
| **R4-01** Windows 10 **Enterprise** LTSC 2021 (19044) como sistema final | https://learn.microsoft.com/en-us/lifecycle/products/windows-10-enterprise-ltsc-2021 (via buscador); https://learn.microsoft.com/en-us/windows/whats-new/ltsc/overview | página vigente; overview com ms.date 14/07/2026 | Equivale ao Win10 21H2 (disponível desde 16/11/2021). **Fim das atualizações em 12/01/2027, sem suporte estendido** (ciclo de 5 anos). Licença por Volume Licensing; a ISO sai do VLSC, não de download público (Q&A) | Tecnicamente sim (driver e apps aceitam 21H2), mas restam ~3 meses de correções | Alto: sem patch a partir de jan/2027, numa máquina que navega e faz login | Sim (instalação à parte; o NVMe não é tocado) | Rejeitada (como sistema final) | n.a. (decide pela data) |
| **R4-02** Windows 10 **IoT Enterprise** LTSC 2021 (19044) | ciclo de vida via buscador; https://learn.microsoft.com/en-us/answers/questions/5784538/windows-10-iot-enterprise-ltsc-2021-support-lifecy; https://learn.microsoft.com/en-us/answers/questions/5666998/windows-10-iot-enterprise-ltsc-2021 (Q&A, via buscador) | vigente; Q&A de 2025–2026 | **Único Windows 10 com correções até 13/01/2032** (ciclo de 10 anos). Licença só por **distribuidor OEM autorizado** (Arrow, Avnet, Advantech…) ou VL. ISO pelo distribuidor ou VLSC, não pública. Avaliação de 90 dias **não converte** em licença definitiva (Q&A) | Sim: mesmo núcleo 21H2; o driver AMD 26.5.2 aceita Win10 1809+ (R4-12) | Médio: licença difícil para pessoa física; a Microsoft posiciona LTSC para "special-purpose devices"; sem Store/Game Bar; Windows To Go sem suporte | Sim (instalação separada no SSD USB) | Aguardando medição (só se medir melhor que a base **e** houver licença legítima) | Mesma bateria da base: log do OBS em 20 min (0 encoding/rendering lag), 1% low no CapFrameX, LatencyMon 10 min ocioso < 100 µs |
| **R4-03** Windows 10 Enterprise LTSC 2019 (1809/17763) | https://learn.microsoft.com/en-us/windows/whats-new/ltsc/overview; https://pcsx2.net/docs/setup/requirements/ | 14/07/2026; sem data | LTSC 2019 = 1809 (13/11/2018). O PCSX2 exige no mínimo "Windows 10 Version 21H2 LTSC / 22H2". Suporte até 09/01/2029 (de memória, não relido) | **Não**: fica abaixo do mínimo do PCSX2 2.8. O driver AMD aceitaria (1809+) | Alto: incompatível com a carga | n.a. | Rejeitada | n.a. |
| **R4-04** Windows 10 22H2 (Home/Pro) + ESU de consumidor | https://www.helpnetsecurity.com/2026/06/26/microsoft-windows-10-free-security-updates-esu-program/ (secundária; cita a doc da Microsoft com nota de 25/06/2026) | 26/06/2026 | ESU de consumidor **estendido até 12/10/2027**. Elegível: 22H2 Home, Pro, Pro Education e Workstations. **Exige conta Microsoft de administrador** associada à licença ESU. Gratuito com o backup do Windows sincronizado ou com 1.000 pontos Rewards; senão, US$ 30. O suporte normal acabou em 14/10/2025 | Sim tecnicamente: o 22H2 é o 21H2 + pacote de habilitação (de memória) | Alto para o projeto: obriga vínculo com conta Microsoft (contraria o §13.3) e acaba em 1 ano | n.a. | Rejeitada | n.a. |
| **R4-05** (fora da pergunta literal) Windows 11 **IoT** Enterprise LTSC 2024 (24H2) | overview LTSC; https://learn.microsoft.com/en-us/answers/questions/5881072/purchasing-licenses-for-windows-11-iot-enterprise; https://learn.microsoft.com/en-us/answers/questions/5958935/windows-11-iot-enterprise-ltsc-2024-evaluation-can (Q&A, via buscador) | 14/07/2026; Q&A de 2026 | LTSC 2024 = Win11 24H2 (01/10/2024). Licença: OEM por distribuidor (máquina nova) ou **licença de upgrade por VL** (MCA, MPSA, Select/Select Plus) para máquina existente (Q&A). Existe avaliação, mas ela não converte mantendo os apps. Suporte IoT até 10/10/2034 (de memória, não relido) | Sim: mantém o que só o Win11 tem (otimizações para jogos em janela, WDDM 3.x), com núcleo próximo ao da base | Médio: mesma questão de licença; sem Store | Sim | Aguardando medição | Mesma bateria; serve de teste "LTSC sem perder o Win11" |
| **R4-06** "LTSC tem menos coisa, logo menos 2º plano" | https://learn.microsoft.com/en-us/windows/whats-new/ltsc/overview | 14/07/2026 | "Features … that could be updated with new functionality, including Microsoft Edge and in-box Windows apps, are also not included." "isn't intended for deployment on most or all the PCs … special-purpose devices … over time there might be some external tools that don't continue to provide legacy support." Nenhum número de RAM ou CPU | Sim. Mas a base já foi enxugada pelos módulos 01–15, então a vantagem tende a encolher (hipótese) | Médio: ferramentas externas podem abandonar a LTSC antes de 2032 | n.a. | Aguardando medição | 10 min ociosos após o boot: nº de processos, memória confirmada (Committed Bytes), CPU média e DPC máximo, LTSC × base |
| **R4-07** Store na LTSC via `wsreset -i` | resultados de busca (Q&A e fóruns); guia para Win11 LTSC 2024: https://landian.news/article/3799.html (não lido) | n/d | A comunidade relata que o `wsreset -i` (binário da própria Microsoft) baixa e instala a Store na LTSC. **Não achei documentação da Microsoft tratando isso como suportado na LTSC** | Parcial: só importa se a GameSir Nexus for indispensável | Médio: não suportado; pode quebrar numa atualização; traz serviços de 2º plano | Sim (Remove-AppxPackage) | Aguardando medição | Store abre, a Nexus instala e reconhece o G7 HE; nº de processos antes e depois |
| **R4-08** Store por script de terceiros (ex.: "LTSC-Add-MicrosoftStore", no GitHub) | resultado de busca (comunidade) | n/d | Instala pacotes Appx redistribuídos por terceiros | n.a. | Alto: pacotes de origem fora da Microsoft (regra do projeto) | Sim | Rejeitada | n.a. |
| **R4-09** Xbox Game Bar / GameInput na LTSC | https://learn.microsoft.com/en-us/answers/questions/1359735/xbox-game-bar-does-not-work (Q&A, comunidade, via buscador); R1, item 4 | n/d | O Game Bar não vem na LTSC e "não está disponível" (resposta de fórum, não norma). Sobre GameInput no Win10, não achei fonte nesta rodada | Na base o Game Bar **já foi removido** (R1), então não há perda frente a ela. **Conflito:** o CLAUDE.md §4.1 manda preservar Game Bar/GameInput | Baixo para a carga (hipótese: o OBS grava e os emuladores leem o controle por XInput/SDL próprios) | n.a. | Aguardando medição | "Modo de Jogo" aparece em Configurações > Jogos; G7 HE e T4 reconhecidos no `joy.cpl`, no RPCS3 e no PCSX2 |
| **R4-10** HAGS e MPO como argumento Win10 × Win11 | `_auditoria\fase0\dxdiag.txt` (linhas 88–89 e 122–126) | 04/10/2026 (coleta) | Na base: "WDDM 3.1"; "Hardware Scheduling: DriverSupportState:AlwaysOff Enabled:False"; "MPO MaxPlanes: 1 / MPO Caps: Not Supported". No Win10 o teto é WDDM 2.7 (de memória) | Sim: nenhum dos dois age nesta Vega hoje, em nenhum SO | n.a. | n.a. | Rejeitada (critério sem efeito aqui) | Mesmas linhas do dxdiag na instalação nova |
| **R4-11** Otimizações para jogos em janela (só no Win11) | https://support.microsoft.com/en-us/topic/3f006843-2c7e-4ed0-9a5e-f9389e535952 (R1, item 13) | sem data (recurso do Win11 22H2) | DX10/DX11 em janela ou borderless passam do modelo blt para o flip, "reducing frame latency". Não existe no Win10 | Parcial: só jogos de PC em DX10/11 em janela ou borderless. Emuladores em Vulkan/D3D12 já usam flip | Médio: mais latência e captura pior nesses jogos no Win10 | n.a. | Aguardando medição | PresentMon no mesmo jogo DX11 borderless: PresentMode "Hardware: Independent Flip" × "Composed: Copy with GPU GDI"; 1% low |
| **R4-12** Driver AMD 26.5.2 "Polaris & Vega" no Win10 | https://www.amd.com/en/resources/support-articles/release-notes/RN-RAD-WIN-26-5-2-POLARIS-VEGA.html (via r.jina.ai) | 21/05/2026 | "Windows 11 version 21H2 and later" e "**Windows 10 64-bit version 1809 and later**". Cobre "Ryzen Processors with Radeon Graphics". Driver 23.19.25.01 (31.0.21925.1001). Nada sobre fim do suporte ao Win10 | Sim | Baixo hoje. Médio adiante: é um ramo de manutenção e o Win10 pode sair da lista | Sim | Candidata | Gerenciador de Dispositivos = 31.0.21925.1001; Vulkan visível no RPCS3/PCSX2; dxdiag sem erro |
| **R4-13** OBS Studio 32.x no Win10 | https://obsproject.com/download | lida em 05/10/2026 (32.2.2, "August 14th"; o ano não aparece, mas é 2026 pela sequência de versões) | Sistema: "**Windows 10 and 11**". Nenhuma build mínima publicada | Sim | Baixo | Sim | Candidata | Log do OBS em 20 min sem "skipped frames due to encoding lag" nem "rendering lag"; encoder AMF disponível |
| **R4-14** PCSX2 2.8 no Win10 LTSC 2021 | https://pcsx2.net/docs/setup/requirements/ | sem data | Mínimo: "**Windows 10 Version 21H2 LTSC / 22H2**". Níveis moderado e pesado: "Windows 11". CPU: SSE4.1 (mínimo) e AVX2 (moderado em diante). GPU: Vulkan 1.1/D3D11 (mínimo), Vulkan 1.3/D3D12 (moderado em diante) | Sim no mínimo: o requisito cita a LTSC 21H2 pelo nome. Para jogos pesados, a própria equipe indica Win11 | Médio: a recomendação oficial para carga pesada é o Win11 | Sim | Candidata (compatível) | Mesma cena: 1% low e rendering lag no OBS, Win10 × Win11 |
| **R4-15** RPCS3 no Win10 | https://rpcs3.net/quickstart (403/captcha, **não lido**); secundária: https://tech-insider.org/ca/rpcs3-setup-2026/ (via buscador) | "junho/2026" (secundária) | Mínimo: "Windows 10 ou 11", qualquer CPU x64, 8 GB, OpenGL 4.3/Vulkan 1.2. Recomendado: "Windows 10 22H2 / Windows 11 24H2", Zen 3 6c/12t, RX 6600, 16 GB em dual-channel (tudo de fonte secundária) | Provável: o 21H2 divide o núcleo com o 22H2 (de memória). A Vega 7 fica abaixo do recomendado em qualquer SO | Médio: a fonte oficial não foi lida | Sim | Aguardando medição | O RPCS3 lista a Vega em Vulkan; 1% low no God of War; log sem aviso de SO |
| **R4-16** Shotcut 26.x no Win10 | https://shotcut.org/FAQ/ (via buscador; não lido direto) | n/d | "64-bit Windows 10 (build 1809) - 11" | Sim | Baixo | Sim | Candidata | Abre e exporta 10 min com AMF sem erro |
| **R4-17** Steam no Win10 | https://steamcommunity.com/discussions/forum/0/597412189643689793/ (secundária: reproduz o aviso da Valve; via buscador) | aviso de 2025 | O suporte ao Windows de 32 bits acabou em 01/01/2026. "Windows 10 64-bit will continue to be supported". Não achei data para o fim do Win10 de 64 bits | Sim | Baixo (pode mudar sem aviso longo) | Sim | Candidata | A Steam atualiza, abre e inicia os jogos, com o overlay desligado |
| **R4-18** GameSir Nexus (G7 HE) | sem fonte oficial nesta rodada (pelo CLAUDE.md, o app é da Microsoft Store) | n/d | Sem Store, a LTSC não tem caminho oficial para o app. Com cabo, o G7 HE deve funcionar como controle Xbox pelo driver do próprio Windows (não verificado na LTSC). Sem a Nexus, perdem-se perfis e firmware | Sim | Médio: perde perfis e firmware do G7 HE | n.a. | Aguardando medição | G7 HE aparece no `joy.cpl` e nos emuladores; Nexus instalada (só se o R4-07 funcionar) |
| **R4-19** Demais softwares: Process Lasso, ParkControl, ISLC, EaseUS, AntiMicroX, JBL QuantumENGINE, Edge/WebView2, chipset AMD, Wi-Fi AX210 | **não verificados nesta rodada** (cota de buscas) | n/d | São Win32 e costumam suportar Win10 (de memória). Edge: o overview do R4-06 diz que a LTSC não traz o Edge, mas há relatos de que a LTSC 2021 já vem com o Edge Chromium; de todo modo existe instalador oficial. AX210: a banda de 6 GHz (Wi-Fi 6E) só funciona no Win11 (Intel, de memória) | Sim | Médio até conferir | Sim | Aguardando medição | Cada um instala e abre; o Edge loga no YouTube e na Sala do Futuro; `edge://settings/help` atualiza; LatencyMon sem driver novo no topo |
| **R4-20** Windows To Go como caminho **oficial** | https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/deployment/windows-to-go/windows-to-go-overview | ms.date 28/10/2022 (arquivada; atualizada em 25/01/2024) | "**Windows To Go is removed in Windows 10, version 2004 and later**". Só para Enterprise/Education. "Using a USB drive that has not been certified is not supported". Hubs externos: "Not supported". A FAQ cita ativação por volume e direito de uso via Software Assurance | Não: a LTSC 2021 (21H2) é posterior ao 2004, e a gaveta não é certificada | Alto: sem suporte da Microsoft | n.a. | Rejeitada (não existe caminho oficial) | n.a. |
| **R4-21** Comportamento do modo portátil (WTG) diante da carga | https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/deployment/windows-to-go/windows-to-go-frequently-asked-questions | ms.date 28/10/2022 | Discos internos ficam **offline** (SAN Policy 4). **Hibernação desligada**; a GPO "Allow hibernate (S4) when started from a Windows To Go workspace" fica em Windows Components\Portable Operating System. WinRE, reset e upgrade não suportados (refazer a imagem). Tirar o disco: o PC **congela e desliga em 60 s**. "Many computers don't support booting from a device connected to a USB 3 PCI add-on card or external USB hubs". Montar disco interno com Windows hibernado = perda do estado de hibernação e de dados não salvos. A propriedade `PortableOperatingSystem` identifica o modo | Sim: os HDDs de gravação ficam offline por padrão, e o Win11 do NVMe precisa estar sem Inicialização Rápida antes de montar seus volumes. "Store desligada por padrão no WTG" é lembrança da doc do Win8.1, **não confirmada** | Alto: perda de dados ao montar volume hibernado; corrupção se o cabo soltar | Sim (pôr disco online ou offline) | Aguardando medição | `(Get-CimInstance Win32_OperatingSystem).PortableOperatingSystem`; `powercfg /a` no Win11 interno sem hibernação; HDDs online só depois disso |
| **R4-22** Rufus no modo "Windows To Go", com a ISO oficial | https://github.com/pbatard/rufus/wiki/FAQ | editada em 17/07/2026 | O WTG exige mídia com boa escrita **aleatória**: "If your Windows To Go creation process takes more than 20 minutes, then it means that the media you are trying to use is ill-suited to actually run Windows". O Rufus é aberto (GPLv3, de memória) e aplica a imagem oficial sem modificá-la | Sim: SSD SATA em gaveta UAS é a mídia adequada; pendrive não é | **Alto: formata o disco alvo inteiro** e recria as partições fora do EaseUS (no §12, o EaseUS é o dono das partições; aqui é passo manual do dono, não script) | Não (só com imagem de backup) | Aguardando medição | Criação em menos de 20 min; CrystalDiskMark 4K Q1T1 no SSD USB; tempo de boot |
| **R4-23** WinToUSB, EaseUS OS2Go e similares | não lidos (ferramentas fechadas de terceiros) | n/d | Fazem o mesmo trabalho, sem nenhuma garantia oficial a mais | n.a. | Médio: ferramenta fechada no caminho de boot | n.a. | Rejeitada (o Rufus, aberto, já cobre) | n.a. |
| **R4-24** Gaveta atual (JMS578 com UAS) e escolha da porta USB | consulta local: `Get-PhysicalDisk`, `Get-PnpDevice`, `DEVPKEY_Device_Parent` | 05/10/2026 | UAS ativo (UASPStor), direto no root hub do controlador 1022:43EE (chipset). MediaType "Unspecified". Nenhuma fonte oficial diz se a porta da CPU ou a do chipset dá menos latência | Sim | Médio: o "Otimizar Unidades" pode tratar o SSD como HDD; TRIM pela ponte não confirmado; DPC do xHCI desconhecido | Sim (trocar de porta) | Aguardando medição | `dfrgui` mostra "Unidade de estado sólido" e faz retrim; LatencyMon (usbxhci.sys, storport.sys) com o disco na porta da CPU × na do chipset, com o OBS gravando |
| **R4-25** Imagem de backup do SSD USB antes de qualquer teste | consulta local: `Get-Partition`, `Get-Volume`, versão de `E:\Windows\System32\ntoskrnl.exe` | 05/10/2026 | O SSD USB tem ~769 GB usados, um Windows 10.0.26100.8328, jogos e dados pessoais. Se for clone do NVMe, pode haver colisão de assinatura/GUID de disco, e o boot pode apontar para o disco errado (de memória) | Sim | Alto: perda total do SSD USB | Não, sem a imagem | Candidata (primeiro passo de B, C ou D) | Imagem completa feita e verificada no EaseUS; lista de pastas conferida |
| **R4-26** Boot UEFI por USB na TUF B550M-PLUS (BIOS 3621) | FAQ do WTG ("Computers certified for Windows 7 and later are required to have support for USB boot"); manual da ASUS **não lido** | 28/10/2022 | Placas certificadas dão boot por USB. Na ASUS, o menu de boot fica no F8 (de memória). Disco GPT: usar UEFI sem CSM | Provável | Baixo | Sim | Aguardando medição | O SSD aparece como "UEFI: …" no menu F8 e dá boot numa porta traseira direta, sem hub |
| **R4-27** Secure Boot com mídia antiga (certificados de 2011 → 2023) | **não relido** (KB5025885 da Microsoft e aviso de expiração dos certificados de 2011 em 2026, de memória) | n/d | Se o firmware já tiver revogado o certificado antigo, uma ISO antiga da LTSC 2021 pode não dar boot com o Secure Boot ligado | Incerto | Médio | Sim | Aguardando medição | A mídia dá boot com Secure Boot ligado; `Confirm-SecureBootUEFI` = True na instalação nova |
| **R4-28** Desempenho Win10 × Win11 (TechSpot) | https://www.techspot.com/article/3081-windows-11-vs-windows-10-gaming/ (lido na R1) | 27/01/2026 | Em 14 jogos, Win11 25H2 ficou ~4% (1080p) e ~5% (1440p/4K) à frente do Win10 22H2, com VBS e afins desligados, num 9800X3D + RTX 5090 | Não se transfere (outra CPU, GPU dedicada). Mas o 21H2 e o 22H2 dividem o núcleo, então não há base para esperar ganho do Win10 | n.a. | n.a. | Aguardando medição | Bateria A × B × C (seção 2) na própria máquina |
| **R4-29** Evidência específica de LTSC | https://www.ixbt.com/live/comments/3893598 (só trecho via buscador); fórum TechPowerUp (relatos) | n/d | **Não achei nenhum teste com método publicado comparando LTSC 2021 com Win11 24H2/25H2.** iXBT (blog): Win11 Pro × Win11 LTSC "praticamente iguais" no CS2. Fóruns: relatos de 1% low melhor no Win10, sem método | Não | n.a. | n.a. | Rejeitada (como evidência) | n.a. |
| **R4-30** "IoT/Embedded é mais leve ou mais rápido" | overview LTSC; ciclo de vida (R4-01/02) | 14/07/2026 | A diferença documentada entre Enterprise LTSC e IoT Enterprise LTSC é **ciclo de vida e licença**. Nenhuma fonte mostra diferença de desempenho. A marca "Embedded" acabou; o sucessor é o IoT Enterprise (de memória) | n.a. | n.a. | n.a. | Rejeitada (ganho por "ser IoT") | n.a. |
| **R4-31** "União" não oficial | CLAUDE.md §3; `_auditoria\ESTADO.md` (mídia NTLite); Q&A (avaliação não converte) | — | Imagens modificadas (AtomOS, ReviOS, Tiny10, Ghost Spectre, "LTSC com Store"), imagem enxugada no NTLite (**inclusive a mídia 22H2 que já está em `Windows 10 Embeeded\Windows 10 Embeeded\`**), ativadores KMS/HWID, "conversão" de avaliação por hack, troca de arquivos entre builds | n.a. | Alto: integridade, licença e servicing quebrado | Não | Rejeitada | n.a. |
| **R4-32** "União" oficial possível | overview LTSC; páginas da AMD, do OBS e do PCSX2 (acima); redistribuíveis da Microsoft (não relidos) | — | ISO oficial + licença legítima + só componentes oficiais, por instalador da Microsoft: VC++, DirectX End-User Runtime de jun/2010 (jogos antigos com D3DX9), .NET 3.5 pelos Recursos do Windows, WebView2 Evergreen e Edge. Por cima, só os módulos reversíveis do projeto, revisados para Win10 | Sim | Baixo | Sim | Candidata | `sfc /verifyonly` e `DISM /Online /Cleanup-Image /ScanHealth` sem erro; apps da carga funcionando |
| **R4-33** Custo do USB isolado (mesmo SO, NVMe × USB) | FAQ do WTG ("there should be no perceivable difference" com USB 3.0 **e** drive certificado) | 28/10/2022 | A Microsoft só prometia isso com drive certificado; drive não certificado "is not supported" | Parcial: a gaveta não é certificada | Médio | Sim | Aguardando medição | Opção A × C: log do OBS, 1% low, LatencyMon e tempo de carga do jogo |
| **R4-34** Levar o SSD a **outros PCs** com a mesma licença | FAQ do WTG ("Windows To Go requires volume activation"; uso via Software Assurance) | 28/10/2022 | No modelo oficial, rodar o mesmo Windows em vários PCs dependia de ativação por volume + SA. Licença OEM/IoT é por dispositivo, então outro PC exige outra licença (inferência; termos não relidos) | n.a. | Médio (licença) | n.a. | Rejeitada (sem base de licença) | n.a. |

### 2. Opções para a decisão do dono (Classe B)

#### Respostas curtas às 6 perguntas

1. **Qual Windows 10 serve:**
   - **IoT Enterprise LTSC 2021:** é o único com correções além de 2027 (até 13/01/2032).
   - **Enterprise LTSC 2021:** para de receber correções em 12/01/2027.
   - **LTSC 2019 (1809):** fica abaixo do mínimo do PCSX2.
   - **22H2:** acabou em 14/10/2025. O ESU de consumidor vai até 12/10/2027, mas exige conta Microsoft.
   - **Licença e mídia:**
     - Enterprise LTSC: por VL.
     - IoT LTSC: por distribuidor OEM autorizado, ou upgrade por VL (segundo o Q&A).
     - Nos dois casos a ISO não é de download público.
   - **Avaliação:** 90 dias, sem conversão. **Não confirmei** se a avaliação da LTSC 2021 ainda está no Evaluation Center.
2. **O que tem e o que falta:**
   - **Fora da LTSC:** Store e apps in-box (doc oficial). O Game Bar também não vem (Q&A).
   - **Edge:** conflito. A doc genérica diz que não vem; relatos dizem que a LTSC 2021 já traz o Chromium. Existe instalador oficial; conferir na instalação.
   - **DX12 e WDDM:**
     - A Vega 7 é feature level 12_1, então DX12 Ultimate não se aplica.
     - WDDM: 2.7 no Win10 (de memória) × 3.1 hoje.
     - HAGS: o driver da Vega não oferece ("AlwaysOff"), em nenhum SO.
   - **Só no Win11:** otimizações para jogos em janela e Auto HDR. O Auto HDR é irrelevante sem monitor HDR (de memória).
   - **DirectStorage:** a carga não usa.
   - **Store e Game Bar por caminho oficial:** não achei. O `wsreset -i` é relato de comunidade.
3. **Requisitos publicados:**
   - AMD 26.5.2: Win10 64-bit 1809+.
   - OBS: "Windows 10 and 11".
   - PCSX2: mínimo "Windows 10 Version 21H2 LTSC / 22H2"; Win11 nos níveis moderado e pesado.
   - RPCS3: "Windows 10 ou 11", por fonte secundária (o site oficial bloqueou a leitura).
   - Shotcut: "64-bit Windows 10 (build 1809) - 11" (via buscador).
   - Steam: Windows 10 de 64 bits continua suportado; o de 32 bits acabou em 01/01/2026.
   - GameSir Nexus: depende da Store; requisito não verificado.
4. **Desempenho:**
   - Só há o TechSpot: Win11 25H2 de 4 a 5% à frente do Win10 22H2, em hardware de outra classe.
   - Não existe teste de LTSC com método.
   - **Não há evidência de que a LTSC 2021 meça melhor que a base.** Só a medição local decide.
5. **USB:**
   - O Windows To Go foi removido no 2004; para a LTSC 2021 não há caminho oficial.
   - O Rufus, que é aberto, cria o modo WTG a partir da ISO oficial. Exige mídia com boa escrita aleatória.
   - **No modo portátil:**
     - discos internos ficam offline;
     - hibernação desligada (uma GPO religa);
     - não há WinRE nem reset;
     - tirar o disco congela o PC e ele desliga em 60 s;
     - o BitLocker usa senha em vez do TPM.
   - **Store desligada no WTG:** não confirmado.
   - **Gaveta atual:** já usa UAS (JMS578) e está no USB do chipset.
   - **Boot UEFI pela ASUS:** provável; testar no F8.
   - **Medir:** DPC do xHCI, TRIM e porta da CPU × porta do chipset.
6. **"União do melhor":**
   - **Oficial:** ISO oficial + licença legítima + só redistribuíveis e instaladores da Microsoft + os módulos reversíveis do projeto (R4-32).
   - **Folclore ou não oficial:**
     - "IoT é mais rápido";
     - imagens modificadas, inclusive a mídia NTLite que já está na pasta;
     - ativadores;
     - Store por pacote de terceiros;
     - mistura de arquivos entre builds (R4-30, R4-31, R4-08).

#### Opção A: ficar no Windows 11 Enterprise 25H2 atual (NVMe), otimizado

- **Prós:**
  - Já está enxuto (módulos 01–15) e é a base medida.
  - Tem o que só o Win11 oferece: otimizações para jogos em janela, Xbox mode e Store (para a Nexus).
  - A 25H2 Enterprise tem suporte até 10/10/2028 (R1).
  - NVMe é o caminho de disco mais curto.
  - Todos os apps declaram suporte ao Win11, e o PCSX2 o recomenda para jogos pesados.
- **Contras:**
  - Não é portátil.
  - Tem mais componentes de fábrica, já tratados pelos módulos.
  - A Microsoft vai ligar o Memory Integrity por atualização a partir de out/2026 (R1, item 9), o que exige vigilância.
- **Licença:** a atual, sem mudança.
- **Riscos:** baixos.
- **Passo a passo:** nada novo. Seguir as próximas fases da auditoria e usar A como linha de base de todas as medições.

#### Opção B: Windows 10 IoT Enterprise LTSC 2021 em SSD SATA via USB (Rufus, modo WTG)

- **Prós:**
  - Menos apps de fábrica.
  - Não recebe atualização de recursos. Isso casa com o WTG (que não aceita upgrade) e com a política 9.1.
  - Correções até 13/01/2032.
  - Driver AMD, OBS, PCSX2 (o mínimo cita "21H2 LTSC"), Shotcut e Steam declaram suporte.
- **Contras:**
  - Nenhum dado com método mostra ganho (R4-28, R4-29).
  - Perde as otimizações para jogos em janela e o WDDM 3.x.
  - O PCSX2 recomenda Win11 para jogos pesados.
  - Store, Game Bar e Nexus ficam sem caminho oficial.
  - O WTG está sem suporte desde o 2004.
  - Discos internos ficam offline, e o PC congela por 60 s se o cabo soltar.
  - O disco passa pelo xHCI (DPC a medir) e o TRIM pela ponte não está confirmado.
  - A Microsoft avisa que ferramentas externas podem abandonar a LTSC antes do fim do suporte.
  - Os módulos do projeto foram escritos para o Win11 e precisam de revisão.
  - Conflita com o §4.1 (Game Bar/GameInput).
- **Licença:**
  - Só por distribuidor OEM autorizado ou VL, e a ISO não é pública. Para pessoa física, o caminho é incerto: consultar um distribuidor autorizado.
  - A avaliação de 90 dias, se ainda existir, serve **só para medir** e não converte.
- **Riscos:**
  - licença;
  - perda dos dados do SSD USB (R4-25);
  - boot com Secure Boot e mídia antiga (R4-27);
  - fim do suporte do driver Vega ao Win10 a qualquer momento.
- **Passo a passo manual (alto nível, sem comando destrutivo):**
  1. Fazer imagem completa e verificada do SSD USB no EaseUS (R4-25).
  2. Resolver a licença antes de investir tempo: cotação com distribuidor autorizado, ou avaliação usada só para medir.
  3. Baixar a ISO oficial pelo canal da licença e conferir o hash publicado.
  4. Durante a criação, desligar fisicamente o NVMe, ou conferir três vezes o disco alvo no Rufus ("JMicron Generic", 954 GB). Criar no modo Windows To Go, com GPT/UEFI.
  5. Na BIOS: UEFI sem CSM, menu no F8, porta traseira direta, sem hub. Testar porta da CPU × porta do chipset.
  6. Instalar só pacotes oficiais: driver AMD 26.5.2 Polaris & Vega, chipset, OBS, PCSX2, RPCS3, Steam, Shotcut, VC++ e DirectX de jun/2010.
  7. Aplicar os módulos reversíveis revisados para Win10, um por vez, com DryRun.
  8. Rodar a bateria (OBS 20 min, CapFrameX, LatencyMon, CrystalDiskMark) contra A e C, e decidir pelo §1.2.

#### Opção C: Windows 11 25H2 em SSD SATA via USB

- **Prós:**
  - Isola o custo do USB, já que o SO é o mesmo da base.
  - Reaproveita os módulos já escritos e as decisões já tomadas.
  - Mantém as otimizações para jogos em janela e o WDDM 3.1.
  - A licença já é conhecida.
  - **O SSD USB já tem um Windows 26100.8328**, que talvez dê boot sem recriar nada (depois do backup).
- **Contras:**
  - O WTG está sem suporte oficial, como em B.
  - Discos internos offline, hibernação desligada e congelamento de 60 s.
  - Mais componentes que a LTSC.
  - Se a cópia existente não foi preparada para USB, pode não dar boot (de memória: INACCESSIBLE_BOOT_DEVICE).
  - Se for clone do NVMe, há risco de colisão de assinatura de disco.
- **Licença:** conferir se a licença atual cobre uma segunda instalação no mesmo PC. Outro PC exige outra licença (R4-34).
- **Riscos:**
  - perda de dados do SSD USB sem backup;
  - boot no disco errado se for clone (por isso, testar com o NVMe desligado).
- **Passo a passo:**
  1. Fazer o backup de imagem (R4-25).
  2. Teste não destrutivo: com o NVMe desligado fisicamente, escolher "UEFI: JMicron…" no F8 e ver se a cópia existente dá boot. Se não der, o NVMe continua intacto.
  3. Se não der boot, ou se o dono quiser uma cópia limpa: Rufus no modo WTG com a ISO oficial do Win11 25H2 e, depois, os módulos do projeto.
  4. Medir A × C. A diferença é o custo do USB.

#### Opção D: Windows 11 IoT Enterprise LTSC 2024 no SSD USB (fora da pergunta literal)

- **Prós:**
  - "LTSC" sem perder o que é do Win11.
  - Núcleo 24H2, próximo da 25H2 da base.
  - Suporte longo (IoT até 2034, de memória).
  - Tem avaliação oficial para medir antes de pagar (Q&A).
- **Contras:**
  - Mesma questão da licença IoT; para máquina existente há licença de upgrade por VL (Q&A).
  - Sem Store.
  - WTG sem suporte.
- **Passo a passo:** igual ao de B, usando a ISO de avaliação só para medir e decidindo depois.

#### Ordem de medição sugerida (para a decisão vir de dado)

1. **A** (base, NVMe).
2. **C** (mesmo SO, no USB): mede só o custo do USB.
3. **B** ou **D** (no USB): B − C ou D − C dá o efeito do SO.

Só vale comprar licença IoT se B ou D vencerem C nas métricas 1 a 4 do §1.2. Mesmo assim, o alvo principal continua sendo o NVMe (§12.9).

**Leitura técnica (não é a decisão):** com os dados de hoje, o caminho mais defensável é **A como sistema principal + C como cópia portátil**. B só se a medição mostrar ganho real e houver licença IoT legítima. As datas tornam becos sem saída a Enterprise LTSC 2021 e o 22H2 com ESU.

#### Lacunas desta rodada (não verificado, para não virar fato)

- Se a avaliação da LTSC 2021 ainda existe.
- Datas de suporte da LTSC 2019 e da Win11 LTSC 2024.
- Se o Edge vem na LTSC 2021.
- Store desligada por padrão no WTG.
- GameInput no Win10.
- Requisito da Nexus na Store.
- Requisitos de Process Lasso, ParkControl, ISLC, EaseUS, AntiMicroX e JBL.
- RPCS3 pela fonte oficial.
- Tecla F8 da ASUS.
- Identificação dos IDs PCI 1022:43EE e 1022:1639.
- Situação do Secure Boot em 2026.
- Licença para mais de uma instalação no mesmo PC.

### 3. Fontes

Acesso de todas em **05/10/2026**, salvo indicação.

1. Microsoft Learn, *Windows Enterprise LTSC overview*: https://learn.microsoft.com/en-us/windows/whats-new/ltsc/overview. ms.date 14/07/2026 (atualizada em 21/07/2026).
2. Microsoft Lifecycle, *Windows 10 Enterprise LTSC 2021*: https://learn.microsoft.com/en-us/lifecycle/products/windows-10-enterprise-ltsc-2021. Página vigente, sem data; lida por trecho do buscador.
3. Microsoft Q&A, *Windows 10 IoT Enterprise LTSC 2021 support lifecycle*: https://learn.microsoft.com/en-us/answers/questions/5784538/windows-10-iot-enterprise-ltsc-2021-support-lifecy. Fórum; via buscador.
4. Microsoft Q&A, *Windows 10 LTSC 2019/2021 end of life*: https://learn.microsoft.com/en-us/answers/questions/5618914/windows-10-ltsc-2019-2021-end-of-life. Fórum; via buscador.
5. Microsoft Q&A, *Windows 10 IoT Enterprise LTSC 2021*: https://learn.microsoft.com/en-us/answers/questions/5666998/windows-10-iot-enterprise-ltsc-2021. Fórum; via buscador.
6. Microsoft Q&A, *purchasing licenses for windows 11 iot enterprise ltsc 2024*: https://learn.microsoft.com/en-us/answers/questions/5881072/purchasing-licenses-for-windows-11-iot-enterprise. Fórum; via buscador.
7. Microsoft Q&A, *Windows 11 IoT Enterprise LTSC 2024 Evaluation cannot be converted…*: https://learn.microsoft.com/en-us/answers/questions/5958935/windows-11-iot-enterprise-ltsc-2024-evaluation-can. Fórum; via buscador.
8. Microsoft Q&A, *xbox game bar does not work*: https://learn.microsoft.com/en-us/answers/questions/1359735/xbox-game-bar-does-not-work. Fórum; via buscador.
9. Microsoft Learn (arquivo), *Windows To Go feature overview*: https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/deployment/windows-to-go/windows-to-go-overview. ms.date 28/10/2022; atualizada em 25/01/2024.
10. Microsoft Learn (arquivo), *Windows To Go frequently asked questions*: https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/deployment/windows-to-go/windows-to-go-frequently-asked-questions. ms.date 28/10/2022; atualizada em 26/01/2024.
11. Rufus wiki, *FAQ*: https://github.com/pbatard/rufus/wiki/FAQ. Editada em 17/07/2026.
12. AMD, *Adrenalin Edition 26.5.2 for Polaris & Vega – Release Notes*: https://www.amd.com/en/resources/support-articles/release-notes/RN-RAD-WIN-26-5-2-POLARIS-VEGA.html. Publicada em 21/05/2026; lida via r.jina.ai.
13. OBS Project, *Download*: https://obsproject.com/download. Página vigente (32.2.2, "August 14th").
14. PCSX2, *System Requirements*: https://pcsx2.net/docs/setup/requirements/. Sem data.
15. RPCS3, *Quickstart*: https://rpcs3.net/quickstart. **Não lida** (403 e captcha). Secundária: https://tech-insider.org/ca/rpcs3-setup-2026/ ("junho/2026", via buscador).
16. Shotcut, *FAQ*: https://shotcut.org/FAQ/. Sem data; via buscador.
17. Steam Community, *Steam is dropping 32-bit Windows in 2026*: https://steamcommunity.com/discussions/forum/0/597412189643689793/. 2025; secundária, via buscador.
18. Help Net Security, *Microsoft gives Windows 10 users an unexpected extra year of free security updates*: https://www.helpnetsecurity.com/2026/06/26/microsoft-windows-10-free-security-updates-esu-program/. Publicada em 26/06/2026.
19. TechSpot, *Windows 11 25H2 vs Windows 10: Which is Faster for Gaming?*: https://www.techspot.com/article/3081-windows-11-vs-windows-10-gaming/. Publicada em 27/01/2026; lida na R1 (04/10/2026).
20. Microsoft Support, *Optimizations for windowed games*: https://support.microsoft.com/en-us/topic/3f006843-2c7e-4ed0-9a5e-f9389e535952. Sem data; lida na R1.
21. iXBT, *Сравнение Windows 11 Pro и Windows 11 LTSC*: https://www.ixbt.com/live/comments/3893598. Sem data; só o trecho do buscador.
22. Landian, guia da Store no Win11 LTSC 2024: https://landian.news/article/3799.html. **Não lida.**
23. Locais:
    - `_auditoria\fase0\dxdiag.txt` (coleta de 04/10/2026);
    - `_auditoria\ESTADO.md`, sobre a mídia NTLite;
    - `CLAUDE.md` (§3, §4.1, §12, §12.9, §13.3);
    - R1 e R2 desta fase;
    - consultas somente leitura de 05/10/2026: `Get-PhysicalDisk`, `Get-PnpDevice`, `Get-PnpDeviceProperty`, `Get-Disk`, `Get-Partition`, `Get-Volume` e versão de `E:\Windows\System32\ntoskrnl.exe`.


