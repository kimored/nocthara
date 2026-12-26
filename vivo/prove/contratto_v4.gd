extends Node
## Prova senza caricare modelli: dati e composizione, non combattimento o prestazioni.
const Vivo := preload("res://vivo.gd")
const Discipline := preload("res://scripts/vivo/disciplina.gd")
const Tecniche := preload("res://scripts/vivo/tecniche.gd")
func _ready() -> void:
	var r := Vivo.new()
	var f := Tecniche.new(r)
	var forme := {}
	var cnt := 0
	var errori := 0
	for stile in Discipline.STILI:
		r.disciplina = stile
		for id in Tecniche.FORME:
			var forma := f.forma(id)
			if forme.has(forma.n) or not forma.has("rng") or not forma.has("cd") or not forma.has("aim"):
				errori += 1
			forme[forma.n] = true
			for e in Tecniche.ESSENZE:
				for c in Tecniche.COMP:
					f.T = [{"f": id, "e": e, "c": c, "k": 1.0, "cd": 1.0}]
					var carta := f.carta({"tipo": "f", "i": 0, "id": id})
					if not f.completa(0) or not f.nome(0).begins_with(forma.n) or f.frase(0).is_empty() or carta.t != forma.n or f.raggio(0) <= 0 or f.potenza(0) <= 0:
						errori += 1
					cnt += 1
	print("V4 CONTRATTO: ", forme.size(), " forme, ", cnt, " combinazioni, ", errori, " errori")
	r.free()
	get_tree().quit(1 if errori or cnt != 240 or forme.size() != 12 else 0)
