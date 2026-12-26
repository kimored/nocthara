class_name RelicSystem extends RefCounted
## Reliquie passive temporanee della spedizione: modificano realmente combattimento, schivate e dungeon.
var owned: Array[String] = []
var _skill_casts := 0
var _atk_steps := 0
var _room_vuln_t := 0.0
var _guaranteed_crit := false
var _recursing := false

func reset() -> void:
	owned.clear()
	_skill_casts = 0
	_atk_steps = 0
	_room_vuln_t = 0.0
	_guaranteed_crit = false
	_recursing = false

func serialize() -> Array:
	return owned.duplicate()

func deserialize(arr: Array) -> void:
	owned.clear()
	for id in arr:
		if LivingDB.relics().has(str(id)):
			owned.append(str(id))

func has_relic(id: String) -> bool:
	return id in owned

func add_relic(id: String, run = null) -> bool:
	if id in owned or not LivingDB.relics().has(id):
		return false
	owned.append(id)
	if run and id == "occhio_eclissi":
		if run.has_method("rivelare_segreta"):
			run.call("rivelare_segreta")
		if run.has_method("allarma"):
			run.call("allarma", 15.0)
	if run and run.has_method("_poteri"):
		run.call("_poteri")
	return true

func tick(dt: float) -> void:
	if _room_vuln_t > 0.0:
		_room_vuln_t = maxf(0.0, _room_vuln_t - dt)

func on_room_enter() -> void:
	if has_relic("velo_sicario"):
		_guaranteed_crit = true
	if has_relic("calice_cenere"):
		_room_vuln_t = 4.0

func consume_guaranteed_crit() -> bool:
	if _guaranteed_crit:
		_guaranteed_crit = false
		return true
	return false

func max_hp_mult() -> float:
	return 1.25 if has_relic("calice_cenere") else 1.0

func extra_dashes() -> int:
	return 1 if has_relic("calice_cenere") else 0

func potion_mult() -> float:
	return 0.65 if has_relic("lama_affamata") else 1.0

func incoming_dmg_mult() -> float:
	return 1.15 if (has_relic("calice_cenere") and _room_vuln_t > 0.0) else 1.0

func frenzy_mult() -> float:
	return 1.35 if has_relic("pietra_frenesia") else 1.0

func ult_charge_mult() -> float:
	return 1.25 if has_relic("pietra_frenesia") else 1.0

func elite_hp_mult() -> float:
	return 1.25 if has_relic("corona_dannati") else 1.0

func elite_shard_mult() -> float:
	return 1.65 if has_relic("corona_dannati") else 1.0

func on_dodge() -> void:
	if has_relic("velo_sicario"):
		_guaranteed_crit = true

func on_perfect_dodge(p: Player) -> void:
	if _recursing or not is_instance_valid(p):
		return
	var pool: CombatVfxPool = Run.cur.get("vfx_pool") if Run.cur else null
	_recursing = true
	if has_relic("cuore_tempesta"):
		var last := p.center()
		var cnt := 0
		for e in p.area(p.global_position, 7.2):
			if pool:
				pool.scarica(last, e.center(), Color("a460ff"), 1.1, 0.24)
			p.deal(e, 1.15, {"src": "relic", "type": "volt", "kb": 1.6})
			last = e.center()
			cnt += 1
			if cnt >= 4:
				break
		Audio.play("cast", p.global_position, 1.3)
	if has_relic("clessidra_spezzata"):
		VFX.at(2, VFX.ring.bind(p.global_position, 6.2, Color("ffd36a"), 0.34))
		for e in p.area(p.global_position, 6.2):
			e.add_status("slow", 2.5, {"v": 0.55})
		for k in p.cds.keys():
			if not k.begins_with("pot_"):
				p.cds[k] = maxf(0.0, float(p.cds[k]) - 1.2)
	if has_relic("sigillo_riflesso"):
		var near := p.nearest(p.global_position, 6.8)
		if near:
			var d := p.flat_to(near.global_position).normalized()
			VFX.at(2, VFX.slash.bind(p.center(), atan2(d.x, d.z), 4.0, 170, 0.25, false, Color("e4b0ff"), 0.24, 0.0, 1))
			if pool:
				pool.spada_spettrale(p.center(), d, 6.5, 0.22, 1.25)
			p.deal(near, 1.65, {"src": "relic", "type": "shadow", "crit": true, "kb": 3.5})
			Run.cur.popup(near.center() + Vector3(0, 1.3, 0), "CONTRATTACCO", Color("e4b0ff"), 1.05)
	_recursing = false

func on_skill_cast(p: Player, skill_id: String, dir: Vector3) -> void:
	if _recursing or not is_instance_valid(p):
		return
	_skill_casts += 1
	var pool: CombatVfxPool = Run.cur.get("vfx_pool") if Run.cur else null
	var d := dir.normalized() if dir.length() > 0.05 else p.aim
	_recursing = true
	if has_relic("specchio_ordine") and _skill_casts % 3 == 0:
		var origin := p.global_position
		p.get_tree().create_timer(0.28).timeout.connect(func():
			if not is_instance_valid(p) or p.dead or not Run.cur or Run.cur.over:
				return
			VFX.at(2, VFX.ghost.bind(p.rig, Color("c884ff"), 0.4, null, null, 0.52))
			VFX.at(2, VFX.ring.bind(origin + d * 2.5, 4.4, Color("c884ff"), 0.30))
			for e in p.area(origin + d * 2.5, 4.4):
				p.deal(e, 1.05, {"src": "relic_mirror", "type": "shadow", "kb": 1.6})
			Run.cur.popup(origin + Vector3(0, 1.6, 0), "ECO DELL'ORDINE", Color("c884ff"), 0.95))
	if has_relic("anello_ritorno") and _skill_casts % 2 == 0:
		var far_p: Vector3 = Run.cur.ray_floor(p.global_position, d, 7.0)
		p.get_tree().create_timer(0.32).timeout.connect(func():
			if not is_instance_valid(p) or p.dead or not Run.cur or Run.cur.over:
				return
			var bd := (p.global_position - far_p).normalized()
			Projectile.fire(p, far_p + Vector3.UP * 0.9, bd, {"kind": "blade", "spd": 25.0, "life": 0.42, "mult": 0.9, "pierce": true, "r": 0.8, "col": Color("68f0b8"), "src": "relic"})
			if pool:
				pool.lancia_shuriken(far_p + Vector3.UP * 0.9, bd, 7.5, 0.34, 0.9, 3.5))
	_recursing = false

func on_attack_step(p: Player, step_i: int, dir: Vector3) -> void:
	if _recursing or not is_instance_valid(p):
		return
	_atk_steps += 1
	if has_relic("braciere_eclissi") and (step_i == 3 or _atk_steps % 4 == 0):
		_recursing = true
		var bp := p.global_position + dir.normalized() * 2.2
		var pool: CombatVfxPool = Run.cur.get("vfx_pool") if Run.cur else null
		if pool:
			pool.fiamma_hades(bp, 1.25, 0.50)
		VFX.at(2, VFX.ring.bind(bp, 3.8, Color("ff6218"), 0.28))
		for e in p.area(bp, 3.8):
			p.deal(e, 0.85, {"src": "relic_fire", "type": "fire", "kb": 1.5})
		if p.has_method("add_ult_charge"):
			p.call("add_ult_charge", 12.0)
		_recursing = false

func on_kill(p: Player, e: Enemy) -> void:
	if not is_instance_valid(p) or not is_instance_valid(e):
		return
	if has_relic("lama_affamata") and p.flat_to(e.global_position).length() < 4.5:
		p.heal(p.max_hp * 0.06)
	if has_relic("corona_dannati") and e.elite != "":
		Drop.spawn({"orb": 1}, e.global_position)
