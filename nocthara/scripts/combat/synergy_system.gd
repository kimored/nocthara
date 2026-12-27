class_name SynergySystem extends RefCounted
## Reazioni Elementali del Mago (Fuoco+Ghiaccio, Ghiaccio+Fulmine, Fuoco+Fulmine)
## e Sinergie Cross-Skill tra le abilità della stessa disciplina, con cooldown anti-ricorsione.
var clock:=0.0
var reactions_count := 0
var synergies_count := 0
var _recursing := false
var _cd: Dictionary = {}

func reset() -> void:
	reactions_count = 0
	synergies_count = 0
	_recursing = false
	_cd.clear()

func active_synergies(equipped: Array) -> Array:
	var out := []
	for s in LivingDB.synergies():
		var req: Array = s.skills
		if req.all(func(id): return id in equipped):
			out.append(s)
	return out

func synergy_hint_for_skill(skill_id: String, equipped: Array) -> Dictionary:
	for s in LivingDB.synergies():
		var req: Array = s.skills
		if skill_id in req:
			for other in req:
				if other != skill_id and other in equipped:
					return s
	return {}

func _can(key: String, min_cd: float) -> bool:
	var now := clock
	if now - float(_cd.get(key, -99.0)) < min_cd:
		return false
	_cd[key] = now
	return true

## Chiamato a ogni colpo inferto al nemico da un'abilità o attacco base elementale
func on_hit(p: Player, skill_id: String, e: Enemy, elem_override := "") -> void:
	if _recursing or not is_instance_valid(e) or e.dead:
		return
	var elem := elem_override if elem_override != "" else LivingDB.skill_element(skill_id)
	if elem in ["fuoco", "ghiaccio", "fulmine"]:
		_handle_elemental_reaction(p, e, elem)
	_handle_skill_synergies(p, skill_id, e)

func _handle_elemental_reaction(p: Player, e: Enemy, elem: String) -> void:
	var now := clock
	var prev_el: String = e.get_meta("liv_elem", "")
	var prev_t: float = float(e.get_meta("liv_elem_t", -99.0))
	e.set_meta("liv_elem", elem)
	e.set_meta("liv_elem_t", now)
	if prev_el == "" or prev_el == elem or now - prev_t > 5.0:
		return
	if not _can("react_%d" % e.get_instance_id(), 0.55):
		return
	e.set_meta("liv_elem", "")
	reactions_count += 1
	var pair := [prev_el, elem]
	pair.sort()
	var pool: CombatVfxPool = Run.cur.get("vfx_pool") if Run.cur else null
	_recursing = true
	if pair == ["fuoco", "ghiaccio"]:
		# SHOCK TERMICO: esplosione di vapore incandescente ad area!
		VFX.at(2, VFX.ring.bind(e.global_position, 5.2, Color("ff9a58"), 0.36))
		VFX.at(2, VFX.burst.bind("fire", e.center(), Vector3.UP, Color("ffd8a8"), 1.6))
		if pool:
			pool.fiamma_astra(e.global_position, 1.4, 0.55)
		Run.cur.popup(e.center() + Vector3(0, 1.4, 0), "SHOCK TERMICO", Color("ffb068"), 1.15)
		Audio.play("blast", e.global_position, 1.1)
		VFX.burst("smoke",e.center(),Vector3.UP,Color("d4ebff"),1.4)
		for other in p.area(e.global_position, 5.2):
			other.add_status("slow",2.5,{"v":.4,"fonte":"Vapore"})
			p.deal(other, 1.35, {"src": "reaction", "type": "fire", "kb": 3.0})
	elif pair == ["fulmine", "ghiaccio"]:
		# FRAMMENTAZIONE: schegge di ghiaccio + fulmini concatenati su 4 bersagli!
		VFX.at(2, VFX.ring.bind(e.global_position, 5.5, Color("70e4ff"), 0.34))
		VFX.at(2, VFX.burst.bind("shard", e.center(), Vector3.UP, Color("98f0ff"), 1.6))
		Run.cur.popup(e.center() + Vector3(0, 1.4, 0), "FRAMMENTAZIONE", Color("70e4ff"), 1.15)
		Audio.play("blast", e.global_position, 1.3)
		var last := e.center()
		var cnt := 0
		for other in p.area(e.global_position, 6.2):
			if pool:
				pool.scarica(last, other.center(), Color("98c8ff"), 1.05, 0.22)
				pool.cristallo_astra(other.global_position, 0.9, 0.5)
			p.deal(other, 1.25, {"src": "reaction", "type": "volt", "kb": 1.6})
			last = other.center()
			cnt += 1
			if cnt >= 4:
				break
	elif pair == ["fuoco", "fulmine"]:
		# SOVRACCARICO: detonazione esplosiva con stordimento!
		VFX.at(2, VFX.ring.bind(e.global_position, 5.6, Color("e878ff"), 0.38))
		VFX.at(2, VFX.fx.bind("blast", e.global_position, Vector3.FORWARD, 1.1))
		Run.cur.popup(e.center() + Vector3(0, 1.4, 0), "SOVRACCARICO", Color("ff80ff"), 1.15)
		Audio.play("blast", e.global_position, 0.92)
		VFX.shake(0.32)
		for other in p.area(e.global_position, 5.6):
			p.deal(other, 1.45, {"src": "reaction", "type": "volt", "kb": 5.5})
			other.stun(0.85)
	p.frenzy("precision", 8.0)
	if p.has_method("add_ult_charge"):
		p.call("add_ult_charge", 6.0)
	_recursing = false

func _handle_skill_synergies(p: Player, skill_id: String, e: Enemy) -> void:
	var now := clock
	var pool: CombatVfxPool = Run.cur.get("vfx_pool") if Run.cur else null
	# 1. Samurai: Taglio Iaido (kat0) -> marchia; Croce del Vuoto (kat9) -> detona i marchi!
	if skill_id == "kat0":
		e.set_meta("syn_kat_mark", now)
	elif skill_id == "kat9" and now - float(e.get_meta("syn_kat_mark", -99.0)) < 6.0:
		if _can("syn_kat_%d" % e.get_instance_id(), 0.45):
			e.set_meta("syn_kat_mark", -99.0)
			synergies_count += 1
			_recursing = true
			VFX.at(2, VFX.slash.bind(e.center(), randf() * TAU, 3.2, 180, 0.55, false, Color("f0c8ff"), 0.26, 0.0, 1))
			VFX.at(2, VFX.slash.bind(e.center(), randf() * TAU, 3.2, 180, -0.55, true, Color("c870ff"), 0.26, 0.0, 1))
			Run.cur.popup(e.center() + Vector3(0, 1.5, 0), "SIGILLO DETONATO", Color("e6a8ff"), 1.1)
			p.deal(e, 1.55, {"src": "synergy", "type": "shadow", "crit": true, "kb": 2.5})
			_recursing = false
	# 2. Berserker: Vortice (fal1) -> prepara; Ghigliottina (fal9) -> esecuzione elettrica potenziata!
	if skill_id == "fal1":
		e.set_meta("syn_fal_pull", now)
	elif skill_id == "fal9" and now - float(e.get_meta("syn_fal_pull", -99.0)) < 5.0:
		if _can("syn_fal_%d" % e.get_instance_id(), 0.45):
			e.set_meta("syn_fal_pull", -99.0)
			synergies_count += 1
			_recursing = true
			if pool:
				pool.scarica(e.global_position + Vector3.UP * 8.5, e.global_position, Color("d458ff"), 1.3, 0.28)
			Run.cur.popup(e.center() + Vector3(0, 1.5, 0), "SENTENZA ABISSO", Color("d458ff"), 1.15)
			p.deal(e, 1.65, {"src": "synergy", "type": "volt", "crit": true, "kb": 3.5})
			_recursing = false
	# 3. Shuriken: Rete Tagliente (shu8) -> prepara; Rimbalzo Letale (shu1) -> 3 lame extra dai fili!
	if skill_id == "shu8":
		e.set_meta("syn_shu_web", now)
	elif skill_id == "shu1" and now - float(e.get_meta("syn_shu_web", -99.0)) < 6.0:
		if _can("syn_shu", 0.55):
			e.set_meta("syn_shu_web", -99.0)
			synergies_count += 1
			_recursing = true
			Run.cur.popup(e.center() + Vector3(0, 1.5, 0), "TELA RIMBALZANTE", Color("ff68d8"), 1.1)
			for k in 3:
				var sd := Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0))
				Projectile.fire(p, e.center(), sd, {"kind": "blade", "spd": 26.0, "life": 0.4, "mult": 1.0, "pierce": true, "r": 0.65, "col": Color("ff68d8"), "src": "synergy"})
				if pool:
					pool.lancia_shuriken(e.center(), sd, 9.0, 0.35, 0.9, 3.5)
			_recursing = false
	# 4. Mago: Nova Glaciale (mag6) -> congela; Esplosione Solare (mag0) -> schegge incandescenti!
	if skill_id == "mag6":
		e.set_meta("syn_mag_ice", now)
	elif skill_id == "mag0" and now - float(e.get_meta("syn_mag_ice", -99.0)) < 5.5:
		if _can("syn_mag_%d" % e.get_instance_id(), 0.45):
			e.set_meta("syn_mag_ice", -99.0)
			synergies_count += 1
			_recursing = true
			VFX.at(2, VFX.ring.bind(e.global_position, 5.4, Color("ff9448"), 0.36))
			Run.cur.popup(e.center() + Vector3(0, 1.5, 0), "SUPERNOVA TERMICA", Color("ff9448"), 1.15)
			for other in p.area(e.global_position, 5.4):
				p.deal(other, 1.4, {"src": "synergy", "type": "fire", "kb": 3.0})
			_recursing = false
	# 5. Assassino: Veleno (venom) + Taglio Lampo (flashcut) -> detonazione tossica!
	if skill_id == "venom":
		e.set_meta("syn_pug_ven", now)
	elif skill_id == "flashcut" and (now - float(e.get_meta("syn_pug_ven", -99.0)) < 6.0 or e.st.has("poison")):
		if _can("syn_pug_%d" % e.get_instance_id(), 0.45):
			e.set_meta("syn_pug_ven", -99.0)
			synergies_count += 1
			_recursing = true
			VFX.at(2, VFX.ring.bind(e.global_position, 4.6, Color("74ff48"), 0.34))
			VFX.at(2, VFX.burst.bind("poison", e.center(), Vector3.UP, Color("74ff48"), 1.6))
			Run.cur.popup(e.center() + Vector3(0, 1.5, 0), "DETONAZIONE TOSSICA", Color("74ff48"), 1.1)
			for other in p.area(e.global_position, 4.6):
				p.deal(other, 1.4, {"src": "synergy", "type": "poison", "kb": 2.0})
			_recursing = false
