extends PlayerSkills
const ULTS := ["kat3","kat10","kat11","fal3","fal10","fal11","shu3","shu10","shu11","mag3","mag10","mag11"]
const ALL_ULTS := ["eclipse","dominion","judgement","kat3","kat10","kat11","fal3","fal10","fal11","shu3","shu10","shu11","mag3","mag10","mag11"]
const NAMES := {
	"kat0":"Taglio Iaido","kat1":"Raffica Lunare","kat2":"Mille Tagli","kat3":"Dimensione Tagliata",
	"kat4":"Lame Orbitanti","kat5":"Scia del Vento","kat6":"Sigillo della Lama",
	"kat7":"Stoccata Drago","kat8":"Contrattacco","kat9":"Croce del Vuoto",
	"kat10":"Mille Spade","kat11":"Stella Lunare",
	"fal0":"Furia del Mietitore","fal1":"Vortice dell'Abisso","fal2":"Balzo del Cataclisma","fal3":"Mietitore Cataclisma",
	"fal4":"Catena del Fulmine","fal5":"Pilastro del Cielo","fal6":"Carica del Titano",
	"fal7":"Furia Berserker","fal8":"Falce Boomerang","fal9":"Ghigliottina",
	"fal10":"Furia del Tuono","fal11":"Spaccaterra",
	"shu0":"Fuma Gigante","shu1":"Rimbalzo Letale","shu2":"Capriola Mortale","shu3":"Maelstrom Fuma",
	"shu4":"Cerchio di Lame","shu5":"Scatto con Mine","shu6":"Lama Cacciatrice",
	"shu7":"Mitraglia Kunai","shu8":"Rete Tagliente","shu9":"Tornado Shuriken",
	"shu10":"Pioggia Cremisi","shu11":"Gabbia di Fili",
	"mag0":"Esplosione Solare","mag1":"Soffio del Drago","mag2":"Passo di Cenere","mag3":"Inferno Cataclismico",
	"mag4":"Lance di Ghiaccio","mag5":"Spuntoni Glaciali","mag6":"Nova Glaciale",
	"mag7":"Tempesta a Catena","mag8":"Sfera del Fulmine","mag9":"Schiocco del Tuono",
	"mag10":"Era Glaciale","mag11":"Ira di Zeus"}
const DATA := {
	"kat0":[3.4,2.8,7.5,"dir"],"kat1":[4.2,1.6,12.0,"dir"],"kat2":[3.8,2.6,5.0,"dir"],"kat3":[7.0,1.2,8.5,"self"],
	"kat4":[4.4,1.1,6.5,"dir"],"kat5":[3.6,1.8,5.5,"dir"],"kat6":[4.2,2.9,6.0,"dir"],
	"kat7":[4.5,1.0,4.0,"self"],"kat8":[3.8,2.6,4.2,"dir"],"kat9":[4.4,3.4,11.0,"dir"],
	"kat10":[7.0,1.1,7.0,"self"],"kat11":[7.0,4.8,15.0,"dir"],
	"fal0":[3.6,1.6,4.4,"dir"],"fal1":[4.5,1.2,6.2,"self"],"fal2":[4.0,2.5,6.8,"dir"],"fal3":[7.0,1.3,8.8,"self"],
	"fal4":[3.8,1.5,9.0,"dir"],"fal5":[4.5,1.2,5.5,"dir"],"fal6":[4.0,2.4,8.0,"dir"],
	"fal7":[4.5,1.0,4.5,"self"],"fal8":[3.8,1.9,10.0,"dir"],"fal9":[4.2,3.1,4.8,"dir"],
	"fal10":[7.0,1.2,6.5,"self"],"fal11":[7.0,2.6,9.0,"self"],
	"shu0":[3.8,1.3,10.0,"dir"],"shu1":[3.6,1.5,10.0,"dir"],"shu2":[3.8,1.2,7.0,"dir"],"shu3":[7.0,1.2,8.5,"self"],
	"shu4":[4.2,2.2,5.5,"self"],"shu5":[3.8,1.8,6.5,"dir"],"shu6":[4.4,1.0,6.0,"self"],
	"shu7":[3.6,.65,10.0,"dir"],"shu8":[4.0,2.2,9.0,"dir"],"shu9":[4.0,1.4,6.5,"self"],
	"shu10":[7.0,1.1,9.0,"self"],"shu11":[7.0,3.2,8.5,"self"],
	"mag0":[3.6,2.1,10.0,"dir"],"mag1":[4.0,1.1,11.0,"dir"],"mag2":[3.8,2.0,6.5,"dir"],"mag3":[7.0,1.4,9.0,"self"],
	"mag4":[4.4,1.0,7.5,"dir"],"mag5":[3.8,1.9,10.0,"dir"],"mag6":[4.0,2.2,5.5,"self"],
	"mag7":[3.8,1.1,10.0,"dir"],"mag8":[4.2,3.2,9.0,"dir"],"mag9":[4.0,2.3,8.5,"self"],
	"mag10":[7.0,1.6,9.5,"self"],"mag11":[7.0,1.2,16.0,"dir"]}

static func registra() -> void:
	for id in DATA:
		var v: Array=DATA[id]
		DB.skills[id]={"n":[NAMES[id],NAMES[id]],"d":["",""],"syn":["",""],"br":"blade","cost":0,"cd":v[0],"mult":v[1],"mr":0.0,"rng":v[2],"rad":v[2],"aim":v[3],"ult":id in ULTS}

static func is_ult(id: String) -> bool:
	return id in ALL_ULTS or DB.skills.get(id, {}).get("ult", false)

static func skill_name(id: String) -> String:
	if NAMES.has(id):
		return NAMES[id]
	if DB.skills.has(id):
		return DB.tx(DB.skills[id].n)
	return id

func use(id: String, dir: Vector3) -> bool:
	if p.st.has("silenzio") or id == "" or not DB.skills.has(id):
		return false
	var ult := is_ult(id)
	# In spedizione l'Ultimate si carica combattendo; in Armeria è libera sul cooldown.
	if ult and not bool(p.get("armory_mode")) and float(p.get("ult_charge")) < 99.5:
		Audio.ui("deny", -8)
		return false
	var used := super(id, dir)
	if used:
		if ult and not bool(p.get("armory_mode")):
			p.set("ult_charge", 0.0)
		var c := Color("d878ff") if id != "venom" else Color("94ff53")
		VFX.at(2, VFX.flare.bind(p.center(), 0.75 if not ult else 1.25, c, 0.18))
		if p.has_method("on_skill_used"):
			p.call("on_skill_used", id, dir)
	return used

func val(id: String) -> Dictionary:
	var v := super(id)
	v.cost = 0
	var base_cd := minf(float(v.cd), 7.0 if is_ult(id) else 5.5)
	if Run.cur and Run.cur.has_method("ricarica"):
		base_cd *= float(Run.cur.call("ricarica"))
	if p.get("modifiers") != null:
		v.mult = float(v.mult) * p.modifiers.dmg_bonus(id)
		base_cd *= p.modifiers.cd_mult(id)
	var fattori:=preload("res://scripts/combat/vie.gd").fattori(str(p.get("stile")),id)
	v.mult = float(v.mult) * fattori.x
	v.cd = base_cd * fattori.y
	return v

func cooldown(id: String) -> float:
	# PlayerSkills.cooldown passa già da val(), inclusi sigilli e Forgia.
	return super(id)

# ==============================================================================
# KATANA — Iaido, Raffica Lunare, Contrattacco Attivo, Giudizio della Luna
# ==============================================================================

## kat0: Taglio Iaido (Battojutsu lampo 7.5m + tagli a croce ritardati su tutti i bersagli)
func _kat0(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var c: Color=p.trail_col()
	var sliced: Array=[]
	Audio.play("charge",p.global_position,1.35)
	VFX.at(2,VFX.flare.bind(p.center()-d*.2,1.1,Color("f2d8ff"),.16))
	p.gesto(4,d,.56,.16,.15,func():
		var q: Vector3=p.global_position
		var end: Vector3=Run.cur.ray_floor(q,d,7.5)
		VFX.pri=2
		VFX.fx("flash_in",q,d)
		for i in 5:
			p.global_position=q.lerp(end,float(i)/5.0)
			p.rig.global_position=p.global_position
			VFX.ghost(p.rig,c.lerp(Color.WHITE,.25),.34,null,null,.42)
		p.global_position=end
		p.rig.position=Vector3.ZERO
		p.reset_physics_interpolation()
		var yaw_:=atan2(d.x,d.z)
		VFX.beam(q+Vector3.UP*.95,end+Vector3.UP*.95,.55,c.lerp(Color.WHITE,.35),.28)
		VFX.scar((q+end)*.5,yaw_,q.distance_to(end)+1.6,c,.65,.42)
		VFX.fx("flash_out",end,d)
		VFX.pri=1
		Audio.play("flash",end,1.15)
		Run.cur.call("spada_spettrale",q+Vector3.UP+d*.6,d,q.distance_to(end)+2.5,.20,1.25)
		for e in Run.cur.near_enemies(q.lerp(end,.5),5.2):
			if e.dead or Run.cur.layout.muro(q,e.global_position): continue
			if Geometry3D.get_closest_point_to_segment(e.global_position,q,end).distance_to(e.global_position)<1.55+e.radius:
				sliced.append(e)
				p.deal(e,v.mult*.45*m,{"src":"kat0","kb":.8,"type":"phys"})
				VFX.at(2,VFX.flare.bind(e.center(),1.1,Color.WHITE,.14))
		p.fendente(d,3.2,135,v.mult*.55*m,"kat0",false)
	,0.0,{"crouch":.15,"inv":.42,"ca":.40,"can":.48})
	# Esplosione ritardata in posa Zanshin: tagli a croce su ogni nemico attraversato!
	p.act.ev.append([.35,func():
		if p.stile!="katana": return
		Audio.play("perfect",p.global_position,1.25)
		VFX.shake(.35 if sliced.size() else .14)
		if sliced.size(): VFX.hitstop(40.0,true)
		for e in sliced:
			if not is_instance_valid(e) or e.dead: continue
			var yaw_:=randf()*TAU
			VFX.at(2,VFX.slash.bind(e.center(),yaw_,2.3,170,.85,false,c.lerp(Color.WHITE,.4),.24,.0,1))
			VFX.at(2,VFX.slash.bind(e.center(),yaw_+.4,2.3,170,-.85,true,c,.26,.0,1))
			VFX.at(2,VFX.flare.bind(e.center(),1.65,Color("f7e4ff"),.18))
			VFX.at(2,VFX.burst.bind("crit",e.center(),Vector3.UP,c,1.1))
			p.deal(e,v.mult*.85*m,{"src":"kat0","crit":m>1.1,"kb":3.5,"type":"phys"})
			if m>1.1:
				Run.cur.call("spada_spettrale",e.center()-d*1.2,d,3.4,.18,1.15)
	])
	return true

## kat1: Raffica Lunare (3 onde crescenti concatenati a raffica + vortice finale)
func _kat1(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var c: Color=p.trail_col()
	var fire_wave:=func(ang_list: Array,mult_w: float,sp_scale: float):
		for a in ang_list:
			var wd:=d.rotated(Vector3.UP,a)
			Projectile.fire(p,p.center()+wd*.6,wd,{"kind":"blade","spd":24.0,"life":.52,"mult":v.mult*mult_w*m,"pierce":true,"r":1.05,"col":c,"src":"kat1"})
			Run.cur.call("spada_spettrale",p.center()+wd*.5,wd,5.0,.22,sp_scale)
	p.gesto(5,d,.58,.11,.45,func():
		VFX.at(1,VFX.ghost.bind(p.rig,c,.26,null,null,.38))
		p.fendente(d,2.9,150,.75*m,"kat1",false)
		fire_wave.call([-.14,.14],.65,1.0)
		Audio.play("swing",p.global_position,1.25)
	,.85,{"ca":.48,"can":.54,"inv":.25})
	p.act.ev.append([.25,func():
		if p.stile!="katana": return
		p.act["lab"]=8
		VFX.at(1,VFX.ghost.bind(p.rig,c.lerp(Color.WHITE,.2),.28,null,null,.40))
		p.fendente(d,3.1,165,.85*m,"kat1",false)
		fire_wave.call([-.24,0.0,.24],.75,1.15)
		Audio.play("swing",p.global_position,1.38)
	])
	p.act.ev.append([.41,func():
		if p.stile!="katana": return
		p.act["lab"]=2
		p.act["spin_turns"]=1.0
		p.act["spin_start"]=.66
		p.act["spin_end"]=.96
		VFX.at(2,VFX.ghost.bind(p.rig,Color("f0c8ff"),.34,null,null,.48))
		p.fendente(d,3.8,320,1.25*m,"kat1",true)
		var fan: Array=[-.42,-.21,0.0,.21,.42] if m>1.1 else [-.28,0.0,.28]
		fire_wave.call(fan,.95,1.35)
		VFX.at(2,VFX.scar.bind(p.global_position+d*2.2,atan2(d.x,d.z),4.8,c,.45,.30))
		VFX.at(2,VFX.ring.bind(p.global_position,3.8,c,.28))
		VFX.at(2,VFX.distort.bind(p.center()+d,2.8,.28,.9))
		Audio.play("flash",p.global_position,1.2)
	])
	return true

## kat2: Mille Tagli (raffica fulminea di 8 stoccate e tagli davanti al Samurai + affondo finale!)
func _kat2(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var c: Color=p.trail_col()
	var t: Enemy=p.nearest(p.global_position,5.5,d,130)
	var dir_: Vector3=p.flat_to(t.global_position).normalized() if t else d
	for tr in p.trails:
		if tr.side=="r": tr.go(.62,.14)
	var flurry_hit := func(idx: int):
		if p.stile!="katana": return
		var yaw_:=atan2(dir_.x,dir_.z)+randf_range(-.38,.38)
		var pt:=p.center()+dir_*randf_range(1.4,3.4)+Vector3(randf_range(-.6,.6),randf_range(-.25,.35),randf_range(-.6,.6))
		VFX.at(2,VFX.slash.bind(pt,yaw_,2.5,145,randf_range(-1.0,1.0),idx%2==1,c.lerp(Color.WHITE,.35),.18,.0,1))
		if idx%2==0:
			Run.cur.call("spada_spettrale",p.center()+dir_*.5,dir_.rotated(Vector3.UP,randf_range(-.28,.28)),4.6,.15,1.05)
		Audio.play("swing",p.global_position,1.30+idx*.06)
		for e in p.area(p.global_position+dir_*1.6,3.8,dir_,115):
			if not Run.cur.layout.muro(p.global_position,e.global_position):
				p.deal(e,v.mult*.24*m,{"src":"kat2","kb":.4,"type":"phys"})
	var fin_thrust := func():
		if p.stile!="katana": return
		p.act["lab"]=15
		p.fendente(dir_,4.5,110,v.mult*1.1*m,"kat2",true)
		VFX.at(2,VFX.beam.bind(p.center(),p.center()+dir_*5.0,.55,Color("f6dcff"),.24))
		Run.cur.call("spada_spettrale",p.center(),dir_,5.5,.20,1.5)
		Audio.play("flash",p.global_position,1.15)
		p.focus=minf(100.0,p.focus+35.0)
		VFX.hitstop(38.0,true)
		VFX.shake(.40)
	p.gesto(14,dir_,.66,.06,.20,func(): flurry_hit.call(0),.55,{"flicker":7.0,"inv":.45,"ca":.56,"can":.62})
	for k in range(1,7):
		p.act.ev.append([.06+k*.065,flurry_hit.bind(k)])
	p.act.ev.append([.54,fin_thrust])
	return true

## Chiamato da duellante.take() quando la parata Kamae devia un attacco nemico!
func kat_counter(d: Vector3,from: Vector3) -> void:
	var c:=Color("f4c8ff")
	VFX.slow(.15,.28)
	VFX.at(2,VFX.fx.bind("perfect",p.global_position,d))
	Audio.play("perfect",p.global_position,1.0)
	var e: Enemy=p.nearest(from,2.8)
	var start_pos: Vector3=p.global_position
	if e:
		var behind: Vector3=Run.cur.free_spot(e.global_position+d*(e.radius+1.1),e.global_position)
		VFX.at(2,VFX.ghost.bind(p.rig,c,.42,null,null,.55))
		p.global_position=behind
		p.reset_physics_interpolation()
		d=p.flat_to(e.global_position).normalized()
		p.yaw=atan2(d.x,d.z)
		VFX.at(2,VFX.beam.bind(start_pos+Vector3.UP,behind+Vector3.UP,.52,c,.28))
	p.gesto(10,d,.44,.06,.20,func():
		p.fendente(d,3.6,180,1.45,"kat2",false,c)
		Run.cur.call("spada_spettrale",p.center(),d,4.2,.18,1.25)
		Audio.play("swing",p.global_position,1.35)
	,0.0,{"inv":.65,"ca":.34,"can":.40})
	p.act.ev.append([.15,func():
		if p.stile!="katana": return
		p.act["lab"]=7
		p.fendente(d,3.7,190,1.55,"kat2",false,c)
		Audio.play("swing",p.global_position,1.5)
	])
	p.act.ev.append([.25,func():
		if p.stile!="katana": return
		p.act["lab"]=3
		p.fendente(d,4.0,220,2.45,"kat2",true,c)
		VFX.at(2,VFX.fx.bind("step_hit",p.global_position,d))
		VFX.hitstop(46.0,true)
		VFX.shake(.45)
		Audio.play("flash",p.global_position,1.1)
	])

## kat3: FINALE 1 KATANA — Dimensione Tagliata (6 sfere di tagli dimensionali mentre il Samurai estrae fermo + CLICK finale!)
func _kat3(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var origin: Vector3=p.global_position
	var c: Color=p.trail_col()
	Run.cur.darken(2.8)
	Audio.play("ult",origin,1.18)
	VFX.at(2,VFX.fx.bind("judge_charge",origin,d))
	VFX.slow(.14,.35)
	var spheres: Array[Vector3]=[]
	var foes: Array=p.area(origin,v.rad)
	for i in 6:
		if i<foes.size():
			spheres.append(foes[i].global_position)
		else:
			var ang:=i*TAU/6.0+randf_range(-.2,.2)
			spheres.append(origin+Vector3(sin(ang),0,cos(ang))*randf_range(2.6,5.8))
	var spawn_sphere := func(idx: int):
		if p.stile!="katana": return
		var sp: Vector3=spheres[idx]
		VFX.pri=2
		VFX.glow(3,sp+Vector3.UP*1.1,Vector3(2.4,2.4,2.4),Color("9640ff"),.75)
		VFX.ring(sp,2.6,c.lerp(Color.WHITE,.3),.35)
		for k in 3:
			VFX.slash(sp+Vector3.UP*1.05,randf()*TAU,2.5,190,randf_range(-1.15,1.15),k%2==1,c.lerp(Color.WHITE,.4),.30,.0,1)
		VFX.pri=1
		Run.cur.call("spada_spettrale",sp+Vector3.UP*1.1-Vector3(1.5,0,0),Vector3(1,0,0),3.0,.18,1.1)
		Audio.play("swing",sp,1.25+idx*.06)
		p.colpi_lab+=1
		for e in p.area(sp,2.8):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*.75*m,{"src":"kat3","kb":.3,"type":"shadow"})
		VFX.shake(.14)
	var zanshin_shatter := func():
		if p.stile!="katana": return
		p.act["lab"]=9
		p.act["flicker"]=0.0
		Audio.play("perfect",origin,1.05)
		Audio.play("blast",origin,1.15)
		for sp in spheres:
			VFX.at(2,VFX.fx.bind("step_hit",sp,Vector3.FORWARD,1.05))
			VFX.at(2,VFX.ring.bind(sp,3.4,Color("f4d8ff"),.34))
			VFX.at(2,VFX.scar.bind(sp,randf()*TAU,3.8,c,.85,.40))
			for e in p.area(sp,3.2):
				if not Run.cur.layout.muro(origin,e.global_position):
					p.deal(e,v.mult*2.1*m,{"src":"kat3","crit":true,"kb":5.0,"type":"shadow"})
		VFX.at(2,VFX.distort.bind(origin+Vector3.UP,6.5,.45,1.5))
		VFX.hitstop(58.0,true)
		VFX.shake(.75)
		Hub.rumble(1.0,.30)
	p.rig.stop_action()
	p.lab_serial+=1
	var evs: Array=[]
	for i in 6:
		evs.append([.14+i*.10,spawn_sphere.bind(i)])
	evs.append([.96,zanshin_shatter])
	p.start({"lab":12,"lab_serial":p.lab_serial,"dir":d,"dur":1.28,"hit":.96,"walk":0.0,"flicker":9.0,"inv":1.45,"nododge":true,"ca":1.15,"can":1.22,"ev":evs})
	return true

# ==============================================================================
# FALCE / BERSERKER — Furia del Mietitore, Vortice, Balzo, Apocalisse
# ==============================================================================

func _chain_lightning(origin: Vector3,max_targets: int,rad: float,mult: float,src: String,c: Color,from_sky:=false) -> int:
	var count:=0
	var last: Vector3=origin
	for e in p.area(origin,rad):
		if Run.cur.layout.muro(origin,e.global_position): continue
		var a: Vector3=e.global_position+Vector3.UP*8.5 if from_sky else last
		Run.cur.call("scarica",a,e.center(),c,1.15 if from_sky else .95,.24 if from_sky else .19)
		if mult>0.0:
			p.deal(e,mult,{"src":src,"type":"shadow","kb":2.2})
		VFX.at(2,VFX.flare.bind(e.center(),1.15,c,.14))
		last=e.center()
		count+=1
		if count>=max_targets: break
	return count

## fal0: Furia del Mietitore (3 colpi frenetici concatenati -> salto aereo e schianto tonante!)
func _fal0(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	p.gesto(4,d,.80,.15,.40,func():
		VFX.at(1,VFX.ghost.bind(p.rig,c,.28,null,null,.38))
		p.fendente(d,4.1,220,v.mult*.80,"fal0",false)
		_chain_lightning(p.center()+d,3,4.8,.35,"fal0",c)
		Audio.play("swing",p.global_position,.88)
	,.95,{"ca":.66,"can":.74,"inv":.25})
	p.act.ev.append([.35,func():
		if p.stile!="falce": return
		p.act["lab"]=1
		VFX.at(1,VFX.ghost.bind(p.rig,c,.28,null,null,.40))
		p.fendente(d,4.2,235,v.mult*.95,"fal0",false)
		for e in p.area(p.global_position+d*1.4,4.2):
			if not e.is_boss and not Run.cur.layout.muro(p.global_position,e.global_position):
				e.knock=(p.global_position+d*1.2-e.global_position).limit_length(1.0)*5.5
		Audio.play("swing",p.global_position,.80)
	])
	p.act.ev.append([.44,func():
		if p.stile!="falce": return
		p.act["lab"]=6
		p.act["jump_h"]=.95
		p.act["jump_start"]=.55
		p.act["jump_end"]=.80
	])
	p.act.ev.append([.62,func():
		if p.stile!="falce": return
		var slam_pos: Vector3=p.global_position+d*1.4
		p.fendente(d,4.5,360,v.mult*1.55,"fal0",true)
		VFX.at(2,VFX.ring.bind(slam_pos,4.5,c,.32))
		VFX.at(2,VFX.scar.bind(slam_pos,atan2(d.x,d.z),4.6,c,.65,.48))
		VFX.at(2,VFX.fx.bind("blast",slam_pos,d,1.15))
		_chain_lightning(slam_pos+Vector3.UP,5,5.5,.45,"fal0",c,true)
		Audio.play("blast",slam_pos,.95)
		VFX.hitstop(42.0,true)
		VFX.shake(.48)
		Hub.rumble(.8,.15)
	])
	return true

## fal1: Vortice dell'Abisso (risucchio gravitazionale + ciclone rotante mobile da 5 giri + esplosione finale)
func _fal1(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	p.gesto(5,d,.98,.14,.90,func():
		for e in p.area(p.global_position,v.rad):
			if not Run.cur.layout.muro(p.global_position,e.global_position) and not e.is_boss:
				e.knock=(p.global_position-e.global_position).limit_length(1.0)*11.5
		VFX.at(2,VFX.ring.bind(p.global_position,v.rad,c,.34))
		VFX.at(2,VFX.distort.bind(p.center(),4.2,.35,1.2))
		VFX.field(p.global_position,4.5,c,.85)
		for k in 4:
			var rd:=Vector3.FORWARD.rotated(Vector3.UP,k*PI*.5)
			Run.cur.call("scarica",p.center()+rd*5.2,p.center(),c,.95,.22)
		Audio.play("charge",p.global_position,.78)
	,0.0,{"inv":.35,"ca":.84,"can":.92})
	# Attiva la rotazione ciclonica continua del corpo!
	p.act.ev.append([.20,func():
		if p.stile!="falce": return
		p.act["lab"]=7
		p.act["spin_turns"]=4.0
		p.act["spin_start"]=.20
		p.act["spin_end"]=.88
		for tr in p.trails:
			if tr.side=="r": tr.go(.75,.06)
	])
	for j in 5:
		var t_spin: float=.24+j*.13
		p.act.ev.append([t_spin,func():
			if p.stile!="falce": return
			var spin_d:=d.rotated(Vector3.UP,j*1.65)
			p.fendente(spin_d,4.2,340,v.mult*.70,"fal1",j==4)
			if j%2==0: VFX.at(1,VFX.ghost.bind(p.rig,c,.24,null,null,.35))
			_chain_lightning(p.center(),2,4.6,.22,"fal1",c)
			Audio.play("swing",p.global_position,.95+j*.06)
		])
	p.act.ev.append([.88,func():
		if p.stile!="falce": return
		VFX.at(2,VFX.fx.bind("frenzy",p.global_position,d,1.0))
		VFX.at(2,VFX.ring.bind(p.global_position,5.2,c,.35))
		for e in p.area(p.global_position,4.8):
			if not Run.cur.layout.muro(p.global_position,e.global_position):
				p.deal(e,v.mult*1.35,{"src":"fal1","type":"shadow","kb":6.0})
		Audio.play("blast",p.global_position,1.05)
		VFX.hitstop(38.0,true)
		VFX.shake(.45)
	])
	return true

## fal2: Balzo del Cataclisma (salto aereo parabolico 6.8m + schianto con tempesta di fulmini e stordimento)
func _fal2(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var a: Vector3=p.global_position
	var b: Vector3=Run.cur.ray_floor(a,d,v.rng)
	var dist: float=a.distance_to(b)
	var leap_t:=.34
	Audio.play("swing",a,.72)
	VFX.at(2,VFX.fx.bind("step_out",a,d))
	VFX.at(2,VFX.ring.bind(a,2.6,c,.24))
	for tr in p.trails:
		if tr.side=="r": tr.go(.55,.08)
	p.gesto(6,d,.56,leap_t,.0,func():
		var land: Vector3=p.global_position
		VFX.pri=2
		VFX.fx("judge",land,d,1.05)
		VFX.ring(land,5.0,c,.36)
		VFX.distort(land+Vector3.UP*.8,4.0,.35,1.3)
		for k in 3:
			VFX.scar(land,atan2(d.x,d.z)+(k-1)*.75,4.8,c,.85,.48)
		VFX.pri=1
		Audio.play("blast",land,.88)
		p.fendente(d,4.8,360,v.mult,"fal2",true)
		for e in p.area(land,5.0):
			if not Run.cur.layout.muro(land,e.global_position):
				e.stun(1.1)
		var struck:=_chain_lightning(land+Vector3.UP,6,5.8,.45,"fal2",c,true)
		if struck==0:
			for k in 3:
				var rd:=d.rotated(Vector3.UP,(k-1)*.8)
				Run.cur.call("scarica",land+Vector3.UP*8.5+rd*2.0,land+rd*2.2,c,1.1,.24)
		VFX.hitstop(48.0,true)
		VFX.shake(.60)
		Hub.rumble(.9,.18)
	,0.0,{
		"jump_h":1.75,"jump_start":.02,"jump_end":leap_t/.56,
		"inv":.50,"ca":.46,"can":.52,
		"vel":func(tt: float) -> Vector3: return d*(dist/leap_t) if tt<leap_t else Vector3.ZERO
	})
	# Scie fantasma e fulmini a mezz'aria durante il balzo!
	for k in [1,2]:
		var mid_t: float=leap_t*(k/3.0)
		p.act.ev.append([mid_t,func():
			if p.stile!="falce": return
			VFX.at(2,VFX.ghost.bind(p.rig,c,.32,null,null,.46))
			Run.cur.call("scarica",p.global_position+Vector3.UP*2.4,p.global_position,c,.95,.18)
		])
	return true

## fal3: FINALE 1 FALCE — Mietitore del Cataclisma (ciclone crescente che risucchia tutto 4m->8m + ghigliottina celeste!)
func _fal3(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var origin: Vector3=p.global_position
	var c: Color=p.trail_col()
	Run.cur.darken(2.8)
	VFX.field(origin,v.rad,Color(.52,.10,1.0),1.8)
	Audio.play("ult",origin,.84)
	for tr in p.trails:
		if tr.side=="r": tr.go(1.5,.06)
	var spin_stage := func(rad: float,pull: float,step_i: int):
		if p.stile!="falce": return
		var pos_: Vector3=p.global_position
		p.fendente(d.rotated(Vector3.UP,step_i*1.9),rad,360,v.mult*.75,"fal3",step_i==2)
		VFX.at(2,VFX.ring.bind(pos_,rad,c,.32))
		for e in p.area(pos_,rad+1.8):
			if not e.is_boss and not Run.cur.layout.muro(pos_,e.global_position):
				e.knock=(pos_-e.global_position).limit_length(1.0)*pull
		_chain_lightning(pos_+Vector3.UP,4,rad,.30,"fal3",c)
		Audio.play("swing",pos_,.78+step_i*.08)
		VFX.shake(.28+step_i*.08)
	var sky_exec := func():
		if p.stile!="falce": return
		var pos_: Vector3=p.global_position
		Audio.play("blast",pos_,.78)
		Audio.play("ult",pos_,1.08)
		VFX.pri=2
		VFX.fx("eclipse_end",pos_,d,1.4)
		VFX.fx("judge",pos_,d,1.3)
		VFX.ring(pos_,8.5,c,.48)
		VFX.ring(pos_,5.4,Color("f4d0ff"),.34)
		VFX.distort(pos_+Vector3.UP,6.5,.48,1.6)
		for k in 6:
			VFX.scar(pos_,k*PI/3.0,8.2,c.lerp(Color.WHITE,.25),1.15,.65)
		VFX.pri=1
		p.fendente(d,8.0,360,v.mult*2.8,"fal3",true)
		var struck:=_chain_lightning(pos_+Vector3.UP,8,8.5,v.mult*.55,"fal3",c,true)
		for k in maxi(0,8-struck):
			var ang:=k*TAU/8.0
			var pt:=pos_+Vector3(sin(ang),0,cos(ang))*4.8
			Run.cur.call("scarica",pt+Vector3.UP*9.5,pt,c,1.3,.28)
		VFX.hitstop(62.0,true)
		VFX.shake(.88)
		Hub.rumble(1.0,.35)
	p.rig.stop_action()
	p.lab_serial+=1
	var sky_jump := func():
		if p.stile!="falce": return
		p.act["lab"]=11
		p.act["spin_turns"]=0.0
		p.act["jump_h"]=2.55
		p.act["jump_start"]=.52
		p.act["jump_end"]=.84
		Audio.play("charge",p.global_position,.72)
		Run.cur.call("scarica",p.global_position+Vector3.UP*9.5,p.global_position+Vector3.UP*2.4,c,1.35,.26)
	var evs: Array=[
		[.16,func(): spin_stage.call(4.4,10.0,0)],
		[.38,func(): spin_stage.call(6.2,12.0,1)],
		[.60,func(): spin_stage.call(7.8,14.0,2)],
		[.78,sky_jump],
		[1.24,sky_exec]
	]
	p.start({"lab":7,"lab_serial":p.lab_serial,"dir":d,"dur":1.48,"hit":1.24,"walk":.35,"spin_turns":3.5,"spin_start":.04,"spin_end":.52,"inv":1.7,"nododge":true,"ca":1.36,"can":1.42,"ev":evs})
	return true


# ==============================================================================
# KATANA — BANCO 2 (Spirito) & BANCO 3 (Duellante) & FINALI 2–3
# ==============================================================================

## kat4: Lame Orbitanti (evoca 4 katane spettrali che orbitano attorno al Samurai per 5.5s tagliando chi si avvicina!)
func _kat4(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var c: Color=p.trail_col()
	var ev := func():
		if p.stile!="katana": return
		Audio.play("perfect",p.global_position,1.3)
		VFX.at(2,VFX.ring.bind(p.global_position,3.8,c,.30))
		var phase_box: Array=[0.0]
		var orbit_tick := func(_f):
			if p.dead or p.stile!="katana": return
			phase_box[0]+=1.1
			var pos_: Vector3=p.global_position
			var cnt: int=6 if m>1.1 else 4
			for k in cnt:
				var ang: float=phase_box[0]+k*TAU/float(cnt)
				var pt:=pos_+Vector3(sin(ang),1.05,cos(ang))*2.4
				var tan_d:=Vector3(cos(ang),0,-sin(ang))
				Run.cur.call("spada_spettrale",pt,tan_d,2.4,.18,1.1)
			VFX.at(1,VFX.slash.bind(pos_+Vector3.UP*1.0,phase_box[0],3.6,220,.15,false,c,.20,.0,1))
			for e in p.area(pos_,3.8):
				if not Run.cur.layout.muro(pos_,e.global_position):
					p.deal(e,v.mult*.52*m,{"src":"kat4","type":"shadow","kb":1.0})
		fields.append({"pos":p.global_position,"r":3.8,"t":5.5,"tick":.05,"every":.38,"fn":orbit_tick})
	p.gesto(13,d,.40,.14,.65,ev,0.0,{"ca":.30,"can":.36})
	return true

## kat5: Scia del Vento (doppio scatto lampo a zig-zag tra i nemici + invulnerabilità + Concentrazione)
func _kat5(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var c: Color=p.trail_col()
	var step_cut := func(step_idx: int,base_d: Vector3):
		if p.stile!="katana": return
		var t: Enemy=p.nearest(p.global_position,6.5,base_d if step_idx==0 else Vector3.ZERO,150 if step_idx==0 else 360)
		var dd: Vector3=p.flat_to(t.global_position).normalized() if t and p.flat_to(t.global_position).length()>.3 else base_d.rotated(Vector3.UP,.55 if step_idx==1 else 0.0)
		var q: Vector3=p.global_position
		var end: Vector3=Run.cur.ray_floor(q,dd,4.8)
		for i in 3:
			p.global_position=q.lerp(end,float(i)/3.0)
			p.rig.global_position=p.global_position
			VFX.at(2,VFX.ghost.bind(p.rig,c.lerp(Color.WHITE,.25),.30,null,null,.42))
		p.global_position=end
		p.rig.position=Vector3.ZERO
		p.reset_physics_interpolation()
		p.yaw=atan2(dd.x,dd.z)
		p.act["dir"]=dd
		p.act["lab"]=0 if step_idx==0 else 1
		VFX.at(2,VFX.beam.bind(q+Vector3.UP,end+Vector3.UP,.45,c,.24))
		VFX.at(2,VFX.scar.bind((q+end)*.5,p.yaw,q.distance_to(end)+1.4,c,.50,.32))
		Audio.play("flash",end,1.2+step_idx*.15)
		for e in Run.cur.near_enemies(q.lerp(end,.5),4.0):
			if e.dead or Run.cur.layout.muro(q,e.global_position): continue
			if Geometry3D.get_closest_point_to_segment(e.global_position,q,end).distance_to(e.global_position)<1.5+e.radius:
				p.deal(e,v.mult*.75*m,{"src":"kat5","kb":1.5,"type":"phys"})
				VFX.at(2,VFX.slash.bind(e.center(),randf()*TAU,2.2,165,.7 if step_idx==0 else -.7,step_idx==1,c,.22,.0,1))
		p.fendente(dd,3.1,160,v.mult*.5*m,"kat5",step_idx==1)
		if step_idx==1:
			p.focus=minf(100.0,p.focus+30.0)
			Run.cur.call("spada_spettrale",end+Vector3.UP,dd,4.5,.18,1.2)
	p.gesto(0,d,.46,.08,.20,func(): step_cut.call(0,d),0.0,{"inv":.45,"ca":.36,"can":.42})
	p.act.ev.append([.24,func(): step_cut.call(1,d)])
	return true

## kat6: Sigillo della Lama (runa lunare che dopo 1.1s implode richiamando i nemici con 4 lame incrociate!)
func _kat6(v: Dictionary,d: Vector3,pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var c: Color=p.trail_col()
	var e0: Enemy=p.nearest(pos,3.2)
	var q: Vector3=e0.global_position if e0 else (p.flat_to(pos).limit_length(v.rng)+p.global_position)
	var cast_ev := func():
		if p.stile!="katana": return
		VFX.field(q,3.8,Color("e070ff"),1.15)
		VFX.at(2,VFX.fx.bind("mark",q))
		Audio.play("mark",q,1.1)
		var detonate := func(_f):
			if p.dead: return
			Audio.play("blast",q,1.25)
			VFX.at(2,VFX.fx.bind("mark_boom",q))
			VFX.at(2,VFX.ring.bind(q,4.5,c,.34))
			for k in 4:
				var rd:=Vector3.FORWARD.rotated(Vector3.UP,k*PI*.5+PI*.25)
				Run.cur.call("spada_spettrale",q+Vector3.UP-rd*2.4,rd,4.8,.18,1.3)
				VFX.at(2,VFX.scar.bind(q,k*PI*.5+PI*.25,4.6,c,.65,.36))
			for e in p.area(q,4.5):
				if Run.cur.layout.muro(q,e.global_position): continue
				if not e.is_boss: e.knock=(q-e.global_position).limit_length(1.0)*8.0
				p.deal(e,v.mult*m,{"src":"kat6","crit":true,"type":"shadow","kb":1.5})
			VFX.hitstop(38.0,true)
			VFX.shake(.42)
		fields.append({"pos":q,"r":4.5,"t":1.16,"tick":1.10,"every":99.0,"fn":detonate})
	p.gesto(1,d,.40,.14,.60,cast_ev,0.0,{"ca":.30,"can":.36})
	return true

## kat7: Stoccata del Drago (posa Tsuki orizzontale -> affondo perforante 6.5m con anelli d'aria, stordimento e +50% Concentrazione!)
func _kat7(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var c: Color=p.trail_col()
	var a: Vector3=p.global_position
	var b: Vector3=Run.cur.ray_floor(a,d,6.5)
	var dist: float=a.distance_to(b)
	var thrust_t:=.20
	Audio.play("flash",a,1.35)
	for tr in p.trails:
		if tr.side=="r": tr.go(.42,.12)
	var ev := func():
		if p.stile!="katana": return
		var yaw_:=atan2(d.x,d.z)
		VFX.pri=2
		VFX.beam(a+Vector3.UP*.95,b+Vector3.UP*.95,.65,Color("f8e2ff"),.28)
		VFX.scar((a+b)*.5,yaw_,dist+2.0,c,.60,.36)
		for k in 3:
			VFX.ring(a.lerp(b,(k+1)/3.0),2.0+k*.5,c,.24)
		VFX.pri=1
		Run.cur.call("spada_spettrale",a+Vector3.UP*.95,d,dist+3.0,.18,1.55)
		for e in Run.cur.near_enemies(a.lerp(b,.5),5.2):
			if e.dead or Run.cur.layout.muro(a,e.global_position): continue
			if Geometry3D.get_closest_point_to_segment(e.global_position,a,b).distance_to(e.global_position)<1.55+e.radius:
				p.deal(e,v.mult*2.1*m,{"src":"kat7","crit":true,"kb":4.5,"type":"phys"})
				e.stun(.95)
				VFX.at(2,VFX.flare.bind(e.center(),1.5,Color.WHITE,.16))
		p.focus=minf(100.0,p.focus+50.0)
		VFX.hitstop(36.0,true)
		VFX.shake(.35)
	p.gesto(15,d,.40,thrust_t,.15,ev,0.0,{
		"inv":.35,"ca":.30,"can":.36,
		"vel":func(tt: float) -> Vector3: return d*(dist/thrust_t) if tt<thrust_t else Vector3.ZERO
	})
	p.act.ev.append([.08,func(): VFX.at(2,VFX.ghost.bind(p.rig,c,.28,null,null,.42))])
	return true

## kat8: Contrattacco Potenziato (parata generosa 0.55s con onda d'urto stordente -> o scatto Iai-Nuki!)
func _kat8(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	p.parry=.55
	p.rig.stop_action()
	p.lab_serial+=1
	VFX.at(2,VFX.ring.bind(p.global_position,3.2,Color("f2d0ff"),.40))
	VFX.at(2,VFX.glow.bind(3,p.center(),Vector3(1.6,1.6,1.6),Color("a850ff"),.42))
	Audio.play("perfect",p.global_position,1.25)
	var dash_ev := func():
		if p.stile!="katana" or p.parry<=0.0: return
		p.parry=0.0
		var t: Enemy=p.nearest(p.global_position,5.8,d,130)
		var dash_d: Vector3=p.flat_to(t.global_position).normalized() if t else d
		var q: Vector3=p.global_position
		var dist:=clampf(p.flat_to(t.global_position).length()-t.radius-.7,2.0,4.5) if t else 4.0
		var end: Vector3=Run.cur.ray_floor(q,dash_d,dist)
		VFX.at(2,VFX.ghost.bind(p.rig,c,.34,null,null,.46))
		p.global_position=end
		p.reset_physics_interpolation()
		p.act["lab"]=10
		p.act["dir"]=dash_d
		p.yaw=atan2(dash_d.x,dash_d.z)
		VFX.at(2,VFX.beam.bind(q+Vector3.UP,end+Vector3.UP,.48,c,.24))
		VFX.at(2,VFX.scar.bind((q+end)*.5,p.yaw,q.distance_to(end)+1.8,c,.55,.35))
		p.fendente(dash_d,3.6,175,v.mult,"kat8",true)
		Run.cur.call("spada_spettrale",p.center(),dash_d,4.6,.18,1.25)
		Audio.play("flash",end,1.2)
	p.start({"lab":6,"lab_serial":p.lab_serial,"dir":d,"dur":.62,"hit":.46,"walk":.30,"inv":.20,"ca":.52,"can":.58,"ev":[[.46,dash_ev]]})
	return true

## kat9: Croce del Vuoto (doppio fendente incrociato che lancia due onde X giganti esplosive!)
func _kat9(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var c: Color=p.trail_col()
	var cut1 := func():
		if p.stile!="katana": return
		p.fendente(d,3.4,155,v.mult*.45*m,"kat9",false)
		Projectile.fire(p,p.center()+d*.5,d.rotated(Vector3.UP,-.12),{"kind":"blade","spd":22.0,"life":.48,"mult":v.mult*.55*m,"pierce":true,"r":1.4,"col":c,"src":"kat9"})
		Run.cur.call("spada_spettrale",p.center()+d*.4,d.rotated(Vector3.UP,-.12),9.0,.24,1.5)
		Audio.play("swing",p.global_position,1.25)
	var cut2 := func():
		if p.stile!="katana": return
		p.act["lab"]=1
		p.fendente(d,3.8,175,v.mult*.65*m,"kat9",true)
		Projectile.fire(p,p.center()+d*.5,d.rotated(Vector3.UP,.12),{"kind":"blade","spd":22.0,"life":.48,"mult":v.mult*.65*m,"pierce":true,"r":1.4,"col":c.lerp(Color.WHITE,.35),"src":"kat9"})
		Run.cur.call("spada_spettrale",p.center()+d*.4,d.rotated(Vector3.UP,.12),9.0,.24,1.5)
		var boom_pt: Vector3=p.global_position+d*4.8
		VFX.at(2,VFX.scar.bind(boom_pt,atan2(d.x,d.z)+.72,4.4,c,.75,.42))
		VFX.at(2,VFX.scar.bind(boom_pt,atan2(d.x,d.z)-.72,4.4,c,.75,.42))
		VFX.at(2,VFX.fx.bind("step_hit",boom_pt,d,1.1))
		Audio.play("blast",boom_pt,1.25)
		VFX.hitstop(36.0,true)
		VFX.shake(.42)
	p.gesto(0,d,.50,.12,.35,cut1,.45,{"inv":.25,"ca":.40,"can":.46})
	p.act.ev.append([.28,cut2])
	return true

## kat10: FINALE 2 KATANA — Mille Spade Celesti (posa Tenchi al cielo -> 16 katane fluttuanti partono in 3 salve a ricerca!)
func _kat10(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var origin: Vector3=p.global_position
	var c: Color=p.trail_col()
	Run.cur.darken(2.6)
	Audio.play("ult",origin,1.25)
	VFX.at(2,VFX.ring.bind(origin,5.5,c,.38))
	var salvo := func(wave_i: int):
		if p.dead or p.stile!="katana": return
		var targets: Array=p.area(p.global_position,11.0)
		Audio.play("flash",p.global_position,1.25+wave_i*.12)
		for k in 5:
			var ang: float=(k-2)*.48+atan2(d.x,d.z)
			var start_pt: Vector3=p.global_position+Vector3(sin(ang),1.8+randf_range(-.3,.6),cos(ang))*2.2
			var target_pt: Vector3=targets[(k+wave_i*2)%targets.size()].center() if targets.size() else p.global_position+d*7.5+Vector3(randf_range(-2.5,2.5),.8,randf_range(-2.5,2.5))
			var dir_s: Vector3=(target_pt-start_pt).normalized()
			Run.cur.call("spada_spettrale",start_pt,dir_s,start_pt.distance_to(target_pt)+2.5,.20,1.45)
			VFX.at(2,VFX.flare.bind(target_pt,1.4,Color("f4d8ff"),.15))
		for e in targets:
			if not Run.cur.layout.muro(p.global_position,e.global_position):
				p.deal(e,v.mult*.95*m,{"src":"kat10","crit":wave_i==2,"type":"shadow","kb":1.2})
				VFX.at(2,VFX.slash.bind(e.center(),randf()*TAU,2.3,170,randf_range(-.9,.9),wave_i%2==1,c,.22,.0,1))
		VFX.shake(.25+wave_i*.12)
		if wave_i==2: VFX.hitstop(48.0,true)
	p.gesto(13,d,.96,.24,.0,func(): salvo.call(0),0.0,{"inv":1.15,"nododge":true,"ca":.84,"can":.90})
	p.act.ev.append([.48,func(): salvo.call(1)])
	p.act.ev.append([.72,func(): salvo.call(2)])
	return true

## kat11: FINALE 3 KATANA — Stella Lunare (5 scatti rapidissimi che disegnano una STELLA A 5 PUNTE a terra, poi esplode tutta!)
func _kat11(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	var origin: Vector3=p.global_position
	var c: Color=p.trail_col()
	Run.cur.darken(2.8)
	Audio.play("ult",origin,1.15)
	var pts: Array[Vector3]=[]
	var base_ang:=atan2(d.x,d.z)
	for i in 5:
		var ang: float=base_ang+i*TAU*2.0/5.0
		pts.append(Run.cur.ray_floor(origin,Vector3(sin(ang),0,cos(ang)),5.8))
	pts.append(pts[0])
	var star_dash := func(idx: int):
		if p.stile!="katana": return
		var from_: Vector3=p.global_position
		var to_: Vector3=pts[idx+1]
		var dd: Vector3=(to_-from_)
		dd.y=0
		var dist_: float=dd.length()
		dd=dd.normalized() if dist_>.1 else d
		var yaw_:=atan2(dd.x,dd.z)
		for g in 3:
			p.global_position=from_.lerp(to_,float(g)/3.0)
			p.rig.global_position=p.global_position
			VFX.at(2,VFX.ghost.bind(p.rig,c.lerp(Color.WHITE,.25),.35,null,null,.46))
		p.global_position=to_
		p.rig.position=Vector3.ZERO
		p.reset_physics_interpolation()
		p.yaw=yaw_
		p.act["dir"]=dd
		VFX.pri=2
		VFX.beam(from_+Vector3.UP,to_+Vector3.UP,.52,Color("f4d4ff"),.55)
		VFX.scar((from_+to_)*.5,yaw_,dist_+1.2,c.lerp(Color.WHITE,.3),1.15,.48)
		VFX.pri=1
		Audio.play("flash",to_,1.18+idx*.07)
		for e in Run.cur.near_enemies(from_.lerp(to_,.5),6.5):
			if e.dead or Run.cur.layout.muro(from_,e.global_position): continue
			if Geometry3D.get_closest_point_to_segment(e.global_position,from_,to_).distance_to(e.global_position)<1.6+e.radius:
				p.deal(e,v.mult*.32*m,{"src":"kat11","kb":.5,"type":"phys"})
	var star_boom := func():
		if p.stile!="katana": return
		p.act["lab"]=9
		Audio.play("perfect",origin,1.0)
		Audio.play("blast",origin,1.12)
		VFX.at(2,VFX.fx.bind("eclipse_end",origin,d,1.35))
		VFX.at(2,VFX.ring.bind(origin,7.8,Color("f8e2ff"),.45))
		VFX.at(2,VFX.distort.bind(origin+Vector3.UP,6.5,.45,1.6))
		for e in p.area(origin,7.8):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*.90*m,{"src":"kat11","crit":true,"type":"shadow","kb":6.0})
				VFX.at(2,VFX.slash.bind(e.center(),randf()*TAU,2.8,190,randf_range(-1.0,1.0),false,Color("ffffff"),.28,.0,1))
		VFX.hitstop(60.0,true)
		VFX.shake(.85)
		Hub.rumble(1.0,.32)
	p.global_position=pts[0]
	p.reset_physics_interpolation()
	p.rig.stop_action()
	p.lab_serial+=1
	var evs: Array=[]
	for i in 5:
		evs.append([.08+i*.11,star_dash.bind(i)])
	evs.append([.78,star_boom])
	p.start({"lab":7,"lab_serial":p.lab_serial,"dir":d,"dur":1.08,"hit":.78,"walk":0.0,"inv":1.25,"nododge":true,"ca":.96,"can":1.02,"ev":evs})
	return true

# ==============================================================================
# FALCE / BERSERKER — BANCO 2 (Tuono) & BANCO 3 (Mietitore) & FINALI 2–3
# ==============================================================================

## fal4: Catena del Fulmine (falciata ampia + fulmine a rimbalzo su 7 nemici fino a 9m con stordimento!)
func _fal4(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var ev := func():
		if p.stile!="falce": return
		p.fendente(d,4.3,230,v.mult*.75,"fal4",true)
		Audio.play("flash",p.global_position,.90)
		var last: Vector3=p.center()+d*1.0
		var hit_list: Array=[]
		for k in 7:
			var e: Enemy=p.nearest(last,v.rng,Vector3.ZERO,360,hit_list)
			if not e: break
			hit_list.append(e)
			Run.cur.call("scarica",last,e.center(),c,1.15,.26)
			VFX.at(2,VFX.flare.bind(e.center(),1.4,Color("f2ccff"),.16))
			p.deal(e,v.mult,"fal4" if false else {"src":"fal4","type":"shadow","kb":2.5})
			e.stun(.65)
			last=e.center()
		if hit_list.is_empty():
			for k in 3:
				Run.cur.call("scarica",p.center(),p.center()+d.rotated(Vector3.UP,(k-1)*.45)*7.5,c,1.1,.24)
		VFX.shake(.35)
	p.gesto(0,d,.50,.22,.40,ev,.65,{"ca":.40,"can":.46})
	return true

## fal5: Pilastro del Cielo (pianta la falce e crea una zona tempestosa 4.5s con fulmini dal cielo ogni 0.5s!)
func _fal5(v: Dictionary,d: Vector3,pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var q: Vector3=p.flat_to(pos).limit_length(v.rng)+p.global_position
	var ev := func():
		if p.stile!="falce": return
		VFX.field(q,4.8,c,4.5)
		VFX.at(2,VFX.ring.bind(q,5.0,c,.35))
		Audio.play("blast",q,.88)
		var storm_tick := func(_f):
			if p.dead or p.stile!="falce": return
			var targets: Array=p.area(q,4.9)
			for k in 3:
				var pt: Vector3=targets[k%targets.size()].global_position if targets.size() else q+Vector3(randf_range(-3.4,3.4),0,randf_range(-3.4,3.4))
				Run.cur.call("scarica",pt+Vector3.UP*9.0,pt,c,1.25,.25)
				VFX.at(2,VFX.ring.bind(pt,2.1,c,.22))
			Audio.play("flash",q,.85)
			for e in targets:
				if not Run.cur.layout.muro(q,e.global_position):
					p.deal(e,v.mult*.65,{"src":"fal5","type":"shadow","kb":1.5})
		fields.append({"pos":q,"r":4.9,"t":4.5,"tick":.08,"every":.50,"fn":storm_tick})
	p.gesto(8,d,.48,.20,.30,ev,0.0,{"ca":.38,"can":.44})
	return true

## fal6: Carica del Titano (carica travolgente 8m invulnerabile che trascina i nemici + esplosione finale!)
func _fal6(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var a: Vector3=p.global_position
	var b: Vector3=Run.cur.ray_floor(a,d,v.rng)
	var dist: float=a.distance_to(b)
	var dash_t:=.32
	Audio.play("swing",a,.75)
	for tr in p.trails:
		if tr.side=="r": tr.go(.55,.06)
	var end_slam := func():
		if p.stile!="falce": return
		var pos_: Vector3=p.global_position
		p.fendente(d,4.6,280,v.mult*1.25,"fal6",true)
		VFX.at(2,VFX.ring.bind(pos_,4.6,c,.34))
		VFX.at(2,VFX.fx.bind("blast",pos_,d,1.1))
		_chain_lightning(pos_+Vector3.UP,4,5.2,.4,"fal6",c)
		Audio.play("blast",pos_,.92)
		VFX.hitstop(40.0,true)
		VFX.shake(.48)
	p.gesto(4,d,.52,dash_t,.0,end_slam,0.0,{
		"inv":.48,"ca":.42,"can":.48,
		"vel":func(tt: float) -> Vector3: return d*(dist/dash_t) if tt<dash_t else Vector3.ZERO
	})
	for k in [1,2]:
		var mt: float=dash_t*(k/3.0)
		p.act.ev.append([mt,func():
			if p.stile!="falce": return
			VFX.at(2,VFX.ghost.bind(p.rig,c,.30,null,null,.46))
			Run.cur.call("scarica",p.center()-d*1.5,p.center()+d*1.5,c,1.05,.18)
			for e in p.area(p.global_position+d*.8,2.6):
				if not Run.cur.layout.muro(p.global_position,e.global_position):
					if not e.is_boss: e.knock=d*11.0
					p.deal(e,v.mult*.55,{"src":"fal6","type":"shadow","kb":3.0})
		])
	return true

## fal7: Furia Berserker (buff 7s: +40% danno, +28% velocità, cura 20% HP, onda elettrica ogni secondo!)
func _fal7(_v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("ff50b8")
	var ev := func():
		if p.stile!="falce": return
		# La coppia rischio / vampa parte al lancio.
		p.heal(p.max_hp*.20)
		VFX.at(2,VFX.fx.bind("frenzy",p.global_position,d,1.3))
		VFX.at(2,VFX.ring.bind(p.global_position,5.2,c,.38))
		for k in 5:
			var ang:=k*TAU/5.0
			var pt:=p.global_position+Vector3(sin(ang),0,cos(ang))*3.2
			Run.cur.call("scarica",pt+Vector3.UP*8.0,pt,c,1.1,.24)
		Audio.play("ult",p.global_position,.95)
		var pulse_tick := func(_f):
			if p.dead or p.stile!="falce" or not p.buffs.has("fal_rage"): return
			VFX.at(1,VFX.ring.bind(p.global_position,4.2,c,.26))
			_chain_lightning(p.center(),3,4.5,.45,"fal7",c)
		fields.append({"pos":p.global_position,"r":4.5,"t":7.0,"tick":.95,"every":.95,"fn":pulse_tick})
	p.gesto(8,d,.46,.20,.30,ev,0.0,{"inv":.35,"ca":.36,"can":.42})
	return true

## fal8: Falce Boomerang (lancia 3 falci energetiche giganti che avanzano 10m e poi TORNANO indietro falciando tutto!)
func _fal8(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var ev := func():
		if p.stile!="falce": return
		p.fendente(d,3.6,180,.6,"fal8",false)
		for a in [-.22,0.0,.22]:
			var wd:=d.rotated(Vector3.UP,a)
			Projectile.fire(p,p.center()+wd*.6,wd,{"kind":"blade","spd":20.0,"life":.50,"mult":v.mult,"pierce":true,"r":1.35,"col":c,"src":"fal8"})
		Audio.play("throw",p.global_position,.78)
		var apex: Vector3=p.global_position+d*9.5
		var ret_fn := func(_f):
			if p.dead: return
			var back_d: Vector3=(p.global_position-apex)
			back_d.y=0
			back_d=back_d.normalized() if back_d.length()>.2 else -d
			for a in [-.20,0.0,.20]:
				var wd:=back_d.rotated(Vector3.UP,a)
				Projectile.fire(p,apex+Vector3.UP*.9,wd,{"kind":"blade","spd":22.0,"life":.52,"mult":v.mult*1.15,"pierce":true,"r":1.4,"col":c.lerp(Color.WHITE,.3),"src":"fal8"})
			Run.cur.call("scarica",apex+Vector3.UP,p.center(),c,1.1,.24)
			Audio.play("swing",apex,.85)
		fields.append({"pos":apex,"r":2.0,"t":.52,"tick":.46,"every":99.0,"fn":ret_fn})
	p.gesto(2,d,.48,.18,.55,ev,0.0,{"ca":.38,"can":.44})
	return true

## fal9: Ghigliottina d'Ombra (balzo verticale fulmineo + colpo d'esecuzione: +80% danni sotto 50% HP!)
func _fal9(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var ev := func():
		if p.stile!="falce": return
		var hit_pt: Vector3=p.global_position+d*1.8
		VFX.pri=2
		VFX.scar(hit_pt,atan2(d.x,d.z),5.0,c.lerp(Color.WHITE,.35),.90,.55)
		VFX.ring(hit_pt,4.0,c,.32)
		VFX.fx("blast",hit_pt,d,1.2)
		VFX.pri=1
		Run.cur.call("scarica",hit_pt+Vector3.UP*9.5,hit_pt,c,1.35,.26)
		Audio.play("blast",hit_pt,.82)
		p.fendente(d,4.4,150,v.mult*.5,"fal9",true)
		for e in p.area(hit_pt,4.0):
			if Run.cur.layout.muro(p.global_position,e.global_position): continue
			var exec_m: float=1.8 if e.hp<e.max_hp*.5 else 1.0
			p.deal(e,v.mult*exec_m,{"src":"fal9","crit":exec_m>1.1,"type":"shadow","kb":5.5})
		VFX.hitstop(48.0,true)
		VFX.shake(.55)
		Hub.rumble(.9,.18)
	p.gesto(3,d,.56,.28,.20,ev,.85,{"jump_h":1.15,"jump_start":.05,"jump_end":.52,"inv":.35,"ca":.46,"can":.52})
	return true

## fal10: FINALE 2 — Tempesta Eterna (uragano elettrico mobile 5.5s attorno al Berserker mentre combatti!)
func _fal10(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	Run.cur.darken(3.5)
	Audio.play("ult",p.global_position,.85)
	var ev := func():
		if p.stile!="falce": return
		# Il temporale ora applica Conduttore.
		VFX.at(2,VFX.fx.bind("eclipse",p.global_position,d,.8))
		var hurr_tick := func(_f):
			if p.dead or p.stile!="falce": return
			var pos_: Vector3=p.global_position
			VFX.at(2,VFX.slash.bind(pos_+Vector3.UP*.95,randf()*TAU,v.rad*.82,360,randf_range(-.2,.2),false,c,.24,.0,2))
			VFX.at(2,VFX.ring.bind(pos_,v.rad*.85,c,.28))
			var targets: Array=p.area(pos_,v.rad)
			for k in 3:
				var pt: Vector3=targets[k%targets.size()].global_position if targets.size() else pos_+Vector3(randf_range(-4.5,4.5),0,randf_range(-4.5,4.5))
				Run.cur.call("scarica",pt+Vector3.UP*9.0,pt,c,1.25,.24)
			Audio.play("flash",pos_,.88)
			for e in targets:
				if not Run.cur.layout.muro(pos_,e.global_position):
					p.deal(e,v.mult*.75,{"src":"fal10","type":"shadow","kb":1.5})
			VFX.shake(.18)
		fields.append({"pos":p.global_position,"r":v.rad,"t":5.5,"tick":.10,"every":.45,"fn":hurr_tick})
	p.gesto(8,d,.46,.20,.50,ev,0.0,{"inv":.70,"ca":.36,"can":.42})
	return true

## fal11: FINALE 3 FALCE — Spaccaterra Abissale (3 rimbalzi/schianti completi e crescenti, ognuno con la sua animazione!)
func _fal11(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	Run.cur.darken(3.0)
	Audio.play("ult",p.global_position,.80)
	for tr in p.trails:
		if tr.side=="r": tr.go(1.6,.06)
	_fal11_step(0,v,d,c)
	return true

func _fal11_step(stage: int,v: Dictionary,d: Vector3,c: Color) -> void:
	if p.dead or p.stile!="falce": return
	var durs: Array=[.38,.46,.70]
	var hits: Array=[.24,.31,.46]
	var jumps: Array=[.70,1.50,2.75]
	var rads: Array=[4.6,7.0,9.5]
	var mults: Array=[.95,1.15,1.65]
	var labs: Array=[3,6,11]
	var dur: float=durs[stage]
	var hit_t: float=hits[stage]
	var rad: float=rads[stage]
	var mult_w: float=mults[stage]
	var fd: Vector3=d
	var best: Enemy=p.nearest(p.global_position,7.0)
	if best and p.flat_to(best.global_position).length()>.6:
		fd=p.flat_to(best.global_position).normalized()
	var step_dist: float=0.0 if stage==0 else (1.8 if stage==1 else 2.6)
	var target_pos: Vector3=Run.cur.ray_floor(p.global_position,fd,step_dist) if step_dist>0.0 else p.global_position
	var real_dist: float=p.global_position.distance_to(target_pos)
	p.yaw=atan2(fd.x,fd.z)
	p.rig.stop_action()
	p.lab_serial+=1
	var mid_ev := func():
		if p.stile!="falce": return
		VFX.at(2,VFX.ghost.bind(p.rig,c,.32,null,null,.46))
		Audio.play("swing",p.global_position,.78+stage*.08)
		if stage==2:
			Run.cur.call("scarica",p.global_position+Vector3.UP*9.5,p.global_position+Vector3.UP*2.5,c,1.35,.26)
	var impact_ev := func():
		if p.dead or p.stile!="falce": return
		var pos_: Vector3=p.global_position
		Audio.play("blast",pos_,.78+stage*.07)
		VFX.pri=2
		VFX.ring(pos_,rad,c.lerp(Color.WHITE,.28),.42)
		VFX.distort(pos_+Vector3.UP,rad*.75,.36,1.45)
		if stage==2:
			VFX.fx("eclipse_end",pos_,fd,1.4)
			VFX.ring(pos_,5.5,Color("f4d4ff"),.32)
			for k in 6:
				VFX.scar(pos_,k*PI/3.0,9.5,c.lerp(Color.WHITE,.28),1.2,.68)
		else:
			VFX.fx("blast",pos_,fd,1.05+stage*.25)
			VFX.scar(pos_,atan2(fd.x,fd.z),rad*1.1,c,.75,.45)
		VFX.pri=1
		p.fendente(fd,rad,360,v.mult*mult_w*.4,"fal11",stage==2)
		_chain_lightning(pos_+Vector3.UP,4+stage*2,rad,mult_w*.32,"fal11",c,true)
		for e in p.area(pos_,rad):
			if Run.cur.layout.muro(pos_,e.global_position): continue
			p.deal(e,v.mult*mult_w,{"src":"fal11","crit":stage==2,"type":"shadow","kb":5.0+stage*1.5})
			e.stun(.8+stage*.4)
		VFX.hitstop(26.0 if stage<2 else 60.0,true)
		VFX.shake(.42+stage*.22)
		Hub.rumble(.7+stage*.15,.22)
	var next_ev := func():
		if stage<2 and not p.dead and p.stile=="falce":
			_fal11_step(stage+1,v,fd,c)
	var o: Dictionary={
		"lab":labs[stage],"lab_serial":p.lab_serial,"dir":fd,"dur":dur,"hit":hit_t,"walk":0.0,
		"jump_h":jumps[stage],"jump_start":.04,"jump_end":hit_t/dur,
		"inv":dur+.25,"nododge":true,"ca":dur-.10 if stage==2 else 9.0,"can":dur-.05 if stage==2 else 9.0,
		"ev":[[hit_t*.45,mid_ev],[hit_t,impact_ev]],
		"end":next_ev
	}
	if real_dist>.1:
		o["vel"]=func(tt: float) -> Vector3: return fd*(real_dist/hit_t) if tt<hit_t else Vector3.ZERO
	p.start(o)


# ==============================================================================
# SHURIKEN — 3 Banchi (9 Skill) + 3 Ultimate Uniche
# ==============================================================================

## shu0: Fuma Gigante (shuriken colossale con aura rotante, scintille, cicatrice al suolo e ritorno legato da raggio!)
func _shu0(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var ev := func():
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		var start_p: Vector3=p.center()+d*.6
		var apex: Vector3=Run.cur.ray_floor(p.global_position,d,9.5)+Vector3.UP*1.0
		var dist: float=start_p.distance_to(apex)
		var yaw_:=atan2(d.x,d.z)
		Run.cur.call("lancia_shuriken",start_p,d,dist,.32,3.6,6.0)
		VFX.at(2,VFX.beam.bind(start_p,apex,.45,c.lerp(Color.WHITE,.3),.28))
		VFX.at(2,VFX.scar.bind((p.global_position+apex)*.5,yaw_,dist,c,.85,.40))
		Projectile.fire(p,start_p,d,{"kind":"blade","spd":24.0,"life":.42,"mult":v.mult,"pierce":true,"r":1.8,"col":c,"src":"shu0"})
		Audio.play("throw",p.global_position,.76)
		var spin_tick := func(_f):
			if p.dead: return
			VFX.at(2,VFX.slash.bind(apex,randf()*TAU,3.1,360,.12,false,c.lerp(Color.WHITE,.35),.22,.0,1))
			VFX.at(2,VFX.ring.bind(apex-Vector3.UP*.9,3.2,c,.24))
			VFX.at(2,VFX.burst.bind("spark",apex,Vector3.UP,c,1.1))
			Run.cur.call("lancia_shuriken",apex,d,.05,.26,3.6,4.0)
			Audio.play("swing",apex,1.28)
			for e in p.area(apex,3.2):
				if not Run.cur.layout.muro(apex,e.global_position):
					p.deal(e,v.mult*.60,{"src":"shu0","kb":.5,"type":"phys"})
		var ret_fn := func(_f):
			if p.dead: return
			var bd: Vector3=(p.center()-apex)
			bd.y=0
			bd=bd.normalized() if bd.length()>.2 else -d
			Run.cur.call("lancia_shuriken",apex,bd,apex.distance_to(p.center()),.28,3.6,6.0)
			VFX.at(2,VFX.beam.bind(apex,p.center(),.45,Color("f4d4ff"),.26))
			Projectile.fire(p,apex,bd,{"kind":"blade","spd":26.0,"life":.42,"mult":v.mult*1.3,"pierce":true,"r":1.8,"col":c.lerp(Color.WHITE,.35),"src":"shu0"})
			Audio.play("flash",apex,1.05)
		fields.append({"pos":apex,"r":3.2,"t":1.28,"tick":.28,"every":.26,"fn":spin_tick})
		fields.append({"pos":apex,"r":2.0,"t":1.62,"tick":1.56,"every":99.0,"fn":ret_fn})
	p.gesto(4,d,.46,.16,.55,ev,0.0,{"ca":.36,"can":.42})
	return true

## shu1: Rimbalzo Letale (rimbalzi SEQUENZIALI visibili uno dopo l'altro ogni 0.07s tra 7 nemici con scie neon e tagli!)
func _shu1(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var ev := func():
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		var state_box: Array=[p.center()+d*.5, [], 7]
		Audio.play("throw",state_box[0],1.35)
		var bounce_tick := func(f):
			if p.dead or state_box[2]<=0:
				f.t=0.0
				return
			var last: Vector3=state_box[0]
			var hit_list: Array=state_box[1]
			var e: Enemy=p.nearest(last,v.rng,Vector3.ZERO,360,hit_list)
			if not e:
				hit_list=hit_list.slice(-1)
				state_box[1]=hit_list
				e=p.nearest(last,v.rng,Vector3.ZERO,360,hit_list)
			if not e:
				if state_box[2] in [6,5] and hit_list.size()==1:
					var solo:Enemy=hit_list[0]
					if is_instance_valid(solo) and not solo.dead and p.flat_to(solo.global_position).length()<=v.rng+1.0 and not Run.cur.layout.muro(p.global_position,solo.global_position):
						var side:=d.rotated(Vector3.UP,PI/2 if state_box[2]==6 else -PI/2)
						Run.cur.call("lancia_shuriken",solo.center()+side*1.6,-side,1.6,.08,1.4,4.0)
						p.deal(solo,v.mult*.65,{"src":"shu1","type":"phys"})
						state_box[2]-=1
						return
				if state_box[2]==7:
					Run.cur.call("lancia_shuriken",last,d,10.5,.28,2.0,5.0)
					VFX.at(2,VFX.beam.bind(last,last+d*10.5,.38,c,.26))
				f.t=0.0
				return
			hit_list.append(e)
			var dd: Vector3=(e.center()-last).normalized()
			Run.cur.call("lancia_shuriken",last,dd,last.distance_to(e.center()),.08,1.9,3.0)
			VFX.at(2,VFX.beam.bind(last,e.center(),.40,c.lerp(Color.WHITE,.35),.32))
			VFX.at(2,VFX.slash.bind(e.center(),randf()*TAU,2.2,165,randf_range(-.8,.8),false,Color("f4d4ff"),.20,.0,1))
			VFX.at(2,VFX.flare.bind(e.center(),1.45,Color.WHITE,.14))
			VFX.at(2,VFX.burst.bind("spark",e.center(),dd,c,.9))
			Audio.play("swing",e.center(),1.30+(7-state_box[2])*.07)
			p.deal(e,v.mult,{"src":"shu1","crit":state_box[2]<=3,"kb":1.8,"type":"phys"})
			VFX.shake(.14)
			state_box[0]=e.center()
			state_box[2]-=1
		fields.append({"pos":p.global_position,"r":v.rng,"t":.75,"tick":.01,"every":.075,"fn":bounce_tick})
	p.gesto(0,d,.36,.12,.75,ev,0.0,{"ca":.28,"can":.32})
	return true

## shu2: Capriola Mortale (fumogeno al decollo + 3 scie fantasma + 7 shuriken esplosivi con cicatrici a terra!)
func _shu2(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var back_d: Vector3=-d
	var b: Vector3=Run.cur.ray_floor(p.global_position,back_d,4.5)
	var dist: float=p.global_position.distance_to(b)
	var leap_t:=.36
	VFX.at(2,VFX.fx.bind("step_out",p.global_position,d))
	VFX.at(2,VFX.burst.bind("smoke",p.center(),Vector3.UP,null,1.4))
	var ev := func():
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		VFX.at(2,VFX.ghost.bind(p.rig,c.lerp(Color.WHITE,.25),.36,null,null,.52))
		Audio.play("throw",p.global_position,1.25)
		Audio.play("flash",p.global_position,1.35)
		var apex: Vector3=p.center()+Vector3.UP*1.1
		for k in 7:
			var ang: float=(k-3)*.17
			var wd: Vector3=d.rotated(Vector3.UP,ang)
			var land_pt: Vector3=p.global_position+wd*7.5
			Projectile.fire(p,apex,wd,{"kind":"blade","spd":26.0,"life":.42,"mult":v.mult,"pierce":true,"r":.75,"col":c,"src":"shu2"})
			Run.cur.call("lancia_shuriken",apex,wd,9.5,.32,1.65,5.0)
			if k%2==0:
				VFX.at(2,VFX.scar.bind((p.global_position+land_pt)*.5,atan2(wd.x,wd.z),7.0,c,.55,.28))
				VFX.at(2,VFX.burst.bind("ember",land_pt+Vector3.UP*.4,Vector3.UP,c,.9))
		VFX.at(2,VFX.flare.bind(apex+d*.8,1.8,Color("f6dcff"),.18))
		VFX.shake(.30)
	p.gesto(3,d,.46,.18,.0,ev,0.0,{
		"jump_h":1.55,"jump_start":.04,"jump_end":.82,
		"spin_turns":1.0,"spin_start":.04,"spin_end":.78,
		"inv":.50,"ca":.38,"can":.42,
		"vel":func(tt: float) -> Vector3: return back_d*(dist/leap_t) if tt<leap_t else Vector3.ZERO
	})
	p.act.ev.append([.08,func(): VFX.at(2,VFX.ghost.bind(p.rig,c,.28,null,null,.42))])
	return true

## shu4: Cerchio di Lame (8 shuriken tracciano 8 raggi al suolo, brillano in tensione e poi convergono in un'esplosione!)
func _shu4(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var origin: Vector3=p.global_position
	var ev := func():
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		Audio.play("charge",origin,1.25)
		VFX.at(2,VFX.ring.bind(origin,5.6,c,.55))
		for k in 8:
			var ang:=k*TAU/8.0
			var rd:=Vector3(sin(ang),0,cos(ang))
			var pt:=origin+rd*5.4
			Run.cur.call("lancia_shuriken",origin+Vector3.UP,rd,5.4,.22,1.9,4.5)
			VFX.at(2,VFX.scar.bind(origin+rd*2.7,ang,5.4,c,.68,.24))
			VFX.at(2,VFX.flare.bind(pt+Vector3.UP*.8,1.3,Color("f4d4ff"),.52))
		var converge := func(_f):
			if p.dead: return
			Audio.play("perfect",origin,1.1)
			Audio.play("blast",origin,1.2)
			for k in 8:
				var ang:=k*TAU/8.0
				var pt:=origin+Vector3(sin(ang),1.0,cos(ang))*5.4
				Run.cur.call("lancia_shuriken",pt,-Vector3(sin(ang),0,cos(ang)),5.4,.18,2.1,5.0)
				VFX.at(2,VFX.beam.bind(pt,origin+Vector3.UP,.36,Color("ffffff"),.26))
			VFX.at(2,VFX.fx.bind("eclipse_end",origin,d,1.1))
			VFX.at(2,VFX.distort.bind(origin+Vector3.UP,5.0,.35,1.3))
			for e in p.area(origin,5.6):
				if not Run.cur.layout.muro(origin,e.global_position):
					if not e.is_boss: e.knock=(origin-e.global_position).limit_length(1.0)*9.5
					p.deal(e,v.mult,{"src":"shu4","crit":true,"type":"phys","kb":2.0})
			VFX.hitstop(40.0,true)
			VFX.shake(.50)
		fields.append({"pos":origin,"r":5.6,"t":.72,"tick":.64,"every":99.0,"fn":converge})
	p.gesto(6,d,.44,.16,.60,ev,0.0,{"spin_turns":1.0,"spin_start":.05,"spin_end":.75,"ca":.34,"can":.40})
	return true

## shu5: Scatto con Mine (4 scie fantasma + scia luminosa + 3 trappole esplosive sequenziali!)
func _shu5(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var a: Vector3=p.global_position
	var b: Vector3=Run.cur.ray_floor(a,d,v.rng)
	var dist: float=a.distance_to(b)
	var dash_t:=.24
	Audio.play("flash",a,1.3)
	VFX.at(2,VFX.scar.bind((a+b)*.5,atan2(d.x,d.z),dist,c,.75,.45))
	var drop_mine := func(idx: int):
		if p.dead: return
		var mp: Vector3=a.lerp(b,(idx+1)/4.0)
		VFX.at(2,VFX.ghost.bind(p.rig,c,.34,null,null,.46))
		VFX.field(mp,2.6,Color("ff40a0"),.45+idx*.14)
		Run.cur.call("lancia_shuriken",mp+Vector3.UP*.35,d,.05,.50,2.4,7.0)
		var boom := func(_f):
			if p.dead: return
			Audio.play("blast",mp,1.15+idx*.08)
			VFX.at(2,VFX.fx.bind("mark_boom",mp))
			VFX.at(2,VFX.ring.bind(mp,3.8,Color("f4d4ff"),.32))
			VFX.at(2,VFX.burst.bind("ember",mp+Vector3.UP*.5,Vector3.UP,c,1.3))
			for e in p.area(mp,3.8):
				if not Run.cur.layout.muro(mp,e.global_position):
					p.deal(e,v.mult,{"src":"shu5","type":"shadow","kb":4.0})
					e.stun(.85)
			VFX.shake(.35)
		fields.append({"pos":mp,"r":3.8,"t":.46+idx*.14,"tick":.38+idx*.14,"every":99.0,"fn":boom})
	p.gesto(2,d,.38,dash_t,.0,func(): p.colpi_lab+=1,0.0,{
		"inv":.45,"ca":.30,"can":.34,
		"vel":func(tt: float) -> Vector3: return d*(dist/dash_t) if tt<dash_t else Vector3.ZERO
	})
	for k in 3:
		p.act.ev.append([dash_t*(k+1)/3.5,drop_mine.bind(k)])
	return true

## shu6: Lama Cacciatrice (2 Fuma giganti collegati da un raggio di luce che orbitano e tritano per 4.5s!)
func _shu6(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var ev := func():
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		Audio.play("throw",p.global_position,1.1)
		VFX.at(2,VFX.ring.bind(p.global_position,3.8,c,.30))
		var ang_box: Array=[0.0]
		var hunt_tick := func(_f):
			if p.dead or p.stile!="shuriken": return
			ang_box[0]+=1.35
			var pos_: Vector3=p.global_position
			var p1:=pos_+Vector3(sin(ang_box[0]),1.05,cos(ang_box[0]))*3.1
			var p2:=pos_+Vector3(sin(ang_box[0]+PI),1.05,cos(ang_box[0]+PI))*3.1
			VFX.at(2,VFX.beam.bind(p1,p2,.32,c,.28))
			VFX.at(2,VFX.slash.bind(pos_+Vector3.UP*1.05,ang_box[0],3.6,240,.12,false,c.lerp(Color.WHITE,.3),.22,.0,1))
			var foes: Array=p.area(pos_,7.5)
			for k in 2:
				var pt: Vector3=p1 if k==0 else p2
				var tgt: Vector3=foes[k%foes.size()].center() if foes.size() else (p2 if k==0 else p1)
				Run.cur.call("lancia_shuriken",pt,(tgt-pt).normalized(),pt.distance_to(tgt)+.5,.28,2.4,5.0)
				if foes.size():
					var e: Enemy=foes[k%foes.size()]
					if not Run.cur.layout.muro(pos_,e.global_position):
						p.deal(e,v.mult*.90,{"src":"shu6","kb":1.0,"type":"phys"})
						VFX.at(2,VFX.flare.bind(e.center(),1.2,Color.WHITE,.14))
		fields.append({"pos":p.global_position,"r":7.5,"t":4.5,"tick":.08,"every":.34,"fn":hunt_tick})
	p.gesto(1,d,.38,.14,.70,ev,0.0,{"ca":.28,"can":.34})
	return true

## shu7: Mitraglia Kunai (raffica furiosa con flash di bocca, traccianti neon e scintille!)
func _shu7(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var burst_shot := func(idx: int):
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		VFX.at(2,VFX.fx.bind("knives",p.global_position+d*.6,d))
		for j in 2:
			var wd: Vector3=d.rotated(Vector3.UP,randf_range(-.22,.22))
			Projectile.fire(p,p.center()+wd*.5,wd,{"kind":"blade","spd":28.0,"life":.42,"mult":v.mult,"pierce":idx==5,"r":.65,"col":c,"src":"shu7"})
			Run.cur.call("lancia_shuriken",p.center()+wd*.5,wd,11.0,.30,1.45,5.0)
			if j==0: VFX.at(1,VFX.beam.bind(p.center()+wd*.5,p.center()+wd*10.0,.20,c.lerp(Color.WHITE,.3),.16))
		Audio.play("throw",p.global_position,1.25+idx*.07)
		VFX.shake(.10)
	p.gesto(5,d,.60,.06,.45,func(): burst_shot.call(0),0.0,{"flicker":8.0,"ca":.50,"can":.56})
	for k in range(1,6):
		p.act.ev.append([.06+k*.085,burst_shot.bind(k)])
	return true

## shu8: Rete Tagliente (muro laser di 3 fili neon che avanza progressivamente davanti a te spazzando tutti!)
func _shu8(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	var ev := func():
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		var side: Vector3=d.rotated(Vector3.UP,PI*.5)*2.4
		var a1: Vector3=p.center()+side
		var a2: Vector3=p.center()-side
		var origin: Vector3=p.global_position
		Run.cur.call("lancia_shuriken",a1,d,9.5,.36,2.3,6.0)
		Run.cur.call("lancia_shuriken",a2,d,9.5,.36,2.3,6.0)
		Audio.play("flash",origin,1.15)
		var step_box: Array=[0]
		var sweep := func(f):
			if p.dead or step_box[0]>=5:
				f.t=0.0
				return
			var dist_s: float=1.8+step_box[0]*1.9
			var l_pt: Vector3=a1+d*dist_s
			var r_pt: Vector3=a2+d*dist_s
			VFX.at(2,VFX.beam.bind(l_pt,r_pt,.45,Color("f4d4ff"),.24))
			VFX.at(2,VFX.beam.bind(l_pt+Vector3.UP*.4,r_pt+Vector3.UP*.4,.25,c,.22))
			VFX.at(2,VFX.scar.bind((l_pt+r_pt)*.5,atan2(side.x,side.z),4.8,c,.50,.28))
			for e in p.area(origin+d*dist_s,2.8):
				if not Run.cur.layout.muro(origin,e.global_position):
					p.deal(e,v.mult*.55,{"src":"shu8","kb":4.5,"type":"shadow"})
					e.stun(.95)
			step_box[0]+=1
		fields.append({"pos":origin,"r":9.5,"t":.45,"tick":.01,"every":.07,"fn":sweep})
		VFX.shake(.35)
	p.gesto(2,d,.44,.16,.55,ev,0.0,{"ca":.34,"can":.40})
	return true

## shu9: Tornado Shuriken (balzo ciclonico con doppia scia 360 gradi + 12 shuriken luminosi a spirale!)
func _shu9(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c: Color=p.trail_col()
	VFX.at(2,VFX.fx.bind("dance",p.global_position))
	var ring_throw := func(off_a: float):
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		Audio.play("throw",p.global_position,1.22)
		VFX.at(2,VFX.slash.bind(p.center()+Vector3.UP*.2,off_a,4.4,360,.15,off_a>.1,c.lerp(Color.WHITE,.3),.24,.0,1))
		for k in 6:
			var ang: float=off_a+k*TAU/6.0
			var wd:=Vector3(sin(ang),0,cos(ang))
			Projectile.fire(p,p.center()+wd*.4,wd,{"kind":"blade","spd":23.0,"life":.44,"mult":v.mult,"pierce":true,"r":.85,"col":c,"src":"shu9"})
			Run.cur.call("lancia_shuriken",p.center()+wd*.4,wd,9.0,.34,1.8,5.5)
		VFX.at(2,VFX.ring.bind(p.global_position,4.8,c,.30))
		VFX.at(2,VFX.burst.bind("wisp",p.center(),Vector3.UP,c,1.3))
	p.gesto(6,d,.56,.14,.85,func(): ring_throw.call(0.0),0.0,{"jump_h":1.05,"jump_start":.04,"jump_end":.84,"spin_turns":2.0,"spin_start":.04,"spin_end":.86,"inv":.48,"ca":.46,"can":.52})
	p.act.ev.append([.32,func(): ring_throw.call(PI/6.0)])
	return true

## shu3: FINALE 1 SHURIKEN — Maelstrom Fuma (4 Fuma colossali a spirale 2m->8.5m poi implodono al centro!)
func _shu3(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var origin: Vector3=p.global_position
	var c: Color=p.trail_col()
	Run.cur.darken(2.8)
	Audio.play("ult",origin,1.2)
	VFX.field(origin,v.rad,c,1.6)
	var spiral := func(step_i: int):
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		var rad: float=lerpf(2.2,8.0,step_i/4.0)
		var base_a: float=step_i*.95
		Audio.play("swing",origin,1.1+step_i*.08)
		VFX.at(2,VFX.ring.bind(origin,rad,c,.28))
		for k in 4:
			var a_: float=base_a+k*PI*.5
			var pt:=origin+Vector3(sin(a_),1.05,cos(a_))*rad
			var td:=Vector3(cos(a_),0,-sin(a_))
			Run.cur.call("lancia_shuriken",pt,td,3.2,.24,3.6,5.0)
		for e in p.area(origin,rad+1.2):
			if not Run.cur.layout.muro(origin,e.global_position):
				if not e.is_boss: e.knock=(origin-e.global_position).limit_length(1.0)*6.0
				p.deal(e,v.mult*.70,{"src":"shu3","kb":1.0,"type":"phys"})
		VFX.shake(.22)
	var implode := func():
		if p.stile!="shuriken": return
		Audio.play("blast",origin,1.15)
		VFX.at(2,VFX.fx.bind("eclipse_end",origin,d,1.35))
		VFX.at(2,VFX.ring.bind(origin,8.5,Color("f8e0ff"),.44))
		for k in 4:
			var a_:=k*PI*.5
			var pt:=origin+Vector3(sin(a_),1.05,cos(a_))*7.8
			Run.cur.call("lancia_shuriken",pt,-Vector3(sin(a_),0,cos(a_)),7.8,.20,4.0,6.0)
		for e in p.area(origin,8.5):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*2.4,{"src":"shu3","crit":true,"type":"shadow","kb":6.0})
		VFX.hitstop(55.0,true)
		VFX.shake(.80)
		Hub.rumble(1.0,.30)
	p.rig.stop_action()
	p.lab_serial+=1
	var evs: Array=[]
	for i in 5:
		evs.append([.14+i*.20,spiral.bind(i)])
	evs.append([1.22,implode])
	p.start({"a":"bladedance","full":true,"rs":1.2,"lab":6,"lab_serial":p.lab_serial,"dir":d,"dur":1.46,"hit":1.22,"walk":.30,"spin_turns":3.0,"spin_start":.04,"spin_end":.84,"inv":1.65,"nododge":true,"ca":1.34,"can":1.40,"ev":evs})
	return true

## shu10: FINALE 2 SHURIKEN — Pioggia Cremisi (balzo altissimo 2.6m + 3 ondate aeree di 24 shuriken sull'arena!)
func _shu10(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var origin: Vector3=p.global_position
	var c: Color=p.trail_col()
	Run.cur.darken(2.8)
	Audio.play("ult",origin,1.3)
	var rain_wave := func(wi: int):
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		var apex: Vector3=p.global_position+Vector3.UP*2.7
		var foes: Array=p.area(origin,v.rad)
		Audio.play("throw",apex,1.25+wi*.1)
		for k in 8:
			var pt: Vector3=foes[(k+wi*3)%foes.size()].global_position if foes.size() else origin+Vector3(randf_range(-6.5,6.5),0,randf_range(-6.5,6.5))
			var dd: Vector3=(pt-apex).normalized()
			Run.cur.call("lancia_shuriken",apex,dd,apex.distance_to(pt)+.5,.22,1.9,4.5)
			VFX.at(2,VFX.ring.bind(pt,2.2,c,.24))
		for e in foes:
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*1.15,{"src":"shu10","crit":wi==2,"type":"phys","kb":1.5})
		VFX.shake(.30+wi*.15)
		if wi==2: VFX.hitstop(48.0,true)
	p.rig.stop_action()
	p.lab_serial+=1
	var evs: Array=[[.24,func(): rain_wave.call(0)],[.52,func(): rain_wave.call(1)],[.82,func(): rain_wave.call(2)]]
	p.start({"a":"bladedance","full":true,"rs":1.4,"lab":3,"lab_serial":p.lab_serial,"dir":d,"dur":1.18,"hit":.82,"walk":0.0,"jump_h":2.65,"jump_start":.04,"jump_end":.92,"spin_turns":2.0,"spin_start":.08,"spin_end":.84,"inv":1.35,"nododge":true,"ca":1.08,"can":1.14,"ev":evs})
	return true

## shu11: FINALE 3 SHURIKEN — Gabbia dei Mille Fili (8 shuriken tendono 12 fili incrociati -> chiusura del pugno e tranciatura totale!)
func _shu11(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var origin: Vector3=p.global_position
	var c: Color=p.trail_col()
	Run.cur.darken(2.8)
	Audio.play("ult",origin,1.15)
	var posts: Array[Vector3]=[]
	for k in 8:
		var a_:=k*TAU/8.0
		posts.append(Run.cur.ray_floor(origin,Vector3(sin(a_),0,cos(a_)),7.5)+Vector3.UP*1.0)
	var cast_web := func():
		if p.stile!="shuriken": return
		p.colpi_lab+=1
		Audio.play("flash",origin,1.25)
		for k in 8:
			var pt: Vector3=posts[k]
			Run.cur.call("lancia_shuriken",origin+Vector3.UP,(pt-(origin+Vector3.UP)).normalized(),origin.distance_to(pt),.20,2.2,4.0)
			var opp: Vector3=posts[(k+3)%8]
			VFX.at(2,VFX.beam.bind(pt,opp,.28,Color("f0c8ff"),.65))
	var snap_web := func():
		if p.stile!="shuriken": return
		Audio.play("perfect",origin,1.0)
		Audio.play("blast",origin,1.2)
		VFX.at(2,VFX.fx.bind("eclipse_end",origin,d,1.3))
		VFX.at(2,VFX.ring.bind(origin,8.2,Color("ffffff"),.42))
		for k in 4:
			VFX.at(2,VFX.scar.bind(origin,k*PI*.25,14.0,c,.95,.42))
		for e in p.area(origin,8.2):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult,{"src":"shu11","crit":true,"type":"shadow","kb":4.5})
				VFX.at(2,VFX.slash.bind(e.center(),randf()*TAU,2.6,185,randf_range(-1.0,1.0),false,Color.WHITE,.26,.0,1))
		VFX.hitstop(60.0,true)
		VFX.shake(.85)
		Hub.rumble(1.0,.32)
	p.rig.stop_action()
	p.lab_serial+=1
	p.start({"a":"eclipse","full":true,"rs":1.2,"lab":7,"lab_serial":p.lab_serial,"dir":d,"dur":1.06,"hit":.72,"walk":0.0,"inv":1.20,"nododge":true,"ca":.94,"can":1.00,"ev":[[.16,cast_web],[.72,snap_web]]})
	return true

# ==============================================================================
# MAGO (A MANI NUDE) — BANCO 1: FUOCO | BANCO 2: GHIACCIO | BANCO 3: FULMINI
# ==============================================================================

## mag0 [FUOCO HADES]: Esplosione Solare (onda di fuoco dipinta -> tripla colonna di fuoco Hades + braci!)
func _mag0(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("ff5a14")
	var ev := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		var orig: Vector3=p.center()+d*.6
		var t: Enemy=p.nearest(p.global_position,v.rng,d,90)
		var boom: Vector3=t.global_position if t else Run.cur.ray_floor(p.global_position,d,8.5)
		VFX.at(2,VFX.burst.bind("fire",orig,d,c,1.3))
		Run.cur.call("onda_fuoco_hades",orig,d,orig.distance_to(boom),.24,1.45)
		Audio.play("fire",orig,1.0)
		var det := func(_f):
			if p.dead: return
			Audio.play("blast",boom,.92)
			Run.cur.call("fiamma_hades",boom,2.2,.75)
			for k in 3:
				var a_:=k*TAU/3.0
				Run.cur.call("fiamma_hades",boom+Vector3(sin(a_),0,cos(a_))*1.6,1.45,.65)
			VFX.pri=2
			VFX.burst("fire",boom+Vector3.UP*.5,Vector3.UP,c,2.4)
			VFX.burst("ember",boom+Vector3.UP*.6,Vector3.UP,Color("ffc038"),2.0)
			VFX.ring(boom,4.6,c,.38)
			VFX.ring(boom,2.8,Color("ffd24a"),.28)
			VFX.light(boom+Vector3.UP*1.5,c,7.0,9.0,.45)
			VFX.pri=1
			for e in p.area(boom,4.6):
				if not Run.cur.layout.muro(boom,e.global_position):
					p.deal(e,v.mult,{"src":"mag0","crit":true,"type":"fire","kb":4.5})
			VFX.hitstop(36.0,true)
			VFX.shake(.44)
			var burn_tick := func(_bf):
				if p.dead: return
				var pt:=boom+Vector3(randf_range(-1.8,1.8),0,randf_range(-1.8,1.8))
				Run.cur.call("fiamma_hades",pt,1.1,.45)
				for e in p.area(boom,3.8):
					if not Run.cur.layout.muro(boom,e.global_position):
						p.deal(e,v.mult*.28,{"src":"mag0","type":"fire","kb":.3})
			fields.append({"pos":boom,"r":3.8,"t":2.0,"tick":.45,"every":.45,"fn":burn_tick})
		fields.append({"pos":boom,"r":4.6,"t":.26,"tick":.21,"every":99.0,"fn":det})
	p.gesto(2,d,.46,.16,.55,ev,0.0,{"ca":.36,"can":.42})
	return true

## mag1 [FUOCO HADES]: Soffio del Drago (6 ondate di lingue di fuoco dipinte a ventaglio continuo!)
func _mag1(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("ff6818")
	var flame_tick := func(idx: int):
		if p.stile!="mago": return
		p.colpi_lab+=1
		var orig: Vector3=p.center()+d*.75
		var yaw_:=atan2(d.x,d.z)
		var wd:=d.rotated(Vector3.UP,randf_range(-.22,.22))
		Run.cur.call("onda_fuoco_hades",orig,wd,8.0,.28,1.35)
		Run.cur.call("fiamma_hades",p.global_position+wd*(2.5+idx*.9),1.4,.42)
		VFX.pri=2
		VFX.burst("fire",orig+d*(1.2+idx*.7),d,c,1.6)
		VFX.burst("ember",orig+d*(1.8+idx*.8),d,Color("ffd040"),1.4)
		VFX.slash(orig+d*(1.5+idx*.6),yaw_,4.0+idx*.4,110,randf_range(-.3,.3),idx%2==1,c,.22,.0,1)
		VFX.light(orig+d*2.5,c,6.0,8.0,.22)
		VFX.pri=1
		if idx==0 or idx==3: Audio.play("fire",orig,.95+idx*.06)
		for e in p.area(p.global_position+d*1.0,8.2,d,85):
			if not Run.cur.layout.muro(p.global_position,e.global_position):
				p.deal(e,v.mult*.55,{"src":"mag1","type":"fire","kb":1.8})
		VFX.shake(.16)
	p.gesto(3,d,.78,.12,.25,func(): flame_tick.call(0),0.0,{"inv":.35,"ca":.66,"can":.72})
	for k in range(1,6):
		p.act.ev.append([.12+k*.11,flame_tick.bind(k)])
	return true

## mag2 [FUOCO HADES]: Passo di Cenere (scatto infuocato che lascia 4 colonne di fuoco Hades in fila!)
func _mag2(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("ff5410")
	var ev := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		var a: Vector3=p.global_position
		var b: Vector3=Run.cur.ray_floor(a,d,v.rng)
		var dist: float=a.distance_to(b)
		Run.cur.call("fiamma_hades",a,1.8,.65)
		VFX.at(2,VFX.ring.bind(a,3.8,c,.32))
		for e in p.area(a,3.8):
			if not Run.cur.layout.muro(a,e.global_position):
				p.deal(e,v.mult*.80,{"src":"mag2","type":"fire","kb":3.0})
		VFX.at(2,VFX.ghost.bind(p.rig,c,.40,null,null,.50))
		p.global_position=b
		p.reset_physics_interpolation()
		for k in 4:
			Run.cur.call("fiamma_hades",a.lerp(b,float(k+1)/4.0),1.45,.70+k*.1)
		VFX.at(2,VFX.scar.bind((a+b)*.5,atan2(d.x,d.z),dist+1.2,c,2.4,.95))
		VFX.at(2,VFX.ring.bind(b,4.4,Color("ffc840"),.36))
		Audio.play("blast",b,1.05)
		for e in p.area(b,4.4):
			if not Run.cur.layout.muro(b,e.global_position):
				p.deal(e,v.mult,{"src":"mag2","type":"fire","kb":4.2})
		var path_burn := func(_f):
			if p.dead: return
			var pt: Vector3=a.lerp(b,randf())
			Run.cur.call("fiamma_hades",pt,1.15,.45)
			for e in Run.cur.near_enemies(a.lerp(b,.5),dist*.6+2.0):
				if not e.dead and Geometry3D.get_closest_point_to_segment(e.global_position,a,b).distance_to(e.global_position)<1.6+e.radius:
					p.deal(e,v.mult*.25,{"src":"mag2","type":"fire","kb":.2})
		fields.append({"pos":a.lerp(b,.5),"r":dist,"t":2.4,"tick":.40,"every":.45,"fn":path_burn})
		VFX.shake(.36)
	p.gesto(5,d,.38,.12,.40,ev,0.0,{"inv":.45,"ca":.28,"can":.34})
	return true

## mag4 [GHIACCIO HADES]: Lance di Ghiaccio (5 lance dipinte a china perforanti a ventaglio!)
func _mag4(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("48d8ff")
	var ev := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		var orig: Vector3=p.center()+d*.55
		VFX.at(2,VFX.burst.bind("shard",orig,d,Color("e4fbff"),1.6))
		Audio.play("throw",orig,1.3)
		for k in 5:
			var ang: float=(k-2)*.18
			var wd:=d.rotated(Vector3.UP,ang)
			Projectile.fire(p,orig,wd,{"kind":"blade","spd":26.0,"life":.46,"mult":v.mult*1.25,"pierce":true,"r":.75,"col":c,"src":"mag4"})
			Run.cur.call("lancia_ghiaccio_hades",orig,wd,11.5,.36,1.25)
		for e in p.area(p.global_position+d*3.5,6.0,d,75):
			if not Run.cur.layout.muro(p.global_position,e.global_position):
				e.add_status("slow",2.5,{"v":.35})
		VFX.shake(.22)
	p.gesto(2,d,.42,.16,.55,ev,0.0,{"ca":.32,"can":.38})
	return true

## mag5 [GHIACCIO HADES]: Spuntoni Glaciali (3 ondate di cristalli dipinti a china che sbocciano dal suolo!)
func _mag5(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("48d8ff")
	var origin: Vector3=p.global_position
	var side: Vector3=d.rotated(Vector3.UP,PI*.5)
	var ev := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		for wave_i in 3:
			var dist_w: float=2.4+wave_i*2.5
			var wp: Vector3=origin+d*dist_w
			var erupt := func(_f):
				if p.dead: return
				Audio.play("blast",wp,1.25+wave_i*.08)
				for s in [-1.3,0.0,1.3]:
					var sp: Vector3=wp+side*(s*(1.0+wave_i*.35))
					Run.cur.call("cristallo_hades",sp,1.45+wave_i*.28,1.05)
				VFX.at(2,VFX.burst.bind("shard",wp+Vector3.UP*.8,Vector3.UP,Color("e4fbff"),1.8))
				VFX.at(2,VFX.ring.bind(wp,3.4+wave_i*.5,c,.32))
				for e in p.area(wp,3.5+wave_i*.4):
					if not Run.cur.layout.muro(origin,e.global_position):
						p.deal(e,v.mult,{"src":"mag5","type":"shadow","kb":2.5})
						e.stun(1.2)
				VFX.shake(.28)
			fields.append({"pos":wp,"r":3.8,"t":.12+wave_i*.14,"tick":.05+wave_i*.14,"every":99.0,"fn":erupt})
	p.gesto(6,d,.46,.18,.40,ev,0.0,{"ca":.36,"can":.42})
	return true

## mag6 [GHIACCIO HADES]: Nova Glaciale (corona di 8 cristalli dipinti a china + congelamento totale 1.5s!)
func _mag6(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("58e0ff")
	var ev := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		var pos_: Vector3=p.global_position
		VFX.pri=2
		VFX.ring(pos_,6.0,Color("e4fbff"),.42)
		VFX.ring(pos_,4.0,c,.34)
		VFX.burst("shard",pos_+Vector3.UP*.9,Vector3.UP,Color("d8f8ff"),2.6)
		VFX.distort(pos_+Vector3.UP,5.4,.38,1.35)
		VFX.pri=1
		for k in 8:
			var a_:=k*TAU/8.0
			var sp:=pos_+Vector3(sin(a_),0,cos(a_))*3.6
			Run.cur.call("cristallo_hades",sp,1.75,1.15)
		Audio.play("perfect",pos_,1.2)
		Audio.play("blast",pos_,1.3)
		for e in p.area(pos_,6.0):
			if not Run.cur.layout.muro(pos_,e.global_position):
				p.deal(e,v.mult,{"src":"mag6","crit":true,"type":"shadow","kb":4.5})
				e.stun(1.5)
		VFX.hitstop(36.0,true)
		VFX.shake(.45)
	p.gesto(5,d,.44,.16,.40,ev,0.0,{"inv":.60,"ca":.34,"can":.40})
	return true

## mag7 [FULMINI]: Tempesta a Catena (spinta rapida a due mani -> fulmini viola ramificati su 8 nemici!)
func _mag7(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("b848ff")
	var ev := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		var orig: Vector3=p.center()+d*.75
		VFX.at(2,VFX.flare.bind(orig,1.8,Color("f0c8ff"),.20))
		VFX.at(2,VFX.ring.bind(p.global_position,3.2,c,.28))
		var state_box: Array=[orig, [], 8]
		Audio.play("cast",orig,1.05)
		var zap_tick := func(f):
			if p.dead or state_box[2]<=0:
				f.t=0.0
				return
			var last: Vector3=state_box[0]
			var hit_list: Array=state_box[1]
			var e: Enemy=p.nearest(last,9.0,Vector3.ZERO,360,hit_list)
			if not e:
				hit_list=hit_list.slice(-1)
				state_box[1]=hit_list
				e=p.nearest(last,9.0,Vector3.ZERO,360,hit_list)
			if not e:
				if state_box[2]==8:
					Run.cur.call("scarica",last,last+d*9.5,c,1.45,.28)
					VFX.at(2,VFX.ring.bind(p.global_position+d*8.5,2.6,c,.24))
				f.t=0.0
				return
			hit_list.append(e)
			Run.cur.call("scarica",last,e.center(),c,1.35,.26)
			VFX.at(2,VFX.ring.bind(e.global_position,2.2,c,.22))
			VFX.at(2,VFX.burst.bind("spark",e.center(),Vector3.UP,c,1.1))
			VFX.at(2,VFX.flare.bind(e.center(),1.5,Color("f4d8ff"),.15))
			Audio.play("blast",e.center(),1.25+(8-state_box[2])*.05)
			p.deal(e,v.mult*1.15,{"src":"mag7","crit":state_box[2]<=3,"type":"shadow","kb":1.5})
			e.stun(.60)
			VFX.shake(.16)
			state_box[0]=e.center()
			state_box[2]-=1
		fields.append({"pos":p.global_position,"r":9.0,"t":.75,"tick":.01,"every":.065,"fn":zap_tick})
	p.gesto(1,d,.40,.12,.60,ev,0.0,{"rs":1.55,"ca":.30,"can":.36})
	return true

## mag8 [FULMINI]: Sfera del Fulmine (nucleo elettrico che avanza 9m folgorando automaticamente chiunque entro 4m!)
func _mag8(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("88ccff")
	var origin: Vector3=p.center()+d*1.0
	var ev := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		var step_box: Array=[0]
		Audio.play("charge",origin,1.15)
		var orb_tick := func(f):
			if p.dead or step_box[0]>=6:
				f.t=0.0
				return
			var pt: Vector3=origin+d*(step_box[0]*1.6)
			VFX.at(2,VFX.flare.bind(pt,2.0,Color("e0f4ff"),.26))
			VFX.at(2,VFX.ring.bind(pt-Vector3.UP*.8,3.6,c,.26))
			VFX.at(2,VFX.burst.bind("spark",pt,Vector3.UP,c,1.2))
			var zapped:=0
			for e in p.area(pt,4.2):
				if Run.cur.layout.muro(pt,e.global_position): continue
				Run.cur.call("scarica",pt,e.center(),c,1.15,.22)
				p.deal(e,v.mult*.55,{"src":"mag8","type":"shadow","kb":1.2})
				zapped+=1
				if zapped>=3: break
			if zapped==0:
				Run.cur.call("scarica",pt,pt+Vector3(randf_range(-2,2),-.8,randf_range(-2,2)),c,1.0,.18)
			if step_box[0]==5:
				Audio.play("blast",pt,1.15)
				VFX.at(2,VFX.ring.bind(pt-Vector3.UP*.8,4.8,Color("ffffff"),.34))
				for e in p.area(pt,4.8):
					if not Run.cur.layout.muro(pt,e.global_position):
						p.deal(e,v.mult*.85,{"src":"mag8","crit":true,"type":"shadow","kb":4.5})
				VFX.shake(.35)
			step_box[0]+=1
		fields.append({"pos":origin,"r":9.5,"t":1.55,"tick":.04,"every":.22,"fn":orb_tick})
	p.gesto(2,d,.44,.16,.55,ev,0.0,{"ca":.34,"can":.40})
	return true

## mag9 [FULMINI]: Schiocco del Tuono (4 fulmini colossali dal cielo colpiscono simultaneamente con onde d'urto!)
func _mag9(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var c:=Color("98d4ff")
	var ev := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		var foes: Array=p.area(p.global_position,v.rad)
		Audio.play("blast",p.global_position,1.05)
		for k in 4:
			var pt: Vector3=foes[k].global_position if k<foes.size() else p.global_position+Vector3(sin(k*PI*.5),0,cos(k*PI*.5))*4.2
			Run.cur.call("scarica",pt+Vector3.UP*11.0,pt,c,1.45,.30)
			VFX.at(2,VFX.ring.bind(pt,3.4,Color("e8f8ff"),.32))
			VFX.at(2,VFX.burst.bind("spark",pt+Vector3.UP*.6,Vector3.UP,c,1.5))
			for e in p.area(pt,3.4):
				if not Run.cur.layout.muro(p.global_position,e.global_position):
					p.deal(e,v.mult,{"src":"mag9","crit":true,"type":"shadow","kb":4.0})
					e.stun(1.0)
		VFX.hitstop(38.0,true)
		VFX.shake(.48)
	p.gesto(4,d,.44,.16,.45,ev,0.0,{"ca":.34,"can":.40})
	return true

## mag3 [FINALE 1 — FUOCO HADES]: Inferno Cataclismico (8 pilastri di fuoco dipinti a spirale + 8 lingue radiali!)
func _mag3(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var origin: Vector3=p.global_position
	var c:=Color("ff5a14")
	Run.cur.darken(3.2)
	Audio.play("ult",origin,.88)
	Run.cur.call("fiamma_hades",origin,2.2,.85)
	var pillar_wave := func(mi: int):
		if p.dead: return
		p.colpi_lab+=1
		var foes: Array=p.area(origin,v.rad)
		var ang: float=mi*TAU/6.0
		var pt: Vector3=foes[mi%foes.size()].global_position if foes.size() else origin+Vector3(sin(ang),0,cos(ang))*5.2
		Audio.play("blast",pt,.85+mi*.04)
		Run.cur.call("fiamma_hades",pt,2.5,.85)
		VFX.pri=2
		VFX.burst("fire",pt+Vector3.UP*.6,Vector3.UP,c,2.6)
		VFX.burst("ember",pt+Vector3.UP*.8,Vector3.UP,Color("ffd24a"),2.0)
		VFX.ring(pt,4.8,c,.38)
		VFX.light(pt+Vector3.UP*2.0,c,8.0,10.0,.45)
		VFX.pri=1
		for e in p.area(pt,4.8):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*1.2,{"src":"mag3","crit":true,"type":"fire","kb":5.0})
		VFX.shake(.50)
	var solar_fin := func():
		if p.stile!="mago": return
		Audio.play("blast",origin,.72)
		for k in 8:
			var a_:=k*TAU/8.0
			var rd:=Vector3(sin(a_),0,cos(a_))
			Run.cur.call("onda_fuoco_hades",origin+Vector3.UP*.8,rd,9.0,.36,1.65)
			Run.cur.call("fiamma_hades",origin+rd*5.5,2.2,.75)
		VFX.pri=2
		VFX.ring(origin,9.5,c,.50)
		VFX.ring(origin,6.5,Color("ffd860"),.38)
		VFX.burst("fire",origin+Vector3.UP*.8,Vector3.UP,c,3.4)
		VFX.distort(origin+Vector3.UP*1.2,8.0,.48,1.7)
		VFX.pri=1
		for e in p.area(origin,9.5):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*2.2,{"src":"mag3","crit":true,"type":"fire","kb":8.0})
		VFX.hitstop(60.0,true)
		VFX.shake(.90)
		Hub.rumble(1.0,.35)
	p.rig.stop_action()
	p.lab_serial+=1
	var evs: Array=[]
	for i in 6:
		evs.append([.14+i*.18,pillar_wave.bind(i)])
	evs.append([1.36,solar_fin])
	p.start({"a":"dominion","full":true,"rs":1.0,"lab":4,"lab_serial":p.lab_serial,"dir":d,"dur":1.62,"hit":1.36,"walk":0.0,"inv":1.80,"nododge":true,"ca":1.50,"can":1.56,"ev":evs})
	return true

## mag10 [FINALE 2 — GHIACCIO HADES]: Era Glaciale (16 cristalli dipinti a china + 8 lance radiali -> frantumazione totale!)
func _mag10(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var origin: Vector3=p.global_position
	var c:=Color("48d8ff")
	Run.cur.darken(3.2)
	Audio.play("ult",origin,1.25)
	var ring1 := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		Audio.play("perfect",origin,1.15)
		VFX.at(2,VFX.ring.bind(origin,5.2,c,.45))
		for k in 8:
			var a_:=k*TAU/8.0
			Run.cur.call("cristallo_hades",origin+Vector3(sin(a_),0,cos(a_))*4.0,2.0,1.15)
		for e in p.area(origin,5.5):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*.9,{"src":"mag10","type":"shadow","kb":1.0})
				e.stun(2.0)
	var ring2 := func():
		if p.stile!="mago": return
		p.colpi_lab+=1
		Audio.play("perfect",origin,1.30)
		VFX.at(2,VFX.ring.bind(origin,9.2,Color("e4fbff"),.50))
		for k in 8:
			var a_:=k*TAU/8.0+PI/8.0
			Run.cur.call("cristallo_hades",origin+Vector3(sin(a_),0,cos(a_))*7.6,2.5,.95)
		for e in p.area(origin,9.5):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*.9,{"src":"mag10","type":"shadow","kb":1.0})
				e.stun(2.0)
	var shatter := func():
		if p.stile!="mago": return
		Audio.play("blast",origin,1.25)
		for k in 8:
			var a_:=k*TAU/8.0
			Run.cur.call("lancia_ghiaccio_hades",origin+Vector3.UP*.9,Vector3(sin(a_),0,cos(a_)),9.5,.32,1.5)
		VFX.pri=2
		VFX.burst("shard",origin+Vector3.UP*1.0,Vector3.UP,Color("e4fbff"),3.8)
		VFX.ring(origin,9.5,Color("ffffff"),.48)
		VFX.distort(origin+Vector3.UP*1.2,8.5,.48,1.7)
		VFX.pri=1
		for e in p.area(origin,9.5):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*2.5,{"src":"mag10","crit":true,"type":"shadow","kb":7.5})
		VFX.hitstop(62.0,true)
		VFX.shake(.88)
		Hub.rumble(1.0,.35)
	p.rig.stop_action()
	p.lab_serial+=1
	p.start({"a":"veil","full":true,"rs":1.0,"lab":5,"lab_serial":p.lab_serial,"dir":d,"dur":1.42,"hit":1.12,"walk":0.0,"inv":1.65,"nododge":true,"ca":1.30,"can":1.36,"ev":[[.24,ring1],[.54,ring2],[1.12,shatter]]})
	return true

## mag11 [FINALE 3 — FULMINI]: Ira di Zeus (levitazione elettrica + 12 fulmini celesti a cascata + giudizio elettrico radiale!)
func _mag11(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var origin: Vector3=p.global_position
	var c:=Color("88ccff")
	Run.cur.darken(3.2)
	Audio.play("ult",origin,1.05)
	var sky_bolt := func(bi: int):
		if p.stile!="mago": return
		p.colpi_lab+=1
		var foes: Array=p.area(origin,10.0)
		for j in 2:
			var pt: Vector3=foes[(bi*2+j)%foes.size()].global_position if foes.size() else origin+Vector3(randf_range(-7.0,7.0),0,randf_range(-7.0,7.0))
			Run.cur.call("scarica",pt+Vector3.UP*11.5,pt,c,1.45,.28)
			VFX.at(2,VFX.ring.bind(pt,3.0,Color("e4f6ff"),.26))
			VFX.at(2,VFX.burst.bind("spark",pt+Vector3.UP*.5,Vector3.UP,c,1.3))
			for e in p.area(pt,3.2):
				if not Run.cur.layout.muro(origin,e.global_position):
					p.deal(e,v.mult*.95,{"src":"mag11","type":"shadow","kb":2.0})
					e.stun(.7)
		Audio.play("flash",origin,1.05+bi*.06)
		VFX.shake(.32)
	var zeus_fin := func():
		if p.stile!="mago": return
		Audio.play("blast",origin,.78)
		VFX.pri=2
		VFX.ring(origin,10.0,Color("ffffff"),.50)
		VFX.ring(origin,7.0,c,.38)
		VFX.distort(origin+Vector3.UP*1.5,8.5,.48,1.8)
		VFX.pri=1
		for k in 8:
			var a_:=k*TAU/8.0
			var pt:=origin+Vector3(sin(a_),0,cos(a_))*8.5
			Run.cur.call("scarica",origin+Vector3.UP*1.6,pt+Vector3.UP*.6,c,1.5,.34)
			Run.cur.call("scarica",pt+Vector3.UP*11.5,pt,Color("e8f8ff"),1.4,.32)
		for e in p.area(origin,10.0):
			if not Run.cur.layout.muro(origin,e.global_position):
				p.deal(e,v.mult*2.8,{"src":"mag11","crit":true,"type":"shadow","kb":8.0})
		VFX.hitstop(64.0,true)
		VFX.shake(.95)
		Hub.rumble(1.0,.38)
	p.rig.stop_action()
	p.lab_serial+=1
	var evs: Array=[]
	for i in 6:
		evs.append([.14+i*.16,sky_bolt.bind(i)])
	evs.append([1.22,zeus_fin])
	p.start({"a":"judgement","full":true,"rs":1.05,"lab":4,"lab_serial":p.lab_serial,"dir":d,"dur":1.50,"hit":1.22,"walk":0.0,"inv":1.75,"nododge":true,"ca":1.38,"can":1.44,"ev":evs})
	return true
