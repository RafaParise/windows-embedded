<h1 align="center">WinOptimizador — o Windows leve para jogar e gravar</h1>

<p align="center">
  Scripts <b>reversíveis</b> que deixam o Windows enxuto e privado para jogo, emulação e gravação no OBS<br>
  num PC com <b>Ryzen 5 5600G e Radeon Vega 7 integrada</b>, e a cópia portátil desse Windows num SSD USB.
</p>

<p align="center">
  <a href="CLAUDE.md"><b>As regras do projeto</b></a>
  &nbsp;·&nbsp; <a href="_auditoria/ESTADO.md">Estado atual</a>
  &nbsp;·&nbsp; <a href="docs/MIGRACAO-LINUX.md">Migração para Linux</a>
</p>

---

## O que é

Uma travada mata uma run *No Damage*; 5 quadros a menos, não. Por isso o objetivo aqui é **estabilidade**, nesta
ordem: zero quadro perdido na gravação, ritmo de quadros estável, pouco atraso de entrada e latência baixa. Quadros
por segundo são a última prioridade.

A placa de vídeo é integrada e usa a mesma memória do processador. Isso muda tudo: várias "otimizações" famosas pioram
este PC, e o projeto explica por quê.

## O que ele faz

| | |
|---|---|
| ↩️ **Tudo tem volta** | Cada módulo `NN_Nome.ps1` tem o par `RB_NN_Nome.ps1`, que desfaz exatamente o que ele fez |
| 🧪 **Simula antes** | Sem `-Apply`, o script só mostra o que faria. Todo módulo grava um log |
| 🔒 **Privacidade** | Telemetria, publicidade, localização e vínculo de conta desligados, com internet e logins funcionando |
| ⚙️ **Menos coisa rodando** | Serviços e tarefas em segundo plano reduzidos ao que o jogo e a gravação precisam |
| 🛡️ **Proteção mantida** | Windows Update sob controle manual (o serviço continua vivo), Defender ligado com exclusões, UAC sem aviso mas ativo |
| 💽 **Windows de bolso** | O módulo `27_Kodak_Clone` copia o Windows inteiro para um SSD USB que dá boot em qualquer PC, testado antes de reiniciar |
| ☁️ **Sincronizado** | `ferramentas/sync/sincronizar.py` envia cada commit ao GitHub e mantém os outros projetos privados em dia |

## O que ele nunca faz

- Mexer no núcleo do Windows, no WinSxS ou nas permissões de pastas do sistema.
- Desligar o Windows Update, o UAC ou o Defender.
- Usar os ajustes de relógio (`useplatformclock`, `disabledynamictick`) que dessincronizam o áudio da gravação.

## Como usar

```powershell
# sempre no Windows PowerShell 5.1, como administrador
.\NN_Nome.ps1            # simula
.\NN_Nome.ps1 -Apply     # aplica (o log fica em _logs\)
.\RB_NN_Nome.ps1 -Apply  # desfaz
```

Projeto pessoal do professor Rafael Parise. Repositório privado.
