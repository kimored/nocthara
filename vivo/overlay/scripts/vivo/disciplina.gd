extends RefCounted
## Una disciplina per discesa; mantiene lo stesso protagonista, gli stessi comandi e la stessa forgia.
const STILI := {
	"lame": {"n": "Lame dell'Ordine", "i": "skills/bladedance", "c": "b48cff", "r": "Due pugnali. Combo rapida da vicino, scatti e colpi alle spalle."},
	"arco": {"n": "Arco del Silenzio", "i": "skills/knives", "c": "ffd36a", "r": "Frecce a distanza. Ogni terzo tiro trapassa i nemici. Mantieni lo spazio fra te e loro."},
	"magia": {"n": "Rito dell'Ombra", "i": "skills/dominion", "c": "65e6ed", "r": "Bastone e sigilli a terra. Colpi lenti ad area: raduna i nemici prima di evocare il sigillo."}}
const FORME := {
	"arco": {
		"scatto": {"n": "Passo del Cacciatore", "d": "Scatti al sicuro nella direzione scelta e lasci una raffica dietro di te."},
		"pugnali": {"n": "Ventaglio di Frecce", "d": "Cinque frecce perforanti in un ventaglio ampio."},
		"esplosione": {"n": "Pioggia Funebre", "d": "Segni una zona: tre raffiche di frecce cadono in successione."},
		"danza": {"n": "Corona di Frecce", "d": "Scagli otto frecce perforanti in tutte le direzioni."}},
	"magia": {
		"scatto": {"n": "Varco Spettrale", "d": "Attraversi i nemici senza subire danni e apri un varco alle spalle."},
		"pugnali": {"n": "Dardi del Vuoto", "d": "Tre sfere magiche lente e larghe, attraversano più nemici."},
		"esplosione": {"n": "Sigillo della Rovina", "d": "Evoca un glifo a terra che esplode dopo un breve ritardo e respinge i nemici."},
		"danza": {"n": "Campo dell'Eclissi", "d": "Evoca un campo fermo che pulsa cinque volte: puoi andare via mentre colpisce."}}}
static func forma(stile: String, id: String, base: Dictionary) -> Dictionary:
	return base.merged(FORME.get(stile, {}).get(id, {}), true)
