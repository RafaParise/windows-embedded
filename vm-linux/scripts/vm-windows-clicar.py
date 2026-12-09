#!/usr/bin/env python3
"""vm-windows-clicar.py X Y - clica no ponto (X,Y) da tela do Windows (coordenadas da foto do vm-windows-foto.py,
1280x800 por padrao; --tela LxA para outra resolucao) pelo mouse absoluto (usb-tablet) via QMP."""
import json, pathlib, socket, sys, time
args = [a for a in sys.argv[1:] if not a.startswith("--tela")]
tela = next((a.split("=")[1] for a in sys.argv[1:] if a.startswith("--tela=")), "1280x800")
L, A = (int(v) for v in tela.split("x"))
x, y = int(args[0]), int(args[1])
s = socket.socket(socket.AF_UNIX); s.connect(str(pathlib.Path.home() / ".local/share/vm-windows/qmp.sock"))
f = s.makefile("rwb")
def ler():
    while True:
        m = json.loads(f.readline())
        if "event" not in m:
            return m
def ev(eventos):
    f.write(json.dumps({"execute": "input-send-event", "arguments": {"events": eventos}}).encode() + b"\n"); f.flush(); return ler()
ler(); f.write(b'{"execute":"qmp_capabilities"}\n'); f.flush(); ler()
ax, ay = round(x * 32767 / (L - 1)), round(y * 32767 / (A - 1))
ev([{"type": "abs", "data": {"axis": "x", "value": ax}}, {"type": "abs", "data": {"axis": "y", "value": ay}}])
time.sleep(0.15)
ev([{"type": "btn", "data": {"down": True, "button": "left"}}]); time.sleep(0.08)
ev([{"type": "btn", "data": {"down": False, "button": "left"}}])
print(f"clique em {x},{y}")
