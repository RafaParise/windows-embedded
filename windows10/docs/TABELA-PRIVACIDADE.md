# Tabela de privacidade — camada do O&O ShutUp10 (CLAUDE.md 12 e 13.3)

> Entregável da auditoria (plano, Fases 6 e 7): a tradução legível da configuração do O&O ShutUp10 desta máquina,
> para conferir e reaplicar sem depender da memória de ninguém. **Fonte:** pesquisa R6
> (`_auditoria\trabalho\pesquisa_R6_oo_shutup10.md`, 07/10/2026 — catálogo do O&O 3.6.1135 lido do próprio programa,
> sem descompilar; estado conferido no Registro). Gerado por script a partir dela em 08/10/2026. **Nada desta tabela
> foi aplicado pela auditoria**: o dono da camada é o O&O (seção 12), e o que muda aqui é decisão sua (B-23, B-24).

## 1. Como está hoje (resumo)

- O O&O foi aplicado por você em **05/09/2026** (antes do projeto), com **todas** as 321 opções que existem nesta máquina
  ligadas — inclusive as que quebram coisa. A edição do arquivo `_baseline\oo_shutup10.cfg` é a **Premium** (estado em XML);
  ele **não** serve para "Importar" e o "Restaurar configurações iniciais" dele não volta ao padrão do Windows.
- Decisão da pesquisa para as 321: **267 APLICAR** (ficam como estão) e **54 EXCEÇÃO**. Das exceções, **38 estão aplicadas hoje** e só voltariam com uma linha "-" no `.cfg` (seção 3); as outras são da seção Windows
  Update (dono: módulo 05) ou de outro dono (Game Bar no módulo 10; SmartScreen B-13; login do Edge B-14/módulo 16).
- **A seção Windows Update do O&O não é usada** (CLAUDE.md 12.3, item 3): quem cuida é o módulo 05 (build fixada).
- **Reaplicar em outro PC (Fase 7):** `OOSU10.exe <arquivo.cfg> /quiet` como administrador, edição gratuita, com o
  `.cfg` da seção 5 (só as linhas "+") — o O&O cria o ponto de restauração dele. A edição Premium tem um serviço que
  reaplica sozinho e brigaria com os módulos 05, 10, 13 e 14: **não usar a "Proteção automática"**.

### Contagem por seção do O&O

| Seção | APLICAR | EXCEÇÃO |
|---|---|---|
| Histórico/Área de transf. | 4 | 2 |
| Privacidade de apps | 60 | 22 |
| Cortana | 10 | 0 |
| Edge (legado) | 11 | 1 |
| Jogos | 0 | 1 |
| Localização | 5 | 0 |
| Tela de bloqueio | 3 | 0 |
| Diversos | 13 | 2 |
| Dispositivos móveis | 4 | 0 |
| Edge (Chromium) | 83 | 10 |
| Privacidade | 23 | 2 |
| Pesquisa | 6 | 0 |
| Segurança | 8 | 1 |
| Sincronização | 7 | 0 |
| Barra de tarefas | 5 | 0 |
| Comportamento do usuário | 6 | 0 |
| Copilot & IA | 14 | 0 |
| Defender/SpyNet | 1 | 2 |
| Explorador | 4 | 1 |
| WINDOWS UPDATE | 0 | 10 |

## 2. Achados que afetam o uso (conferidos em 07–08/10/2026)

1. **OneDrive sem nuvem (B-24):** a Área de Trabalho e os Documentos ficam em `C:\Users\voce\OneDrive\...`, mas o
   OneDrive está bloqueado por política (`DisableFileSyncNGSC=1`), não está instalado e a conta foi desvinculada em
   07/05/2026. **Esses arquivos só existem neste disco** — a imagem do EaseUS é a única cópia deles.
2. **Captura de tela negada a programas de desktop** (`graphicsCaptureProgrammatic` e `graphicsCaptureWithoutBorder`,
   `NonPackaged=Deny` no HKCU): a cena "SyncMaster 733nw" do OBS usa **Captura de monitor (WGC)**. Se ela aparecer preta
   no OBS, a causa é esta (B-23). A captura de jogo do NFS U2 (gancho) gravou normal em 07/10 17:17.
3. **NCSI desligado** (`N001`) e **verificação de ativação desligada** (`M012`, licença MAK) — B-23.
4. **Câmera e microfone:** microfone liberado; câmera liberada para programas comuns (Edge) e negada para apps da Store.

## 3. Exceções aplicadas hoje — o que a auditoria recomenda (decisão B-23)

| Grupo | IDs do O&O | Recomendação | Por quê |
|---|---|---|---|
| Captura de tela por programas (OBS) | P071 P072 P073 P074 P075 P076 | **RECOMENDADO desfazer** | CLAUDE.md 1.2 (métrica 1) e 12.9: a "Captura de monitor" do OBS usa WGC; com "apps de desktop podem capturar a tela" negado, gravadores podem parar ou ficar pretos (issue 12827 do OBS). A captura de JOGO (gancho) não depende disso e funcionou em 07/10. |
| Indicador de conexão (NCSI) | N001 | **RECOMENDADO desfazer** | CLAUDE.md 13.3 ("acesso normal à internet"): sem a sonda ativa, o Windows pode mostrar "sem internet" falso; Store, Office e outros consultam esse estado (FAQ do NCSI, Microsoft). |
| Verificação online da ativação | M012 | **RECOMENDADO desfazer** | A licença aqui é VOLUME_MAK; o próprio O&O avisa que esta opção pode fazer a ativação falhar em licença por volume. Ganho de privacidade mínimo. |
| Controles, USB, serial e Bluetooth para apps da Store | P087 P088 P091 P092 P187 P188 P191 P192 S120 | **Recomendado SÓ se instalar o GameSir Nexus pela Store** | Apps da Store que falam com controle (o GameSir Nexus do G7 HE) param com HID/USB negados. Programas comuns (AntiMicroX, JBL, jogos, emuladores) não usam essa permissão. Hoje o GameSir Nexus não está instalado. |
| Câmera dos apps da Store | P034 P035 P112 P113 | **Escolha sua (manter negado é coerente)** | Os programas comuns (o Edge da Sala do Futuro) continuam com câmera liberada (NonPackaged=Allow). |
| Passkeys e Windows Hello (biometria) | P009 P086 P089 P186 P189 | **Escolha sua** | Só importa se você entra em sites com passkey ou no Windows com rosto/digital. Senha e PIN continuam. |
| Edge: salvar senhas novas e checagem de endereço digitado errado | E125 E127 E225 E227 | **Escolha sua** | Logins continuam funcionando (senhas digitadas); só o gerenciador de senhas do Edge não salva novas. |
| Edge: entrar no navegador a partir do site | E134 E234 | **Escolha sua** | O login no Edge já voltou (B-14). Isto é só o "entrar automaticamente no navegador quando entra no site". |
| Histórico da área de transferência (Win+V) | A004 A006 | **Escolha sua** | O módulo 13 grava AllowClipboardHistory=0; se quiser o Win+V, as duas camadas precisam mudar juntas (conflito de dono anotado). |
| Defender: nuvem (MAPS) e envio de amostras | S012 S013 | **Manter (seção 9.3, C-15)** | Você pediu o Defender "no mínimo indispensável"; a proteção local em tempo real continua ligada, com Tamper Protection. |
| SmartScreen do Windows | P016 | **É a decisão B-13** | Componente de segurança: só você decide (Classe B). |
| OneDrive | O001 | **É a decisão B-24** | Desbloquear sozinho não resolve: o OneDrive não está instalado e a conta foi desvinculada em 07/05/2026. |

**Arquivo pronto (não aplicado):** `decisoes\B23_oo_excecoes.cfg` — só as linhas "RECOMENDADO desfazer". Para aplicar,
como administrador: `C:\Ferramentas\WinOptimizador\OOSU10.exe "C:\Projetos\Windows 10 Embeeded\decisoes\B23_oo_excecoes.cfg" /quiet`
(o O&O cria ponto de restauração; o "-" desliga a proteção daquele ID; para voltar, a mesma linha com "+").

## 4. Tabela completa (321 opções desta máquina)

Colunas como na pesquisa R6: chave/valor = literal tirado do programa; "Rec. O&O" = recomendação (V verde, A amarelo,
R vermelho; n/d sem fonte); "Estado 05/09" = como estava no arquivo do O&O; ".cfg" = "+" aplicar, "-" desfazer, "omitir"
= outro dono. O valor exato (0/1/2) gravado em cada chave não é publicado pela O&O (lacuna da pesquisa).

| ID | Nome (pt-BR, do título oficial 3.6.1135) | Seção O&O | Chave/valor (literal do binário) | Rec. O&O | Estado 05/09 | Risco logins/Store/Game Bar/Edge SSO | Decisão | .cfg | Motivo |
|---|---|---|---|---|---|---|---|---|---|
| A001 | Desativar a gravação (feed) das atividades do usuário | Histórico/Área de transf. | `Pol\Windows\System · EnableActivityFeed` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| A002 | Desativar o armazenamento do histórico de atividades do usuário | Histórico/Área de transf. | `PublishUserActivities` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| A003 | Desativar o envio das atividades do usuário para a Microsoft | Histórico/Área de transf. | `UploadUserActivities` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| A004 | Desativar o histórico da área de transferência | Histórico/Área de transf. | `AllowClipboardHistory` | V* | true | Uso (área de transf.) | **EXCEÇÃO** | - | Histórico local da área de transferência deve ficar. Hoje desligado (também escrito pelo módulo 13). |
| A006 | Desativar o histórico da área de transferência | Histórico/Área de transf. | `SOFTWARE\Microsoft\Clipboard · EnableClipboardHistory` | V* | true | Uso (área de transf.) | **EXCEÇÃO** | - | Histórico local da área de transferência deve ficar. Hoje desligado (também escrito pelo módulo 13). |
| A005 | Desativar a transferência da área de transferência para outros dispositivos pela nuvem | Histórico/Área de transf. | `AllowCrossDeviceClipboard` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P107 | Negar aos apps o acesso às informações da conta (nome e foto) | Privacidade de apps | `ConsentStore\userAccountInformation` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P036 | Negar aos apps o acesso às informações da conta (nome e foto) | Privacidade de apps | `ConsentStore\userAccountInformation (outro escopo, HKLM/HKCU)` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P025 | Desativar o rastreamento, pelo Windows, dos apps iniciados | Privacidade de apps | `CV\Explorer\Advanced · Start_TrackProgs` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P023 | Negar aos apps o acesso a informações de diagnóstico | Privacidade de apps | `CV\DeviceAccess\Global\{2297E4E2-5DBE-466D-A12B-0F8286F0D9CA}` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P033 | Negar aos apps o acesso a informações de diagnóstico | Privacidade de apps | `ConsentStore\appDiagnostics` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P082 | Negar aos apps o acesso à IA generativa (modelos de IA do sistema) | Privacidade de apps | `Pol\Windows\AppPrivacy · LetAppsAccessGenerativeAI · LetAppsAccessSystemAIModels · ConsentStore\generativeAI · ConsentStore\systemAIModels` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P083 | Negar aos apps o acesso à IA generativa (modelos de IA do sistema) | Privacidade de apps | `Pol\Windows\AppPrivacy · LetAppsAccessGenerativeAI · LetAppsAccessSystemAIModels · ConsentStore\generativeAI · ConsentStore\systemAIModels (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P084 | Negar aos apps o acesso ao sensor de presença | Privacidade de apps | `LetAppsAccessHumanPresence · ConsentStore\humanPresence` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P085 | Negar aos apps o acesso ao sensor de presença | Privacidade de apps | `LetAppsAccessHumanPresence · ConsentStore\humanPresence (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P056 | Negar aos apps o acesso à localização do dispositivo | Privacidade de apps | `ConsentStore\location` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P057 | Negar aos apps o acesso à localização do dispositivo | Privacidade de apps | `ConsentStore\location (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P098 | Desativar a substituição de localização (usar a localização de uma conexão remota) | Privacidade de apps | `CV\CPSS\Store\UserLocationOverridePrivacySetting` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P112 | Negar aos apps o acesso à câmera | Privacidade de apps | `ConsentStore\webcam` | nV | true | OBS (mic/câm.) | **EXCEÇÃO** | - | Câmera dos apps (regra do dono). Hoje BLOQUEADA (ConsentStore\webcam=Deny). |
| P034 | Negar aos apps o acesso à câmera | Privacidade de apps | `ConsentStore\webcam (outro escopo, HKLM/HKCU)` | nV | true | OBS (mic/câm.) | **EXCEÇÃO** | - | Câmera dos apps (regra do dono). Hoje BLOQUEADA (ConsentStore\webcam=Deny). |
| P113 | Negar aos apps o acesso ao microfone | Privacidade de apps | `ConsentStore\microphone` | nV | true | OBS (mic/câm.) | **EXCEÇÃO** | - | Microfone: o OBS grava o headset. Hoje liberado (Allow, módulo 13). |
| P035 | Negar aos apps o acesso ao microfone | Privacidade de apps | `ConsentStore\microphone (outro escopo, HKLM/HKCU)` | nV | true | OBS (mic/câm.) | **EXCEÇÃO** | - | Microfone: o OBS grava o headset. Hoje liberado (Allow, módulo 13). |
| P062 | Negar aos apps a ativação por voz | Privacidade de apps | `SOFTWARE\Microsoft\Speech_OneCore\Settings\VoiceActivation\UserPreferenceForAllApps · AgentActivationEnabled` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P063 | Negar aos apps a ativação por voz com o dispositivo bloqueado | Privacidade de apps | `AgentActivationOnLockScreenEnabled` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P081 | Desativar o app padrão do botão do headset (reabrir o último assistente de voz) | Privacidade de apps | `AgentActivationLastUsed` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P019 | Negar aos apps o acesso às notificações | Privacidade de apps | `CV\DeviceAccess\Global\{52079E78-A92B-413F-B213-E8FE35712E72}` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P047 | Negar aos apps o acesso às notificações | Privacidade de apps | `ConsentStore\userNotificationListener` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P048 | Negar aos apps o acesso a dados de movimento | Privacidade de apps | `ConsentStore\activity` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P049 | Negar aos apps o acesso a dados de movimento | Privacidade de apps | `ConsentStore\activity (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P120 | Negar aos apps o acesso aos contatos | Privacidade de apps | `ConsentStore\contacts` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P037 | Negar aos apps o acesso aos contatos | Privacidade de apps | `ConsentStore\contacts (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P111 | Negar aos apps o acesso ao calendário | Privacidade de apps | `ConsentStore\appointments` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P038 | Negar aos apps o acesso ao calendário | Privacidade de apps | `ConsentStore\appointments (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P050 | Negar aos apps o acesso a chamadas telefônicas | Privacidade de apps | `ConsentStore\phoneCall` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P051 | Negar aos apps o acesso a chamadas telefônicas | Privacidade de apps | `ConsentStore\phoneCall (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P118 | Negar aos apps o acesso ao histórico de chamadas | Privacidade de apps | `ConsentStore\phoneCallHistory` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P039 | Negar aos apps o acesso ao histórico de chamadas | Privacidade de apps | `ConsentStore\phoneCallHistory (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P021 | Negar aos apps o acesso ao e-mail | Privacidade de apps | `CV\DeviceAccess\Global\{9231CB4C-BF57-4AF3-8C55-FDA7BFCC04C5} · ConsentStore\email` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P040 | Negar aos apps o acesso ao e-mail | Privacidade de apps | `CV\DeviceAccess\Global\{9231CB4C-BF57-4AF3-8C55-FDA7BFCC04C5} · ConsentStore\email (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P022 | Negar aos apps o acesso às tarefas | Privacidade de apps | `CV\DeviceAccess\Global\{E390DF20-07DF-446D-B962-F5C953062741} · ConsentStore\userDataTasks` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P041 | Negar aos apps o acesso às tarefas | Privacidade de apps | `CV\DeviceAccess\Global\{E390DF20-07DF-446D-B962-F5C953062741} · ConsentStore\userDataTasks (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P114 | Negar aos apps o acesso às mensagens | Privacidade de apps | `ConsentStore\chat` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P042 | Negar aos apps o acesso às mensagens | Privacidade de apps | `ConsentStore\chat (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P052 | Negar aos apps o controle dos rádios sem fio (ligar/desligar Wi-Fi e Bluetooth) | Privacidade de apps | `ConsentStore\radios` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P053 | Negar aos apps o controle dos rádios sem fio (ligar/desligar Wi-Fi e Bluetooth) | Privacidade de apps | `ConsentStore\radios (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P054 | Negar aos apps a comunicação com dispositivos não pareados | Privacidade de apps | `ConsentStore\bluetoothSync` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P055 | Negar aos apps a comunicação com dispositivos não pareados | Privacidade de apps | `ConsentStore\bluetoothSync (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P029 | Negar aos apps o acesso à biblioteca Documentos | Privacidade de apps | `ConsentStore\documentsLibrary` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P043 | Negar aos apps o acesso à biblioteca Documentos | Privacidade de apps | `ConsentStore\documentsLibrary (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P030 | Negar aos apps o acesso à biblioteca Imagens | Privacidade de apps | `ConsentStore\picturesLibrary` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P044 | Negar aos apps o acesso à biblioteca Imagens | Privacidade de apps | `ConsentStore\picturesLibrary (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P031 | Negar aos apps o acesso à biblioteca Vídeos | Privacidade de apps | `ConsentStore\videosLibrary` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P045 | Negar aos apps o acesso à biblioteca Vídeos | Privacidade de apps | `ConsentStore\videosLibrary (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P032 | Negar aos apps o acesso amplo ao sistema de arquivos | Privacidade de apps | `ConsentStore\broadFileSystemAccess` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P046 | Negar aos apps o acesso amplo ao sistema de arquivos | Privacidade de apps | `ConsentStore\broadFileSystemAccess (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P058 | Negar aos apps a "tecnologia sem fio" (capacidade de dados móveis) | Privacidade de apps | `ConsentStore\cellularData` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P059 | Negar aos apps a "tecnologia sem fio" (capacidade de dados móveis) | Privacidade de apps | `ConsentStore\cellularData (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P060 | Negar aos apps o rastreamento ocular | Privacidade de apps | `ConsentStore\gazeInput` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P061 | Negar aos apps o rastreamento ocular | Privacidade de apps | `ConsentStore\gazeInput (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P071 | Impedir que apps capturem a tela ou janelas | Privacidade de apps | `ConsentStore\graphicsCaptureProgrammatic` | n/d | true | OBS | **EXCEÇÃO** | - | Captura de tela/janela: pode quebrar a Captura de Janela/Tela do OBS (Windows Graphics Capture) ou deixar a borda amarela. Hoje Deny. |
| P072 | Impedir que apps capturem a tela ou janelas | Privacidade de apps | `ConsentStore\graphicsCaptureProgrammatic (outro escopo, HKLM/HKCU)` | n/d | true | OBS | **EXCEÇÃO** | - | Captura de tela/janela: pode quebrar a Captura de Janela/Tela do OBS (Windows Graphics Capture) ou deixar a borda amarela. Hoje Deny. |
| P073 | Impedir que apps de desktop capturem a tela ou janelas | Privacidade de apps | `ConsentStore\graphicsCaptureProgrammatic\NonPackaged` | n/d | true | OBS | **EXCEÇÃO** | - | Captura de tela/janela: pode quebrar a Captura de Janela/Tela do OBS (Windows Graphics Capture) ou deixar a borda amarela. Hoje Deny. |
| P074 | Impedir que apps capturem sem a borda amarela de captura | Privacidade de apps | `ConsentStore\graphicsCaptureWithoutBorder` | n/d | true | OBS | **EXCEÇÃO** | - | Captura de tela/janela: pode quebrar a Captura de Janela/Tela do OBS (Windows Graphics Capture) ou deixar a borda amarela. Hoje Deny. |
| P075 | Impedir que apps capturem sem a borda amarela de captura | Privacidade de apps | `ConsentStore\graphicsCaptureWithoutBorder (outro escopo, HKLM/HKCU)` | n/d | true | OBS | **EXCEÇÃO** | - | Captura de tela/janela: pode quebrar a Captura de Janela/Tela do OBS (Windows Graphics Capture) ou deixar a borda amarela. Hoje Deny. |
| P076 | Impedir que apps de desktop capturem sem a borda amarela de captura | Privacidade de apps | `ConsentStore\graphicsCaptureWithoutBorder\NonPackaged` | n/d | true | OBS | **EXCEÇÃO** | - | Captura de tela/janela: pode quebrar a Captura de Janela/Tela do OBS (Windows Graphics Capture) ou deixar a borda amarela. Hoje Deny. |
| P077 | Negar aos apps o acesso à biblioteca Músicas | Privacidade de apps | `ConsentStore\musicLibrary` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P078 | Negar aos apps o acesso à biblioteca Músicas | Privacidade de apps | `ConsentStore\musicLibrary (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P079 | Negar aos apps o acesso à pasta Downloads | Privacidade de apps | `ConsentStore\downloadsFolder` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P080 | Negar aos apps o acesso à pasta Downloads | Privacidade de apps | `ConsentStore\downloadsFolder (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P024 | Proibir apps de rodar em segundo plano | Privacidade de apps | `CV\BackgroundAccessApplications · GlobalUserDisabled` | nV | true | Game Bar (baixo) | **APLICAR** | + | Já aplicado também pela política do módulo 13 (LetAppsRunInBackground=2). Se o Game Bar voltar e perder widgets/convites, liberar só ele. |
| P086 | Negar a apps e sites o uso das chaves de acesso (passkeys) | Privacidade de apps | `ConsentStore\passkeys` | n/d | true | Logins | **EXCEÇÃO** | - | Passkeys: O&O diz que o login com passkey deixa de funcionar — logins de sites. Hoje Deny. |
| P186 | Negar a apps e sites o uso das chaves de acesso (passkeys) | Privacidade de apps | `ConsentStore\passkeys (outro escopo, HKLM/HKCU)` | n/d | true | Logins | **EXCEÇÃO** | - | Passkeys: O&O diz que o login com passkey deixa de funcionar — logins de sites. Hoje Deny. |
| P089 | Negar a apps e sites a lista de passkeys guardadas | Privacidade de apps | `ConsentStore\passkeysEnumeration` | n/d | true | Logins | **EXCEÇÃO** | - | Passkeys: O&O diz que o login com passkey deixa de funcionar — logins de sites. Hoje Deny. |
| P189 | Negar a apps e sites a lista de passkeys guardadas | Privacidade de apps | `ConsentStore\passkeysEnumeration (outro escopo, HKLM/HKCU)` | n/d | true | Logins | **EXCEÇÃO** | - | Passkeys: O&O diz que o login com passkey deixa de funcionar — logins de sites. Hoje Deny. |
| P087 | Negar aos apps o acesso a dispositivos Bluetooth | Privacidade de apps | `ConsentStore\bluetooth` | n/d | true | Controles | **EXCEÇÃO** | - | Bluetooth/HID/serial/USB para apps: o O&O avisa que apps de controle param (GameSir Nexus, 12.8 — hoje não instalado). Hoje Deny. |
| P187 | Negar aos apps o acesso a dispositivos Bluetooth | Privacidade de apps | `ConsentStore\bluetooth (outro escopo, HKLM/HKCU)` | n/d | true | Controles | **EXCEÇÃO** | - | Bluetooth/HID/serial/USB para apps: o O&O avisa que apps de controle param (GameSir Nexus, 12.8 — hoje não instalado). Hoje Deny. |
| P088 | Negar aos apps o acesso a dispositivos HID (controles e outros periféricos de entrada) | Privacidade de apps | `ConsentStore\humanInterfaceDevice` | n/d | true | Controles | **EXCEÇÃO** | - | Bluetooth/HID/serial/USB para apps: o O&O avisa que apps de controle param (GameSir Nexus, 12.8 — hoje não instalado). Hoje Deny. |
| P188 | Negar aos apps o acesso a dispositivos HID (controles e outros periféricos de entrada) | Privacidade de apps | `ConsentStore\humanInterfaceDevice (outro escopo, HKLM/HKCU)` | n/d | true | Controles | **EXCEÇÃO** | - | Bluetooth/HID/serial/USB para apps: o O&O avisa que apps de controle param (GameSir Nexus, 12.8 — hoje não instalado). Hoje Deny. |
| P090 | Negar aos apps o acesso a sensores personalizados | Privacidade de apps | `ConsentStore\sensors.custom` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P190 | Negar aos apps o acesso a sensores personalizados | Privacidade de apps | `ConsentStore\sensors.custom (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P091 | Negar aos apps o acesso a portas seriais | Privacidade de apps | `ConsentStore\serialCommunication` | n/d | true | Controles | **EXCEÇÃO** | - | Bluetooth/HID/serial/USB para apps: o O&O avisa que apps de controle param (GameSir Nexus, 12.8 — hoje não instalado). Hoje Deny. |
| P191 | Negar aos apps o acesso a portas seriais | Privacidade de apps | `ConsentStore\serialCommunication (outro escopo, HKLM/HKCU)` | n/d | true | Controles | **EXCEÇÃO** | - | Bluetooth/HID/serial/USB para apps: o O&O avisa que apps de controle param (GameSir Nexus, 12.8 — hoje não instalado). Hoje Deny. |
| P092 | Negar aos apps o acesso direto a dispositivos USB | Privacidade de apps | `ConsentStore\usb` | n/d | true | Controles | **EXCEÇÃO** | - | Bluetooth/HID/serial/USB para apps: o O&O avisa que apps de controle param (GameSir Nexus, 12.8 — hoje não instalado). Hoje Deny. |
| P192 | Negar aos apps o acesso direto a dispositivos USB | Privacidade de apps | `ConsentStore\usb (outro escopo, HKLM/HKCU)` | n/d | true | Controles | **EXCEÇÃO** | - | Bluetooth/HID/serial/USB para apps: o O&O avisa que apps de controle param (GameSir Nexus, 12.8 — hoje não instalado). Hoje Deny. |
| P093 | Negar aos apps a leitura de informações de redes Wi-Fi | Privacidade de apps | `ConsentStore\wifiData` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P193 | Negar aos apps a leitura de informações de redes Wi-Fi | Privacidade de apps | `ConsentStore\wifiData (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P094 | Negar aos apps conexões Wi-Fi Direct | Privacidade de apps | `ConsentStore\wiFiDirect` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P194 | Negar aos apps conexões Wi-Fi Direct | Privacidade de apps | `ConsentStore\wiFiDirect (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C012 | Desativar e redefinir a Cortana | Cortana | `CV\Windows Search · CortanaConsent` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C002 | Desativar a personalização de entrada (escrita, digitação, contatos) | Cortana | `SOFTWARE\Microsoft\Personalization\Settings · AcceptedPrivacyPolicy · SOFTWARE\Microsoft\InputPersonalization · RestrictImplicitInkCollection · RestrictImplicitTextCollection · SOFTWARE\Microsoft\InputPersonalization\TrainedDataStore · HarvestContacts` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C013 | Desativar o reconhecimento de fala online | Cortana | `Pol\InputPersonalization · AllowInputPersonalization` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C007 | Impedir que Cortana e a Pesquisa usem a localização | Cortana | `AllowSearchToUseLocation` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C008 | Desativar a pesquisa na web pela Pesquisa do Windows | Cortana | `DisableWebSearch` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C009 | Não exibir resultados da web na Pesquisa | Cortana | `ConnectedSearchUseWeb` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C010 | Desativar download e atualização dos modelos de reconhecimento e síntese de fala | Cortana | `SOFTWARE\Microsoft\Speech_OneCore\Preferences · ModelDownloadAllowed` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C011 | Desativar a pesquisa na nuvem | Cortana | `AllowCloudSearch` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C014 | Desativar a Cortana sobre a tela de bloqueio | Cortana | `AllowCortanaAboveLock` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C015 | Desativar os destaques da pesquisa na barra de tarefas | Cortana | `EnableDynamicContentInWSB` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E001 | Desativar o rastreamento na web (enviar "Do Not Track") | Edge (legado) | `SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppContainer\Storage\microsoft.microsoftedge_8wekyb3d8bbwe\MicrosoftEdge\Main · DoNotTrack` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E002 | Desativar a previsão de página | Edge (legado) | `SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppContainer\Storage\microsoft.microsoftedge_8wekyb3d8bbwe\MicrosoftEdge\FlipAhead · FPEnabled` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E003 | Desativar sugestões de pesquisa e de sites | Edge (legado) | `ShowSearchSuggestionsGlobal` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E008 | Desativar a Cortana no Edge | Edge (legado) | `SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppContainer\Storage\microsoft.microsoftedge_8wekyb3d8bbwe\MicrosoftEdge\ServiceUI · EnableCortana` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E007 | Desativar o autocompletar de endereços na barra de endereços | Edge (legado) | `SOFTWARE\Microsoft\PolicyManager\current\device\Browser · AllowAddressBarDropdown` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E010 | Desativar a exibição do histórico de pesquisa | Edge (legado) | `SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppContainer\Storage\microsoft.microsoftedge_8wekyb3d8bbwe\MicrosoftEdge\ServiceUI\ShowSearchHistory` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E009 | Desativar sugestões de formulário | Edge (legado) | `Use FormSuggest` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E004 | Impedir que sites salvem licenças de mídia protegida no PC | Edge (legado) | `SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppContainer\Storage\microsoft.microsoftedge_8wekyb3d8bbwe\MicrosoftEdge\Privacy · EnableEncryptedMediaExtensions` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E005 | Não otimizar os resultados da pesquisa da barra de tarefas para leitor de tela | Edge (legado) | `OptimizeWindowsSearchResultsForScreenReaders` | A* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E013 | Desativar a pré-inicialização do Edge em segundo plano | Edge (legado) | `Pol\MicrosoftEdge\Main · AllowPrelaunch` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E014 | Desativar o pré-carregamento da página inicial e da nova guia | Edge (legado) | `Pol\MicrosoftEdge\TabPreloader · AllowTabPreloading` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E006 | Desativar o filtro SmartScreen | Edge (legado) | `SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppContainer\Storage\microsoft.microsoftedge_8wekyb3d8bbwe\MicrosoftEdge\PhishingFilter · EnabledV9` | R* | true | Segurança | **EXCEÇÃO** | omitir | SmartScreen do Edge = decisão B-13 (hoje SmartScreenEnabled=0). |
| G001 | Desativar o Xbox Game Bar e o Game DVR | Jogos | `Software\Microsoft\Windows\CurrentVersion\GameDVR · AppCaptureEnabled · System\GameConfigStore · GameDVR_Enabled · Pol\Windows\GameDVR · AllowGameDVR` | n/d | true | Game Bar | **EXCEÇÃO** | omitir | Game Bar na lista de preservação (4.1). As 3 chaves (AppCaptureEnabled, GameDVR_Enabled, AllowGameDVR) já são do módulo 10. |
| L001 | Desativar a localização do sistema | Localização | `Pol\Windows\LocationAndSensors · DisableLocation · DisableWindowsLocationProvider` | V | true | nenhum | **APLICAR** | + | O&O: pode quebrar o agendamento automático da Luz Noturna. |
| L003 | Desativar a localização por scripts | Localização | `DisableLocationScripting` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| L004 | Desativar sensores de localização e de orientação | Localização | `DisableSensors` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| L005 | Desativar o Serviço de Geolocalização do Windows | Localização | `SYSTEM\CurrentControlSet\Services\lfsvc · Start · SOFTWARE\Microsoft\Windows NT\CurrentVersion\Sensor\Overrides\{BFA794E4-F964-4FDB-90F6-51056BFE4B44} · SensorPermissionState` | nV | true | nenhum | **APLICAR** | + | Desativa o serviço lfsvc (hoje Disabled). |
| L008 | Desativar o Localizar Meu Dispositivo | Localização | `Pol\FindMyDevice · AllowFindMyDevice` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| K001 | Desativar o Windows Spotlight | Tela de bloqueio | `CV\ContentDeliveryManager · RotatingLockScreenEnabled` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| K002 | Desativar curiosidades, dicas e truques na tela de bloqueio | Tela de bloqueio | `RotatingLockScreenOverlayEnabled · SubscribedContent-338387Enabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| K005 | Desativar notificações na tela de bloqueio | Tela de bloqueio | `CV\Notifications\Settings · NOC_GLOBAL_SETTING_ALLOW_TOASTS_ABOVE_LOCK` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M022 | Desativar os lembretes de feedback | Diversos | `Pol\Windows\DataCollection · DoNotShowFeedbackNotifications` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M001 | Desativar os lembretes de feedback | Diversos | `SOFTWARE\Microsoft\Siuf\Rules · NumberOfSIUFInPeriod · PeriodInNanoSeconds` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M004 | Desativar a instalação automática de apps recomendados da Store | Diversos | `SilentInstalledAppsEnabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M005 | Desativar dicas, truques e sugestões ao usar o Windows | Diversos | `SoftLandingEnabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M024 | Desativar o diagnóstico do Windows Media Player | Diversos | `SOFTWARE\Microsoft\MediaPlayer\Preferences · UsageTracking` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M012 | Desativar a ativação/validação online do KMS (NoGenTicket) | Diversos | `Pol\Windows NT\CurrentVersion\Software Protection Platform · NoGenTicket` | A* | true | Ativação | **EXCEÇÃO** | - | Validação online da ativação (NoGenTicket). FAQ O&O: pode falhar a ativação em licença por volume; aqui a licença é MAK. Hoje = 1. |
| M013 | Desativar download e atualização automática dos mapas | Diversos | `Pol\Windows\Maps · AutoDownloadAndUpdateMapData` | A* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M014 | Desativar o tráfego não solicitado na página de mapas offline | Diversos | `AllowUntriggeredNetworkTrafficOnSettingsPage` | A* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M026 | Desativar a Assistência Remota para este computador | Diversos | `Pol\Windows NT\Terminal Services · fAllowToGetHelp` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M027 | Desativar conexões remotas para este computador (Área de Trabalho Remota) | Diversos | `SYSTEM\CurrentControlSet\Control\Terminal Server · fDenyTSConnections` | n/d | true | nenhum | **APLICAR** | + | Bloqueia Área de Trabalho Remota (hoje fDenyTSConnections=1). |
| M028 | Desativar o ícone de informações do Windows Spotlight na área de trabalho | Diversos | `CV\Explorer\HideDesktopIcons\NewStartPanel · {2cc5ca98-6485-489a-920e-b3e88a6ccce3}` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M032 | Desativar recomendações do menu Iniciar (dicas, atalhos, apps novos) | Diversos | `Start_IrisRecommendations` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M033 | Desativar notificações de conta no menu Iniciar | Diversos | `Start_AccountNotifications` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M034 | Desativar notificações de conta no app Configurações | Diversos | `CV\SystemSettings\AccountNotifications · EnableAccountNotifications` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| D001 | Desativar o acesso a dispositivos móveis | Dispositivos móveis | `CV\Mobility · CrossDeviceEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| D002 | Desativar o app Vincular ao Celular (Phone Link) | Dispositivos móveis | `PhoneLinkEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| D003 | Desativar sugestões de uso de celular com o Windows | Dispositivos móveis | `OptedIn` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| D104 | Desativar a conexão do PC com celulares | Dispositivos móveis | `EnableMmx` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| N001 | Desativar o Indicador de Status de Conectividade de Rede (NCSI) | Diversos | `SYSTEM\CurrentControlSet\Services\NlaSvc\Parameters\Internet · EnableActiveProbing · DnsOverHttpsMode · automatic` | nV | true | Store/logins (rede) | **EXCEÇÃO** | - | NCSI (NlaSvc, 4.3): apps (Store, Office, OneDrive) podem achar que não há internet. Hoje EnableActiveProbing=0. |
| E101 | Desativar o rastreamento na web (enviar "Do Not Track") | Edge (Chromium) | `Pol\Edge\ConfigureDoNotTrack` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E201 | Desativar o rastreamento na web (enviar "Do Not Track") | Edge (Chromium) | `Pol\Edge\ConfigureDoNotTrack (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E115 | Impedir que sites verifiquem formas de pagamento salvas | Edge (Chromium) | `Pol\Edge\PaymentMethodQueryEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E215 | Impedir que sites verifiquem formas de pagamento salvas | Edge (Chromium) | `Pol\Edge\PaymentMethodQueryEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E118 | Desativar a personalização de publicidade, pesquisa e notícias | Edge (Chromium) | `Pol\Edge\PersonalizationReportingEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E218 | Desativar a personalização de publicidade, pesquisa e notícias | Edge (Chromium) | `Pol\Edge\PersonalizationReportingEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E107 | Desativar o autocompletar de endereços na barra de endereços | Edge (Chromium) | `Pol\Edge\AddressBarMicrosoftSearchInBingProviderEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E207 | Desativar o autocompletar de endereços na barra de endereços | Edge (Chromium) | `Pol\Edge\AddressBarMicrosoftSearchInBingProviderEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E111 | Desativar o botão de feedback na barra de ferramentas | Edge (Chromium) | `Policies\Microsoft\Edge\UserFeedbackAllowed` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E211 | Desativar o botão de feedback na barra de ferramentas | Edge (Chromium) | `Policies\Microsoft\Edge\UserFeedbackAllowed` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E112 | Desativar salvar e preencher dados de cartão de crédito | Edge (Chromium) | `Policies\Microsoft\Edge\AutofillCreditCardEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E212 | Desativar salvar e preencher dados de cartão de crédito | Edge (Chromium) | `Policies\Microsoft\Edge\AutofillCreditCardEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E109 | Desativar sugestões de formulário | Edge (Chromium) | `Pol\Edge\AutofillAddressEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E209 | Desativar sugestões de formulário | Edge (Chromium) | `Pol\Edge\AutofillAddressEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E121 | Desativar sugestões de provedores locais | Edge (Chromium) | `Pol\Edge\LocalProvidersEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E221 | Desativar sugestões de provedores locais | Edge (Chromium) | `Pol\Edge\LocalProvidersEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E103 | Desativar sugestões de pesquisa e de sites | Edge (Chromium) | `Pol\Edge\SearchSuggestEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E203 | Desativar sugestões de pesquisa e de sites | Edge (Chromium) | `Pol\Edge\SearchSuggestEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E123 | Desativar o assistente de compras | Edge (Chromium) | `Pol\Edge\EdgeShoppingAssistantEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E223 | Desativar o assistente de compras | Edge (Chromium) | `Pol\Edge\EdgeShoppingAssistantEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E124 | Desativar a barra do Edge (barra de pesquisa na área de trabalho) | Edge (Chromium) | `Pol\Edge\WebWidgetAllowed · SearchbarAllowed` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E224 | Desativar a barra do Edge (barra de pesquisa na área de trabalho) | Edge (Chromium) | `Pol\Edge\WebWidgetAllowed · SearchbarAllowed (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E128 | Desativar a barra lateral do Edge | Edge (Chromium) | `Pol\Edge\HubsSidebarEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E228 | Desativar a barra lateral do Edge | Edge (Chromium) | `Pol\Edge\HubsSidebarEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E130 | Desativar a verificação ortográfica aprimorada | Edge (Chromium) | `Pol\Edge\MicrosoftEditorProofingEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E230 | Desativar a verificação ortográfica aprimorada | Edge (Chromium) | `Pol\Edge\MicrosoftEditorProofingEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E132 | Ocultar a tela de primeira execução e a animação inicial | Edge (Chromium) | `Pol\Edge\HideFirstRunExperience` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E232 | Ocultar a tela de primeira execução e a animação inicial | Edge (Chromium) | `Pol\Edge\HideFirstRunExperience (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E133 | Desativar experiências e recomendações "Spotlight" | Edge (Chromium) | `Pol\Edge\SpotlightExperiencesAndRecommendationsEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E233 | Desativar experiências e recomendações "Spotlight" | Edge (Chromium) | `Pol\Edge\SpotlightExperiencesAndRecommendationsEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E134 | Desativar o login automático do site para o navegador | Edge (Chromium) | `Pol\Edge\WebToBrowserSignInEnabled` | n/d | true | Edge SSO/login | **EXCEÇÃO** | - | Login automático site→navegador (família login/SSO do Edge, B-14). Impacto baixo; na dúvida, fora. Hoje = 0. |
| E234 | Desativar o login automático do site para o navegador | Edge (Chromium) | `Pol\Edge\WebToBrowserSignInEnabled (outro escopo, HKLM/HKCU)` | n/d | true | Edge SSO/login | **EXCEÇÃO** | - | Login automático site→navegador (família login/SSO do Edge, B-14). Impacto baixo; na dúvida, fora. Hoje = 0. |
| E135 | Desativar o Bing Chat na nova guia | Edge (Chromium) | `Pol\Edge\NewTabPageBingChatEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E235 | Desativar o Bing Chat na nova guia | Edge (Chromium) | `Pol\Edge\NewTabPageBingChatEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E136 | Desativar o conteúdo da nova guia | Edge (Chromium) | `Pol\Edge\NewTabPageContentEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E236 | Desativar o conteúdo da nova guia | Edge (Chromium) | `Pol\Edge\NewTabPageContentEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E137 | Desativar temas gerados por IA | Edge (Chromium) | `Pol\Edge\AIGenThemesEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E237 | Desativar temas gerados por IA | Edge (Chromium) | `Pol\Edge\AIGenThemesEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E138 | Desativar as APIs de IA embutidas para sites | Edge (Chromium) | `Pol\Edge\BuiltInAIAPIsEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E238 | Desativar as APIs de IA embutidas para sites | Edge (Chromium) | `Pol\Edge\BuiltInAIAPIsEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E139 | Desativar o recurso "Compose" (escrita com IA) embutido | Edge (Chromium) | `Pol\Edge\ComposeInlineEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E239 | Desativar o recurso "Compose" (escrita com IA) embutido | Edge (Chromium) | `Pol\Edge\ComposeInlineEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E140 | Impedir o Copilot de acessar o conteúdo da página | Edge (Chromium) | `Pol\Edge\CopilotPageContext` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E240 | Impedir o Copilot de acessar o conteúdo da página | Edge (Chromium) | `Pol\Edge\CopilotPageContext (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E141 | Desativar os pedidos para tornar o Edge o navegador padrão | Edge (Chromium) | `Pol\Edge\DefaultBrowserSettingEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E241 | Desativar os pedidos para tornar o Edge o navegador padrão | Edge (Chromium) | `Pol\Edge\DefaultBrowserSettingEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E142 | Desativar as campanhas de navegador padrão | Edge (Chromium) | `Pol\Edge\DefaultBrowserSettingsCampaignEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E242 | Desativar as campanhas de navegador padrão | Edge (Chromium) | `Pol\Edge\DefaultBrowserSettingsCampaignEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E143 | Desativar a coleta de dados de diagnóstico do Edge | Edge (Chromium) | `Pol\Edge\DiagnosticData` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E243 | Desativar a coleta de dados de diagnóstico do Edge | Edge (Chromium) | `Pol\Edge\DiagnosticData (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E144 | Desativar o assistente de compras | Edge (Chromium) | `Policies\Microsoft\Edge\EdgeShoppingAssistantEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E244 | Desativar o assistente de compras | Edge (Chromium) | `Policies\Microsoft\Edge\EdgeShoppingAssistantEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E145 | Ocultar o ícone do Microsoft 365 Copilot Chat | Edge (Chromium) | `Pol\Edge\Microsoft365CopilotChatIconEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E245 | Ocultar o ícone do Microsoft 365 Copilot Chat | Edge (Chromium) | `Pol\Edge\Microsoft365CopilotChatIconEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E146 | Ocultar o Microsoft Rewards | Edge (Chromium) | `Pol\Edge\ShowMicrosoftRewards` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E246 | Ocultar o Microsoft Rewards | Edge (Chromium) | `Pol\Edge\ShowMicrosoftRewards (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E147 | Desativar recomendações nas configurações | Edge (Chromium) | `Pol\Edge\ShowRecommendationsEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E247 | Desativar recomendações nas configurações | Edge (Chromium) | `Pol\Edge\ShowRecommendationsEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E148 | Desativar os serviços de guias baseados na nuvem | Edge (Chromium) | `Pol\Edge\TabServicesEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E248 | Desativar os serviços de guias baseados na nuvem | Edge (Chromium) | `Pol\Edge\TabServicesEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E149 | Desativar a previsão de texto em formulários | Edge (Chromium) | `Pol\Edge\TextPredictionEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E249 | Desativar a previsão de texto em formulários | Edge (Chromium) | `Pol\Edge\TextPredictionEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E150 | Desativar a pesquisa visual | Edge (Chromium) | `Pol\Edge\VisualSearchEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E250 | Desativar a pesquisa visual | Edge (Chromium) | `Pol\Edge\VisualSearchEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E151 | Desativar a pesquisa no histórico com IA | Edge (Chromium) | `Pol\Edge\EdgeHistoryAISearchEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E251 | Desativar a pesquisa no histórico com IA | Edge (Chromium) | `Pol\Edge\EdgeHistoryAISearchEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E156 | Desativar o Edge Secure Network (VPN embutida) | Edge (Chromium) | `Pol\Edge\EdgeSecureNetworkEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E256 | Desativar o Edge Secure Network (VPN embutida) | Edge (Chromium) | `Pol\Edge\EdgeSecureNetworkEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E152 | Deixar com o usuário o controle dos recursos de IA local (modelo local) | Edge (Chromium) | `Pol\Edge\GenAILocalFoundationalModelSettings` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E252 | Deixar com o usuário o controle dos recursos de IA local (modelo local) | Edge (Chromium) | `Pol\Edge\GenAILocalFoundationalModelSettings (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E119 | Não usar serviço web para resolver erros de navegação | Edge (Chromium) | `Pol\Edge\ResolveNavigationErrorsUseWebService` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E219 | Não usar serviço web para resolver erros de navegação | Edge (Chromium) | `Pol\Edge\ResolveNavigationErrorsUseWebService (outro escopo, HKLM/HKCU)` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E120 | Não sugerir sites parecidos quando o site não é encontrado | Edge (Chromium) | `Pol\Edge\AlternateErrorPagesEnabled` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E220 | Não sugerir sites parecidos quando o site não é encontrado | Edge (Chromium) | `Pol\Edge\AlternateErrorPagesEnabled (outro escopo, HKLM/HKCU)` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E122 | Desativar o pré-carregamento de páginas | Edge (Chromium) | `Pol\Edge\NetworkPredictionOptions` | R* | true | nenhum | **APLICAR** | + | O&O: "não recomendado" (deixa páginas mais lentas); não afeta login. |
| E222 | Desativar o pré-carregamento de páginas | Edge (Chromium) | `Pol\Edge\NetworkPredictionOptions (outro escopo, HKLM/HKCU)` | R* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E125 | Desativar o salvamento de senhas de sites | Edge (Chromium) | `Pol\Edge\PasswordManagerEnabled` | n/d | true | Logins | **EXCEÇÃO** | - | Senhas salvas continuam, mas senha nova/alterada não é salva (doc. Microsoft) — afeta logins. Na dúvida, fora. Hoje = 0. |
| E225 | Desativar o salvamento de senhas de sites | Edge (Chromium) | `Pol\Edge\PasswordManagerEnabled (outro escopo, HKLM/HKCU)` | n/d | true | Logins | **EXCEÇÃO** | - | Senhas salvas continuam, mas senha nova/alterada não é salva (doc. Microsoft) — afeta logins. Na dúvida, fora. Hoje = 0. |
| E126 | Desativar o serviço de informações de segurança do site visitado | Edge (Chromium) | `Pol\Edge\SiteSafetyServicesEnabled` | A* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E226 | Desativar o serviço de informações de segurança do site visitado | Edge (Chromium) | `Pol\Edge\SiteSafetyServicesEnabled (outro escopo, HKLM/HKCU)` | A* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E131 | Desativar o redirecionamento automático do Internet Explorer para o Edge | Edge (Chromium) | `CV\Policies\Ext\CLSID · {1FD49718-1D00-4B19-AF5F-070AF6D5D54C} · 0 · 1` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E153 | Desativar a inicialização acelerada (Startup Boost) | Edge (Chromium) | `Pol\Edge\StartupBoostEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E253 | Desativar a inicialização acelerada (Startup Boost) | Edge (Chromium) | `Pol\Edge\StartupBoostEnabled (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E154 | Ocultar os sites padrão na nova guia | Edge (Chromium) | `Pol\Edge\NewTabPageHideDefaultTopSites` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E254 | Ocultar os sites padrão na nova guia | Edge (Chromium) | `Pol\Edge\NewTabPageHideDefaultTopSites (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E155 | Ocultar o botão de assinatura do Adobe Acrobat | Edge (Chromium) | `Pol\Edge\ShowAcrobatSubscriptionButton` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E255 | Ocultar o botão de assinatura do Adobe Acrobat | Edge (Chromium) | `Pol\Edge\ShowAcrobatSubscriptionButton (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| E129 | Desativar o botão de login da conta Microsoft no Edge | Edge (Chromium) | `Pol\Edge\BrowserSignin` | n/d | true | Edge SSO/login | **EXCEÇÃO** | omitir | BrowserSignin: desliga login e SSO do Edge — B-14 tirou (hoje ausente; dono: módulo 16). |
| E229 | Desativar o botão de login da conta Microsoft no Edge | Edge (Chromium) | `Pol\Edge\BrowserSignin (outro escopo, HKLM/HKCU)` | n/d | true | Edge SSO/login | **EXCEÇÃO** | omitir | BrowserSignin: desliga login e SSO do Edge — B-14 tirou (hoje ausente; dono: módulo 16). |
| E106 | Desativar o filtro SmartScreen | Edge (Chromium) | `Pol\Edge\SmartScreenEnabled` | R* | true | Segurança | **EXCEÇÃO** | omitir | SmartScreen do Edge = decisão B-13 (hoje SmartScreenEnabled=0). |
| E206 | Desativar o filtro SmartScreen | Edge (Chromium) | `Pol\Edge\SmartScreenEnabled (outro escopo, HKLM/HKCU)` | R* | true | Segurança | **EXCEÇÃO** | omitir | SmartScreen do Edge = decisão B-13 (hoje SmartScreenEnabled=0). |
| E127 | Desativar o verificador de erros de digitação de endereços (typosquatting) | Edge (Chromium) | `Pol\Edge\TyposquattingCheckerEnabled` | R* | true | Segurança | **EXCEÇÃO** | - | Proteção contra sites com erro de digitação (família SmartScreen, B-13); O&O: "não recomendado". Hoje = 0. |
| E227 | Desativar o verificador de erros de digitação de endereços (typosquatting) | Edge (Chromium) | `Pol\Edge\TyposquattingCheckerEnabled (outro escopo, HKLM/HKCU)` | R* | true | Segurança | **EXCEÇÃO** | - | Proteção contra sites com erro de digitação (família SmartScreen, B-13); O&O: "não recomendado". Hoje = 0. |
| P001 | Desativar o compartilhamento de dados de escrita à mão | Privacidade | `Pol\Windows\TabletPC · PreventHandwritingDataSharing` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P002 | Desativar o envio de relatórios de erro de escrita à mão | Privacidade | `Pol\Windows\HandwritingErrorReports · PreventHandwritingErrorReports` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P003 | Desativar o Coletor de Inventário | Privacidade | `Pol\Windows\AppCompat · DisableInventory` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P004 | Desativar a câmera na tela de logon | Privacidade | `Pol\Windows\Personalization · NoLockScreenCamera` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P005 | Desativar e redefinir o ID de publicidade | Privacidade | `CV\AdvertisingInfo` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P006 | Desativar e redefinir o ID de publicidade | Privacidade | `CV\AdvertisingInfo (outro escopo, HKLM/HKCU)` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P008 | Desativar o envio de informações de digitação | Privacidade | `SOFTWARE\Microsoft\Input\TIPC` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P026 | Desativar anúncios via Bluetooth | Privacidade | `SOFTWARE\Microsoft\PolicyManager\current\device\Bluetooth · AllowAdvertising` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P027 | Desativar o Programa de Aperfeiçoamento da Experiência do Usuário (CEIP) | Privacidade | `SOFTWARE\Microsoft\SQMClient\Windows · CEIPEnable` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P028 | Desativar o backup de mensagens de texto na nuvem | Privacidade | `Pol\Windows\Messaging · AllowMessageSync` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P064 | Desativar sugestões na linha do tempo | Privacidade | `SubscribedContent-353698Enabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P065 | Desativar sugestões no Iniciar | Privacidade | `SystemPaneSuggestionsEnabled · SubscribedContent-338388Enabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P066 | Desativar dicas, truques e sugestões ao usar o Windows | Privacidade | `SubscribedContent-338389Enabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P067 | Desativar conteúdo sugerido no app Configurações | Privacidade | `SubscribedContent-338393Enabled · SubscribedContent-353694Enabled · SubscribedContent-353696Enabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P070 | Desativar a sugestão de "terminar de configurar o dispositivo" | Privacidade | `SubscribedContent-310093Enabled · CV\UserProfileEngagement · ScoobeSystemSettingEnabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P069 | Desativar o Relatório de Erros do Windows | Privacidade | `SOFTWARE\Microsoft\Windows\Windows Error Reporting · Disabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P095 | Desativar conteúdo baseado no estado da conta Microsoft (nuvem) | Privacidade | `Pol\Windows\CloudContent · DisableConsumerAccountStateContent` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P096 | Limitar a coleta de despejos de falha (crash dumps) | Privacidade | `LimitDumpCollection` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P009 | Desativar a biometria (Windows Hello: digital, rosto, íris) | Privacidade | `Pol\Biometrics` | nV | true | Logins | **EXCEÇÃO** | - | Windows Hello/biometria (o PIN não é afetado, segundo o O&O). Regra do dono. Hoje Enabled=0. |
| P010 | Desativar as notificações de apps | Privacidade | `CV\PushNotifications · ToastEnabled` | nV | true | nenhum | **APLICAR** | + | Some também o balão de alerta do Defender (continua na Segurança do Windows). |
| P015 | Não informar aos sites a lista de idiomas | Privacidade | `Control Panel\International\User Profile · HttpAcceptLanguageOptOut` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P068 | Desativar sugestões de texto no teclado virtual | Privacidade | `SOFTWARE\Microsoft\TabletTip\1.7 · EnableTextPrediction` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P097 | Desativar os "recursos do consumidor" da Microsoft | Privacidade | `DisableWindowsConsumerFeatures` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P099 | Não mostrar arquivos do office.com no Explorador | Privacidade | `Pol\Windows\Explorer · DisableGraphRecentItems` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| P016 | Desativar o envio, para a Store, das URLs abertas por apps (SmartScreen do conteúdo web dos apps) | Privacidade | `CV\AppHost · EnableWebContentEvaluation` | nV | true | Segurança | **EXCEÇÃO** | - | Desliga a avaliação de conteúdo web dos apps (SmartScreen de apps). Hoje HKCU = 0. |
| M025 | Desativar a pesquisa com IA na caixa de pesquisa | Pesquisa | `CV\SearchSettings · IsDynamicSearchBoxEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M003 | Desativar a extensão da Pesquisa do Windows com o Bing | Pesquisa | `CV\Search · BingSearchEnabled · DisableSearchBoxSuggestions` | nV | true | nenhum | **APLICAR** | + | O&O: o Windows reverte sozinho às vezes. |
| M103 | Desativar a extensão da Pesquisa do Windows com o Bing | Pesquisa | `Search\BingSearchEnabled / DisableSearchBoxSuggestions (escopo máquina)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M029 | Desativar a pesquisa de conteúdo na nuvem da conta Microsoft | Pesquisa | `IsMSACloudSearchEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M030 | Desativar a pesquisa de conteúdo na nuvem da conta de trabalho/escola | Pesquisa | `IsAADCloudSearchEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M031 | Desativar o histórico de pesquisa do dispositivo | Pesquisa | `IsDeviceSearchHistoryEnabled` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| S001 | Desativar o botão de revelar senha | Segurança | `Pol\Windows\CredUI · DisablePasswordReveal` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| S002 | Desativar o Gravador de Passos | Segurança | `DisableUAR` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| S003 | Desativar a telemetria (serviços DiagTrack/dmwappushservice e AutoLogger) | Segurança | `SYSTEM\CurrentControlSet\Services\DiagTrack · SYSTEM\CurrentControlSet\Services\dmwappushservice · SYSTEM\CurrentControlSet\Control\WMI\AutoLogger\AutoLogger-Diagtrack-Listener` | V | true | Xbox (baixo) | **APLICAR** | + | Desativa DiagTrack/dmwappushservice (hoje Disabled). O&O cita relatos de problema no registro do programa Xbox. Certificados Secure Boot 2023 já "Updated". |
| S008 | Desativar o acesso à internet do DRM do Windows Media | Segurança | `Pol\WMDRM · DisableOnline` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| S116 | Desativar o NFC | Segurança | `SYSTEM\CurrentControlSet\Services\SEMgrSvc` | n/d | true | nenhum | **APLICAR** | + | Desativa SEMgrSvc (sem NFC no PC). |
| S117 | Desativar a projeção sem fio para este PC (Miracast/WiDi) | Segurança | `Pol\Windows\Connect · AllowProjectionToPC` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| S118 | Desativar a banda larga móvel (celular/WWAN) | Segurança | `Pol\Windows\WwanSvc · WwanAutoConfig` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| S119 | Desativar o Wi-Fi Direct | Segurança | `SYSTEM\CurrentControlSet\Services\WFDSConMgrSvc` | n/d | true | nenhum | **APLICAR** | + | Desativa WFDSConMgrSvc: some Miracast, Compart. por proximidade, impressão Wi-Fi Direct, talvez hotspot. Wi-Fi normal não muda. |
| S120 | Restringir o pareamento Bluetooth | Segurança | `Pol\Windows\Bluetooth · AllowBluetooth` | n/d | true | Controles | **EXCEÇÃO** | - | Restringe pareamento Bluetooth (controles/headset). Hoje AllowBluetooth=0; sem adaptador Bluetooth detectado. |
| Y001 | Desativar a sincronização de todas as configurações | Sincronização | `CV\SettingSync · SyncPolicy` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| Y002 | Desativar a sincronização das configurações de aparência | Sincronização | `CV\SettingSync\Groups\Personalization` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| Y003 | Desativar a sincronização das configurações do navegador | Sincronização | `CV\SettingSync\Groups\BrowserSettings` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| Y004 | Desativar a sincronização de credenciais (senhas) | Sincronização | `CV\SettingSync\Groups\Credentials` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| Y005 | Desativar a sincronização das configurações de idioma | Sincronização | `CV\SettingSync\Groups\Language` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| Y006 | Desativar a sincronização das configurações de acessibilidade | Sincronização | `CV\SettingSync\Groups\Accessibility` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| Y007 | Desativar a sincronização das configurações avançadas do Windows | Sincronização | `CV\SettingSync\Groups\Windows` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M019 | Desativar notícias e interesses (widgets) na barra de tarefas | Barra de tarefas | `Pol\Windows\Windows Feeds · EnableFeeds · Pol\Dsh · AllowNewsAndInterests` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M016 | Desativar a caixa de pesquisa na barra de tarefas | Barra de tarefas | `SearchboxTaskbarMode` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M015 | Desativar o ícone Pessoas na barra de tarefas | Barra de tarefas | `CV\Explorer\Advanced\People · PeopleBand` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M017 | Desativar o "Reunir agora" na barra de tarefas | Barra de tarefas | `CV\Policies\Explorer · HideSCAMeetNow` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M018 | Desativar o "Reunir agora" na barra de tarefas | Barra de tarefas | `CV\Policies\Explorer · HideSCAMeetNow (outro escopo, HKLM/HKCU)` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| U001 | Desativar a telemetria de aplicativos | Comportamento do usuário | `AllowTelemetry · CV\Policies\DataCollection · AITEnable` | V | true | nenhum | **APLICAR** | + | Política AllowTelemetry + AITEnable. |
| U004 | Não usar dados de diagnóstico para experiências personalizadas | Comportamento do usuário | `CV\Privacy · TailoredExperiencesWithDiagnosticDataEnabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| U005 | Não usar dados de diagnóstico para experiências personalizadas | Comportamento do usuário | `CV\Privacy · TailoredExperiencesWithDiagnosticDataEnabled (outro escopo, HKLM/HKCU)` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| U006 | Desativar a coleta de logs de diagnóstico | Comportamento do usuário | `Software\Policies\Microsoft\Windows\DataCollection · LimitDiagnosticLogCollection` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| U007 | Desativar o download de configurações do OneSettings | Comportamento do usuário | `DisableOneSettingsDownloads` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| U008 | Não enviar o nome do dispositivo nos dados de diagnóstico | Comportamento do usuário | `AllowDeviceNameInTelemetry` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C101 | Desativar o Windows Copilot | Copilot & IA | `Pol\Windows\WindowsCopilot · TurnOffWindowsCopilot` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C201 | Desativar o Windows Copilot | Copilot & IA | `Pol\Windows\WindowsCopilot · TurnOffWindowsCopilot (outro escopo, HKLM/HKCU)` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C204 | Retirar a disponibilidade do Recall para todos os usuários | Copilot & IA | `Pol\Windows\WindowsAI · AllowRecallEnablement` | n/d | true | nenhum | **APLICAR** | + | Retira o Recall (PC não é Copilot+). |
| C205 | Desativar o Criador de Imagens do Paint | Copilot & IA | `CV\Policies\Paint · DisableImageCreator` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C102 | Ocultar o botão do Copilot na barra de tarefas | Copilot & IA | `ShowCopilotButton` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C104 | Desativar a elegibilidade do Bing Chat no Copilot | Copilot & IA | `SOFTWARE\Microsoft\Windows\Shell\Copilot\BingChat · IsUserEligible` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C103 | Desativar o Windows Copilot+ Recall | Copilot & IA | `DisableAIDataAnalysis` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C203 | Desativar o Windows Copilot+ Recall | Copilot & IA | `DisableAIDataAnalysis (outro escopo, HKLM/HKCU)` | V* | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C206 | Desativar o Cocreator do Paint | Copilot & IA | `DisableCocreator` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C207 | Desativar o preenchimento por IA do Paint | Copilot & IA | `DisableGenerativeFill` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C208 | Desativar o Click to Do | Copilot & IA | `DisableClickToDo` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C209 | Desativar o agente de IA das Configurações | Copilot & IA | `DisableSettingsAgent` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C210 | Desativar os recursos de IA do Bloco de Notas | Copilot & IA | `SOFTWARE\Policies\WindowsNotepad · DisableAIFeatures` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| C211 | Desativar as ações de IA no Explorador de Arquivos | Copilot & IA | `HideAIActionsMenu` | n/d | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| S012 | Desativar a participação no Microsoft SpyNet (proteção na nuvem/MAPS) | Defender/SpyNet | `Pol\Windows Defender\Spynet · SpyNetReporting` | R(m) | true | Segurança | **EXCEÇÃO** | - | Limita o Defender (nuvem/amostras). Hoje em vigor (MAPS=0, amostras=2). Com Tamper Protection o Windows pode reverter e acusar VirTool:Win32/DefenderTamperingRestore. Conflita com o "mínimo" do módulo 14 (C-15): decisão do dono. |
| S013 | Desativar o envio de amostras para a Microsoft | Defender/SpyNet | `SubmitSamplesConsent` | R(m) | true | Segurança | **EXCEÇÃO** | - | Limita o Defender (nuvem/amostras). Hoje em vigor (MAPS=0, amostras=2). Com Tamper Protection o Windows pode reverter e acusar VirTool:Win32/DefenderTamperingRestore. Conflita com o "mínimo" do módulo 14 (C-15): decisão do dono. |
| S014 | Desativar o relatório de infecções por malware (Ferramenta de Remoção — MRT) | Defender/SpyNet | `Pol\MRT · DontReportInfectionInformation` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M006 | Desativar sugestões ocasionais de apps no menu Iniciar | Explorador | `ContentDeliveryManager\SystemPaneSuggestionsEnabled` | V | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M011 | Não mostrar itens abertos recentemente nas Listas de Atalhos | Explorador | `Start_TrackDocs` | nV | true | nenhum | **APLICAR** | + | Privacidade/telemetria/sugestões; nada preservado depende. |
| M010 | Desativar anúncios no Explorador/OneDrive (avisos de provedores de sincronização) | Explorador | `ShowSyncProviderNotifications` | A* | true | nenhum | **APLICAR** | + | O&O: some também avisos do OneDrive. |
| O003 | Impedir o OneDrive de acessar a rede antes do login | Explorador | `SOFTWARE\Microsoft\OneDrive · PreventNetworkTrafficPreUserSignIn` | nV | true | nenhum | **APLICAR** | + | Só antes do login; sem efeito com sessão aberta. |
| O001 | Desativar o Microsoft OneDrive | Explorador | `Pol\Windows\OneDrive · DisableFileSyncNGSC` | nV | true | OneDrive | **EXCEÇÃO** | - | Bloqueia o OneDrive (DisableFileSyncNGSC=1, hoje aplicado em 64 e 32 bits). Ver achado nº 1. |


| ID | Nome (pt-BR, do título oficial 3.6.1135) | Seção O&O | Chave/valor (literal do binário) | Rec. O&O | Estado 05/09 | Risco logins/Store/Game Bar/Edge SSO | Decisão | .cfg | Motivo |
|---|---|---|---|---|---|---|---|---|---|
| W001 | Desativar o Windows Update ponto a ponto | WINDOWS UPDATE | `CV\DeliveryOptimization\Config · DODownloadMode · Pol\Windows\DeliveryOptimization · CV\DeliveryOptimization · SystemSettingsDownloadMode` | V | true | nenhum | **EXCEÇÃO** | omitir | Seção Windows Update: dono é o módulo 05 (9.1/12.3.3). |
| W011 | Desativar atualizações dos módulos de reconhecimento e síntese de fala | WINDOWS UPDATE | `Pol\Speech · AllowSpeechModelUpdate` | V | true | nenhum | **EXCEÇÃO** | omitir | Seção Windows Update: dono é o módulo 05 (9.1/12.3.3). |
| W004 | Ativar o adiamento das atualizações de recurso | WINDOWS UPDATE | `Pol\Windows\WindowsUpdate · DeferUpgrade · DeferUpgradePeriod · DeferUpdatePeriod` | nV | true | nenhum | **EXCEÇÃO** | omitir | Seção Windows Update: dono é o módulo 05 (9.1/12.3.3). |
| W005 | Desativar o download automático de apps e ícones de fabricantes | WINDOWS UPDATE | `CV\Device Metadata · PreventDeviceMetadataFromNetwork` | nV | true | nenhum | **EXCEÇÃO** | omitir | Seção Windows Update: dono é o módulo 05 (9.1/12.3.3). |
| W010 | Desativar drivers automáticos pelo Windows Update | WINDOWS UPDATE | `ExcludeWUDriversInQualityUpdate · Pol\Windows\DriverSearching · SearchOrderConfig · CV\DriverSearching` | nV | true | nenhum | **EXCEÇÃO** | omitir | Seção Windows Update: dono é o módulo 05 (9.1/12.3.3). |
| W009 | Desativar a atualização automática de apps pelo Windows Update | WINDOWS UPDATE | `CV\WindowsStore\WindowsUpdate · AutoDownload` | nV | true | Store (atualiza apps) | **EXCEÇÃO** | omitir | Seção Windows Update: dono é o módulo 05 (9.1/12.3.3). |
| P017 | Desativar a configuração dinâmica do Windows e as liberações graduais de atualização | WINDOWS UPDATE | `SOFTWARE\Microsoft\PolicyManager\current\device\System · AllowExperimentation` | A* | true | nenhum | **EXCEÇÃO** | omitir | Fica na seção Windows Update do O&O (AllowExperimentation=0); O&O avisa que bloqueia KIR (reversão de problemas conhecidos). Hoje = 0. |
| W006 | Desativar as atualizações automáticas do Windows | WINDOWS UPDATE | `Pol\Windows\WindowsUpdate\AU · NoAutoUpdate · SYSTEM\CurrentControlSet\Services\wuauserv` | R* | true | nenhum | **EXCEÇÃO** | omitir | Seção Windows Update (módulo 05). O código referencia a chave do serviço wuauserv — a 4.4 proíbe desabilitá-lo. Hoje: NoAutoUpdate=1, wuauserv Manual. |
| W008 | Desativar atualizações de outros produtos (ex.: Microsoft Office) | WINDOWS UPDATE | `CV\WindowsUpdate\Services\7971f918-a847-4430-9279-4a52d1efe18d · RegisteredWithAU` | R* | true | nenhum | **EXCEÇÃO** | omitir | Seção Windows Update: dono é o módulo 05 (9.1/12.3.3). |
| W012 | Desativar atualizações opcionais (inclusive as prévias) | WINDOWS UPDATE | `SetAllowOptionalContent · AllowOptionalContent` | n/d | true | nenhum | **EXCEÇÃO** | omitir | Seção Windows Update: dono é o módulo 05 (9.1/12.3.3). |


## 5. Arquivo .cfg completo sugerido pela pesquisa (edição gratuita; NÃO aplicado)

```
# WinOptimizador — camada de privacidade (O&O ShutUp10 3.6.1135).
# Omitidos de propósito: W001 W004 W005 W006 W008 W009 W010 W011 W012 P017 (módulo 05), G001 (módulo 10),
# E006 E106 E206 (B-13), E129 E229 (B-14 / módulo 16).
# Aplicar elevado:  OOSU10.exe winoptimizador.cfg /quiet   (sem /nosrp: deixar o O&O criar o ponto de restauração)
A001	+
A002	+
A003	+
A004	-
A006	-
A005	+
P107	+
P036	+
P025	+
P023	+
P033	+
P082	+
P083	+
P084	+
P085	+
P056	+
P057	+
P098	+
P112	-
P034	-
P113	-
P035	-
P062	+
P063	+
P081	+
P019	+
P047	+
P048	+
P049	+
P120	+
P037	+
P111	+
P038	+
P050	+
P051	+
P118	+
P039	+
P021	+
P040	+
P022	+
P041	+
P114	+
P042	+
P052	+
P053	+
P054	+
P055	+
P029	+
P043	+
P030	+
P044	+
P031	+
P045	+
P032	+
P046	+
P058	+
P059	+
P060	+
P061	+
P071	-
P072	-
P073	-
P074	-
P075	-
P076	-
P077	+
P078	+
P079	+
P080	+
P024	+
P086	-
P186	-
P089	-
P189	-
P087	-
P187	-
P088	-
P188	-
P090	+
P190	+
P091	-
P191	-
P092	-
P192	-
P093	+
P193	+
P094	+
P194	+
C012	+
C002	+
C013	+
C007	+
C008	+
C009	+
C010	+
C011	+
C014	+
C015	+
E001	+
E002	+
E003	+
E008	+
E007	+
E010	+
E009	+
E004	+
E005	+
E013	+
E014	+
L001	+
L003	+
L004	+
L005	+
L008	+
K001	+
K002	+
K005	+
M022	+
M001	+
M004	+
M005	+
M024	+
M012	-
M013	+
M014	+
M026	+
M027	+
M028	+
M032	+
M033	+
M034	+
D001	+
D002	+
D003	+
D104	+
N001	-
E101	+
E201	+
E115	+
E215	+
E118	+
E218	+
E107	+
E207	+
E111	+
E211	+
E112	+
E212	+
E109	+
E209	+
E121	+
E221	+
E103	+
E203	+
E123	+
E223	+
E124	+
E224	+
E128	+
E228	+
E130	+
E230	+
E132	+
E232	+
E133	+
E233	+
E134	-
E234	-
E135	+
E235	+
E136	+
E236	+
E137	+
E237	+
E138	+
E238	+
E139	+
E239	+
E140	+
E240	+
E141	+
E241	+
E142	+
E242	+
E143	+
E243	+
E144	+
E244	+
E145	+
E245	+
E146	+
E246	+
E147	+
E247	+
E148	+
E248	+
E149	+
E249	+
E150	+
E250	+
E151	+
E251	+
E156	+
E256	+
E152	+
E252	+
E119	+
E219	+
E120	+
E220	+
E122	+
E222	+
E125	-
E225	-
E126	+
E226	+
E131	+
E153	+
E253	+
E154	+
E254	+
E155	+
E255	+
E127	-
E227	-
P001	+
P002	+
P003	+
P004	+
P005	+
P006	+
P008	+
P026	+
P027	+
P028	+
P064	+
P065	+
P066	+
P067	+
P070	+
P069	+
P095	+
P096	+
P009	-
P010	+
P015	+
P068	+
P097	+
P099	+
P016	-
M025	+
M003	+
M103	+
M029	+
M030	+
M031	+
S001	+
S002	+
S003	+
S008	+
S116	+
S117	+
S118	+
S119	+
S120	-
Y001	+
Y002	+
Y003	+
Y004	+
Y005	+
Y006	+
Y007	+
M019	+
M016	+
M015	+
M017	+
M018	+
U001	+
U004	+
U005	+
U006	+
U007	+
U008	+
C101	+
C201	+
C204	+
C205	+
C102	+
C104	+
C103	+
C203	+
C206	+
C207	+
C208	+
C209	+
C210	+
C211	+
S012	-
S013	-
S014	+
M006	+
M011	+
M010	+
O003	+
O001	-
```


## 6. Códigos do catálogo que não existem nesta máquina

Se algum deles aparecer no futuro, vale a mesma regra: F (Office) = APLICAR, exceto F021 (login no Office) = EXCEÇÃO; S011 = EXCEÇÃO sempre.

| ID | Nome | Chave/valor | Por que não aparece nesta máquina |
|---|---|---|---|
| P007 | Negar aos apps o acesso às informações da conta (nome e foto) | `CV\DeviceAccess\Global\{C1D23ACC-752B-43E5-8448-8D0E519CD6D6} · Value · Deny · Allow` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| P012 | Negar aos apps o acesso à câmera | `CV\DeviceAccess\Global\{E5323777-F976-4f5b-9B55-B94699C46E44}` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| P013 | Negar aos apps o acesso ao microfone | `CV\DeviceAccess\Global\{2EEF81BE-33FA-4800-9670-1CD474972C3F}` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| P020 | Negar aos apps o acesso aos contatos | `CV\DeviceAccess\Global\{7D7E8402-7C54-4821-A34E-AEEFD62DED93}` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| P011 | Negar aos apps o acesso ao calendário | `CV\DeviceAccess\Global\{D89823BA-7180-4B81-B50C-7E471E6121A3}` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| P018 | Negar aos apps o acesso ao histórico de chamadas | `CV\DeviceAccess\Global\{8BC668CF-7728-45BD-93F8-CF2B3B41D7AB}` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| P014 | Negar aos apps o acesso às mensagens | `CV\DeviceAccess\Global\{992AFA70-6F47-4148-B3E9-3003349C1548}` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| C001 | Desativar e redefinir a Cortana | `Pol\Windows\Windows Search · AllowCortana` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| E011 | Desativar o botão de feedback na barra de ferramentas | `Pol\Edge · UserFeedbackAllowed` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| E012 | Desativar salvar e preencher dados de cartão de crédito | `AutofillCreditCardEnabled` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| L007 | Negar aos apps o acesso à sua localização | `CV\DeviceAccess\Global\{BFA794E4-F964-4FDB-90F6-51056BFE4B44} · SOFTWARE\Microsoft\Windows NT\CurrentVersion\Sensor\Permissions\{BFA794E4-F964-4FDB-90F6-51056BFE4B44}` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| M023 | Desativar a instalação do PC Health Check | `SOFTWARE\Microsoft\PCHC · PreviousUninstall` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| E116 | Desativar o envio de informações dos sites visitados | `Pol\Edge\SendSiteInfoToImproveServices` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| E216 | Desativar o envio de informações dos sites visitados | `Pol\Edge\SendSiteInfoToImproveServices (outro escopo, HKLM/HKCU)` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| E117 | Desativar o envio de dados de uso do navegador | `Pol\Edge\MetricsReportingEnabled` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| E217 | Desativar o envio de dados de uso do navegador | `Pol\Edge\MetricsReportingEnabled (outro escopo, HKLM/HKCU)` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| F002 | Office: desativar a telemetria | `Pol\Office\Common\ClientTelemetry · DisableTelemetry` | Office não instalado |
| F014 | Office: desativar o envio de dados de diagnóstico | `SendTelemetry` | Office não instalado |
| F015 | Office: desativar o Programa de Aperfeiçoamento (CEIP) | `Pol\Office\ · QMEnable` | Office não instalado |
| F016 | Office: não exibir informações do LinkedIn | `LinkedIn` | Office não instalado |
| F001 | Office: desativar previsão de texto em e-mails | `.0\Common\MailSettings · InlineTextPrediction` | Office não instalado |
| F003 | Office: desativar o log do Telemetry Agent | `.0\osm · Enablelogging` | Office não instalado |
| F004 | Office: desativar o envio do Telemetry Agent | `EnableUpload` | Office não instalado |
| F005 | Office: ofuscar nomes de arquivo na telemetria | `EnableFileObfuscation` | Office não instalado |
| F007 | Office: desativar pesquisas | `.0\Common\Feedback · SurveyEnabled` | Office não instalado |
| F008 | Office: desativar feedback para a Microsoft | `Enabled` | Office não instalado |
| F009 | Office: desativar o rastreamento de feedback | `IncludeEmail` | Office não instalado |
| F018 | Office: nível de diagnóstico mínimo (nenhum) | `.0\Common\Privacy · DiagnosticDataLevel` | Office não instalado |
| F019 | Office: ocultar o aviso de privacidade na 1ª execução | `ShownFirstRunOptin` | Office não instalado |
| F020 | Office: desativar o vídeo da 1ª execução | `.0\Firstrun · disablemovie` | Office não instalado |
| F022 | Outlook: ocultar "Experimentar o novo Outlook" | `.0\Outlook\Options\General · HideNewOutlookToggle` | Office não instalado |
| F023 | Outlook: desativar a migração automática para o novo Outlook | `.0\Outlook\Preferences · NewOutlookMigrationUserSetting` | Office não instalado |
| F006 | Office: desativar o recebimento automático de atualizações | `UpdateReliabilityData` | Office não instalado |
| F010 | Office: desativar experiências conectadas | `DisconnectedState` | Office não instalado |
| F011 | Office: desativar experiências conectadas que analisam conteúdo | `UserContentDisabled` | Office não instalado |
| F012 | Office: desativar download de conteúdo online | `DownloadContentDisabled` | Office não instalado |
| F013 | Office: desativar experiências conectadas opcionais | `ControllerConnectedServicesEnabled` | Office não instalado |
| F021 | Office: desativar o login no Office | `.0\Common\SignIn · SignInOptions` | Office não instalado |
| S015 | Desativar o Wi-Fi Sense (todos os usuários) | `SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\config · AutoConnectAllowedOEM` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| S006 | Desativar o Wi-Fi Sense (usuário) | `SOFTWARE\Microsoft\WcmSvc\wifinetworkmanager\features\ · FeatureStates` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| S007 | Desativar o Wi-Fi Sense dos contatos | ` (outro escopo, HKLM/HKCU)` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| S009 | Negar aos apps o controle dos rádios (método antigo) | `CV\DeviceAccess\Global\{A8804298-2D5F-42E3-9531-9C8C39EB29CE}` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| S010 | Negar aos apps dispositivos não pareados (método antigo) | `CV\DeviceAccess\Global\LooselyCoupled` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| M020 | Desativar notícias e interesses (widgets) na barra de tarefas | `CV\Feeds · ShellFeedsTaskbarViewMode` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| M021 | Desativar o botão de widgets | `TaskbarDa` | não se aplica ao Win11 25H2/Edge atual (método antigo ou política obsoleta) |
| S011 | Desativar o Microsoft Defender | `Pol\Windows Defender · DisableAntiSpyware` | Defender desligado — proibido (9.3) |


## 7. Riscos conhecidos (com fonte)

| Risco | Códigos | Fonte |
|---|---|---|
| O Tamper Protection reverte a mudança e o Defender a acusa como ameaça `VirTool:Win32/DefenderTamperingRestore` | S012, S013 | texto do próprio O&O 3.6 (`SettingViewModel_TamperProtection_Note`); notas da versão 3.6 |
| Menos eficácia da detecção em nuvem | S012, S013, S014 | FAQ do manual 3.x |
| Falha de ativação em licença por volume | M012 | FAQ do manual 3.x; descrição do programa ("only conditionally recommended"). Aqui a licença é **VOLUME_MAK** |
| "Sem internet" falso: o Office (`get_IsConnectedToInternet`) e o ícone da barra dependem do NCSI | N001 | https://learn.microsoft.com/en-us/windows-server/networking/ncsi/ncsi-frequently-asked-questions |
| O OneDrive para de sincronizar ("OneDrive files aren't kept in sync with the cloud") | O001 | https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-system (DisableOneDriveFileSync) |
| Bloqueio de KIR (reversão de problemas conhecidos) e da configuração dinâmica | P017 | descrição do O&O 3.6; Policy CSP AllowExperimentation (mesma página) |
| Atualizações automáticas desligadas ("Deactivating is not recommended!"); o código do W006 referencia o serviço `wuauserv` | W006, W008 | descrição do O&O 3.6; notas 3.0 ("Factory reset left policy registry keys that blocked Windows updates", bug corrigido) |
| O Edge não salva senha nova (as já salvas continuam) | E125/E225 | https://learn.microsoft.com/en-us/deployedge/microsoft-edge-browser-policies/passwordmanagerenabled |
| Sem login no navegador e sem SSO; sem login automático site→navegador | E129/E229 (B-14); E134/E234 | documentação das políticas BrowserSignin e WebToBrowserSignInEnabled do Edge |
| Captura do OBS: "Let desktop apps take screenshots" desligado faz gravadores pararem; borda amarela se o OBS não puder tirá-la | P071–P076 | https://geekrewind.com/how-to-enable-or-disable-let-apps-take-screenshots-and-record-screen-in-windows-11/ · https://github.com/obsproject/obs-studio/issues/12827 |
| Apps de controle e periféricos param (HID: "apps that use game controllers… may stop working") | P087/P088/P091/P092 (+P18x), S120 | descrições do O&O 3.6 |
| Login por passkey deixa de funcionar | P086/P089 (+P18x) | descrição do O&O 3.6 |
| Wi-Fi Direct: some Miracast, Compartilhamento por proximidade, impressão Wi-Fi Direct e talvez o hotspot (o Wi-Fi normal não muda) | S119 | descrição do O&O 3.6 |
| Telemetria total: relatos de problema no registro do programa Xbox; o rollout dos certificados Secure Boot 2023 depende da telemetria — **aqui já estão "Updated"** | S003, U001 | descrições do O&O 3.6; leitura de `UEFICA2023Status=Updated` |
| Luz Noturna automática para | L001 | descrição do O&O 3.6 |
| O Windows desfaz sozinho: M003 (indexador); U004/U005 (corrigido na 3.5) | M003, U004, U005 | FAQ do manual; notas 3.5 |
| Relato fraco (2023): Store e Windows Update com erro 0x800706D9/0x800f0922 atribuído ao O&O | — | https://learn.microsoft.com/en-us/answers/questions/4144671 |

