#!/usr/bin/env python3
"""publicar.py - monta a vitrine PUBLICA windows-embedded (09/12/2026, fase 6 do roteiro da casa-mae).

Junta o WinOptimizador (Windows 10 IoT/LTSC enxuto, SSD USB portatil) e os scripts do Windows portatil numa janela do
Linux (QEMU/KVM, do parise-linux). Repositorio novo, sem historico, so a lista permitida, com as trocas e a varredura
da vitrine do android-embedded.

  python3 ferramentas/publicar.py              simulacao
  python3 ferramentas/publicar.py --aplicar    grava em ~/Projetos/windows-embedded e faz commit LOCAL

Fora: _logs, _baseline, _auditoria, _metricas, _analise_pc_atual, _incompleto (medicoes deste PC), memoria do Claude,
pedidos com numero de serie de disco, sem-pin.ps1 (enfraquece o login), importacao de segredos e chaves.
Criar no GitHub e tornar publico: so com o "sim" do Rafael.
"""
import importlib.util
import pathlib
import subprocess
import sys

P = pathlib.Path.home() / "Projetos"
CASA = P / "Android Embeeded"
AQUI = pathlib.Path(__file__).resolve().parent.parent
DESTINO = P / "windows-embedded"

FONTES = [
    (AQUI, "windows10", None),  # None = todos os arquivos do git menos FORA
    (P / "parise-linux", "vm-linux", ["scripts/configurar-como-root-vm-windows.sh", "scripts/vm-windows-clicar.py",
                                      "scripts/vm-windows-colar.py", "scripts/vm-windows-foto.py",
                                      "scripts/vm-windows-portatil.sh", "scripts/vm-windows-tecla.py",
                                      "scripts/windows-portatil-vm.sh", "scripts/windows/ligar-ssh-windows.ps1"]),
]
FORA = ("_logs/", "_baseline/", "_auditoria/", "_metricas/", "_analise_pc_atual/", "_incompleto/", "memoria-claude/",
        "claude-legacy", "PROMPTS_CLAUDE_CODE.md", "CLAUDE.md", ".sync-github.json", "PEDIDO-CLONE-KODAK", "PENDENCIAS.md",
        "PLANO-SD-QUANDO-TIVER-ROOT", "NoDamage.bat", ".amgp", "prolasso.ini", "vitrine/", "ferramentas/sync/")
# o perfil do Windows do dono vira um marcador (quem usa troca pelo seu), nas grafias que aparecem no codigo
EXTRA = [("IP_DO_CELULAR", "IP_DO_CELULAR"), ("Users\\\\passo", "Users\\\\SEU_USUARIO"), ("Users\\SEU_USUARIO", "Users\\SEU_USUARIO"),
         ("Users/SEU_USUARIO", "Users/SEU_USUARIO"), ('Windows "SEU_USUARIO"', 'Windows "SEU_USUARIO"')]
FALSOS = ("@escola.br", "@x.com", ".service")


def _publicar_da_casa():
    spec = importlib.util.spec_from_file_location("publicar", CASA / "scripts" / "publicar.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def lista():
    itens = []
    for raiz, pasta, permitidos in FONTES:
        arquivos = subprocess.run(["git", "ls-files"], cwd=raiz, capture_output=True, text=True, check=True).stdout.split("\n")
        for a in filter(None, arquivos):
            if (permitidos is None or a in permitidos) and not any(f in a for f in FORA):
                itens.append((raiz / a, f"{pasta}/{a}"))
    for arq in sorted((AQUI / "vitrine").rglob("*")):
        if arq.is_file():
            itens.append((arq, str(arq.relative_to(AQUI / "vitrine"))))
    itens.append((CASA / "memoria" / "publico-root" / "LICENSE", "LICENSE"))
    return itens


def main():
    aplicar = "--aplicar" in sys.argv
    pub = _publicar_da_casa()
    trocas, proibidos = pub.carrega_trocas()
    saida, problemas = [], []
    for origem, rel in lista():
        dados = origem.read_bytes()
        try:
            texto = dados.decode("utf-8")
        except UnicodeDecodeError:
            try:
                if not dados.startswith((b"\xff\xfe", b"\xfe\xff")):  # so texto UTF-16 com marca (.reg, .ps1 antigos)
                    raise UnicodeDecodeError("utf-16", dados, 0, 1, "sem BOM")
                texto = dados.decode("utf-16")
            except UnicodeDecodeError:
                problemas += [f"{rel}: dado proibido num binario" for p in proibidos if p.encode() in dados]
                saida.append((rel, dados))
                continue
            novo = pub.transforma(texto, trocas + EXTRA)
            problemas += [a for a in pub.achados(rel, novo, proibidos) if not (" e-mail " in a and a.endswith(FALSOS))]
            saida.append((rel, novo.encode("utf-16")))
            continue
        novo = pub.transforma(texto, trocas + EXTRA)
        problemas += [a for a in pub.achados(rel, novo, proibidos) if not (" e-mail " in a and a.endswith(FALSOS))]
        saida.append((rel, novo.encode("utf-8")))
    print(f"windows-embedded: {len(saida)} arquivos")
    if problemas:
        print("RECUSADO:", *problemas[:60], sep="\n  ")
        return 1
    print("Varredura limpa.")
    if not aplicar:
        print("Simulacao. --aplicar grava em", DESTINO, "(commit local).")
        return 0
    DESTINO.mkdir(parents=True, exist_ok=True)
    if not (DESTINO / ".git").is_dir():
        subprocess.run(["git", "init", "-q", "-b", "main"], cwd=DESTINO, check=True)
    nomes = {r for r, _ in saida}
    for velho in DESTINO.rglob("*"):
        if velho.is_file() and ".git" not in velho.relative_to(DESTINO).parts and str(velho.relative_to(DESTINO)) not in nomes:
            velho.unlink()
    for rel, dados in saida:
        alvo = DESTINO / rel
        alvo.parent.mkdir(parents=True, exist_ok=True)
        alvo.write_bytes(dados)
    subprocess.run(["git", "add", "-A"], cwd=DESTINO, check=True)
    r = subprocess.run(["git", "commit", "-q", "-m", "windows-embedded: vitrine gerada por ferramentas/publicar.py"], cwd=DESTINO)
    print("Gravado em", DESTINO, "(commit local)" if r.returncode == 0 else "(nada mudou)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
