#!/usr/bin/env python3
"""vm-windows-tecla.py - aperta teclas/combinacoes no Windows da janela pelo QMP (sem roubar o foco).
Uso: vm-windows-tecla.py meta_l+x a ret      (cada argumento = uma combinacao; '+' junta teclas apertadas juntas)
Nomes = qcodes do QEMU (meta_l, alt, ctrl, shift, ret, esc, tab, left, right, up, down, f4, a..z, 0..9...)."""
import json
import pathlib
import socket
import sys
import time

s = socket.socket(socket.AF_UNIX)
s.connect(str(pathlib.Path.home() / ".local/share/vm-windows/qmp.sock"))
f = s.makefile("rwb")


def ler():
    while True:
        m = json.loads(f.readline())
        if "event" not in m:
            return m


def cmd(nome, **arg):
    f.write(json.dumps({"execute": nome, "arguments": arg} if arg else {"execute": nome}).encode() + b"\n")
    f.flush()
    r = ler()
    if "error" in r:
        sys.exit(r["error"].get("desc"))


ler()
cmd("qmp_capabilities")
for combo in sys.argv[1:]:
    cmd("send-key", keys=[{"type": "qcode", "data": k} for k in combo.split("+")], **{"hold-time": 60})
    time.sleep(0.6)
