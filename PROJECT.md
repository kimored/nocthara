# NOCTHARA — L'Ultima Lama
Action RPG 3D isometrico dark fantasy, offline, senza acquisti né pubblicità. PC Windows + Android/iOS.

**Motore**: Godot 4.8 (MIT): gratuito, stesso progetto per PC e mobile, file di testo, esportazione da riga di comando.
**Premessa**: Vael è una città cresciuta sopra i propri morti. L'Ordine Muto, la gilda che ne custodiva i sigilli, è stato sterminato; resta una sola lama. Tre custodi (Vhorgast, Maelkor, Nyxara) tengono aperta l'Eclissi.

**Ciclo**: menu → spedizione (3 dungeon × 4 difficoltà, modificatori) → stanze, eventi, segreti → custode → bottino → potenzia/crea/abilità → riparti. Modalità senza fine: La Discesa (custode ogni 5 piani).
**Stile (1.4)**: cel shading dark fantasy. Protagonista, nemici, custodi e armi sono illustrazioni a inchiostro rese in 3D: ombre, pieghe e luci sono dipinte nelle texture, la luce del gioco le accompagna; contorno a china, ambienti 3D dipinti. Nessun cerchio fisso sotto il protagonista. Colori: viola/nero = protagonista, bianco+oro = critico, rosso = pericolo, verde = veleno e cura, azzurro = spirito, arancio = fuoco.
**Protagonista**: segno proprio = la luna spezzata e la notte. Mezzaluna d'argento in fronte e sullo spallaccio, chioma raccolta con coda alta e una ciocca bianca, maschera scura, occhi ambra, sciarpa viola in due giri annodata dietro la spalla con code stellate, giacca incrociata, pugnali a mezzaluna. Slot `hood` = Fascia, `cloak` = Sciarpa.
**Nemici**: ognuno ha una sagoma e un colore propri, leggibili dall'alto; il segno comune è l'eclissi (disco nero con corona). Guardia d'Ossa = cresta di cera rossa e scudo · Arciere = cappuccio verde lichene · Tessitrice = ragno d'ossa dal volto umano, spilloni rossi · Discepolo = cappuccio arancio, brache blu · Segugio = pesce abissale a strisce con lanterna · Cavaliere = armatura arrugginita, corna di corallo · Officiante = veste bianca e viola, volto vuoto · Eco = velo azzurro con tre volti · Colosso = cubi di sale con volto di statua · Araldo = demone rosso, brace tra le corna.
**Custodi**: Vhorgast = corona di candele, barba di cera azzurra, cuore di fiamma nel costato, manto cremisi. Maelkor = una torre di prigione al posto della testa, teschio in gabbia sulla spalla, maglio-lanterna. Nyxara = benda con l'occhio dell'eclissi, aureola nera con le fasi lunari, quattro braccia, falce.
**Combattimento frenetico**: buffer 130 ms, colpi concatenabili ogni 0,17–0,27 s (più rapidi salendo di Frenesia), due scatti da 0,16 s che annullano tutto, fermo immagine 20–50 ms, Ritmo → Impeto → Furore → Frenesia, reazioni a catena da passive e leggendari.
**Valori principali**: `game/data/balance.json` (crescita, danni; blocchi `combat`, `frenzy`, `proc`, `vfx`), `procs.json` (reazioni), `vfx.json` (strati degli effetti), `enemies.json`, `bosses.json`, `skills.json`, `tree.json`, `items.json`, `quests.json`, `dungeons.json`; testi in `art/loc.py` → `data/loc/ui.json`.

## Avvio
- Gioco: `build/windows/Nocthara.exe` (tenere accanto `Nocthara.pck`)
- Editor: `tools/godot/godot.exe --path game -e`
- Salvataggi: `%APPDATA%/Nocthara/` (`save.dat`, copia `save.dat.bak`, `settings.json`)

## Strumenti di prova (dalla cartella principale, Git Bash)
`chk.sh` errori di script · `flow.sh` pulsanti, salvataggi, touch, gamepad, ripresa · `bot.sh nome sec --map cata --lv 5` partita automatica · `bot.sh p 100 --map sanc --seed 1 --passaggi 60` un corpo grande come il ninja percorre davvero 60 dungeon · `go.sh nome sec --map … --snap 3,6` schermate in `shots/` · `go.sh st 46 --map cata --lv 30 --rar 4 --stress 10,25,50,100 --sec 7` prova di carico · `lay.sh` foglio di anteprime · `pose.sh nome anim1,anim2 5 boss_king 1.35 14 25` foglio di pose · `go.sh p 7 --map sanc --zoom 8 --nohud --snap 5 --parata mage,golem` mostri in riga · `go.sh c 12 --cards --who knight --dist 5.4 --alt 1.25 --out …` ritratti

## Esportazione
```
bash build.sh          # Windows + APK
python apk_wifi.py     # link usa e getta per scaricare l'APK dal telefono sulla rete di casa
bash build.sh apk      # solo APK (copia temporanea con texture dimezzate; tmp_mobile si può cancellare)
```
- **Android, pubblicazione**: creare una chiave di rilascio propria, impostarla in `game/export_presets.cfg`, passare ad AAB (richiede `gradle_build`), `com.nocthara.game` da confermare. SDK e JDK usati: quelli di `D:/emblazion/android-tools`, in sola lettura.
- **iOS**: preset pronto, ma servono un Mac con Xcode e un Team ID Apple (`application/app_store_team_id`).
- Il nome NOCTHARA non è stato verificato presso i registri dei marchi.
