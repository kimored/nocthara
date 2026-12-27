extends Screen
## Configurazione permanente per disciplina, distinta dall’equipaggiamento della discesa.
const Tecniche := preload("res://scripts/actors/living_skills.gd")
const ORDER := ["pugnali", "katana", "falce", "shuriken", "mago"]

var disc := "pugnali"
var mago_elem := 0
var selected:=""
var scorrimento:=0
var b:Dictionary
const V=preload("res://scripts/combat/vie.gd")

func _frame() -> void:
	var g := TextureRect.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.01, 0.006, 0.02, 0.94))
	gr.set_color(1, Color(0.01, 0.006, 0.02, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_to = Vector2(1, 0)
	g.texture = gt
	g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	g.anchor_right = 0.78
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(g)
	body = Control.new()
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	body.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(body)

func build() -> void:
	if selected=="":
		disc=Profile.d.get("ultima_via","pugnali")
		selected=V.build_for(disc).slots[0]
	b=V.build_for(disc)
	mago_elem=int(b.aura)
	var sf:=TouchPad.safe()
	var col:=UI.vbox([],12)
	col.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	col.offset_left=48+sf.x
	col.offset_right=1120+sf.x
	col.offset_top=32+sf.y
	col.offset_bottom=-32-sf.w
	body.add_child(col)
	var title:=UI.label("Vie dell’Ordine",38,UI.GOLD,true)
	col.add_child(UI.hbox([UI.button("Rifugio",close,165,20,"s_arrow"),UI.grow(title),UI.label("%d frammenti"%Profile.d.eclipse_shards,23,UI.GOLD)]))
	var tabs_=UI.hbox([],8)
	for id in ORDER:
		tabs_.add_child(V.btn(LivingDB.discipline(id).name,cambia.bind(id),disc==id))
	col.add_child(tabs_)
	var list:=UI.vbox([],10)
	var sc:=UI.scroll(list)
	sc.name="Rami"
	col.add_child(sc)
	sc.set_deferred("scroll_vertical",scorrimento)
	var d:=LivingDB.discipline(disc)
	var accent:=Color(d.color).lightened(.35)
	list.add_child(UI.label(d.mechanic+"    /    "+d.mechanic_desc,20,accent,false,true))
	list.add_child(UI.label("Schivata perfetta   ·   "+V.DODGE[disc][2],19,UI.TXT,false,true))
	if disc=="mago":
		var aura:=UI.hbox([UI.label("Attacco base",20,UI.GOLD)])
		for i in 3: aura.add_child(V.btn(["Fuoco","Ghiaccio","Fulmine"][i],elemento.bind(i),mago_elem==i,"skills/mag_attack_"+str(i)))
		list.add_child(aura)
		list.add_child(UI.label(V.sintesi(b.slots)+"   ·   "+V.ELEMENTI,18,accent,false,true))
	list.add_child(UI.label("Tocca una tecnica. Sblocca i nodi dall’alto al basso con i frammenti del Rifugio.",18,UI.TXT,false,true))
	var albero:=UI.hbox([],12)
	list.add_child(albero)
	var branches:=V.rami(disc)
	for j in 3:
		var ramo:=UI.vbox([],6)
		albero.add_child(UI.grow(ramo))
		var l:=UI.label(["Fuoco","Ghiaccio","Fulmine"][j] if disc=="mago" else ["I","II","III"][j],20,UI.GOLD,true)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		ramo.add_child(l)
		for k in branches[j]:
			var costo:=V.prezzo(disc,b,k)
			var prefix:="◆ " if k in d.ults else ""
			if k in b.slots: prefix=str(b.slots.find(k)+1)+"  "
			elif k==b.finale: prefix="★ "
			var bt:=V.btn(prefix+Tecniche.skill_name(k),scegli.bind(k),selected==k,"skills/"+k,18)
			if costo!=0 and selected!=k: bt.modulate=Color("a7a0bb")
			elif k in b.slots or k==b.finale: bt.add_theme_color_override("font_color",Color("88f9d1"))
			ramo.add_child(bt)
	var det:=UI.vbox([UI.label(Tecniche.skill_name(selected)+"   ·   "+("Finale" if selected in d.ults else "Tecnica"),24,accent,true),UI.label(V.descr(selected),20,UI.TXT,false,true)],6)
	col.add_child(UI.panel(UI.hbox([UI.img("skills/"+selected,84),UI.grow(det)]),"tip",14))
	var r:=UI.hbox([],8)
	col.add_child(r)
	var cost:=V.prezzo(disc,b,selected)
	if cost<0: r.add_child(UI.grow(UI.label("Sblocca prima il nodo precedente dello stesso ramo.",21,UI.GOLD)))
	elif cost>0: r.add_child(V.btn("Sblocca per %d frammenti"%cost,compra,true))
	elif selected in d.ults:
		r.add_child(V.btn("Finale equipaggiata" if selected==b.finale else "Usa come finale",equip.bind(3),true))
	else:
		for i in 3:
			var k:String=b.slots[i]
			r.add_child(V.btn("%d   %s"%[i+1,Tecniche.skill_name(k) if k!="" else "Slot libero"],equip.bind(i),k==selected,"skills/"+k if k!="" else "",17))
	if selected in b.slots and b.slots.count("")<2:
		r.add_child(V.btn("Rimuovi",rimuovi,false,"s_x",17))
	col.add_child(UI.hbox([V.btn("Prova in Armeria",Game.start_armory.bind(disc),false,"s_hammer"),V.btn("Scendi nelle Catacombe",V.parti.bind(disc),true,"s_sword",22)]))
	if Game.menu_ and Game.menu_.has_method("preview_discipline"):
		Game.menu_.call("preview_discipline",disc,mago_elem)

func cambia(id:String) -> void:
	disc=id
	b=V.build_for(id)
	selected=b.slots[0]
	memoria()
func elemento(i:int) -> void:
	b.aura=i
	memoria()
func scegli(k:String) -> void:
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
	memoria()
func equip(i:int) -> void:
	if V.prezzo(disc,b,selected)!=0: return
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
	var old:=body.find_child("Rami",true,false) as ScrollContainer
	if old: scorrimento=old.scroll_vertical
	UI.clear(body)
	build()
	focus_first.call_deferred()
