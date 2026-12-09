# Roteiro manual — o que só você pode fazer ou ver

> Versão da Fase 0 (04/10/2026) + Parte 5 (05/10/2026) + **ordem de agora (05/10 ~15h, logo abaixo)**. As Fases
> 4 a 6 acrescentam passos. Tudo que você salvar em
> `_metricas\manual\` o agente lê sozinho (`ferramentas\Medir.ps1 -LerManual`): log do OBS e CSV de frame time.
> Crie a pasta se não existir: `C:\Projetos\Windows 10 Embeeded\_metricas\manual\`.

## AGORA — sua ordem de passos (atualizada em 05/10/2026, ~15h)

Já feito por você hoje: **B-11** (`C:\WRB` movido, 19,77 GB liberados), **pasta de teste apagada** e **Tamper
Protection ligado**. Falta:

| Ordem | O que fazer | Onde está o detalhe |
|---|---|---|
| 1 | **Reiniciar** o PC e entrar normalmente | Parte 1, item 1 |
| 2 | **Não abrir nada por ~40 min** (a medição "antes" roda sozinha) | Parte 1, item 1 |
| 3 | **LatencyMon** 10 min parado → salvar em `_metricas\manual\latencymon_antes.txt` | Parte 1, item 2 |
| 4 | **Gravação de referência no OBS**, 20 min, com `NoDamage.bat rpcs3 A` → copiar o log para `_metricas\manual\obs_antes_A.txt` | Parte 1, item 3 |
| 5 | Edge (`edge://policy`) e logins (Steam, EaseUS, YouTube, Sala do Futuro, conta escolar) | Parte 2, itens 5 e 6 |
| 6 | Colar a frase de continuar | `docs\PLANO-AUDITORIA.md` (fim do arquivo) |

**Não faça ainda** a Parte 3 (ajustes dentro do Wise, ParkControl, Process Lasso, Adrenalin e OBS): ela muda o
sistema, e o "antes" deixaria de ser o antes. O agente pede na hora certa. As decisões B novas (B-20, B-21, B-22) e
as antigas que seguem abertas estão em `docs\PENDENCIAS.md`, seção 4 — nenhuma é urgente.

## Parte 1 — Medição de referência "antes" (depois do primeiro reinício)

O sistema **não foi reiniciado** desde que os módulos foram aplicados (último boot: 03/10 23:12). Serviços,
timer e tema só valem depois de reiniciar, e o protocolo da auditoria mede "depois do logon". Por isso a
medição "antes" oficial é feita no próximo boot.

| # | O que fazer | O que anotar / onde salvar |
|---|---|---|
| 1 | Quando o agente pedir: **reiniciar** o PC e entrar normalmente. Não abrir nada por ~40 min (a tarefa temporária `AUDITORIA-POS-REINICIO` mede sozinha: 5 min de espera + 3 × 10 min). | Nada: o resultado vai para `_metricas\antes\pos_reinicio\`. |
| 2 | **LatencyMon**, 10 min parado, depois da medição automática (aba "Main" → Start; não mexer no PC). | "Highest measured interrupt to process latency", "Highest reported DPC routine execution time" e o **driver do topo** da aba "Drivers". Salvar o relatório (File → Save report) em `_metricas\manual\latencymon_antes.txt`. |
| 3 | **Gravação de referência no OBS**: 20 min na mesma cena de God of War (RPCS3), com o perfil que você usa hoje. Use `NoDamage.bat rpcs3 A` (perfil A, x264) — o B entra na Fase 4. | No OBS: Ajuda → Arquivos de log → "Enviar o log atual" não precisa; basta **Ajuda → Arquivos de log → Mostrar arquivos de log** e copiar o `.txt` mais recente para `_metricas\manual\obs_antes_A.txt`. O agente lê `skipped frames due to encoding lag` e `frames missed due to rendering lag`. |
| 4 | (Se tiver CapFrameX ou PresentMon) frame time da mesma sessão. **Não instale nada só para isso** sem falar com o agente (regra 11: fonte oficial + SHA-256). | CSV em `_metricas\manual\frametime_antes.csv`. |

## Parte 2 — Conferências rápidas (5 min)

| # | Onde | O que conferir | Por quê |
|---|---|---|---|
| 5 | Edge → `edge://policy` (feche e abra o Edge antes) | Status de cada política (OK / erro) e que **`BrowserSignin` não aparece mais**. E em `edge://settings/profiles`: o perfil é Conta Microsoft pessoal, conta da escola (Entra) ou local? | Várias políticas não valem para perfil com Conta Microsoft (pesquisa R3). `BrowserSignin=0` desligava o login e o SSO do Edge: **saiu em 05/10** (B-14 aplicada pelo `16_Edge.ps1`, na máquina e no usuário; volta com `RB_16_Edge.ps1 -Apply`). |
| 6 | Logins | **Steam** abre logado · **EaseUS** abre · **YouTube** logado no Edge · **Sala do Futuro** entra · conta escolar em Configurações → Contas → Acessar trabalho ou escola | Seção 13.3: nada disso pode quebrar. Anote qualquer pedido de senha inesperado. |
| 7 | Segurança do Windows → Proteção contra vírus e ameaças → **Gerenciar configurações** | **"Proteção contra adulteração" → Ativado** (B-09, aprovada em 05/10) | Está **desligada** (desvio da 9.3). O Windows só deixa ligar por esta tela, e a 9.3 proíbe contornar por script: só você pode ligar. |

## Parte 3 — Configurações que só a própria ferramenta faz (o script não toca: seção 12)

| # | Ferramenta | Ajuste | Por quê |
|---|---|---|---|
| 8 | **Wise Memory Optimizer** | Desligar "Otimizar automaticamente…" e "Executar ao iniciar o Windows". Usar só ANTES de abrir jogo/OBS. | Hoje a tarefa de logon dele **está rodando** (desvio das seções 10.3 e 12.2: limpa memória no meio da sessão = travadas). |
| 9 | **ParkControl** | Dynamic Boost: plano de ocioso **igual** ao ativo (ou Boost desligado nas sessões). | A Bitsum confirma que o controle (gamepad) não conta como atividade: o plano troca no meio da run. |
| 10 | **Process Lasso** | SmartTrim **desligado**; IdleSaver e Performance Mode **desligados**; se o log dele mostrar ProBalance contendo `obs64`/`rpcs3`/`pcsx2-qt`, excluí-los do ProBalance. | Um dono por camada (seção 12): memória = ISLC; plano = ParkControl. |
| 11 | **AMD Adrenalin** | Record & Stream e Instant Replay **desligados**; Radeon Chill e Boost **desligados**; Anti-Lag só nos jogos de PC em DirectX (não age em Vulkan). | Usam o mesmo encoder e a mesma banda de RAM do OBS (pesquisa R2). |
| 12 | **OBS** | Configurações → Avançado → Prioridade do processo = **Normal** (quem sobe para Acima do normal é o Process Lasso). | Dois donos da mesma prioridade (pesquisa R2-14). |

## Parte 4 — Sistema portátil (decisão B-18, aprovada em 05/10/2026)

O que a auditoria achou (05/10): o SSD USB **E:** (KODAK X120 PRO, por adaptador JMicron) **já tem um Windows
bootável** — o Registro dele foi gravado em **04/10 às 12:35**, dois minutos antes do seu ponto de restauração
"Antes da auditoria". Parece ser o **clone que você fez como backup**. Dar boot nele **altera esse backup** (logs,
Registro, atualizações). Se ele é o seu único backup, faça antes uma imagem dele no EaseUS, ou pule o teste C.

### Opção C — medir o mesmo Windows rodando pelo USB (o custo do USB)

| # | O que fazer | O que anotar |
|---|---|---|
| 1 | Desligar o PC. Ligar e, na tela da ASUS, apertar **F8** (menu de boot). Escolher o dispositivo **UEFI** do SSD USB (JMicron/KODAK). | Se não aparecer: BIOS → Boot → habilitar boot por USB (não mude a ordem fixa). |
| 2 | Entrar no Windows do SSD USB e **esperar 5 min sem abrir nada**. | Se pedir senha, driver ou atualização, anote: é o primeiro boot dele em modo portátil. |
| 3 | No Explorador, abrir o **disco interno** (a letra muda nesse boot: procure a pasta `Projetos\Windows 10 Embeeded`) e dar dois cliques em **`MEDIR-PORTATIL.bat`**. Esperar ~35 min sem usar o PC. | A janela diz onde gravou (`_metricas\portatil_C\…`). |
| 4 | Reiniciar normalmente (volta para o NVMe) e avisar o agente. | O agente compara `portatil_C` com `antes` (CPU, DPC, gravações, memória). |

**Já medido daqui, sem dar boot no E: (05/10, só leitura):** o SSD USB lê **5,8× (sequencial) a 6,7× (aleatório)
mais devagar** que o NVMe (394,6 contra 2.274,8 MB/s; 107,0 contra 719,0 MB/s). A ponte usa UASP, o melhor modo
por USB, então é o teto do USB 3.0, não defeito. Na prática: o jogo roda igual depois de carregado, mas carregamento
e cache de shader (RPCS3/PCSX2) ficam mais lentos, e travadas de streaming ficam mais prováveis. Duas coisas do
clone pesam se ele virar o sistema portátil: as partições estão **desalinhadas** (B-19: alinhar só pelo EaseUS, com
backup) e o Windows enxerga o disco como **HD** (sem "SSD"), então a manutenção pode desfragmentá-lo (a auditoria
trata isso na Fase 4 e no `Reaplicar-Tudo.ps1`).

### Opções B e D — trocar o sistema (Windows 10 IoT LTSC 2021 ou Windows 11 IoT LTSC 2024)

Só você pode fazer, porque exige:
1. **Licença legítima.** IoT Enterprise LTSC é vendida por distribuidor OEM autorizado ou por contrato de volume. A
   avaliação de 90 dias não vira licença definitiva. Ativador e imagem modificada estão **rejeitados**, inclusive a
   mídia NTLite em `Windows 10 Embeeded\` (pesquisa R4).
2. **Um disco de destino livre.** O E: tem o seu clone e os dados do ARENA-alunos; usá-lo exige backup completo e
   formatar pelo EaseUS (seção 12: script não particiona).
3. **Você na frente do PC** para instalar (Windows Setup) e dar boot pela BIOS.

Na LTSC não existem Microsoft Store, Game Bar e GameSir Nexus por caminho oficial (lista de preservação 4.1 e
seção 12.8). Também não há teste com método mostrando o Windows 10 melhor que o 11 25H2: a decisão deve vir da
medição C e das medições "antes" e "depois" desta auditoria. Depois de instalar, o agente reaplica tudo com o
`Reaplicar-Tudo.ps1` (Fase 7).

## Parte 5 — Seus passos das decisões aprovadas em 05/10/2026 (B-09 e B-11) — **FEITOS em 05/10**

Itens 13, 14 e 15 **concluídos pelo Rafael em 05/10** (B-11 às 13:55–14:03: 11 etapas OK, 19,77 GB liberados,
cópia conferida de novo pelo agente). O texto abaixo fica como registro e para o caso de precisar desfazer.

A **B-14** o agente já aplicou (item 5) e a **B-18** está na Parte 4. Os passos eram:

| # | O que fazer | Por quê |
|---|---|---|
| 13 | **B-09:** item 7 (Proteção contra adulteração → Ativado). | Só pela tela da Segurança do Windows. Na Fase 4 o agente pode pedir para desligar por alguns minutos e religar (C-15). |
| 14 | **B-11:** na pasta do projeto, botão direito em **`B11-MOVER-WRB.bat`** → **Executar como administrador**. Ele confere se o E: é o SSD KODAK, simula, mostra o plano e **só aplica se você apertar S**. Leva ~10 a 20 min. | Quando o agente foi apagar a pasta de teste, o **Claude Code bloqueou** remoção de pasta na raiz do C:, e a regra 10 da auditoria proíbe contornar o bloqueio. Por isso este clique é seu. O script já foi provado no teste (ida, volta, ida, volta, com SHA-256) e na simulação do `C:\WRB` real (1.488 arquivos, 19,24 GB, 0 erros). |
| 15 | Depois do 14: no Explorer, apagar **`C:\teste_B11`** (5 MB de dados falsos do teste; a imagem de teste já foi desmontada). | Mesmo bloqueio do item 14. |

**O que o item 14 faz, na ordem:** grava o estado para a volta → ponto de restauração `AUDITORIA-L02` (verificado)
→ manifesto (tamanho e SHA-256 de cada arquivo) → desmonta a imagem de `C:\WRB\mount_ro` sem gravar nada nela →
copia para `E:\_arquivo_WRB` → grava o cache do E: → confere a cópia arquivo por arquivo → **só então** tira do C:
os arquivos do manifesto e as pastas que ficarem vazias. Se uma etapa falhar, **tudo para** e nada sai do C: sem
cópia conferida.

**Antes do item 14, saiba:**
- **O E: passa a ter a única cópia** desse material (ISO do Windows 10 22H2, WIMs, drivers exportados,
  atualizações — tudo dá para obter de novo). Antes de formatar o E: ou refazer o clone nele, copie
  `E:\_arquivo_WRB` para outro disco ou apague-o de vez (apagar de vez é decisão sua).
- **Pontos de restauração antigos podem sumir com o tempo.** A sombra do C: tem teto de 23,8 GB (5%) e já usa
  3,26 GB. Os ~19 GB tirados do C: continuam "dentro" dos pontos até o espaço ser reaproveitado; quando a sombra
  enche, o Windows apaga os pontos mais antigos (#86 a #88, inclusive "Antes da auditoria"). O seu backup
  principal continua sendo o clone/imagem do E:.
- **Se a janela fechar ou faltar luz no meio:** rode o `B11-MOVER-WRB.bat` de novo — ele retoma. Se ele disser que
  algo "não confere", **não apague nada** e avise o agente: a cópia conferida e o manifesto ficam no E:.

**Desfazer a B-11:** traz tudo de volta para `C:\WRB`, confere SHA-256, remonta a imagem em `C:\WRB\mount_ro` e
só então tira a cópia do E:. Num Terminal aberto como administrador (sem `-Apply`, só mostra o que faria):

```
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "C:\Projetos\Windows 10 Embeeded\decisoes\RB_B11_RestosWRB.ps1" -Apply
```
