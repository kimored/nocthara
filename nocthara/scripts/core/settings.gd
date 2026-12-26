extends Node

signal changed

static var PATH:= "user://%ssettings.json" % ("dev_" if "--dev" in OS.get_cmdline_user_args() else "")
const DEF:= {
	"quality": 2, "outline": 2, "scale": 1.0, "shadows": 2, "tex": 2, "fx": 2, "aa": 1, "bloom": true, "ssao": true, "vol": true, "ssr": true, "mblur": false, "vsync": true, "fps": 0, "mode": 1, "res": 0, "bright": 1.0, "shake": 1.0,
	"v_master": 0.9, "v_music": 0.7, "v_sfx": 0.9, "v_ui": 0.8, "mute": false,
	"sens": 1.0, "keys": {}, "pad_dead": 0.2, "auto_aim": true, "t_size": 1.0, "t_alpha": 0.75, "t_pos": {}, "vibro": true, "t_float": true,
	"text": 1.0, "ui": 1.0, "cblind": 0, "flash": false, "cam_calm": false, "dmgnum": true, "contrast": false,
	"lang": -1, "first": true,
}
var v:= DEF.duplicate(true)
var web:= OS.has_feature("web")
var mobile:= OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()) or "--mobile" in OS.get_cmdline_user_args()
var _cb: ColorRect
var v6_requested_hz := -1

func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			for k in d:
				if v.has(k):
					v[k] = d[k]
	else:
		if web:
			preset(1)
			v.outline = 1
			v.shadows = 0 if mobile else 1
			v.aa = 0
			v.bloom = false
			v.scale = 0.8 if mobile else 1.0
			v.fps = 60
		elif mobile:
			preset(3)
			v.fps = 120
		else:
			preset(2)
	if web:
		v.outline = mini(int(v.outline), 1)
		v.ssao = false
		v.vol = false
		v.ssr = false
	if mobile and int(v.fps) not in [30, 60, 120]: v.fps = 60
	if v.lang < 0:
		v.lang = 0 if OS.get_locale_language() == "it" else 1
	apply.call_deferred()

func preset(q: int) -> void:
	v.quality = q
	var P: Array = [
		{"outline": 0, "scale": 0.7 if mobile else 0.8, "shadows": 0 if mobile else 1, "tex": 0, "fx": 0, "aa": 0, "bloom": true, "ssao": false, "vol": false, "ssr": false, "fps": 30 if mobile else 0},
		{"outline": 1, "scale": 0.85 if mobile else 1.0, "shadows": 1, "tex": 1, "fx": 1, "aa": 1, "bloom": true, "ssao": false, "vol": false, "ssr": false, "fps": 60 if mobile else 0},
		{"outline": 1 if mobile else 2, "scale": 1.0, "shadows": 2, "tex": 2, "fx": 2, "aa": 1, "bloom": true, "ssao": not mobile, "vol": not mobile, "ssr": not mobile, "fps": 60 if mobile else 0},
		{"outline": 1 if mobile else 2, "scale": 1.0, "shadows": 3, "tex": 2, "fx": 2, "aa": 3, "bloom": true, "ssao": not mobile, "vol": not mobile, "ssr": not mobile, "fps": 60 if mobile else 0}]
	var old_fps: int = int(v.fps)
	v.merge(P[q], true)
	if mobile and old_fps in [30, 60, 120]: v.fps = old_fps

func put(k: String, val) -> void:
	v[k] = val
	if k == "quality":
		preset(int(val))
	apply()
	save()

func save() -> void:
	var f:= FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(v))

const RES:= [Vector2i(0, 0), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160)]

func apply() -> void:
	DB.lang = int(v.lang)
	var w:= get_window()
	var shot:= "--shot" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless"
	if not mobile and not web and not shot:
		var m: int = [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][int(v.mode)]
		if DisplayServer.window_get_mode() != m:
			DisplayServer.window_set_mode(m)
		if int(v.mode) == 0 and int(v.res) > 0 and w.size != RES[int(v.res)]:
			w.size = RES[int(v.res)]
			w.move_to_center()
	if not shot and not web:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = int(v.fps)
		if OS.has_feature("android"): request_android_refresh(int(v.fps))
	var vp:= get_viewport()
	Mats.outline(int(v.outline))
	vp.scaling_3d_scale = minf(v.scale, 0.65) if mobile and int(v.fps) == 120 else v.scale
	vp.mesh_lod_threshold = ([5.0, 4.0, 3.0, 2.0] if mobile else [3.0, 1.5, 1.0, 0.7])[int(v.quality)]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if mobile or v.scale >= 1.0 else Viewport.SCALING_3D_MODE_FSR
	var fast := mobile and int(v.fps) == 120
	# Ultra on the 120-FPS profile keeps textures and effects; it uses FXAA instead of 4x MSAA.
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if int(v.aa) == 1 or (fast and int(v.aa) > 0) else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][0 if fast else mini(int(v.aa),2) if mobile else int(v.aa)]
	vp.positional_shadow_atlas_size = 0 if fast else [0,512,1024,2048][int(v.shadows)] if mobile else [0,1024,2048,4096][int(v.shadows)]
	vp.texture_mipmap_bias = [1.2, 0.4, - 0.2][int(v.tex)]
	RenderingServer.positional_soft_shadow_filter_set_quality([0, 1, 2, 3][int(v.shadows)])
	RenderingServer.directional_soft_shadow_filter_set_quality(1 if fast else [0, 1, 2, 3][int(v.shadows)])
	w.content_scale_factor = v.ui
	changed.emit()

func reset() -> void:
	var l = v.lang
	v = DEF.duplicate(true)
	v.lang = l
	v.first = false
	preset(1 if mobile else 2)
	for a in Hub.ACTIONS:
		Hub.rebuild(a)
	apply()
	save()


# Android receives an explicit window-rate hint instead of only a Godot FPS cap.
# The operating system may refuse this request (battery, temperature, per-app policy).
func request_android_refresh(cap: int) -> void:
	if cap == v6_requested_hz or not Engine.has_singleton("AndroidRuntime"): return
	v6_requested_hz = cap
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null: return
	var cb := func():
		var window = activity.getWindow()
		if window == null: return
		var decor = window.getDecorView()
		if decor != null and decor.has_java_method("setRequestedFrameRate"):
			decor.setRequestedFrameRate(float(cap))
		# Public field, via Java reflection because JavaObject exposes methods.
		var attrs = window.getAttributes()
		if attrs != null and attrs.has_java_method("getClass"):
			var cls = attrs.getClass()
			var field = cls.getField("preferredRefreshRate")
			if field != null:
				field.setFloat(attrs, float(cap))
				window.setAttributes(attrs)
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(cb))

# Android 11+: hint the actual Vulkan SurfaceView, not only the window.
# Called on the Android UI thread; older Android versions retain window hints.
func _request_surface_rate(view, cap: float, depth := 0) -> bool:
	if view == null or depth > 12: return false
	if view.has_java_method("getHolder"):
		var holder = view.getHolder()
		if holder != null:
			var surface = holder.getSurface()
			if surface != null and surface.has_java_method("setFrameRate") and surface.isValid():
				surface.setFrameRate(cap, 0)
				return true
	if view.has_java_method("getChildCount") and view.has_java_method("getChildAt"):
		for i in mini(int(view.getChildCount()), 32):
			if _request_surface_rate(view.getChildAt(i), cap, depth + 1): return true
	return false

func v10_surface_hint(cap: float) -> void:
	if not Engine.has_singleton("AndroidRuntime"): return
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null: return
	var cb := func():
		var window = activity.getWindow()
		if window == null: return
		var decor = window.getDecorView()
		if decor != null:
			var ok := _request_surface_rate(decor, cap)
			print("V10 surface vote ", cap, " applied ", ok)
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(cb))

var v13_power = null

# Public Android thermal APIs. No temperature permissions or privileged access.
func v13_thermal(headroom := false) -> Dictionary:
	var result := {"status": -1, "headroom": -1.0, "save": -1}
	if not Engine.has_singleton("AndroidRuntime"): return result
	if v13_power == null:
		var activity = Engine.get_singleton("AndroidRuntime").getActivity()
		if activity == null: return result
		v13_power = activity.getSystemService("power")
	if v13_power == null: return result
	if v13_power.has_java_method("getCurrentThermalStatus"):
		result.status = int(v13_power.getCurrentThermalStatus())
	if v13_power.has_java_method("isPowerSaveMode"):
		result.save = int(v13_power.isPowerSaveMode())
	if headroom and v13_power.has_java_method("getThermalHeadroom"):
		var h := float(v13_power.getThermalHeadroom(0))
		if is_finite(h) and h >= 0.0: result.headroom = h
	return result
