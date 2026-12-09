#!/bin/bash
# vm-windows-portatil.sh - abre o Windows portatil do SSD USB KODAK numa JANELA do Linux (maquina virtual QEMU/KVM).
# Uso: vm-windows-portatil.sh            abre (pede o passo de root se o disco ainda nao estiver liberado)
#      vm-windows-portatil.sh --conferir so confere (disco, permissao, montagens, QEMU) e nao abre nada
#      vm-windows-portatil.sh colar      DIGITA no Windows o que esta copiado no Linux (vm-windows-colar.py)
# LIGACAO COM O LINUX (06/12): SSH do Windows em 127.0.0.1:2222 (chave ~/.ssh/windows_portatil; o Claude opera o
# Windows por PowerShell), RDP em 127.0.0.1:3390 (vm-windows-rdp.sh: copiar/colar e pastas do Linux), pasta
# ~/Compartilhado-Windows = \\10.0.2.4\qemu no Windows. Do Windows, o Linux e o endereco 10.0.2.2. Portas so no PC.
# Teclado: USB virtual (usb-kbd; o PS/2 nao digitava no Windows, 06/12) e a janela captura o teclado com o mouse em
# cima (grab-on-hover); Ctrl+Alt+G solta.
# Antes, uma vez: sudo ~/Projetos/parise-linux/scripts/configurar-como-root-vm-windows.sh   (libera so este SSD)
# TRAVAS: recusa se QUALQUER particao do SSD estiver montada no Linux (os dois mexendo no mesmo disco = arquivo
# corrompido) e, enquanto a janela estiver aberta, NAO abra as particoes do SSD no gerenciador de arquivos.
# O Windows ve o disco inteiro como SATA; rede pela NAT do QEMU (sai pela internet do PC); sem som (de proposito: nada
# mexe no PipeWire, que derruba o JBL e a TV). Fechar = desligar o Windows por dentro (Iniciar > Desligar).
# Firmware UEFI do Fedora; a memoria de boot (NVRAM) fica em ~/.local/share/vm-windows/. Controle QMP em qmp.sock
# (o Claude tira foto da tela com o comando screendump sem roubar o foco da janela).
set -u
SERIE=C504MH37400150
Q=/home/linuxbrew/.linuxbrew/bin/qemu-system-x86_64
CODE=/usr/share/OVMF/OVMF_CODE.fd
VARS_MODELO=/usr/share/OVMF/OVMF_VARS.fd
PASTA=$HOME/.local/share/vm-windows
VARS=$PASTA/OVMF_VARS.fd

if [ "${1:-}" = "colar" ]; then exec python3 "$(dirname "$0")/vm-windows-colar.py" "${@:2}"; fi

aviso() { notify-send -a "Windows portátil" "Windows portátil" "$1" 2>/dev/null; echo "$1"; }

D=$(lsblk -dno NAME,SERIAL | awk -v s="$SERIE" '$2==s{print "/dev/"$1}')
[ -n "$D" ] || { aviso "O SSD KODAK não está ligado. Conecte o SSD USB e tente de novo."; exit 1; }
MONT=$(lsblk -no MOUNTPOINTS "$D" | grep -v '^$')
if [ -n "$MONT" ]; then
    aviso "Partição do SSD montada no Linux ($MONT). Desmonte (ícone de ejetar no gerenciador de arquivos) e abra de novo."
    exit 1
fi
[ -r "$D" ] || { aviso "Sem leitura do SSD. Rode uma vez: sudo ~/Projetos/parise-linux/scripts/configurar-como-root-vm-windows.sh"; exit 1; }
# 06/12/2026: sem permissao de escrita (ou com --temporario) abre em modo TEMPORARIO: o SSD so e lido e tudo o que o
# Windows mudar vai para um arquivo provisorio que some ao fechar (snapshot do QEMU). Seguro para usar o .gov.
MODO=gravar; OPC_DISCO=""
if [ ! -w "$D" ] || [ "${1:-}" = "--temporario" ]; then MODO=temporario; OPC_DISCO=",readonly=off,snapshot=on"; fi
[ -x "$Q" ] || { aviso "QEMU não instalado: brew install qemu"; exit 1; }
[ -r "$CODE" ] || { aviso "Firmware UEFI não achado em $CODE"; exit 1; }
[ -w /dev/kvm ] || { aviso "Sem acesso ao /dev/kvm"; exit 1; }
pgrep -f "[q]emu-system-x86_64.*$SERIE" >/dev/null && { aviso "A janela do Windows portátil já está aberta."; exit 0; }
if [ "${1:-}" = "--conferir" ]; then echo "tudo pronto: disco $D (modo $MODO), nada montado, QEMU e KVM ok"; exit 0; fi

mkdir -p "$PASTA"
[ -f "$VARS" ] || cp "$VARS_MODELO" "$VARS"
if [ "$MODO" = temporario ]; then
    aviso "Abrindo o Windows portátil em MODO TEMPORÁRIO: nada é gravado no SSD; o que mudar no Windows some ao fechar."
else
    aviso "Abrindo o Windows portátil numa janela (o 1º boot na máquina virtual pode demorar e reconhecer peças novas)."
fi
# Pasta compartilhada so se o QEMU achar o samba (07/12/2026: sem ele o QEMU nem abria; o SSH e o RDP seguem)
SMB=""
for smbd in /home/linuxbrew/.linuxbrew/sbin/samba-dot-org-smbd; do  # link para /usr/bin/smbd (o QEMU do brew procura so aqui)
    [ -x "$smbd" ] && { SMB=",smb=$HOME/Compartilhado-Windows"; break; }
done
[ -n "$SMB" ] || echo "(sem samba no PC: a pasta ~/Compartilhado-Windows nao aparece no Windows; use o SSH/RDP)"
exec "$Q" -name "Windows portátil" \
    -machine q35,accel=kvm -cpu host -smp 4 -m 4096 \
    -rtc base=utc \
    -drive if=pflash,format=raw,readonly=on,file="$CODE" \
    -drive if=pflash,format=raw,file="$VARS" \
    -device ahci,id=ahci \
    -drive file="$D",format=raw,if=none,id=disco,cache=none$OPC_DISCO \
    -device ide-hd,drive=disco,bus=ahci.0,bootindex=1,serial="$SERIE" \
    -nic user,model=e1000e,hostfwd=tcp:127.0.0.1:2222-:22,hostfwd=tcp:127.0.0.1:3390-:3389$SMB \
    -usb -device usb-tablet -device usb-kbd \
    -qmp unix:"$PASTA/qmp.sock",server=on,wait=off \
    -vga std -display gtk,zoom-to-fit=on,grab-on-hover=on
