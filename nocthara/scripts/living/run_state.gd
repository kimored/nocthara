class_name RunState
## Stato serializzabile completo di una spedizione del Dungeon Vivente per salvataggio automatico tra le stanze e ripresa mobile/PC.
const FORMAT_VER := 1

static func pack(run) -> Dictionary:
	var p: Duellante = run.player
	var rooms_data := {}
	for r_id in run.state:
		var s: Dictionary = run.state[r_id]
		rooms_data[str(r_id)] = {
			"seen": bool(s.get("seen", false)),
			"cleared": bool(s.get("cleared", false)),
			"crollata": bool(s.get("crollata", false)),
			"doppio": bool(s.get("doppio", false)),
			"risorta": bool(s.get("risorta", false)),
			"premio_preso": bool(s.get("premio_preso", false)),
			"santuario_usato": bool(s.get("santuario_usato", false)),
			"segreta_aperta": bool(s.get("segreta_aperta", false)),
			"tipo": str(run.layout.rooms[r_id].tipo),
		}
	var blocked := []
	for c in run.sbarrati:
		if run.sbarrati[c]:
			blocked.append(int(c))
	var muts := {}
	for k in run.mutazioni:
		muts[str(k)] = str(run.mutazioni[k])
	return {
		"ver": FORMAT_VER,
		"seed": int(run.cfg.seed),
		"discipline": str(run.disciplina),
		"mago_elem": int(p.mago_elem),
		"load": Profile.d.load.duplicate(),
		"ult": str(Profile.d.ult),
		"ult_charge": float(p.ult_charge),
		"hp_ratio": clampf(p.hp / maxf(p.max_hp, 1.0), 0.15, 1.0),
		"shards": int(run.shards),
		"pot_hp": int(Profile.d.pot.hp),
		"room": int(run.room),
		"allerta": float(run.allerta),
		"sigilli": run.sigilli.duplicate(true),
		"secret_unlocked": bool(run.secret_unlocked),
		"blocked_cors": blocked,
		"mutazioni": muts,
		"rooms": rooms_data,
		"modifiers": p.modifiers.serialize(),
		"relics": p.relics.serialize(),
		"shop_bought": run.shop_bought.duplicate(),
		"stat": run.stat.duplicate(true),
		"storia": run.storia.duplicate(),
	}

static func is_valid_save(d: Dictionary) -> bool:
	return d is Dictionary and int(d.get("ver", 0)) == FORMAT_VER and d.has("seed") and d.has("discipline") and d.has("load")
