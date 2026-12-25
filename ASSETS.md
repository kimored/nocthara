# Provenienza delle risorse
Nessun asset scaricato: tutto è generato dagli script in `art/`, su questo computer.

| Risorsa | Origine |
|---|---|
| Protagonista | `ninja.sh`: `ninja_geo.py` (scultura; mani e dita in `lib/mani.py`, presa in `lib/presa.py`), `figura_bl.py` (mesh, UV, ossa), `ninja_paint.py` (pittura a inchiostro); misure e disegni comuni in `lib/ninjadef.py` |
| Pugnali | `lame.py` (manico e anello seguono le misure di `lib/presa.py`) |
| Nemici, custodi, altre armi | `mostro.sh nome…`: `mostri_geo.py`, `custodi_geo.py`, `armi_geo.py` (scultura), `figura_bl.py` (mesh, UV, ossa), `mostri_paint.py`, `custodi_paint.py`, `armi_paint.py` (pittura a inchiostro); proporzioni e ossa in `lib/mostridef.py`, strumenti comuni in `lib/forma.py`, `lib/sdf.py`, `lib/china.py` |
| Corpo d'ombra per cloni e scie | `lite.py` (rimodellato dal protagonista) |
| Ambienti, oggetti di scena, pavimenti | `env.py`, `floors.py`, `tiles.py` |
| Pittura cel di ambienti e oggetti | `paint.py`, `item_ink.py`; originali non dipinti in `art/tex_src/` (non sovrascriverli con quelli dipinti) |
| Animazioni | `game/tools/build_anims.gd` (pose e curve scritte a mano) |
| Icone, cornici, simboli | `ui.py`, `hud.py`, `icons.py`; equipaggiamento: `game/tools/icone.tscn`, poi `icone_eq.py`; pugnali: `icone_lame.py` |
| Carattere dei titoli | `font.py` (disegno originale) |
| Musica, effetti, voci dei mostri | `audio.py` (sintesi) |
| Immagini dei dungeon | fotogrammi del gioco (`--cards`; per il ninja `--anim menu_lama --a 2.3`), ritagliati a 640×427 |
| Ritratto e icona dell'app | `game/tools/portrait.tscn`, poi `appicon.py` |

Rifare il ninja: `bash art/ninja.sh` (tutto) oppure solo i passi che servono, `geo bl paint anim view`; `--bozza` dipinge in fretta, `SOLO="sciarpa busto"` riscolpisce solo quei pezzi. Poi `lite.py` (copie d'ombra), `portrait.tscn` e `appicon.py`, `icone.tscn` (con `--fixed-fps 60`) e `icone_eq.py`. Controlli: `zoom.sh`, `pose.sh`, `gioco3.sh`.

Rifare un mostro: `J=3 bash mostro.sh knight boss_king sword` (al massimo 4 alla volta: la scultura usa molta memoria). Anteprima senza Blender: `python art/vista.py knight` (`--creta` solo forme, `--vicino` primi piani) → `shots/v_knight.png`. Modelli, texture e generatori della 1.3 sono in `backup_1.3/`.

## Dipendenze
| Componente | Licenza | Nel gioco |
|---|---|---|
| Godot Engine 4.8 e librerie incluse | MIT e compatibili (testo nei Crediti) | sì |
| Open Sans (carattere predefinito di Godot, testo corrente) | SIL OFL 1.1 | sì |
| Blender 5.3 | GPL, solo strumento: non vincola i risultati | no |
| Python, numpy, scipy, Pillow, fontTools, scikit-image, numba | BSD/MIT/HPND | no |
