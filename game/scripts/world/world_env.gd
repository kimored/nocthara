class_name WorldEnv extends Node3D
## Ambiente luminoso condiviso da dungeon e menu: tonemapping, nebbia, bloom, luce radente fredda, polvere sospesa.
var env: Environment
var sun: DirectionalLight3D
var motes: GPUParticles3D
var theme: String
var dark := 0.0
var amb := 1.25
var hero: OmniLight3D

static func make(th: String) -> WorldEnv:
	var w := WorldEnv.new()
	w.theme = th
	w._build()
	return w

func _build() -> void:
	var D: Dictionary = DB.dungeons[theme]
	var fog := Color(D.fog)
	var we := WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	add_child(we)
	env.background_mode = Environment.BG_COLOR
	env.background_color = fog * .28
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(D.amb).lightened(.28).lerp(Color(.42, .42, .46), .35)
	env.ambient_light_energy = amb
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.45
	env.tonemap_white = 5.0
	env.glow_intensity = .55
	env.glow_strength = 1.0
	env.glow_bloom = .02
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssr_max_steps = 40
	env.ssr_fade_in = .2
	env.ssr_fade_out = 2.0
	env.fog_enabled = true
	env.fog_light_color = fog.lightened(.06)
	env.fog_density = .0
	env.fog_height = .2
	env.fog_height_density = .10
	env.fog_sky_affect = 0
	env.volumetric_fog_density = .012
	env.volumetric_fog_albedo = Color(.75, .78, .9)
	env.volumetric_fog_emission = fog
	env.volumetric_fog_emission_energy = .25
	env.volumetric_fog_length = 48
	env.volumetric_fog_ambient_inject = .3
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.10
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -160, 0)
	sun.light_color = {"cata": Color(.46, .72, .92), "pris": Color(.58, .78, .82), "sanc": Color(.62, .66, .88)}[theme]
	sun.light_energy = 1.05
	sun.light_volumetric_fog_energy = .3
	sun.light_specular = .02
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 46
	sun.shadow_blur = 1.6
	sun.shadow_bias = .04
	add_child(sun)
	hero = OmniLight3D.new()  # luce di cortesia sul protagonista: leggibile anche al buio
	hero.light_color = Color(1, .9, .8)
	hero.light_energy = 1.5
	hero.omni_range = 9
	hero.omni_attenuation = 1.3
	hero.light_specular = .08
	hero.light_volumetric_fog_energy = 0
	add_child(hero)
	motes = GPUParticles3D.new()
	motes.amount = 90
	motes.lifetime = 7
	motes.preprocess = 7
	motes.local_coords = false
	motes.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 12, 28))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(11, 2.5, 11)
	m.direction = Vector3(.3, .4, .1)
	m.spread = 60
	m.initial_velocity_min = .05
	m.initial_velocity_max = .3
	m.gravity = Vector3(0, -.02 if theme != "sanc" else .05, 0)
	m.scale_min = .015
	m.scale_max = .05
	m.turbulence_enabled = true
	m.turbulence_noise_strength = .3
	m.turbulence_noise_scale = 2.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(.3, Color.WHITE)
	g.add_point(.7, Color.WHITE)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	motes.process_material = m
	var q := QuadMesh.new()
	var s := StandardMaterial3D.new()
	s.albedo_texture = load("res://assets/tex/p_soft.png")
	s.albedo_color = {"cata": Color(1, .75, .5, .5), "pris": Color(.6, .9, .9, .45), "sanc": Color(.75, .5, 1, .8)}[theme]
	s.shading_mode = 0
	s.transparency = 1
	s.blend_mode = 1
	s.vertex_color_use_as_albedo = true
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.billboard_keep_scale = true
	q.material = s
	motes.draw_pass_1 = q
	motes.position.y = 2
	add_child(motes)
	apply()
	Settings.changed.connect(apply)

func apply() -> void:
	var v: Dictionary = Settings.v
	env.glow_enabled = v.bloom
	env.ssao_enabled = v.ssao and not Settings.mobile
	env.volumetric_fog_enabled = v.vol and not Settings.mobile
	env.ssr_enabled = v.ssr and not Settings.mobile
	env.adjustment_brightness = v.bright
	sun.shadow_enabled = int(v.shadows) > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if int(v.shadows) < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 36 if int(v.shadows) < 2 else 46
	motes.emitting = int(v.fx) > 0
	motes.amount_ratio = 1.0 if int(v.fx) == 2 else .5
	if not env.volumetric_fog_enabled:
		env.fog_density = .012

func follow(p: Vector3, dt: float) -> void:
	motes.global_position = p + Vector3(0, 2, 0)
	hero.global_position = p + Vector3(1.6, 3.6, 1.0)
	dark = move_toward(dark, 0, dt)
	var k := clampf(dark * 1.5, 0, 1)
	env.ambient_light_energy = lerpf(amb, .45, k)
	sun.light_energy = lerpf(1.05, .45, k)
	env.adjustment_saturation = lerpf(1.10, .7, k)
