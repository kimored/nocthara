extends Screen
## Configurazione permanente per disciplina, distinta dall’equipaggiamento della discesa.
const Tecniche := preload("res://scripts/actors/living_skills.gd")
const ORDER := ["pugnali", "katana", "falce", "shuriken", "mago"]

var disc := "pugnali"
var mago_elem := 0
var selected:=""
var acceso:=""
var b:Dictionary
const V=preload("res://scripts/combat/vie.gd")

const ORO:=Color("ffda91")
const LUCE:=Color("73eed1")
const LILLA:=Color("cea0ff")
const SPENTO:=Color("88829e")

func _frame() -> void:
	var bg:=ColorRect.new()
	bg.color=Color("090817f9")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	body=Control.new()
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(body)

func titolo(k:String) -> String:
	if k.begins_with("ritmo"): return "Ritmo · "+V.NOMI[disc][int(k.right(1))]
	if k=="apice": return Tecniche.skill_name(V.RAMI[disc][0][-1])+" +"
	return Tecniche.skill_name(k)

func icona(k:String) -> String:
	if k.begins_with("ritmo"): return "s_star"
	return "skills/"+(V.RAMI[disc][0][-1] if k=="apice" else k)

func build() -> void:
	if selected=="":
		disc=Profile.d.get("ultima_via","pugnali")
		selected=V.build_for(disc).slots[0]
	b=V.build_for(disc)
	mago_elem=int(b.aura)
	var sf:=TouchPad.safe()
	var col:=UI.vbox([],14)
	col.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	col.offset_left=42+sf.x
	col.offset_right=-42-sf.z
	col.offset_top=22+sf.y
	col.offset_bottom=-22-sf.w
	body.add_child(col)
	var tabs_:=UI.hbox([UI.button("Rifugio",close,165,21,"s_arrow")],12)
	for id in ORDER:
		tabs_.add_child(V.btn(LivingDB.discipline(id).name,cambia.bind(id),disc==id,"",21))
	col.add_child(tabs_)
	var row:=UI.hbox([],26)
	col.add_child(UI.grow(row,true,true))
	var left:=UI.vbox([],6)
	row.add_child(UI.grow(left,true,true,1.9))
	var totale:=0
	var fatti:=0
	var ramo:=0
	for j in 3:
		for k in V.percorso(disc,j):
			totale+=1
			if V.possiede(disc,b,k): fatti+=1
			if k==selected: ramo=j
	left.add_child(UI.hbox([UI.grow(UI.label("Vie dell’Ordine",36,ORO,true)),UI.label("%d / %d nodi"%[fatti,totale],23,LUCE)]))
	var bar:=ProgressBar.new()
	bar.show_percentage=false
	bar.custom_minimum_size.y=7
	bar.max_value=totale
	bar.value=fatti
	if acceso!="":
		bar.value=fatti-1
		bar.create_tween().tween_property(bar,"value",fatti,.4)
	bar.add_theme_stylebox_override("background",UI.flat(Color("2d2941"),3,0))
	bar.add_theme_stylebox_override("fill",UI.flat(LUCE,3,0))
	left.add_child(bar)
	var board:=Control.new()
	board.name="Albero"
	board.draw.connect(disegna.bind(board))
	left.add_child(UI.grow(board,true,true))
	for j in 3:
		var via:=V.percorso(disc,j)
		for i in via.size():
			var k:String=via[i]
			var xy:=punto(j,i,via.size())
			var bt:=Button.new()
			bt.name="Nodo_"+k
			bt.flat=true
			bt.accessibility_name=titolo(k)
			bt.pressed.connect(scegli.bind(k))
			bt.draw.connect(disegna_nodo.bind(bt,k))
			board.add_child(bt)
			bt.anchor_left=xy.x
			bt.anchor_right=xy.x
			bt.anchor_top=xy.y
			bt.anchor_bottom=xy.y
			bt.offset_left=-68
			bt.offset_right=68
			bt.offset_top=-52
			bt.offset_bottom=52
			if acceso==k:
				bt.pivot_offset=Vector2(68,52)
				var tw:=bt.create_tween()
				tw.tween_property(bt,"scale",Vector2.ONE*1.14,.14)
				tw.tween_property(bt,"scale",Vector2.ONE,.24)
	acceso=""
	var legenda:=UI.hbox([],24)
	for item in [["Acquisito",LUCE],["Disponibile",LILLA],["Bloccato",SPENTO],["Selezione",ORO]]:
		var label:=UI.label(item[0],21,item[1])
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		legenda.add_child(UI.grow(label))
	left.add_child(legenda)
	var right:=UI.vbox([],12)
	var panel:=UI.panel(right,"tip",22)
	panel.add_theme_stylebox_override("panel",UI.flat(Color("181426f5"),18,24,2,Color("483655")))
	row.add_child(UI.grow(panel,true,true,1))
	right.add_child(UI.hbox([UI.grow(UI.label("Via · "+V.NOMI[disc][ramo],25,ORO,true)),UI.label("%d frammenti"%Profile.d.eclipse_shards,22,ORO)]))
	var details:=UI.vbox([],12)
	right.add_child(UI.grow(UI.scroll(details),true,true))
	var d:=LivingDB.discipline(disc)
	var passivo:=selected.begins_with("ritmo") or selected=="apice"
	var cost:=V.prezzo(disc,b,selected)
	var tipo:="Potenziamento permanente" if passivo else ("Finale" if selected in d.ults else "Tecnica")
	var header:=UI.vbox([UI.label(tipo,20,LILLA),UI.label(titolo(selected),29,UI.TXT,true,true)],4)
	details.add_child(UI.hbox([UI.img(icona(selected),90),UI.grow(header)]))
	var desc:=V.descr(selected)
	if selected=="apice":
		desc="La finale iniziale è già disponibile. Questo nodo ne aumenta il danno del 20%."
	elif passivo:
		var names:=PackedStringArray()
		for k in V.RAMI[disc][ramo].slice(0,-1): names.append(Tecniche.skill_name(k))
		desc="Ricarica ridotta del 10% per "+", ".join(names)+". Si attiva senza occupare uno slot."
	details.add_child(UI.label(desc,23,UI.TXT,false,true))
	if cost<0:
		var req:=V.requisito(disc,b,selected)
		details.add_child(UI.label("Sblocca prima "+titolo(req)+".",22,ORO,false,true))
		details.add_child(V.btn("Vai al requisito",scegli.bind(req),true,"s_arrow",22))
	elif cost>0:
		var buy:=V.btn("Sblocca  ·  %d frammenti"%cost,compra,true,"s_star",22)
		details.add_child(buy)
		if Profile.d.eclipse_shards<cost:
			buy.disabled=true
			details.add_child(UI.label("Mancano %d frammenti"%(cost-Profile.d.eclipse_shards),21,ORO))
	elif passivo:
		details.add_child(UI.label("Potenziamento attivo",23,LUCE))
	elif selected in d.ults:
		if selected==b.finale: details.add_child(UI.label("Finale equipaggiata",22,LUCE))
		else: details.add_child(V.btn("Usa come finale",equip.bind(3),true))
	else:
		if selected in b.slots:
			details.add_child(UI.label("Equipaggiata nello slot %d"%(b.slots.find(selected)+1),22,LUCE))
			if b.slots.count("")<2:
				var changes:=UI.hbox([],6)
				for idx in 3:
					if b.slots[idx]!="" and b.slots[idx]!=selected:
						changes.add_child(V.btn("Scambia con "+str(idx+1),equip.bind(idx)))
				details.add_child(changes)
				details.add_child(V.btn("Rimuovi dallo slot",rimuovi))
		else:
			details.add_child(UI.label("Scegli lo slot da occupare",21,LUCE))
			for i in 3:
				var k:String=b.slots[i]
				details.add_child(V.btn("%d   %s"%[i+1,titolo(k) if k!="" else "Slot libero"],equip.bind(i),false,icona(k) if k!="" else "",20))
				if k=="": break
	if disc=="mago":
		details.add_child(UI.label("Attacco base",21,ORO))
		var aura:=UI.hbox([],6)
		for i in 3: aura.add_child(V.btn(["Fuoco","Ghiaccio","Fulmine"][i],elemento.bind(i),mago_elem==i,"skills/mag_attack_"+str(i)))
		details.add_child(aura)
		details.add_child(UI.label(V.sintesi(b.slots),20,LILLA,false,true))
		details.add_child(UI.label(V.ELEMENTI,19,UI.TXT,false,true))
	details.add_child(UI.label("Schivata perfetta   ·   "+V.DODGE[disc][2],19,SPENTO.lightened(.32),false,true))
	right.add_child(UI.label("In spedizione",23,ORO,true))
	var slots:=UI.hbox([],10)
	for k in b.slots+[b.finale]:
		var btn:=V.btn("–" if k=="" else "",scegli.bind(k),selected==k,icona(k) if k!="" else "")
		btn.add_theme_constant_override("icon_max_width",55)
		btn.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		btn.disabled=k==""
		btn.custom_minimum_size.y=82
		slots.add_child(btn)
	right.add_child(slots)
	right.add_child(UI.hbox([V.btn("Armeria",Game.start_armory.bind(disc),false,"s_hammer",21),V.btn("Scendi",V.parti.bind(disc),true,"s_sword",22)]))
	if Game.menu_ and Game.menu_.has_method("preview_discipline"):
		Game.menu_.call("preview_discipline",disc,mago_elem)

func punto(j:int,i:int,n:int) -> Vector2:
	var level:=i if n==5 or i<4 else i-1
	var x:float=.5+(j-1)*[.22,.265,.29,.315,.33][level]
	if n==6 and level==3: x+=-.079 if i==3 else .079
	return Vector2(x,.875-.18*level)

func disegna(c:Control) -> void:
	var s:=c.size
	var center:=s*Vector2(.5,.53)
	for r in [185,300,340]:
		c.draw_arc(center,r,0,TAU,128,Color("30233c"),1.5,true)
	for j in 3:
		var a:=V.percorso(disc,j)
		var x:=punto(j,a.size()-1,a.size()).x*s.x
		c.draw_string(UI.bold(),Vector2(x-150,28),V.NOMI[disc][j].to_upper(),HORIZONTAL_ALIGNMENT_CENTER,300,23,ORO)
		for i in a.size():
			var pt:=punto(j,i,a.size())*s
			var prev:=[i-1]
			if a.size()==6 and i==4: prev=[2]
			if a.size()==6 and i==5: prev=[3,4]
			for idx in prev:
				var from:Vector2=punto(j,idx,a.size())*s if idx>=0 else Vector2(s.x*.5,s.y-4)
				var tint:=LUCE if V.possiede(disc,b,a[i]) else (LILLA if V.prezzo(disc,b,a[i])>0 else Color("48405c"))
				var mid:=from.lerp(pt,.45)
				var path:=PackedVector2Array([from,Vector2(from.x,mid.y),Vector2(pt.x,mid.y),pt]) if idx>=0 else PackedVector2Array([from,pt])
				c.draw_polyline(path,Color(tint,.13),12,true)
				c.draw_polyline(path,tint,3,true)

func disegna_nodo(bt:Button,k:String) -> void:
	var pt:=bt.size*.5
	var cost:=V.prezzo(disc,b,k)
	var ring:=LUCE if cost==0 else (LILLA if cost>0 else SPENTO)
	var chosen:=selected==k
	var r:=40.0 if k=="apice" or k in Tecniche.ALL_ULTS else 35.0
	bt.draw_circle(pt,r+5,Color("100e1d"))
	if chosen or bt.has_focus():
		bt.draw_circle(pt,r+11,Color(ORO,.18))
		bt.draw_arc(pt,r+9,0,TAU,64,ORO,3,true)
	bt.draw_arc(pt,r+2,0,TAU,64,ring,3,true)
	var tex:=UI.tex(icona(k))
	if tex: bt.draw_texture_rect(tex,Rect2(pt-Vector2.ONE*r*.78,Vector2.ONE*r*1.56),false,Color.WHITE if cost>=0 else Color(.6,.58,.72,.68))
	var badge:=pt+Vector2(r*.78,-r*.68)
	var mark:="+" if cost>0 else ("✓" if cost==0 else "")
	if k in b.slots: mark=str(b.slots.find(k)+1)
	elif k==b.finale: mark="F"
	bt.draw_circle(badge,15,ring)
	var ink:=Color("100c1c")
	if cost<0:
		bt.draw_arc(badge+Vector2(0,-2),5,PI,TAU,14,ink,2,true)
		bt.draw_rect(Rect2(badge-Vector2(7,2),Vector2(14,10)),ink)
	elif mark=="✓":
		bt.draw_polyline(PackedVector2Array([badge+Vector2(-7,0),badge+Vector2(-2,5),badge+Vector2(7,-6)]),ink,3,true)
	else: bt.draw_string(UI.bold(),badge+Vector2(-15,7),mark,HORIZONTAL_ALIGNMENT_CENTER,30,21,ink)
	var label:=titolo(k) if not k.begins_with("ritmo") else "Ricarica  −10%"
	var w:=UI.bold().get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+18
	var y:=pt.y+45
	bt.draw_rect(Rect2(pt.x-w*.5,y-2,w,26),Color("100e1dfa"))
	bt.draw_string(UI.bold(),Vector2(pt.x-w*.5,y+18),label,HORIZONTAL_ALIGNMENT_CENTER,w,20,ORO if chosen else (UI.TXT if cost>=0 else SPENTO))

func cambia(id:String) -> void:
	disc=id
	b=V.build_for(id)
	selected=b.slots[0]
	memoria()
func elemento(i:int) -> void:
	b.aura=i
	memoria()
func scegli(k:String) -> void:
	if k=="": return
	selected=k
	refresh()
func compra() -> void:
	var cost:=V.prezzo(disc,b,selected)
	if cost<=0: return
	if Profile.d.eclipse_shards<cost:
		Game.note("Ti mancano %d frammenti"%int(cost-Profile.d.eclipse_shards),UI.GOLD)
		return
	Profile.d.eclipse_shards-=cost
	b.acquisti.append(selected)
	acceso=selected
	memoria()
func equip(i:int) -> void:
	if not V.SK.has(selected) or V.prezzo(disc,b,selected)!=0: return
	if i==3: b.finale=selected
	else:
		var precedente:int=b.slots.find(selected)
		if precedente>=0: b.slots[precedente]=b.slots[i]
		b.slots[i]=selected
		b.slots=b.slots.filter(func(k): return k!="")
		while b.slots.size()<3: b.slots.append("")
	memoria()
func rimuovi() -> void:
	if selected in b.slots and b.slots.count("")<2:
		b.slots.erase(selected)
		b.slots.append("")
		memoria()
func memoria() -> void:
	V.salva(disc,b)
	refresh()
func refresh() -> void:
	UI.clear(body)
	build()
	focus_first.call_deferred()
