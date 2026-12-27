extends Screen
## Menu Pausa durante la spedizione o l'Armeria.
const Stati = preload("res://scripts/combat/stati.gd")
const V=preload("res://scripts/combat/vie.gd")
var pagina := -1

func _init() -> void:
	modal = true
	width = 560

func _ready() -> void:
	if args.get("guida",false):
		pagina=5
		width=1220
	super()

func build() -> void:
	if pagina==5:
		_guida()
		return
	if pagina >= 0:
		_dettagli()
		return
	var is_living := Game.run is LivingRun
	body.add_child(UI.label("PAUSA", 44, UI.GOLD, true))
	body.add_child(UI.button("Riprendi", close, 380, 24, "s_arrow"))
	if Game.run and Game.run.player is Duellante:
		body.add_child(UI.button("Bonus e malus", mostra.bind(0),380,23,"s_scroll"))
	if is_living:
		body.add_child(UI.button("Guida alla spedizione",mostra.bind(5),380,22,"s_eye"))
		body.add_child(UI.button("Forgia & Build", func(): close(); (Game.run as LivingRun).apri_forgia(), 380, 22, "s_hammer"))
		body.add_child(UI.button("Mappa Completa", func(): close(); Game.open("map"), 380, 22, "s_map"))
	body.add_child(UI.button("Impostazioni", func(): Game.open("settings"), 380, 22, "s_gear"))
	if is_living:
		body.add_child(UI.button("Salva e Torna al Rifugio", func(): close(); Game.to_menu(), 380, 22, "s_scroll"))
		body.add_child(UI.button("Abbandona Spedizione", func(): close(); Game.abandon(), 380, 20, "s_x"))
	else:
		body.add_child(UI.button("Torna al Rifugio", func(): close(); Game.to_menu(), 380, 22, "s_arrow"))
	for c in body.get_children():
		c.size_flags_horizontal = SIZE_SHRINK_CENTER

func _guida() -> void:
	var r:=Game.run as LivingRun
	var livello:=r.livello_allerta()
	var prossima:="Soglia massima" if livello==3 else "Prossima soglia a %d"%r.ALLERTA[livello][0]
	body.add_child(UI.label("Il risveglio del Custode",39,UI.GOLD,true))
	body.add_child(UI.label("Esplora le stanze e decidi il destino di tre Sigilli per aprire il Trono. Assorbirne uno apre anche la Camera Segreta.",24,UI.TXT,false,true))
	body.add_child(UI.label("Allerta   %d / 100     ·     %s"%[int(r.allerta),prossima],27,Color("ffbb84"),true))
	body.add_child(UI.label("Il rumore attira il Custode. Liberare una stanza di combattimento fa salire l’Allerta di 4 o 7 punti. Per ogni Sigillo scegli quanto rischiare.",22,UI.TXT,false,true))
	var scelte:=UI.hbox([],14)
	for t in ["Lascia   +10","Spezza   +20","Assorbi   +30"]:
		var l:=UI.label(t,23,UI.GOLD)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		scelte.add_child(UI.grow(UI.panel(l,"tip",12)))
	body.add_child(scelte)
	for i in 3:
		var col:=Color("ff906c") if livello>i else UI.TXT
		var titolo:=str(r.ALLERTA[i][0])+("   Attiva" if livello>i else "")
		var soglia:=UI.label(titolo,22,col)
		soglia.custom_minimum_size.x=152
		var dettaglio:String=["Si attivano le trappole dormienti.","Un cacciatore élite entra nelle stanze normali, di difesa, con altari o trappole ancora da esplorare.","I nuovi nemici infliggono il 20% di danni in più. Due guardie si aggiungono al Trono."][i]
		body.add_child(UI.hbox([soglia,UI.grow(UI.label(dettaglio,22,col,false,true))]))
	body.add_child(UI.label("Il Mercante toglie 15 punti per 75 frammenti una volta per discesa. La preghiera al Santuario ne toglie 10. I frammenti della discesa sono separati da quelli permanenti del Rifugio.",21,Color("bde7df"),false,true))
	body.add_child(UI.button("Inizia   ·   Guida disponibile in Pausa" if args.get("guida",false) else "Torna alla pausa",close,380,23,"s_arrow"))

func close() -> void:
	if args.get("guida",false):
		Profile.d.guida_vael=true
		if "--test-suite" not in OS.get_cmdline_user_args(): Profile.save_game()
		super()
	elif pagina >= 0:
		mostra(-1)
	else:
		super()

func refresh() -> void:
	UI.clear(body)
	body.custom_minimum_size.x = minf(1280.0 if pagina >= 0 else width,get_viewport_rect().size.x-150)
	build()

func mostra(i: int) -> void:
	pagina = i
	refresh()
	focus_first.call_deferred()

func _dettagli() -> void:
	var p: Duellante = Game.run.player
	var tabs_ := UI.hbox([])
	tabs_.add_child(UI.button("Pausa",close,160,20,"s_arrow"))
	var titoli := ["Eroe","Nemici","Armi","Tecniche","Legenda"]
	for i in titoli.size():
		var b := UI.button(titoli[i],mostra.bind(i),0,22)
		if i == pagina:
			b.add_theme_color_override("font_color",Stati.ICONE.PLUS)
			b.toggle_mode = true
			b.button_pressed = true
		tabs_.add_child(UI.grow(b))
	body.add_child(tabs_)
	var lista := UI.vbox([],12)
	var scroll := UI.scroll(lista)
	scroll.custom_minimum_size.y = clampf(get_viewport_rect().size.y-280,230,610)
	body.add_child(scroll)
	var r := p.profilo_arma()
	if pagina == 0:
		_titolo(lista,"Effetti attivi   ·   %s" % r.nome)
		lista.add_child(UI.label("Critico %.1f%%   ·   Danno critico ×%.2f   ·   Elusione innata %.1f%%   ·   Difesa %d"%[100*p.s.crit,1+p.s.critd,100*p.s.eva,p.s.def],21,UI.TXT,false,true))
		lista.add_child(UI.label("Schivata perfetta   ·   "+V.DODGE[p.stile][2],21,UI.GOLD,false,true))
		if p.stile=="mago": lista.add_child(UI.label(V.sintesi(Profile.d.load),21,Stati.ICONE.PLUS))
		var attivi := Stati.elenco(p)
		if attivi.is_empty():
			lista.add_child(UI.label("Nessun effetto temporaneo attivo.",22))
		for a in attivi:
			_riga(lista,a)
		lista.add_child(UI.sep())
		_titolo(lista,"Effetto dell’arma   ·   "+("Pronto" if p.cd_arma <= 0 else "Ricarica %.1f s" % p.cd_arma))
		_profilo(lista,r)
		lista.add_child(UI.label("Si attiva sui colpi base a segno. Un solo tentativo ogni 0,25 s. La ricarica parte all’attivazione.",20,UI.TXT,false,true))
		if p.cd_malus > 0:
			lista.add_child(UI.label("Debolezza non può riattivarsi per %.1f s." % p.cd_malus,21,UI.GOLD))
	elif pagina == 1:
		_titolo(lista,"Avversari vicini")
		var vicini := []
		for e in Game.run.enemies:
			if e.dead or not e.rig.visible or not e.visible or e.state == Enemy.S.SPAWN:
				continue
			var dist := p.global_position.distance_to(e.global_position)
			if dist > 18 or Game.run.cam.is_position_behind(e.global_position):
				continue
			var stati := Stati.elenco(e)
			if not stati.is_empty() or e.guardia() or e.id in Enemy.RUOLI:
				vicini.append({"dist":dist,"mob":e,"effetti":stati})
		vicini.sort_custom(func(a,b): return a.dist < b.dist)
		for v in vicini:
			var e: Enemy = v.mob
			var tag := "   ·   Bersaglio" if e == p.target else ""
			lista.add_child(UI.label("%s   ·   %.1f m   ·   %d%% vita%s" % [DB.tx(e.D.n), v.dist, ceili(100*e.hp/e.max_hp),tag],22,UI.GOLD))
			if e.guardia(): lista.add_child(UI.label("Equilibrio   %d / 100"%ceili(e.equilibrio),20,UI.GOLD))
			if e.id in Enemy.RUOLI: lista.add_child(UI.label(Enemy.RUOLI[e.id],20,UI.TXT,false,true))
			if e.affisso!="": lista.add_child(UI.label(e.affisso+"   ·   "+Enemy.AFFISSI[e.affisso],20,Stati.ICONE.MINUS,false,true))
			for a in v.effetti:
				_riga(lista,a)
		if vicini.is_empty():
			lista.add_child(UI.label("Nessun nemico con effetti attivi entro 18 m.",22))
		lista.add_child(UI.sep())
		var m := Stati.MALEDIZIONE
		var ira := Stati.IRA
		_titolo(lista,"Cosa possono farti i nemici comuni e le élite")
		_riga(lista,Stati.voce("ira",ira,true),"Sotto il %d%% di vita per %.0f s" % [ira.soglia*100,ira.dur])
		_riga(lista,Stati.voce("debilita",m,false),"%d%% se ti feriscono · %.0f s · ricarica condivisa %.0f s" % [m.prob,m.dur,m.cd])
	elif pagina==3:
		_titolo(lista,"La tua configurazione")
		if p.stile=="mago": lista.add_child(UI.label(V.ELEMENTI,20,UI.TXT,false,true))
		var ordine:Array=Profile.d.load.duplicate()+[Profile.d.ult]
		var d:=LivingDB.discipline(p.stile)
		for k in d.skills+d.ults:
			if not k in ordine: ordine.append(k)
		for k in ordine:
			if not V.SK.has(k): continue
			var titolo:String=p.Tecniche.skill_name(k)
			if k in Profile.d.load or k==Profile.d.ult: titolo+="   ·   Equipaggiata"
			var cd:=maxf(0,p.via.ready_at.get(k,0.0)-p.via.clock)
			if cd>0: titolo+="   ·   Effetto tra %.1f s"%cd
			var testo:=UI.vbox([UI.label(titolo,23,UI.GOLD),UI.label(V.descr(k),20,UI.TXT,false,true)])
			lista.add_child(UI.panel(UI.hbox([UI.img("skills/"+k,62),UI.grow(testo)]),"tip",14))
	elif pagina==4:
		_titolo(lista,"Come leggere lo scontro")
		lista.add_child(UI.label("La barra dorata misura l’Equilibrio. Critici, colpi pesanti, attacchi alle spalle e schivate perfette la consumano. A zero, il nemico subisce +35% danni diretti e non può eludere per 2–3 s. La barra grigia indica il recupero.\nMISS indica un colpo eluso. Le finali e i colpi alle spalle non falliscono per elusione. I bonus personali si tirano una volta per lancio, i malus una volta per bersaglio. La barra sotto ciascun simbolo indica la durata.",21,UI.TXT,false,true))
		for k in Stati.INFO:
			var bene:bool=k in Stati.POS or k in ["passo","taglio","mietitore","ritmo","egida","scudo","corazza","veil","blink","venom","faceless","focus","perfect","dominion","rush","vigor","haste","luck","fury","ward","kat_spirit","fal_rage","parry","acciaio","tossina","vampa","eco","istinto","luna","ardore","doppio","duplica"]
			var ico:=TextureRect.new()
			ico.texture=Stati.icona(k,bene)
			ico.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.custom_minimum_size=Vector2(45,45)
			var txt:=str(Stati.INFO[k][1]).replace("@","X%")
			lista.add_child(UI.hbox([ico,UI.grow(UI.label(Stati.nome(k)+"   ·   "+txt,20,Stati.ICONE.PLUS if bene else Stati.ICONE.MINUS,false,true))]))
		_titolo(lista,"Affissi delle élite")
		for k in Enemy.AFFISSI: lista.add_child(UI.label(k+"   ·   "+Enemy.AFFISSI[k],21,UI.TXT,false,true))
	else:
		_titolo(lista,"Effetti degli attacchi base")
		lista.add_child(UI.label("Il bonus va a te, il malus al nemico colpito. Dei rallentamenti vale solo il più forte. I danni periodici indicati precedono le resistenze.",20,UI.TXT,false,true))
		for a in Stati.ARMI.values():
			_titolo(lista,a.nome+("   ·   Equipaggiata" if a == r else ""))
			_profilo(lista,a)
	body.add_child(UI.hbox([UI.grow(UI.label("+  Bonus     −  Malus     ·     Tempo fermo",20,UI.TXT)),UI.button("Riprendi",Game.back,240,21,"s_arrow")]))

func _titolo(lista: Control, titolo: String) -> void:
	lista.add_child(UI.label(titolo,25,UI.GOLD,false,true))

func _profilo(lista: Control, r: Dictionary) -> void:
	lista.add_child(UI.label("%d%% di probabilità   ·   durata %.0f s   ·   ricarica %.0f s" % [r.prob,r.dur,r.cd],21,UI.TXT,false,true))
	_riga(lista,Stati.voce(r.bonus,{"v":r.b},true),"Su di te")
	_riga(lista,Stati.voce(r.malus,{"v":r.m},false),"Sul bersaglio")

func _riga(lista: Control, a: Dictionary, fonte := "") -> void:
	var ico := TextureRect.new()
	ico.texture = Stati.icona(a.id,a.bene)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.custom_minimum_size = Vector2(56,56)
	var s: Dictionary = a.dati
	var col := Stati.ICONE.PLUS if a.bene else Stati.ICONE.MINUS
	var titolo := Stati.nome(a.id)
	if s.get("stacks",1) > 1:
		titolo += " ×%d" % s.stacks
	var origine := str(s.get("fonte",fonte))
	if origine != "":
		titolo += "   ·   "+origine
	var testi := UI.vbox([UI.label(titolo,21,col,false,true),UI.label(Stati.testo(a.id,s),21,UI.TXT,false,true)],2)
	var row := UI.hbox([ico,UI.grow(testi)],16)
	if s.has("t"):
		row.add_child(UI.label("%.1f s" % (ceilf(s.t*10.0)/10.0),24,col))
	lista.add_child(row)
