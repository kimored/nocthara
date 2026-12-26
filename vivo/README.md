# NOCTHARA — Dungeon vivente (prototipo 1)

Terzo strato sopra `game/` (campagna) e `orda/overlay/` (ottimizzazioni e grafica fino alla V14), che restano intatti.

    python3 vivo/prepare.py                 # crea vivo-build/
    godot --headless --path vivo-build --import
    godot --headless --path vivo-build --export-debug Android build/Nocthara-Vivo-01.apk

App separata: `com.nocthara.vivo01`, "NOCTHARA Vivo". Nessun salvataggio tra una discesa e l'altra.

## Una discesa
Forgia al centro → 6, 7 o 8 stanze (3 sono sigilli) in qualunque ordine → Trono di Vhorgast, chiuso finché i sigilli non sono decisi.

| Stanza | Nemici | Regole |
|---|---|---|
| Combattimento | 8-12 | attraversabile senza combattere; premio: innesco oppure essenza (scritto sulla porta) |
| Difficile | 12-16 | a due gruppi, con un colosso; componente a scelta e fiala |
| Élite | 5-10 | grate chiuse; componente, fiala, tecniche +30% |
| Sigillo | 6-12 | parte quando il giocatore lo sfida; poi spezza / assorbi |
| Fonte | 0 | 35% di vita e una benedizione (solo nelle piante da 7-8 stanze) |

- **Porte**: vicino a una porta si legge che cosa c'è oltre, quanti nemici, premio e conseguenza se la si salta.
- **Sigilli**: Lama, Ossa, Corona. *Spezzare* toglie un potere al Re e cura; *assorbire* dà un potere e +15% danni al giocatore, e il Re usa il suo in forma piena (`re.gd`).
- **Dungeon vivo** (`_muta` in `vivo.gd`): a ogni sigillo le scorciatoie si aprono o si chiudono. Spezzare indurisce una stanza non ancora vista (due componenti). Assorbire ne fa crollare una, oppure rialza i morti in una già liberata.
- **Stanze saltate**: ognuna dà guardie e +5% vita al Re.
- **Forgia** (`tecniche.gd`): 6 inneschi × 6 essenze, tre tecniche insieme, nessun tasto nuovo.

## Prestazioni
Riusati da Orda: riserva di nemici (circa 45), preriscaldamento degli effetti, attacchi limitati, danni sommati, HUD a 30 Hz. In più le stanze lontane dormono e gli scheletri usano su telefono i modelli compatti della V14 (il protagonista no). Il telefono vero non è ancora stato misurato.

## Prove
`python3 vivo/prepare.py CARTELLA --prove`, importare, poi
`godot --headless --path CARTELLA --fixed-fps 60 -- --mobile --dev --seme=3 --giri=1 --stile=tutto|sigilli --sigilli=spezza|assorbi|misto --schiva=0.5`.
Il giocatore automatico trova blocchi ed errori; la durata e la difficoltà vere vanno giudicate da una persona. `--seme=N` ripete la stessa discesa.

## Equilibrio
`VITA_RE`, `DANNO_RE`, `VITA_NEMICI`, `DANNO_NEMICI`, `QUANTI` in cima a `overlay/vivo.gd`; `k` e `cd` degli inneschi in `tecniche.gd`.
