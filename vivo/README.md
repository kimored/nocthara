# NOCTHARA — Dungeon vivente (prototipo 3)

Terzo strato sopra `game/` (campagna) e `orda/overlay/` (ottimizzazioni e grafica fino alla V14), che restano intatti.

    python3 vivo/prepare.py                 # crea vivo-build/
    godot --headless --path vivo-build --import
    godot --headless --path vivo-build --export-debug Android build/Nocthara-Vivo-03.apk

App separata: `com.nocthara.vivo01`, "NOCTHARA Vivo". Nessun salvataggio tra una discesa e l'altra.

## Una discesa
Scelta della prima forma → 6, 7 o 8 stanze (3 sono sigilli) in qualunque ordine → Trono di Vhorgast, chiuso finché i sigilli non sono decisi.

| Stanza | Nemici | Regole |
|---|---|---|
| Combattimento | 8-12 | attraversabile senza combattere; un pezzo di tecnica |
| Difficile | 12-16 | a due gruppi, con un colosso; un pezzo e una fiala |
| Élite | 5-10 | grate chiuse; due pezzi e una fiala |
| Sigillo | 6-12 | parte quando il giocatore lo sfida; poi spezza / assorbi / lascia |
| Fonte | 0 | 35% di vita e allerta -25 (solo nelle piante da 7-8 stanze) |

## Tecniche (`tecniche.gd`, `arti.gd`, `eventi.gd`)
Si parte con attacco, schivata e una sola **forma** (Scatto, Pugnali, Esplosione, Danza). Poi arriva un'**essenza** (Veleno, Ombra, Fulmine, Sangue) e un **comportamento** (Inseguimento, Duplicazione, Detonazione, Persistenza; raro: Reazione a catena). Completa, la tecnica prende un nome suo, +35% danni e +15% raggio. La seconda tecnica arriva completando la prima, o al più tardi dopo il secondo sigillo. Due essenze diverse sullo stesso nemico entro 5 secondi provocano una reazione. Con tutto completo si trovano potenziamenti. Nella Forgia si scambiano essenze e comportamenti. Niente energia: solo ricarica, accorciata dai colpi base.
I gesti riusano le animazioni del protagonista; cambiano colori, scie, effetti e suoni.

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
