class_name SkillModifierSystem extends RefCounted
## Forgia delle Tecniche: applica Essenze, Comportamenti e Mutazioni Leggendarie
## sopra le 61 abilità reali senza sostituirle, cambiando traiettoria, forma, tempismo e VFX.
var mods: Dictionary = {}  ## skill_id -> {essence, behavior, mutation, level}
var _recursing := false
var _cd: Dictionary = {}  ## chiave -> timestamp ultimo trigger

func reset() -> void:
	mods.clear()
	_cd.clear()
	_recursing = false

func serialize() -> Dictionary:
	return mods.duplicate(true)

func deserialize(d: Dictionary) -> void:
	mods = d.duplicate(true)
	# Conserva livello e mutazione delle vecchie discese, converti le infusioni fuori classe.
	for sid in mods:
		var arma:=LivingDB.arma_di(sid)
		if arma=="": continue
		var m:Dictionary=mods[sid]
		var pool:Array=LivingDB.INFUSIONI[arma]
		if m.get("essence","")!="" and m.essence not in pool: m.essence=pool[0]
		if m.get("behavior","")!="" and m.behavior not in LivingDB.STILI[arma]:
			m.behavior=LivingDB.compatible_behaviors(sid)[0]
	_cd.clear()

func get_mod(skill_id: String) -> Dictionary:
	return mods.get(skill_id, {"essence": "", "behavior": "", "mutation": "", "level": 0})

func set_essence(skill_id: String, ess: String) -> void:
	if ess!="" and ess not in LivingDB.INFUSIONI.get(LivingDB.arma_di(skill_id),[]): return
	var m := get_mod(skill_id).duplicate()
	m.essence = ess
	mods[skill_id] = m

func set_behavior(skill_id: String, beh: String) -> void:
	if beh!="" and beh not in LivingDB.compatible_behaviors(skill_id): return
	var m := get_mod(skill_id).duplicate()
	m.behavior = beh
	mods[skill_id] = m

func set_mutation(skill_id: String, mut_id: String) -> void:
	var md: Dictionary = LivingDB.mutations().get(mut_id, {})
	if md.is_empty() or md.skill!=skill_id:
		return
	var m := get_mod(skill_id).duplicate()
	m.mutation = mut_id
	if m.essence == "":
		m.essence = md.get("essence", "")
	if m.behavior == "":
		m.behavior = md.get("behavior", "")
	m.level = maxi(int(m.level), 1)
	mods[skill_id] = m

func upgrade_level(skill_id: String) -> void:
	var m := get_mod(skill_id).duplicate()
	m.level = int(m.level) + 1
	mods[skill_id] = m

func dmg_bonus(skill_id: String) -> float:
	var m := get_mod(skill_id)
	var b := 1.0 + 0.14 * float(m.level)
	if m.mutation != "":
		b += 0.18
	if m.essence in ["ombra","acciaio"]:
		b += 0.12
	return b

func cd_mult(skill_id: String) -> float:
	var m := get_mod(skill_id)
	return maxf(0.60, (1.0 - 0.05 * float(m.level)) * (.9 if m.essence=="vento" else 1.0))

func display_title(skill_id: String, base_name: String) -> String:
	var m := get_mod(skill_id)
	if m.mutation != "":
		var mut: Dictionary = LivingDB.mutations().get(m.mutation, {})
		if not mut.is_empty():
			return "%s · %s" % [base_name, mut.name]
	var parts := []
	if m.essence != "":
		parts.append(LivingDB.essences().get(m.essence, {}).get("name", ""))
	if m.behavior != "":
		parts.append(LivingDB.behaviors().get(m.behavior, {}).get("name", ""))
	if parts.is_empty():
		return base_name + (" +%d" % int(m.level) if int(m.level) > 0 else "")
	return "%s (%s)" % [base_name, " · ".join(parts)]

func _can_fire(key: String, min_cd: float) -> bool:
	var now := float(Time.get_ticks_msec()) * 0.001
	if now - float(_cd.get(key, -99.0)) < min_cd:
		return false
	_cd[key] = now
	return true

func _defer(p: Player, delay: float, fn: Callable) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	p.get_tree().create_timer(delay).timeout.connect(func():
		if is_instance_valid(p) and not p.dead and Run.cur and not Run.cur.over:
			fn.call())

func on_cast(p: Player, skill_id: String, dir: Vector3) -> void:
	if _recursing or not mods.has(skill_id):
		return
	var m: Dictionary = mods[skill_id]
	var origin: Vector3 = p.global_position
	var d: Vector3 = dir.normalized() if dir.length() > 0.05 else p.aim
	var ess: String = m.get("essence", "")
	var beh: String = m.get("behavior", "")
	var mut: String = m.get("mutation", "")
	var col := Color(LivingDB.essences().get(ess, {}).get("color", "d48aff")) if ess != "" else p.trail_col()
	var pool: CombatVfxPool = Run.cur.get("vfx_pool") if Run.cur else null

	# ---- 1. MUTAZIONI LEGGENDARIE DEDICATE (trasformano visivamente e meccanicamente la skill!) ----
	if mut != "" and _can_fire("mut_" + mut, 0.35):
		_recursing = true
		match mut:
			"mut_iaido_x":
				# Ombra al punto di partenza ripete Taglio Iaido da direzione opposta formando una X luminosa!
				var end_pos: Vector3 = Run.cur.ray_floor(origin, d, 7.2)
				var side := Vector3(-d.z, 0, d.x)
				var p1: Vector3 = end_pos + side * 3.4 - d * 3.4
				var p2: Vector3 = origin - side * 3.4 + d * 3.4
				_defer(p, 0.28, func():
					var cross_d := (p2 - p1).normalized()
					VFX.at(2, VFX.beam.bind(p1 + Vector3.UP, p2 + Vector3.UP, 0.62, Color("f0c4ff"), 0.34))
					VFX.at(2, VFX.scar.bind((p1 + p2) * 0.5, atan2(cross_d.x, cross_d.z), 7.8, Color("d478ff"), 0.8, 0.45))
					if pool:
						pool.spada_spettrale(p1 + Vector3.UP, cross_d, 8.2, 0.24, 1.45)
					for e in p.area((p1 + p2) * 0.5, 4.5):
						if not Run.cur.layout.muro(origin, e.global_position):
							p.deal(e, 1.65, {"src": skill_id, "type": "shadow", "kb": 2.4})
							VFX.at(2, VFX.flare.bind(e.center(), 1.3, Color("f5e0ff"), 0.16))
					Audio.play("flash", (p1 + p2) * 0.5, 1.32))
			"mut_spade_ghiaccio":
				# Mille Spade genera cristalli sui nemici colpiti che poi esplodono
				_defer(p, 0.55, func():
					for e in p.area(p.global_position, 7.5):
						if pool:
							pool.cristallo_astra(e.global_position, 1.15, 0.72)
						p.deal(e, 1.15, {"src": skill_id, "type": "ice", "kb": 1.6})
						e.add_status("slow", 2.0, {"v": 0.45})
					VFX.at(2, VFX.ring.bind(p.global_position, 7.2, Color("48d8ff"), 0.36))
					Audio.play("blast", p.global_position, 1.25))
			"mut_raffica_catena":
				_defer(p, 0.25, func():
					var last := p.center()
					var cnt := 0
					for e in p.area(origin + d * 4.5, 6.2):
						if pool:
							pool.scarica(last, e.center(), Color("c070ff"), 1.05, 0.24)
						p.deal(e, 0.95, {"src": skill_id, "type": "volt", "kb": 1.2})
						last = e.center()
						cnt += 1
						if cnt >= 4:
							break)
			"mut_boom_fulmine":
				# Falce Boomerang scarica fulmini lungo il volo ed esplode elettricamente al ritorno
				for k in 3:
					var delay_k := 0.20 + k * 0.22
					var dist_k := 4.5 if k < 2 else 1.2
					_defer(p, delay_k, func():
						var ctr: Vector3 = p.global_position + d * dist_k
						if k == 2:
							VFX.at(2, VFX.ring.bind(p.global_position, 5.2, Color("c858ff"), 0.34))
							Audio.play("blast", p.global_position, 1.15)
						var n := 0
						for e in p.area(ctr, 5.2):
							if pool:
								pool.scarica(ctr + Vector3.UP, e.center(), Color("c858ff"), 1.0, 0.22)
							p.deal(e, 1.1 if k == 2 else 0.72, {"src": skill_id, "type": "volt", "kb": 2.4 if k == 2 else 0.8})
							n += 1
							if n >= 4:
								break)
			"mut_vortice_sangue":
				if pool:
					pool.add_zone(origin, 4.8, 3.2, 0.65, Color("ff4678"), "blood", func(zp: Vector3, zr: float):
						var hit_any := 0
						for e in p.area(zp, zr):
							p.deal(e, 0.55, {"src": skill_id, "type": "bleed", "kb": 0.5})
							hit_any += 1
						if hit_any > 0:
							p.heal(p.max_hp * 0.025 * mini(hit_any, 3)))
			"mut_balzo_fuoco":
				_defer(p, 0.36, func():
					var land: Vector3 = p.global_position
					for k in 3:
						var sp := land + Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0)) * 2.1
						if pool:
							pool.fiamma_astra(sp, 1.45, 0.85)
					if pool:
						pool.add_zone(land, 4.4, 3.0, 0.6, Color("ff6218"), "sun", func(zp: Vector3, zr: float):
							for e in p.area(zp, zr):
								p.deal(e, 0.6, {"src": skill_id, "type": "fire", "kb": 0.4})))
			"mut_fuma_dividi":
				# Alla distanza massima Fuma Gigante si spacca in 3 shuriken divergenti!
				_defer(p, 0.38, func():
					var split_p: Vector3 = Run.cur.ray_floor(origin, d, 8.2) + Vector3.UP * 0.9
					VFX.at(2, VFX.flare.bind(split_p, 1.6, Color("ff68e0"), 0.22))
					for ang in [-0.45, 0.0, 0.45]:
						var sd := d.rotated(Vector3.UP, ang)
						Projectile.fire(p, split_p, sd, {"kind": "blade", "spd": 26.0, "life": 0.45, "mult": 1.15, "pierce": true, "r": 0.72, "col": Color("ff68e0"), "src": skill_id})
						if pool:
							pool.lancia_shuriken(split_p, sd, 10.5, 0.40, 1.1, 4.0)
					Audio.play("throw", split_p, 1.35))
			"mut_rete_ritorno":
				_defer(p, 0.36, func():
					var ctr: Vector3 = Run.cur.ray_floor(origin, d, 5.2)
					VFX.at(2, VFX.ring.bind(ctr, 5.4, Color("d478ff"), 0.32))
					for e in p.area(ctr, 5.4):
						if not e.is_boss:
							e.knock = (ctr - e.global_position).limit_length(1.0) * 9.0
						p.deal(e, 1.25, {"src": skill_id, "type": "shadow", "kb": 0.0})
					Audio.play("blast", ctr, 1.2))
			"mut_solare_sole":
				# Sole Prigioniero: piccolo sole incandescente che attrae nemici e pulsa fuoco per 3.6s!
				_defer(p, 0.28, func():
					var target_p: Vector3 = Run.cur.ray_floor(origin, d, 6.2)
					if pool:
						pool.fiamma_astra(target_p, 1.85, 0.9)
						pool.add_zone(target_p, 4.8, 3.6, 0.65, Color("ff6218"), "sun", func(zp: Vector3, zr: float):
							VFX.at(2, VFX.ring.bind(zp, zr, Color("ff7828"), 0.26))
							for e in p.area(zp, zr):
								if not e.is_boss:
									e.knock = (zp - e.global_position).limit_length(1.0) * 4.5
								p.deal(e, 0.75, {"src": skill_id, "type": "fire", "kb": 0.0})))
			"mut_lance_rimbalzo":
				_defer(p, 0.32, func():
					var hits := p.area(origin + d * 4.8, 6.0)
					for k in mini(hits.size(), 3):
						var e: Enemy = hits[k]
						if pool:
							pool.cristallo_astra(e.global_position, 1.0, 0.65)
						p.deal(e, 0.95, {"src": skill_id, "type": "ice", "kb": 1.2}))
			"mut_catena_tempesta":
				_defer(p, 0.28, func():
					var hits := p.area(origin + d * 4.5, 7.0)
					for k in mini(hits.size(), 4):
						var e: Enemy = hits[k]
						if pool:
							pool.scarica(e.global_position + Vector3.UP * 8.5, e.global_position, Color("c468ff"), 1.2, 0.26)
						VFX.at(2, VFX.ring.bind(e.global_position, 2.4, Color("c468ff"), 0.24))
						p.deal(e, 1.1, {"src": skill_id, "type": "volt", "kb": 1.6}))
			"mut_passo_veleno":
				# Sagoma velenosa sul punto di partenza che esplode in una nube tossica!
				VFX.at(2, VFX.ghost.bind(p.rig, Color("74ff48"), 0.6, null, null, 0.55))
				_defer(p, 0.55, func():
					VFX.at(2, VFX.ring.bind(origin, 4.6, Color("74ff48"), 0.36))
					VFX.at(2, VFX.burst.bind("poison", origin + Vector3.UP * 0.4, Vector3.UP, Color("74ff48"), 1.8))
					Audio.play("blast", origin, 1.12)
					for e in p.area(origin, 4.6):
						p.deal(e, 1.45, {"src": skill_id, "type": "poison", "kb": 2.0})
						e.add_status("poison", 3.5, {"dps": p.s.atk * 0.45}))
			"mut_danza_vuoto":
				VFX.at(2, VFX.ring.bind(origin, 6.0, Color("c878ff"), 0.34))
				for e in p.area(origin, 6.0):
					if not e.is_boss:
						e.knock = (origin - e.global_position).limit_length(1.0) * 10.0
			"mut_eclissi_ombra":
				_defer(p, 0.85, func():
					var cp: Vector3 = p.global_position
					VFX.at(2, VFX.ring.bind(cp, 6.8, Color("e088ff"), 0.42))
					VFX.at(2, VFX.fx.bind("eclipse_end", cp, d, 1.1))
					Audio.play("blast", cp, 0.95)
					for e in p.area(cp, 6.8):
						p.deal(e, 1.8, {"src": skill_id, "type": "shadow", "kb": 4.0}))
		_recursing = false
		return

	# ---- 2. COMPORTAMENTI GENERALI DELLA FORGIA ----
	if beh == "" or not _can_fire("beh_" + skill_id, 0.30):
		return
	_recursing = true
	match beh:
		"duplicazione":
			_defer(p, 0.32, func():
				var ctr: Vector3 = origin + d * 2.8
				VFX.at(2, VFX.ghost.bind(p.rig, col, 0.34, null, null, 0.48))
				VFX.at(2, VFX.slash.bind(ctr + Vector3.UP, atan2(d.x, d.z), 3.6, 170, 0.35, true, col, 0.24, 0.0, 1))
				for e in p.area(ctr, 3.8):
					p.deal(e, 0.85, {"src": skill_id, "type": "shadow", "kb": 1.6}))
		"inseguimento":
			for k in 2:
				var near := p.nearest(origin + d * 2.0, 10.5, Vector3.ZERO)
				var td := p.flat_to(near.global_position).normalized() if near else d.rotated(Vector3.UP, (k * 2 - 1) * 0.25)
				Projectile.fire(p, p.center() + td * 0.5, td, {"kind": "blade", "spd": 22.0, "life": 0.55, "mult": 0.72, "pierce": false, "r": 0.65, "col": col, "src": skill_id})
				if pool:
					pool.spada_spettrale(p.center() + td * 0.4, td, 8.5, 0.30, 0.85)
		"detonazione":
			var boom_p: Vector3 = Run.cur.ray_floor(origin, d, 4.2)
			_defer(p, 0.45, func():
				VFX.at(2, VFX.ring.bind(boom_p, 4.2, col, 0.32))
				VFX.at(2, VFX.burst.bind("magic", boom_p + Vector3.UP * 0.4, Vector3.UP, col, 1.3))
				Audio.play("blast", boom_p, 1.2)
				for e in p.area(boom_p, 4.2):
					p.deal(e, 0.95, {"src": skill_id, "type": "shadow", "kb": 2.2}))
		"persistenza":
			var zp0: Vector3 = Run.cur.ray_floor(origin, d, 3.5)
			if pool:
				pool.add_zone(zp0, 3.8, 3.5, 0.70, col, "sun" if ess == "fuoco" else ("ice" if ess == "ghiaccio" else "void"), func(zp: Vector3, zr: float):
					for e in p.area(zp, zr):
						p.deal(e, 0.52, {"src": skill_id, "type": "shadow", "kb": 0.3}))
		"rimbalzo":
			_defer(p, 0.22, func():
				var hits := p.area(origin + d * 4.0, 6.5)
				var last := p.center()
				for k in mini(hits.size(), 3):
					var e: Enemy = hits[k]
					if pool:
						pool.scarica(last, e.center(), col, 0.75, 0.18)
					p.deal(e, 0.65, {"src": skill_id, "type": "phys", "kb": 1.0})
					last = e.center())
		"ritorno":
			var far_p: Vector3 = Run.cur.ray_floor(origin, d, 6.8)
			_defer(p, 0.40, func():
				var back_d := (p.global_position - far_p).normalized()
				Projectile.fire(p, far_p + Vector3.UP * 0.9, back_d, {"kind": "blade", "spd": 25.0, "life": 0.42, "mult": 0.95, "pierce": true, "r": 0.9, "col": col, "src": skill_id})
				if pool:
					pool.lancia_shuriken(far_p + Vector3.UP * 0.9, back_d, 7.5, 0.36, 0.95, 3.5))
		"divisione":
			var mid_p: Vector3 = Run.cur.ray_floor(origin, d, 5.2) + Vector3.UP * 0.9
			_defer(p, 0.32, func():
				for ang in [-0.42, 0.0, 0.42]:
					var sd := d.rotated(Vector3.UP, ang)
					Projectile.fire(p, mid_p, sd, {"kind": "blade", "spd": 23.0, "life": 0.38, "mult": 0.72, "pierce": false, "r": 0.6, "col": col, "src": skill_id})
					if pool:
						pool.lancia_shuriken(mid_p, sd, 8.0, 0.35, 0.8, 3.0))
		"risucchio":
			var pull_p: Vector3 = Run.cur.ray_floor(origin, d, 3.2)
			VFX.at(2, VFX.ring.bind(pull_p, 5.5, col, 0.30))
			for e in p.area(pull_p, 5.5):
				if not e.is_boss:
					e.knock = (pull_p - e.global_position).limit_length(1.0) * 8.5
	_recursing = false

func on_hit(p: Player, skill_id: String, e: Enemy, dmg: float) -> void:
	if _recursing or not mods.has(skill_id) or not is_instance_valid(e) or e.dead:
		return
	var ess: String = mods[skill_id].get("essence", "")
	if ess == "" or not _can_fire("ess_%s_%d" % [ess, e.get_instance_id()], 0.25):
		return
	var pool: CombatVfxPool = Run.cur.get("vfx_pool") if Run.cur else null
	_recursing = true
	match ess:
		"veleno":
			e.add_status("poison", 3.5, {"dps": maxf(dmg * 0.22, p.s.atk * 0.32)})
		"sangue":
			e.add_status("bleed", 3.0, {"dps": maxf(dmg * 0.25, p.s.atk * 0.35)})
			if _can_fire("blood_heal", 0.5):
				p.heal(p.max_hp * 0.03)
		"fuoco":
			if pool:
				pool.fiamma_astra(e.global_position, 0.85, 0.42)
			e.add_status("burn", 3.0, {"dps": maxf(dmg * 0.22, p.s.atk * 0.32)})
		"ghiaccio":
			e.add_status("slow", 2.4, {"v": 0.45})
			if pool:
				pool.cristallo_astra(e.global_position, 0.72, 0.48)
		"spine":
			e.add_status("bleed",3.0,{"dps":maxf(dmg*.18,p.s.atk*.28)})
		"filo":
			e.add_status("slow",2.0,{"v":.35})
		"fulmine","tempesta":
			var cnt := 0
			for other in p.area(e.global_position, 5.0):
				if other == e or other.dead:
					continue
				if pool:
					pool.scarica(e.center(), other.center(), Color("b848ff"), 0.85, 0.18)
				p.deal(other, 0.45, {"src": "forgia_ess", "type": "volt", "kb": 0.4})
				cnt += 1
				if cnt >= 2:
					break
		"vuoto":
			for other in p.area(e.global_position, 4.5):
				if other != e and not other.is_boss:
					other.knock = (e.global_position - other.global_position).limit_length(1.0) * 5.0
	_recursing = false

func on_kill(p: Player, skill_id: String, e: Enemy) -> void:
	if _recursing or not mods.has(skill_id):
		return
	var m: Dictionary = mods[skill_id]
	if m.get("behavior", "") == "catena" or m.get("essence", "") == "veleno":
		if not _can_fire("kill_" + skill_id, 0.25):
			return
		_recursing = true
		var col := Color("74ff48") if m.get("essence", "") == "veleno" else Color("c870ff")
		VFX.at(2, VFX.ring.bind(e.global_position, 4.2, col, 0.30))
		VFX.at(2, VFX.burst.bind("magic", e.center(), Vector3.UP, col, 1.2))
		for other in p.area(e.global_position, 4.2):
			if other != e and not other.dead:
				p.deal(other, 0.85, {"src": "forgia_chain", "type": "shadow", "kb": 1.8})
		_recursing = false
