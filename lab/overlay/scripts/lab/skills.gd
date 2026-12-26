extends PlayerSkills
const NAMES := {
	"kat0":"Lama Silente","kat1":"Luna Spezzata","kat2":"Contrattacco","kat3":"Tempesta delle Lame",
	"fal0":"Falce del Tuono","fal1":"Richiamo del Vuoto","fal2":"Corsa della Tempesta","fal3":"Eclissi Elettrica"}
const DATA := {
	"kat0":[3.4,2.8,4.3,"dir"],"kat1":[4.5,1.8,12.0,"dir"],"kat2":[4.0,2.6,3.0,"self"],"kat3":[7.0,1.0,4.0,"self"],
	"fal0":[3.7,2.4,3.9,"dir"],"fal1":[5.0,1.3,4.5,"self"],"fal2":[4.2,2.0,7.0,"dir"],"fal3":[7.0,1.1,4.5,"self"]}

static func registra() -> void:
	for id in DATA:
		var v: Array=DATA[id]
		DB.skills[id]={"n":[NAMES[id],NAMES[id]],"d":["",""],"syn":["",""],"br":"blade","cost":0,"cd":v[0],"mult":v[1],"mr":0.0,"rng":v[2],"rad":v[2],"aim":v[3],"ult":id.ends_with("3")}

func use(id: String, dir: Vector3) -> bool:
	var used:=super(id,dir)
	if used:
		# Attivazione breve e localizzata sul personaggio, anche per difese e buff.
		var c:=Color("d36aff") if id!="venom" else Color("94ff53")
		VFX.at(2,VFX.flare.bind(p.center(),.67 if not DB.skills[id].get("ult",false) else 1.04,c,.16))
	return used

func val(id: String) -> Dictionary:
	var v:=super(id)
	v.cost=0
	# Lab: tempi ridotti ma leggibili; nessun costo energia. Il tasto azzera permette di ripetere una prova.
	v.cd=minf(float(v.cd),7.0 if DB.skills[id].get("ult",false) else 4.5)
	return v

func _kat0(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	p.gesto(4,d,.62,.34,.2,func():
		var q:=p.global_position
		var end:=Run.cur.ray_floor(q,d,2.4)
		p.global_position=end; p.reset_physics_interpolation()
		VFX.at(2,VFX.scar.bind((q+end)*.5,atan2(d.x,d.z),q.distance_to(end)+2.0,p.trail_col(),.32,.22))
		p.fendente(d,3.4,100,v.mult*m,"kat0",true)
	)
	return true

func _kat1(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	p.gesto(1,d,.5,.21,.56,func():
		p.fendente(d,2.2,130,.65,"kat1")
		Projectile.fire(p,p.center()+d*.65,d,{"kind":"blade","spd":20.0,"life":.55,"mult":v.mult*m,"pierce":true,"r":1.1,"col":p.trail_col(),"src":"kat1"})
		VFX.at(2,VFX.flare.bind(p.center()+d*.7,1.15,p.trail_col(),.15))
	)
	return true

func _kat2(_v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	p.parry=.48
	p.rig.stop_action()
	p.start({"lab":6,"dir":d,"dur":.55,"hit":.26,"walk":.25,"can":.49,"ca":.49})
	VFX.at(2,VFX.flare.bind(p.center()+d*.42,.75,Color("eac2ff"),.18))
	return true

func _kat3(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	var m: float=p.potente()
	p.gesto(7,d,.95,.20,.55,func():
		for j in 4:
			var dir:=d.rotated(Vector3.UP,j*TAU/4)
			var delay:=j*.16
			var fn:=func():
				if p.dead or p.stile!="katana": return
				p.fendente(dir,3.8,150,v.mult*m,"kat3",j==3)
				Run.cur.call("spada_spettrale",p.center()+dir*.5,dir)
				Projectile.fire(p,p.center()+dir*.5,dir,{"kind":"blade","spd":17,"life":.28,"mult":.55*m,"pierce":true,"r":.7,"col":p.trail_col(),"src":"kat3"})
			p.procs.later(delay,fn)
	)
	return true

func _fal0(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	p.gesto(4,d,.52,.24,.52,func():
		p.fendente(d,3.9,200,v.mult,"fal0",true)
	)
	return true

func _fal1(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	p.gesto(5,d,.70,.24,.35,func():
		for e in p.area(p.global_position,4.5):
			if not Run.cur.layout.muro(p.global_position,e.global_position) and not e.is_boss:
				e.knock = (p.global_position-e.global_position).limit_length(1.0)*9.0
		Run.cur.call("scarica",p.center(),p.center()+d*4.0,p.trail_col())
		p.procs.later(.25,func():
			if p.stile=="falce" and not p.dead: p.fendente(d,3.8,360,v.mult*1.6,"fal1",true))
	)
	return true

func _fal2(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	p.gesto(6,d,.54,.22,.35,func():
		var a: Vector3=p.global_position
		var b: Vector3=Run.cur.ray_floor(a,d,6.0)
		p.inv=.30
		Run.cur.call("scarica",a+Vector3.UP,b+Vector3.UP,p.trail_col())
		for e in Run.cur.near_enemies(a.lerp(b,.5),4.6):
			if not e.dead and Geometry3D.get_closest_point_to_segment(e.global_position,a,b).distance_to(e.global_position)<1.25+e.radius and not Run.cur.layout.muro(a,e.global_position):
				p.deal(e,v.mult,{"src":"fal2","type":"shadow","kb":2.0})
		p.global_position=b
		p.reset_physics_interpolation()
	)
	return true

func _fal3(v: Dictionary,d: Vector3,_pos: Vector3,_dir: Vector3) -> bool:
	p.gesto(7,d,1.05,.20,.7,func():
		for j in 4:
			var dir:=d.rotated(Vector3.UP,j*TAU/4.0)
			p.procs.later(j*.19,func():
				if p.stile=="falce" and not p.dead:
					p.fendente(dir,4.15,140,v.mult,"fal3",j==3))
	)
	return true
