# -*- coding: utf-8 -*-
r"""Roda o sd_completar.py SÓ com a tela do celular apagada (29/11/2026: a cópia pelo cabo deixava o Ordoc sem
resposta: "tempo limite esgotado na conversa com o navegador").

29/11/2026 02h: tela acesa = a cópia CONGELA (processo suspenso, nada passa pelo cabo) e continua do mesmo ponto
quando a tela apaga; antes ela era morta e a comparação de ~30 min recomeçava do zero a cada vez que o Rafael olhava
o celular. A saída do sd_completar vai para _logs\kodak_sd_completar.log (no pipe ela podia encher e travar a cópia).
Cabo solto ou erro: tenta de novo (até 5 vezes por pasta); a pasta só conta como pronta com a prova "faltam 0".

Uso: python sd_fila.py [--serial SERIAL0001]   (ou COPIAR-PARA-O-CARTAO.bat, numa janela própria)
"""
import argparse
import os
import subprocess
import sys
import time

import psutil

AQUI = os.path.dirname(os.path.abspath(__file__))
LOG = os.path.join(os.path.dirname(os.path.dirname(AQUI)), "_logs", "kodak_sd_completar.log")
FILA = [
    (r"F:\Projetos\Criador De Apps Pedagógicos", "/storage/1A2B-3C4D/Projetos/Criador De Apps Pedagógicos"),
    (r"F:\Users\SEU_USUARIO\OneDrive\Desktop\ARENA", "/storage/1A2B-3C4D/Kodak-F/OneDrive-Desktop-ARENA"),
    (r"F:\Users\SEU_USUARIO\OneDrive\Documents\ARENA", "/storage/1A2B-3C4D/Kodak-F/OneDrive-Documents-ARENA"),
    (r"F:\Cartão SD", "/storage/1A2B-3C4D/Kodak-F/Cartão SD"),
]
TENTATIVAS = 5


def tela_acesa(serial):
    """True = acesa; False = apagada; None = celular fora do cabo."""
    try:
        r = subprocess.run(["adb", "-s", serial, "shell", "dumpsys power | grep -m1 mWakefulness="],
                           capture_output=True, text=True, timeout=30)
    except subprocess.TimeoutExpired:
        return None
    if r.returncode != 0:
        return None
    return "Awake" in r.stdout


def arvore(pid):
    try:
        p = psutil.Process(pid)
        return [p] + p.children(recursive=True)
    except psutil.NoSuchProcess:
        return []


def congelar(pid, sim):
    for p in arvore(pid):
        try:
            p.suspend() if sim else p.resume()
        except psutil.NoSuchProcess:
            pass


def agora():
    return time.strftime("%H:%M")


def esperar_tela_apagada(serial):
    while True:
        acesa = tela_acesa(serial)
        if acesa is False:
            return
        time.sleep(60)


def conferido(origem, destino, serial, env):
    """A simulação grava a prova (0 faltando) que o 27 exige antes de apagar a pasta do Kodak."""
    r = subprocess.run([sys.executable, os.path.join(AQUI, "sd_completar.py"), origem, destino, "--serial", serial, "--simular"],
                       env=env, capture_output=True, text=True, encoding="utf-8")
    ultima = ((r.stdout or "").strip().splitlines() or ["(sem saída)"])[-1]
    print(f"{agora()} prova: {ultima}", flush=True)
    return r.returncode == 0


def principal():
    a = argparse.ArgumentParser()
    a.add_argument("--serial", default="SERIAL0001")
    o = a.parse_args()
    env = dict(os.environ, PYTHONIOENCODING="utf-8")
    os.makedirs(os.path.dirname(LOG), exist_ok=True)
    for origem, destino in FILA:
        for tentativa in range(1, TENTATIVAS + 1):
            esperar_tela_apagada(o.serial)
            print(f"{agora()} tela apagada: copiando {origem} (tentativa {tentativa})", flush=True)
            with open(LOG, "a", encoding="utf-8") as log:
                log.write(f"\n===== {time.strftime('%Y-%m-%d %H:%M')} {origem}\n")
                log.flush()
                p = subprocess.Popen([sys.executable, "-u", os.path.join(AQUI, "sd_completar.py"), origem, destino, "--serial", o.serial],
                                     env=env, stdout=log, stderr=subprocess.STDOUT)
                congelado = False
                while p.poll() is None:
                    time.sleep(20)
                    acesa = tela_acesa(o.serial)
                    if acesa and not congelado:
                        congelar(p.pid, True)
                        congelado = True
                        print(f"{agora()} tela acesa: cópia congelada (continua do mesmo ponto quando apagar)", flush=True)
                    elif acesa is False and congelado:
                        congelar(p.pid, False)
                        congelado = False
                        print(f"{agora()} tela apagada: cópia continuando", flush=True)
                    # acesa is None (cabo solto): não mexe; o adb cai e o sd_completar termina com erro
            print(f"{agora()} sd_completar terminou (código {p.returncode}); detalhes em {LOG}", flush=True)
            if conferido(origem, destino, o.serial, env):
                break
            time.sleep(60)
        else:
            print(f"{agora()} NÃO CONFERIDO depois de {TENTATIVAS} tentativas: {origem} (o 27 não apaga esta pasta)", flush=True)
    print(f"{agora()} fila do cartão concluída", flush=True)


if __name__ == "__main__":
    principal()
