#!/usr/bin/env python3
"""vm-windows-foto.py - foto da tela do Windows da janela (QMP screendump), sem roubar o foco. Uso: vm-windows-foto.py ARQ.png"""
import json
import pathlib
import socket
import sys

SOCK = pathlib.Path.home() / ".local/share/vm-windows/qmp.sock"
destino = str(pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "vm-windows.png").resolve())
s = socket.socket(socket.AF_UNIX)
s.connect(str(SOCK))
f = s.makefile("rwb")


def ler():
    while True:
        m = json.loads(f.readline())
        if "event" not in m:
            return m


ler()
for c in ({"execute": "qmp_capabilities"},
          {"execute": "screendump", "arguments": {"filename": destino, "format": "png"}}):
    f.write(json.dumps(c).encode() + b"\n")
    f.flush()
    r = ler()
    if "error" in r:
        sys.exit(r["error"].get("desc"))
print(destino)
