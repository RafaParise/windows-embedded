# Inventário de ferramentas novas (regra 11 da auditoria)

> Regra 11 do `docs\PLANO-AUDITORIA.md`: ferramenta nova só se for necessária, de **fonte oficial**, com **SHA-256
> conferido**, versão e licença registradas aqui; sem binário modificado; sem telemetria ou rede desnecessária; versão
> portátil quando houver. Autorização do Rafael (07/10/2026): "total autonomia de administrador tanto no navegador como
> nos próprios discos".
>
> **Onde ficam:** `C:\Ferramentas\WinOptimizador\` — FORA da pasta do projeto, de propósito: a pasta do projeto está
> excluída do Defender (B-16) e programa de terceiros precisa ser verificado por ele. Cada download passa por
> varredura do Defender (`Start-MpScan -ScanType CustomScan`).

| Ferramenta | Versão | Por que é necessária | Fonte oficial (URL do download) | Arquivo | SHA-256 | Assinatura digital | Licença | Varredura | Instalada? | Rede/telemetria |
|---|---|---|---|---|---|---|---|---|---|---|
| O&O ShutUp10++ | 3.6.1135.0 | CLAUDE.md 12.3: camada de privacidade "todas as opções" (dono da camada, seção 12); C-14 | https://dl5.oo-software.com/files/ooshutup10/OOSU10.exe (site da O&O Software GmbH) | `OOSU10.exe` (portátil, 83,7 MB) | `925CCD8164A90F6A1C8D907415F38DF353A4FF00DB73F07598A29B8F7928BB52` | Válida — CN=O&O Software GmbH | Gratuita (termos da O&O) | 07/10/2026: 0 ameaças | Não (portátil; só baixada) | A conferir antes do uso (o programa pode procurar atualização) |
| LatencyMon (Home Edition) | 7.31 | Métrica nº 4 da seção 1.2 (DPC < 100 µs em repouso) — teste manual do roteiro | https://www.resplendence.com/download/LatencyMon.exe (site da Resplendence Software Projects) | `LatencyMon_setup.exe` (instalador Inno Setup, 3,4 MB) | `D4E472879954380F5FBC49E2D5BE8C5DBD75D5CF8908DD77278472598C6D17AF` | Válida — CN=Daniel Terhell (autor/Resplendence) | Gratuita para uso doméstico (Home Edition) | 07/10/2026: 0 ameaças | **Sim**, 07/10/2026, em `C:\Program Files\LatencyMon` (silencioso; desinstalar: Configurações → Aplicativos → LatencyMon, ou `unins000.exe`) | Nenhuma conhecida; carrega o driver `rspLLL64.sys` só durante a medição |

| Open-Shell | 4.4.198 (última estável, 12/05/2026) | Fase 5: menu Iniciar clássico 9x (CLAUDE.md 13.2; pesquisa R5) | https://github.com/Open-Shell/Open-Shell-Menu/releases/tag/v4.4.198 | `OpenShellSetup_4_4_198.exe` (9,7 MB) | `a4d2d4459de55b5e962ba2a14f7bb794170511649138173dfa72949837b48c3f` (= digest do GitHub) | **Não assinado** (a assinatura começa na 4.4.199; o Smart App Control está desligado aqui) | MIT | 07/10/2026: 0 ameaças | Não (ainda) — instalar só o recurso StartMenu (`/qn ADDLOCAL=StartMenu`, sem atualizador) | Checagem semanal de versão só com o componente Update (não instalado) |
| RetroBar | 1.22.122 (02/08/2026) | Fase 5: barra de tarefas 9x (tema "Windows 95-98") | https://github.com/dremin/RetroBar/releases/tag/v1.22.122 | `RetroBar.Portable.1.22.122.zip` (17,2 MB; original `RetroBar.Portable.zip`) | `6ab0d0972535e5efedc13c83403b52883edb06881d2d6aa18bf8af379bc7a128` (= digest do GitHub) | Zip sem assinatura | Apache-2.0 | 07/10/2026: 0 ameaças | Não (ainda) — portátil | Checa versão a cada 24 h → `CheckForUpdates=false` |
| Windhawk | 1.7.3 (08/12/2025; a 2.0 está em alfa) | Fase 5, degraus 3–4: tema clássico real (quadros chanfrados, título em degradê) — SÓ com o Rafael presente (risco no logon) | https://github.com/ramensoftware/windhawk/releases/tag/v1.7.3 | `windhawk_setup_offline_1.7.3.exe` (145 MB; traz o compilador dos mods) | `4d93016570f982326eebdfc9068e924ff21f6448534ea32672bb4c1d52a8193b` (= digest do GitHub) | Válida — "Open Source Developer" | GPL-3.0 | 07/10/2026: 0 ameaças | Não | Checagem de atualização envia ID e lista de mods → `DisableUpdateCheck=1` |

**Observação sobre o LatencyMon:** a página oficial não documenta linha de comando para medir e salvar o relatório
sozinho; por isso o teste continua manual (abrir → ▶ → 10 min parado → File → Save report).
