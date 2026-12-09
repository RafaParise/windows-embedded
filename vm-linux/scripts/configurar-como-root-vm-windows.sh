#!/bin/bash
# configurar-como-root-vm-windows.sh - libera o SSD USB KODAK (Windows portatil) para o seu usuario, para a maquina virtual
# do vm-windows-portatil.sh abrir o Windows numa janela do Linux. Rodar UMA vez:
#     sudo ~/Projetos/parise-linux/scripts/configurar-como-root-vm-windows.sh
# O que faz: regra do udev que torna o seu usuario DONO (leitura e escrita) SO deste disco (numero de serie
# C504MH37400150). Os outros discos continuam so do root. 06/12: a 1a versao usava TAG "uaccess", mas nesta versao do
# systemd o uaccess da so LEITURA em disco (ficou user:RafaParise:r--); agora e OWNER + MODE 0660.
# Risco aceito (06/12/2026, pedido do Rafael): qualquer programa do seu usuario passa a poder escrever direto nesse SSD.
# Desfazer: sudo configurar-como-root-vm-windows.sh --desfazer
set -e
REGRA=/etc/udev/rules.d/61-parise-vm-windows.rules
[ "$(id -u)" = 0 ] || { echo "rode com sudo"; exit 1; }
if [ "$1" = "--desfazer" ]; then
    rm -f "$REGRA"
    udevadm control --reload-rules && udevadm trigger --subsystem-match=block
    echo "desfeito: o SSD KODAK voltou a ser so do root"
    exit 0
fi
cat > "$REGRA" <<'EOF'
# parise-linux (06/12/2026): o SSD USB KODAK (Windows portatil) fica com o usuario logado, para a maquina virtual
SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ENV{ID_SERIAL_SHORT}=="C504MH37400150", OWNER="RafaParise", MODE="0660"
EOF
udevadm control --reload-rules && udevadm trigger --subsystem-match=block
sleep 1
D=$(lsblk -dno NAME,SERIAL | awk '$2=="C504MH37400150"{print "/dev/"$1}')
echo "regra ativa: $REGRA"
[ -n "$D" ] && ls -l "$D" || echo "(ligue o SSD KODAK e rode de novo para conferir)"
[ -n "$D" ] && sudo -u RafaParise test -w "$D" && echo "OK: o seu usuario ja grava no SSD (a janela do Windows vai gravar)" || echo "ATENCAO: ainda sem escrita no SSD"
