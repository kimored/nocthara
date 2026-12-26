class_name LivingInteractables
## Oggetti interattivi 3D del Dungeon Vivente: Altare Forgia, Premio stanza, Mercante, Santuario, Forziere Segreto e Altare Corrotto (obiettivo).

class Altare extends Usable:
	var role := "premio"  ## "forgia" | "premio" | "mercante" | "santuario" | "segreta"

	static func crea(p: Vector3, rm: int, r_kind: String) -> Usable:
		var u := Altare.new()
		u.kind = "ritual"
		u.room = rm
		u.role = r_kind
		u.reach = 2.8
		var prop_name := "altar"
		var col := Color(1.0, 0.72, 0.30)
		match r_kind:
			"forgia":
				prop_name = "altar"
				col = Color(1.0, 0.65, 0.25)
			"mercante":
				prop_name = "statue"
				col = Color(0.95, 0.82, 0.35)
			"santuario":
				prop_name = "shrine"
				col = Color(0.45, 0.85, 1.0)
			"segreta":
				prop_name = "chest_rare_base"
				col = Color(0.85, 0.45, 1.0)
			_:
				prop_name = "altar"
				col = Color(0.85, 0.60, 1.0)
		u.add_child(Mats.prop(prop_name))
		u._lamp(col, 2.6)
		u.position = Vector3(p.x, 0, p.z)
		u.rotation.y = PI / 4
		var b := StaticBody3D.new()
		b.collision_layer = 1
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(1.5, 1.4, 1.1)
		c.shape = s
		c.position.y = 0.7
		b.add_child(c)
		u.add_child(b)
		return u

	func label() -> String:
		match role:
			"forgia": return "Forgia delle Tecniche"
			"mercante": return "Mercante dell'Ombra"
			"santuario": return "Santuario Muto"
			"segreta": return "Reliquiario Segreto"
		return "Riscatta ricompensa"

	func use() -> void:
		if used:
			return
		Run.cur.player.rig.action("interact", 1.3)
		Audio.play("shrine", global_position)
		match role:
			"forgia":
				Run.cur.call("apri_forgia")
			"mercante":
				Run.cur.call("apri_mercante")
			"santuario":
				Run.cur.call("apri_santuario", self)
			"segreta":
				Run.cur.call("apri_segreta", self)
			_:
				Run.cur.call("premio", self)

	func spegni() -> void:
		used = true
		if lamp:
			lamp.light_energy = 0.18
