# NOCTHARA — L'Ultima Lama (Living Action RPG)
## Documento di Game Design Definitivo

### 1. Visione & Identità
**NOCTHARA — L'Ultima Lama** è un **Action RPG Roguelite 3D isometrico dark fantasy**, offline, senza monetizzazione invasiva, pensato per **Android (orizzontale)** e **PC** (futuro iOS).

Il suo pilastro è l'unione di due anime inscindibili:
1. **Combattimento frenetico e spettacolare ("Frenesia senza confusione")**: 5 discipline proibite dell'Ordine Muto con 61 abilità uniche già realizzate (46 normali + 15 Ultimate), schivata perfetta, input buffering, Frenesia a 4 livelli e animazioni ad alto impatto.
2. **Dungeon Vivente & Forgia delle Tecniche**: un dungeon non lineare che reagisce alle decisioni del giocatore (trasformazioni visive, porte che si aprono/chiudono, crolli, stanze corrotte e segrete, Allerta del Custode) e modifica concretamente il Boss finale, mentre il giocatore plasma la propria build combinando abilità, modificatori della Forgia, sinergie e reliquie.

**Principio guida**: il giocatore deve finire una spedizione pensando *"Che combinazione assurda ho creato stavolta — e cosa succederebbe se scegliessi l'altra porta o assorbissi quel sigillo?"*.

---

### 2. Ambientazione & Narrazione Ambientale
- **Vael**, città edificata sopra i propri morti, poggia su dungeon viventi capaci di mutare geometria, nutrirsi di anime e rispondere a chi li profana.
- L'**Ordine Muto**, custode dei Sigilli dell'Eclissi, è stato sterminato. Il protagonista è l'**Ultima Lama**, un unico guerriero capace di padroneggiare le **5 discipline proibite** dell'Ordine.
- **Tre Custodi** tengono aperta l'Eclissi: **Vhorgast** (Re delle Catacombe, M1), **Maelkor** (Custode degli Abissi, M3), **Nyxara** (Signora delle Ombre, M3).
- La storia emerge tramite frammenti brevi (cartelli delle porte, altari, eventi narrativi, reliquie, intro rapide dei boss, Grimorio nel Rifugio), senza mai spezzare il ritmo.

---

### 3. Le 5 Discipline & Meccaniche Esclusive (61 Abilità Verificate)
Tutte le 61 abilità dell'Armeria sono preservate integralmente e liberamente combinabili all'interno della propria disciplina durante la spedizione (i banchi dell'Armeria sono solo organizzazioni di prova, non vincoli di build).

| Disciplina | Abilità Normali | Ultimate | Meccanica Esclusiva | Identità di Gioco |
|---|---|---|---|---|
| **Pugnali (Assassino)** | 10 (`shadowstep`, `smoke`, `bladedance`, `veil`, `knives`, `flashcut`, `clone`, `venom`, `chain`, `mark`) | 3 (`eclipse`, `dominion`, `judgement`) | **Letalità d'Ombra**: schivate perfette, colpi alle spalle e uccisioni a catena accelerano Frenesia e ricarica Ultimate | Velocità estrema, mobilità, veleno, cloni |
| **Katana (Samurai)** | 9 (`kat0..kat2`, `kat4..kat6`, `kat7..kat9`) | 3 (`kat3` Dimensione Tagliata, `kat10` Mille Spade, `kat11` Stella Lunare) | **Concentrazione (0–100)**: sale con finali combo, contrattacchi e schivate perfette; a 100 potenzia drasticamente e visivamente la prossima abilità | Precisione, contrattacchi, tagli dimensionali |
| **Falce (Berserker)** | 9 (`fal0..fal2`, `fal4..fal6`, `fal7..fal9`) | 3 (`fal3` Mietitore Cataclisma, `fal10` Furia del Tuono, `fal11` Spaccaterra) | **Furia (0–100)**: sale colpendo gruppi e con impatti pesanti; amplifica scariche elettriche, raggio e potenza degli schianti | Controllo folle, vortici, fulmini a catena, balzi |
| **Shuriken (Ninja a distanza)** | 9 (`shu0..shu2`, `shu4..shu6`, `shu7..shu9`) | 3 (`shu3` Maelstrom Fuma, `shu10` Pioggia Cremisi, `shu11` Gabbia di Fili) | **Cinetica / Rimbalzi**: proiettili che rimbalzano, tornano o colpiscono più bersagli generano raffiche bonus e ricarica rapida | Mobilità continua, controllo traiettorie, mine e fili |
| **Mago (Elementale)** | 9 (`mag0..mag2` Fuoco, `mag4..mag6` Ghiaccio, `mag7..mag9` Fulmine) | 3 (`mag3` Inferno Cataclismico, `mag10` Era Glaciale, `mag11` Ira di Zeus) | **Reazioni Elementali**: build ibride libere; **Fuoco+Ghiaccio** = *Shock Termico* (esplosione di vapore), **Ghiaccio+Fulmine** = *Frammentazione* (propagazione elettrica), **Fuoco+Fulmine** = *Sovraccarico* (detonazione esplosiva). Mani nude a terra con aura morbida, elemento base cambiabile in Forgia | Combo elementali ad alto impatto visivo |

**Controlli in spedizione (nessun nuovo pulsante)**:
- Attacco base (combo a 4 colpi che riduce il cooldown delle abilità e carica l'Ultimate).
- Schivata (2 cariche, interrompe le animazioni, schivata perfetta premia Frenesia/carica Ultimate/reliquie).
- **3 slot abilità normali** (solo cooldown + riduzione da attacchi base, nessuna barra energia).
- **1 slot Ultimate** (caricata tramite combattimento efficace: colpi, combo, schivate perfette, reazioni, uccisioni).

---

### 4. Ciclo della Spedizione & Dungeon Vivente
1. **Rifugio dell'Ordine Muto** (menu 3D vivo con anteprima arma del protagonista):
   - Scelta disciplina (+ elemento iniziale per Mago), scelta 1ª abilità (tra 3) e Ultimate iniziale, equipaggiamento/maestrie/reliquie, **Armeria di allenamento** separata.
2. **Generazione procedurale con seed riproducibile** (`DungeonGenerator` + `DungeonGraph`):
   - **Milestone 1 (Catacombe Dimenticate)**: **10–14 stanze** non lineari (bivi, scorciatoie richiudibili, almeno 1 stanza segreta rivelabile, mercante, forgia, santuario/evento, miniboss, 3 sigilli, Trono di Vhorgast).
   - **Milestone 3**: espansione a **18–25 stanze** su 3 dungeon (Catacombe, Prigione degli Abissi, Santuario delle Ombre).
   - Garanzia strutturale: albero di copertura sempre percorribile verso tutti i Sigilli e il Trono anche dopo qualsiasi crollo o chiusura di scorciatoie.
3. **Tipologie di stanze (M1: 11 tipi reali)**:
   - `forgia` (base/Forgia delle Tecniche), `normale` (combattimento), `elite` (combattimento élite a grate chiuse), `altari` (distruzione altari corrotti), `assassinio` (bersaglio prioritario potenziato), `difesa` (sopravvivenza/difesa sigillo), `trappole` (stanza insidiosa con premio), `tesoro` (forziere + scelta reliquia), `mercante` (scambio valuta della spedizione), `santuario` (evento narrativo con scelta cura/corruzione/allerta), `segreta` (stanza nascosta aperta da Sigilli/Reliquie/esplorazione), `miniboss` (campione corazzato/evocatore con drop skill rara), `sigillo` (3 sigilli principali), `trono` (Vhorgast dinamico).
4. **Porte informative**: prima di varcare una soglia il giocatore legge tipo stanza, livello di pericolo, ricompensa prevista e conseguenze di mutazione/skip (senza svelare tutto nelle stanze sconosciute/evento).
5. **I 3 Sigilli delle Catacombe** (*Corruzione*, *Cripta*, *Armatura*):
   - **Spezza**: rimuove un potere del Boss e riduce i suoi danni, ma provoca un crollo reale in una stanza non visitata e trasferisce guardie a un altro sigillo.
   - **Assorbi**: concede un potere immediato + ricompensa, ma scatena un'onda visiva sul dungeon (mutazione di una stanza in corrotta con premio superiore, apertura di una porta segreta, cambio luce/torce, +30 Allerta) e conferisce a Vhorgast quella forma potenziata.
   - **Lascia**: evita il rischio immediato (+10 Allerta), il Boss mantiene il potere.
6. **Allerta del Custode (0–100)**:
   - Soglia **30**: risveglio trappole dormienti.
   - Soglia **60**: cacciatore élite nelle nuove stanze.
   - Soglia **90**: abisso cremisi, nemici +20% danni e +2 guardie al Trono.
   - Riducibile nei Santuari o tramite eventi/sacrifici.

---

### 5. Forgia delle Tecniche, Sinergie e Reliquie
- **Forgia delle Tecniche** (modificatori compatibili applicati sopra le **61 abilità esistenti**, senza sostituirle):
  - **Essenze**: Ombra, Veleno, Sangue, Fuoco, Ghiaccio, Fulmine, Vuoto.
  - **Comportamenti**: Duplicazione, Inseguimento, Detonazione, Persistenza, Rimbalzo, Reazione a Catena, Ritorno, Divisione, Risucchio.
  - **Trasformazioni/Mutazioni significative (almeno 2 dedicate per disciplina in M1, 10+ totali)** che cambiano realmente animazione/traiettoria/forma/interazione (es. *Taglio Iaido + Duplicazione* crea una X d'ombra; *Falce Boomerang + Fulmine* scarica fulmini in volo ed esplode al ritorno; *Fuma Gigante + Divisione* si spacca in 3 shuriken divergenti; *Esplosione Solare + Persistenza* lascia un sole gravitazionale pulsante; *Passo d'Ombra + Veleno* lascia un'ombra esplosiva tossica; *Mille Spade + Ghiaccio* genera cristalli che si frantumano).
- **Sinergie tra abilità** (con cooldown interni anti-ricorsione):
  - Samurai: *Taglio Iaido + Croce del Vuoto* (marchi dimensionali detonati).
  - Berserker: *Vortice dell'Abisso + Ghigliottina* (esecuzione elettrica potenziata sui risucchiati).
  - Shuriken: *Rete Tagliente + Rimbalzo Letale* (rimbalzi extra sui fili).
  - Mago: *Nova Glaciale + Esplosione Solare* (frammentazione termica a schegge incandescenti).
  - Assassino: *Marchio / Veleno + Taglio Lampo* (detonazione tossica istantanea).
- **Reliquie temporanee (12 in M1)** modulari data-driven (es. *Specchio dell'Ordine*, *Cuore della Tempesta*, *Lama Affamata*, *Occhio dell'Eclissi*, *Clessidra Spezzata*, *Anello del Ritorno*, *Corona dei Dannati*, *Sigillo del Riflesso*, *Braciere dell'Eclissi*, *Pietra della Frenesia*, *Velo del Sicario*, *Calice di Cenere*).

---

### 6. Progressione Permanente & Salvataggio Automatico
- **Temporanea (persa a fine spedizione)**: abilità trovate, modificatori Forgia, reliquie, frammenti/valuta del dungeon, stato del Dungeon Vivente.
- **Permanente (salvata con SHA-256 + backup `.bak` + recovery da corruzione)**:
  - **Frammenti d'Eclissi / Materiali** ottenuti sia in vittoria che in sconfitta.
  - **Maestria per disciplina** (XP e gradi per Pugnali, Katana, Falce, Shuriken, Mago).
  - **Benedizioni dell'Ordine** (upgrade permanenti sbloccabili nel Rifugio senza inflazione infinita di statistiche).
  - **Grimorio** (scoperta di reliquie, mutazioni, forme di Vhorgast, frammenti di storia).
- **Salvataggio automatico tra le stanze**: snapshot completo dello stato della spedizione (`RunState`: seed, grafo, stanze visitate/liberate/crollate/mutate, sigilli, allerta, disciplina, slot abilità, modificatori, reliquie, HP, valuta) per riprendere da smartphone in qualsiasi momento.
