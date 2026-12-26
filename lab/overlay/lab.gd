extends "res://orda.gd"
const Tecniche := preload("res://scripts/lab/skills.gd")
const Armi := preload("res://scripts/lab/armi.gd")
const BANCHI := {
	"pugnali":[["shadowstep","smoke","bladedance"],["veil","knives","flashcut"],["clone","venom","chain"],["mark","shadowstep","bladedance"]],
	"katana":[["kat0","kat1","kat2"],["kat4","kat5","kat6"],["kat7","kat8","kat9"]],
	"falce":[["fal0","fal1","fal2"],["fal4","fal5","fal6"],["fal7","fal8","fal9"]],
	"shuriken":[["shu0","shu1","shu2"],["shu4","shu5","shu6"],["shu7","shu8","shu9"]],
	"mago":[["mag0","mag1","mag2"],["mag4","mag5","mag6"],["mag7","mag8","mag9"]]
}
const FINALI := {
	"pugnali":["eclipse","dominion","judgement"],
	"katana":["kat3","kat10","kat11"],
	"falce":["fal3","fal10","fal11"],
	"shuriken":["shu3","shu10","shu11"],
	"mago":["mag3","mag10","mag11"]
}
const ARMI_LIST := ["pugnali","katana","falce","shuriken","mago"]
const LABELS := {"shadowstep":"Passo","smoke":"Cenere","bladedance":"Danza","veil":"Velo","knives":"Pugnali","flashcut":"Taglio","clone":"Riflesso","venom":"Veleno","chain":"Catena","mark":"Marchio","eclipse":"Eclissi","dominion":"Dominio","judgement":"Giudizio"}
var banco := 0
var finale := 0
var quanti := 16
var barra: VBoxContainer
var testo: Label
var info_lab: Label
var bank_btn: Button
var ult_btn: Button
var mob_btn: Button
var arma_btn := {}
var bolt: Array[MeshInstance3D]=[]
var bolt_i:=0
var spettri: Array[MeshInstance3D]=[]
var spettro_i:=0
var shurikens: Array[MeshInstance3D]=[]
var shuriken_i:=0
var hades_fire: Array[MeshInstance3D]=[]
var hades_fire_i:=0
var hades_ice: Array[MeshInstance3D]=[]
var hades_ice_i:=0
var bolt_tick:=0.0
var test_lab:=false

func setup(c: Dictionary) -> void:
	Tecniche.registra()
	super(c)

func begin_trial() -> void:
	var arena: Dictionary=layout.rooms[0]
	for q in layout.rooms:
		if q.kind=="boss": arena=q
		state[q.id].spawned=true
		state[q.id].cleared=true
	room=arena.id; seal=room; _in=arena.c
	player.global_position=_in
	player.reset_physics_interpolation()
	cam.snap()
	queue.clear()
	for u in usables: u.queue_free()
	usables.clear()
	hz.process_mode=Node.PROCESS_MODE_DISABLED
	spawn_rng.seed=741
	player.max_hp*=3.0
	player.hp=player.max_hp
	player.control=true
	playing=true
	Hub.bot={}
	Hub.clear()
	_crea_bolt()
	_crea_spettri()
	_crea_shurikens()
	_crea_hades_fx()
	_ui_lab()
	scegli("pugnali")
	_shadows()
	VFX.time_reset()
	if OS.has_feature("android"): Settings.v10_surface_hint(float(Settings.v.fps))
	test_lab="--lab-test" in OS.get_cmdline_user_args() and OS.has_feature("editor")
	if test_lab: _test_lab.call_deferred()

func _ui_lab() -> void:
	barra=VBoxContainer.new()
	barra.add_theme_constant_override("separation",4)
	barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	barra.offset_left=-405; barra.offset_right=405; barra.offset_top=17
	Game.hud.root.add_child(barra)
	var row1:=HBoxContainer.new()
	row1.alignment=BoxContainer.ALIGNMENT_CENTER
	barra.add_child(row1)
	for id in ARMI_LIST:
		var b:=UI.button(id.capitalize(),scegli.bind(id),112,20)
		row1.add_child(b)
		arma_btn[id]=b
	var row2:=HBoxContainer.new()
	row2.alignment=BoxContainer.ALIGNMENT_CENTER
	barra.add_child(row2)
	bank_btn=UI.button("Banco 1",cambia_banco,120,18); row2.add_child(bank_btn)
	ult_btn=UI.button("Finale 1",cambia_finale,110,18); row2.add_child(ult_btn)
	mob_btn=UI.button("Mob 16",cambia_mob,100,18); row2.add_child(mob_btn)
	row2.add_child(UI.button("Azzera",azzera,90,18))
	testo=UI.label("",19,UI.TXT,false,true)
	testo.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	barra.add_child(testo)
	info_lab=UI.label("",18,UI.DIM,false,true)
	info_lab.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	barra.add_child(info_lab)

func scegli(id: String) -> void:
	if not id in ARMI_LIST: return
	# Cambiare arma ripulisce le vecchie azioni senza toccare la campagna.
	Hub.clear()
	player.procs.later_.clear()
	player.procs.q.clear()
	player.procs.rebuild()
	for shot in Projectile.pool:
		if is_instance_valid(shot) and shot.on: shot.off()
	for sh in player.shades.duplicate():
		if is_instance_valid(sh): sh.t=0.0
	player.shades.clear()
	# Pulisce scie/particelle del test precedente, senza cancellare i segnali a terra dei nemici.
	for fx in [VFX._slash,VFX._glow,VFX._flare,VFX._ghosts,VFX._dist,VFX._lights]:
		for node in fx:
			if node.has_meta("tw"): (node.get_meta("tw") as Tween).kill()
			node.hide()
	for fx in VFX.pools.values():
		for node in fx:
			node.emitting=false
			node.hide()
	VFX._late.clear()
	for node in bolt+spettri+shurikens+hades_fire+hades_ice:
		if node.has_meta("tw"): (node.get_meta("tw") as Tween).kill()
		node.hide()
	player.scegli(id)
	_loadout()

func _loadout() -> void:
	var id: String=player.stile
	var banks: Array=BANCHI[id]
	var ults: Array=FINALI[id]
	banco=banco%banks.size()
	finale=finale%ults.size()
	Profile.d.load=(banks[banco] as Array).duplicate()
	Profile.d.ult=ults[finale]
	Game.hud.refresh()
	Game.hud.touch.refresh()
	if id!="pugnali":
		var attack_ic_name: String="skills/mag_attack_%d"%(banco%3) if id=="mago" else {"katana":"skills/kat_attack","falce":"skills/fal_attack","shuriken":"skills/shu_attack"}.get(id,"skills/kat_attack")
		var attack_icon:=UI.tex(attack_ic_name)
		Game.hud.icons[2].ic.texture=attack_icon
		Game.hud.touch.btn.attack.ic.texture=attack_icon
	var nomi:=PackedStringArray()
	for s in Profile.d.load+[Profile.d.ult]:
		nomi.append(LABELS.get(s,Tecniche.NAMES.get(s,s)))
	testo.text="   |   ".join(nomi)
	for a in arma_btn:
		arma_btn[a].disabled=a==id
	bank_btn.disabled=false
	ult_btn.disabled=false
	bank_btn.text="Banco %d/%d"%[banco+1,banks.size()]
	ult_btn.text="Finale %d/%d"%[finale+1,ults.size()]
	player.cds.clear()

func cambia_banco() -> void:
	banco=(banco+1)%(BANCHI[player.stile] as Array).size(); _loadout()
func cambia_finale() -> void:
	finale=(finale+1)%(FINALI[player.stile] as Array).size(); _loadout()
func cambia_mob() -> void:
	var nums: Array=[0,6,16,24]
	quanti=nums[(nums.find(quanti)+1)%nums.size()]
	mob_btn.text="Mob %d"%quanti
	retire()
	next_spawn_at=stat.t
func azzera() -> void:
	player.cds.clear()
	player.hp=player.max_hp
	player.energy=player.s.energy
	player.restore_dash(); player.restore_dash()
	popup(player.center()+Vector3.UP,"Pronto",Color("d4c8ff"),.8)

func _physics_process(dt: float) -> void:
	if not playing or over: return
	stat.t+=dt
	token_cd-=dt; kill_t-=dt
	_grid()
	if layout.room_at(player.global_position)!=room:
		player.global_position=_in
		player.reset_physics_interpolation()
	for e in tokens.keys():
		if not is_instance_valid(e) or e.dead or e.state!=Enemy.S.ATTACK: tokens.erase(e)
	if enemies.size()<quanti and stat.t>=next_spawn_at:
		next_spawn_at=stat.t+.16
		var q=location()
		if q!=null:
			var kind: String="skeleton"
			if quanti>=16:
				if not enemies.any(func(e): return e.id=="archer"): kind="archer"
				elif not enemies.any(func(e): return e.id=="golem"): kind="golem"
			var e:=spawn(kind,q)
			if is_instance_valid(e):
				e.alert=99
				e.dmg*=.26
				e.max_hp*=1.6
				e.hp=e.max_hp
	if player.hp<player.max_hp*.30: player.hp=player.max_hp
	if stat.t>=next_text:
		next_text=stat.t+.35
		var shown:=0
		for id in tally:
			var item: Array=tally[id]
			popup(item[0],str(roundi(item[1])),Color.WHITE,.8)
			shown+=1
			if shown==3: break
		tally.clear()
		info_lab.text="%d FPS  |  %d mob  |  %d uccisioni%s"%[Engine.get_frames_per_second(),enemies.size(),stat.kills,"  |  Concentrazione %d%%"%int(player.focus) if player.stile=="katana" else ""]

func _process(dt: float) -> void:
	if is_instance_valid(player) and is_instance_valid(world): world.follow(player.global_position,dt)
func perfect() -> void:
	super()
	if player.stile=="katana": player.focus=minf(100,player.focus+20)
func _on_death(_a: Actor) -> void:
	restart()
func checkpoint() -> void:
	pass

# Pool di fulmini a geometria condivisa; nessun nodo o luce creato mentre si combatte.
func _bolt_segment(st: SurfaceTool,a: Vector3,b: Vector3,w: float) -> void:
	for axis in [Vector3.RIGHT,Vector3.UP]:
		var pts: Array=[a-axis*w,b-axis*w,b+axis*w,a-axis*w,b+axis*w,a+axis*w]
		var uv: Array=[Vector2(a.z,0),Vector2(b.z,0),Vector2(b.z,1),Vector2(a.z,0),Vector2(b.z,1),Vector2(a.z,1)]
		for k in 6:
			st.set_uv(uv[k])
			st.add_vertex(pts[k])

func _crea_bolt() -> void:
	# Un solo materiale e una sola superficie per scarica: nucleo, alone e due ramificazioni.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(Mats.shader("lab_bolt"))
	var points: Array[Vector3]=[]
	for j in 9:
		points.append(Vector3(sin(j*2.7)*.14*sin(j*PI/8),cos(j*2.1)*.09*sin(j*PI/8),j/8.0))
	for j in 8: _bolt_segment(st,points[j],points[j+1],.063)
	for j in [2,5]:
		var a: Vector3=points[j]
		var sign_: float=1.0 if j==2 else -1.0
		var b:=a+Vector3(sign_*.16,.07,.07)
		_bolt_segment(st,a,b,.035)
		_bolt_segment(st,b,b+Vector3(sign_*.08,-.08,.12),.026)
	var mesh:=st.commit()
	for i in 28:
		var m:=MeshInstance3D.new()
		m.mesh=mesh
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m); m.hide(); bolt.append(m)

func scarica(a: Vector3,b: Vector3,_col: Color,w:=.85,dur:=.19) -> void:
	if bolt.is_empty() or a.distance_squared_to(b)<.04: return
	var m:=bolt[bolt_i]; bolt_i=(bolt_i+1)%bolt.size()
	if m.has_meta("tw"): (m.get_meta("tw") as Tween).kill()
	var d:=b-a
	var up:=Vector3.RIGHT if absf(d.normalized().dot(Vector3.UP))>.95 else Vector3.UP
	var xf:=Basis.looking_at(d.normalized(),up,true).rotated(d.normalized(),bolt_i*1.17).scaled_local(Vector3(w,w,d.length()))
	m.global_transform=Transform3D(xf,a)
	m.set_instance_shader_parameter("prog",0.0)
	m.show()
	var tw:=create_tween()
	tw.tween_method(func(t): m.set_instance_shader_parameter("prog",t),0.0,1.0,dur)
	tw.tween_callback(m.hide)
	m.set_meta("tw",tw)

func _test_lab() -> void:
	var errs:=0
	await get_tree().create_timer(1.0).timeout
	for id in ARMI_LIST:
		scegli(id)
		await get_tree().process_frame
		if id!="pugnali":
			Hub.bot={"move":Vector2(0,.75)}
			await get_tree().create_timer(.55).timeout
			Hub.bot={"move":Vector2(.75,0)}
			await get_tree().create_timer(.55).timeout
			Hub.bot={}
			await get_tree().create_timer(.20).timeout
		var before: int=player.colpi_lab
		for j in 4:
			player.act={}
			player.aim=Vector3.BACK
			player._attack(Vector3.ZERO)
			await get_tree().create_timer(.72).timeout
		var ids: Array=[]
		for bank in BANCHI[id]:
			for x in bank:
				if not x in ids: ids.append(x)
		ids.append_array(FINALI[id])
		var accepted:=0
		for s in ids:
			player.act={}; player.cds.clear(); player.energy=player.s.energy
			player.aim=Vector3.BACK; player.aim_pos=player.global_position+Vector3.BACK*2
			if player.skills.use(s,Vector3.ZERO): accepted+=1
			if s=="kat8":
				player.take(10.0,player.global_position+player.fwd()*1.5,{})
			await get_tree().create_timer(.55).timeout
		if id!="pugnali" and (player.colpi_lab<=before or accepted!=ids.size()): errs+=1
		if id in ["katana","falce"]:
			var pose=player.rig.get_meta("lab_pose")
			if pose.grip_samples<=0 or not is_finite(pose.grip_error): errs+=1
			print("LAB POSE ",id," n=",pose.grip_samples," scarto max ",snappedf(pose.grip_error,.001)," m")
		print("LAB TEST ",id," skills ",accepted,"/",ids.size()," colpi ",player.colpi_lab-before)
	print("LAB FINE ",errs)
	get_tree().quit(errs)

func _crea_spettri() -> void:
	var mesh:=ArrayMesh.new()
	var mat:=Armi.mat(Color("d16aff"),2.4)
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	Armi._pezzo(mesh,PackedVector2Array([Vector2(-.04,-.25),Vector2(.04,-.25),Vector2(.04,.05),Vector2(.10,.05),Vector2(.10,.10),Vector2(.045,.1),Vector2(.09,.85),Vector2(.03,1.28),Vector2(-.03,.86),Vector2(-.04,.10),Vector2(-.09,.10),Vector2(-.09,.05),Vector2(-.04,.05)]),.024,mat)
	for i in 16:
		var m:=MeshInstance3D.new()
		m.mesh=mesh
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m); m.hide(); spettri.append(m)

func spada_spettrale(q: Vector3,d: Vector3,dist:=3.8,dur:=.22,sc:=1.0) -> void:
	if spettri.is_empty(): return
	var dn:=d.normalized()
	if dn.length_squared()<.01: return
	var m:=spettri[spettro_i]; spettro_i=(spettro_i+1)%spettri.size()
	if m.has_meta("tw"): (m.get_meta("tw") as Tween).kill()
	var up:=Vector3.RIGHT if absf(dn.dot(Vector3.UP))>.95 else Vector3.UP
	var x:=up.cross(dn).normalized()
	m.global_transform=Transform3D(Basis(x,dn,x.cross(dn).normalized()).scaled(Vector3.ONE*sc),q)
	m.show()
	var tw:=create_tween()
	tw.tween_property(m,"global_position",q+dn*dist,dur)
	tw.tween_callback(m.hide)
	m.set_meta("tw",tw)

func _crea_shurikens() -> void:
	var mesh:=Armi.mesh("shuriken")
	for i in 28:
		var m:=MeshInstance3D.new()
		m.mesh=mesh
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m); m.hide(); shurikens.append(m)

func lancia_shuriken(q: Vector3,d: Vector3,dist:=9.0,dur:=.32,sc:=.85,spins:=3.5) -> void:
	if shurikens.is_empty(): return
	var dn:=d.normalized()
	if dn.length_squared()<.01: dn=Vector3.FORWARD
	var m:=shurikens[shuriken_i]; shuriken_i=(shuriken_i+1)%shurikens.size()
	if m.has_meta("tw"): (m.get_meta("tw") as Tween).kill()
	# Scala premium proporzionata (mai shuriken giganti fuori scala!)
	var clean_sc: float=clampf(sc*.46,.42,1.15)
	m.global_position=q
	m.rotation=Vector3(PI*.5,0,0)
	m.scale=Vector3.ONE*clean_sc
	m.show()
	var tw:=create_tween().set_parallel(true)
	tw.tween_property(m,"global_position",q+dn*dist,dur)
	tw.tween_property(m,"rotation:y",spins*TAU,dur)
	tw.chain().tween_callback(m.hide)
	m.set_meta("tw",tw)

# Carte incrociate (3 piani a stella) per effetti dipinti a mano in stile Hades: zero poligoni spigolosi!
func _star_card(sh: String,w: float,h: float) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(Mats.shader(sh))
	for k in 3:
		var a:=k*PI/3.0
		var rx:=Vector3(cos(a),0,sin(a))*(w*.5)
		var pts: Array=[
			[-rx,Vector2(0,1)],[rx,Vector2(1,1)],[rx+Vector3.UP*h,Vector2(1,0)],
			[-rx,Vector2(0,1)],[rx+Vector3.UP*h,Vector2(1,0)],[-rx+Vector3.UP*h,Vector2(0,0)]
		]
		for item in pts:
			st.set_uv(item[1])
			st.add_vertex(item[0])
	return st.commit()

func _crea_hades_fx() -> void:
	var m_fire:=_star_card("lab_hades_fire",1.55,2.35)
	var m_ice:=_star_card("lab_hades_ice",1.65,2.25)
	for i in 28:
		var f:=MeshInstance3D.new()
		f.mesh=m_fire
		f.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f); f.hide(); hades_fire.append(f)
		var ic:=MeshInstance3D.new()
		ic.mesh=m_ice
		ic.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ic); ic.hide(); hades_ice.append(ic)

func _run_hades(pool: Array[MeshInstance3D],idx_ref: int,xf: Transform3D,dur: float,move_to:=Vector3.INF) -> void:
	var m: MeshInstance3D=pool[idx_ref]
	if m.has_meta("tw"): (m.get_meta("tw") as Tween).kill()
	m.global_transform=xf
	m.set_instance_shader_parameter("prog",0.0)
	m.show()
	var tw:=create_tween().set_parallel(true)
	tw.tween_method(func(t): m.set_instance_shader_parameter("prog",t),0.0,1.0,dur)
	if move_to!=Vector3.INF:
		tw.tween_property(m,"global_position",move_to,dur)
	tw.chain().tween_callback(m.hide)
	m.set_meta("tw",tw)

func fiamma_hades(pos: Vector3,sc:=1.35,dur:=.58) -> void:
	if hades_fire.is_empty(): return
	var i:=hades_fire_i; hades_fire_i=(hades_fire_i+1)%hades_fire.size()
	var xf:=Transform3D(Basis(Vector3.UP,randf()*TAU).scaled(Vector3.ONE*sc),pos)
	_run_hades(hades_fire,i,xf,dur)

func onda_fuoco_hades(a: Vector3,d: Vector3,dist:=9.0,dur:=.32,sc:=1.0) -> void:
	if hades_fire.is_empty(): return
	var dn:=d.normalized()
	if dn.length_squared()<.01: dn=Vector3.FORWARD
	var i:=hades_fire_i; hades_fire_i=(hades_fire_i+1)%hades_fire.size()
	var up:=Vector3.RIGHT if absf(dn.dot(Vector3.UP))>.95 else Vector3.UP
	var x:=up.cross(dn).normalized()
	var xf:=Transform3D(Basis(x,dn,x.cross(dn).normalized()).scaled(Vector3(sc*.75,sc*1.15,sc*.75)),a)
	_run_hades(hades_fire,i,xf,dur,a+dn*dist)

func cristallo_hades(pos: Vector3,sc:=1.45,dur:=.95) -> void:
	if hades_ice.is_empty(): return
	var i:=hades_ice_i; hades_ice_i=(hades_ice_i+1)%hades_ice.size()
	var xf:=Transform3D(Basis(Vector3.UP,randf()*TAU).scaled(Vector3.ONE*sc),pos)
	_run_hades(hades_ice,i,xf,dur)

func lancia_ghiaccio_hades(a: Vector3,d: Vector3,dist:=11.0,dur:=.32,sc:=.95) -> void:
	if hades_ice.is_empty(): return
	var dn:=d.normalized()
	if dn.length_squared()<.01: dn=Vector3.FORWARD
	var i:=hades_ice_i; hades_ice_i=(hades_ice_i+1)%hades_ice.size()
	var up:=Vector3.RIGHT if absf(dn.dot(Vector3.UP))>.95 else Vector3.UP
	var x:=up.cross(dn).normalized()
	var xf:=Transform3D(Basis(x,dn,x.cross(dn).normalized()).scaled(Vector3(sc*.60,sc*1.25,sc*.60)),a)
	_run_hades(hades_ice,i,xf,dur,a+dn*dist)
