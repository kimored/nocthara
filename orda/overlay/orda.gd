extends Run

const CARDS:= [
	["Eco del passo", "Schivata perfetta\nEvoca una copia per 2 s"],
	["Fiala rotta", "Quarto colpo a segno\nLascia veleno per 3 s"],
	["Filo teso", "Scatta tra i nemici\nLa scia ferisce per 2 s"],
	["Ago verde", "Dopo lo scatto\nIl primo colpo avvelena"]
]
const BENCH_DURATION := 40.0
const BENCH_TARGETS := [24, 24, 24, 24]
const BENCH_LABELS := ["A1 V13", "B1 LOD", "B2 LOD", "A2 V13"]
const BENCH_SCALES := [0.65, 0.65, 0.65, 0.65]
const BENCH_TICKS := [60, 60, 60, 60]
const GOALS:= ["Elimina 12 guardie", "Abbatti l'arciere prima del terzo tiro", "Schiva 2 colpi del colosso"]
var reserves:= {"skeleton": [], "archer": [], "golem": []}
var pool_count:= 0
var activations:= 0
var spawn_max_ms:= 0.0
var spawn_frame_peak:= 0.0
var last_spawn:= -10.0
var pending_guards:= 0
var next_spawn_at:= 0.0
var stage:= 0
var strikes:= 0
var dodge_started:= -5.0
var elapsed:= 0.0
var next_group:= 0.0
var focus_enemy: Enemy
var shots:= 0
var avoided:= 0
var goals:= 0
var success:= false
var playing:= false
var realtime:= 0.0
var fps_window:= 0.0
var fps_samples:= 0
var hint_clock:= 0.0
var suggested:= ""
var adaptive_scale:= -1.0
var measure_t:= 0.0
var wall_last_us := 0
var measured_frames := 0
var measured_physics := 0
var samples_enemy_ms := 0.0
var samples_anim_ms := 0.0
var timing_samples := 0
var gpu_recent_ms := 0.0
var measured_hz := 0.0
var scale_cooldown := 0.0
var scale_overload := 0
var scale_headroom := 0
var cpu_render_sum:= 0.0
var gpu_render_sum:= 0.0
var process_sum:= 0.0
var phys_sum:= 0.0
var render_samples:= 0
var tri_peak:= 0
var draw_peak:= 0
var resting:= false
var special_spawned:= false
var powers:= []
var frames: Array[float] = []
var high:= 0.0
var empty:= 0
var perfects:= 0
var smoke_time:= -10.0
var reward_time:= -10.0
var venom:= false
var spawn_rng:= RandomNumberGenerator.new()
var overlay: Control
var panel: ColorRect
var offer:= []
var test_clock:= 0.0
var test_step:= 0
var test:= "--orda-test" in OS.get_cmdline_user_args() and OS.has_feature("editor")
var tally:= {}
var next_text:= 0.0
var report:= ""
var cue:= ""
var cue_until:= 0.0
var benchmark := true
var bench_phase := 0
var bench_frames: Array = [[], [], [], []]
var bench_peak := [0, 0, 0, 0]
var bench_slow := 0
var bench_spawn_frames: Array[float] = []
var bench_other_frames: Array[float] = []
var last_spawn_wall := -10000000
var pipe_base := Vector2i.ZERO
var warm_ms := 0.0
var warm_pipe := Vector2i.ZERO
var v6_hud_clock := 0.0
var v6_probe_clock := 0.0
var v6_phys_peak := 0.0
var v6_gpu_peak := 0.0
var v6_hz_max := 0.0
var v6_pause_reset := false
var phase_spawn_peak := 0.0
var v8_gpu: Array = [[],[],[],[]]
var v10_hz: Array = [[],[],[],[]]
var v10_120 := [0,0,0,0]
var v13_status: Array = [[],[],[],[]]
var v13_headroom := [-1.0,-1.0,-1.0,-1.0]
var v13_start := -1
var v13_save := -1
var v13_thermal_clock := 0.0
# Original material, rig, weights, effects and settings stay the same in A and B.
var v14_meshes := {}
var v14_mesh_variants: Array = []
var v14_tri: Array = [[],[],[],[]]
var v14_draw: Array = [[],[],[],[]]
var v14_base_tri := 0
var v14_lod_tri := 0
var v11_materials: Array = []
var v11_cache := {}
var v8_phys: Array = [[],[],[],[]]
var v8_render: Array = [[],[],[],[]]
var v8_process: Array = [[],[],[],[]]
var v8_mobs: Array = [[],[],[],[]]
var v8_steps := [0,0,0,0]
var v8_hits := [0,0,0,0]
var v8_prev_kills := 0
var v8_current := -1
var v8_phase_elapsed := 0.0
var v8_measure := false
var v8_next_skill := 0
var v8_skill_times := [2.4,4.0,5.6,7.2,8.5]
var v8_skill_names := ["skill1","skill2","skill3","ult","dodge"]
var v8_start_us := 0
var v8_baseline_ticks := 60
var v8_baseline_scale := 0.73
var v8_probe := 0.0
var v8_count_total := 0
var v8_stall := [0,0,0,0]


func prepare_pool() -> void:
	player.control = false
	for k in reserves:
		var count:= 44 if k == "skeleton" else 1
		for i in count:
			var e:= Enemy.new()
			e.setup(k, ml)
			e.position = player.position + Vector3(0, 0, -2)
			add_child(e)
			e.set_meta("orda_base", [e.max_hp, e.dmg, e.poise])
			e.died.connect(_on_kill)
			e.dead = true
			e.collision_layer = 0
			e.collision_mask = 0
			e.process_mode = Node.PROCESS_MODE_DISABLED
			if i == 0:
				e.rig.ap.advance(0)
				await get_tree().process_frame
				await get_tree().process_frame
			if Settings.mobile:
				for mesh in e.rig.meshes:
					mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			release_enemy(e, true)
			pool_count += 1
			if i % 2 == 0: await get_tree().process_frame
		for action in ["alert", "attack", "death"]:
			Audio._get_stream("%s_%s" % [DB.enemies[k].sfx, action])
	for sound in ["hit_bone", "hit_stone", "hit_flesh", "hit_metal", "swing", "crit", "bow", "dodge", "perfect", "smoke", "teleport", "ult", "hurt", "blast"]:
		Audio._get_stream(sound)
	await VFX.preload_orda_particles(player.center())
	VFX.pri = 3
	for i in VFX.lim("ghosts"):
		VFX.ghost(player.rig)
		await get_tree().process_frame
	VFX.pri = 1
	# Keep all transient objects allocated before measurement.
	print("ORDA POOL ready ", pool_count)

func release_enemy(e: Enemy, fresh:= false) -> void:
	if not is_instance_valid(e) or reserves[e.id].has(e): return
	e.dead = true
	e.hide()
	e.collision_layer = 0
	e.collision_mask = 0
	e.process_mode = Node.PROCESS_MODE_DISABLED
	if player.target == e: player.target = null
	e.set_meta("orda_ready", stat.t + (0.0 if fresh else 1.5))
	reserves[e.id].append(e)

func spawn(k: String, p: Vector3, el:= "", summoned:= false) -> Enemy:
	if not reserves.has(k) or el != "": return null
	var e: Enemy
	for candidate in reserves[k]:
		if float(candidate.get_meta("orda_ready")) <= stat.t:
			e = candidate
			break
	if not is_instance_valid(e): return null
	var started:= Time.get_ticks_usec()
	reserves[k].erase(e)
	var base: Array = e.get_meta("orda_base")
	e.max_hp = base[0]
	e.hp = e.max_hp
	e.dmg = base[1]
	e.poise = base[2]
	e.state = Enemy.S.PATROL
	e.st_t = 0.0
	e.st.clear()
	e.atk.clear()
	e.hits.clear()
	e.tele.clear()
	e.path.clear()
	e.cds.clear()
	for a in e.D.get("atk", []): e.cds.append(randf() * float(a.cd) * 0.5)
	e.global_position = Vector3(p.x, 0, p.z)
	e.home = e.global_position
	e.goal = e.home
	e.room = layout.room_at(p)
	e.path_t = 0.0
	e.think = randf() * 0.3
	e.alert = 0.0
	e.los = false
	e.circ = 1.0 if randf() < 0.5 else -1.0
	e.yaw = randf() * TAU
	e.walk = 0.0
	e.shield = 0.0
	e.regen = 0.0
	e.untargetable = false
	e.summoned = summoned
	e.knock = Vector3.ZERO
	e.velocity = Vector3.ZERO
	e._flash = 0.0
	e._flash_ms = 0
	for key in ["bar", "acc", "smoked", "back_at"]:
		if e.has_meta(key): e.remove_meta(key)
	e.rig.param("dissolve", 0.0)
	e.rig.param("flash", Color(1, 1, 1, 0))
	e.rig.param("smear", Vector3.ZERO)
	e.rig.position = Vector3.ZERO
	e.rig.rotation.y = e.yaw
	e.rig._model.scale = Vector3.ONE
	e.rig.squash = 0.0
	e.rig._lp = Vector3.INF
	e.rig._sm = Vector3.ZERO
	e.rig._vel = Vector3.ZERO
	e.rig._acc = 0.0
	e.rig.skip = 1
	e.rig.v5_pose_clock = float(e.get_instance_id() % 17) / 17.0 / 30.0
	e.v5_separation = Vector3.ZERO
	e.rig.ap.stop()
	e.rig.cur = ""
	e.rig.play("idle", 0.0)
	e.rig.ap.advance(0)
	e.dead = false
	e.process_mode = Node.PROCESS_MODE_INHERIT
	e.collision_layer = 4
	e.collision_mask = 1
	e.rig.set_process(true)
	e.rig.show()
	e.show()
	e.reset_physics_interpolation()
	enemies.append(e)
	if summoned: e.rise()
	activations += 1
	last_spawn = stat.t
	last_spawn_wall = Time.get_ticks_usec()
	spawn_max_ms = maxf(spawn_max_ms, (Time.get_ticks_usec() - started) / 1000.0)
	return e

# Use imported index LODs, compacting only referenced vertices and all skin/UV channels.
# Built once during loading; no mesh generation or resource reads in combat.
func v14_compact(source: ArrayMesh, level: int) -> ArrayMesh:
	if source.get_blend_shape_count() != 0: return null
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var a := source.surface_get_arrays(surface)
		var count: int = a[Mesh.ARRAY_VERTEX].size()
		var lods: Array = RenderingServer.mesh_get_surface(source.get_rid(),surface).get("lods",[])
		if count == 0 or lods.size() <= level: return null
		var bytes: PackedByteArray = lods[level].index_data
		var stride := 2 if count < 65536 else 4
		var ids := PackedInt32Array()
		ids.resize(bytes.size()/stride)
		var map := PackedInt32Array()
		map.resize(count)
		map.fill(-1)
		var used := PackedInt32Array()
		for i in ids.size():
			var old := bytes.decode_u16(i*stride) if stride == 2 else bytes.decode_u32(i*stride)
			if old >= count: return null
			if map[old] < 0:
				map[old] = used.size()
				used.append(old)
			ids[i] = map[old]
		for channel in Mesh.ARRAY_INDEX:
			if a[channel] == null or a[channel].size() == 0: continue
			if a[channel].size() % count != 0: return null
			var width: int = a[channel].size()/count
			var compact = a[channel].duplicate()
			compact.resize(used.size()*width)
			for j in used.size():
				for k in width: compact[j*width+k] = a[channel][used[j]*width+k]
			a[channel] = compact
		a[Mesh.ARRAY_INDEX] = ids
		var flags := source.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		result.add_surface_from_arrays(source.surface_get_primitive_type(surface),a,[],{},flags)
		result.surface_set_material(surface,source.surface_get_material(surface))
	return result

func v14_triangles(mesh: Mesh) -> int:
	var total := 0
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		total += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty() else a[Mesh.ARRAY_VERTEX].size()) / 3
	return total

func prepare_v14_lods() -> void:
	for kind in ["assassin","skeleton"]:
		var original := (load("res://assets/chars/%s.glb" % kind) as PackedScene).instantiate()
		for m in original.find_children("*","MeshInstance3D",true,false):
			if not m.mesh is ArrayMesh: continue
			# One more LOD than V13, not the lowest-detail model.
			var level := 3 if kind == "skeleton" else 1
			var compact := v14_compact(m.mesh,level)
			if compact != null: v14_meshes[kind + "/" + str(m.name)] = compact
		original.free()
	var rigs: Array = [player.rig]
	for e in reserves["skeleton"]: rigs.append(e.rig)
	for rig in rigs:
		for m in rig.meshes:
			var key := str(rig.char_name) + "/" + str(m.name)
			if not v14_meshes.has(key): continue
			var compact: ArrayMesh = v14_meshes[key]
			var a := v14_triangles(m.mesh)
			var b := v14_triangles(compact)
			if b >= a: continue
			v14_mesh_variants.append([m,m.mesh,compact])
			v14_base_tri += a
			v14_lod_tri += b
	print("V14 LOD variants ", v14_mesh_variants.size(), " pooled triangle total ", v14_base_tri, " -> ", v14_lod_tri)
	
func set_v14_lod(active: bool) -> void:
	for entry in v14_mesh_variants:
		if is_instance_valid(entry[0]):
			entry[0].mesh = entry[2] if active else entry[1]

func prepare_render_warmup() -> void:
	var start := Time.get_ticks_usec()
	var before := pipeline_counts()
	_shadows()
	var t := Settings.v13_thermal()
	v13_start = t.status
	v13_save = t.save
	# Warm both geometry variants using the real player and one pooled enemy.
	prepare_v14_lods()
	var preview: Enemy = reserves["skeleton"][0]
	preview.global_position = player.global_position + Vector3(0,0,-2)
	preview.show()
	for i in 6: await get_tree().process_frame
	set_v14_lod(true)
	for i in 6: await get_tree().process_frame
	set_v14_lod(false)
	preview.hide()
	for i in 3: await get_tree().process_frame
	await VFX.preload_orda_effects(player.center())
	# Warm blade/arrow/orb pipelines and allocate a small reusable projectile pool.
	for i in 12:
		var shot := Projectile.new()
		add_child(shot)
		Projectile.pool.append(shot)
		shot.set_physics_process(false)
		var kind: String = ["blade", "arrow", "void"][i % 3]
		shot._go(player, player.center(), Vector3.FORWARD, {"kind":kind})
		await get_tree().process_frame
		shot.off()
		shot.set_physics_process(true)
	# Prepare the actual trail material and geometry type without triggering attacks.
	for tr in player.trails:
		tr.im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in 4:
			tr.im.surface_set_uv(Vector2(float(j % 2),float(j / 2)))
			tr.im.surface_add_vertex(player.center() + Vector3(float(j % 2)*0.1, float(j / 2)*0.1,0.0))
		tr.im.surface_end()
	await get_tree().process_frame
	for tr in player.trails: tr.im.clear_surfaces()
	VFX.clear()
	warm_ms = (Time.get_ticks_usec() - start) / 1000.0
	warm_pipe = pipeline_counts() - before
	print("V12 warmup ms ", warm_ms, " pipelines ", warm_pipe, " projectiles ", Projectile.pool.size())

func begin_trial() -> void:
	spawn_rng.seed = 741
	if DisplayServer.get_name() != "headless":
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var arena: Dictionary = layout.rooms[0]
	for q in layout.rooms:
		if q.kind == "boss": arena = q
		state[q.id].spawned = true
		state[q.id].cleared = true
	room = arena.id
	seal = room
	_in = arena.c
	player.global_position = _in
	player.reset_physics_interpolation()
	cam.snap()
	queue.clear()
	for u in usables: u.queue_free()
	usables.clear()
	hz.process_mode = Node.PROCESS_MODE_DISABLED
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Game.hud.root.add_child(overlay)
	overlay.draw.connect(draw_trial)
	print("ORDA ready ", room, " ", arena.r, " hp ", player.hp)
	# Stabilize lighting before the timer starts; no allocations from changing scale.
	_shadows()
	VFX.time_reset()
	pipe_base = pipeline_counts()
	if OS.has_feature("android"): Settings.v10_surface_hint(float(Settings.v.fps))
	launch()
	if "--orda-ui-test" in OS.get_cmdline_user_args() and OS.has_feature("editor"): test_settings.call_deferred()
	if "--orda-perf-test" in OS.get_cmdline_user_args() and OS.has_feature("editor"): perf_sample.call_deferred()

func launch() -> void:
	if panel:
		panel.queue_free()
		panel = null
	get_tree().paused = false
	Hub.clear()
	Hub.enabled = true
	elapsed = 0
	next_group = 0
	pending_guards = 0
	next_spawn_at = 0
	success = false
	focus_enemy = null
	special_spawned = false
	resting = false
	playing = true
	wall_last_us = 0
	player.control = true
	player.max_hp *= 3.0
	player.hp = player.max_hp
	player.energy = player.s.energy
	v8_baseline_ticks = Engine.physics_ticks_per_second
	v8_baseline_scale = get_viewport().scaling_3d_scale
	# All rounds use the same arena, population and automated combat inputs.
	Hub.bot = {"skip": true, "attack": true, "move": Vector2.ZERO}
	Engine.time_scale = 1.0
	apply_benchmark_phase(0)

func special() -> void:
	var pos = location()
	if pos == null: return
	focus_enemy = spawn("archer" if stage == 1 else "golem", pos)
	if not is_instance_valid(focus_enemy): return
	special_spawned = true
	focus_enemy.alert = 100
	focus_enemy.max_hp *= 1.5 if stage == 1 else 4.0
	focus_enemy.hp = focus_enemy.max_hp
	print("ORDA special ", focus_enemy.id)

func location():
	for i in 48:
		var angle:= spawn_rng.randf_range(0, TAU)
		var q:= player.global_position + Vector3(cos(angle), 0, sin(angle)) * spawn_rng.randf_range(5.2, 9.0)
		if layout.room_at(q) != room or layout.solid(q) or layout.muro(player.global_position, q): continue
		var ok:= true
		for e in enemies:
			if e.global_position.distance_squared_to(q) < 1:
				ok = false
				break
		if ok: return q
	return null

func retire() -> void:
	for shot in Projectile.pool:
		if is_instance_valid(shot) and shot.on: shot.off()
	for e in enemies:
		e.interrupt()
		release_enemy(e)
	enemies.clear()
	cells.clear()
	tokens.clear()
	tally.clear()
	player.skills.fields.clear()
	player.skills.whirls.clear()
	player.act = {}
	player.velocity = Vector3.ZERO

func _physics_process(dt: float) -> void:
	if not playing: return
	super(dt)
	measured_physics += 1
	elapsed += realtime
	realtime = 0.0
	var p := mini(3, floori(elapsed / 10.0))
	if p != v8_current:
		apply_benchmark_phase(p)
	v8_phase_elapsed = elapsed - 10.0 * p
	v8_measure = v8_phase_elapsed >= 2.0
	if v8_measure:
		v8_steps[p] += 1
	# Fixed combat pattern; movement is handled by the test. No objectives.
	if v8_next_skill < v8_skill_times.size() and v8_phase_elapsed >= v8_skill_times[v8_next_skill]:
		Hub.press(v8_skill_names[v8_next_skill])
		v8_next_skill += 1
	if enemies.size() < BENCH_TARGETS[p] and elapsed >= next_spawn_at:
		next_spawn_at = elapsed + 0.10
		var q = location()
		if q != null:
			var e := spawn("skeleton", q)
			if is_instance_valid(e):
				e.alert = 99
				e.dmg *= 0.25
				e.max_hp *= 3.0
				e.hp = e.max_hp
	bench_peak[p] = maxi(bench_peak[p], enemies.size())
	if player.hp < player.max_hp * 0.35:
		player.hp = player.max_hp
	if elapsed >= BENCH_DURATION:
		finish(true)

# Collect only arena meshes. Player, weapons, enemies and VFX remain unchanged.
func prepare_arena_materials() -> void:
	var arena := get_node_or_null("Mondo")
	if arena == null: return
	var variant_floor := load("res://shaders/floor_fast_v11.gdshader") as Shader
	var variant_env := load("res://shaders/env_v11.gdshader") as Shader
	for node in arena.get_children():
		if not node is GeometryInstance3D: continue
		var original = node.material_override
		if not original is ShaderMaterial or original.shader == null: continue
		var path: String = original.shader.resource_path
		if not path.ends_with("/floor_fast.gdshader") and not path.ends_with("/env.gdshader"): continue
		var id: int = original.get_instance_id()
		if not v11_cache.has(id):
			var fast := ShaderMaterial.new()
			fast.shader = variant_floor if path.ends_with("/floor_fast.gdshader") else variant_env
			# Shared material instances preserve batching and the existing per-prop settings.
			var params := ["t_col","t_orm","t_nrm","tile","wet","dirt_amt","bright"] if path.ends_with("/floor_fast.gdshader") else ["t_col","t_orm","t_nrm","t_emi","bright","deep","emi_mul","occlude","moss","moss_col"]
			for key in params:
				var value = original.get_shader_parameter(key)
				if value != null: fast.set_shader_parameter(key, value)
			v11_cache[id] = fast
		v11_materials.append([node, original, v11_cache[id]])
	print("V11 arena geometry ", v11_materials.size(), " materials ", v11_cache.size())
	assert(v11_materials.size() > 0)

func set_arena_fast(active: bool) -> void:
	for entry in v11_materials:
		if is_instance_valid(entry[0]):
			entry[0].material_override = entry[2] if active else entry[1]

func apply_benchmark_phase(p: int) -> void:
	v8_current = p
	bench_phase = p
	v8_measure = false
	v8_phase_elapsed = 0.0
	v8_next_skill = 0
	v8_probe = 0.0
	# One change at each boundary; warmup frames are excluded from comparisons.
	Engine.physics_ticks_per_second = BENCH_TICKS[p]
	set_v14_lod(p == 1 or p == 2)
	var thermal := Settings.v13_thermal(true)
	v13_headroom[p] = thermal.headroom
	if thermal.status >= 0: v13_status[p].append(thermal.status)
	if not is_equal_approx(get_viewport().scaling_3d_scale, BENCH_SCALES[p]):
		get_viewport().scaling_3d_scale = BENCH_SCALES[p]
	player.cds.clear()
	player.energy = player.s.energy
	player.hp = player.max_hp
	Hub.clear()
	player.global_position = layout.rooms[room].c
	player.velocity = Vector3.ZERO
	player.knock = Vector3.ZERO
	player.reset_physics_interpolation()
	cam.snap()
	next_spawn_at = elapsed
	# Fill the same 24-enemy workload immediately outside the measured interval.
	spawn_rng.seed = 741
	for i in range(BENCH_TARGETS[p] - enemies.size()):
		var q = location()
		if q == null: continue
		var e := spawn("skeleton", q)
		if is_instance_valid(e):
			e.alert = 99
			e.dmg *= 0.25
			e.max_hp *= 3.0
			e.hp = e.max_hp
	print("V14 phase ", p, " scale ", get_viewport().scaling_3d_scale, " ticks ", Engine.physics_ticks_per_second, " mobs ", enemies.size())

func _process(dt: float) -> void:
	super(dt)
	if not playing: return
	var now := Time.get_ticks_usec()
	var real_dt := maxf(0.0001, float(now - wall_last_us) / 1000000.0) if wall_last_us > 0 else dt
	wall_last_us = now
	# Fixed-step editor tests intentionally use the simulated clock only.
	if test or DisplayServer.get_name() == "headless":
		real_dt = dt / maxf(0.001, Engine.time_scale)
	realtime += real_dt
	if v8_measure:
		frames.append(real_dt)
		bench_frames[bench_phase].append(real_dt)
		v8_mobs[bench_phase].append(enemies.size())
		if real_dt > 0.03334:
			bench_slow += 1
			v8_stall[bench_phase] += 1
	if now - last_spawn_wall < 200000:
		bench_spawn_frames.append(real_dt)
	else:
		bench_other_frames.append(real_dt)
	measured_frames += 1
	if stat.t - last_spawn < 0.2: spawn_frame_peak = maxf(spawn_frame_peak, real_dt * 1000.0)
	# Record each condition separately; render transition frames are excluded.
	if v8_measure:
		v8_probe += real_dt
		if v8_probe >= 0.2 and DisplayServer.get_name() != "headless":
			v8_probe = 0.0
			var rid := get_viewport().get_viewport_rid()
			var hz := DisplayServer.screen_get_refresh_rate()
			if hz > 0:
				v10_hz[bench_phase].append(hz)
				if hz >= 115.0: v10_120[bench_phase] += 1
			v8_gpu[bench_phase].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			v14_tri[bench_phase].append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			v14_draw[bench_phase].append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			v8_render[bench_phase].append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
			v8_phys[bench_phase].append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			v8_process[bench_phase].append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			v13_thermal_clock += 0.2
			if v13_thermal_clock >= 1.0:
				v13_thermal_clock = 0.0
				var t := Settings.v13_thermal()
				if t.status >= 0: v13_status[bench_phase].append(t.status)
	v6_probe_clock += real_dt
	if v6_probe_clock >= 0.25 and DisplayServer.get_name() != "headless":
		v6_probe_clock = 0.0
		v6_phys_peak = maxf(v6_phys_peak, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		v6_gpu_peak = maxf(v6_gpu_peak, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		v6_hz_max = maxf(v6_hz_max, DisplayServer.screen_get_refresh_rate())
	measure_t += real_dt
	if measure_t >= 1.0:
		measure_t = 0.0
		collect_measurement()
	hint_clock -= real_dt
	v6_hud_clock += real_dt
	if v6_hud_clock >= 1.0 / 30.0:
		v6_hud_clock = 0.0
		overlay.queue_redraw()
	if stat.t >= next_text:
		next_text = stat.t + 0.35
		var shown:= 0
		for id in tally:
			var item: Array = tally[id]
			popup(item[0], str(roundi(item[1])), Color.WHITE, 0.8)
			shown += 1
			if shown == 3: break
		tally.clear()

func dmg_number(e: Enemy, n: float, _o: Dictionary) -> void:
	var id:= e.get_instance_id()
	if not tally.has(id): tally[id] = [e.center(), 0.0]
	tally[id][1] += n
	if e == focus_enemy: e.set_meta("bar", 3.0)

func ask_token(e: Enemy, ranged: bool) -> bool:
	if ranged and not Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).grow(-25).has_point(cam.unproject_position(e.center())): return false
	if not playing or token_cd > 0 or tokens.size() >= 2: return false
	if e.id == "skeleton" and tokens.values().has(false): return false
	tokens[e] = e.id != "skeleton"
	token_cd = 0.48
	return true

func complete() -> void:
	if success: return
	success = true
	goals += 1
	player.heal(player.max_hp * 0.1)

func _on_kill(e: Enemy) -> void:
	enemies.erase(e)
	if player.target == e: player.target = null
	stat.kills += 1


func strike(e: Enemy, a: Dictionary, _hp: float) -> void:
	strikes += 1
	if e.id == "archer" and a.has("proj"): shots += 1
	if e.id == "golem":
		check_avoid.call_deferred(player.dmg_taken)

func check_avoid(before: float) -> void:
	if playing and player.dmg_taken == before and stat.t - dodge_started <= 1.25:
		avoided += 1


func priority_target(radius: float) -> Enemy:
	if is_instance_valid(focus_enemy) and not focus_enemy.dead and focus_enemy.id == "archer":
		if player.flat_to(focus_enemy.global_position).length() <= radius and not layout.muro(player.global_position, focus_enemy.global_position): return focus_enemy
	return null

func perfect() -> void:
	perfects += 1
	cue = "Schivata perfetta"
	cue_until = stat.t + 0.8
	if 0 in powers: player.skills.shade(2, 0.65, true)

func denied() -> void:
	empty += 1

func contact(e: Enemy, src: String, back: bool) -> void:
	if src == "smoke": e.set_meta("smoked", stat.t)
	if src in ["atk", "dash_atk"] and venom:
		venom = false
		player.poison(e, 2)
	if stat.t - reward_time < 0.4: return
	var points:= 0.0
	if src == "bladedance" and stat.t - e.get_meta("smoked", -5.0) < 2 and stat.t - smoke_time > 2:
		smoke_time = stat.t
		points = 6.25
	elif src in ["atk", "dash_atk", "shadowstep"] and back and stat.t - e.get_meta("back_at", -5.0) >= 3:
		e.set_meta("back_at", stat.t)
		points = 6.25
	if src == "shadowstep" and e.id == "archer" and e.state == Enemy.S.ATTACK:
		e.interrupt()
		e.stun(0.6)
		points = 7.5
	if points > 0:
		cue = "Interruzione" if points > 7 else ("Cenere + Danza" if src == "bladedance" else "Alle spalle")
		cue_until = stat.t + 0.8
		reward_time = stat.t
		player.frenzy("precision", points)

func vial(q: Vector3) -> void:
	if 1 not in powers: return
	VFX.field(q, 2.4, Color(0.13, 0.5, 0.32), 3)
	player.skills.fields.append({"pos": q, "r": 2.4, "t": 3.0, "tick": 0.01, "every": 0.7, "fn": func (_f):
		for e in player.area(q, 2.4): player.poison(e, 1)})

func wire(q: Vector3) -> void:
	dodge_started = stat.t
	venom = 3 in powers
	if 2 not in powers: return
	var seen:= {}
	player.skills.fields.append({"pos": q, "r": 1, "t": 2.25, "tick": 0.25, "every": 0.12, "fn": func (f):
		if not f.has("end"):
			f.end = player.global_position
			for i in 5: VFX.ring(q.lerp(f.end, i * 0.25), 0.38, Color(0.5, 0.3, 1), 2)
		for e in enemies.duplicate():
			if e.dead or seen.has(e): continue
			if Geometry3D.get_closest_point_to_segment(e.global_position, q, f.end).distance_to(e.global_position) < 1:
				seen[e] = true
				player.deal(e, 1.3, {"src": "wire"})})

func _on_death(_a: Actor) -> void:
	if playing: finish(false)

func finish(win: bool) -> void:
	playing = false
	over = true
	Hub.bot.clear()
	Engine.physics_ticks_per_second = v8_baseline_ticks
	get_viewport().scaling_3d_scale = v8_baseline_scale
	report = "40 s | 24 mob | Scala 65% | Fisica 60 Hz | A/B/B/A"
	for i in BENCH_TARGETS.size():
		var a: Array = bench_frames[i]
		report += "\n%s | %.1f FPS | P99 %.1f ms | Mob %.1f | T %s | H %s" % [BENCH_LABELS[i], average_fps(a), percentile(a,0.99), sample_mean(v8_mobs[i]),str(v13_status[i].max()) if not v13_status[i].is_empty() else "ND",("%.2f" % v13_headroom[i]) if v13_headroom[i]>=0.0 else "ND"]
		report += "\nGPU %.1f | Fis %.1f | Tri %.0fk | Display %.0f-%.0f Hz (%d%%) | Stalli %d" % [sample_mean(v8_gpu[i]),sample_mean(v8_phys[i]),sample_mean(v14_tri[i])/1000.0,float(v10_hz[i].min()) if not v10_hz[i].is_empty() else 0.0,float(v10_hz[i].max()) if not v10_hz[i].is_empty() else 0.0,roundi(100.0*v10_120[i]/maxi(1,v10_hz[i].size())),v8_stall[i]]
	var live_pipe := pipeline_counts() - pipe_base
	report += "\nLOD %d mesh | T iniziale %s | Risparmio %s | Warm %.1fs | Pipeline %d/%d" % [v14_mesh_variants.size(),str(v13_start) if v13_start>=0 else "ND",str(v13_save) if v13_save>=0 else "ND",warm_ms/1000.0,live_pipe.x,live_pipe.y]
	print("ORDA end ", win, " ", stat.t, " ", report)
	present(true)

func sample_mean(a: Array) -> float:
	return a.reduce(func(x,y): return x+y, 0.0) / maxi(1,a.size())

func average_fps(a: Array) -> float:
	return a.size() / maxf(0.001, a.reduce(func(x, y): return x + y, 0.0))

func percentile(a: Array, p: float) -> float:
	if a.is_empty(): return 0.0
	var sorted := a.duplicate()
	sorted.sort()
	return float(sorted[clampi(ceili(sorted.size() * p) - 1, 0, sorted.size() - 1)]) * 1000.0

func pipeline_counts() -> Vector2i:
	return Vector2i(int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)))

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		wall_last_us = 0

func present(final: bool) -> void:
	Hub.enabled = false
	Game.hud.touch._release_all()
	get_tree().paused = true
	panel = ColorRect.new()
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	panel.color = Color(0.025, 0.013, 0.055, 0.94)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Game.over.add_child(panel)
	var column:= UI.vbox([], 38)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)
	panel.theme = UI.theme()
	var title:= "DIAGNOSI V14" if final else "SCEGLI UN POTERE"
	var subtitle: String = report if final else ("Obiettivo riuscito   +10% vita" if success else "Obiettivo mancato") + "\nProssima ondata   " + GOALS[stage + 1]
	for l in [UI.label(title, 62, UI.GOLD, true), UI.label(subtitle, 25, UI.TXT)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(l)
	var row:= UI.hbox([], 30)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	if final:
		row.add_child(UI.button("Riprova", restart, 340, 34))
		row.add_child(UI.button("Esci", shutdown, 340, 34))
		if test:
			if not Game.has_meta("retry_test"):
				Game.set_meta("retry_test", true)
				restart.call_deferred()
			else: shutdown.call_deferred()
	else:
		offer.clear()
		for i in range(3 + stage):
			if i in powers: continue
			offer.append(i)
			var b:= UI.button(CARDS[i][0] + "\n\n" + CARDS[i][1], choose.bind(i), 270, 30)
			b.custom_minimum_size = Vector2(510, 270)
			row.add_child(b)
		print("ORDA choices ", offer)
		if test: choose.call_deferred(offer[0])

func choose(i: int) -> void:
	if playing or over or i not in offer: return
	powers.append(i)
	stage += 1
	launch()

func shutdown() -> void:
	playing = false
	over = true
	for channel in Audio.get_children():
		if channel is AudioStreamPlayer or channel is AudioStreamPlayer3D:
			channel.stop()
			channel.stream = null
	var tree:= get_tree()
	Game.hud.queue_free()
	tree.paused = false
	await tree.create_timer(0.15, true).timeout
	tree.quit()

func restart() -> void:
	panel.queue_free()
	get_tree().paused = false
	Game.orda_start()

func draw_trial() -> void:
	if not playing: return
	var mid:= overlay.size.x * 0.5
	var ink:= Color("fff4dc")
	var danger:= Color("ff594d")
	var gold:= Color("ffd36a")
	var aqua:= Color("65e6ed")
	var remaining := maxi(0, ceili(BENCH_DURATION - elapsed))
	var line := "TEST V14    %02ds     %d/%d FPS" % [remaining, Engine.get_frames_per_second(), int(Settings.v.fps)]
	var detail := "%s | %d mob | test automatico" % [BENCH_LABELS[bench_phase], enemies.size()]
	overlay.draw_rect(Rect2(mid - 360, 26, 720, 94), Color(0.035, 0.015, 0.07, 0.86))
	overlay.draw_string(UI.bold(), Vector2(mid - 355, 63), line, HORIZONTAL_ALIGNMENT_CENTER, 710, 29, gold)
	overlay.draw_string(UI.bold(), Vector2(mid - 355, 103), detail, HORIZONTAL_ALIGNMENT_CENTER, 710, 29, ink)
	var pos:= cam.unproject_position(player.global_position)
	var urgent:= false
	for e in tokens:
		if not is_instance_valid(e) or e.dead or not e.atk.has("hit"): continue
		var left: float = e.atk.hit - e.atk.t
		if left <= 0: continue
		var point:= cam.unproject_position(e.global_position)
		if e.atk.a.has("proj"): overlay.draw_line(point, pos, danger, 5, true)
		if left < 0.38: urgent = true
	if is_instance_valid(focus_enemy) and not focus_enemy.dead:
		var head:= cam.unproject_position(focus_enemy.center() + Vector3.UP * 1.6).clamp(Vector2(50, 140), overlay.size - Vector2(50, 60))
		overlay.draw_polyline(PackedVector2Array([head + Vector2(-16, -13), head, head + Vector2(16, -13)]), gold, 7, true)
	if stat.t < cue_until:
		overlay.draw_string(UI.bold(), Vector2(mid - 240, 155), cue, HORIZONTAL_ALIGNMENT_CENTER, 480, 26, aqua)
	if not Game.hud.touch.visible: return
	var hint:= suggested
	if hint_clock <= 0 or urgent:
		hint_clock = 0.1
		hint = ""
		if urgent and player.dodge_n > 0: hint = "dodge"
		elif ready_skill("shadowstep") and priority_target(player.skills.val("shadowstep").rng): hint = "skill1"
		else:
			var count := player.area(player.global_position, 3.3).size()
			if count >= 8 and ready_skill("eclipse"): hint = "ult"
			elif count >= 5 and ready_skill("bladedance"): hint = "skill3"
			elif count >= 3 and ready_skill("smoke"): hint = "skill2"
		suggested = hint
	if hint != "":
		var pad:= Game.hud.touch
		overlay.draw_arc(pad.pos_of(hint), pad.rad(hint) + 7, 0, TAU, 64, aqua, 6 + 2 * sin(elapsed * 9), true)

func ready_skill(id: String) -> bool:
	return not player.cds.has(id) and player.energy >= player.skills.val(id).cost


# Avoid repeated allocations from changing the render scale on every brief FPS dip.
# Only adapt based on sustained GPU pressure, and respect the actual display refresh.
func update_fps_budget(dt: float) -> void:
	if not Settings.mobile or int(Settings.v.fps) != 120 or DisplayServer.get_name() == "headless":
		return
	scale_cooldown = maxf(0.0,scale_cooldown-dt)
	fps_window += dt
	fps_samples += 1
	if fps_window < 3.0: return
	var fps := fps_samples / maxf(fps_window,0.001)
	fps_window = 0.0
	fps_samples = 0
	var hz := measured_hz if measured_hz >= 30.0 else 120.0
	var target := minf(120.0,hz)
	var gpu_budget := 1000.0 / target * 0.90
	scale_overload = scale_overload + 1 if gpu_recent_ms > gpu_budget and fps < target * 0.92 else 0
	scale_headroom = scale_headroom + 1 if gpu_recent_ms > 0 and gpu_recent_ms < gpu_budget * 0.65 and fps >= target * 0.97 else 0
	if scale_cooldown > 0.0: return
	var vp := get_viewport()
	var ceiling := minf(float(Settings.v.scale),0.85)
	var current := vp.scaling_3d_scale
	if scale_overload >= 2:
		current -= 0.05
	elif scale_headroom >= 3:
		current += 0.025
	else: return
	adaptive_scale = clampf(current,minf(ceiling,0.60),ceiling)
	if absf(adaptive_scale-vp.scaling_3d_scale) > 0.005:
		vp.scaling_3d_scale = adaptive_scale
		scale_cooldown = 8.0
		scale_overload = 0
		scale_headroom = 0

func test_settings() -> void:
	Game.open("pause")
	Game.open("settings")
	for cap in [30, 60, 120]:
		Settings.put("fps", cap)
		assert(int(Settings.v.fps) == cap)
		print("ORDA FPS setting ", cap, " render scale ", get_viewport().scaling_3d_scale)
	Game.back()
	Game.back()
	Hub.bot = {"move": Vector2(0, 1)}
	await get_tree().create_timer(0.6).timeout
	print("ORDA RUN movement ", player.velocity.length())
	Hub.bot = {}
	shutdown()

func collect_measurement() -> void:
	samples_enemy_ms += float(v5_enemy_phys_us) / 1000.0 / maxi(1,measured_physics)
	samples_anim_ms += float(v5_anim_us) / 1000.0 / maxi(1,measured_frames)
	timing_samples += 1
	v5_enemy_phys_us = 0
	v5_anim_us = 0
	measured_physics = 0
	measured_frames = 0
	if DisplayServer.get_name() == "headless": return
	var vp := get_viewport().get_viewport_rid()
	measured_hz = DisplayServer.screen_get_refresh_rate()
	gpu_recent_ms = RenderingServer.viewport_get_measured_render_time_gpu(vp)
	gpu_render_sum += gpu_recent_ms
	cpu_render_sum += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	process_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	phys_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	tri_peak = maxi(tri_peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	draw_peak = maxi(draw_peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	render_samples += 1

func perf_sample() -> void:
	Settings.put("fps", 120)
	for i in 20:
		var q = location()
		if q != null:
			var e:= spawn("skeleton", q)
			if is_instance_valid(e): e.alert = 99
	player.inv = 30
	if enemies.size():
		var mesh:= enemies[0].rig.meshes[0].mesh
		print("ORDA SAMPLE guard mesh triangles ", mesh.surface_get_array_index_len(0) / 3)
	Hub.bot = {"attack": true}
	await get_tree().create_timer(2.0).timeout
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://orda-sample.png")
	for i in 3:
		Hub.press("skill3")
		await get_tree().create_timer(1.0).timeout
	print("ORDA SAMPLE render GPU ", gpu_render_sum / maxi(1, render_samples), " ms; CPU ", cpu_render_sum / maxi(1, render_samples), " ms; triangles peak ", tri_peak, " draw peak ", draw_peak)
	shutdown()

func _shadows() -> void:
	if not Settings.mobile:
		super()
		return
	if has_meta("v6_lights"): return
	set_meta("v6_lights", true)
	var ordered := lights.duplicate()
	ordered.sort_custom(func(a, b): return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	for i in ordered.size():
		ordered[i].shadow_enabled = false
		ordered[i].visible = i < 3
