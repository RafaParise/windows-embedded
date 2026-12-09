# Windows portátil no SSD USB e na janela do Linux — como fazer sem perder acesso

## 1. O SSD portátil (`windows10/27_Kodak_Clone.ps1`)

- É uma **cópia** do Windows do PC (não uma instalação nova) num SSD USB 3.x, com partições: EFI própria, MSR, dados,
  a cópia do C:, uma FAT32 com instalador + "restaurar esta cópia" e recuperação.
- `-Etapa Preparar` (uma vez, irreversível, com frase digitada): separa os dados únicos do SSD e cria a partição do
  Windows. `-Etapa Atualizar` (repetível): copia o C: vivo com **wimlib** a partir de uma cópia de sombra **VSS**
  (preserva ACL, fluxos alternativos e links), marca `PortableOperatingSystem=1` e `BootDriverFlags=0x14`, roda
  **bcdboot** só na EFI do SSD (não mexe na NVRAM do PC). `-Etapa Boot` refaz só o bcdboot (no caso real o 1º falhou
  com erro 87 depois de 4 h e passou na 2ª). `RB_27` desfaz.
- Cópia inteira e não incremental: os hives do registro não mudam a data; incremental sairia incompleto.
- `28_Kodak_Restaurador.ps1`: WinPE que copia a cópia do SSD para um disco interno (recusa o próprio SSD, pede o número
  do disco duas vezes).
- Em outro PC: entre com a **senha** da conta (o PIN não vale lá); o Windows pode pedir ativação de novo.
- Sem BitLocker, quem pegar o SSD lê tudo: cifrar é decisão do dono.

## 2. A janela do Linux (`vm-linux/`)

- QEMU + KVM, firmware UEFI (OVMF) com NVRAM própria, o **disco inteiro** do SSD como SATA/AHCI, teclado e mouse USB
  virtuais (o PS/2 não digitava), relógio em UTC, rede NAT só local (SSH em 127.0.0.1:2222, RDP 3390).
- Uma vez, com sudo: `configurar-como-root-vm-windows.sh` dá ao usuário a escrita SÓ naquele SSD (regra udev pelo
  número de série, com `OWNER` + `MODE 0660`; `TAG+="uaccess"` dava só leitura em disco). Sem escrita = modo temporário.
- Controle para a IA: `vm-windows-foto.py` (foto sem roubar o foco), `vm-windows-colar.py` (digita o texto copiado,
  devagar), `vm-windows-tecla.py`, `vm-windows-clicar.py X Y`. SSH só por chave: `windows/ligar-ssh-windows.ps1`.
- **Nunca** montar partição do SSD no Linux com a janela aberta (o script recusa); desligar o Windows por dentro.

## 3. Alternar entre boot físico e janela sem perder contas (lição real)

1. **Windows Hello (PIN, digital, rosto) e chaves de acesso salvas no Windows ficam presos ao chip TPM do PC físico.**
   Na janela não há esse TPM: o PIN some. **Nunca** aceite "configurar o PIN de novo" na janela: isso recria o
   contêiner e apaga o PIN e as chaves de acesso do PC físico. Na janela e em outro PC, entre com a senha.
2. Chave de acesso (passkey) de conta importante **não** deve morar só no Windows Hello de um Windows portátil: guarde no
   cofre (o KeePassXC guarda passkeys desde a 2.7.7) ou no celular.
3. Antes do primeiro boot numa máquina nova (janela, outro PC): gere os códigos de recuperação das contas e prove o
   login por outro aparelho.
4. Desligue o Windows por completo (Inicialização Rápida desligada, sem hibernar) antes de trocar de lado: NTFS "sujo"
   faz o Linux montar só leitura ou corromper.
5. Relógio com 3 h de diferença na janela é o UTC, não a conta.
