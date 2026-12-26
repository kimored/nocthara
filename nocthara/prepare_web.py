"""Prepara una build isolata Web-Lite (web-build/) da nocthara/ per GitHub Pages + Safari (macOS & iOS).
- Non modifica nocthara/, game/, orda/, vivo/ o lab/.
- Renderer WebGL 2 (gl_compatibility), GodotPhysics3D, single-thread (zero COOP/COEP su GitHub Pages!).
- Comprime texture PNG e audio WAV per mantenere il .pck leggero (< 65 MB) e sicuro per la RAM di Safari iOS.
Uso: python3 nocthara/prepare_web.py [cartella_dst]"""
from pathlib import Path
import array
import re
import shutil
import sys
import wave
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "nocthara"
DST = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "web-build"

WEB_PRESET = """
[preset.2]

name="Web"
platform="Web"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="tests/*,*.md,*.py"
export_path="../dist/web/index.html"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.2.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=true
html/export_icon=true
html/custom_html_shell=""
html/head_include="<meta name=\\"viewport\\" content=\\"width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover\\"><meta name=\\"apple-mobile-web-app-capable\\" content=\\"yes\\"><meta name=\\"apple-mobile-web-app-status-bar-style\\" content=\\"black-translucent\\"><style>html,body,#canvas{margin:0;padding:0;width:100%;height:100%;overflow:hidden;background:#080510;touch-action:none;-webkit-user-select:none;user-select:none;}</style>"
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=true
progressive_web_app/ensure_cross_origin_isolation_headers=false
progressive_web_app/offline_page=""
progressive_web_app/icon_144x144=""
progressive_web_app/icon_180x180=""
progressive_web_app/icon_512x512=""
progressive_web_app/background_color=Color(0.03, 0.02, 0.06, 1)
progressive_web_app/display=1
progressive_web_app/orientation=2
"""


def shrink_png(p: Path, max_dim: int) -> None:
    try:
        with Image.open(p) as im:
            w, h = im.size
            if max(w, h) <= max_dim:
                return
            scale = max_dim / float(max(w, h))
            nw, nh = max(4, int(round(w * scale))), max(4, int(round(h * scale)))
            im = im.resize((nw, nh), Image.LANCZOS)
            im.save(p, optimize=True)
    except Exception:
        pass


def shrink_wav(p: Path, target_rate: int = 16000) -> None:
    try:
        with wave.open(str(p), "rb") as rf:
            ch = rf.getnchannels()
            sw = rf.getsampwidth()
            fr = rf.getframerate()
            raw = rf.readframes(rf.getnframes())
        if sw != 2:
            return
        samples = array.array("h")
        samples.frombytes(raw)
        if ch > 1:
            mono = array.array("h", ((samples[i] + samples[i + 1]) // 2 for i in range(0, len(samples) - 1, ch)))
            samples = mono
            ch = 1
        if fr > target_rate:
            step = fr / float(target_rate)
            n_out = max(1, int(len(samples) / step))
            samples = array.array("h", (samples[min(len(samples) - 1, int(i * step))] for i in range(n_out)))
            fr = target_rate
        with wave.open(str(p), "wb") as wf:
            wf.setnchannels(ch)
            wf.setsampwidth(2)
            wf.setframerate(fr)
            wf.writeframes(samples.tobytes())
    except Exception:
        pass


def main() -> None:
    if DST.exists():
        if not (DST / ".web_lite").exists():
            raise SystemExit(f"{DST} esiste e non e' stata creata da prepare_web.py")
        shutil.rmtree(DST)
    shutil.copytree(SRC, DST, ignore=shutil.ignore_patterns(".godot", ".git", "tests", "*.md", "*.py"))
    (DST / ".web_lite").write_text("ok", encoding="utf-8")

    # 1. Configura project.godot per WebGL 2 (gl_compatibility) + GodotPhysics3D (single-thread WASM safe)
    pg = DST / "project.godot"
    txt = pg.read_text(encoding="utf-8")
    txt = txt.replace('config/features=PackedStringArray("4.8", "Forward Plus")', 'config/features=PackedStringArray("4.8", "GL Compatibility")')
    txt = txt.replace('3d/physics_engine="Jolt Physics"', '3d/physics_engine="GodotPhysics3D"')
    txt = txt.replace('renderer/rendering_method.mobile="mobile"', 'renderer/rendering_method="gl_compatibility"\nrenderer/rendering_method.mobile="gl_compatibility"')
    txt = txt.replace("lights_and_shadows/directional_shadow/size=4096", "lights_and_shadows/directional_shadow/size=1024")
    txt = txt.replace("lights_and_shadows/directional_shadow/size.mobile=2048", "lights_and_shadows/directional_shadow/size.mobile=1024")
    txt = txt.replace("lights_and_shadows/positional_shadow/atlas_size=4096", "lights_and_shadows/positional_shadow/atlas_size=1024")
    txt = txt.replace("lights_and_shadows/positional_shadow/atlas_size.mobile=1024", "lights_and_shadows/positional_shadow/atlas_size.mobile=512")
    pg.write_text(txt, encoding="utf-8")

    # 2. Aggiunge preset Web single-thread + PWA a export_presets.cfg
    ep = DST / "export_presets.cfg"
    ep.write_text(ep.read_text(encoding="utf-8").rstrip() + "\n" + WEB_PRESET.strip() + "\n", encoding="utf-8")

    # 3. Riduce texture PNG e imposta compressione lossy WebP (mode=1) per un .pck compatto su Safari iOS
    png_count = 0
    for p in (DST / "assets").rglob("*.png"):
        pos = p.as_posix()
        if "/ui/" in pos:
            lim = 512
        elif "/chars/" in pos:
            lim = 512 if p.name.startswith(("assassin_", "boss_")) else 384
        elif "/weapons/" in pos:
            lim = 256
        elif "/env/" in pos or "/tex/" in pos:
            lim = 256
        else:
            lim = 384
        shrink_png(p, lim)
        png_count += 1
        imp = Path(str(p) + ".import")
        if imp.exists():
            s = imp.read_text(encoding="utf-8")
            s = re.sub(r"compress/mode=\d+", "compress/mode=1", s)
            s = re.sub(r"compress/lossy_quality=[0-9.]+", "compress/lossy_quality=0.68", s)
            s = re.sub(r"process/size_limit=\d+", f"process/size_limit={lim}", s)
            imp.write_text(s, encoding="utf-8")

    # 4. Riduce audio WAV a 16 kHz mono + compressione IMA-ADPCM (compress/mode=2) in Godot
    wav_count = 0
    for p in (DST / "assets").rglob("*.wav"):
        shrink_wav(p, 16000)
        wav_count += 1
        imp = Path(str(p) + ".import")
        if imp.exists():
            s = imp.read_text(encoding="utf-8")
            s = re.sub(r"compress/mode=\d+", "compress/mode=2", s)
            imp.write_text(s, encoding="utf-8")

    total_mb = sum(f.stat().st_size for f in (DST / "assets").rglob("*") if f.is_file()) / (1024 * 1024)
    print(f"prepare_web OK: {png_count} PNG, {wav_count} WAV ridotti -> assets {total_mb:.1f} MB in {DST}")


if __name__ == "__main__":
    main()
