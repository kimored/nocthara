"""Sincronizza gli asset binari (GLB, PNG, WAV, TTF, orda_meshes) dentro nocthara/
senza duplicarli in Git e senza modificare game/, orda/, vivo/ o lab/.
Uso: python nocthara/sync_assets.py"""
from pathlib import Path
import re
import shutil

ROOT = Path(__file__).resolve().parent.parent
DST = ROOT / "nocthara"


def copy_tree(src: Path, dst: Path) -> int:
    count = 0
    for p in src.rglob("*"):
        if p.is_dir():
            continue
        rel = p.relative_to(src)
        out = dst / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        if not out.exists() or out.stat().st_mtime < p.stat().st_mtime or out.stat().st_size != p.stat().st_size:
            shutil.copy2(p, out)
            count += 1
    return count


def main() -> None:
    copied = 0
    # 1. Asset canonici da game/assets
    copied += copy_tree(ROOT / "game" / "assets", DST / "assets")
    # 2. Animazioni ottimizzate e mesh V14 da orda/overlay
    copied += copy_tree(ROOT / "orda" / "overlay" / "assets", DST / "assets")
    copied += copy_tree(ROOT / "orda" / "overlay" / "orda_meshes", DST / "orda_meshes")
    # 3. 55 icone cel-inked delle 5 classi da lab/overlay/assets
    copied += copy_tree(ROOT / "lab" / "overlay" / "assets", DST / "assets")

    # Stesso limite texture mobile di build.sh / Orda V14 per contenere VRAM e peso APK
    for imp in (DST / "assets").glob("**/*.png.import"):
        pos = imp.as_posix()
        limit = (
            (2048 if imp.name.startswith(("assassin_", "boss_")) else 1024)
            if "/chars/" in pos
            else 1024
            if "/env/" in pos or "/tex/" in pos
            else 512
            if "/weapons/" in pos
            else 0
        )
        if limit:
            txt = imp.read_text(encoding="utf-8")
            new_txt = re.sub(r"process/size_limit=\d+", f"process/size_limit={limit}", txt)
            if new_txt != txt:
                imp.write_text(new_txt, encoding="utf-8")

    print(f"sync_assets OK: {copied} file aggiornati in {DST}")


if __name__ == "__main__":
    main()
