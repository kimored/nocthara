# NOCTHARA — Architettura Software (`nocthara/`)

## Principi Architetturali
1. **Zero patch testuali fragili**: a differenza dei vecchi `prepare.py` di `vivo/` e `lab/`, `nocthara/` contiene codice GDScript pulito e diretto, senza sostituzioni testuali a runtime/build.
2. **Nessuna duplicazione binaria in Git**: gli asset pesanti (`.glb`, `.png`, `.wav`, `.ttf`, `orda_meshes/`) restano nella loro fonte canonica (`game/`, `orda/overlay/`, `lab/overlay/assets/`) e vengono sincronizzati localmente e in CI da `nocthara/sync_assets.py`.
3. **Separazione dei prototipi**: `game/`, `orda/`, `vivo/` e `lab/` restano intatti come riferimento e backup.
4. **App Android separata**: package `com.nocthara.living01`, nome `"NOCTHARA Living"`, file utente in `user://living_save.dat` (con `.bak` e checksum SHA-256).

---

## Struttura delle Cartelle (`nocthara/`)

```text
nocthara/
├── project.godot                # Configurazione Godot 4.8 + autoload puliti
├── export_presets.cfg           # Export Android com.nocthara.living01 + Windows
├── sync_assets.py               # Sincronizza asset binari da game/, orda/, lab/
├── GAME_DESIGN.md
├── ROADMAP.md
├── ARCHITECTURE.md
├── data/                        # Configurazioni data-driven (.json)
│   ├── balance.json, enemies.json, bosses.json, items.json, ... (da game/)
│   ├── vfx.json                 # Configurazione VFX ottimizzata V14
│   └── living_content.json      # Reliquie, modificatori Forgia, sinergie, eventi, maestrie
├── shaders/                     # Tutti gli shader cel + Orda V14 + Armeria neon/Hades + floor_vivo
├── scripts/
│   ├── core/                    # Autoload e sistemi base (DB, Settings, Profile, Hub, Audio, Game, Items, SaveManager)
│   ├── combat/                  # CombatVfxPool, Procs, Projectile, Swarm, WeaponSystem, SkillModifierSystem, SynergySystem, RelicSystem
│   ├── actors/                  # Actor, Player, Duellante (5 classi + 61 skill), Pose (IK 2 mani), Armi, Enemy, Boss, Re (Vhorgast dinamico), Shade
│   ├── living/                  # Cuore del Dungeon Vivente
│   │   ├── run_state.gd         # Stato serializzabile della spedizione (save/resume)
│   │   ├── dungeon_graph.gd     # Grafo non lineare 10–14 stanze + query di raggiungibilità
│   │   ├── dungeon_generator.gd # Generazione procedurale vincolata con seed riproducibile
│   │   ├── dungeon_builder.gd   # Costruttore multi-bioma MultiMesh + LOD V14 + trappole + altari/mercante
│   │   ├── dungeon_director.gd  # Gestione Sigilli, Allerta 0–100, mutazioni ambientali e porte
│   │   ├── room_objectives.gd   # Obiettivi stanza (combattimento, élite, altari, assassinio, difesa, miniboss, segreta)
│   │   ├── living_run.gd        # Orchestratore spedizione (estende Run + pool V14 + 5 classi + salva tra stanze)
│   │   ├── armory_run.gd        # Modalità Armeria di allenamento separata (accessibile dal Rifugio)
│   │   ├── trap_living.gd       # Trappole a terra reattive all'Allerta
│   │   └── interactables.gd     # Altari Forgia, Mercante, Santuario, Tesoro, Sigillo
│   ├── gfx/                     # Rig (con hook pulito per Pose IK), Mats, VFX (con pool V14), Trail
│   ├── world/                   # Layout, Builder, Run, Hazards, Trap, Drop, Usable, Breakable, Gate, IsoCam, WorldEnv
│   └── ui/                      # UI, Hud (3 skill + Ult + barra carica Ult + meccanica classe), SkillIcon, TouchPad, MenuScene (anteprima 3D 5 armi), LivingOverlay (porte/minimappa/allerta/sigilli/reliquie), screens/*
└── tests/
    └── test_suite.gd            # Suite automatica headless (1000 seed, 61 skill, modificatori, sinergie, save/load, leak check)
```

---

## Flusso dei Dati e Controllo

### Combattimento (Zero duplicazione delle 61 abilità)
- `Duellante` (`scripts/actors/duellante.gd`) eredita `Player` e gestisce le 5 discipline (`pugnali`, `katana`, `falce`, `shuriken`, `mago`), i modelli arma (`Armi`), l'IK a 2 mani (`Pose` solo per `katana`/`falce`; `Rig` nativo per `pugnali`/`shuriken`/`mago`), le combo a 4 colpi, le meccaniche esclusive (`focus` Katana, `fury` Falce, `kinetic` Shuriken, `elem_marks` Mago, `shadow_tempo` Pugnali) e la carica Ultimate (`ult_charge` 0..100).
- `LivingSkills` (`scripts/actors/living_skills.gd`) integra tutte le 13 skill Pugnali (ereditate da `PlayerSkills`) + le 48 skill di Katana/Falce/Shuriken/Mago, con hook puliti verso `SkillModifierSystem`, `SynergySystem` e `RelicSystem` (`on_skill_cast`, `on_hit`, `on_kill`, `on_perfect_dodge`, `on_projectile_end`).
- `CombatVfxPool` (`scripts/combat/combat_vfx_pool.gd`) centralizza i pool 3D condivisi (28 fulmini, 16 katane spettrali, 28 shuriken, 28 fiamme Hades, 28 cristalli ghiaccio Hades, zone persistenti) sia in `LivingRun` che in `ArmoryRun`, con rilascio pulito in `_exit_tree()`.

### Dungeon Vivente & Salvataggio Automatico
- `DungeonGenerator` produce un `DungeonGraph` di 10–14 stanze (1 Forgia, 1 Trono, 3 Sigilli, 1 Mercante, 1 Miniboss, 1 Stanza Segreta, 1 Santuario/Evento, + stanze di combattimento/élite/altari/assassinio/difesa/trappole/tesoro) con albero di copertura (`tronchi`) + scorciatoie (`cors >= tronchi`).
- Ogni mutazione dei Sigilli (crollo di una foglia non visitata, chiusura/apertura scorciatoie, corruzione di una stanza, apertura della stanza segreta) viene validata da `DungeonGraph.is_boss_reachable()` per garantire che Sigilli e Trono restino sempre raggiungibili.
- A ogni ingresso in stanza libera o completamento stanza/sigillo/acquisto, `LivingRun.checkpoint()` serializza `RunState` in `Profile.d.living_run` e salva su disco con checksum SHA-256 + backup `.bak`.

### Prestazioni Mobile (Orda V14 + Migliorie)
- Pooling nemici per stanza/tipo + risveglio/sonno delle stanze lontane (>14 m).
- Precaricamento selettivo: durante il caricamento si preriscaldano solo gli shader/VFX della **disciplina scelta** (evitando di scaldare inutilmente tutte le 61 abilità).
- Compattazione LOD V14 per nemici e muri secondari su Android, HUD overlay a 30 Hz, token di attacco nemici limitati, `Settings.v10_surface_hint` e telemetria `PerformanceManager`.
- Pulizia esplicita delle risorse statiche (`Armi.clear_cache()`, `Mats.clear_cache()`, pool VFX) in uscita per azzerare i leak nei test headless.
