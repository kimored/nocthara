"""Crea vivo-build/ = game/ + orda/overlay/ + vivo/overlay/. Non modifica game/ ne' orda/.
Uso: python3 vivo/prepare.py [cartella] [--prove]   (--prove aggiunge il giocatore automatico, escluso dall'APK)"""
from pathlib import Path
import re, shutil, sys
root = Path(__file__).resolve().parent.parent
arg = [a for a in sys.argv[1:] if not a.startswith("--")]
dst = Path(arg[0]) if arg else root / "vivo-build"
if dst.exists() and not (dst / ".vivo").exists():
    raise SystemExit(f"{dst} esiste e non e' una cartella creata da questo script.")
for src in ("game", "orda/overlay", "vivo/overlay"):
    shutil.copytree(root / src, dst, dirs_exist_ok=True, ignore=shutil.ignore_patterns(".godot", ".git"))
(dst / ".vivo").write_text("")

# Piccole sostituzioni sul livello Orda: se il testo cambia lo script si ferma invece di produrre un gioco sbagliato.
PATCH = {
    "scripts/core/game.gd": [
        ('run = load("res://orda.gd").new()', 'run = load("res://vivo.gd").new()'),
        ('"NOCTHARA   /   ORDA"', '"NOCTHARA   /   DUNGEON VIVENTE"'),
        ('"Diagnosi V13   /   Preparazione effetti"', '"Vhorgast, il Re Ossario"'),
        ('"mods": [], "seed": 741})', '"mods": ["thirst"], "seed": seme_vivo()})'),
        ('\tProfile._starter()\n', '\tProfile._starter()\n\trandomize()\n'),
        ('func orda_start() -> void:', '''func seme_vivo() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seme="):
			return int(a.substr(7))
	return randi() % 1000000

func orda_start() -> void:'''),
    ],
    "project.godot": [
        ('config/name="NOCTHARA V14"', 'config/name="NOCTHARA Vivo"'),
        ('config/version="1.4.1-orda.14"', 'config/version="1.4.1-vivo.2"'),
        ('"NoctharaV014"', '"NoctharaVivo01"'),
    ],
    "export_presets.cfg": [
        ("Nocthara-Orda-v14.apk", "Nocthara-Vivo-02.apk"),
        ("version/code=19", "version/code=2"),
        ('version/name="1.4.1-orda.14"', 'version/name="1.4.1-vivo.2"'),
        ('"com.nocthara.v014"', '"com.nocthara.vivo01"'),
        ('package/name="NOCTHARA V14"', 'package/name="NOCTHARA Vivo"'),
    ],
}
for f, cambi in PATCH.items():
    s = (dst / f).read_text(encoding="utf8")
    for a, b in cambi:
        if s.count(a) != 1:
            raise SystemExit(f"{f}: atteso una volta, trovato {s.count(a)}: {a}")
        s = s.replace(a, b)
    (dst / f).write_text(s, encoding="utf8")

# Stesse texture ridotte che build.sh usa per la campagna Android.
for f in dst.glob("assets/**/*.png.import"):
    d = f.as_posix()
    n = (2048 if f.name.startswith(("assassin_", "boss_")) else 1024) if "/chars/" in d else 1024 if "/env/" in d or "/tex/" in d else 512 if "/weapons/" in d else 0
    if n:
        s = f.read_text(encoding="utf8")
        f.write_text(re.sub(r"process/size_limit=\d+", f"process/size_limit={n}", s), encoding="utf8")
if "--prove" in sys.argv:
    (dst / "tools").mkdir(exist_ok=True)
    shutil.copy(root / "vivo/prove/dev.gd", dst / "tools/dev.gd")
print(dst)
