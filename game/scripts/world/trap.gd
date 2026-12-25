class_name Trap extends Node3D
## Trappola ciclica: spuntoni, vampa o vuoto. Preavviso sempre visibile, poi attivazione breve.
var kind: String
var t := 0.0
var phase := 0
var per := 3.2
var sp: Node3D
var hot := 0.0
var h := []
static func make(k: String, off: float) -> Trap:
	var n := Trap.new()
	n.kind = k
	n.t = 1.0 + off
	n.add_child(Mats.prop("spikebase", {"bright": 1.0 if k == "spikes" else .55}))
	if k == "spikes":
		n.sp = Mats.prop("spikes", {"occlude": 0.0})
		n.sp.position.y = -.85
		n.add_child(n.sp)
	return n
func _physics_process(dt: float) -> void:
	var p := Run.cur.player
	if global_position.distance_squared_to(p.global_position) > 500:
		return
	t -= dt
	hot -= dt
	if t <= 0:
		phase = (phase + 1) % 3
		match phase:
			1:
				t = .75
				h = VFX.tele(0, global_position, 0, 1.15, 0, .75, Color(1, .3, .05) if kind != "void" else Color(.7, .2, 1))
				if sp:
					create_tween().tween_property(sp, "position:y", -.62, .2)
			2:
				t = .7
				hot = .5 if kind != "spikes" else .25
				Audio.play("spikes" if sp else ("fire" if kind == "fire" else "blast"), global_position, 1.0)
				if sp:
					create_tween().tween_property(sp, "position:y", 0.0, .07)
				else:
					VFX.burst("fire" if kind == "fire" else "magic", global_position + Vector3.UP * .4, Vector3.UP, null, 1.4)
					VFX.light(global_position + Vector3.UP, Color(1, .45, .1) if kind == "fire" else Color(.6, .2, 1), 4, 6, .5)
			0:
				t = per - 1.45
				if sp:
					create_tween().tween_property(sp, "position:y", -.85, .4)
	if hot > 0:
		var d := p.flat_to(global_position)
		if maxf(absf(d.x), absf(d.z)) < 1.15 and p.inv <= 0:
			hot = 0
			p.take(Run.cur.trap_dmg(), global_position, {"lv": Run.cur.ml, "sure": true, "ground": true, "fx": {"fire": {"burn": 1}, "void": {"slow": .5}}.get(kind, {})})
		for e in Run.cur.enemies:
			if not e.is_boss and not e.dead and e.flat_to(global_position).length() < 1.1 and not e.has_meta("trap%d" % int(t * 0)):
				e.add_status("slow", .4, {"v": .3})
