extends Player
const Armi := preload("res://scripts/lab/armi.gd")
const Pose := preload("res://scripts/lab/pose.gd")
const Tecniche := preload("res://scripts/lab/skills.gd")
var stile := "pugnali"
var focus := 0.0
var parry := 0.0
var colpi_lab := 0

func _ready() -> void:
	super()
	skills=Tecniche.new(self)
	_neon_pugnali()

func scegli(id: String) -> void:
	if id==stile: return
	act={}; rig.stop_action(); combo=0; combo_t=0; focus=0; parry=0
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
	return Color("c344ff") if stile=="falce" else (Color("d36aff") if stile=="katana" else super())

func _neon_pugnali() -> void:
	for w in rig.weapons.values():
		Armi.pugnale(w)

func _tick(dt: float) -> void:
	super(dt)
	parry=maxf(0,parry-dt)
	energy=s.energy

func _attack(dir: Vector3) -> void:
	if stile=="pugnali":
		super(dir)
		return
	var i:=combo%4
	combo=i+1
	combo_t=1.15
	var t:=acquire(aim,4.7 if stile=="falce" else 3.9)
	var d:=flat_to(t.global_position).normalized() if t and flat_to(t.global_position).length()>.05 else aim
	var fal:=stile=="falce"
	var tempo: float=[.48,.44,.55,.69][i] if fal else [.38,.37,.45,.58][i]
	var hit:=tempo*.48
	var r: float=([3.2,3.0,3.6,3.7] if fal else [2.4,2.4,2.75,3.0])[i]
	var arc: float=([140,155,250,105] if fal else [115,125,170,90])[i]
	var danno: float=([1.25,1.3,1.5,2.2] if fal else [1.05,1.15,1.3,1.9])[i]
	gesto(i,d,tempo,hit,.48 if fal else .63,func():
		var n:=fendente(d,r,arc,danno,"atk",i==3)
		if n>0 and i==3:
			focus=minf(100,focus+25)
			frenzy("precision",5)
	)

func gesto(id: int,d: Vector3,dur: float,hit: float,walk: float,fn: Callable) -> void:
	rig.stop_action()
	var speed:=1.0+minf(.30,tier*.055)
	var windup:=func():
		for tr in trails:
			if tr.side=="r": tr.go(.26 if stile=="katana" else .36, .12 if stile=="katana" else .0)
		Audio.play("swing",global_position)
	start({"lab":id,"dir":d,"dur":dur,"hit":hit,"walk":walk,"spd":speed,"ca":hit+.05,"can":dur*.83,"ev":[[maxf(.025,hit-.10),windup],[hit,fn]]})

func fendente(d: Vector3,r: float,arc: float,mult: float,src: String,forte:=false) -> int:
	colpi_lab+=1
	var c:=trail_col()
	var q:=global_position+Vector3.UP*.94
	var yaw_:=atan2(d.x,d.z)
	var old:=VFX.pri
	VFX.pri=2
	VFX.slash(q,yaw_,r,arc,-.12 if combo%2 else .16,false,c,.28 if forte else .19)
	if forte:
		VFX.slash(q+Vector3.UP*.15,yaw_+.08,r*1.04,arc,.16,true,c.lightened(.4),.27)
	VFX.pri=old
	var hits:=area(global_position+d*.30,r,d,arc)
	var count:=0
	var primo: Enemy
	for e in hits:
		if Run.cur.layout.muro(global_position,e.global_position): continue
		var dealt:=deal(e,mult,{"src":src,"kb":4.0 if forte else 1.8,"type":"shadow" if stile=="falce" else "phys"})
		if dealt>0:
			if not primo: primo=e
			count+=1
			if stile=="falce" and count<=2:
				Run.cur.call("scarica",q+d*.9,e.center(),c)
	if stile=="falce":
		Run.cur.call("scarica",rig.base("r"),rig.tip("r"),c)
		Run.cur.call("scarica",q,q+d*r+Vector3.UP*.24,c)
	if count>0:
		VFX.at(2,VFX.flare.bind(primo.center(),1.15 if forte else .60,c,.14))
		VFX.at(2,VFX.burst.bind("magic",primo.center(),d,c,1.2 if forte else .63))
		VFX.shake(.24 if forte else .09)
		VFX.hitstop(36.0 if forte else 14.0,forte)
		Hub.rumble(.55 if forte else .25,.065)
	return count

func potente() -> float:
	if focus < 99: return 1.0
	focus=0
	VFX.at(2,VFX.flare.bind(center(),2.0,trail_col(),.22))
	return 1.65

func take(n: float,from: Vector3,o: Dictionary={}) -> bool:
	if stile=="katana" and parry>0 and not o.get("ground",false):
		var d:=flat_to(from).normalized()
		if d.dot(fwd())>-.15:
			parry=0
			focus=minf(100,focus+40)
			frenzy("precision",12)
			VFX.at(2,VFX.flare.bind(center(),1.55,Color("f1c7ff"),.20))
			Audio.play("perfect",global_position)
			inv=.35
			gesto(1,d,.46,.12,.25,func(): fendente(d,3.0,150,2.7,"kat2",true))
			return false
	return super(n,from,o)
