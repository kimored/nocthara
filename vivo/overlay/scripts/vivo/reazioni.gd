extends Procs
## Le reazioni di Nocthara funzionano come prima; in piu' ogni evento del giocatore arriva alla forgia.
func fire(ev: String, c := {}) -> void:
	super(ev, c)
	var r := Run.cur
	if int(c.get("d", 0)) > 0 or not is_instance_valid(r) or not r.get("forgia"):
		return
	var e: Enemy = c.get("e")
	var pos: Vector3 = c.get("pos", p.global_position)
	match ev:
		"combo":
			if e:
				r.forgia.evento("quarto", pos, p.aim, e)
		"dash":
			r.forgia.evento("scatto", pos, p.aim)
		"perfect":
			r.forgia.evento("perfetta", pos, p.aim)
		"skill":
			r.forgia.evento("abilita", pos, p.aim)
		"back":
			if c.get("src", "") in ["atk", "dash_atk", "shadowstep", "flashcut", "knives", "chain"]:
				r.forgia.evento("spalle", pos, p.aim, e)
