#!/usr/bin/env python3
"""vm-windows-colar.py - "cola" no Windows da janela (vm-windows-portatil.sh) o que esta copiado no Linux, DIGITANDO
tecla por tecla pelo controle QMP do QEMU (a area de transferencia comum exigiria instalar um agente dentro do Windows).

Uso:  vm-windows-colar.py                 digita o que estiver copiado (wl-paste) no campo com o cursor no Windows
      vm-windows-colar.py --texto "abc"   digita o texto dado
      vm-windows-colar.py --us            teclado do Windows em ingles (padrao: portugues ABNT2)
Antes: clique no campo dentro da janela do Windows. Limite: 2000 caracteres. Letras com acento usam as teclas mortas
do ABNT2 (´ ~ ^ `). Caractere que o teclado nao tem e pulado e avisado.
"""
import argparse
import json
import pathlib
import socket
import subprocess
import sys
import time

SOCK = pathlib.Path.home() / ".local/share/vm-windows/qmp.sock"
LIMITE = 2000

# tecla fisica (qcode do QEMU) de cada caractere; ("shift", tecla) = com Shift
BASE = {c: c for c in "abcdefghijklmnopqrstuvwxyz"}
BASE.update({str(d): str(d) for d in range(10)})
BASE.update({" ": "spc", "\n": "ret", "\t": "tab", "-": "minus", "=": "equal", ",": "comma", ".": "dot"})
SHIFT_NUM = {"!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "&": "7", "*": "8", "(": "9", ")": "0",
             "_": "minus", "+": "equal", "<": "comma", ">": "dot"}
ABNT2 = {";": "slash", "/": "ro", "\\": "less", "'": "grave_accent", "[": "bracket_right", "]": "backslash",
         "ç": "semicolon"}
ABNT2_SHIFT = {":": "slash", "?": "ro", "|": "less", '"': "grave_accent", "{": "bracket_right", "}": "backslash",
               "Ç": "semicolon"}
# acento = tecla morta + letra
MORTAS = {"´": ("bracket_left", False), "`": ("bracket_left", True), "~": ("apostrophe", False),
          "^": ("apostrophe", True)}
ACENTOS = {"á": "´a", "é": "´e", "í": "´i", "ó": "´o", "ú": "´u", "à": "`a", "ã": "~a", "õ": "~o", "â": "^a",
           "ê": "^e", "ô": "^o", "ü": None}
US = {";": "semicolon", "/": "slash", "\\": "backslash", "'": "apostrophe", "[": "bracket_left",
      "]": "bracket_right", "`": "grave_accent"}
US_SHIFT = {":": "semicolon", "?": "slash", "|": "backslash", '"': "apostrophe", "{": "bracket_left",
            "}": "bracket_right", "~": "grave_accent", "^": "6"}


def teclas(c, us):
    """Lista de combinacoes (cada uma = lista de qcodes apertados juntos) para digitar o caractere; [] se nao der."""
    if c in BASE:
        return [[BASE[c]]]
    if c.isalpha() and c.lower() in BASE and c.isascii():
        return [["shift", c.lower()]]
    if c in SHIFT_NUM:
        return [["shift", SHIFT_NUM[c]]]
    mapa, mapa_s = (US, US_SHIFT) if us else (ABNT2, ABNT2_SHIFT)
    if c in mapa:
        return [[mapa[c]]]
    if c in mapa_s:
        return [["shift", mapa_s[c]]]
    if not us:
        if c in MORTAS:  # o proprio sinal: tecla morta + espaco
            k, s = MORTAS[c]
            return [(["shift", k] if s else [k]), ["spc"]]
        base = c.lower()
        if base in ACENTOS and ACENTOS[base]:
            morta, letra = ACENTOS[base]
            k, s = MORTAS[morta]
            return [(["shift", k] if s else [k]), (["shift", letra] if c.isupper() else [letra])]
    return []


class Qmp:
    def __init__(self, caminho):
        self.s = socket.socket(socket.AF_UNIX)
        self.s.connect(str(caminho))
        self.f = self.s.makefile("rwb")
        self.ler()  # saudacao
        self.cmd("qmp_capabilities")

    def ler(self):
        while True:
            m = json.loads(self.f.readline())
            if "event" not in m:
                return m

    def cmd(self, nome, **arg):
        self.f.write(json.dumps({"execute": nome, "arguments": arg} if arg else {"execute": nome}).encode() + b"\n")
        self.f.flush()
        r = self.ler()
        if "error" in r:
            raise RuntimeError(r["error"].get("desc"))
        return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--texto")
    ap.add_argument("--us", action="store_true")
    ap.add_argument("--notificar", action="store_true")
    a = ap.parse_args()
    texto = a.texto
    if texto is None:
        r = subprocess.run(["wl-paste", "--no-newline"], capture_output=True, text=True)
        texto = r.stdout
    texto = (texto or "").replace("\r\n", "\n")
    if not texto:
        sys.exit("nada copiado no Linux")
    if len(texto) > LIMITE:
        sys.exit(f"texto grande demais ({len(texto)} caracteres; limite {LIMITE})")
    if not SOCK.exists():
        sys.exit("a janela do Windows nao esta aberta (ou foi aberta sem o controle QMP: feche e abra de novo)")
    q = Qmp(SOCK)
    pulados = set()
    for c in texto:
        combos = teclas(c, a.us)
        if not combos:
            pulados.add(c)
            continue
        for combo in combos:
            q.cmd("send-key", keys=[{"type": "qcode", "data": k} for k in combo], **{"hold-time": 40})
            time.sleep(0.06)
    msg = (f"digitados {len(texto) - sum(texto.count(p) for p in pulados)} caracteres"
          + (f"; pulados (o teclado nao tem): {''.join(sorted(pulados))}" if pulados else ""))
    print(msg)
    avisar(msg)


def avisar(msg):
    """--notificar (atalho do menu): o resultado aparece como aviso do KDE, nao num terminal."""
    if "--notificar" in sys.argv:
        subprocess.run(["notify-send", "-a", "Windows portátil", "Colar no Windows", str(msg)[:300]])


if __name__ == "__main__":
    try:
        main()
    except SystemExit as e:
        if e.code not in (0, None):
            avisar(e.code)
        raise
    except Exception as e:  # noqa: BLE001 - no atalho, qualquer falha vira aviso
        avisar(f"falhou: {e}")
        raise
