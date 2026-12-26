extends RefCounted
## La chiave della forma resta stabile per la forgia; ogni arma ha un repertorio, bersagli, tempi e icone propri.
const STILI := {
	"lame": {"n": "Lame dell'Ordine", "i": "skills/bladedance", "c": "b48cff", "r": "Due pugnali. Combo rapida da vicino, scatti e colpi alle spalle."},
	"arco": {"n": "Arco del Silenzio", "i": "vivo/arco_base", "c": "ffd36a", "r": "Arma a distanza: mira, scegli le linee di tiro e tendi trappole. Ogni terzo tiro trapassa i nemici."},
	"magia": {"n": "Rito dell'Ombra", "i": "vivo/magia_base", "c": "65e6ed", "r": "Cadenza di due sfere rapide e una sfera potente ad area. Evoca meteore e controlla gruppi da lontano."}}
const FORME := {
	"arco": {
		"scatto": {"n": "Freccia del Condannato", "d": "Carica una singola freccia molto potente che perfora tutti i nemici lungo la linea.", "i": "vivo/arco_perfora", "c": "ffd36a", "aim": "dir", "rng": 17.0, "rad": 0.62, "cd": 4.0, "k": 3.5},
		"pugnali": {"n": "Trappola del Cacciatore", "d": "Piazza una trappola a distanza. Quando un nemico si avvicina scatta una raffica radiale.", "i": "vivo/arco_trappola", "c": "eac78a", "aim": "ground", "rng": 8.0, "rad": 2.4, "cd": 6.0, "k": 1.65},
		"esplosione": {"n": "Pioggia Funebre", "d": "Segna una zona: tre gruppi di frecce cadono in successione. Funziona bene contro gruppi lontani.", "i": "vivo/arco_pioggia", "c": "ffcf83", "aim": "ground", "rng": 12.0, "rad": 3.2, "cd": 5.0, "k": 2.4},
		"danza": {"n": "Tiro del Cecchino", "d": "Colpisci un solo bersaglio a distanza e marchialo: subisce piu' danni per 5 secondi; se muore, ferisce i nemici vicini.", "i": "vivo/arco_marca", "c": "ebbe80", "aim": "dir", "rng": 15.0, "rad": 0.55, "cd": 5.6, "k": 2.5}},
	"magia": {
		"scatto": {"n": "Sfera del Vuoto", "d": "Lancia una grande sfera energetica che esplode al contatto o alla fine del suo viaggio.", "i": "vivo/magia_sfera", "c": "62d8ff", "aim": "dir", "rng": 12.0, "rad": 2.9, "cd": 4.5, "k": 2.5},
		"pugnali": {"n": "Satelliti Astrali", "d": "Tre sfere orbitano attorno a te e colpiscono i nemici che ti si avvicinano.", "i": "vivo/magia_orbite", "c": "9eacff", "aim": "self", "rng": 3.3, "rad": 0.85, "cd": 6.0, "k": 1.05},
		"esplosione": {"n": "Meteora dell'Abisso", "d": "Una meteora magica cade dal cielo nel punto scelto ed esplode.", "i": "vivo/magia_meteora", "c": "83e5ff", "aim": "ground", "rng": 10.0, "rad": 3.5, "cd": 6.0, "k": 3.3},
		"danza": {"n": "Fulcro dell'Eclissi", "d": "Evoca un globo oscuro che attira i nemici vicini, pulsa e infine collassa.", "i": "vivo/magia_fulcro", "c": "b69aff", "aim": "ground", "rng": 8.5, "rad": 3.4, "cd": 6.5, "k": 1.15}}}
static func forma(stile: String, id: String, base: Dictionary) -> Dictionary:
	return base.merged(FORME.get(stile, {}).get(id, {}), true)
