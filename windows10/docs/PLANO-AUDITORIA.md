# Plano da Auditoria Completa do WinOptimizador

> Pedido do Rafael, salvo aqui **inteiro e sem resumir** (Fase 0). É este
> arquivo que permite continuar a auditoria depois de um `/clear` ou de um
> reinício do Windows. O ponto exato em que a auditoria está fica em
> `_auditoria\ESTADO.md` (a única memória confiável entre sessões). Decisões
> adiadas: `_logs\decisoes_adiadas.log`. Conflitos com o CLAUDE.md:
> `docs\CONFLITOS.md`.

## Como o pedido chegou (04/10/2026)

1. Primeiro foi enviado, por engano, o roteiro de auditoria do **ARENA** (outro
   projeto). O Rafael corrigiu: *"lembre-se que a auditoria é exclusivamente
   para o sistema operacional"* e *"Eu subi a auditoria errada, quando terminar
   de desfazer siga esse documento por gentileza"*. O que tinha sido mexido no
   ARENA foi desfeito: só o ramo git `auditoria` do repositório
   `ARENA-unificado` (devolvido ao commit `95a08dc`, com o `main` de novo como
   ramo ativo). Nenhum arquivo do ARENA foi alterado.
2. **Linha "BACKUP DE IMAGEM DO SSD DO SISTEMA FEITO"**: no arquivo ficou
   `[SIM / NÃO]`. Ao enviar, o Rafael escreveu no chat: *"já fiz os backups e
   etapas citadas antes de solicitar"*. Registrado como **SIM**, com essa frase
   como fonte. As Fases 0 e 1 são só leitura; a primeira que muda o sistema é a 2.
3. Pasta do projeto, edição/build reais e demais lacunas: ver
   `_auditoria\ESTADO.md` (seção "Decisões e lacunas").

## Pedido completo (texto original do arquivo enviado, sem nenhuma alteração)
```text
AUDITORIA COMPLETA DO WINOPTIMIZADOR - SCRIPT PARA O CLAUDE CODE (MODO ULTRACODE)
=================================================================================

Reescrita da auditoria do ARENA para o sistema operacional do projeto:
testes de ponta a ponta, limpeza provada, Registro (regedit) com disciplina,
pesquisa de otimizações recentes e aparência clássica em cinza muito escuro.
Data de referência das pesquisas: 04/10/2026.


ANTES DE COLAR: 6 PASSOS
------------------------

1. ATUALIZE O CLAUDE CODE. No PowerShell:

   claude update

   Versões mínimas: --effort ultracode, v2.1.203; /effort ultracode off,
   v2.1.284 (antes disso, escolher outro nível em /effort desliga o
   ultracode); desvio automático de modelo por categoria quando uma mensagem
   é sinalizada, v2.1.219.

2. FAÇA UMA IMAGEM DO SSD DO SISTEMA (EaseUS). A auditoria muda Registro,
   serviços, tarefas e aparência. O ponto de restauração do Windows protege
   configuração; não protege contra disco ou sistema corrompido. Depois,
   na linha "BACKUP DE IMAGEM..." do bloco abaixo, troque "[SIM / NÃO]" por
   SIM ou NÃO. Com NÃO, o roteiro só faz leitura e pesquisa (Fases 0 e 1),
   para e avisa.

3. ABRA O POWERSHELL COMO ADMINISTRADOR na pasta do projeto e inicie assim:

   claude --effort ultracode --permission-mode auto

   - ultracode = configuração do Claude Code, não nível de esforço: ligada,
     o Claude monta workflows (vários agentes em paralelo) nas tarefas
     substanciais; --effort ultracode também inicia a sessão em xhigh. Gasta
     bem mais do seu limite de uso. Se o limite apertar, digite
     /effort ultracode off nas etapas em série (Fases 3 a 5).
   - auto = um classificador revisa as ações de risco (comandos de shell,
     rede) antes de rodar; leituras e edições na pasta do projeto passam
     direto. Ação destrutiva bloqueada aparece em /permissions, aba
     "Recently denied". Aperte r ali para aprovar manualmente só o que você
     já aprovou. Com 3 bloqueios seguidos ou 20 no total, o auto pausa e
     volta a perguntar; aprovar o item retoma. Se a sessão abrir em Manual
     (o modo ativo aparece abaixo da caixa de texto), o auto está
     indisponível nela: Shift+Tab alterna os modos disponíveis.

4. CONFIRME QUE O CLAUDE.md CORRIGIDO ESTÁ NA PASTA (seções 3, 4, 9 e 14).
   Se o erro [cyber] voltar:
   a) em /config, ligue "Switch models when a message is flagged";
   b) rode  claude --safe-mode  para saber se o gatilho é o CLAUDE.md, uma
      skill ou um hook (nomes de pasta e git status continuam no contexto);
   c) aperte Esc duas vezes, edite a última mensagem e tire a palavra que
      pesou. Não recomece do zero: a árvore de arquivos não é o problema.

5. (OPCIONAL) CELULAR. Depois de colar o bloco, digite /rc, escaneie o QR e
   ligue "Push when actions required" em /config. O agente avisa quando
   precisar de você.

6. COLE O BLOCO ABAIXO. Reinício do Windows e /clear encerram a sessão: use
   as frases do fim deste arquivo para continuar.


SOBRE O "WINDOWS 97"
--------------------
Windows 97 não existe como produto. O roteiro trata o pedido como o visual
clássico da família Windows 9x (interface 3D chanfrada, barra de tarefas com
botão Iniciar, menus clássicos), em cinza muito escuro.
Ícones, logotipo e sons proprietários não são copiados. A Fase 5 usa o que
você colocar em Win97\assets_usuario\ (arquivos que você tenha direito de
usar) e o que já existe em Win97\ com origem registrada, e cria equivalentes
originais no mesmo estilo onde faltar.


SOBRE "WINDOWS 10 OU 11"
------------------------
O CLAUDE.md diz Windows 11 Enterprise/Pro. A pasta e o título da janela dizem
Windows 10 Embedded. A Fase 0 descobre a edição e a build reais e ajusta o
resto do roteiro a elas.


---------- COPIE A PARTIR DAQUI ----------
AUDITORIA COMPLETA DO WINOPTIMIZADOR: TESTES, LIMPEZA, REGISTRO, APARÊNCIA CLÁSSICA E OTIMIZAÇÃO

BACKUP DE IMAGEM DO SSD DO SISTEMA FEITO: [SIM / NÃO]
(Se estiver NÃO, ou ainda com "[SIM / NÃO]": execute SÓ as Fases 0 e 1, que
são leitura e pesquisa, não aplique nenhuma mudança e pare avisando que falta
a imagem de backup.)

Quero o Windows do projeto WinOptimizador perfeito: leve, estável, com a menor
coleta de dados possível, latência mínima para jogo e gravação, aparência
clássica de interface dos anos 90 em cinza muito escuro, e tudo provado por
medição. Este roteiro audita o que já existe, completa o que falta, testa de
ponta a ponta e só então otimiza mais.

Leia o CLAUDE.md inteiro antes de começar. Pesam mais as seções 3, 4, 5, 8, 9,
10, 11, 12 e 14. Se algo deste pedido conflitar com o CLAUDE.md, o CLAUDE.md
vence: registre o conflito em docs\CONFLITOS.md e siga.

Siga sozinho, sem me perguntar nada. Quando faltar informação crítica, declare
a lacuna em _auditoria\ESTADO.md e escolha o caminho reversível e conservador
(CLAUDE.md, seção 14).

PASTA DO PROJETO
O CLAUDE.md fala em C:\Projetos\WinOptimizador. A pasta aberta agora pode ser
C:\Projetos\Windows 10 Embeeded\Windows 10 Embeeded. Descubra qual contém o
_baseline e os scripts, use essa, registre a decisão no ESTADO e corrija o
CLAUDE.md e o 00_Baseline.ps1 (parâmetro -Raiz) se os caminhos divergirem.

MODO DE TRABALHO (WORKFLOWS + MODO AUTO)
- A auditoria em si não é um workflow único. Use workflows e subagentes só
  para o que é paralelo e SOMENTE LEITURA: inventário, pesquisa, revisão
  independente, comparação de números.
- REGRA DURA: todo comando que ALTERE o sistema (Registro, serviços, tarefas,
  Appx, DISM, energia, tema, instalação de ferramenta) roda só no agente
  principal, um lote por vez, em série. Nunca em subagente, nunca em paralelo.
  Subagentes gravam relatórios e rascunhos em pasta de trabalho; não aplicam.
- Revisão independente obrigatória: todo script NN_ e RB_NN_ gerado passa por
  um subagente revisor que NÃO viu a escrita e confere as seções 3, 4, 5, 8,
  9, 10, 11 e 12 do CLAUDE.md. Um achado bloqueia a execução do módulo.
- Nenhum workflow pode estar rodando na hora de reiniciar o Windows. Antes de
  pedir reinício: atualize o ESTADO e pare os workflows (/workflows).
- Nas Fases 3 a 5, aplicar e medir é trabalho em série: não monte workflow
  para aplicar mudança.

REGRAS QUE NÃO PODEM SER QUEBRADAS
1. Versionamento: scripts, documentos e relatórios ficam no ramo git
   "auditoria" (git init se ainda não for repositório). O estado do Windows é
   protegido por ponto de restauração, _baseline e exportações .reg, não pelo
   git.
2. Nunca apague nem altere: documentos, saves, jogos, ROMs e ISOs, biblioteca
   da Steam, perfis e cenas do OBS, projetos do Shotcut, firmware/BIOS,
   drivers do fabricante (AMD, chipset, áudio, rede, Bluetooth, NVMe) e as
   licenças e ativações de Process Lasso, ParkControl e EaseUS. Nunca
   desinstale ferramenta licenciada.
3. Nada é removido ou desativado sem estar numa lista com a PROVA de que não é
   usado (dependências, chamadas, eventos, referências no Registro) e com
   caminho de volta (RB_). A prova fica registrada.
4. Toda afirmação de "mais leve" ou "mais rápido" precisa de número: 3
   medições antes, 3 depois, mediana. Só conta diferença maior que o ruído
   medido entre as 3.
5. O CLAUDE.md manda: seção 3 (nada de kernel, servicing nem ACL global),
   seção 4 (lista de preservação), seção 9 (atualizações em controle manual
   com build fixada; UAC ligado; Defender ativo com exclusões e Tamper
   Protection ligado), seção 10 (APU: sem afinidade rígida; nunca
   useplatformclock, disabledynamictick nem tscsyncpolicy), seção 11 (disco),
   seção 12 (um dono por camada).
6. Um módulo = um domínio de mudança. Par RB_ obrigatório. -DryRun por padrão
   (-Apply para aplicar). Transcript em _logs\. Cabeçalho da seção 6.
   Execute os módulos em Windows PowerShell 5.1:
   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File <script>
   Se um arquivo for bloqueado, use Unblock-File nele; não afrouxe a política
   do sistema. Comentários em português explicando o PORQUÊ.
   Diário de mudanças: antes de cada alteração o script grava o valor anterior
   em _logs\NN_diario.jsonl. O RB_ lê esse diário e o _baseline.
7. Reversão provada: para cada módulo aplicado, provar o ciclo aplicar,
   medir, reverter, comparar com o _baseline (diff das exportações .reg e do
   inventário) e reaplicar. Módulo sem reversão provada não segue.
8. Antes de cada lote que mexa em Registro, serviços, tarefas ou tema: ponto
   de restauração "AUDITORIA-L<nn>" (proteção do sistema ligada no C:; mude
   SystemRestorePointCreationFrequency só durante a auditoria e devolva o
   valor original no fim) e exportação .reg dos ramos afetados.
9. Regressão = reversão. Se qualquer métrica de jogo ou gravação piorar além
   do ruído (frames perdidos no OBS acima de zero, DPC maior, 1% low pior),
   reverta o lote na hora, registre e siga.
10. Classes de decisão (CLAUDE.md, seção 14):
   Classe A, aplica sozinho: reversível, dentro das listas das seções 4 e 9,
     com RB_ provado e DryRun limpo.
   Classe B, NUNCA aplica sozinho: irreversível, ambígua ou que toque a
     seção 8 (ACL de sistema, pacote fora da whitelist, serviço da seção 4,
     store de componentes, atualização de build, componente de segurança).
     Vai para _logs\decisoes_adiadas.log e para a seção "Decisões B" do
     relatório, com ID (B-01, B-02...), motivo, risco e o passo a passo para
     eu fazer à mão.
   Classe C, proibida: o que o CLAUDE.md proíbe. Registre em
     docs\CONFLITOS.md e não execute.
   Ação bloqueada pelo próprio Claude Code (classificador do modo auto ou
     trava de remoção, como Remove-Item com curinga ou em pasta de sistema):
     não contorne com outro comando nem outro caminho. Registre o comando
     exato em _logs\decisoes_adiadas.log e siga para o próximo item.
11. Ferramentas novas: só se forem necessárias, de fonte oficial, com SHA-256
    conferido, versão e licença em docs\INVENTARIO-FERRAMENTAS.md. Sem
    binário modificado ou "patch" de fórum ou de origem não verificável. Sem
    ferramenta que faça telemetria ou chamada de rede desnecessária
    (verifique). Prefira versão portátil.
12. Pesquisa na internet só vira ação com fonte (documentação do fabricante
    ou da Microsoft, benchmark com método descrito), data e medição nesta
    máquina. Promessa sem medição fica "Rejeitada". Valor de Registro sem
    fonte e sem medição não entra.
13. Tudo em português do Brasil, inclusive mensagens e descrição dos comandos.
14. Estado persistente: depois de cada passo, atualize _auditoria\ESTADO.md
    (fase, lote, o que foi aplicado, o que espera reinício, próximo passo
    exato). Reinício e /clear encerram a sessão; o ESTADO é a única memória
    confiável. Mantenha no CLAUDE.md uma seção curta "Estado atual" que aponte
    para ele.
15. Se uma fase ficar grande demais, divida e me avise. Não pule etapas.

TAREFAS PENDENTES DA SESSÃO ANTERIOR
A lista de 8 tarefas (M01 a M07 e mais 3) foi criada antes da correção do
CLAUDE.md. Trate como NÃO CONFIÁVEL: reavalie cada tarefa contra o CLAUDE.md
atual e descarte as que contrariem as seções 3, 4, 9 ou 12 (por exemplo,
qualquer uma que mexa em proteção do sistema, em canal de atualização ou em
serviços e drivers da seção 4). Registre cada descarte em docs\CONFLITOS.md.

ENTREGÁVEIS (crie na ordem em que forem necessários)
docs\PLANO-AUDITORIA.md, docs\RELATORIO-QUALIDADE.md, docs\PESQUISA-OTIMIZACOES.md,
docs\TABELA-REGISTRO.md, docs\COBERTURA-VISUAL.md, docs\INVENTARIO-WIN97.md,
docs\INVENTARIO-FERRAMENTAS.md, docs\CONFLITOS.md, docs\ROTEIRO-MANUAL.md,
docs\TABELA-PRIVACIDADE.md, ferramentas\Medir.ps1, testes\Teste-E2E.ps1,
Reaplicar-Tudo.ps1, Win97\tema\paleta.json, Win97\Reaplicar-Tema.ps1,
_auditoria\ESTADO.md, _logs\decisoes_adiadas.log.

MÉTRICAS (ferramentas\Medir.ps1: somente leitura, saída em JSON em _metricas\)
Protocolo: depois do logon, espere 5 min sem abrir nada; amostre 10 min;
repita 3 vezes; registre mediana e p95.
- Boot: tempo de boot e de logon (eventos de desempenho de inicialização,
  Diagnostics-Performance, ID 100).
- CPU em repouso (média e p95); % de tempo em DPC e em interrupção; DPCs por
  segundo; trocas de contexto por segundo (contadores Processor Information).
- Memória: em uso, em cache (standby), modificada, pool paginado e não
  paginado, commit; RAM usada pelo sistema parado, sem aplicativos.
- Contagens: processos, threads, handles, serviços em execução, processos
  svchost, tarefas agendadas habilitadas, itens de inicialização.
- Disco: bytes gravados por hora no SSD parado (desgaste); pagefile em uso;
  espaço livre do SSD.
- Rede: portas em escuta (processo dono e se escuta só no localhost ou na
  rede toda); conexões de saída em 10 min de repouso, por processo e destino
  (a lista do que o Windows e os aplicativos falam sozinhos).
- Resolução do timer (atual, mínima, máxima) via NtQueryTimerResolution.
- Aparência (Fase 5): RAM, CPU e handles de cada processo que o tema
  acrescentar; tempo até a área de trabalho ficar pronta.
- Jogo e gravação (parte manual, roteiro): log do OBS ("skipped frames due to
  encoding lag" e "frames missed due to rendering lag"), frame time 1% low
  (CapFrameX, ou PresentMon portátil) e LatencyMon em repouso (meta do
  CLAUDE.md, seção 1.2). O agente lê o log do OBS e o CSV de frame time que
  eu salvar em _metricas\manual\.
Prioridade das métricas = seção 1.2 do CLAUDE.md: frames perdidos, frame
pacing, input lag, DPC, espaço em disco. Taxa média de quadros vem por último.

FASE 0 - LINHA DE BASE E INVENTÁRIO (nenhuma mudança no sistema)
- Salve este pedido inteiro, sem resumir, em docs\PLANO-AUDITORIA.md e cite
  esse arquivo na seção "Estado atual" do CLAUDE.md. Crie _auditoria\ESTADO.md
  e o ramo git "auditoria".
- Identifique a edição e a build REAIS (Get-ComputerInfo, EditionID,
  DisplayVersion, UBR, InstallationType): é Windows 10 IoT/Embedded (LTSC) ou
  Windows 11? Registre a verdade, corrija o CLAUDE.md se estiver errado e
  ramifique o resto da auditoria por ela (itens exclusivos do Windows 11:
  MPO, otimizações para jogos em janela, Widgets, Recall e Copilot).
- Rode (ou revalide) o 00_Baseline.ps1. Leia dism_scanhealth.txt: se houver
  corrupção, IMPEDIMENTO: com a imagem do SSD confirmada (SIM), repare
  primeiro (módulo 07) e refaça o baseline; com NÃO, só registre e pare.
- Porta de hardware (seção 1.3): memória em dual-channel? Frequência
  configurada contra a nominal (XMP/DOCP)? Se não, registre como IMPEDIMENTO
  Nº 1 no topo do relatório (vale mais que todos os módulos) e siga.
- Drivers: versão e data de chipset AMD, Adrenalin, áudio, rede, Bluetooth,
  NVMe; drivers de terceiros (pnputil /enum-drivers); dispositivos com erro;
  candidatos a latência DPC (JBL QuantumENGINE, seção 12.6).
- Armazenamento: confiabilidade (SMART) do SSD e dos HDDs, TRIM ativo (deve
  estar), tipo de mídia, pagefile, hibernação, cota do ponto de restauração.
- Inventário completo, cada item com o "dono da camada" (seção 12): serviços
  (estado, tipo de início, conta, dependências), processos em repouso,
  tarefas agendadas, itens de inicialização (Run, pastas Startup, tarefas de
  logon, serviços automáticos), Appx e provisionados, capabilities, recursos
  opcionais, adaptadores de rede, regras de firewall, políticas aplicadas,
  associações de arquivo, atalhos e ícones.
- Valores atuais de TODA chave de Registro que o projeto toca, em tabela:
  chave | valor atual | padrão do Windows | dono da camada | módulo.
- Mudanças órfãs: compare o estado atual com o _baseline (diff dos .reg,
  serviços, tarefas, Appx, políticas, energia). O que divergir sem módulo ou
  log correspondente entra na lista de "mudanças órfãs".
- Pasta Win97\ (trabalho da sessão anterior: ícones, binários, logs de build,
  lista de tarefas). Se houver mais de uma, liste todas. Classifique cada
  artefato como pronto, só gerado, incompleto, descartável ou origem
  desconhecida. Registre em docs\INVENTARIO-WIN97.md a origem e a licença de
  cada ativo visual, sonoro e binário. Mova o incompleto para _incompleto\
  (mover, nunca apagar).
- Confira contra o _baseline os serviços, drivers, tarefas e políticas de
  proteção e de atualização do Windows. Qualquer divergência da seção 9
  (Defender ativo com exclusões, Tamper Protection ligado, atualizações em
  controle manual com build fixada, UAC ligado) é "desvio": só REGISTRE
  aqui. A Fase 0 não muda o sistema; a correção como Classe A (quando for
  reversível) acontece na Fase 2, depois da medição "antes" e do ponto de
  restauração.
- Medição de referência: rode ferramentas\Medir.ps1 (protocolo acima) e uma
  gravação de referência no OBS (parte manual). Salve em _metricas\antes\.
- Grave tudo em docs\RELATORIO-QUALIDADE.md, seção "Antes". Mostre um resumo de
  até 10 linhas e siga para a Fase 1, salvo se houver IMPEDIMENTO.

FASE 1 - PESQUISA DE OTIMIZAÇÕES RECENTES (só leitura; pode rodar junto da Fase 0 em subagentes)
- Pesquise na web, janela dos últimos 12 meses, com prioridade para fonte
  primária: documentação e blogs da Microsoft, notas de versão da AMD
  (Adrenalin e chipset), documentação do OBS, do Process Lasso e do
  ParkControl, do RPCS3 e do PCSX2, e benchmarks independentes com método
  descrito.
- Temas: (a) o que as builds recentes do Windows 11 (24H2, 25H2 e seguintes)
  entregaram e o que a Microsoft diz estar entregando em gerenciamento de
  carga em segundo plano, energia e escalonamento, pilha gráfica e memória
  unificada em APUs Ryzen; (b) VBS e Isolamento de Núcleo, MPO, HAGS, Game
  Mode e otimizações para jogos em janela na Vega 7; (c) driver AMD (cache de
  shader, Anti-Lag) e UMA; (d) OBS com AMF e x264 em APU; (e) RPCS3 e PCSX2 em
  Vulkan; (f) Xbox Full Screen Experience e Advanced Shader Delivery:
  disponibilidade em desktop, requisitos (conta Microsoft? troca do shell?),
  compatibilidade com Steam, emuladores e com o visual clássico; (g) valores
  de Registro: quais têm fonte e medição, quais são folclore.
- Saída: docs\PESQUISA-OTIMIZACOES.md, com as colunas: item | fonte (URL) |
  data | alegação | vale para 5600G/Vega 7? | risco | reversível? | status
  (Candidata, Adotada, Rejeitada, Aguardando medição) | métrica que prova.
  Nada vira módulo sem passar pela medição das Fases 3 e 4.
- Duas hipóteses já levantadas. Teste; NÃO trate como fato:
  1) A Microsoft informou em dez/2025 melhorias de memória unificada em APUs
     Ryzen e menos sobrecarga de CPU em segundo plano, nascidas nos
     handhelds e já úteis ao ecossistema. Se a build instalada for anterior
     a elas, registre a atualização manual controlada como decisão Classe B.
  2) Testes independentes recentes mostram o Windows 11 25H2 pouco à frente
     do Windows 10 em jogos, com VBS desligado nos testes. Meça VBS ligado e
     desligado nesta máquina (seção 10.5) antes de qualquer conclusão.
- Fontes de partida (reverifique): ver lista no fim deste arquivo.

FASE 2 - FECHAR O QUE FICOU PELA METADE E LIMPEZA PROVADA (DEBLOAT)
- Conclua ou descarte o que a Fase 0 apontou: mudança órfã vira módulo formal
  (com RB_) ou é revertida ao _baseline como Classe A.
- Varredura: Appx, capabilities, recursos opcionais, serviços, tarefas
  agendadas, itens de inicialização, programas instalados desnecessários,
  dispositivos fantasmas, regras de firewall obsoletas, restos de instalação.
  Para cada candidato: nome, dono, quem depende dele, o que quebra se sair,
  reversibilidade e classe A, B ou C.
- Preserve: lista da seção 4, WebView2 Runtime (Edge e aplicativos dependem),
  e tudo que a Fase 0 provar em uso (Steam, EaseUS, OBS, Shotcut, emuladores,
  GameSir Nexus, AntiMicroX, JBL se estiver em uso).
- Componentes Microsoft a manter (decisão do usuário, CLAUDE.md seção 12.8):
  Visualizador de Fotos clássico, Bloco de Notas, PowerShell e Terminal,
  Calculadora; mais Microsoft Store, Game Bar e GameInput (seção 4.1). Todo o
  resto é candidato. Restaure as associações do Visualizador de Fotos
  clássico se o componente existir na build; senão registre a lacuna.
- Edge: não remover (é o navegador do usuário e o WebView2 depende dele).
  Configure só o básico por políticas oficiais do Edge (Registro, ramo de
  políticas do Edge): sem inicialização antecipada, sem execução em segundo
  plano, sem barra lateral, assistentes, compras e recompensas, sem relatórios
  de uso, sem sincronização de conta. YouTube e Sala do Futuro precisam
  continuar funcionando. Confirme o nome de cada política na documentação
  oficial antes de gravar.
- Aplique a Classe A com ponto de restauração; rode os testes; registre; a
  Classe B vai para a lista de decisões adiadas.
- Revisão independente (subagente) da lista e dos scripts antes de aplicar.

FASE 3 - REGISTRO (REGEDIT) PARA OTIMIZAÇÃO MÁXIMA, COM DISCIPLINA
- Cada valor entra em docs\TABELA-REGISTRO.md: chave | valor novo | valor
  original | padrão do Windows | por quê | fonte | dono da camada | reversão |
  métrica | resultado medido | status.
- Três níveis de confiança: (1) documentado pelo fabricante ou pela
  Microsoft; (2) medido nesta máquina com ganho acima do ruído; (3) sem fonte
  e sem medição = REJEITADO. Só entram os níveis 1 e 2.
- Respeite os donos da seção 12: telemetria e privacidade = O&O ShutUp10
  (módulo 03 só faz desempenho); standby = ISLC; afinidade = Process Lasso;
  plano de energia em execução = ParkControl; driver AMD = Adrenalin.
- Escopo, um item por vez, com medição entre eles:
  a) Agendamento e prioridade: Win32PrioritySeparation; MMCSS
     (SystemResponsiveness, tarefa Games, NetworkThrottlingIndex).
  b) Gráfico (seção 10.5, cada um como switch independente): MPO, HAGS,
     Game DVR e gravação em segundo plano, Game Mode, otimizações para jogos
     em janela (manter LIGADA), VBS e Isolamento de Núcleo, NTFS last access.
  c) Entrada (teclado, controle e outros periféricos): suspensão seletiva de
     USB e o que mais tiver fonte E medição de latência de entrada.
  d) Disco e NTFS: o que a seção 11 permitir. TRIM e pagefile não se tocam.
  e) Rede: só o que tiver fonte e medição de latência. Sem ajuste de TCP de
     origem folclórica.
  f) Responsividade e processos: efeitos visuais mínimos, tempos de
     encerramento de serviços e de aplicativos, e SvcHostSplitThresholdInKB
     (menos processos svchost; perde isolamento entre serviços, então só
     entra se a RAM e a contagem de processos melhorarem e nada ficar
     instável).
  g) Edge (políticas) e Explorer (sem sugestões nem anúncios) no que o
     O&O não cobrir.
  h) Qualquer chave nova achada na Fase 1 que tenha fonte.
- Reinício quando necessário: atualize o ESTADO e crie uma tarefa temporária
  de medição pós-reinício ("AUDITORIA-POS-REINICIO") que roda o Medir.ps1 no
  logon e grava em _metricas\pos_<lote>\. Remova essa tarefa no fim.
- Revisão independente de cada script antes de aplicar.

FASE 4 - SERVIÇOS, ENERGIA, DISCO E LATÊNCIA (MÓDULOS DO PROJETO)
- Audite o que cada módulo do PROMPTS_CLAUDE_CODE.md já aplicou ou gerou e
  complete os que faltam na ordem revisada: 12, 11, O&O ShutUp10, 10, depois
  01 a 09. O módulo 12 é checklist (ISLC, Wise, Steam, Defraggler só nos
  HDDs, Adrenalin, USBDeview e GInput, JBL), não script.
- Serviços: reduza ao mínimo da carga (jogo, gravação, Steam, EaseUS, Edge,
  GameSir Nexus, AntiMicroX). Prefira Manual a Desabilitado. Nada da seção
  4. SysMain só com SSD confirmado. Meça contagem de serviços, de processos e
  RAM em repouso antes e depois.
- Energia: plano base do módulo 04; Fast Startup desligado; nenhuma mudança
  de bcdedit além da exceção da seção 10.5.
- Disco: apenas o que a seção 11.1 permite; meça GB recuperados por etapa.
- Atualizações: política da seção 9.1 (controle manual, build fixada, sem
  reinício automático). Prove que ela se mantém depois de 2 reinícios e que o
  serviço de atualização continua vivo.
- Defender: ativo com exclusões (seção 9.3). Audite a lista de exclusões (nada
  de unidade inteira nem extensão genérica) e confirme as assinaturas
  atualizadas por fonte independente do canal de atualização do Windows.
- OBS: perfil A (x264) e perfil B (AMF) importáveis, mesma resolução e FPS,
  saída nos HDDs Samsung. A escolha vem do log (roteiro manual), não de
  preferência (seção 10.1).
- Controles: GameSir Nexus (G7 HE) e AntiMicroX (T4 Nova Lite) com perfil
  salvo e início mínimo; teste de reconhecimento no roteiro manual.

FASE 5 - APARÊNCIA WINDOWS 97 COMPLETA (REESCRITA PELO RAFAEL EM 07/10/2026)

> **REVOGADO em 29/11/2026 (pedido do Rafael):** a imitação do Windows 97/9x saiu do projeto. Vale a seção 13.2 do CLAUDE.md: aparência padrão do Windows, módulos visuais 15/20/21/23/24/25/26 aposentados (os RB_ só servem para tirar o que restou), histórico na tag git `win97-final`.


>>> DECISÃO DO RAFAEL, 07/10/2026 — VALE MAIS QUE QUALQUER TEXTO ABAIXO DESTA FASE <<<
"Lembre-se de que precisa ser aparência do Windows 97 completa, como exemplo o menu Iniciar característico, mesmo
que precise de mods; se existe alguma coisa escrita em algum documento que vai contra isso, reescreva. Mas faça
tudo bem otimizado."
Em vigor (substitui o que conflitar abaixo):
- OBJETIVO: idêntico ao Windows 97/9x clássico em TODAS as superfícies: menu Iniciar clássico com a faixa lateral
  vertical e submenus em cascata, botão "Iniciar", barra de tarefas cinza com bandeja e relógio no estilo 9x,
  janelas com quadro chanfrado e título em degradê azul, botões 3D, ícones 9x, Explorer no layout 9x.
- MODS SÃO PERMITIDOS e esperados: Open-Shell (menu Iniciar clássico, estilo "Clássico" + skin 9x), RetroBar
  (barra de tarefas com tema Windows 95/98) e o que mais for preciso para os quadros de janela (incl.
  SecureUxTheme ou equivalente), sempre de fonte oficial com SHA-256 (regra 11), com plano de recuperação testado.
  O critério deixa de ser "rejeitar" e passa a ser OTIMIZAR: escolher a variante mais leve, desligar
  atualizadores/telemetria das ferramentas, sem animações, sem processo extra que não seja o da própria camada, e
  medir RAM/CPU/handles/DPC/frames de cada camada — se uma camada piorar frames ou DPC, procurar a configuração ou
  alternativa mais leve que entregue O MESMO visual (não abrir mão do visual).
- CORES: a paleta é a do Windows 9x autêntico (superfícies cinza #C0C0C0, chanfro branco/cinza escuro, título ativo
  azul-marinho #000080 em degradê, área de trabalho verde-azulado #008080) — o "cinza muito escuro" abaixo fica
  REVOGADO.
- ÍCONES E ATIVOS: o Rafael autoriza usar os ativos que já tem (C:\Windows\Win98Icons, cursores NFS, o que puser em
  Win97\assets_usuario\) — B-15 resolvida como "manter/usar os seus". O agente continua sem baixar ou extrair
  sozinho ativos proprietários de terceiros; onde faltar ícone, cria original no estilo 9x ou usa o pacote do
  Rafael.
(Texto original da Fase 5, mantido como histórico; vale só no que não conflitar com a decisão acima:)
Regras de ativos (direitos):
- Não baixe nem extraia ícones, sons, papéis de parede, logotipos ou
  binários proprietários de terceiros.
- Use só: (a) o que eu colocar em Win97\assets_usuario\; (b) o que já existe
  em Win97\ com origem registrada em docs\INVENTARIO-WIN97.md; (c) ativos
  ORIGINAIS criados por script no estilo da época (pixel art, paleta
  limitada, contorno chanfrado), sem bandeira, logotipo nem marca, e sem
  recriar um ícone específico de terceiros.
- Ativo de origem desconhecida e aparência de cópia proprietária: retire de
  uso (Classe B) e substitua por original.
Fonte única de verdade: Win97\tema\paleta.json define todas as cores do tema
(face de botão, realce, luz, sombra, sombra escura, janela, texto, título
ativo e inativo, menu, seleção, dica de ferramenta, área de trabalho).
Contraste de texto de pelo menos 4,5:1 e título ativo claramente distinto do
inativo. Superfícies em cinza muito escuro (faixa sugerida #202020 a #3A3A3A),
chanfro em cinza mais claro, área de trabalho em cor sólida. Todo o resto
(Registro, tema da barra de tarefas, console, tema do OBS, cor do Edge) é
GERADO dessa paleta.
Camadas, nativo primeiro. Eu aceito um processo ou serviço em segundo plano
SE o custo medido for baixo e não piorar jogo nem gravação:
 1. Nativa, zero processo: esquema de cores do sistema (HKCU\Control
    Panel\Colors); métricas de janela e fontes (HKCU\Control
    Panel\Desktop\WindowMetrics); cursores (HKCU\Control Panel\Cursors);
    esquema de sons (silencioso ou arquivos meus); efeitos visuais mínimos
    (sem animação, sem transparência, sem sombra); fundo sólido; ícones de
    sistema por sobrescrita conhecida no Registro (Shell Icons e DefaultIcon
    das associações: pastas, unidades, Lixeira, Este Computador, Rede, Painel
    de Controle e tipos de arquivo); tela de logon em cor sólida e sem tela de
    bloqueio, por política. Confirme cada chave em fonte antes de gravar.
 2. Quadros de janela 3D. Tente na ordem, com ponto de restauração e
    medição: (a) esquema de alto contraste personalizado com a paleta;
    (b) janelas sem estilo visual, por ferramenta leve e de origem verificada;
    (c) estilo visual próprio com SecureUxTheme. A documentação desse projeto
    diz que ele não modifica arquivos de sistema, não usa driver e é
    compatível com Secure Boot, mas um tema defeituoso pode causar loop de
    login: exija plano de recuperação testado (modo seguro e restauração do
    sistema) antes. Escolha o mais leve que dê quadros chanfrados nas janelas
    Win32 (Explorer, diálogos, Process Lasso, ParkControl, EaseUS, OBS).
 3. Shell: barra de tarefas clássica com RetroBar (Apache-2.0; Windows 7 a 11;
    tema próprio em XAML em %localappdata%\RetroBar\Themes, derivado da
    paleta) e menu Iniciar clássico com Open-Shell (MIT; Windows 7 a 11;
    skins e botão Iniciar personalizados, com rótulo de texto). Meça RAM, CPU
    e handles de cada processo e o tempo até a área de trabalho. Recuse o que
    piorar frames, DPC ou 1% low. Alternativas só se for preciso.
 4. Aplicativos com visual próprio: tema do OBS (arquivo gerado da paleta),
    Windows Terminal (esquema de cores e fonte), console do Windows (tabela de
    cores no Registro), Edge (cor por política), Shotcut e Notepad++ (tema
    escuro). A Steam tem interface própria e fica fora.
 5. Superfícies que o Windows não deixa tematizar (WinUI/UWP: Configurações,
    Calculadora, novo Gerenciador de Tarefas, novo Bloco de Notas, janelas
    rápidas de rede, volume e bateria, central de notificações). Para cada
    uma: use equivalente clássico existente (painéis do Painel de Controle,
    notepad.exe clássico se existir na build), desative (notificações,
    Widgets, pesquisa na barra) ou aceite a limitação e registre. O Process
    Lasso pode fazer o papel de lista de processos.
 6. Cobertura 100%: crie docs\COBERTURA-VISUAL.md com TODAS as superfícies e
    ícones: área de trabalho, ícones de sistema, pastas, unidades e tipos de
    arquivo registrados, Explorer (barras, painéis, listas, diálogos Abrir e
    Salvar), menus (inclusive de contexto), barra de tarefas, bandeja,
    relógio, Iniciar, janelas dos aplicativos instalados, diálogos de erro,
    cursores, sons, logon, protetor de tela (nenhum). Colunas: superfície |
    mecanismo | estado (Clássico, Parcial, Não tematizável) | prova (captura de
    tela ou item do roteiro manual) | custo | observação. Nenhum item fora.
 7. Reaplicador do tema: Win97\Reaplicar-Tema.ps1, idempotente, -DryRun por
    padrão, com RB_, sem acesso à rede e sem tarefa residente (sob demanda;
    uma tarefa de logon só se o custo medido for praticamente zero). Reaplica
    o tema depois de qualquer atualização manual do Windows ou em outro PC.
 8. Critério de rejeição: o tema inteiro não pode piorar frames perdidos,
    DPC nem 1% low. Proponha um limite de RAM em repouso com base no
    _baseline, registre o custo total dos processos residentes e o limite
    adotado.

FASE 6 - TESTE DE PONTA A PONTA
Automático (testes\Teste-E2E.ps1, somente leitura, resultado em tabela):
- Boot até a área de trabalho: tempos; nenhum erro novo crítico no log de
  eventos desde o boot; serviços automáticos que falharam; drivers com erro.
- Integridade: DISM ScanHealth e verificação do SFC sem reparo; nenhuma
  corrupção nova.
- Segurança: Defender ativo e assinaturas atualizadas; Tamper Protection
  ligado; exclusões auditadas; firewall ligado nos 3 perfis; UAC ligado
  (EnableLUA = 1); portas em escuta só as necessárias; conta local.
- Privacidade: conexões de saída em 10 min de repouso comparadas ao
  _baseline, por processo e destino; o que sobrar é explicado. Estado de cada
  política de coleta, localização, publicidade, conta Microsoft e
  notificações contra docs\TABELA-PRIVACIDADE.md.
- Internet e contas: DNS e HTTPS para Steam, YouTube, Sala do Futuro e EaseUS;
  Edge abre. Resultado por site (o login em si é manual).
- Estabilidade depois de 3 reinícios: nenhuma política, tema ou serviço
  voltou atrás (compare com o ESTADO); a política de atualização continua; a
  manutenção automática do Windows não reativou tarefa desativada.
- Reversão por amostragem: refaça o ciclo da regra 7 no módulo mais arriscado
  (serviços) e no tema.
- Resiliência: interrompa um script no meio e rode de novo: sem erro e sem
  efeito duplicado (idempotência e diário).
- Funcionamento básico: Explorer, Terminal e PowerShell, Bloco de Notas,
  Calculadora, Visualizador de Fotos, Edge, Steam (abre e permanece estável
  60 s sem falha no log), EaseUS, OBS (abre; log sem erro de captura nem de
  encoder), Shotcut, RPCS3 e PCSX2 (abrem e iniciam o Vulkan sem erro),
  GameSir Nexus e AntiMicroX.
Manual (docs\ROTEIRO-MANUAL.md, passo a passo, com o que anotar e onde salvar
em _metricas\manual\):
- LatencyMon: 10 min em repouso; 20 min de gameplay com gravação do OBS por
  perfil (x264 e AMF), mesma cena de God of War; log do OBS; frame time.
- Controles: GameSir G7 HE (Nexus) e T4 Nova Lite (AntiMicroX) reconhecidos,
  mapeamento correto, sem atraso perceptível; teclado e mouse.
- Need for Speed Underground 2, um jogo de ação rápida e um jogo de PS2 no
  emulador: abre, roda e grava sem frame perdido.
- Logins: Steam, EaseUS, YouTube e Sala do Futuro.
- Aparência: confira docs\COBERTURA-VISUAL.md na tela e anote o que destoa.
- Recuperação: se o tema usou SecureUxTheme, prove o plano de recuperação.
A fase só fecha se as métricas de prioridade 1 a 3 não piorarem contra o
"antes". Se piorarem, reverta o lote culpado (regra 9).

FASE 7 - PORTABILIDADE E REAPLICAÇÃO
- Confirme que nada nos perfis e scripts depende de ID, GUID ou caminho desta
  máquina (salvo o que for gerado na execução); suporte a caminhos com
  espaços e acentos e a outra letra de unidade (SSD USB).
- Detecção de hardware no início de cada módulo: se não for 5600G e Vega 7,
  pule os ajustes de APU e avise.
- Reaplicar-Tudo.ps1: -DryRun por padrão, Windows PowerShell 5.1, idempotente.
  Reaplica a Classe A (Registro, serviços, tarefas, tema, Edge) na ordem e
  informa divergências.
- docs\TABELA-PRIVACIDADE.md: tradução legível da configuração do O&O
  ShutUp10, para reaplicar sem depender do aplicativo.
- Clonar o sistema para SSD USB (EaseUS é dono de partição) e o primeiro boot
  em outro PC (drivers e ativação) ficam como passo a passo manual: só
  documente.
- Documente como atualizar o Windows manualmente (seção 9.1) e o que
  reaplicar depois.

FASE 8 - RELATÓRIO FINAL E ENTREGA
- Complete docs\RELATORIO-QUALIDADE.md: seção "Depois"; tabela antes x depois
  de TODAS as métricas (mediana e variação); o que foi aplicado por módulo;
  o que foi removido ou desativado; o que foi corrigido; as Decisões B com ID
  e passo a passo manual; o que foi rejeitado e por quê (PESQUISA e
  TABELA-REGISTRO); limitações honestas (superfícies não tematizáveis, itens
  que dependem de medição manual, riscos que restam); como reverter qualquer
  módulo; os roteiros manuais.
- Atualize o CLAUDE.md ("Estado atual", curto), o PROMPTS_CLAUDE_CODE.md se a
  ordem mudou e docs\INVENTARIO-FERRAMENTAS.md.
- Limpeza: remova a tarefa temporária de medição e arquivos temporários;
  guarde o ponto de restauração da linha de base e os 3 últimos; devolva
  SystemRestorePointCreationFrequency ao valor original.
- Rode tudo uma última vez. Faça commit no ramo "auditoria". Não junte ao
  ramo principal sem a minha frase de aprovação.

Ao fim de cada fase: resumo de até 10 linhas, commit, ESTADO atualizado.
Comece pela Fase 0. Com o backup em SIM e sem IMPEDIMENTO, siga em sequência
sem parar; com NÃO, pare ao fim da Fase 1.
---------- ATÉ AQUI ----------


PARA APROVAR O QUE FICOU ADIADO (CLASSE B)
------------------------------------------
Leia a seção "Decisões B" de docs\RELATORIO-QUALIDADE.md (ou
_logs\decisoes_adiadas.log). Para aprovar itens pelo ID, cole:

---------- COPIE A PARTIR DAQUI ----------
Aprovado B-03 e B-07. Antes de aplicar cada um: confirme o ponto de restauração, rode em -DryRun, mostre o diff, aplique, meça e prove a reversão. Se piorar frames perdidos ou DPC, reverta.
---------- ATÉ AQUI ----------

Se o modo auto bloquear a aplicação de um item que você aprovou por ID: abra
/permissions, aba "Recently denied", e aperte r nesse item.


PARA CONTINUAR DEPOIS DE REINÍCIO OU /clear
-------------------------------------------
Antes de reiniciar, o agente atualiza o ESTADO e para os workflows. Depois do
reinício: PowerShell como Administrador na pasta do projeto, e

   claude --effort ultracode --permission-mode auto

Depois cole:

---------- COPIE A PARTIR DAQUI ----------
Continue a auditoria de onde parou. Leia docs\PLANO-AUDITORIA.md (regras e fases), _auditoria\ESTADO.md (ponto exato), _logs\decisoes_adiadas.log e a seção "Estado atual" do CLAUDE.md. Confira se a tarefa temporária de medição pós-reinício rodou e leia a pasta _metricas\ do último lote antes de seguir. Sem perguntar, continue pela próxima etapa, respeitando as classes A, B e C.
---------- ATÉ AQUI ----------

Se a conversa chegar perto do auto-compact no meio da auditoria, cole, espere
terminar e depois digite /clear:

---------- COPIE A PARTIR DAQUI ----------
Pare num ponto seguro. Pare os workflows em andamento, atualize _auditoria\ESTADO.md (fase, lote, aplicado, pendente de reinício, próximo passo exato) e a seção "Estado atual" do CLAUDE.md. Faça commit no ramo auditoria.
---------- ATÉ AQUI ----------


FONTES DE PARTIDA (consultadas em 04/10/2026; a Fase 1 reverifica)
------------------------------------------------------------------
Claude Code: ultracode, esforço e desvio de modelo
  https://code.claude.com/docs/en/model-config
Claude Code: workflows dinâmicos (permissões, custo, retomada)
  https://code.claude.com/docs/en/workflows
Claude Code: modos de permissão (auto, Recently denied)
  https://code.claude.com/docs/en/permission-modes
Microsoft: jogos no Windows em 2025 e prioridades de 2026 (memória unificada
em APUs Ryzen, carga em segundo plano, Xbox Full Screen Experience)
  https://blogs.windows.com/windowsexperience/2025/12/09/windows-pc-gaming-in-2025-handheld-innovation-arm-progress-and-directx-advances/
Windows 11 25H2 contra Windows 10 em jogos (TechSpot, via TechRadar)
  https://www.techradar.com/computing/windows/windows-11-25h2-edges-ahead-of-windows-10-in-gaming-performance-testing-proves-newer-os-is-faster-but-theres-an-elephant-sized-bsod-in-the-room
RetroBar (barra de tarefas clássica, Apache-2.0)
  https://github.com/dremin/RetroBar
Open-Shell (menu Iniciar clássico, MIT)
  https://github.com/Open-Shell/Open-Shell-Menu
SecureUxTheme (estilos visuais personalizados; ler a seção de loop de login)
  https://github.com/namazso/SecureUxTheme
```

## Progresso

Ver `_auditoria\ESTADO.md`. Resultados de cada fase: `docs\RELATORIO-QUALIDADE.md`.