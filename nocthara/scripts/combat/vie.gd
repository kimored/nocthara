extends RefCounted
# Effetto, probabilità %, durata, recupero interno, intensità, descrizione.
# Gli effetti personali iniziano al lancio. Gli altri sul primo impatto per nemico.
const PERSONAL := ["passo","rush","ward","ritmo","haste","vampa","occhio","acciaio","ardore","eco","cinetica","focus_up","fury_up"]
const SK := {
	"shadowstep":["varco",100,3,5,.15,"Passa alle spalle. Critici sul bersaglio +15%."],
	"smoke":["fiacco",70,3,6,.20,"Nube stordente. Danni dei nemici −20%."],
	"bladedance":["bleed",45,4,5,.24,"Rotazione ravvicinata. Sanguinamento 24% ATK/s."],
	"veil":["passo",100,3,6,.2,"Sparisci e prepara un critico. Movimento +20%."],
	"knives":["poison",40,3,4,.2,"Ventaglio di lame. Veleno 20% ATK/s."],
	"flashcut":["slow",60,2,4,.35,"Attraversa i nemici. Movimento −35%."],
	"clone":["rush",100,3,6,.2,"Evoca un doppio. Attacchi base +20% velocità."],
	"venom":["tossina",100,5,6,.25,"Avvelena le lame. Danni del veleno +25%."],
	"chain":["fiacco",65,3,5,.25,"Salta tra le vittime. Danni inflitti dai nemici −25%."],
	"mark":["marchio",100,4,0,.3,"Marchia una vittima. Danni diretti subiti +30%."],
	"eclipse":["bleed",100,4,0,.35,"Assalta in serie. Sanguinamento 35% ATK/s."],
	"dominion":["ritmo",100,5,0,.25,"Campo di ombre. Ricarica abilità +25% del ritmo base."],
	"judgement":["breccia",100,4,0,.25,"Fendente in linea. Danni diretti subiti +25%."],
	"kat0":["breccia",75,3,5,.15,"Scatto e taglio. Breccia +15%. Prosegui con Croce."],
	"kat1":["bleed",50,3,5,.22,"Lame lunari in linea. Sanguinamento 22% ATK/s."],
	"kat2":["focus_up",100,0,5,18,"Raffica vicina. Recuperi 18 Concentrazione."],
	"kat4":["ward",100,3,6,.3,"Spade in orbita. Danni diretti subiti −30%."],
	"kat5":["slow",65,2,4,.4,"Onda di vento. Movimento nemico −40%."],
	"kat6":["sigillo",100,4,6,.35,"Incidi il bersaglio. Il prossimo Iaido consuma il sigillo per +35% danni."],
	"kat7":["fiacco",70,3,5,.2,"Affondo stordente. Danni nemici −20%."],
	"kat8":["acciaio",100,3,5,.25,"Risposta frontale. Danni dei colpi base +25%."],
	"kat9":["varco",60,3,5,.2,"Taglio a croce. Danni critici sul nemico +20%."],
	"kat3":["breccia",100,4,0,.20,"Tagli dimensionali. Danni diretti subiti +20%."],
	"kat10":["focus_up",100,0,0,40,"Spade a ricerca. Recuperi 40 Concentrazione."],
	"kat11":["ward",100,4,0,.30,"Percorso stellare. Danni diretti subiti −30%."],
	"fal0":["fiacco",60,3,5,.2,"Spazzata elettrica. Danni nemici −20%."],
	"fal1":["slow",75,2,5,.4,"Risucchio. Movimento nemico −40%."],
	"fal2":["egida",100,3,6,.2,"Salto e impatto. Danni diretti subiti −20%."],
	"fal4":["conduttore",45,3,5,.25,"Scariche concatenate. Danni elettrici subiti +25%."],
	"fal5":["breccia",65,3,5,.18,"Fulmine verticale. Danni diretti subiti +18%."],
	"fal6":["acciaio",100,2,5,.3,"Carica in avanti. Danni dei colpi base +30%."],
	"fal7":["vampa",100,5,9,.3,"Furia rischiosa. Infliggi +30% danni e subisci +12% danni diretti."],
	"fal8":["bleed",60,4,5,.28,"Falce di ritorno. Sanguinamento 28% ATK/s."],
	"fal9":["fury_up",100,0,6,15,"Esecuzione pesante. Recuperi 15 Furia."],
	"fal3":["fiacco",100,4,0,.3,"Ciclone e schianto. Danni nemici −30%."],
	"fal10":["conduttore",100,4,0,.3,"Uragano mobile. Danni elettrici subiti +30%."],
	"fal11":["breccia",100,4,0,.25,"Tre schianti. Danni diretti subiti +25%."],
	"shu0":["bleed",55,3,4,.25,"Fuma di ritorno. Sanguinamento 25% ATK/s. Consuma Rete per +30% danni."],
	"shu1":["cinetica",65,0,4,15,"Colpisce in serie. Sul bersaglio solo torna due volte. +15 Cinetica."],
	"shu2":["passo",100,2,5,.25,"Capriola con lame. Movimento +25%."],
	"shu4":["ward",100,3,6,.3,"Difesa rotante. Danni diretti subiti −30%."],
	"shu5":["slow",70,3,5,.45,"Mine lungo lo scatto. Movimento nemico −45%."],
	"shu6":["preda",100,4,6,.2,"Lama a ricerca. Colpi base sulla preda +20%."],
	"shu7":["fiacco",40,3,5,.15,"Raffica di kunai. Danni nemici −15%."],
	"shu8":["rete",100,3,5,.35,"Fili stordenti. Movimento −35%. Prosegui con Fuma."],
	"shu9":["breccia",60,2,5,.15,"Tornado di lame. Danni diretti subiti +15%."],
	"shu3":["eco",100,4,0,.4,"Vortice Fuma. Ogni colpo base infligge +40% al bersaglio."],
	"shu10":["bleed",100,4,0,.3,"Pioggia di lame. Sanguinamento 30% ATK/s."],
	"shu11":["preda",100,4,0,.35,"Gabbia di fili. Colpi base sulla preda +35%."],
	"mag0":["braci",65,4,5,.30,"Esplosione di fuoco. Braci 30% ATK/s."],
	"mag1":["cenere",50,3,5,.25,"Soffio frontale. Danni da fuoco subiti +25%."],
	"mag2":["haste",100,2,5,.18,"Scatto di fuoco. Rimuovi Lentezza e ottieni +18% movimento."],
	"mag4":["gelo",55,3,4,.35,"Lance perforanti. Movimento −35%."],
	"mag5":["fragile",75,3,5,.3,"Spuntoni. Il prossimo colpo di fuoco o fulmine consuma Fragilità per +30%."],
	"mag6":["egida",100,3,6,.25,"Esplosione di ghiaccio. Danni diretti subiti −25%."],
	"mag7":["scossa",45,3,4,.15,"Fulmini concatenati. Danni diretti subiti +15%."],
	"mag8":["fiacco",70,3,5,.25,"Sfera elettrica. Danni nemici −25%."],
	"mag9":["ritmo",100,2,5,.4,"Scarica ravvicinata. Ricarica abilità +40% del ritmo base."],
	"mag3":["braci",100,5,0,.4,"Inferno ad area. Braci 40% ATK/s."],
	"mag10":["gelo",100,4,0,.45,"Gelo esteso. Movimento nemico −45%."],
	"mag11":["conduttore",100,4,0,.35,"Tempesta. Danni elettrici subiti +35%."]
}
const DODGE := {
	"pugnali":["istinto",3,"+15 punti critico e +0,30 al moltiplicatore critico per 3 s."],
	"katana":["luna",3,"Il prossimo colpo base ignora il 40% della difesa per 3 s."],
	"falce":["ardore",4,"+25 Furia e +20% danni per 4 s."],
	"shuriken":["doppio",3,"La prossima raffica entro 3 s lancia due lame extra, anche contro un solo nemico."],
	"mago":["duplica",4,"Entro 4 s il primo impatto della prossima magia infligge un’eco del 50%."]
}
const STATS := {
	"pugnali":[.90,.85,.20,.80,.10,1.10],"katana":[1.05,1.1,.12,.65,.06,1.0],
	"falce":[1.3,1.2,.08,.5,.03,.90],"shuriken":[.85,.8,.15,.60,.12,1.15],"mago":[.8,.75,.10,.6,.04,1.0]
}
const ELEMENTI := "3 tecniche uguali   +20% danni di quell’elemento. Due uguali   +8%. Conta solo i tre slot normali. Cambia elemento sullo stesso nemico entro 5 s. Fuoco e ghiaccio creano vapore rallentante, gelo e fulmine generano schegge, fuoco e fulmine esplodono e stordiscono."
static func bonus(el:String, slots:Array) -> float:
	if el == "": return 0
	var n := 0
	for k in slots:
		if LivingDB.skill_element(k)==el: n+=1
	return .2 if n==3 else (.08 if n==2 else 0.0)

static func descr(k:String) -> String:
	if not SK.has(k): return ""
	var r:Array=SK[k]
	return "%s\n%d%%  ·  %s  ·  %s" % [r[5],r[1],("%d s"%r[2] if r[2] else "istantaneo"),("recupero interno %d s"%r[3] if r[3] else "nessun recupero extra")]

static func build_for(id:String) -> Dictionary:
	var d:=LivingDB.discipline(id)
	return Profile.d.get("vie",{}).get(id,{"slots":[d.starters[0],"",""],"finale":d.ults[0],"aura":0,"acquisti":[]}).duplicate(true)

static func salva(id:String,b:Dictionary) -> void:
	if not Profile.d.has("vie"): Profile.d.vie={}
	Profile.d.vie[id]=b.duplicate(true)
	Profile.d.ultima_via=id
	if "--test-suite" not in OS.get_cmdline_user_args():
		Profile.save_game()

# Ordine esplicito, indipendente dall'ordine del catalogo. Ogni via parte da una tecnica gratuita.
const RAMI := {
	"pugnali":[["shadowstep","veil","clone","eclipse"],["knives","venom","mark","dominion"],["bladedance","smoke","flashcut","chain","judgement"]],
	"katana":[["kat0","kat7","kat9","kat3"],["kat1","kat4","kat2","kat10"],["kat8","kat5","kat6","kat11"]],
	"falce":[["fal0","fal7","fal9","fal3"],["fal1","fal4","fal8","fal10"],["fal2","fal6","fal5","fal11"]],
	"shuriken":[["shu0","shu4","shu9","shu3"],["shu1","shu6","shu2","shu10"],["shu7","shu5","shu8","shu11"]],
	"mago":[["mag0","mag1","mag2","mag3"],["mag4","mag5","mag6","mag10"],["mag7","mag8","mag9","mag11"]]
}
const NOMI := {
	"pugnali":["Ombra","Veleno","Lame"],"katana":["Duello","Raffica","Controllo"],
	"falce":["Furia","Tempesta","Impatto"],"shuriken":["Vortice","Caccia","Trappole"],
	"mago":["Fuoco","Ghiaccio","Fulmine"]
}
static func rami(id:String) -> Array:
	return RAMI[id]

static func percorso(id:String,j:int) -> Array:
	var a:Array=RAMI[id][j].duplicate()
	a.insert(2,"ritmo"+str(j))
	# La prima finale è in dotazione. Il suo apice ne aumenta il danno.
	if j==0: a[-1]="apice"
	return a

static func possiede(id:String,b:Dictionary,k:String) -> bool:
	var d:=LivingDB.discipline(id)
	return k in d.starters or k==d.ults[0] or k in b.acquisti

static func requisito(id:String,b:Dictionary,k:String) -> String:
	if possiede(id,b,k): return ""
	for j in 3:
		var a:=percorso(id,j)
		if k not in a: continue
		# I due nodi gemelli delle Lame sono paralleli.
		for i in a.find(k):
			if i==3 and a.size()==6 and k==a[4]: continue
			if not possiede(id,b,a[i]): return a[i]
	return ""

static func prezzo(id:String,b:Dictionary,k:String) -> int:
	if possiede(id,b,k): return 0
	if requisito(id,b,k)!="": return -1
	for j in 3:
		var a:=percorso(id,j)
		if k in a:
			if k==a[-1]: return 90
			if k==a[1]: return 30
			return 45 if k==a[2] else 60
	return -1

static func fattori(id:String,k:String) -> Vector2:
	var acquisti:Array=Profile.d.get("vie",{}).get(id,{}).get("acquisti",[])
	if not RAMI.has(id) or acquisti.is_empty(): return Vector2.ONE
	for j in 3:
		var a:Array=RAMI[id][j]
		if k not in a: continue
		if k==a[-1]:
			return Vector2(1.2,1) if j==0 and "apice" in acquisti else Vector2.ONE
		if "ritmo"+str(j) in acquisti: return Vector2(1,.9)
	return Vector2.ONE

var clock:=0.0
var ready_at:={}
var tried:={}
var misses:=0

func tick(dt:float) -> void:
	clock+=dt

func attiva(p,k:String) -> void:
	if not SK.has(k): return
	tried[k]={}
	var r:Array=SK[k]
	if not r[0] in PERSONAL and not r[0] in ["egida","tossina"]: return
	if clock<ready_at.get(k,0.0) or randf()*100>=r[1]: return
	ready_at[k]=clock+r[3]
	match r[0]:
		"focus_up": p.focus=minf(100,p.focus+r[4])
		"fury_up": p.fury=minf(100,p.fury+r[4])
		"cinetica": p.kinetic=minf(100,p.kinetic+r[4])
		_:
			if k=="mag2": p.st.erase("slow")
			if k=="fal7": p.add_status("rischio",r[2])
			p.buff(r[0],r[2],{"v":r[4],"fonte":p.Tecniche.skill_name(k)})

func impatto(p,e,k:String) -> void:
	if not SK.has(k) or e.dead: return
	var r:Array=SK[k]
	if r[0] in PERSONAL or r[0] in ["egida","tossina","marchio"]: return
	if not tried.has(k): tried[k]={}
	var uid:="%d:%d"%[e.get_instance_id(),e.era]
	if tried[k].has(uid) or clock<e.ricariche.get(k,0.0): return
	tried[k][uid]=true
	if randf()*100>=r[1]: return
	e.ricariche[k]=clock+r[3]
	var params:={"v":r[4],"fonte":p.Tecniche.skill_name(k)}
	if r[0] in ["bleed","poison","braci"]: params.dps=p.s.atk*r[4]
	e.add_status(r[0],r[2],params)

func schiva(p) -> void:
	var r:Array=DODGE[p.stile]
	p.buff(r[0],r[1],{"fonte":"Schivata perfetta"})
	if p.stile=="falce": p.fury=minf(100,p.fury+25)

func manca(p,e,k:String,back:bool,tiro:float=-1.0) -> bool:
	if not (k in ["atk","dash_atk"] or SK.has(k)) or p.Tecniche.is_ult(k): return false
	if back or e.state==e.S.STUN or e.st.has("rotto") or misses>=2:
		misses=0
		return false
	var q:float=.03 if e.is_boss else (.04 if e.get_meta("priority",false) else (.05 if e.elite!="" else (.08 if e.id in ["hound","specter"] else (.01 if e.id in ["golem","knight"] else .02))))
	if e.affisso=="Elusivo" or (e.id=="hound" and e.state==e.S.CHASE): q+=.15
	if p.st.has("nebbia"): q+=.10
	if k not in ["atk","dash_atk"]: q*=.5
	if (randf() if tiro<0 else tiro)<minf(.25,q):
		misses+=1
		Run.cur.popup(e.center(),"MISS",Color("a7c7f5"),.77)
		return true
	misses=0
	return false

static func partenza(id:String) -> Dictionary:
	var b:=build_for(id)
	return {"discipline":id,"starter_skill":b.slots[0],"via_slots":b.slots.duplicate(),"starter_ult":b.finale,"mago_elem":int(b.aura)}

static func parti(id:String) -> void:
	var go:=func(): Game.start_living(partenza(id))
	if RunState.is_valid_save(Profile.d.get("living_run",{})):
		Game.open("confirm",{"title":"Nuova spedizione","text":"La nuova discesa sostituirà quella in corso. I tuoi sblocchi restano.","yes":"Scendi","cb":go})
	else: go.call()

static func sintesi(slots:Array) -> String:
	for el in ["fuoco","ghiaccio","fulmine"]:
		var x:=bonus(el,slots)
		if x>0: return "%s   +%d%% danni"%[el.capitalize(),roundi(100*x)]
	return "Intreccio   ·   Alterna gli elementi per reagire"

static func btn(t:String,cb:Callable,active:bool=false,icon:String="",sz:int=19) -> Button:
	var b:=UI.button(t,cb,0,sz,icon)
	b.add_theme_font_override("font",UI.bold())
	b.add_theme_color_override("font_color",Color("fff0ca") if active else Color("dcd5ec"))
	b.add_theme_stylebox_override("normal",UI.flat(Color("342044") if active else Color("141121ed"),9,12,2 if active else 1,Color("d4a0ff") if active else Color("51405f")))
	b.custom_minimum_size.y=64
	b.clip_text=true
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return b
