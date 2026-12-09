#!/usr/bin/env bash
# windows-portatil-vm.sh - o SEU Windows portátil (SSD Kodak) numa máquina virtual, sem gravar nada nele (30/11/2026).
# Pedido do Rafael: "container com o meu Windows portátil para fazer a portabilidade de tudo; se não der, por último".
#
# Como é seguro: o QEMU lê o disco Kodak inteiro só para LEITURA e grava toda mudança num arquivo à parte
# (sobreposição qcow2 em ~/.local/share/windows-portatil). O Kodak continua igual; `--descartar` apaga as mudanças.
# Para que serve: entrar no Windows com a sua senha SEM reiniciar o PC. O cofre do Windows abre lá dentro, e o
# exportar-para-linux.ps1 grava o pacote criptografado na unidade de troca (aparece como um disco no Windows), que o
# Linux lê. Também serve para rodar programas e scripts que só existem no Windows.
#
# Uso:
#   sudo windows-portatil-vm.sh --preparar     UMA vez: deixa o seu usuário LER o disco Kodak (regra do udev, só leitura)
#   sudo windows-portatil-vm.sh --desfazer     tira essa permissão
#   windows-portatil-vm.sh [--manter]          liga a máquina virtual (janela no PC; pelo celular: Moonlight). Cada vez
#                                              começa limpa (--manter reaproveita as mudanças da vez anterior)
#   windows-portatil-vm.sh --descartar         apaga as mudanças feitas dentro da máquina virtual
# Automático: ao entrar no Windows (com a sua senha), o na-vm.ps1 (pasta Inicializar) exporta o pacote criptografado
# para a unidade de troca e desliga a VM em 2 min; ao fechar, este script importa sozinho (importar-segredos-do-windows.py).
# Durante a VM o Kodak é desmontado no Linux (os dois lados nunca mexem no disco ao mesmo tempo) e volta no fim.
# Cuidados: precisa de ~3 GB de RAM livres (recusa se não houver; --forcar ignora). Dentro dele o Windows pode dizer
# "não ativado" (hardware diferente): é só na cópia, o Kodak não muda. Não ligue o Kodak de verdade com a VM aberta.
set -euo pipefail
SERIAL_KODAK="KODAK_SSD_X120_PRO_1TB_C504MH37400150"
REGRA=/etc/udev/rules.d/91-parise-kodak-leitura.rules
USUARIO="${SUDO_USER:-$USER}"
CASA="$(getent passwd "$USUARIO" | cut -d: -f6)"
DIR="$CASA/.local/share/windows-portatil"
TROCA="$DIR/troca"
OVMF_CODE=/usr/share/edk2/ovmf/OVMF_CODE.fd
OVMF_VARS=/usr/share/edk2/ovmf/OVMF_VARS.fd

disco_kodak() {
    for d in /dev/sd?; do
        [ "$(udevadm info -q property -n "$d" 2>/dev/null | sed -n 's/^ID_SERIAL=//p')" = "$SERIAL_KODAK" ] && { echo "$d"; return; }
    done
    return 1
}

case "${1:-}" in
--preparar)
    [ "$(id -u)" -eq 0 ] || { echo "Use: sudo $0 --preparar"; exit 1; }
    cat > "$REGRA" <<EOF
# parise-linux (30/11/2026): $USUARIO pode LER o SSD Kodak (Windows portátil) para a máquina virtual; nunca gravar.
ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ENV{ID_SERIAL}=="$SERIAL_KODAK", RUN+="/usr/bin/setfacl -m u:$USUARIO:r /dev/%k"
EOF
    D=$(disco_kodak) && setfacl -m "u:$USUARIO:r" "$D" && echo "ok: $USUARIO lê $D (Kodak), só leitura" || echo "Kodak não está ligado agora; vale quando ligar"
    exit 0 ;;
--desfazer)
    [ "$(id -u)" -eq 0 ] || { echo "Use: sudo $0 --desfazer"; exit 1; }
    rm -f "$REGRA"; D=$(disco_kodak) && setfacl -x "u:$USUARIO" "$D" || true
    echo "ok: permissão de leitura do Kodak retirada"; exit 0 ;;
--descartar)
    rm -f "$DIR/mudancas.qcow2" "$DIR/uefi-vars.fd"; echo "mudanças da máquina virtual apagadas (o Kodak nunca mudou)"; exit 0 ;;
esac

[ "$(id -u)" -ne 0 ] || { echo "Ligue a máquina virtual SEM sudo."; exit 1; }
D=$(disco_kodak) || { echo "O SSD Kodak não está ligado."; exit 1; }
[ -r "$D" ] || { echo "Sem permissão de leitura em $D: rode uma vez  sudo $0 --preparar"; exit 1; }
livre_mb=$(awk '/MemAvailable/ {print int($2/1024)}' /proc/meminfo)
if [ "$livre_mb" -lt 3300 ] && [ "${1:-}" != "--forcar" ]; then
    echo "Só $livre_mb MB de RAM livres (precisa de ~3300). Feche o navegador ou use --forcar."; exit 1
fi
AQUI="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$DIR" "$TROCA"; chmod 700 "$DIR" "$TROCA"
# o disco muda fora da VM (o Linux grava no Kodak): mudanças velhas sobre o disco novo dariam um NTFS incoerente
[[ " $* " == *" --manter "* ]] || rm -f "$DIR/mudancas.qcow2"
[ -f "$DIR/mudancas.qcow2" ] || qemu-img create -q -f qcow2 -b "$D" -F raw "$DIR/mudancas.qcow2"
[ -f "$DIR/uefi-vars.fd" ] || cp "$OVMF_VARS" "$DIR/uefi-vars.fd"
# unidade de troca: o exportador e a chave PÚBLICA do Linux (o pacote volta por aqui, criptografado)
cp "$AQUI/../windows/exportar-para-linux.ps1" "$TROCA/"
openssl pkey -in "$CASA/.config/parise-linux/ponte-windows.pem" -pubout -out "$TROCA/chave-publica-linux.pem"
echo "Disco de troca do Linux (windows-portatil-vm.sh). O na-vm.ps1 grava aqui o pacote criptografado." > "$TROCA/PONTE-LINUX.txt"
# o Kodak sai do Linux enquanto a VM usa o disco
montados=()
for p in "${D}"?*; do
    m=$(findmnt -nro TARGET "$p" 2>/dev/null) || continue
    udisksctl unmount --no-user-interaction -b "$p" >/dev/null && montados+=("$p") || { echo "Não consegui desmontar $m (algo aberto nele?)."; exit 1; }
done
echo "Ligando o Windows portátil (mudanças em $DIR/mudancas.qcow2; troca de arquivos: $TROCA)."
set +e
qemu-system-x86_64 -name "Windows portatil (Kodak, sem gravar)" \
    -machine q35,accel=kvm -cpu host -smp 4 -m 3G \
    -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" \
    -drive if=pflash,format=raw,file="$DIR/uefi-vars.fd" \
    -device ahci,id=ahci \
    -drive file="$DIR/mudancas.qcow2",if=none,id=kodak,format=qcow2 -device ide-hd,drive=kodak,bus=ahci.0,bootindex=1 \
    -drive file=fat:rw:"$TROCA",if=none,id=troca,format=raw -device ide-hd,drive=troca,bus=ahci.1 \
    -nic user,model=e1000e \
    -device qemu-xhci -device usb-tablet \
    -vga std -display gtk
fim=$?
set -e
for p in "${montados[@]}"; do udisksctl mount --no-user-interaction -b "$p" >/dev/null 2>&1 || echo "remonte $p pelo Dolphin"; done
if [ -f "$TROCA/segredos.bin" ]; then
    echo "Pacote do Windows chegou: importando."
    python3 "$AQUI/importar-segredos-do-windows.py" --pasta "$TROCA" | tee "$DIR/importacao.log"
    notify-send "Windows portátil" "Pacote importado no Linux (detalhes: $DIR/importacao.log)" 2>/dev/null || true
fi
exit $fim
