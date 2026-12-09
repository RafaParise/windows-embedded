# Migração para Linux — decisão e roteiro (29/11/2026)

Pedido do Rafael (29/11): o NVMe do PC passa a ter Linux, "extremamente otimizado" para jogar pelo ARENA (inclusive
os jogos de Windows), gravar no OBS enquanto joga, com interface parecida com a do Windows; o que não roda no Linux
fica num Windows em contêiner, os dois trocando arquivos; o Windows atual vira a cópia portátil do Kodak (`27`/`28`).
**Nenhum programa, projeto ou script pode ficar para trás.**

Etiquetas: [Certo] conferido em fonte ou neste PC; [Provável] fonte da comunidade ou um passo de dedução; [Palpite].

## 1. A máquina (conferido neste PC em 29/11)
- Ryzen 5 5600G (Zen 3, 6c/12t) + Radeon Vega 7 integrada (GCN 5, sem VRAM própria). [Certo]
- RAM: 2 × 8 GB em dual channel a 3666 MT/s; 11,8 GB visíveis (o resto é o quadro da iGPU, UMA). [Certo]
- Discos: NVMe PCH-ALDPRO 512 GB (C:, sem BitLocker); HDD 1 TB (D:, 15 GB livres); HDD 500 GB (G:, 0 livre);
  Kodak 1 TB por USB (F: + H:). [Certo]

## 2. A distribuição: **Bazzite 45, edição Desktop, KDE Plasma, AMD**
Base Fedora 45 (lançada em 03/11/2026; Bazzite 45 estável no mesmo dia). [Certo — fontes no fim]

Por que essa, para ESTE PC e ESTE uso:
1. **Interface parecida com a do Windows:** o KDE Plasma já vem com barra embaixo, menu Iniciar, bandeja e relógio
   no mesmo lugar do Windows. [Certo]
2. **Jogo pronto de fábrica:** Steam, Proton, gamescope, gamemode e o kernel com ajustes de jogo já vêm instalados;
   tem a "sessão de jogo" estilo console (Steam Big Picture) para quando quiser. [Certo]
3. **Gravação:** a Vega 7 grava em H.264/HEVC pelo próprio chip de vídeo (VA-API, o equivalente ao AMF). No Fedora
   puro esses codecs vêm DESLIGADOS por patente (é preciso trocar o `mesa-va-drivers` pelo `-freeworld` do RPM Fusion);
   no Bazzite já vêm ligados. [Certo para o Fedora; Provável para o Bazzite]
4. **Não quebra:** o sistema é "atômico": cada atualização é uma imagem inteira e, se algo der errado, escolhe-se a
   anterior no boot. Para quem deixa IAs trabalhando sozinhas (Claude, Hermes), isso é a melhor trava: elas mexem na
   pasta pessoal e em contêineres, não conseguem estragar o sistema base. [Certo]
5. **Vega 7 no Linux:** driver de vídeo aberto (Mesa RADV), sem instalar nada da AMD; Vulkan para RPCS3, PCSX2 e o
   Proton funciona direto. O Adrenalin some (não existe nem faz falta). [Certo]

Alternativas descartadas (e quando trocar):
- **CachyOS:** o mais "turbinado" (pacotes compilados para Zen 3), mas é rolante (Arch): atualização pode quebrar e
  não tem a volta de imagem. Ganha poucos % de fps médio, que é a ÚLTIMA métrica do projeto (seção 1.2). [Provável]
- **Fedora KDE 45 puro:** igual em desempenho, mas codecs, Steam e ajustes de jogo são feitos à mão. Plano B se o
  modelo atômico atrapalhar algum projeto. [Certo]
- **Linux Mint / Zorin:** mais parecidos com o Windows no visual, mas base Ubuntu LTS com Mesa e kernel mais velhos
  e nada pronto para jogo e gravação. [Provável]

## 3. Como fica o conjunto
| Camada | Onde roda | Para quê |
|---|---|---|
| Bazzite no NVMe | o PC inteiro | jogos (Steam/Proton, ARENA), OBS, Shotcut, emuladores, projetos e IAs |
| Windows em contêiner (WinBoat sobre Podman, que usa o dockur/windows) | dentro do Bazzite, ligado só quando precisar | programas só-Windows **sem jogo 3D**: aparecem como janelas do Linux; pasta pessoal do Linux compartilhada |
| Windows portátil do Kodak (o C: de hoje) | dando boot pelo USB | quando precisar do Windows com o PC INTEIRO (jogo com anticheat, ferramenta que exige hardware real) |

Limites físicos (ler antes de planejar "os dois ao mesmo tempo"):
- **A Vega 7 não é dividida com o contêiner:** o Windows de dentro não tem aceleração 3D (passar a GPU exige uma
  2ª placa). Jogos de Windows rodam pelo **Proton no Linux**, nunca no contêiner. [Certo]
- **RAM:** o contêiner precisa de uns 4 GB. Com 11,8 GB visíveis, jogo + OBS + contêiner ligado ao mesmo tempo
  aperta a memória e a banda que a iGPU usa (seção 1.3): **desligue o contêiner antes de gravar run No Damage**.
  Com 32 GB (2 × 16 GB, mesmo dual channel) o uso simultâneo passa a ser folgado — compra é decisão sua. [Provável]
- WinBoat está em versão 0.9 ("work in progress" no próprio GitHub); se falhar, a troca é o WinApps ou o
  virt-manager (máquina virtual comum). [Certo]

Troca de arquivos entre os dois: pasta pessoal do Linux vista dentro do Windows (WinBoat); os HDDs D: e G: (NTFS)
são lidos e gravados pelo Linux direto (driver `ntfs3`); o Kodak também. **Biblioteca de jogos do Proton NÃO vai em
NTFS** (a Valve desaconselha: prefixos quebram) — jogos ficam no NVMe. [Certo]

## 4. ARENA no Linux (jogos de Windows inclusive)
- RetroArch, PCSX2, Dolphin, RPCS3 e Xenia (Xenia Canary tem versão Linux; Proton como alternativa) existem para
  Linux (Flatpak/AppImage). [Provável para o Xenia]
- **Jogos de PC do Windows dentro do ARENA: JÁ FUNCIONA** (conferido no código em 29/11: `servidor/jogos_pc.py`,
  `wine()`, e `2-JOGOS.md`): Equipamentos → Jogos de Windows no Linux → Baixar o Wine (Wine portátil Kron4ek, SHA-256
  conferido, "C:" do Wine em `dados/wine`); se o Linux tiver Wine ou o Proton da Steam, o ARENA usa. Testado: Wine
  11.21 rodou programa do Windows (docs/PENDENCIAS do ARENA). [Certo]
- **FEITO em 29/11 (arena-console e6698c0):** a ordem agora é Proton pelo umu-run → Proton da Steam → Wine do ARENA → Wine do sistema. Antes era Wine do ARENA → Wine do sistema → Proton. O Wine puro não traz
  DXVK/VKD3D (DirectX → Vulkan): jogo DirectX 9/10/11/12 roda pela tradução antiga para OpenGL, bem mais lenta na
  Vega 7. No Bazzite, preferir **Proton pelo `umu-run`** (Proton fora da Steam, com DXVK e o Steam Runtime) e, sem ele,
  instalar DXVK no prefixo do ARENA. Mudança no ARENA (repositório público): fazer e testar já no Linux. [Provável]
- Atenção no ARENA antes de publicar: a pasta tem arquivos que NÃO são do ARENA e não podem ir para o GitHub público
  (`hermes_auth_extractor.py.NAO-EXECUTAR`, `Python314/`, cópias de `Skills De IA/` e `replica-skill/`, scripts
  `*_BancadaSync.ps1`) — 34 alterações não commitadas de outras linhas de trabalho.
- Os `.bat` do ARENA viram `.sh`; o Python dele é só biblioteca padrão, roda igual. [Certo]

## 5. OBS no Linux
- Captura: `obs-vkcapture` (captura de jogo Vulkan/OpenGL, a de menor custo) ou PipeWire (tela/janela). [Provável]
- Codificador: VA-API H.264 (perfil B, chip de vídeo) × x264 (perfil A): **a regra do projeto continua** — decide o
  log de 20 min, não preferência.
- Áudio: PipeWire. O JBL Quantum funciona como fone USB comum; o QuantumENGINE (equalizador) é só-Windows.

## 6. Cada programa instalado hoje → destino (lista lida do registro em 29/11)
| Programa | Destino |
|---|---|
| OBS, Shotcut, Steam, RetroArch, VLC, LibreOffice, 7-Zip, Git, GitHub CLI, Node, Bun, Python, uv, Rustup, FFmpeg, Pandoc, Poppler, qpdf, Notepad++ (→ Kate), PuTTY (→ ssh), scrcpy, Android Platform-Tools (adb), KDE Connect, LocalSend, Tailscale, Sunshine, Docker (→ Podman), Cloudflare One (WARP) | **Linux nativo** (Flatpak, Homebrew ou pacote) |
| Claude Code, claude-mem, OmniRoute, Hermes, opencode, llama.cpp, Headroom, JDK/jadx/rclone/apksigner | **Linux nativo** (pasta pessoal); llama.cpp com Vulkan |
| Baldur's Gate II EE, Icewind Dale EE e 2, NFS Most Wanted, GTA SA/VC, NFS U2/MW (projetos) | **Proton/Steam ou umu** (os EE têm versão Linux nativa) |
| Lossless Scaling | Linux via `lsfg-vk` (usa a sua cópia da Steam) [Provável] |
| AntiMicroX | Linux nativo (é originalmente de Linux) |
| GameSir Nexus, JBL QuantumENGINE, EaseUS Data Recovery, Infanto PC, MFG SUPER MOTION, RecompLauncher | **contêiner** (USB repassado) ou **Kodak**; a confirmar um a um |
| EaseUS Partition Master | Kodak (no Linux: KDE Partition Manager/GParted) |
| Process Lasso, ParkControl, ISLC, Wise Memory, O&O ShutUp10, GInput, USBDeview, Defraggler, LatencyMon, AMD Software, ViGEm, libvirtualhid, Virtual Display Driver, Npcap, NVIDIA PhysX | **ficam só no Kodak** — no Linux não fazem falta (gamemode, agendador do kernel, perfil de energia, uinput) |
| PCHelpSoft Driver Updater | **não levar**: "atualizador de drivers" é software de baixa confiança; no Linux os drivers vêm com o sistema |
| Ollama 0.40 (ainda instalado, embora o CLAUDE.md diga removido em 13/11) | não levar (o `ia-offline` é llama.cpp) |
| WinOptimizador (este projeto), univo-windows, scripts `.ps1`/`.bat` do kit | só valem no Windows (Kodak/contêiner); a versão Linux deles é trabalho novo |

## 7. Projetos — o que hoje NÃO tem cópia na nuvem (conferido em 29/11)
| Pasta em `C:\Projetos` | Situação | Ação antes de formatar o NVMe |
|---|---|---|
| `Skills De IA` (`C:\Projetos\ferramentas` e `C:\Projetos\kit-ia-professor` são JUNÇÕES para dentro dela) | o remoto é o repositório de OUTRA pessoa (Jakeschincariol/replica-skill), 19 alterações não salvas | criar repositório privado SEU e enviar; no Linux, refazer as 2 junções como links simbólicos (`ln -s`), porque junção do Windows não atravessa a cópia |
| `Criador De Apps Pedagógicos`, `adguard-home`, `hermes-trabalho`, `qwen-celular`, `parise-sync` | sem git | repositório privado ou, no mínimo, cópia conferida no HDD e no Kodak |
| `arena-console`, `ordoc*`, `univo-*`, `android-embedded`, `Aulas Práticas`, **WinOptimizador** | no GitHub | conferir 0 alteração e 0 commit pendente |

**Feito em 29/11 17:20 (o "no mínimo"):** cópia conferida em `D:\_copia-projetos-29-11` (0 falhas) de `adguard-home`,
`Criador De Apps Pedagógicos`, `hermes-trabalho`, `parise-sync`, `philco tv sw embedded`, `qwen-celular`, `carro-diag`
e `univo-telemetria` (os dois últimos têm git, mas sem remoto) e da parte SUA de `Skills De IA`. Ficaram de fora as pastas
de compilação (`target`) e as ferramentas que se baixam de novo (`ferramentas\android-sdk`, `llama`, `llvm-mingw`, `jadx`
etc., 9,9 GB; o D: tem 13 GB livres e é o HDD das gravações). A segunda cópia é a do Kodak (`C:\Projetos` inteiro,
sincronizado às 17:08). Repositório privado no GitHub para eles: só com o "sim" do Rafael (cria repositórios na conta dele).
Nos repositórios que já estão no GitHub ainda há alterações sem commit (arena-console 34, Aulas Práticas 20,
Skills De IA 19, univo-android 4, android-embedded 2, univo-sync 1) e 1 commit do univo-windows sem envio: são das
outras sessões; conferir antes de formatar o NVMe. O ordoc-1a conferiu: o commit do univo-windows era dele e já foi
enviado; o resto não é de nenhuma sessão (é do Rafael ou rascunho do Gemini). Os arquivos alterados e novos desses 6
repositórios têm cópia em `D:\_copia-projetos-29-11\_sem-commit\<repositório>` (arena-console 327 arquivos/140 MB,
univo-android 108, Aulas Práticas 19 e os demais), além do Kodak. Nenhum commit foi feito por mim neles.

Fora de `C:\Projetos` (também sai junto com o NVMe): `~\.claude` (skills, plugins, memória, configurações),
`~\.claude-mem` (banco da memória), `~\.ssh`, `~\.local\bin` (claude-livre, continuar-projeto...), configurações do
OmniRoute e do Hermes, `%APPDATA%\obs-studio` (cenas e perfis), saves dos emuladores e jogos, favoritos/senhas do
navegador (sincronizar pela conta), `C:\Windows\Win98Icons` (seus ícones). A cópia do Kodak leva tudo isso, mas o
Linux precisa da cópia **dele**: copiar do Kodak (NTFS) para a pasta pessoal do Linux depois de instalado.

## 7.1 Andamento (29/11 22:20)
Passos 1 e 2 da ordem abaixo: **feitos** (o Kodak liga como "Windows USB"). Para os passos 4 a 8 já existem
`linux/LEIA-ME.md` (o que o Rafael faz), `linux/pos-instalacao.sh` (fase 1, testado no WSL) e `linux/ESTADO-LINUX.md`
(fase 2, para o Claude do Linux, com tudo que o Windows mantinha ligado: OmniRoute, Headroom, Hermes, ponte do celular,
telemetria, syslog do FortiGate, AdGuard, Tailscale, Sunshine, repasse do ARENA, sync do GitHub). Atenção da DMZ: a
zona padrão do firewall do Fedora abre as portas 1025–65535; com o PC na DMZ do FortiGate, trocar para `public` e
abrir só o necessário (bloco C). Pedido do Rafael: os pagos (Process Lasso, ParkControl, EaseUS) ficam no Windows USB.

## 8. Ordem segura (nada se perde)
1. Terminar o Kodak: `27 -Etapa Preparar` e `-Etapa Atualizar` (já planejados e revisados, irreversíveis no Kodak).
2. **Dar boot no Kodak neste PC** e conferir: Windows abre, Steam, OBS, logins, `C:\Projetos` inteiro.
3. Salvar na nuvem os projetos da seção 7.
4. Desligar o PC e **desconectar o Kodak e os 2 HDDs** (cabo SATA/USB) durante a instalação: o instalador só
   enxerga o NVMe, impossível apagar o disco errado.
5. Instalar o Bazzite (Desktop, AMD, KDE) no NVMe inteiro; religar os discos.
6. Montar D:, G: e o Kodak; copiar a pasta pessoal e `C:\Projetos` do Kodak; instalar a lista da seção 6.
7. WinBoat com o Windows do contêiner (4 GB de RAM, pasta pessoal compartilhada) só para os programas da seção 6.
8. Medir (métricas da seção 1.2) com o OBS gravando; ajustar agendador (`scx_lavd`), perfil de energia e gamemode.

Fontes: [Bazzite 45 (Universal Blue)](https://universal-blue.discourse.group/t/bazzite-45-is-here/12702/1.md) ·
[Bazzite 45.20261105](https://www.warp2search.net/story/bazzite-linux-4520261105-adds-steam-machine-support-restores-development-on-fedora-45/) ·
[Fedora: aceleração de vídeo e codecs](https://fedoraproject.org/wiki/Hardware_Video_Acceleration) ·
[RPM Fusion mesa-va-drivers-freeworld](https://download1.rpmfusion.org/free/fedora/updates/43/x86_64/repoview/mesa-va-drivers-freeworld.html) ·
[WinBoat (GitHub)](https://github.com/tibixdev/winboat) · [WinBoat 0.9 (heise)](https://heise.de/-11089324) ·
[WinApps e WinBoat (The Register)](https://www.theregister.com/2026/02/14/winapps_and_winboat/)

## 9. Resultado (30/11/2026)
Migração feita no Bazzite. Situação bloco a bloco e diferenças em relação ao Windows: `linux/ESTADO-LINUX.md`, seção final.
