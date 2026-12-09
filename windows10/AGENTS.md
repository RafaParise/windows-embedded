# AGENTS.md — como qualquer IA trabalha neste repositório (WinOptimizador)

> Vale para TODA IA e TODA conta que abrir este projeto: Claude Code (qualquer conta do Rafael), Claude Code na
> nuvem (claude.ai/code), Hermes ou outro agente. Objetivo do Rafael (08/10/2026): "todas as contas e IAs trabalhem
> sempre como uma só ... tudo atualizado no GitHub ... em qualquer conta, no Claude Code ou no Hermes, na nuvem ou nas
> máquinas locais". Este arquivo é o contrato comum; o detalhe está nos arquivos citados abaixo.

## 1. Onde está a verdade (ler nesta ordem, sempre, antes de agir)

1. `CLAUDE.md` — regras do projeto (seções 3, 4, 9 e 14 são invioláveis: nada de amputar kernel/servicing, lista de
   preservação, Windows Update manual com build fixada, Defender ativo, modo autônomo seguro).
2. `_auditoria\ESTADO.md` — **o ponto exato do trabalho** (única memória confiável entre sessões e contas).
3. `docs\PLANO-AUDITORIA.md` — regras e fases da auditoria; `docs\PENDENCIAS.md` — o que falta e as decisões B.
4. `_logs\decisoes_adiadas.log` — o que só o Rafael decide.

A memória automática de cada conta do Claude NÃO passa para as outras: o que precisa ser lembrado vai para os
arquivos acima e entra no git.

## 2. Sincronização (GitHub = fonte da verdade)

- Repositório: `RafaParise/WinOptimizador` (**PRIVADO** — tem inventário do PC, logs e ícones proprietários; nunca
  torná-lo público). Ramos: `main` (estado antes da auditoria; só junta com a frase de aprovação do Rafael) e
  `auditoria` (trabalho atual).
- **Ao começar:** `git pull --ff-only` no ramo `auditoria`. **A cada etapa importante:** commit com mensagem em
  português do Brasil + `git push`. Nunca `push --force`, nunca reescrever histórico, nunca commitar segredo
  (token, senha, chave).
- Duas IAs no mesmo ramo ao mesmo tempo: se o `push` for recusado, `git pull --rebase` e conferir antes de repetir.
- O ARENA é OUTRO projeto (`C:\Projetos\Criador De Apps Pedagógicos\ARENA\ARENA-unificado`), com regras próprias.
  Quem trabalha nele não mexe aqui e vice-versa.

## 3. O que cada lugar pode fazer

| Onde | Pode | Não pode |
|---|---|---|
| Sessão na NUVEM (claude.ai/code, Hermes remoto) | ler, escrever scripts e documentos, revisar, commitar, push | aplicar QUALQUER módulo (`-Apply`): eles mudam o Windows do PC do Rafael e só rodam nele |
| PC do Rafael (Claude Code local ou Remote Control) | tudo, seguindo o `CLAUDE.md` e o plano (DryRun → revisão independente → ponto de restauração → `-Apply` → prova de volta) | contornar bloqueio do próprio Claude Code (regra 10); ações Classe B sem o Rafael |
| Outro computador (ex.: notebook do Hermes) | trabalhar nos arquivos pelo GitHub | acessar este PC pela rede (nenhuma porta ou compartilhamento foi aberto para isso, de propósito) |

## 4. Regras de código (resumo; o completo está no CLAUDE.md, seções 5 e 6)

- Windows PowerShell 5.1; UTF-8 **com BOM** e CRLF nos `.ps1`; cabeçalho da seção 6; `-Apply` explícito (DryRun é o
  padrão); par `RB_` obrigatório; comentários em português explicando o PORQUÊ.
- Um módulo = um domínio. Todo `NN_` e `RB_NN_` passa por revisão independente antes de rodar.
- Processo elevado nunca executa nem grava em caminho que o usuário comum troca (use `Copy-WOVerificado`,
  `Initialize-WOPastaProtegida` e `Test-WOTemReparse` da `_lib\WinOpt.psm1`).
- Tudo que o Rafael lê é em **português do Brasil**.
