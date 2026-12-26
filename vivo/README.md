# NOCTHARA — Dungeon vivente (prototipo 2)

Terzo strato sopra `game/` (campagna) e `orda/overlay/` (ottimizzazioni e grafica fino alla V14), che restano intatti.

    python3 vivo/prepare.py                 # crea vivo-build/
    godot --headless --path vivo-build --import
    godot --headless --path vivo-build --export-debug Android build/Nocthara-Vivo-02.apk

App separata: `com.nocthara.vivo01`, "NOCTHARA Vivo". Nessun salvataggio tra una discesa e l'altra.

## Una discesa
Forgia al centro → 6, 7 o 8 stanze (3 sono sigilli) in qualunque ordine → Trono di Vhorgast, chiuso finché i sigilli non sono decisi.

| Stanza | Nemici | Regole |
|---|---|---|
| Combattimento | 8-12 | attraversabile senza combattere; premio: un potere |
| Difficile | 12-16 | a due gruppi, con un colosso; un potere e una fiala |
| Élite | 5-10 | grate chiuse; un potere con +2 livelli e una fiala |
| Sigillo | 6-12 | parte quando il giocatore lo sfida; poi spezza / assorbi |
| Fonte | 0 | 35% di vita e una benedizione (solo nelle piante da 7-8 stanze) |

- **Porte**: vicino a una porta si legge che cosa c'è oltre, quanti nemici, premio e conseguenza se la si salta.
- **Sigilli**: Lama, Ossa, Corona. Ogni scelta costa. *Spezzare* toglie un potere al Re, ma toglie qualcosa anche al giocatore (danni, vita massima o energia) e fa crollare una stanza non ancora vista. *Assorbire* rende più forti tutti e due, cura il 30% e agita il dungeon (`SIGILLI` in `vivo.gd`, `re.gd`).
- **Dungeon vivo** (`_muta`): a ogni sigillo le scorciatoie si aprono o si chiudono; assorbire indurisce una stanza non vista (due poteri) oppure rialza i morti in una già liberata.
- **Stanze saltate**: ognuna dà guardie e +5% vita al Re.
- **Forgia** (`tecniche.gd`): tre pulsanti (Attacco ogni 4º colpo, Schivata, Abilità) × sei poteri, fino al livello 3. Un potere già posseduto sale di livello. L'icona del potere compare sul pulsante che lo fa partire.
- **Ambienti** (`ambienti.gd`, `costruttore.gd`): otto ambienti senza ripetizioni nella stessa discesa; ognuno decide muri, pavimento, luce, forma, ostacoli e nemici. Quattro arie cambiano sole, nebbia e abisso di tutta la discesa.
- **Ultimi nemici**: quando ne restano al massimo 4 vengono a cercare il giocatore, e una freccia indica quelli fuori schermo.

## Prestazioni
Riusati da Orda: riserva di nemici (circa 45), preriscaldamento degli effetti, attacchi limitati, danni sommati, HUD a 30 Hz. In più le stanze lontane dormono e scheletri, segugi, corrotti e cavalieri usano su telefono modelli compatti come nella V14 (il protagonista no); anche i muri di prigione e santuario sono alleggeriti. Il telefono vero non è ancora stato misurato.

## Prove
`python3 vivo/prepare.py CARTELLA --prove`, importare, poi
`godot --headless --path CARTELLA --fixed-fps 60 -- --mobile --dev --seme=3 --giri=1 --stile=tutto|sigilli --sigilli=spezza|assorbi|misto --schiva=0.5`.
Il giocatore automatico trova blocchi ed errori; la durata e la difficoltà vere vanno giudicate da una persona. `--seme=N` ripete la stessa discesa.

## Equilibrio
`VITA_RE`, `DANNO_RE`, `VITA_NEMICI`, `DANNO_NEMICI`, `QUANTI` in cima a `overlay/vivo.gd`; `k` e `cd` delle azioni e `FORZA` in `tecniche.gd`.

Ultima misura (giocatore automatico, stessi 12 semi, `--schiva=0.7`, con `VITA_RE` 3.2): spezzando sempre 3 vittorie su 12, assorbendo sempre 5 su 12. Poi `VITA_RE` è sceso a 2.9.
