# NOCTHARA — Dungeon vivente (prototipo 4)

Terzo strato sopra `game/` (campagna) e `orda/overlay/` (ottimizzazioni e grafica fino alla V14), che restano intatti.

    python3 vivo/prepare.py                 # crea vivo-build/
    godot --headless --path vivo-build --import
    godot --headless --path vivo-build --export-debug Android build/Nocthara-Vivo-04.apk

App separata: `com.nocthara.vivo01`, "NOCTHARA Vivo". Nessun salvataggio tra una discesa e l'altra.

## Prototipo 4 — tre discipline
Una scelta a inizio discesa, nessun tasto nuovo. Lame: combo originale. Arco: tiri a distanza, ogni terzo perforante. Magia: glifi ad area ritardati. Ogni disciplina riusa il protagonista e i modelli delle armi esistenti; le animazioni di tiro e incanto sono provvisorie (gesti già presenti nel rig). Le 4 forme hanno varianti per arma: arco (scatto con raffica, ventaglio di frecce, pioggia a più colpi, raffica radiale); magia (varco, sfere, glifo ritardato, campo fisso pulsante). Sono 12 forme riconoscibili in totale. Completare una tecnica aggiunge anche la firma dell'essenza: nube, tagli incrociati, croce di saette o attrazione sanguigna. Le firme partono solo al primo bersaglio del lancio, con limiti espliciti ai bersagli/effetti. Le stanze mutate hanno un indicatore sulla minimappa e sul cartello della porta. Nessuna modifica a `game/` o `orda/`.

## Una discesa
Scelta della disciplina → scelta della prima forma → 6, 7 o 8 stanze (3 sono sigilli) in qualunque ordine → Trono di Vhorgast, chiuso finché i sigilli non sono decisi.

| Stanza | Nemici | Regole |
|---|---|---|
| Combattimento | 8-12 | attraversabile senza combattere; un pezzo di tecnica |
| Difficile | 12-16 | a due gruppi, con un colosso; un pezzo e una fiala |
| Élite | 5-10 | grate chiuse; due pezzi e una fiala |
| Sigillo | 6-12 | parte quando il giocatore lo sfida; poi spezza / assorbi / lascia |
| Fonte | 0 | 35% di vita e allerta -25 (solo nelle piante da 7-8 stanze) |

## Tecniche (`tecniche.gd`, `arti.gd`, `eventi.gd`)
Si parte con attacco, schivata e una sola **forma** (Scatto, Pugnali, Esplosione, Danza). Poi arriva un'**essenza** (Veleno, Ombra, Fulmine, Sangue) e un **comportamento** (Inseguimento, Duplicazione, Detonazione, Persistenza; raro: Reazione a catena). Completa, la tecnica prende un nome suo, +35% danni e +15% raggio. La seconda tecnica arriva completando la prima, o al più tardi dopo il secondo sigillo. Due essenze diverse sullo stesso nemico entro 5 secondi provocano una reazione. Con tutto completo si trovano potenziamenti. Nella Forgia si scambiano essenze e comportamenti. Niente energia: solo ricarica, accorciata dai colpi base.
I gesti riusano le animazioni del protagonista, ma cambiano anche geometria dei colpi, tempi e posizione delle aree. Il bilanciamento delle armi e la resa visiva devono essere verificati sul dispositivo reale.

## Sigilli e Re (`SIGILLI` in `vivo.gd`, `re.gd`)
| Sigillo | Potere del Re | Se assorbito per ultimo |
|---|---|---|
| Corruzione (`lama`) | vortice, croce di lame, veleno a terra | Corrotto (verde) |
| Cripta (`ossa`) | evocazioni | Evocatore (blu) |
| Armatura (`corona`) | armatura e vita | Corazzato (arancione): vulnerabile solo dopo i colpi pesanti |

*Spezzare* toglie il potere e il 10% dei danni del Re, costa qualcosa al giocatore, fa crollare una stanza non vista e passa l'energia (due guardie) a un altro sigillo. *Assorbire* dà un pezzo e un potere, ma +10% di vita e la forma al Re. Dopo due sigilli spezzati il terzo si può solo assorbire o lasciare. Prima del duello una scheda riassume il Re che hai creato.

## Allerta del Custode
0-100: stanza +5 (dure ed élite +8), spezzare +20, assorbire +30, lasciare +10, fonte -25. A 30 si svegliano le trappole dormienti, a 60 un cacciatore élite in ogni nuova stanza, a 90 nemici +20% danni e due guardie in più al Re. L'abisso vira al rosso.

## Altro
- **Trappole** (`trappola.gd`): segnale rosso prima di scattare, attive solo nella stanza dove si combatte, spente quando è libera; feriscono anche i nemici (30% della vita).
- **Casse**: si rompono solo con un colpo del giocatore.
- **Porte**, **dungeon che muta**, **stanze saltate**, **ambienti** e **ultimi nemici**: come nel prototipo 2.

## Prestazioni
Riusati da Orda: riserva di nemici (circa 45), preriscaldamento degli effetti, attacchi limitati, danni sommati, HUD a 30 Hz. Le stanze lontane dormono e su telefono molti nemici e muri usano modelli alleggeriti. Il telefono vero non è ancora stato misurato.

## Prove
`python3 vivo/prepare.py CARTELLA --prove`, importare, poi
`godot --headless --path CARTELLA --fixed-fps 60 -- --mobile --dev --seme=3 --stile=tutto|sigilli --sigilli=spezza|assorbi|misto --schiva=0.7`.
`--prova=scatto|pugnali|esplosione|danza` prova le 20 combinazioni di quella forma (80 in tutto). Il giocatore automatico trova blocchi ed errori; divertimento e difficoltà vanno giudicati da una persona.

## Equilibrio
`VITA_RE`, `DANNO_RE`, `VITA_NEMICI`, `DANNO_NEMICI`, `QUANTI` in cima a `overlay/vivo.gd`; `k` e `cd` delle forme in `tecniche.gd`.
Ultima misura (giocatore automatico, 18 semi, `--schiva=0.7`): spezzando 9 vittorie su 18, assorbendo 8 su 18.

Prova V4 (contratto dati e compilazione, non gameplay): `godot --headless --path CARTELLA res://tools/contratto_v4.tscn -- --map --dev` con build `--prove`. Per provare il combattimento aggiungere `--disciplina=lame|arco|magia` al giocatore automatico già esistente.


## V5 - Discipline distinte
- Arco nella mano sinistra, destra che tende e rilascia; bastone nella destra, mano libera per il lancio. Correzione procedurale delle braccia sul rig esistente solo in Vivo.
- Arciere: tiro perforante, trappola, pioggia di frecce e marchio del cecchino. Mago: sfera esplosiva, sfere orbitanti, meteora e globo gravitazionale. Il ninja conserva le quattro forme originali.
- Icone specifiche per gli attacchi base e le otto forme a distanza; la forgia mantiene essenze e comportamenti. Sfere 3D con materiale emissivo condiviso, senza luci dinamiche aggiuntive.
- `godot --headless --path CARTELLA res://tools/contratto_v5.tscn -- --map --dev` verifica 12 forme, 12 icone, 240 combinazioni e geometria delle prese. Non verifica la resa visiva, il bilanciamento o gli FPS su Android.

## V6 — Cadenza e animazioni
- Arco e magia non avviano più le clip di lancio pugnali/bomba: busto, braccia, carica, rilascio e recupero procedurali; locomozione esistente.
- Mago: due sfere rapide e una terza più grande e potente. Scie volumetriche condivise, impatti differenziati, meteora con cometa, frammenti che convergono sul fulcro.
- Arciere: frecce con scia, impatti più netti, pioggia con frecce tridimensionali realmente in caduta (danno a tempo, non per singola freccia). Nessun nuovo tasto o cambiamento del ninja.
- La prova headless valida dati e geometria, non la resa visiva né la fluidità su telefono.
