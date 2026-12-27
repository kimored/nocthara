extends RefCounted
## Bilanciamento condiviso tra simulazione e scheda in pausa.
## Probabilità in centesimi, valori in frazioni, tempi in secondi di gioco.
const ARMI := {
	"pugnali": {"nome":"Pugnali", "prob":30, "cd":7.0, "dur":3.0, "bonus":"passo", "b":0.18, "malus":"ferita", "m":0.28},
	"katana": {"nome":"Katana", "prob":35, "cd":8.0, "dur":4.0, "bonus":"taglio", "b":0.20, "malus":"breccia", "m":0.15},
	"falce": {"nome":"Falce", "prob":40, "cd":9.0, "dur":4.0, "bonus":"mietitore", "b":0.25, "malus":"fiacco", "m":0.20},
	"shuriken": {"nome":"Shuriken", "prob":25, "cd":7.0, "dur":3.0, "bonus":"ritmo", "b":0.35, "malus":"rete", "m":0.30},
	"fuoco": {"nome":"Mago · Fuoco", "prob":30, "cd":8.0, "dur":4.0, "bonus":"egida", "b":0.20, "malus":"braci", "m":0.32},
	"ghiaccio": {"nome":"Mago · Ghiaccio", "prob":30, "cd":8.0, "dur":4.0, "bonus":"egida", "b":0.20, "malus":"gelo", "m":0.40},
	"fulmine": {"nome":"Mago · Fulmine", "prob":30, "cd":8.0, "dur":4.0, "bonus":"egida", "b":0.20, "malus":"scossa", "m":0.18},
}
const MALEDIZIONE := {"prob":35, "dur":3.0, "cd":8.0, "v":0.15}
const IRA := {"soglia":0.50, "dur":3.0, "v":0.15}
const ICONE := preload("res://scripts/ui/icone_stato.gd")
# Nome, effetto, glifo. @ viene sostituito dal valore reale.
const POS := ["ira","scorta","vendetta","rabbia","comando","tregua"]
const INFO := {
	"varco":["Varco","Critici subiti +@","break"],
	"sigillo":["Sigillo","Prossimo Iaido +35%","blade"],
	"acciaio":["Acciaio","Attacchi base +@","blade"],
	"tossina":["Tossina","Danni da veleno +25%","skull"],
	"conduttore":["Conduttore","Danni elettrici subiti +@","bolt"],
	"fragile":["Fragilità","Prossimo colpo di fuoco o fulmine +30%","ice"],
	"cenere":["Cenere","Danni da fuoco subiti +25%","fire"],
	"vampa":["Furia rischiosa","Danni inflitti +30%","rage"],
	"rischio":["Rischio","Danni diretti subiti +12%","break"],
	"preda":["Preda","Danni dei colpi base subiti +@","eye"],
	"eco":["Eco di lame","Colpi base +40%","blade"],
	"rotto":["Guardia rotta","Danni diretti subiti +35%. Elusione azzerata.","break"],
	"fessura":["Fessura","Resiste al blocco. Danni diretti subiti +8%.","break"],
	"istinto":["Istinto","Critico +15 punti, moltiplicatore +0,30","eye"],
	"luna":["Lama lunare","Prossimo colpo base ignora il 40% della difesa","blade"],
	"ardore":["Ardore","Danni +20%","rage"],
	"doppio":["Lame gemelle","Due lame extra alla prossima raffica","stars"],
	"duplica":["Eco arcana","Primo impatto magico +50%","bolt"],
	"tela":["Tela","Elusione innata annullata","web"],
	"nebbia":["Vista offuscata","Probabilità di MISS base +10 punti","eye"],
	"terrore":["Terrore","Critico −12 punti","skull"],
	"ritardo":["Ritardo","Ricariche allungate di 0,6 s una volta","cycle"],
	"silenzio":["Silenzio","Tecniche bloccate. Puoi scattare.","skull"],
	"tregua":["Tregua","Immunità al silenzio","shield"],
	"vendetta":["Vendetta","Danni +25%","rage"],
	"rabbia":["Furia","Movimento e danni +25%","rage"],
	"comando":["Comando","Danni +15%","crown"],
	"scorta":["Scorta","Danni diretti subiti −20%","shield"],
	"passo":["Passo d'ombra","Movimento +@","wing"],
	"ferita":["Ferita profonda","@ dell'attacco al secondo","blood"],
	"taglio":["Filo lunare","Danni base +@","blade"],
	"breccia":["Breccia","Danni diretti subiti +@","break"],
	"mietitore":["Mietitura","Danni +@","scythe"],
	"fiacco":["Sfinimento","Danni inflitti −@","down"],
	"ritmo":["Ritmo serrato","Ricarica abilità più rapida di @ del ritmo base","cycle"],
	"rete":["Rete","Movimento −@","web"],
	"egida":["Egida arcana","Danni diretti subiti −@","shield"],
	"braci":["Braci","@ dell'attacco al secondo","fire"],
	"gelo":["Gelo","Movimento −@","ice"],
	"scossa":["Scossa","Danni diretti subiti +@","bolt"],
	"debilita":["Debolezza","Danni inflitti −@","down"],
	"ira":["Ultima ira","Danni inflitti +@","rage"],
	"slow":["Lentezza","Movimento −@","snare"],
	"stun":["Stordimento","Azioni bloccate","stars"],
	"poison":["Veleno","Danni periodici","skull"],
	"bleed":["Sanguinamento","Danni periodici","blood"],
	"burn":["Ustione","Danni periodici","fire"],
	"mark":["Marchio","Danni dei colpi subiti +30%","eye"],
	"exposed":["Esposto","Danni diretti subiti +20%","break"],
	"scudo":["Scudo","Assorbe l'80% di ogni colpo finché regge","shield"],
	"corazza":["Corazza","Danni subiti −@","shield"],
	"aperto":["Corazza aperta","Protezione sospesa","break"],
	"veil":["Velo oscuro","Nascosto. Il prossimo colpo è critico","eye"],
	"blink":["Sparizione","Nascosto ai nemici","eye"],
	"venom":["Lame avvelenate","I colpi applicano veleno","skull"],
	"faceless":["Senza volto","Prossimo colpo critico","blade"],
	"focus":["Schivata perfetta","Schivata riuscita","stars"],
	"perfect":["Risposta perfetta","Danni +50%","blade"],
	"dominion":["Dominio","Danni +40%, velocità attacco +30%","crown"],
	"rush":["Impeto","Velocità attacco +20%","wing"],
	"vigor":["Vigore","Recupero energia raddoppiato","bolt"],
	"haste":["Rapidità","Movimento +18%","wing"],
	"luck":["Fortuna","Bottino +35%","stars"],
	"fury":["Furia","Danni +30%","rage"],
	"ward":["Protezione","Danni diretti subiti −30%","shield"],
	"kat_spirit":["Spirito della lama","Danni +25%","blade"],
	"fal_rage":["Furia berserker","Danni +40%","scythe"],
	"parry":["Contrattacco","Parata pronta contro attacchi frontali","shield"],
}
static func nome(k: String) -> String:
	return INFO[k][0] if INFO.has(k) else k.capitalize()

static func testo(k: String, s: Dictionary) -> String:
	var d: String = INFO[k][1] if INFO.has(k) else "Effetto temporaneo"
	d = d.replace("@", "%d%%" % roundi(float(s.get("v",0.0))*100))
	if s.has("dps"):
		d += " · %.1f danni base/s" % (float(s.dps)*int(s.get("stacks",1)))
	if k == "scudo":
		d += " · %d rimasti" % ceili(s.hp)
	return d

static func icona(k: String, bene: bool) -> Texture2D:
	return ICONE.get_icon(INFO[k][2] if INFO.has(k) else "stars", bene)

static func voce(k: String, s: Dictionary, bene: bool) -> Dictionary:
	return {"id":k, "dati":s, "bene":bene}

static func elenco(a) -> Array:
	var v := []
	if a.dead:
		return v
	var pg: bool = "buffs" in a
	if not pg:
		if a.st.has("ira"):
			v.append(voce("ira",a.st.ira,true))
		if a.shield > 0:
			v.append(voce("scudo",{"hp":a.shield},true))
		if a.is_boss and a.has_method("corazza") and a.corazza():
			if a.aperto > 0:
				v.append(voce("aperto",{"t":a.aperto},false))
			else:
				v.append(voce("corazza",{"v":0.38 if a.sig.corona == "assorbi" else 0.25},true))
		if a.state == a.S.STUN and a.st_t > 0:
			v.append(voce("stun",{"t":a.st_t},false))
	for k in a.st:
		if k != "ira" and a.st[k].t > 0:
			v.append(voce(k,a.st[k],k in POS))
	if pg:
		if "parry" in a and a.parry > 0:
			v.append(voce("parry",{"t":a.parry},true))
		for k in a.buffs:
			if a.buffs[k].t > 0:
				v.append(voce(k,a.buffs[k],true))
	return v

static func disegna(c: Control, a: Dictionary, pos: Vector2, lato: float) -> void:
	var dati: Dictionary = a.dati
	var area := Rect2(pos,Vector2.ONE*lato)
	c.draw_texture_rect(icona(a.id,a.bene),area,false)
	if dati.has("max"):
		var f := clampf(dati.t/maxf(dati.max,0.001),0,1)
		var bar := Rect2(pos+Vector2(2,lato), Vector2(lato-4,3))
		c.draw_rect(bar.grow(1.0),Color("0a0712"))
		bar.size.x *= f
		c.draw_rect(bar,ICONE.PLUS if a.bene else ICONE.MINUS)
