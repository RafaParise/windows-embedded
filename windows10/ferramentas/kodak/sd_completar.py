# -*- coding: utf-8 -*-
r"""Completa uma pasta do cartão SD do celular com o que só existe no PC (pedido do Rafael, 28/11/2026: "apenas
adicione no cartão SD o que ainda não tem").

SÓ ACRESCENTA: nunca apaga nem sobrescreve nada no cartão (tar -k do Android). Um arquivo conta como "já tem" quando
existe no destino com o mesmo caminho e tamanho; em OUTRO lugar do cartão, com o mesmo nome e tamanho, só vale para
arquivo grande (>= 50 MB: vídeo, ISO, jogo), porque arquivo pequeno de tamanho fixo (save, cartão de memória) pode
ter o mesmo nome e tamanho e conteúdo diferente. O resto vai num fluxo só (tar pelo cabo, `adb exec-in tar -x -k`).

Revisão de 29/11/2026 (agentes): erros de leitura e caminhos > 260 caracteres eram pulados calados (um "faltam 0"
falso); o os.walk seguia junções (lia o C: através de links do Windows antigo); interrompido no meio, o último
arquivo ficava pela metade e o -k o mantinha. Agora: erros contados (saída 2), caminho longo com \\?\, links pulados,
e um diário dos arquivos enviados que, na próxima vez, apaga do cartão só o que ESTE script deixou pela metade.

Uso:
  python sd_completar.py ORIGEM_NO_PC DESTINO_NO_CARTAO [--serial SERIAL0001] [--simular]
"""
import argparse
import json
import os
import subprocess
import sys
import tarfile
import time

CARTAO = "/storage/1A2B-3C4D"
GRANDE = 50 * 2**20
VERSAO_KODAK = "_versao-do-kodak"
DIARIO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sd_completar.diario.json")
# prova lida pelo 27_Kodak_Clone antes de apagar uma pasta do Kodak: "<origem>\t<destino>\t<data>" com 0 faltando
CONFERIDO = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "_logs", "kodak_sd_conferido.txt")


def adb(serial, *args, **kw):
    return subprocess.run(["adb", "-s", serial, *args], capture_output=True, **kw)


def aspas(s):
    """Aspas para o sh do Android (aguenta espaço, acento e apóstrofo)."""
    return "'" + s.replace("'", "'\\''") + "'"


def arquivos_do_cartao(serial):
    """(caminho relativo ao cartão -> tamanho) e o conjunto (nome, tamanho) de tudo no cartão (sem Android/)."""
    # o `find -exec stat {} +` do Android falha calado ("Argument list too long"); em lotes de 500 pelo xargs vem tudo
    r = adb(serial, "shell", f"cd {aspas(CARTAO)} && find . -path ./Android -prune -o -type f -print0 | xargs -0 -n 500 stat -c '%s|%n'")
    por_caminho, por_nome = {}, set()
    for l in r.stdout.decode("utf-8", "replace").splitlines():
        if "|" not in l:
            continue
        s, n = l.split("|", 1)
        try:
            t = int(s)
        except ValueError:
            continue
        por_caminho[n[2:].lower()] = t
        por_nome.add((os.path.basename(n).lower(), t))
    return por_caminho, por_nome


def livre_no_cartao(serial):
    r = adb(serial, "shell", f"df -k {CARTAO}")
    try:
        return int(r.stdout.decode().splitlines()[-1].split()[3]) * 1024
    except (IndexError, ValueError):
        return 0


def eh_link(p):
    return os.path.islink(p) or (hasattr(os.path, "isjunction") and os.path.isjunction(p))


def limpar_meio_copiados(serial, por_caminho):
    """Arquivos do último envio interrompido que ficaram com tamanho errado no cartão: só esses são apagados."""
    if not os.path.exists(DIARIO):
        return 0
    with open(DIARIO, encoding="utf-8") as f:
        envio = json.load(f)
    apagados = 0
    for remoto, tam in envio.get("arquivos", []):
        rel = remoto[len(CARTAO) + 1:].lower()
        if rel in por_caminho and por_caminho[rel] != tam:
            adb(serial, "shell", f"rm -f {aspas(remoto)}")
            apagados += 1
    os.remove(DIARIO)
    return apagados


def principal():
    a = argparse.ArgumentParser()
    a.add_argument("origem")
    a.add_argument("destino")
    a.add_argument("--serial", default="SERIAL0001")
    a.add_argument("--simular", action="store_true")
    o = a.parse_args()
    if not o.destino.startswith(CARTAO + "/"):
        sys.exit(f"o destino tem de ficar dentro do cartão ({CARTAO}/...)")
    rel_dest = o.destino[len(CARTAO) + 1:].lower()
    por_caminho, por_nome = arquivos_do_cartao(o.serial)
    if not o.simular:
        n = limpar_meio_copiados(o.serial, por_caminho)
        if n:
            print(f"apagados {n} arquivo(s) que o envio anterior deixou pela metade")
            por_caminho, por_nome = arquivos_do_cartao(o.serial)
    origem = os.path.abspath(o.origem)
    longo = "\\\\?\\" + origem if not origem.startswith("\\\\") else origem
    erros, links, por_nome_aceitos, conflitos = [], 0, 0, 0
    faltam, total = [], 0
    for raiz, dirs, nomes in os.walk(longo, onerror=lambda e: erros.append(str(e))):
        manter = []
        for d in dirs:
            if eh_link(os.path.join(raiz, d)):
                links += 1
            else:
                manter.append(d)
        dirs[:] = manter
        for n in nomes:
            p = os.path.join(raiz, n)
            if eh_link(p):
                links += 1
                continue
            try:
                t = os.path.getsize(p)
            except OSError as e:
                erros.append(f"{p}: {e}")
                continue
            rel = os.path.relpath(p, longo).replace("\\", "/")
            chave = f"{rel_dest}/{rel}".lower()
            if por_caminho.get(chave) == t:
                continue
            if t >= GRANDE and (n.lower(), t) in por_nome:
                por_nome_aceitos += 1
                continue
            if chave in por_caminho:
                # o cartão tem OUTRA versão no mesmo caminho (editada no celular?): a dele fica intocada e a do Kodak vai
                # ao lado, em _versao-do-kodak/ (revisão de 29/11: nada de nenhum dos dois lados se perde)
                rel = f"{VERSAO_KODAK}/{rel}"
                conflitos += 1
                if por_caminho.get(f"{rel_dest}/{rel}".lower()) == t:
                    continue
            faltam.append((p, rel, t))
            total += t
    livre = livre_no_cartao(o.serial)
    print(f"faltam no cartão: {len(faltam)} arquivo(s), {total / 2**30:.1f} GB; livre no cartão: {livre / 2**30:.1f} GB"
          f"; aceitos por nome e tamanho em outra pasta (só >= 50 MB): {por_nome_aceitos}; links pulados: {links}"
          f"; com outra versão no cartão (a do Kodak vai a {VERSAO_KODAK}/): {conflitos}")
    if erros:
        print(f"NÃO CONFERIDO: {len(erros)} item(ns) ilegível(is), ex.: {erros[:3]}")
        return 2
    if not faltam:
        os.makedirs(os.path.dirname(CONFERIDO), exist_ok=True)
        with open(CONFERIDO, "a", encoding="utf-8") as f:
            f.write(f"{origem}\t{o.destino}\t{time.strftime('%Y-%m-%d %H:%M')}\n")
        print(f"conferido: nada falta no cartão (anotado em {CONFERIDO})")
        return 0
    if o.simular:
        return 1
    if total > livre - 2 * 2**30:
        print("não cabe no cartão (deixo 2 GB de folga): nada foi copiado")
        return 1
    adb(o.serial, "shell", f"mkdir -p {aspas(o.destino)}")
    with open(DIARIO, "w", encoding="utf-8") as f:
        # só o que NÃO existia no cartão no começo desta rodada: o diário nunca aponta para arquivo que já era do cartão
        # (senão a limpeza da rodada seguinte apagaria a versão do celular, que pode ser a única)
        json.dump({"arquivos": [[f"{o.destino}/{rel}", t] for _, rel, t in faltam
                                if f"{rel_dest}/{rel}".lower() not in por_caminho]}, f)
    # -k: o tar do Android (toybox) mantém o arquivo que já existe ("File exists"); nunca sobrescreve no cartão
    proc = subprocess.Popen(["adb", "-s", o.serial, "exec-in", "tar", "-x", "-k", "-f", "-", "-C", o.destino], stdin=subprocess.PIPE)
    feito = 0
    with tarfile.open(fileobj=proc.stdin, mode="w|", format=tarfile.GNU_FORMAT) as tar:
        for i, (p, rel, t) in enumerate(faltam):
            tar.add(p, arcname=rel, recursive=False)
            feito += t
            if i % 200 == 0:
                print(f"  {feito / 2**30:6.1f} de {total / 2**30:.1f} GB ({i + 1} de {len(faltam)})", flush=True)
    if proc.stdin:
        # 29/11 04h50, testado no A12: o "adb exec-in" perde o FIM do fluxo quando o PC termina de escrever antes do
        # celular ler (6 arquivos enviados, 2 chegavam; com 1 MB de zeros depois do fim do tar, chegavam os 6). Zeros
        # depois do fim do arquivo tar são ignorados pelo tar; a folga só garante que o que importa chegue.
        proc.stdin.write(b"\0" * (4 * 2**20))
        proc.stdin.flush()
        proc.stdin.close()
    proc.wait()
    # 29/11 03h: duas rodadas pararam no meio (o tar do celular saiu cedo) e o resto não chegou: registrar o código
    print(f"tar do celular terminou com código {proc.returncode}", flush=True)
    por_caminho, _ = arquivos_do_cartao(o.serial)
    ruins = [rel for _, rel, t in faltam if por_caminho.get(f"{rel_dest}/{rel}".lower()) != t]
    if ruins:
        # 29/11 05h: o tar do celular (toybox 0.8.4) para EM SILÊNCIO (código 0) num item do fluxo e tudo depois dele se
        # perde; rodada após rodada sobravam os mesmos ~4.500 arquivos. Plano B: o que não chegou vai um por um pelo
        # "adb push", e SÓ se o arquivo não existir no cartão (nunca sobrescreve a versão do celular).
        print(f"o tar parou perto de: {ruins[0]}; mando os {len(ruins)} que faltam um por um (adb push)", flush=True)
        origem_de = {rel: p for p, rel, _ in faltam}
        empurrados, pulados, falhas = 0, 0, []
        for n, rel in enumerate(ruins):
            alvo = f"{o.destino}/{rel}"
            if f"{rel_dest}/{rel}".lower() in por_caminho:
                pulados += 1          # existe com outro tamanho (pela metade): a próxima rodada limpa e manda de novo
                continue
            r = adb(o.serial, "push", origem_de[rel], alvo)
            if r.returncode == 0:
                empurrados += 1
            else:
                falhas.append(f"{rel}: {r.stderr.decode('utf-8', 'replace').strip()[-120:]}")
            if n % 200 == 0:
                print(f"  adb push: {n + 1} de {len(ruins)}", flush=True)
        print(f"adb push: {empurrados} enviado(s), {pulados} deixado(s) para a próxima rodada, {len(falhas)} falha(s)"
              + (f" (ex.: {falhas[:3]})" if falhas else ""), flush=True)
        por_caminho, _ = arquivos_do_cartao(o.serial)
        ruins = [rel for _, rel, t in faltam if por_caminho.get(f"{rel_dest}/{rel}".lower()) != t]
    if not ruins and os.path.exists(DIARIO):
        os.remove(DIARIO)
    print(f"copiado e conferido: {len(faltam) - len(ruins)} de {len(faltam)} arquivo(s)"
          + (f"; NÃO chegaram inteiros ao cartão (a próxima rodada limpa os pela metade e manda de novo): {len(ruins)} (ex.: {ruins[:3]})" if ruins else ""))
    return 1 if ruins else 0


if __name__ == "__main__":
    sys.exit(principal())
