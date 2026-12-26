extends RefCounted
## Ambienti: ogni stanza ne pesca uno diverso. Decide muri, luce, forma, ostacoli e abitanti. Usa solo modelli gia' presenti nel gioco.
## st = serie di muri e pavimento; dim = lati minimo e massimo; gente = quanto pesa ogni nemico (arcieri e cavalieri hanno un tetto).
const TUTTI := {
	"ossario": {"trap": "spikes", "nomi": ["Ossario Basso", "Loculi Sommersi", "Fossa Comune"], "st": "cata", "luce": "ffa050", "forme": ["rect", "cut", "notch"], "dim": [8, 9, 10, 12],
		"ost": "tombe", "cose": ["bones", "urn", "sarcophagus", "bones"], "sparsi": "bones", "gente": {"skeleton": 8, "archer": 1}, "pav": [6.4, 0.4, 0.75, 1.0, Color(1.5, 1.0, 0.72)]},
	"cappella": {"trap": "void", "nomi": ["Cappella Muta", "Navata Spezzata", "Coro dei Giurati"], "st": "sanc", "luce": "b884ff", "forme": ["rect", "bays"], "dim": [7, 8, 13, 15],
		"ost": "colonne", "cose": ["candles", "statue", "candles"], "sparsi": "candles", "gente": {"skeleton": 4, "archer": 3, "corrupted": 2}, "pav": [6.4, 0.3, 0.2, 1.1, Color(1.05, 0.9, 1.25)]},
	"prigione": {"trap": "spikes", "nomi": ["Celle degli Infami", "Sala dei Supplizi", "Gabbie Vuote"], "st": "pris", "luce": "ff6a38", "forme": ["ell", "notch", "rect"], "dim": [9, 10, 10, 12],
		"ost": "celle", "cose": ["rack", "barrel", "chains", "cage"], "sparsi": "rubble", "gente": {"hound": 5, "skeleton": 3, "corrupted": 1}, "pav": [5.2, 0.5, 0.6, 0.9, Color(1.5, 0.95, 0.8)]},
	"cristalli": {"trap": "void", "nomi": ["Grotta di Cristallo", "Vena Viola", "Camera dei Riflessi"], "st": "sanc", "luce": "58b8ff", "forme": ["oval", "diagonale"], "dim": [10, 10, 12, 12],
		"ost": "cristalli", "cose": ["crystals", "rubble", "crystals"], "sparsi": "crystals", "gente": {"spider": 7, "archer": 1, "corrupted": 1}, "pav": [8.0, 0.7, 0.2, 0.8, Color(0.8, 1.05, 1.4)]},
	"fungaia": {"trap": "spikes", "nomi": ["Fungaia Nera", "Pozzi Marci", "Radici Affogate"], "st": "pris", "luce": "58f0b0", "forme": ["pozzi"], "dim": [11, 11, 13, 13],
		"ost": "funghi", "cose": ["mushrooms", "roots", "mushrooms"], "sparsi": "mushrooms", "gente": {"spider": 6, "hound": 3}, "pav": [7.4, 0.75, 0.9, 0.8, Color(0.75, 1.25, 0.95)]},
	"deposito": {"trap": "fire", "nomi": ["Deposito dei Fabbri", "Fucina Spenta", "Magazzino Murato"], "st": "cata", "luce": "ff5030", "forme": ["doppia", "cross"], "dim": [8, 9, 13, 14],
		"ost": "casse", "cose": ["crate", "barrel", "crate"], "sparsi": "rubble", "gente": {"skeleton": 5, "knight": 2, "hound": 1}, "pav": [4.6, 0.2, 0.9, 0.9, Color(1.7, 0.85, 0.62)]},
	"cimitero": {"trap": "spikes", "nomi": ["Cimitero Interno", "Cripta dei Giurati", "Giardino di Lapidi"], "st": "cata", "luce": "8cd0ff", "forme": ["oval", "cross", "cut"], "dim": [11, 11, 13, 13],
		"ost": "lapidi", "cose": ["tomb", "roots", "statue"], "sparsi": "roots", "gente": {"skeleton": 5, "corrupted": 3, "archer": 1}, "pav": [9.0, 0.55, 0.9, 1.0, Color(0.95, 1.0, 1.1)]},
	"tempio": {"trap": "fire", "nomi": ["Tempio Cavo", "Cerchio dei Santi", "Sala dei Ceri"], "st": "sanc", "luce": "ffd070", "forme": ["cut", "oval"], "dim": [9, 9, 11, 11],
		"ost": "statue", "cose": ["candles", "altar", "urn"], "sparsi": "candles", "gente": {"knight": 2, "archer": 2, "skeleton": 5}, "pav": [6.4, 0.3, 0.2, 1.2, Color(1.5, 1.2, 0.8)]}}
const CASA := {"st": "cata", "luce": "ffa050", "pav": [6.4, 0.4, 0.75, 1.0, Color.WHITE]}
const TETTO := {"archer": 4, "knight": 2, "corrupted": 4, "hound": 7}
const FOLLA := {"skeleton": "scheletri", "archer": "arcieri", "spider": "ragni", "hound": "segugi", "corrupted": "assassini corrotti", "knight": "cavalieri", "golem": "golem"}
## Aria della discesa: cambia luce, nebbia e abisso di tutto il dungeon a ogni partita.
const ARIE := [
	{"sole": Color(0.46, 0.72, 0.92), "nebbia": Color(), "abisso": Color(0.5, 0.1, 0.86)},
	{"sole": Color(0.52, 0.78, 0.76), "nebbia": Color(0.05, 0.14, 0.09), "abisso": Color(0.06, 0.55, 0.3)},
	{"sole": Color(0.8, 0.68, 0.72), "nebbia": Color(0.16, 0.05, 0.05), "abisso": Color(0.8, 0.14, 0.06)},
	{"sole": Color(0.52, 0.68, 0.96), "nebbia": Color(0.05, 0.09, 0.18), "abisso": Color(0.05, 0.4, 0.75)}]
