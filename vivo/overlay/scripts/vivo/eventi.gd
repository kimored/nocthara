extends Procs
## Le reazioni di Nocthara funzionano come prima; in piu' ogni colpo di una tecnica arriva alla forgia.
func fire(ev: String, c := {}) -> void:
	super(ev, c)
	if ev != "hit":
		return
	var r := Run.cur
	if not is_instance_valid(r) or not r.get("forgia"):
		return
	for x: String in c.get("via", []):
		if x.begins_with("tec"):
			r.forgia.colpo(int(x.substr(3)), c.e)
		elif x.begins_with("vial_"):
			var ultimo: int = int(x.substr(5))
			if ultimo > int(r.get_meta("ultimo_vial", 0)):
				r.set_meta("ultimo_vial", ultimo)
				r.vial(c.e.global_position)
		elif x.begins_with("ess_") and x.length() > 4 and not c.e.dead:
			r.forgia.essenza(c.e, x.substr(4), {"saette": 3, "ombre": 4, "cura": 4}, 0.5)
