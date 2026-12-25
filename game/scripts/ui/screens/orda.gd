extends Screen
## Risultati della prova di carico: una schermata sola, da fotografare e mandare.
func _init() -> void:
	can_back = false
	strip = false
func _head() -> void:
	UI.clear(head)
	head.add_child(UI.grow(UI.label("RISULTATI DELLA PROVA", 44, UI.GOLD, true)))
func build() -> void:
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 16)
	for h in ["Nemici", "FPS medi", "FPS nei momenti\npeggiori (1%)", "Fotogramma\npiù lento", "Fotogrammi sopra\ni 30 FPS", "Grafica /\nlogica nemici"]:
		g.add_child(UI.grow(UI.label(h, 21, UI.DIM)))
	for r in args.ris:
		var c: Color = UI.GRN if r.fps >= 50 and r.low >= 28 else (UI.GOLD if r.fps >= 30 else UI.RED)
		g.add_child(UI.label(str(int(r.n)), 34, UI.TXT, true))
		g.add_child(UI.label("%d" % roundi(r.fps), 40, c, true))
		g.add_child(UI.label("%d" % roundi(r.low), 34, c, true))
		g.add_child(UI.label("%d ms" % roundi(r.peggio), 26))
		g.add_child(UI.label("%d%%" % roundi(r.fluidi), 26))
		g.add_child(UI.label("%.1f / %.1f ms" % [r.gpu, r.cpu], 26))
	body.add_child(UI.panel(g, "panel_flat", 28))
	var q: String = ["bassa", "media", "alta", "massima"][clampi(int(Settings.v.quality), 0, 3)]
	var S := get_window().size
	body.add_child(UI.label("%s  ·  %s  ·  schermo %d×%d a %d Hz" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(), S.x, S.y, roundi(maxf(DisplayServer.screen_get_refresh_rate(), 0))], 21))
	body.add_child(UI.label("Qualità %s  ·  risoluzione 3D %d%%  ·  limite %s FPS  ·  v%s" % [q, roundi(Settings.v.scale * 100), str(int(Settings.v.fps)) if int(Settings.v.fps) else "nessuno", ProjectSettings.get_setting("application/config/version")], 21))
	body.add_child(UI.label("Fai uno screenshot di questa pagina e mandamelo.", 24, UI.GOLD))
	body.add_child(UI.grow(Control.new(), true, true))
	body.add_child(UI.hbox([UI.grow(UI.button("Menu", Game.to_menu, 0, 26)), UI.grow(UI.button("Ripeti la prova", Orda.avvia, 0, 26))], 16))
func refresh() -> void:
	pass
