"""Comandos de Telegram para configurar o mod DragonwildsQoL.

Feito para ser plugado no bot que o host já roda (Python 3.9, só biblioteca padrão).
O bot chama `tratar_comando(texto, eh_host)` quando chega uma mensagem que começa com /mod
e responde no grupo com o texto devolvido.

Comandos (grupo):
  /mod                       -> mostra o estado de cada módulo
  /mod ligar <modulo>        -> liga um módulo
  /mod desligar <modulo>     -> desliga um módulo
  /mod dia <minutos>         -> duração do dia
  /mod noite <minutos>       -> duração da noite
Comandos avançados (só o host):
  /mod set <modulo>.<opcao> <valor>   ex.: /mod set estacoes.raio_metros 15
  /mod padrao                         -> volta a configuração padrão (faz cópia antes)

O mod lê o config.json a cada ~10 s; não é preciso reiniciar o servidor.
"""
import json
import os
import shutil
import tempfile
import time

PASTA_MOD = os.environ.get("RSDW_MOD_DIR", "/srv/rsdw/mods/DragonwildsQoL")
ARQ_CONFIG = os.path.join(PASTA_MOD, "config.json")
ARQ_PADRAO = os.path.join(PASTA_MOD, "config.default.json")
ARQ_ESTADO = os.path.join(PASTA_MOD, "estado.txt")

NOMES = {
    "tempo": "Duração do dia e da noite",
    "clima": "Chuva e raios",
    "estacoes": "Baús ligados às estações",
    "portas": "Portas automáticas",
    "estabilidade": "Limite de estabilidade",
}
# Limites para o grupo não quebrar o jogo com valores absurdos.
LIMITES = {
    "dia_minutos": (2, 240), "noite_minutos": (1, 240),
    "chuva_multiplicador": (0, 5), "raios_multiplicador": (0, 5),
    "raio_metros": (2, 30), "minimo_combustivel": (0, 100),
    "distancia_metros": (1, 10), "fechar_apos_segundos": (1, 30),
    "multiplicador_limite": (1, 5), "recarregar_a_cada_segundos": (5, 300),
}


def _ler():
    caminho = ARQ_CONFIG if os.path.exists(ARQ_CONFIG) else ARQ_PADRAO
    with open(caminho, encoding="utf-8") as f:
        return json.load(f)


def _gravar(cfg):
    # Grava de forma atômica para o mod nunca ler um arquivo pela metade.
    fd, tmp = tempfile.mkstemp(dir=PASTA_MOD, suffix=".tmp")
    os.chmod(tmp, 0o644)  # o servidor (outro usuário, dentro do container) precisa ler
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(cfg, f, ensure_ascii=False, indent=2)
    os.replace(tmp, ARQ_CONFIG)


def _numero(texto, chave):
    try:
        v = float(texto.replace(",", "."))
    except ValueError:
        raise ValueError("'%s' não é um número" % texto)
    lo, hi = LIMITES.get(chave, (None, None))
    if lo is not None and not (lo <= v <= hi):
        raise ValueError("%s precisa ficar entre %s e %s" % (chave, lo, hi))
    return int(v) if v.is_integer() else v


def _estado():
    cfg = _ler()
    rodando = {}
    if os.path.exists(ARQ_ESTADO):
        with open(ARQ_ESTADO, encoding="utf-8") as f:
            for linha in f:
                if "=" in linha:
                    k, v = linha.strip().split("=", 1)
                    rodando[k] = v
    linhas = ["Mods do servidor:"]
    for k, nome in NOMES.items():
        m = cfg["modulos"].get(k, {})
        quero = "ligado" if m.get("ativo") else "desligado"
        real = rodando.get(k, "?")
        extra = "" if real in (quero, "?") else " (no servidor: %s)" % real
        linhas.append("- %s [%s]: %s%s" % (nome, k, quero, extra))
    t = cfg["modulos"]["tempo"]
    linhas.append("Dia %s min, noite %s min." % (t["dia_minutos"], t["noite_minutos"]))
    return "\n".join(linhas)


def tratar_comando(texto, eh_host=False):
    partes = texto.strip().split()
    if not partes or partes[0].split("@")[0] != "/mod":
        return None
    args = partes[1:]
    try:
        if not args:
            return _estado()
        cmd = args[0].lower()
        cfg = _ler()
        if cmd in ("ligar", "desligar") and len(args) == 2:
            mod = args[1].lower()
            if mod not in NOMES:
                return "Módulo desconhecido. Use: " + ", ".join(NOMES)
            cfg["modulos"][mod]["ativo"] = cmd == "ligar"
            _gravar(cfg)
            msg = "%s %s. Vale em até 10 s." % (NOMES[mod], "ligado" if cmd == "ligar" else "desligado")
            if mod == "estabilidade" and cmd == "desligar":
                msg = ("Limite de estabilidade desligado. Os valores normais só voltam quando o servidor "
                       "reiniciar. ATENÇÃO: peças construídas além do limite normal podem cair nesse reinício.")
            return msg
        if cmd in ("dia", "noite") and len(args) == 2:
            chave = cmd + "_minutos"
            cfg["modulos"]["tempo"][chave] = _numero(args[1], chave)
            _gravar(cfg)
            return "Duração do %s: %s min." % (cmd, cfg["modulos"]["tempo"][chave])
        if cmd == "set" and len(args) == 3:
            if not eh_host:
                return "Só o host pode usar /mod set."
            mod, _, opc = args[1].partition(".")
            if mod not in cfg["modulos"] or opc not in cfg["modulos"][mod]:
                return "Opção desconhecida: %s" % args[1]
            atual = cfg["modulos"][mod][opc]
            if isinstance(atual, bool):
                valor = args[2].lower() in ("1", "sim", "true", "ligado", "on")
            else:
                valor = _numero(args[2], opc)
            cfg["modulos"][mod][opc] = valor
            _gravar(cfg)
            return "%s = %s" % (args[1], valor)
        if cmd == "padrao":
            if not eh_host:
                return "Só o host pode usar /mod padrao."
            if os.path.exists(ARQ_CONFIG):
                shutil.copy(ARQ_CONFIG, ARQ_CONFIG + ".%d.bak" % int(time.time()))
            shutil.copy(ARQ_PADRAO, ARQ_CONFIG)
            return "Configuração padrão restaurada (cópia da anterior guardada)."
        return __doc__.split("Comandos (grupo):", 1)[1].split("O mod lê", 1)[0].strip()
    except (ValueError, KeyError, OSError) as e:
        return "Não deu: %s" % e
