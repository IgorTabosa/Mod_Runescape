"""Teste rápido dos comandos /mod num diretório temporário."""
import os, shutil, sys, tempfile
AQUI = os.path.dirname(os.path.abspath(__file__))
d = tempfile.mkdtemp()
shutil.copy(os.path.join(AQUI, "..", "DragonwildsQoL", "config.default.json"), d)
os.environ["RSDW_MOD_DIR"] = d
sys.path.insert(0, os.path.join(AQUI, "..", "telegram"))
import rsdw_mod_cmds as m
casos = [("/mod", 0), ("/mod ligar tempo", 0), ("/mod dia 60", 0), ("/mod dia 9999", 0),
         ("/mod set estacoes.raio_metros 15", 0), ("/mod set estacoes.raio_metros 15", 1),
         ("/mod set portas.ativo sim", 1), ("/mod x", 0), ("/mod", 0), ("/outro", 0)]
for c, h in casos:
    print(">", c, "|", m.tratar_comando(c, bool(h)))
