"""Build the separate Orda project without modifying game/."""
from pathlib import Path
import shutil
root = Path(__file__).resolve().parent.parent
dst = root / "orda-build"
if dst.exists():
    raise SystemExit("orda-build already exists; move or remove it first.")
shutil.copytree(root / "game", dst, ignore=shutil.ignore_patterns(".godot", ".git"))
shutil.copytree(root / "orda" / "overlay", dst, dirs_exist_ok=True)
print(dst)
