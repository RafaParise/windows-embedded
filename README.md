# windows-embedded — um Windows enxuto, portátil num SSD USB e numa janela do Linux

Três peças de um mesmo PC de professor, com scripts reversíveis e simulação por padrão:

| Pasta | O que é |
|---|---|
| [`windows10/`](windows10) | **WinOptimizador**: Windows 10 (IoT/LTSC) para jogo, gravação com OBS e multimídia: telemetria e coleta desligadas, serviços no mínimo, aparência padrão com efeitos no mínimo. Cada script `NN_*.ps1` tem o desfazer `RB_NN_*.ps1` |
| [`windows10/27_Kodak_Clone.ps1`](windows10/27_Kodak_Clone.ps1) | **Windows portátil**: cópia do Windows do PC para um SSD USB 3.x que dá boot em qualquer PC (wimlib a partir de cópia de sombra, `PortableOperatingSystem=1`, bcdboot só no SSD) e o restaurador WinPE |
| [`vm-linux/`](vm-linux) | **O mesmo SSD numa janela do Linux** (QEMU/KVM, UEFI, disco inteiro, rede NAT só local) e ferramentas para uma IA operar a janela: foto, digitar, tecla, clique |

Guia completo do portátil e da janela, com as armadilhas de contas: [`docs/PORTATIL-E-VM.md`](docs/PORTATIL-E-VM.md).

## Regras

- **Simulação primeiro** (`-DryRun`/sem `--aplicar`); o irreversível pede uma frase digitada pela pessoa.
- **Não é** projeto de evasão, anti-forense nem remoção de proteção: Windows Update, Defender e ativação continuam
  com o dono decidindo; ativação nunca é contornada.
- Os caminhos usam `SEU_USUARIO` onde estava o perfil do autor: troque pelo seu antes de rodar.
- Medições deste PC (logs, baselines) ficam fora do repositório.

Licença GPL-3.0.
