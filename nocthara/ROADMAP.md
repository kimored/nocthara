# NOCTHARA — Roadmap di Sviluppo (`nocthara-living-rpg`)

## Inventario Tecnico Iniziale (Verificato sul Codice)

### Già Esistente nei Sottoprogetti
- **`game/` (v1.4.1)**:
  - Motore core (`DB`, `Settings`, `Profile` con checksum SHA-256 + `.bak`, `Hub`, `Audio`, `Game`, `Items`).
  - 10 nemici (`skeleton`, `archer`, `spider`, `corrupted`, `hound`, `knight`, `mage`, `specter`, `golem`, `demon`) + varianti élite (`swift`, `vampire`, `blazing`, `warded`, `splitting`, `shade`).
  - 3 Boss (`boss_king` Vhorgast, `boss_jailer` Maelkor, `boss_oracle` Nyxara).
  - 3 temi ambientali (`cata`, `pris`, `sanc`), 13 skill Pugnali (10 normali + 3 Ultimate), 56 nodi `tree.json`, 29 `procs.json`, 29+3 leggendari in `items.json`, `MenuScene` 3D animata, `TouchPad` mobile.
- **`orda/overlay/` (V14)**:
  - Pooling nemici, prewarming effetti/particelle/proiettili (`VFX.preload_orda_effects`, `preload_orda_particles`), mesh ottimizzate `orda_meshes/`, compattazione LOD mobile V14, `Settings.v10_surface_hint` 120 Hz, `Settings.v13_thermal`, HUD 30 Hz, token attacco nemici.
- **`vivo/overlay/` (V6)**:
  - Prototipo pianta non lineare (`pianta.gd`, 6–8 stanze), costruttore multi-bioma (`costruttore.gd`, `ambienti.gd`), Vhorgast dinamico (`re.gd` con 3 forme), trappole (`trappola.gd`), cartelli porte + minimappa (`segni.gd`), scelta carte (`scelta.gd`).
- **`lab/overlay/` (Armeria 5 Classi — stato locale più aggiornato)**:
  - **5 discipline complete**: Pugnali (10+3), Katana (9+3), Falce (9+3), Shuriken (9+3), Mago Fuoco/Ghiaccio/Fulmine (9+3) = **46 abilità normali + 15 Ultimate = 61 abilità**.
  - IK procedurale 2 mani (`pose.gd`, scarto 0.0 m) per Katana e Falce; `Rig` nativo per Shuriken e Mago.
  - 55 icone PNG 160×160 coerenti (`gen_icons.py`) + 7 shader dedicati (`lab_slash`, `lab_trail`, `lab_bolt`, `lab_edge`, `lab_hades_fire`, `lab_hades_ice`, `lab_hand_aura`) + pool 3D (fulmini, katane spettrali, shuriken, fiamme/cristalli Hades).

### Da Integrare in `nocthara/` (Architettura Pulita, Zero Patch Fragili)
- Unificazione di `game/` + ottimizzazioni `orda/` V14 + tutte le 5 classi/61 skill/shader/icone di `lab/` in un unico progetto Godot 4.8 modulare.
- Sostituzione delle 3 discipline provvisorie di `vivo/` con le 5 discipline definitive dell'Armeria.
- Separazione netta dell'Armeria di allenamento come modalità dedicata dal Rifugio (zero barre debug in spedizione).

### Da Sviluppare ex-novo per Milestone 1
- `DungeonGenerator` / `DungeonGraph` da **10–14 stanze** con vincoli garantiti, stanza segreta, mercante, miniboss, 11 tipologie di stanza con obiettivi reali (combattimento, élite, altari, assassinio, difesa, trappole, tesoro, mercante, santuario/evento, segreta, miniboss, sigilli, trono).
- `SkillModifierSystem` (Forgia delle Tecniche sopra le 61 skill reali con essenze, comportamenti e 10+ mutazioni visivamente/meccanicamente distintive — almeno 2 per disciplina).
- `SynergySystem` (sinergie cross-skill per tutte le 5 discipline + reazioni elementali del Mago: Shock Termico, Frammentazione, Sovraccarico).
- `RelicSystem` (12 reliquie modulari data-driven con effetti reali su combattimento, schivate, proiettili e dungeon).
- `CombatVfxPool` condiviso (fulmini, katane spettrali, shuriken, fuoco/ghiaccio Hades) + carica Ultimate da combattimento + meccaniche esclusive (Concentrazione Katana, Furia Falce, Cinetica Shuriken, Reazioni Mago, Letalità Pugnali).
- **Rifugio dell'Ordine Muto** con anteprima 3D live dell'arma scelta, selezione disciplina/abilità iniziale/Ultimate, Maestrie, Grimorio, Equipaggiamento, Impostazioni, Armeria di allenamento e Riprendi spedizione.
- **Salvataggio automatico tra le stanze** (`SaveManager` + `RunState`) con ripresa fedele del dungeon e della build.
- **Suite di test automatici** (1000 seed dungeon, raggiungibilità dopo ogni decisione sigillo, 61 skill, 5 discipline, modificatori, sinergie, save/load, cambi stanza, morte/vittoria, pulizia risorse).

---

## Avanzamento Milestone

### Milestone 1 — Prima Versione Completa Giocabile *(COMPLETATA E VERIFICATA)*
- [x] Audit completo Git, `game/`, `orda/`, `vivo/`, `lab/`
- [x] Creazione branch `nocthara-living-rpg` preservando stato locale Armeria 5 classi
- [x] Creazione documentazione (`GAME_DESIGN.md`, `ROADMAP.md`, `ARCHITECTURE.md`)
- [x] Base progetto `nocthara/` + `sync_assets.py` (zero duplicazioni binarie in Git)
- [x] Integrazione 5 classi, 61 skill, meccaniche esclusive, carica Ultimate, shader e pool 3D
- [x] Dungeon Vivente M1 (Catacombe Dimenticate, 10–14 stanze, 11+ tipologie, 3 sigilli con trasformazioni visive, Allerta 0–100, Miniboss, stanza segreta, Mercante, Santuario, Vhorgast dinamico)
- [x] Forgia delle Tecniche (7 essenze, 9 comportamenti, 14 mutazioni dedicate) + Sinergie + 12 Reliquie + Scelta 3 carte
- [x] Rifugio dell'Ordine Muto (anteprima 3D arma, selezione disciplina/skill/Ult, Maestrie, Grimorio, Riprendi, Armeria di allenamento separata)
- [x] Salvataggio automatico tra le stanze + Progressione permanente + Riepilogo spedizione
- [x] Suite test automatici (1000 seed + 61 skill + UI + save/load + 0 leak risorse) → `TEST_SUITE_PASS 0`
- [x] Export APK firmato (`com.nocthara.living01`) + GitHub Actions workflow `.github/workflows/nocthara-living-rpg.yml`

### Milestone 2 — Profondità delle Build *(Pianificata)*
- Mutazioni leggendarie per tutte le 61 abilità
- Espansione fusioni e sinergie (20+ combinazioni)
- Reliquie rare e leggendarie (30+ totali) + integrazione filtrata di `tree.json` / `procs.json` / `items.json`
- Bilanciamento approfondito su dispositivo reale delle 5 discipline

### Milestone 3 — Espansione del Mondo *(Pianificata)*
- Dungeon da 18–25 stanze
- Prigione degli Abissi + Boss dinamico **Maelkor**
- Santuario delle Ombre + Boss dinamico **Nyxara**
- Nuovi miniboss, eventi narrativi e stanze segrete

### Milestone 4 — Endgame *(Pianificata)*
- Difficoltà Normale / Difficile / Incubo / Abisso + modificatori spedizione
- Modalità Discesa infinita e Sfida Giornaliera con seed condiviso
- Varianti avanzate dei boss e collezioni

### Milestone 5 — Rifinitura Commerciale *(Pianificata)*
- Upgrade grafico ambienti/prop, audio, tutorial interattivo, accessibilità, localizzazione completa, profiling prolungato su OPPO Reno 13 5G e preparazione pubblicazione AAB/iOS
