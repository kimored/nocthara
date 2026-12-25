"""Testi dell'interfaccia: chiave | italiano | inglese  ->  game/data/loc/ui.json. Segnala le chiavi usate ma mancanti."""
import json, re, glob
T = r'''
yes|Conferma|Confirm
no|Annulla|Cancel
confirm|Conferma|Confirm
continue|Continua|Continue
done|Fatto|Done
off|No|Off
lv|Livello|Level
power|Potenza|Power
floor|Piano|Floor
key_space|Spazio|Space
perfect|PERFETTA!|PERFECT!
evaded|Eluso|Evaded
no_energy|Energia insufficiente|Not enough energy
bag_full|Inventario pieno|Inventory full
use_chest|Apri|Open
use_shrine|Tocca l'altare|Touch the altar
use_ritual|Spezza il sigillo|Break the seal
use_portal|Attraversa il varco|Enter the rift
obj_explore|Avanza nelle profondità|Push into the depths
obj_ambush|Sopravvivi all'imboscata|Survive the ambush
obj_ritual|Resisti al rituale|Withstand the ritual
obj_boss|Abbatti il custode|Slay the warden
obj_portal|Raggiungi il varco|Reach the rift
phase|Fase|Phase
secret_found|Stanza segreta scoperta|Secret room found
bless_fury|Benedizione della Furia: +danni|Blessing of Fury: +damage
bless_haste|Benedizione del Vento: +velocità|Blessing of Wind: +speed
bless_ward|Benedizione della Pietra: +difesa|Blessing of Stone: +defence
bless_luck|Benedizione della Sorte: +bottino|Blessing of Fortune: +loot
bless_vigor|Benedizione del Sangue: vita ed energia|Blessing of Blood: health and energy
buff_fury|Furia|Fury
buff_haste|Vento|Wind
buff_ward|Pietra|Stone
buff_luck|Sorte|Fortune
buff_vigor|Vigore|Vigour
buff_blink|Slancio|Momentum
buff_dominion|Dominio|Dominion
buff_faceless|Senza Volto|Faceless
buff_focus|Concentrazione|Focus
buff_perfect|Istante perfetto|Perfect instant
buff_veil|Velo|Veil
buff_venom|Lame velenose|Venom blades
st_bleed|Sanguini|Bleeding
st_poison|Veleno|Poison
st_slow|Rallentato|Slowed
st_stun|Stordito|Stunned
st_burn|Bruci|Burning
st_mark|Marchio|Marked
st_root|Bloccato|Rooted
quest_done|Compiuta|Completed
sp_avail|%d punti abilità — premi %s|%d skill points — press %s
sp_avail_t|%d punti abilità disponibili|%d skill points available
streak|COLPI|HITS
level_up|LIVELLO %d|LEVEL %d
level_up2|Salute ripristinata · nuovi punti abilità|Health restored · new skill points
skip|Salta|Skip
equipped|Equipaggiato|Equipped
req_lv|Richiede livello|Requires level
save_recovered|Salvataggio danneggiato: ripristinata la copia di sicurezza|Damaged save: backup restored
subtitle|L'Ultima Lama dell'Ordine Muto|The Last Blade of the Silent Order
tut_move_kbm|Muoviti con {wasd}. La lama segue il puntatore.|Move with {wasd}. Your blade follows the cursor.
tut_move_pad|Muoviti con la levetta sinistra, mira con la destra.|Move with the left stick, aim with the right.
tut_move_touch|Trascina il pollice sinistro per muoverti.|Drag your left thumb to move.
tut_attack|Tieni premuto {attack} per concatenare i colpi. Senza sosta sale la Frenesia: più veloce, più forte.|Hold {attack} to chain your strikes. Never stop and Frenzy rises: faster, stronger.
tut_attack_touch|Tieni premuto il grande pulsante delle lame. Senza sosta sale la Frenesia: più veloce, più forte.|Hold the large blade button. Never stop and Frenzy rises: faster, stronger.
tut_dodge|{dodge} per scattare: hai due scatti e interrompono ogni colpo. All'ultimo istante, il tempo rallenta.|{dodge} to dash: you have two charges and they cancel any strike. At the last instant, time slows down.
tut_dodge_touch|Tocca il pulsante dello scatto: ne hai due e interrompono ogni colpo. All'ultimo istante, il tempo rallenta.|Tap the dash button: you have two charges and they cancel any strike. At the last instant, time slows down.
tut_skill|Usa le abilità: {s1}, {s2}, {s3}. Consumano energia, che ritorna colpendo.|Use your skills: {s1}, {s2}, {s3}. They cost energy; hitting restores it.
tut_skill_touch|Tocca un'abilità per usarla sul bersaglio più vicino, o trascinala per mirare.|Tap a skill to cast it at the nearest target, or drag it to aim.
tut_sprint|Tieni {sprint} per correre.|Hold {sprint} to sprint.
tut_sprint_touch|Spingi la levetta oltre il bordo per correre.|Push the stick past its edge to sprint.
tut_goal|Colpisci alle spalle per danni maggiori. Usa {interact} su forzieri e altari, e trova il custode.|Strike from behind for more damage. Use {interact} on chests and altars, and find the warden.
tut_goal_touch|Colpisci alle spalle per danni maggiori. La mano apre forzieri e altari. Trova il custode.|Strike from behind for more damage. The hand opens chests and altars. Find the warden.
tip0|Una schivata perfetta rallenta il tempo e ricarica energia.|A perfect dodge slows time and restores energy.
tip1|I colpi alle spalle ignorano gli scudi dei cavalieri.|Strikes from behind ignore knights' shields.
tip2|Nel Velo i nemici perdono le tue tracce: ne esci con un colpo devastante.|Under the Veil enemies lose track of you: leave it with a devastating strike.
tip3|Cerca le crepe nei muri: alcune nascondono stanze dimenticate.|Look for cracks in the walls: some hide forgotten rooms.
tip4|Veleno e sanguinamento si sommano: marchia un bersaglio e consumalo.|Poison and bleeding stack: mark a target and wear it down.
tip5|I maghi sono fragili da vicino. Raggiungili prima che finiscano di evocare.|Mages are frail up close. Reach them before they finish casting.
tip6|I cerchi rossi si riempiono: quando sono pieni, il colpo cade.|Red circles fill up: when full, the blow lands.
tip7|Smontare gli oggetti comuni dà il ferro per potenziare quelli rari.|Scrapping common items yields iron to upgrade rare ones.
tip8|Il golem è lento a voltarsi. Tu no.|The golem is slow to turn. You are not.
m_play|Gioca|Play
m_continue|Continua|Continue
m_character|Personaggio|Character
m_inventory|Inventario|Inventory
m_tree|Abilità|Skills
m_forge|Forgia|Forge
m_shop|Mercante|Merchant
m_quests|Missioni|Quests
m_ach|Obiettivi|Achievements
m_rewards|Ricompense|Rewards
m_settings|Impostazioni|Settings
m_credits|Crediti|Credits
m_quit|Esci|Quit
quit_q|Vuoi uscire dal gioco? I progressi sono già salvati.|Leave the game? Your progress is saved.
inventory|Equipaggiamento|Equipment
stats|Statistiche|Statistics
f_all|Tutto|Everything
sort_power|Per potenza|By power
sort_rar|Per rarità|By rarity
sort_level|Per livello|By level
sort_slot|Per tipo|By type
sort_new|Più recenti|Newest
sell_low|Vendi comuni e non comuni|Sell common & uncommon
scrap_low|Smonta comuni e non comuni|Scrap common & uncommon
bulk_q|%d oggetti saranno rimossi. Quelli bloccati restano.|%d items will be removed. Locked ones stay.
equip|Equipaggia|Equip
unequip|Rimuovi|Unequip
upgrade|Potenzia|Upgrade
lock|Blocca|Lock
unlock|Sblocca|Unlock
sell|Vendi|Sell
scrap|Smonta|Scrap
buy|Acquista|Buy
tree|Albero delle abilità|Skill tree
br_shadow|OMBRA|SHADOW
br_blade|LAMA|BLADE
br_venom|VELENO|VENOM
rank|Grado|Rank
ultimate|Suprema|Ultimate
cost|Costo|Cost
cooldown|Ricarica|Cooldown
scaling|Danno sull'attacco:|Attack scaling:
next_rank|Grado successivo|Next rank
req_node|Richiede: %s|Requires: %s
learn|Apprendi|Learn
raise|Migliora|Improve
set_ult|Usa come suprema|Set as ultimate
assign|Assegna a|Assign to
points|Punti|Points
reset|Azzera|Reset
reset_tree|Azzera l'albero|Reset the tree
reset_tree_q|Tutti i punti spesi tornano disponibili.|All spent points are refunded.
loadout|In uso|Loadout
base_attack|Lame Gemelle|Twin Blades
base_dodge|Passo Vuoto|Hollow Step
empty|Vuoto|Empty
skill_new|Nuova abilità|New skill
forge|Forgia|Forge
tab_upgrade|Potenziamento|Upgrade
tab_craft|Creazione|Crafting
maxed|Potenziamento massimo raggiunto|Fully upgraded
c_slot|Tipo di oggetto|Item type
c_rar|Rarità|Rarity
c_note|L'oggetto nasce al tuo livello, con proprietà casuali. Gli oggetti mitici si ottengono solo dai custodi.|The item is made at your level with random properties. Mythic items come only from wardens.
craft|Forgia|Craft
shop|Il Mercante Cieco|The Blind Merchant
tab_goods|Provviste|Supplies
tab_offers|Offerte|Offers
tab_services|Servizi|Services
mat_iron|Per potenziare armi e armature|Upgrades weapons and armour
mat_silk|Per creare e potenziare equipaggiamento|Crafts and upgrades equipment
mat_essence|Per oggetti epici e potenziamenti alti|For epic items and high upgrades
offers_note|Le offerte seguono il tuo livello e cambiano dopo ogni spedizione completata.|Offers follow your level and change after each completed expedition.
restock|Nuove offerte|New offers
restock_d|Il mercante mostra altri otto oggetti.|The merchant shows eight different items.
sell_items|Vendi oggetti|Sell items
quests|Missioni|Quests
tab_rewards|Da riscuotere|To claim
tab_main|Storia|Story
tab_side|Incarichi|Contracts
tab_challenge|Sfide|Challenges
tab_ach|Obiettivi|Achievements
no_rewards|Nessuna ricompensa in attesa|No rewards waiting
claim|Riscuoti|Claim
claim_all|Riscuoti tutto|Claim all
expedition|Spedizione|Expedition
difficulty|Difficoltà|Difficulty
diff_line|Nemici: salute %d%%, danni %d%%   ·   Bottino %d%%   ·   Tenebri %d%%|Enemies: health %d%%, damage %d%%   ·   Loot %d%%   ·   Tenebri %d%%
modifiers|Modificatori (facoltativi)|Modifiers (optional)
loot|bottino|loot
prep|Preparazione|Preparation
mlevel|Nemici di livello|Enemy level
yours|tuo livello|your level
begin|Scendi|Descend
endless|La Discesa|The Descent
endless_d|Piani senza fine, sempre più duri. Un custode ogni cinque.|Endless floors, ever harder. A warden every five.
best_floor|Record: piano %d|Best: floor %d
best_time|Record: %s|Best: %s
locked_by|Sconfiggi %s per accedere|Defeat %s to enter
new_exp|Nuova spedizione|New expedition
new_exp_q|C'è una spedizione in sospeso. Iniziandone un'altra andrà persa; il bottino già raccolto resta tuo.|An expedition is in progress. Starting another will discard it; loot already collected is kept.
pause|Pausa|Paused
resume|Riprendi|Resume
map|Mappa|Map
save_exit|Salva e torna al menu|Save and return to menu
abandon|Abbandona la spedizione|Abandon expedition
abandon_q|La spedizione finirà qui. Oggetti, esperienza e Tenebri raccolti restano tuoi.|The expedition ends here. Items, experience and Tenebri collected are kept.
skip_tut|Salta il tutorial|Skip tutorial
lg_chest|Forziere|Chest
lg_shrine|Altare|Altar
lg_ritual|Rituale|Ritual
lg_boss|Custode|Warden
lg_portal|Varco|Rift
victory|Vittoria|Victory
defeat|Sei caduto|You have fallen
win_line|Il custode tace. L'Ordine Muto ricorda.|The warden is silent. The Silent Order remembers.
lose_line|L'ombra ti riporta a Vael. Ciò che hai raccolto è ancora con te.|The shadow carries you back to Vael. What you gathered is still yours.
summary|Riepilogo|Summary
r_time|Tempo|Time
r_kills|Nemici uccisi|Enemies slain
r_elites|Élite|Elites
r_chests|Forzieri|Chests
r_dmg|Danni subiti|Damage taken
r_xp|Esperienza|Experience
r_level|Livello|Level
record|record|record
loot_sum|Bottino|Loot
to_menu|Menu|Menu
again|Ancora|Again
retry|Riprova|Retry
welcome|Benvenuto a Vael|Welcome to Vael
setup_note|Potrai cambiare tutto in seguito dalle Impostazioni.|You can change everything later in Settings.
enter|Comincia|Begin
credits|Un gioco di ruolo d'azione dark fantasy.\n\nProgetto, codice, modelli, animazioni, trame, icone, carattere, effetti e musica\nsono stati creati da zero per questo gioco, in modo procedurale.|A dark fantasy action role-playing game.\n\nDesign, code, models, animations, textures, icons, typeface, effects and music\nwere created from scratch for this game, procedurally.
lic|Realizzato con Godot Engine (licenza MIT). Modelli e animazioni prodotti con Blender.|Made with Godot Engine (MIT licence). Models and animations produced with Blender.
tab_graphics|Grafica|Graphics
tab_audio|Audio|Audio
tab_controls|Comandi|Controls
tab_access|Accessibilità|Accessibility
tab_data|Dati|Data
q_low|Bassa|Low
q_mid|Media|Medium
q_high|Alta|High
q_ultra|Ultra|Ultra
w_win|Finestra|Windowed
w_border|Senza bordi|Borderless
w_full|Schermo intero|Fullscreen
res_auto|Automatica|Automatic
nolimit|Illimitati|Unlimited
set_quality|Qualità generale|Overall quality
set_mode|Modalità finestra|Window mode
set_res|Risoluzione|Resolution
set_scale|Risoluzione interna|Render scale
set_shadows|Ombre|Shadows
set_tex|Trame|Textures
set_fx|Effetti|Effects
set_aa|Antialiasing|Antialiasing
set_bloom|Bagliori|Bloom
set_outline|Contorni a china|Ink outlines
o_cheap|Semplici|Simple
o_char|Personaggi|Characters
o_all|Personaggi e ambiente|Characters and world
lv_short|Liv. %d|Lv. %d
set_ssao|Occlusione ambientale|Ambient occlusion
set_vol|Nebbia volumetrica|Volumetric fog
set_ssr|Riflessi sul bagnato|Wet reflections
set_mblur|Sfocatura nello scatto|Dash motion blur
set_vsync|Sincronia verticale|Vertical sync
set_fps|Limite FPS|FPS limit
set_bright|Luminosità|Brightness
set_v_master|Volume generale|Master volume
set_v_music|Musica|Music
set_v_sfx|Effetti sonori|Sound effects
set_v_ui|Interfaccia|Interface
set_mute|Silenzia tutto|Mute all
set_auto_aim|Mira assistita|Aim assist
set_vibro|Vibrazione|Vibration
set_pad_dead|Zona morta levette|Stick dead zone
set_t_size|Dimensione pulsanti|Button size
set_t_alpha|Opacità pulsanti|Button opacity
set_t_float|Joystick mobile|Floating joystick
set_lang|Lingua|Language
set_text|Dimensione del testo|Text size
set_ui|Scala dell'interfaccia|Interface scale
set_cblind|Filtro daltonismo|Colour-blind filter
set_contrast|Contrasto elevato|High contrast
set_flash|Riduci i lampi|Reduce flashes
set_shake|Vibrazione della telecamera|Camera shake
set_cam_calm|Riduci i movimenti di camera|Reduce camera motion
set_dmgnum|Numeri dei danni|Damage numbers
t_edit|Disposizione dei pulsanti|Button layout
t_edit_note|Trascina i comandi dove preferisci.|Drag the controls where you like.
keys|Tasti|Key bindings
keys_reset|Ripristina|Restore defaults
act_up|Su|Up
act_down|Giù|Down
act_left|Sinistra|Left
act_right|Destra|Right
act_attack|Attacco|Attack
act_skill1|Abilità 1|Skill 1
act_skill2|Abilità 2|Skill 2
act_skill3|Abilità 3|Skill 3
act_ult|Suprema|Ultimate
act_dodge|Schivata|Dodge
act_sprint|Corsa|Sprint
act_interact|Interagisci|Interact
act_potion1|Fiala di salute|Health vial
act_potion2|Fiala di energia|Energy vial
act_inventory|Inventario|Inventory
act_character|Personaggio|Character
act_tree|Abilità|Skills
act_map|Mappa|Map
act_minimap|Mostra minimappa|Toggle minimap
act_pause|Pausa|Pause
data_note|I salvataggi restano solo su questo dispositivo. Il gioco conserva una copia di sicurezza automatica.|Saves stay on this device only. The game keeps an automatic backup.
tut_again|Ripeti il tutorial|Replay tutorial
set_reset|Ripristina le impostazioni|Restore default settings
wipe|Cancella tutti i progressi|Erase all progress
wipe_q|Livello, oggetti, abilità e record andranno persi.|Level, items, skills and records will be lost.
wipe_q2|È definitivo. Vuoi davvero ricominciare da zero?|This is permanent. Really start from scratch?
wipe_yes|Cancella tutto|Erase everything
frenzy|FRENESIA|FRENZY
tier_1|Ritmo|Rhythm
tier_2|Impeto|Surge
tier_3|Furore|Fervour
buff_rush|Battito furioso|Furious pulse
'''
D = {}
for l in T.strip().splitlines():
    k, a, b = l.split('|'); assert k not in D, k
    D[k] = [a.replace('\\n', '\n'), b.replace('\\n', '\n')]
json.dump(D, open('D:/Gioco 3D/game/data/loc/ui.json', 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=0)
src = '\n'.join(open(f, encoding='utf-8').read() for f in glob.glob('D:/Gioco 3D/game/scripts/**/*.gd', recursive=True))
use = set(re.findall(r'DB\.u\("([a-z_A-Z0-9]+)"\)', src)) | set(re.findall(r'\["(m_\w+|r_\w+|lg_\w+)"', src)) | set(re.findall(r'"(q_\w+|w_\w+|obj_\w+|lg_\w+)"', src)) | set(re.findall(r'^\s*key = "(\w+)"', src, re.M))
rows = re.search(r'const ROWS := \{(.*?)"data": \[\]\}', src, re.S).group(1)
use |= {'set_' + k for k in re.findall(r'\["(\w+)", "(?:opt|sl|ck|fps|res)"', rows)}
print(len(D), 'testi; mancanti:', sorted(use - set(D)))
