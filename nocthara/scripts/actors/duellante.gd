class_name Duellante extends Player
## Protagonista definitivo delle 5 discipline dell'Ordine Muto:
## Pugnali (Assassino), Katana (Samurai), Falce (Berserker), Shuriken (Shinobi), Mago (Elementale).
## Conserva tutte le animazioni, IK a 2 mani (Katana/Falce), Rig nativo (Pugnali/Shuriken/Mago),
## combo, shader neon/Hades, meccaniche esclusive, carica Ultimate, Forgia, Sinergie e Reliquie.
const Armi := preload("res://scripts/actors/armi.gd")
const Pose := preload("res://scripts/actors/pose.gd")
const Tecniche := preload("res://scripts/actors/living_skills.gd")

const Vie = preload("res://scripts/combat/vie.gd")
var via := Vie.new()
var cd_arma := 0.0
var cd_malus := 0.0
var finestra_arma := 0.0
var stile := "pugnali"
var mago_elem := 0  ## 0 = Fuoco, 1 = Ghiaccio, 2 = Fulmine (scelto a inizio spedizione o in Forgia)
var focus := 0.0    ## Katana: Concentrazione (0..100)
var fury := 0.0     ## Falce: Furia (0..100)
var kinetic := 0.0  ## Shuriken: Cinetica (0..100)
var ult_charge := 0.0  ## Carica Ultimate (0..100) ottenuta combattendo
var armory_mode := false
var parry := 0.0
var colpi_lab := 0
var lab_serial := 0

var modifiers: SkillModifierSystem = SkillModifierSystem.new()
var synergies: SynergySystem = SynergySystem.new()
var relics: RelicSystem = RelicSystem.new()

func _ready() -> void:
	super()
	Tecniche.registra()
	skills = Tecniche.new(self)
	_neon_pugnali()

func scegli(id: String, force := false) -> void:
	if id == stile and not force:
		return
	act = {}
	rig.stop_action()
	rig.position = Vector3.ZERO
	combo = 0
	combo_t = 0.0
	focus = 0.0
	fury = 0.0
	kinetic = 0.0
	parry = 0.0
	cds.clear()
	buffs.clear()
	cd_arma = 0.0
	finestra_arma = 0.0
	if armory_mode:
		st.clear()
		cd_malus = 0.0
	if skills:
		skills.fields.clear()
		skills.whirls.clear()
	for tr in trails:
		tr.on = 0
		tr.pts.clear()
		tr.im.clear_surfaces()
	if rig.has_meta("lab_pose"):
		rig.remove_meta("lab_pose")
	stile = id
	via=Vie.new()
	synergies.reset()
	if armory_mode:
		applica_via(Profile.stats().hp*3.0)
	rig.equip("l", "")
	rig.equip("r", "")
	if stile == "pugnali":
		rig.set_meta("wr", "-")
		rig.set_meta("wl", "-")
		look_from_equip(rig)
		_neon_pugnali()
		return
	if stile == "mago":
		# Mago a mani nude con animazioni native del Rig (piedi a terra, braccia 100% naturali) + aura morbida sui palmi.
		for side in ["r", "l"]:
			rig.equip(side, "dagger1")
			var wm: MeshInstance3D = rig.weapons[side]
			(wm.get_parent() as BoneAttachment3D).bone_name = "hand_" + side
			wm.mesh = Armi.mesh("mago_aura")
			wm.material_override = null
			wm.position = Vector3(0, 0.06, 0)
			wm.basis = Basis.IDENTITY
			wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wm.set_meta("lab_base", Vector3.ZERO)
			wm.set_meta("lab_tip", Vector3(0, 0.10, 0))
		rig.set_meta("lab_pose", Pose.new(rig, self, stile))
		return
	if stile == "shuriken":
		# Shuriken con animazioni native da Ninja e shuriken compatto nel palmo (11 cm).
		for side in ["r", "l"]:
			rig.equip(side, "dagger1")
			var wm: MeshInstance3D = rig.weapons[side]
			wm.mesh = Armi.mesh("shuriken_hand")
			wm.material_override = null
			wm.set_meta("lab_base", Vector3.ZERO)
			wm.set_meta("lab_tip", Vector3(0, 0.11, 0))
		rig.set_meta("lab_pose", Pose.new(rig, self, stile))
		return
	rig.equip("r", "sword" if stile == "katana" else "scythe")
	var w: MeshInstance3D = rig.weapons.r
	w.mesh = Armi.mesh(stile)
	w.material_override = null
	w.set_meta("lab_base", Vector3(0, 0.12, 0) if stile == "katana" else Vector3(.048, .80, 0))
	w.set_meta("lab_tip", Vector3(0.098, 0.98, 0) if stile == "katana" else Armi.PUNTA)
	rig.set_meta("lab_pose", Pose.new(rig, self, stile))

func _steps(dt: float) -> void:
	# Gli altri quattro stili sincronizzano suono e polvere con il tallone in Pose.
	if stile == "pugnali" or not rig.has_meta("lab_pose"):
		super(dt)

func refresh(heal_full := false) -> void:
	super(heal_full)

func mago_element_name() -> String:
	return ["fuoco", "ghiaccio", "fulmine"][mago_elem % 3]

func attack_icon_id() -> String:
	match stile:
		"katana": return "kat_attack"
		"falce": return "fal_attack"
		"shuriken": return "shu_attack"
		"mago": return "mag_attack_%d" % (mago_elem % 3)
	return "attack"

func trail_col() -> Color:
	if buffs.has("fal_rage"):
		return Color("ff40b0")
	if buffs.has("kat_spirit"):
		return Color("e4b0ff")
	if stile == "mago":
		return [Color("ff6218"), Color("48d8ff"), Color("b848ff")][mago_elem % 3]
	if stile == "shuriken":
		return Color("e058ff")
	return Color("bc30ff") if stile == "falce" else (Color("c86eff") if stile == "katana" else super())

func applica_via(vita:float) -> void:
	var r:Array=Vie.STATS[stile]
	var b:=Profile.stats()
	s=s.duplicate(true)
	s.hp=vita*r[0]
	s.def=b.def*r[1]
	s.move=b.move*r[5]
	s.crit=clampf(float(b.crit)+r[2]-float(DB.bal.base.crit),0,.75)
	s.critd=maxf(.1,float(b.critd)+r[3]-float(DB.bal.base.critd))
	s.eva=clampf(float(b.eva)+r[4]-float(DB.bal.base.eva),0,.35)
	if armory_mode:
		max_hp=s.hp
		hp=max_hp

func profilo_arma() -> Dictionary:
	return Stati.ARMI[mago_element_name() if stile == "mago" else stile]

func speed_mult() -> float:
	return super() * (1.0 + float(buffs.passo.v) if buffs.has("passo") else 1.0)

func prova_arma(e: Enemy, tiro := -1.0) -> void:
	if dead or cd_arma > 0.0 or finestra_arma > 0.0:
		return
	# Una raffica o un colpo ad area non lancia un dado per ogni nemico.
	finestra_arma = 0.25
	var r := profilo_arma()
	if (randf() if tiro < 0 else tiro) >= r.prob * 0.01:
		return
	cd_arma = r.cd
	buff(r.bonus, r.dur, {"v":r.b,"fonte":r.nome})
	if not e.dead:
		var info := {"v":r.m, "fonte":r.nome}
		if r.malus in ["ferita","braci"]:
			info.dps = s.atk * r.m
		e.add_status(r.malus,r.dur,info)

func prova_debolezza(tiro := -1.0) -> void:
	if cd_malus > 0 or dead:
		return
	var r := Stati.MALEDIZIONE
	if (randf() if tiro < 0 else tiro) < r.prob * 0.01:
		cd_malus = r.cd
		add_status("debilita",r.dur,{"v":r.v,"fonte":"Colpo nemico"})

func dmg_mult() -> float:
	var m: float = super()
	if buffs.has("vampa"): m*=1.3
	if buffs.has("ardore"): m*=1.2
	if buffs.has("mietitore"):
		m *= 1.0 + buffs.mietitore.v
	if st.has("debilita"):
		m *= 1.0 - st.debilita.v
	if buffs.has("kat_spirit"):
		m *= 1.25
	if buffs.has("fal_rage"):
		m *= 1.40
	if stile == "falce":
		m *= 1.0 + (fury / 100.0) * 0.30
	var bless_lv := int(Profile.d.get("blessings", {}).get("maestria", 0))
	if bless_lv > 0:
		m *= 1.0 + 0.06 * float(bless_lv)
	return m

func max_dash() -> int:
	return super() + relics.extra_dashes()

func add_ult_charge(amount: float) -> void:
	if armory_mode or amount <= 0.0:
		return
	var mult := relics.ult_charge_mult()
	var bless_lv := int(Profile.d.get("blessings", {}).get("eclissi", 0))
	if bless_lv > 0:
		mult *= 1.0 + 0.12 * float(bless_lv)
	var was := ult_charge
	ult_charge = clampf(ult_charge + amount * mult, 0.0, 100.0)
	if was < 100.0 and ult_charge >= 100.0:
		Audio.ui("ready", -4)
		if Run.cur and Run.cur.has_method("avviso"):
			Run.cur.call("avviso", "Ultimate carica!")

func frenzy(k: String, n := 1.0) -> void:
	super(k, n * (relics.frenzy_mult() if n > 0 else 1.0))

func drink(k: String) -> void:
	if k == "en":
		return
	if Profile.d.pot[k] <= 0 or cds.has("pot_" + k):
		Audio.ui("deny")
		return
	Profile.d.pot[k] -= 1
	cds["pot_" + k] = 6.0
	heal(max_hp * 0.45 * relics.potion_mult())
	VFX.burst("heal", center())
	Audio.play("shrine", global_position, 1.35)
	changed.emit()

func _neon_pugnali() -> void:
	for w in rig.weapons.values():
		Armi.pugnale(w)

func _tick(dt: float) -> void:
	via.tick(dt)
	synergies.clock+=dt
	cd_arma = maxf(0,cd_arma-dt)
	cd_malus = maxf(0,cd_malus-dt)
	finestra_arma = maxf(0,finestra_arma-dt)
	if buffs.has("ritmo"):
		reduce_cds(minf(dt,buffs.ritmo.t)*buffs.ritmo.v)
	super(dt)
	relics.tick(dt)
	parry = maxf(0.0, parry - dt)
	energy = s.energy
	if fury > 0.0 and act.is_empty():
		fury = maxf(0.0, fury - dt * 4.5)
	if kinetic > 0.0 and act.is_empty():
		kinetic = maxf(0.0, kinetic - dt * 3.5)
	if stile in ["shuriken", "mago"] and not dead:
		var jump_y := 0.0
		if act.has("jump_h"):
			var u := clampf(float(act.get("t", 0.0)) / maxf(0.01, float(act.get("dur", 0.5))), 0.0, 1.0)
			var j0: float = float(act.get("jump_start", 0.04))
			var j1: float = float(act.get("jump_end", 0.88))
			if u >= j0 and u <= j1:
				jump_y = sin(PI * clampf((u - j0) / maxf(0.05, j1 - j0), 0.0, 1.0)) * float(act.jump_h)
		rig.position.y = jump_y if jump_y > 0.0 else move_toward(rig.position.y, 0.0, dt * 16.0)
	if stile == "mago" and not dead:
		var c := trail_col()
		for side in ["r", "l"]:
			if rig.weapons.has(side):
				(rig.weapons[side] as MeshInstance3D).set_instance_shader_parameter("col", Color(c.r, c.g, c.b, 0.82))

func _dodge(dir: Vector3) -> void:
	super(dir)
	relics.on_dodge()

func perfect_dodge() -> void:
	super()
	add_ult_charge(15.0)
	if stile == "katana":
		focus = minf(100.0, focus + 35.0)
	elif stile == "pugnali":
		reduce_cds(1.0)
	elif stile == "shuriken":
		kinetic = minf(100.0, kinetic + 30.0)
	via.schiva(self)
	for e in area(global_position,4.0):
		e.sbilancia(18.0)
	relics.on_perfect_dodge(self)

func on_skill_used(skill_id: String, dir: Vector3) -> void:
	via.attiva(self,skill_id)
	modifiers.on_cast(self, skill_id, dir)
	relics.on_skill_cast(self, skill_id, dir)

func deal(e: Enemy, mult: float, o: Dictionary = {}) -> float:
	if not is_instance_valid(e) or e.dead or e.untargetable: return 0
	var key:=str(o.get("src",""))
	var base:=key in ["atk","dash_atk"]
	var back:=bool(o.get("back",false)) or e.fwd().dot(e.flat_to(global_position).normalized())<-.35 or buffs.has("veil")
	if via.manca(self,e,key,back): return 0
	var elemento:=mago_element_name() if stile=="mago" and base else LivingDB.skill_element(key)
	if stile=="mago" and elemento!="":
		mult*=1.0+Vie.bonus(elemento,Profile.d.load)
		if not base and buffs.has("duplica"):
			buffs.erase("duplica")
			mult*=1.5
			VFX.ring(e.global_position,1.6,trail_col())
	if elemento=="fuoco" and e.st.has("cenere"): mult*=1.25
	if elemento=="fulmine" and e.st.has("conduttore"): mult*=1.0+e.st.conduttore.v
	if elemento in ["fuoco","fulmine"] and e.st.has("fragile"):
		mult*=1.30
		e.st.erase("fragile")
	if key=="kat0" and e.st.has("sigillo"):
		mult*=1.35
		e.st.erase("sigillo")
	if key=="shu0" and e.st.has("rete"):
		mult*=1.30
		e.st.erase("rete")
	if base:
		if buffs.has("acciaio"): mult*=1.0+buffs.acciaio.v
		if buffs.has("eco"): mult*=1.4
		if e.st.has("preda"): mult*=1.0+e.st.preda.v
	if relics.consume_guaranteed_crit():
		o = o.duplicate()
		o["crit"] = true
		mult *= 1.35
	if buffs.has("taglio") and o.get("src","") in ["atk","dash_atk"]:
		mult *= 1.0 + buffs.taglio.v
	var n := super(e, mult, o)
	if n > 0.0:
		via.impatto(self,e,key)
		if base and stile=="mago": synergies.on_hit(self,key,e,elemento)
		if base: buffs.erase("luna")
		var src: String = str(o.get("src", ""))
		if src in ["atk", "dash_atk"]:
			prova_arma(e)
			# Attacchi base accorciano il cooldown delle abilità e caricano l'Ultimate!
			reduce_cds(0.22)
			add_ult_charge(4.2)
			if stile == "falce":
				fury = minf(100.0, fury + 7.5)
			elif stile == "shuriken":
				_add_kinetic(10.0, e)
		elif src != "" and not src in ["reaction", "synergy", "forgia_ess", "forgia_chain", "relic", "relic_fire", "relic_mirror"]:
			if not Tecniche.is_ult(src):
				add_ult_charge(3.2)
			if stile == "falce":
				fury = minf(100.0, fury + 5.5)
			elif stile == "shuriken":
				_add_kinetic(8.0, e)
			modifiers.on_hit(self, src, e, n)
			var elem_ov := ""
			if stile == "mago" and src == "atk":
				elem_ov = mago_element_name()
			elif modifiers.mods.has(src):
				var ess: String = modifiers.mods[src].get("essence", "")
				if ess in ["fuoco", "ghiaccio", "fulmine"]:
					elem_ov = ess
			synergies.on_hit(self, src, e, elem_ov)

		if e.dead:
			add_ult_charge(7.5)
			if src != "":
				modifiers.on_kill(self, src, e)
			relics.on_kill(self, e)
	return n

func _add_kinetic(amount: float, e: Enemy) -> void:
	kinetic = minf(100.0, kinetic + amount)
	if kinetic >= 100.0 and is_instance_valid(e):
		kinetic = 0.0
		reduce_cds(1.0)
		var d := flat_to(e.global_position).normalized() if flat_to(e.global_position).length() > 0.1 else aim
		var c := trail_col()
		var pool: CombatVfxPool = Run.cur.get("vfx_pool") if Run.cur else null
		Run.cur.popup(center() + Vector3(0, 1.3, 0), "RAFFICA CINETICA", c, 1.05)
		for a in [-0.22, 0.0, 0.22]:
			var wd := d.rotated(Vector3.UP, a)
			Projectile.fire(self, center() + wd * 0.5, wd, {"kind": "blade", "spd": 28.0, "life": 0.45, "mult": 0.95, "pierce": true, "r": 0.65, "col": c, "src": "kinetic"})
			if pool:
				pool.lancia_shuriken(center() + wd * 0.5, wd, 11.0, 0.36, 1.05, 4.0)

func _attack(dir: Vector3) -> void:
	if stile == "pugnali":
		var stp := combo % 4
		super(dir)
		relics.on_attack_step(self, stp, aim)
		return
	if stile == "shuriken":
		_attack_shuriken()
		return
	if stile == "mago":
		_attack_mago()
		return
	var i := combo % 4
	combo = i + 1
	combo_t = 1.20
	var fal := stile == "falce"
	var t := acquire(aim, 5.0 if fal else 4.5)
	var d := flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length() > 0.05 else aim
	var tempo: float = [0.44, 0.40, 0.50, 0.62][i] if fal else [0.31, 0.30, 0.37, 0.48][i]
	var hit: float = tempo * ([0.48, 0.46, 0.54, 0.62][i] if fal else [0.36, 0.38, 0.45, 0.56][i])
	var r: float = ([3.3, 3.1, 3.8, 4.0] if fal else [2.6, 2.6, 3.0, 3.3])[i]
	var arc: float = ([150, 165, 260, 120] if fal else [115, 125, 155, 95])[i]
	var danno: float = ([1.25, 1.35, 1.55, 2.35] if fal else [1.10, 1.20, 1.40, 2.10])[i]
	# Niente scorrimento automatico se il fendente arriva già al bersaglio
	# o si prova la combo a vuoto. Un passo breve solo sul margine di portata.
	var gap := 0.0
	if t:
		var margine := flat_to(t.global_position).length() - t.radius - r - .30
		if margine > 0.0 and margine <= (.46 if fal else .57):
			gap = margine + .035
	if i == 3 and fal:
		VFX.at(1, VFX.ghost.bind(rig, trail_col(), 0.24, null, null, 0.35))
	var extra := {"base_falce":true} if fal else {"base_katana":true}
	var inverso_katana := false
	if not fal and rig.has_meta("lab_pose"):
		inverso_katana=rig.get_meta("lab_pose").inverso_katana(i)
		extra["inverso_katana"]=inverso_katana
	var on_hit := func():
		var n := fendente(d, r, arc, danno, "atk", i == 3)
		if not fal and buffs.has("kat_spirit"):
			Run.cur.call("spada_spettrale", center() + d * 0.5, d, 4.6, 0.18, 1.15)
		if i == 3:
			VFX.at(2, VFX.scar.bind(global_position + d * (r * 0.45), atan2(d.x, d.z), r * 1.1, trail_col(), 0.42, 0.34 if fal else 0.22))
			if fal:
				VFX.at(2, VFX.ring.bind(global_position + d * 1.1, 3.2, trail_col(), 0.26))
			else:
				VFX.at(2, VFX.fx.bind("fin", global_position + d * 1.0, d, 0.85))
		if n > 0 and i == 3:
			if not fal:
				focus = minf(100.0, focus + (50.0 if buffs.has("kat_spirit") else 25.0))
			else:
				fury = minf(100.0, fury + 18.0)
			frenzy("precision", 6)
		relics.on_attack_step(self, i, d)
	gesto(i, d, tempo, hit, 0.40 if fal else 0.68, on_hit, gap, extra)
	if not fal and i==3:
		# Il primo arco è l'anticipo visivo del rovescio. Un solo evento danno.
		var incrocio := func():
			for tr in trails:
				if tr.side=="r": tr.go(.12,.34)
			VFX.slash(center(),atan2(d.x,d.z),r*.75,104.,.74 if inverso_katana else -.74,inverso_katana,Color(.76,.55,1.,.51),.135,.02,1)
		act.ev.push_front([hit*.21,incrocio])
	procs.fire("attack", {"src": "atk", "e": t, "pos": global_position, "dir": d})

func gesto(id: int, d: Vector3, dur: float, hit: float, walk: float, fn: Callable, affondo := 0.0, extra: Dictionary = {}) -> void:
	rig.stop_action()
	var speed := 1.0 + minf(0.35, tier * 0.06)
	if buffs.has("kat_spirit"):
		speed *= 1.30
	if buffs.has("fal_rage"):
		speed *= 1.28
	lab_serial += 1
	var windup := func():
		if stile in ["katana", "falce"]:
			for tr in trails:
				if tr.side == "r":
					if extra.has("base_katana"):
						tr.go(minf(.18,hit*.66+.068),.20 if id==3 else .30)
						continue
					tr.go(0.22 if stile == "katana" else 0.30, 0.20 if stile == "katana" else 0.07)
			Audio.play("swing", global_position, 1.12 if stile == "katana" else 0.86)
	var o: Dictionary = {"lab": id, "lab_serial": lab_serial, "dir": d, "dur": dur, "hit": hit, "walk": walk, "spd": speed, "ca": hit + 0.08, "can": dur * 0.78, "ev": [[maxf(0.02, hit - 0.09), windup], [hit, fn]]}
	if stile == "shuriken" and not extra.has("lancio_base"):
		o["a"] = ["knives", "atk2", "knives", "bladedance", "atk4", "knives", "bladedance", "mark"][clampi(id, 0, 7)]
		o["rs"] = 1.45
	elif stile == "mago" and not extra.has("incanto_base"):
		o["a"] = ["mark", "knives", "smoke", "judgement", "dominion", "veil", "clone", "mark"][clampi(id, 0, 7)]
		o["rs"] = 1.35
	if affondo > 0.0:
		var width := minf(0.12, hit * 0.78)
		if extra.has("base_falce") or extra.has("base_katana"):
			width = hit
			extra["passo_avanti"] = affondo
		o.vel = func(tt: float) -> Vector3:
			return d * (affondo / width) if tt >= hit - width and tt < hit else Vector3.ZERO
	if extra.has("base_katana"):
		o.ev[0][0]=hit*(.57 if id==3 else .39)
	o.merge(extra, true)
	start(o)

func fendente(d: Vector3, r: float, arc: float, mult: float, src: String, forte := false, col_override := Color(-1, -1, -1)) -> int:
	colpi_lab += 1
	var c := trail_col() if col_override.r < 0 else col_override
	var g: int = act.get("lab", 0)
	var fal := stile == "falce"
	var tilts_kat: Array = [-0.34, 0.36, -0.08, 0.41, 0.04, 0.34, 0.0, -0.22, -0.34, 0.0, 0.42, 0.0]
	var pitches_kat: Array = [0.08, -0.06, -0.04, -0.13, 0.0, 0.14, 0.0, 0.06, -0.12, 0.0, -0.10, 0.68]
	var tilts_fal: Array = [-0.32, 0.38, 0.18, 0.0, 0.12, -0.42, 0.0, 0.14, 0.0, -0.36, 0.36, 0.0]
	var pitches_fal: Array = [0.04, -0.10, 0.10, 0.60, 0.10, -0.12, 0.58, 0.04, 0.0, 0.14, -0.14, 0.64]
	var idx := clampi(g, 0, 11)
	var tilt: float = (tilts_fal if fal else tilts_kat)[idx]
	var pitch: float = (pitches_fal if fal else pitches_kat)[idx]
	var base_kat := src=="atk" and act.has("base_katana")
	var specchio := bool(act.get("inverso_katana",false))
	if base_kat:
		tilt=[-.24,-.78,-.91,-.50][idx]*(-1.0 if specchio else 1.0)
		pitch=[-.07,.035,.01,-.065][idx]
	var q := global_position + Vector3.UP * (0.90 if fal else 1.02)
	var yaw_ := atan2(d.x, d.z)
	var old := VFX.pri
	VFX.pri = 2
	var inverso := ((g!=1)!=specchio) if base_kat else (g==1 or g==5 or g==10)
	var colore := c.lerp(Color("d8e6ff"),.44) if base_kat else c
	VFX.slash(q,yaw_,r,arc,tilt,inverso,colore,.26 if fal else (.155 if base_kat else .20),pitch,2 if fal else 1)
	if forte and not base_kat:
		VFX.slash(q + Vector3.UP * 0.08, yaw_ + 0.05, r * 1.05, arc, tilt * (0.6 if fal else -1.0), not (g == 1 or g == 5), c.lerp(Color.WHITE, 0.32), 0.22, pitch, 2 if fal else 1)
	VFX.pri = old
	var hits := area(global_position + d * 0.30, r, d, arc)
	var count := 0
	var primo: Enemy
	var bolt_lim := (5 if fury >= 60.0 else 4) if forte else (3 if fury >= 60.0 else 2)
	for e in hits:
		if Run.cur.layout.muro(global_position, e.global_position):
			continue
		var dealt := deal(e, mult, {"src": src, "kb": 4.2 if forte else 1.8, "type": "shadow" if fal else "phys"})
		if dealt > 0:
			if not primo:
				primo = e
			count += 1
			if fal and count <= bolt_lim:
				Run.cur.call("scarica", q + d * 0.8, e.center(), c, 1.05 if forte else 0.82)
	if fal:
		Run.cur.call("scarica", rig.base("r"), rig.tip("r"), c, 0.9)
		if forte or count == 0:
			Run.cur.call("scarica", q + d * 0.5, q + d * r + Vector3.UP * 0.24, c, 0.95)
	if count > 0:
		VFX.at(2, VFX.flare.bind(primo.center(), 1.35 if forte else 0.68, c, 0.15))
		VFX.at(2, VFX.burst.bind("magic", primo.center(), d, c, 1.35 if forte else 0.68))
		VFX.shake(0.28 if forte else 0.10)
		VFX.hitstop(38.0 if forte else 15.0, forte)
		Hub.rumble(0.60 if forte else 0.25, 0.07)
	return count

func potente() -> float:
	if focus < 99.0:
		return 1.0
	focus = 0.0
	VFX.at(2, VFX.flare.bind(center(), 2.2, Color("f6d6ff"), 0.24))
	VFX.at(2, VFX.ring.bind(global_position, 3.2, Color("e5a8ff"), 0.28))
	if Run.cur:
		Run.cur.popup(center() + Vector3(0, 1.4, 0), "CONCENTRAZIONE", Color("f0c8ff"), 1.1)
	return 1.65

func take(n: float, from: Vector3, o: Dictionary = {}) -> bool:
	if stile == "katana" and parry > 0.0 and not o.get("ground", false):
		var d := flat_to(from).normalized()
		if d.dot(fwd()) > -0.35:
			parry = 0.0
			focus = minf(100.0, focus + 50.0)
			add_ult_charge(16.0)
			frenzy("precision", 15)
			inv = 0.70
			skills.call("kat_counter", d, from)
			return false
	if st.has("rischio"): n*=1.12
	if buffs.has("egida"):
		n *= 1.0 - buffs.egida.v
	var ricevuto := super(n * relics.incoming_dmg_mult(), from, o)
	if ricevuto and n > 0 and o.get("ostile",false):
		prova_debolezza()
		match o.get("mostro",""):
			"archer": add_status("nebbia",2.5)
			"spider": add_status("tela",2.5)
			"specter": add_status("terrore",3.0)
			"mage":
				if not st.has("ritardo"):
					add_status("ritardo",3.0)
					for sid in cds:
						if not sid.begins_with("pot"): cds[sid]+=0.6
			"demon": add_status("burn",3.0,{"dps":n*.18,"tick":.5})
		if o.get("mutismo",false) and not st.has("tregua"):
			add_status("silenzio",1.3)
			add_status("tregua",6.0)
	return ricevuto

func _attack_shuriken() -> void:
	var i := combo % 4
	combo = i + 1
	combo_t = 1.15
	var t := acquire(aim, 11.0)
	var d := flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length() > 0.05 else aim
	var c := trail_col()
	var tempo: float = [0.26, 0.25, 0.30, 0.40][i]
	var hit: float = tempo * 0.36
	var extra: Dictionary = {"lancio_base":true}
	var fn := func():
		colpi_lab += 1
		var fans: Array = [[0.0], [-0.09, 0.09], [-0.16, 0.0, 0.16], [-0.28, -0.14, 0.0, 0.14, 0.28]]
		var angs: Array = fans[i]
		if buffs.has("doppio"):
			buffs.erase("doppio")
			angs=angs+[-.024,.024]
		for a in angs:
			var wd := d.rotated(Vector3.UP, a)
			Projectile.fire(self, center() + wd * 0.5, wd, {"kind": "blade", "spd": 26.0, "life": 0.42, "mult": [0.95, 0.85, 0.80, 0.90][i], "pierce": i == 3, "r": 0.55, "col": c, "src": "atk"})
			Run.cur.call("lancia_shuriken", center() + wd * 0.5, wd, 10.5, 0.38, 1.15 if i < 3 else 1.35, 4.0)
		Audio.play("throw", global_position, 1.15 + i * 0.08)
		if i == 3:
			VFX.at(2, VFX.ghost.bind(rig, c, 0.24, null, null, 0.38))
			VFX.at(2, VFX.flare.bind(center() + d * 0.7, 1.2, c, 0.14))
		relics.on_attack_step(self, i, d)
	gesto(i, d, tempo, hit, 0.82, fn, 0.0, extra)
	procs.fire("attack", {"src": "atk", "e": t, "pos": global_position, "dir": d})

func _attack_mago() -> void:
	var i := combo % 4
	combo = i + 1
	combo_t = 1.20
	var t := acquire(aim, 12.0)
	var d := flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length() > 0.05 else aim
	var elem: int = mago_elem % 3
	var c := trail_col()
	var tempo: float = [0.30, 0.30, 0.36, 0.48][i]
	var hit: float = tempo * 0.40
	var fn := func():
		colpi_lab += 1
		var orig := center() + d * 0.60
		VFX.at(2, VFX.flare.bind(orig, 1.1 if i < 3 else 1.6, c, 0.15))
		if elem == 0:
			VFX.at(2, VFX.burst.bind("fire", orig, d, c, 0.85))
			Audio.play("fire" if i < 3 else "blast", global_position, 0.92 + i * 0.04)
			if i < 3:
				var angs: Array = [0.0] if i < 2 else [-0.12, 0.12]
				for a in angs:
					var wd := d.rotated(Vector3.UP, a)
					Projectile.fire(self, orig, wd, {"kind": "blade", "spd": 23.0, "life": 0.48, "mult": 1.15 if i < 2 else 0.95, "pierce": false, "r": 0.75, "col": c, "src": "atk"})
					Run.cur.call("onda_fuoco_hades", orig, wd, 10.0, 0.36, 0.75)
			else:
				var boom: Vector3 = t.global_position if t else Run.cur.ray_floor(global_position, d, 8.0)
				Run.cur.call("fiamma_hades", boom, 1.65, 0.62)
				VFX.at(2, VFX.burst.bind("fire", boom + Vector3.UP * 0.4, Vector3.UP, c, 1.8))
				VFX.at(2, VFX.burst.bind("ember", boom + Vector3.UP * 0.5, Vector3.UP, Color("ffaa28"), 1.4))
				VFX.at(2, VFX.ring.bind(boom, 3.6, c, 0.30))
				for e in area(boom, 3.6):
					if not Run.cur.layout.muro(global_position, e.global_position):
						deal(e, 1.95, {"src": "atk", "type": "fire", "kb": 3.5})
				VFX.shake(0.25)
		elif elem == 1:
			VFX.at(2, VFX.burst.bind("shard", orig, d, c, 0.85))
			Audio.play("cast" if i < 3 else "blast", global_position, 1.15)
			if i < 3:
				var angs: Array = [0.0] if i < 2 else [-0.12, 0.12]
				for a in angs:
					var wd := d.rotated(Vector3.UP, a)
					Projectile.fire(self, orig, wd, {"kind": "blade", "spd": 25.0, "life": 0.46, "mult": 1.1 if i < 2 else 0.95, "pierce": i == 2, "r": 0.65, "col": c, "src": "atk"})
					Run.cur.call("lancia_ghiaccio_hades", orig, wd, 10.5, 0.36, 0.80)
			else:
				var boom: Vector3 = t.global_position if t else Run.cur.ray_floor(global_position, d, 7.5)
				for k in 3:
					var sp := boom + Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0)) * 1.1
					Run.cur.call("cristallo_hades", sp, 1.25, 0.80)
				VFX.at(2, VFX.burst.bind("shard", boom + Vector3.UP * 0.6, Vector3.UP, Color("d8f8ff"), 1.6))
				VFX.at(2, VFX.ring.bind(boom, 3.6, c, 0.30))
				for e in area(boom, 3.6):
					if not Run.cur.layout.muro(global_position, e.global_position):
						deal(e, 1.85, {"src": "atk", "type": "shadow", "kb": 2.5})
						e.add_status("slow", 1.6, {"v": 0.45})
				VFX.shake(0.24)
		else:
			VFX.at(2, VFX.burst.bind("spark", orig, d, c, 0.9))
			Audio.play("cast" if i < 3 else "blast", global_position, 0.95 if i < 3 else 1.32)
			if i < 3:
				var tgt: Vector3 = t.center() if t else orig + d * 9.0
				Run.cur.call("scarica", orig, tgt, c, 1.05, 0.20)
				if t and not t.dead:
					deal(t, 1.25, {"src": "atk", "type": "shadow", "kb": 1.5})
					VFX.at(2, VFX.flare.bind(t.center(), 1.2, Color("e4f6ff"), 0.14))
			else:
				var last: Vector3 = orig
				var cnt := 0
				for e in area(global_position + d * 4.5, 5.5):
					if Run.cur.layout.muro(global_position, e.global_position):
						continue
					Run.cur.call("scarica", last, e.center(), c, 1.25, 0.24)
					deal(e, 1.75, {"src": "atk", "type": "shadow", "kb": 2.5})
					last = e.center()
					cnt += 1
					if cnt >= 3:
						break
				if cnt == 0:
					Run.cur.call("scarica", orig, orig + d * 9.5, c, 1.2, 0.24)
				VFX.shake(0.24)
		relics.on_attack_step(self, i, d)
	gesto(i if i < 3 else 2, d, tempo, hit, 0.78, fn, 0.0, {"incanto_base":i})
	procs.fire("attack", {"src": "atk", "e": t, "pos": global_position, "dir": d})
