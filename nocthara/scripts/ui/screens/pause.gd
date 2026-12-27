extends Screen
## Menu Pausa durante la spedizione o l'Armeria.
const Stati = preload("res://scripts/combat/stati.gd")
var pagina := -1

func _init() -> void:
	modal = true
	width = 560

func build() -> void:
	if pagina >= 0:
		_dettagli()
		return
	var is_living := Game.run is LivingRun
	body.add_child(UI.label("PAUSA", 44, UI.GOLD, true))
	body.add_child(UI.button("Riprendi", close, 380, 24, "s_arrow"))
	if Game.run and Game.run.player is Duellante:
		body.add_child(UI.button("Bonus e malus", mostra.bind(0),380,23,"s_scroll"))
	if is_living:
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

func close() -> void:
	if pagina >= 0:
		mostra(-1)
	else:
		super()

func refresh() -> void:
	UI.clear(body)
	body.custom_minimum_size.x = minf(1050.0 if pagina >= 0 else width,get_viewport_rect().size.x-150)
	build()

func mostra(i: int) -> void:
	pagina = i
	refresh()
	focus_first.call_deferred()

func _dettagli() -> void:
	var p: Duellante = Game.run.player
	var tabs_ := UI.hbox([])
	tabs_.add_child(UI.button("Pausa",close,160,20,"s_arrow"))
	var titoli := ["Personaggio","Nemici","Armi"]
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
		_titolo(lista,"Nemici con effetti attivi")
		var vicini := []
		for e in Game.run.enemies:
			if e.dead or not e.rig.visible or not e.visible or e.state == Enemy.S.SPAWN:
				continue
			var dist := p.global_position.distance_to(e.global_position)
			if dist > 18 or Game.run.cam.is_position_behind(e.global_position):
				continue
			var stati := Stati.elenco(e)
			if not stati.is_empty():
				vicini.append({"dist":dist,"mob":e,"effetti":stati})
		vicini.sort_custom(func(a,b): return a.dist < b.dist)
		for v in vicini:
			var e: Enemy = v.mob
			var tag := "   ·   Bersaglio" if e == p.target else ""
			lista.add_child(UI.label("%s   ·   %.1f m   ·   %d%% vita%s" % [DB.tx(e.D.n), v.dist, ceili(100*e.hp/e.max_hp),tag],22,UI.GOLD))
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
