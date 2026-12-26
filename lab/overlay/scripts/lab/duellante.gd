extends Player
const Armi := preload("res://scripts/lab/armi.gd")
const Pose := preload("res://scripts/lab/pose.gd")
const Tecniche := preload("res://scripts/lab/skills.gd")
var stile := "pugnali"
var focus := 0.0
var parry := 0.0
var colpi_lab := 0
var lab_serial := 0
var _mago_aura_t := 0.0

func _ready() -> void:
	super()
	skills=Tecniche.new(self)
	_neon_pugnali()

func scegli(id: String) -> void:
	if id==stile: return
	act={}; rig.stop_action(); rig.position=Vector3.ZERO
	combo=0; combo_t=0; focus=0; parry=0
	cds.clear(); buffs.clear(); skills.fields.clear(); skills.whirls.clear()
	for tr in trails:
		tr.on=0
		tr.pts.clear()
		tr.im.clear_surfaces()
	if rig.has_meta("lab_pose"): rig.remove_meta("lab_pose")
	stile=id
	rig.equip("l","")
	rig.equip("r","")
	if stile=="pugnali":
		rig.set_meta("wr","-")
		rig.set_meta("wl","-")
		look_from_equip(rig)
		_neon_pugnali()
		return
	if stile=="mago":
		# Mago a mani nude con animazioni native del Rig (braccia 100% naturali!) + aura morbida sui palmi.
		for side in ["r","l"]:
			rig.equip(side,"dagger1")
			var wm: MeshInstance3D=rig.weapons[side]
			(wm.get_parent() as BoneAttachment3D).bone_name="hand_"+side
			wm.mesh=Armi.mesh("mago_aura")
			wm.material_override=null
			wm.position=Vector3(0,.06,0)
			wm.basis=Basis.IDENTITY
			wm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wm.set_meta("lab_base",Vector3.ZERO)
			wm.set_meta("lab_tip",Vector3(0,.10,0))
		return
	if stile=="shuriken":
		# Shuriken con animazioni native da Ninja (identiche a Pugnali, braccia 100% naturali!).
		for side in ["r","l"]:
			rig.equip(side,"dagger1")
			var wm: MeshInstance3D=rig.weapons[side]
			wm.mesh=Armi.mesh("shuriken_hand")
			wm.material_override=null
			wm.set_meta("lab_base",Vector3.ZERO)
			wm.set_meta("lab_tip",Vector3(0,.11,0))
		return
	rig.equip("r","sword" if stile=="katana" else "scythe")
	var w: MeshInstance3D=rig.weapons.r
	w.mesh=Armi.mesh(stile)
	w.material_override=null
	w.set_meta("lab_base",Vector3(0,.12,0) if stile=="katana" else Vector3(.06,1.04,0))
	w.set_meta("lab_tip",Vector3(.098,.98,0) if stile=="katana" else Vector3(1.13,.66,0))
	rig.set_meta("lab_pose",Pose.new(rig,self,stile))

func refresh(heal:=false) -> void:
	super(heal)
	# Gli strumenti di prova non cambiano equipaggiamento durante il combattimento.

func trail_col() -> Color:
	if buffs.has("fal_rage"): return Color("ff40b0")
	if buffs.has("kat_spirit"): return Color("e4b0ff")
	if stile=="mago":
		var b_idx: int=int(Run.cur.get("banco")) if Run.cur else 0
		return [Color("ff6218"),Color("48d8ff"),Color("b848ff")][b_idx%3]
	if stile=="shuriken": return Color("e058ff")
	return Color("bc30ff") if stile=="falce" else (Color("c86eff") if stile=="katana" else super())

func dmg_mult() -> float:
	var m: float=super()
	if buffs.has("kat_spirit"): m*=1.25
	if buffs.has("fal_rage"): m*=1.40
	return m

func _neon_pugnali() -> void:
	for w in rig.weapons.values():
		Armi.pugnale(w)

func _tick(dt: float) -> void:
	super(dt)
	parry=maxf(0,parry-dt)
	energy=s.energy
	if stile in ["shuriken","mago"] and not dead:
		var jump_y:=0.0
		if act.has("jump_h"):
			var u:=clampf(float(act.get("t",0.0))/maxf(.01,float(act.get("dur",.5))),0.0,1.0)
			var j0: float=float(act.get("jump_start",.04))
			var j1: float=float(act.get("jump_end",.88))
			if u>=j0 and u<=j1:
				jump_y=sin(PI*clampf((u-j0)/maxf(.05,j1-j0),0.0,1.0))*float(act.jump_h)
		rig.position.y=jump_y if jump_y>0.0 else move_toward(rig.position.y,0.0,dt*16.0)
	if stile=="mago" and not dead:
		var c:=trail_col()
		for side in ["r","l"]:
			if rig.weapons.has(side):
				(rig.weapons[side] as MeshInstance3D).set_instance_shader_parameter("col",Color(c.r,c.g,c.b,.82))

func _attack(dir: Vector3) -> void:
	if stile=="pugnali":
		super(dir)
		return
	if stile=="shuriken":
		_attack_shuriken()
		return
	if stile=="mago":
		_attack_mago()
		return
	var i:=combo%4
	combo=i+1
	combo_t=1.20
	var fal:=stile=="falce"
	var t:=acquire(aim,5.0 if fal else 4.5)
	var d:=flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length()>.05 else aim
	# Katana: combo rapidissima da vero spadaccino (Kesa -> Gyaku-kesa -> Suihei -> Kabuto-wari).
	# Falce: colpi ampi, pesanti e devastanti con finale a schianto aereo.
	var tempo: float=[.44,.40,.50,.62][i] if fal else [.31,.30,.37,.48][i]
	var hit: float=tempo*([.48,.46,.54,.62][i] if fal else [.36,.38,.45,.56][i])
	var r: float=([3.3,3.1,3.8,4.0] if fal else [2.6,2.6,3.0,3.3])[i]
	var arc: float=([150,165,260,120] if fal else [115,125,155,95])[i]
	var danno: float=([1.25,1.35,1.55,2.35] if fal else [1.10,1.20,1.40,2.10])[i]
	var gap:=clampf(flat_to(t.global_position).length()-t.radius-(1.9 if fal else 1.4),0.0,.78 if fal else 1.45) if t else (.22 if fal else .45)
	if gap>.95 or i==3:
		VFX.at(1,VFX.ghost.bind(rig,trail_col(),.24,null,null,.35))
	var extra: Dictionary={}
	if i==3:
		extra={"jump_h":.48 if fal else .34,"jump_start":.08,"jump_end":hit/tempo+.04}
	var on_hit:=func():
		var n:=fendente(d,r,arc,danno,"atk",i==3)
		if not fal and buffs.has("kat_spirit"):
			Run.cur.call("spada_spettrale",center()+d*.5,d,4.6,.18,1.15)
		if i==3:
			VFX.at(2,VFX.scar.bind(global_position+d*(r*.45),atan2(d.x,d.z),r*1.1,trail_col(),.42,.34 if fal else .22))
			if fal:
				VFX.at(2,VFX.ring.bind(global_position+d*1.1,3.2,trail_col(),.26))
			else:
				VFX.at(2,VFX.fx.bind("fin",global_position+d*1.0,d,.85))
		if n>0 and i==3:
			focus=minf(100,focus+(50 if buffs.has("kat_spirit") else 25))
			frenzy("precision",6)
	gesto(i,d,tempo,hit,.40 if fal else .68,on_hit,gap,extra)
	procs.fire("attack",{"src":"atk","e":t,"pos":global_position,"dir":d})

func gesto(id: int,d: Vector3,dur: float,hit: float,walk: float,fn: Callable,affondo:=0.0,extra: Dictionary={}) -> void:
	rig.stop_action()
	var speed:=1.0+minf(.35,tier*.06)
	if buffs.has("kat_spirit"): speed*=1.30
	if buffs.has("fal_rage"): speed*=1.28
	lab_serial+=1
	var windup:=func():
		if stile in ["katana","falce"]:
			for tr in trails:
				if tr.side=="r": tr.go(.22 if stile=="katana" else .30, .20 if stile=="katana" else .07)
			Audio.play("swing",global_position,1.12 if stile=="katana" else .86)
	var o: Dictionary={"lab":id,"lab_serial":lab_serial,"dir":d,"dur":dur,"hit":hit,"walk":walk,"spd":speed,"ca":hit+.08,"can":dur*.78,"ev":[[maxf(.02,hit-.09),windup],[hit,fn]]}
	if stile=="shuriken":
		o["a"]=["knives","atk2","knives","bladedance","atk4","knives","bladedance","mark"][clampi(id,0,7)]
		o["rs"]=1.45
	elif stile=="mago":
		o["a"]=["mark","knives","smoke","judgement","dominion","veil","clone","mark"][clampi(id,0,7)]
		o["rs"]=1.35
	if affondo>0.0:
		var width:=minf(.12,hit*.78)
		o.vel=func(tt: float) -> Vector3:
			return d*(affondo/width) if tt>=hit-width and tt<hit else Vector3.ZERO
	o.merge(extra,true)
	start(o)

func fendente(d: Vector3,r: float,arc: float,mult: float,src: String,forte:=false,col_override:=Color(-1,-1,-1)) -> int:
	colpi_lab+=1
	var c:=trail_col() if col_override.r<0 else col_override
	var g: int=act.get("lab",0)
	var fal:=stile=="falce"
	var tilts_kat: Array=[-.34,.36,-.08,.0,.04,.34,.0,-.22,-.34,.0,.42,.0]
	var pitches_kat: Array=[.08,-.06,-.04,.64,.0,.14,.0,.06,-.12,.0,-.10,.68]
	var tilts_fal: Array=[-.32,.38,.18,.0,.12,-.42,.0,.14,.0,-.36,.36,.0]
	var pitches_fal: Array=[.04,-.10,.10,.60,.10,-.12,.58,.04,.0,.14,-.14,.64]
	var idx:=clampi(g,0,11)
	var tilt: float=(tilts_fal if fal else tilts_kat)[idx]
	var pitch: float=(pitches_fal if fal else pitches_kat)[idx]
	var q:=global_position+Vector3.UP*(.90 if fal else 1.02)
	var yaw_:=atan2(d.x,d.z)
	var old:=VFX.pri
	VFX.pri=2
	VFX.slash(q,yaw_,r,arc,tilt,g==1 or g==5 or g==10,c,.26 if fal else .20,pitch,2 if fal else 1)
	if forte:
		VFX.slash(q+Vector3.UP*.08,yaw_+.05,r*1.05,arc,tilt*(.6 if fal else -1.0),not (g==1 or g==5),c.lerp(Color.WHITE,.32),.22,pitch,2 if fal else 1)
	VFX.pri=old
	var hits:=area(global_position+d*.30,r,d,arc)
	var count:=0
	var primo: Enemy
	for e in hits:
		if Run.cur.layout.muro(global_position,e.global_position): continue
		var dealt:=deal(e,mult,{"src":src,"kb":4.2 if forte else 1.8,"type":"shadow" if fal else "phys"})
		if dealt>0:
			if not primo: primo=e
			count+=1
			if fal and count<=(4 if forte else 2):
				Run.cur.call("scarica",q+d*.8,e.center(),c,1.0 if forte else .82)
	if fal:
		Run.cur.call("scarica",rig.base("r"),rig.tip("r"),c,.9)
		if forte or count==0: Run.cur.call("scarica",q+d*.5,q+d*r+Vector3.UP*.24,c,.95)
	if count>0:
		VFX.at(2,VFX.flare.bind(primo.center(),1.35 if forte else .68,c,.15))
		VFX.at(2,VFX.burst.bind("magic",primo.center(),d,c,1.35 if forte else .68))
		VFX.shake(.28 if forte else .10)
		VFX.hitstop(38.0 if forte else 15.0,forte)
		Hub.rumble(.60 if forte else .25,.07)
	return count

func potente() -> float:
	if focus < 99: return 1.0
	focus=0
	VFX.at(2,VFX.flare.bind(center(),2.2,Color("f6d6ff"),.24))
	VFX.at(2,VFX.ring.bind(global_position,3.2,Color("e5a8ff"),.28))
	return 1.65

func take(n: float,from: Vector3,o: Dictionary={}) -> bool:
	if stile=="katana" and parry>0 and not o.get("ground",false):
		var d:=flat_to(from).normalized()
		if d.dot(fwd())>-.35:
			parry=0
			focus=minf(100,focus+50)
			frenzy("precision",15)
			inv=.70
			skills.call("kat_counter",d,from)
			return false
	return super(n,from,o)

func _attack_shuriken() -> void:
	var i:=combo%4
	combo=i+1
	combo_t=1.15
	var t:=acquire(aim,11.0)
	var d:=flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length()>.05 else aim
	var c:=trail_col()
	var tempo: float=[.26,.25,.30,.40][i]
	var hit: float=tempo*.36
	var extra: Dictionary={"jump_h":.55,"jump_start":.08,"jump_end":.72} if i==3 else {}
	var fn := func():
		colpi_lab+=1
		var fans: Array=[[0.0],[-.09,.09],[-.16,0.0,.16],[-.28,-.14,0.0,.14,.28]]
		var angs: Array=fans[i]
		for a in angs:
			var wd:=d.rotated(Vector3.UP,a)
			Projectile.fire(self,center()+wd*.5,wd,{"kind":"blade","spd":26.0,"life":.42,"mult":[.95,.85,.80,.90][i],"pierce":i==3,"r":.55,"col":c,"src":"atk"})
			Run.cur.call("lancia_shuriken",center()+wd*.5,wd,10.5,.38,1.15 if i<3 else 1.35,4.0)
		Audio.play("throw",global_position,1.15+i*.08)
		if i==3:
			VFX.at(2,VFX.ghost.bind(rig,c,.24,null,null,.38))
			VFX.at(2,VFX.flare.bind(center()+d*.7,1.2,c,.14))
	gesto(i,d,tempo,hit,.82,fn,0.0,extra)
	procs.fire("attack",{"src":"atk","e":t,"pos":global_position,"dir":d})

func _attack_mago() -> void:
	var i:=combo%4
	combo=i+1
	combo_t=1.20
	var t:=acquire(aim,12.0)
	var d:=flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length()>.05 else aim
	var elem: int=(int(Run.cur.get("banco")) if Run.cur else 0)%3
	var c:=trail_col()
	var tempo: float=[.30,.30,.36,.48][i]
	var hit: float=tempo*.40
	var fn := func():
		colpi_lab+=1
		var orig:=center()+d*.60
		VFX.at(2,VFX.flare.bind(orig,1.1 if i<3 else 1.6,c,.15))
		if elem==0:
			# FUOCO (Hades): lingue di fuoco dipinte dai palmi + colonna di fuoco al 4o colpo!
			VFX.at(2,VFX.burst.bind("fire",orig,d,c,.85))
			Audio.play("fire" if i<3 else "blast",global_position,.92+i*.04)
			if i<3:
				var angs: Array=[0.0] if i<2 else [-.12,.12]
				for a in angs:
					var wd:=d.rotated(Vector3.UP,a)
					Projectile.fire(self,orig,wd,{"kind":"blade","spd":23.0,"life":.48,"mult":1.15 if i<2 else .95,"pierce":false,"r":.75,"col":c,"src":"atk"})
					Run.cur.call("onda_fuoco_hades",orig,wd,10.0,.36,.75)
			else:
				var boom: Vector3=t.global_position if t else Run.cur.ray_floor(global_position,d,8.0)
				Run.cur.call("fiamma_hades",boom,1.65,.62)
				VFX.at(2,VFX.burst.bind("fire",boom+Vector3.UP*.4,Vector3.UP,c,1.8))
				VFX.at(2,VFX.burst.bind("ember",boom+Vector3.UP*.5,Vector3.UP,Color("ffaa28"),1.4))
				VFX.at(2,VFX.ring.bind(boom,3.6,c,.30))
				for e in area(boom,3.6):
					if not Run.cur.layout.muro(global_position,e.global_position):
						deal(e,1.95,{"src":"atk","type":"fire","kb":3.5})
				VFX.shake(.25)
		elif elem==1:
			# GHIACCIO (Hades): lance dipinte a china + 3 cristalli di ghiaccio Hades al 4o colpo!
			VFX.at(2,VFX.burst.bind("shard",orig,d,c,.85))
			Audio.play("cast" if i<3 else "blast",global_position,1.15)
			if i<3:
				var angs: Array=[0.0] if i<2 else [-.12,.12]
				for a in angs:
					var wd:=d.rotated(Vector3.UP,a)
					Projectile.fire(self,orig,wd,{"kind":"blade","spd":25.0,"life":.46,"mult":1.1 if i<2 else .95,"pierce":i==2,"r":.65,"col":c,"src":"atk"})
					Run.cur.call("lancia_ghiaccio_hades",orig,wd,10.5,.36,.80)
			else:
				var boom: Vector3=t.global_position if t else Run.cur.ray_floor(global_position,d,7.5)
				for k in 3:
					var sp:=boom+Vector3(cos(k*TAU/3.0),0,sin(k*TAU/3.0))*1.1
					Run.cur.call("cristallo_hades",sp,1.25,.80)
				VFX.at(2,VFX.burst.bind("shard",boom+Vector3.UP*.6,Vector3.UP,Color("d8f8ff"),1.6))
				VFX.at(2,VFX.ring.bind(boom,3.6,c,.30))
				for e in area(boom,3.6):
					if not Run.cur.layout.muro(global_position,e.global_position):
						deal(e,1.85,{"src":"atk","type":"shadow","kb":2.5})
						e.add_status("slow",1.6,{"v":.45})
				VFX.shake(.24)
		else:
			# FULMINI: saette dirette dai palmi + catena elettrica al 4o colpo (suono magico, zero tintinnio!).
			VFX.at(2,VFX.burst.bind("spark",orig,d,c,.9))
			Audio.play("cast" if i<3 else "blast",global_position,.95 if i<3 else 1.32)
			if i<3:
				var tgt: Vector3=t.center() if t else orig+d*9.0
				Run.cur.call("scarica",orig,tgt,c,1.05,.20)
				if t and not t.dead:
					deal(t,1.25,{"src":"atk","type":"shadow","kb":1.5})
					VFX.at(2,VFX.flare.bind(t.center(),1.2,Color("e4f6ff"),.14))
			else:
				var last: Vector3=orig
				var cnt:=0
				for e in area(global_position+d*4.5,5.5):
					if Run.cur.layout.muro(global_position,e.global_position): continue
					Run.cur.call("scarica",last,e.center(),c,1.25,.24)
					deal(e,1.75,{"src":"atk","type":"shadow","kb":2.5})
					last=e.center()
					cnt+=1
					if cnt>=3: break
				if cnt==0: Run.cur.call("scarica",orig,orig+d*9.5,c,1.2,.24)
				VFX.shake(.24)
	gesto(i if i<3 else 2,d,tempo,hit,.78,fn,0.0,{})
	procs.fire("attack",{"src":"atk","e":t,"pos":global_position,"dir":d})
