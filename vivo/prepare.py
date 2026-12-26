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
    "scripts/gfx/rig.gd": [
        ('\ttree.advance(dt)\n', '\ttree.advance(dt)\n\tif has_meta("vivo_presa"):\n\t\tget_meta("vivo_presa").aggiorna(dt)\n'),
    ],
    "scripts/ui/ui.gd": [
        ('var p := "res://assets/ui/%s.png" % n', 'var p := "res://assets/ui/%s.svg" % n if n.begins_with("vivo/") else "res://assets/ui/%s.png" % n'),
    ],
    "scripts/ui/skill_icon.gd": [
        ('func _process(dt: float) -> void:', '\tif not is_instance_valid(Run.cur):\n\t\treturn\n\tvar f = Run.cur.get("forgia")\n\tif f != null and i.begins_with("tec") and i.substr(3).is_valid_int():\n\t\tvar idx := int(i.substr(3))\n\t\tif idx >= 0 and idx < f.T.size():\n\t\t\tic.texture = UI.tex(f.forma(f.T[idx].f).i)\n\tif i == "attack":\n\t\tvar st = Run.cur.get("disciplina")\n\t\tvar discipline = preload("res://scripts/vivo/disciplina.gd")\n\t\tif st != null and st != "lame" and discipline.STILI.has(st):\n\t\t\tic.texture = UI.tex(discipline.STILI[st].i)\nfunc _process(dt: float) -> void:'),
    ],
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
    "scripts/ui/hud.gd": [  # niente energia: le tecniche hanno solo la ricarica
        ("\tgauge(Rect2(o + Vector2(116, 66), Vector2(w * 0.84, 17)), p.energy / p.s.energy, 0, Color(0.6, 0.26, 1), Color(0.28, 0.08, 0.62))\n", ""),
        ('\ttx(o + Vector2(116 + w * 0.42, 80), "%d / %d" % [int(p.energy), int(p.s.energy)], 14, Color(0.95, 0.9, 1), 1, null, 4)\n', ""),
    ],
    "scripts/world/trap.gd": [  # rosso = pericolo per te; il viola e' delle tue tecniche
        ('Color(1, .3, .05) if kind != "void" else Color(.7, .2, 1)', 'Color(1, .3, .05)'),
    ],
    "scripts/world/breakable.gd": [
        ('{"pot": "hp" if randf() < .6 else "en"}', '{"pot": "hp"}'),
    ],
    "project.godot": [
        ('config/name="NOCTHARA V14"', 'config/name="NOCTHARA Vivo"'),
        ('config/version="1.4.1-orda.14"', 'config/version="1.4.1-vivo.5"'),
        ('"NoctharaV014"', '"NoctharaVivo01"'),
    ],
    "export_presets.cfg": [
        ("Nocthara-Orda-v14.apk", "Nocthara-Vivo-05.apk"),
        ("version/code=19", "version/code=5"),
        ('version/name="1.4.1-orda.14"', 'version/name="1.4.1-vivo.5"'),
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
    for f in (root / "vivo/prove").glob("*"):
        if f.suffix in (".gd", ".tscn"):
            shutil.copy(f, dst / "tools" / f.name)
print(dst)
