# Fase 2 — fechar o que ficou pela metade e limpeza provada

> Formato pedido no `docs\PLANO-AUDITORIA.md` (Fase 2): para cada candidato, nome, dono, quem depende, o que quebra
> se sair, reversibilidade, classe (A aplica sozinho / B decisão do Rafael / C proibido) e a prova. Preparado em
> 05/10/2026 (~15h) com o sistema conferido de novo; **nada aplicado** — a aplicação vem depois da medição "antes"
> oficial (pós-reinício), um lote por vez, com ponto de restauração verificado e prova de reversão (regras 7 e 8).

## 1. Itens que a Fase 0 deixou pela metade

| Item | Situação | O que fica |
|---|---|---|
| Mudanças órfãs | **0** (Fase 0) | nada |
| Tarefa `UpdateOrchestrator\Schedule Work` religada pelo Windows | o Windows reescreve o arquivo da tarefa; travar exigiria ACL em `System32` (Classe C) | Fase 4: provar, depois do reinício, que nada é baixado nem instalado sozinho e decidir se o 05 deixa de mirar essa tarefa |
| Tamper Protection | **ligado pelo Rafael em 05/10** | — |
| Tarefa MMPC do Defender | **conferida: OK** | — |
| Exclusões do Defender (B-16) | decisão B | Fase 4 |
| `C:\WRB` (B-11) | **movido em 05/10** | — |

## 2. Varredura: candidatos com prova

| Área | Candidato | Dono | Quem depende / o que quebra | Reversível? | Classe | Prova (05/10/2026) | Decisão |
|---|---|---|---|---|---|---|---|
| Recursos opcionais | **Hyper-V completo** (`Microsoft-Hyper-V-All` e filhos) | Windows | Máquinas virtuais (nenhuma). VBS/HVCI já desligados pela 10.5 | Sim, local (sem `-Remove`) | A | `hypervisorlaunchtype Off`; 0 VMs no WMI; 0 VHD/VHDX; WSL, plataforma de VM e Sandbox desligados; só arquivos de configuração do próprio Hyper-V | **L03** (`17_Recursos`) |
| Recursos opcionais | `WorkFolders-Client` | Windows | Pastas de Trabalho corporativas (sem servidor) | Sim, local | A | nenhum servidor configurado | **L03** |
| Recursos opcionais | `SmbDirect` | Windows | SMB sobre RDMA (sem placa RDMA) | Sim, local | A | a única rede é o Wi-Fi Intel AX210 | **L03** |
| Recursos opcionais | `MSRDC-Infrastructure` | Windows | API de compressão diferencial (dependentes incertos) | Sim | — | — | **Fica** (conservador) |
| Recursos opcionais | `WCF-Services45`, `WCF-TCP-PortSharing45` | .NET | Aplicativos .NET que usam WCF | Sim | — | .NET Runtime está na lista 4.1 | **Fica** |
| Recursos opcionais | NetFx3, DirectPlay, LegacyComponents, MediaPlayback, Search | jogos antigos / Windows | jogos antigos, mídia, busca | — | — | — | **Fica** |
| Repositório de drivers | **4 pacotes NVIDIA**: `oem6` (vídeo, 319,8 MB), `oem7`/`oem20` (3D Vision USB), `oem8` (áudio HD) | — | nenhum dispositivo | Sim (cópia exportada e conferida no E:) | A | nenhuma instância de driver (presente ou desconectada) aponta para eles; não existe GPU NVIDIA | **L04** (`18_DriverStore`) |
| Repositório de drivers | `oem14` (Samsung `sm733nw.inf`) | — | **monitor SyncMaster 733NW em uso** | — | — | dispositivo presente com esse INF | **Fica** (a Fase 0 errou ao chamá-lo de sobra) |
| Firewall | **51 regras de permissão** ligadas para programas que não existem no C: (48 `python.exe` de cópias apagadas do ARENA, 3 `msedgewebview2.exe` de versões antigas) | — | nenhum programa existente | Sim (só desativa) | A | caminho do programa não existe | **L05** (`19_Firewall`) |
| Firewall | 12 regras internas do Windows (Media Center, P2P) com programa inexistente | Windows | — | — | — | já estão desligadas | **Fica** |
| Capabilities | MathRecognizer, `Microsoft.Wallpapers.Extended`, `OneCoreUAP.OneSync` | Windows | painel de entrada matemática, papéis de parede extras, sincronização de e-mail/calendário | Só baixando do Windows Update | A (adiada) | sem uso visto | **Adiada**: ganho ~0,1 GB e a volta depende do Windows Update, travado de propósito (B-21) |
| Capabilities | 23 drivers de Wi-Fi/Ethernet de outros fabricantes | Windows | **o Windows portátil (B-18) em outros PCs** | Só pelo Windows Update | — | — | **Fica** (portabilidade, seção 12.9) |
| Capabilities | Idioma pt-BR (manuscrito, OCR, fala, voz) | Windows | recursos do idioma em uso | — | — | idioma do sistema | **Fica** (11.1 só manda tirar idiomas não usados) |
| Capabilities | `VBSCRIPT` | Windows | instaladores e jogos antigos que usam .vbs | — | — | — | **Fica** (conservador) |
| Capabilities | `Microsoft.Windows.Sense.Client` | Defender for Endpoint | componente de segurança | — | B | — | decisão B (Fase 4, com C-15) |
| Capabilities | `Windows.Kernel.LA57` | kernel | — | — | **C** | seção 3: nada de amputar kernel | **Proibido** |
| Appx | Paint | — | — | só pela Store | B (B-04) | — | decisão B |
| Appx | Python 3.13 da Store | — | o comando `python3` aponta para ele; trabalho do ARENA | pela Store | B (B-22) | também há Python 3.14 em `C:\Python314` | decisão B |
| Appx | Xbox Game Bar **ausente** | 4.1 | Modo de Jogo / Game Bar | — | B (B-03) | — | decisão B (reinstalar) |
| Serviços | Hyper-V (vmms, vmcompute, HNS, nvagent) | Windows | — | — | — | o 02 já pôs o vmms em Manual; saem de vez com o L03 | via **L03** |
| Serviços | demais candidatos | módulo 02 | — | — | — | — | **Fase 4** (dono: módulo 02) |
| Tarefas agendadas | 28 de privacidade/telemetria ainda ligadas; 37 listadas pelo 03 | O&O / módulo 13 | — | — | — | — | **Fase 3** (camada de privacidade, C-14) |
| Inicialização | Wise Memory Optimizer, gravador da AMD (StartDVR) | a própria ferramenta (seção 12) | — | — | — | — | roteiro, itens 8 e 11 |
| Inicialização | JBL QuantumENGINE | ferramenta do Rafael | headset | — | — | maior consumo em repouso | **Fase 4** (teste com e sem, 12.6) |
| Inicialização | X-Mouse Button Control | ferramenta do Rafael | — | — | — | — | **Fica** |
| Dispositivos fantasmas | USB e monitores antigos | USBDeview (USB) | — | — | — | ganho nulo | **Fica** |
| Restos de instalação | `Windows.old`, `$WINDOWS.~BT`, cache de download e de entrega | módulo 09 | — | — | — | não existem / vazios | nada a fazer |
| Restos de instalação | Temp do usuário ("33 GB") | — | — | — | — | arquivo esparso do RPCS3: ocupa ~0; real ~0,6 GB | nada a fazer |
| Restos de instalação | `C:\Windows\LiveKernelReports` (3,26 GB, 26/09) | Windows | diagnóstico de travamento | não | B (B-20) | — | decisão B |
| Políticas | 24 do Brave (não instalado) | — | nada | Sim | A (sem efeito) | navegador ausente | **Fase 3** (limpeza do Registro) |
| Políticas | `DisableWindowsUpdateAccess=1` | módulo 05 / Rafael | tela do Windows Update | Sim | B (B-21) | anterior ao projeto, mantida de propósito em 04/10 | decisão B |
| Edge | "básico" da Fase 2 (sem inicialização antecipada, segundo plano, barra lateral, compras, recompensas, relatórios) | O&O (privacidade) | — | — | — | políticas já presentes | **Cumprido**; `SyncDisabled` vai para a Fase 3 |
| Associações | Visualizador de Fotos clássico | módulo 08/15 | — | — | — | `PhotoViewer.dll` presente; ver `_auditoria\fase0\inventario\associacoes.json` | conferir na Fase 5 |

## 3. Lotes prontos (aplicar depois da medição "antes")

| Lote | Módulo | O que faz | Ponto de restauração | Simulação (05/10 ~15:18) |
|---|---|---|---|---|
| **L03** | `17_Recursos.ps1` / `RB_17_Recursos.ps1` | desliga Hyper-V, Pastas de Trabalho e SMB Direct (sem `-Remove`); **pede reinício** | `AUDITORIA-L03` | prova de não uso OK; 4 ações planejadas; 0 erros |
| **L04** | `18_DriverStore.ps1` / `RB_18_DriverStore.ps1` | exporta para `E:\_arquivo_WinOptimizador\drivers\<data>\`, confere SHA-256 e tira os 4 pacotes NVIDIA | `AUDITORIA-L04` | 79 INFs em uso lidos; 4 pacotes sem dispositivo (~326 MB); 13 ações; 0 erros |
| **L05** | `19_Firewall.ps1` / `RB_19_Firewall.ps1` | desativa 51 regras de permissão de programas inexistentes (exporta o ramo de regras antes) | `AUDITORIA-L05` | 51 candidatas; 53 ações; 0 erros |

Ordem: L03 → reinício → medição → L04 → L05 → medição. Cada lote: DryRun → `-Apply` → `RB_ -Apply` → conferir →
`-Apply` de novo → DryRun ("já no alvo"). Revisão independente: `_auditoria\trabalho\revisao_L03_L05.md`.

## 4. Execução (07/10/2026)

- **L05 aplicado** (53 regras; eram 51 em 05/10 — 2 novas cópias temporárias do ARENA): ida, volta (53 religadas), ida, idempotente; diff dos `.reg` só no campo `Active`.
- **L04 aplicado**: `-Somente oem8.inf` ida e volta (catálogo SHA-1 reimporta sem erro); depois os 4 pacotes (326 MB): ida, volta (mesmas 4 pastas do repositório), ida, idempotente.
- **L03 pendente**: protocolo com reinícios; depois do LatencyMon e da gravação de referência do OBS.
