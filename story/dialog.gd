class_name Dialog
extends RefCounted
## Gespraeche in einfachem Textformat (.dlg):
##   @marke                     Sprungziel, @start ist Pflicht
##   figur: Text                gesprochene Zeile, davor optional {bedingung}
##   > Antwort -> marke         Auswahl, optional {bedingung} davor und ! wirkung; wirkung dahinter
##   ! wirkung; wirkung         sofortige Wirkung
##   -> marke | -> ende         Sprung
##   ~ stille 1.4               Regie: das Fenster verschwindet so lange, niemand sagt etwas
##   ~ blick wer zu             Regie: wer dreht sich zu (Figur oder "weg")
##   ~ haltung wer Bewegung     Regie: Animation einer stehenden Figur
##   === name                   nur in kampagne/texte/*.dlg: hier beginnt das naechste Gespraech
static var SPRECHER: Dictionary = Kampagne.dazu(SPRECHER_PROLOG, "SPRECHER")
## Figuren, die im Gespraech anders heissen als in der Gruppe (Bente gibt es auch als Gegnerin)
const EIGEN := {"bente": "bente_g"}
const SPRECHER_PROLOG := {"held": "", "hedda": "Hedda", "sefka": "Sefka", "iven": "Iven", "dorrin": "Dorrin", "grete": "Grete Molk", "pell": "Pell, Lizenzamt", "ollo": "Ollo Brandt", "nele": "Nele", "harro": "Harro", "ansgar": "Bruder Ansgar", "fremder": "Jemand im Wasser", "harm": "Mutter Harm", "jonte": "Jonte", "bente": "Bente Karsk", "zoellner": "Der Zöllner", "wache": "Treppenwache", "maren": "Maren", "stimme": "Die Stimmgeberin", "erzaehler": ""}
## Alles, was ein Gespraech ausserhalb ausloesen darf. handel_x oeffnet den Laden von x.
static var EREIGNISSE: Array = Kampagne.liste(EREIGNISSE_PROLOG, "EREIGNISSE")
const EREIGNISSE_PROLOG := ["feuer", "schlag4", "laterne1", "laterne2", "laterne3", "salzling_weg", "harro_weg", "treppe", "leuchtfeuer", "bente_kampf", "bente_weg", "bente_tot", "steg_auf", "tor_auf", "schleuse", "zoellner_kampf", "handel_ollo", "handel_bente", "zum_kai", "zum_watt", "zum_markt", "zum_archiv", "zum_turm", "pegel0", "pegel1", "pegel2", "magazin_auf", "kapelle_auf", "kapelle_leer", "konflikt", "stimme_kampf", "maren_frei", "entscheidung", "ausgang1", "ausgang2", "ausgang3", "abspann"]
## Text mit %name% fuer den Namen der Hauptfigur
static func fuelle(t: String) -> String: return t.replace("%name%", State.held().name)
const ORDNER := "res://story/dialoge/"
var id := ""
var teile := {}
var reihenfolge: Array = []
var fehler := PackedStringArray()

static func lade(n: String) -> Dialog:
	var d := Dialog.new(); d.id = n; d.lies(Lagerfeuer.text(n) if n.begins_with("@") else _buch()[n] if _buch().has(n) else FileAccess.get_file_as_string(ORDNER + n + ".dlg")); return d
static func gibt(n: String) -> bool: return _buch().has(n) or FileAccess.file_exists(ORDNER + n + ".dlg")
## Die Kampagne sammelt viele Gespraeche in einer Datei
const TEXTE := "res://kampagne/texte/"
static var _seiten := {}
static func _buch() -> Dictionary:
	if not _seiten.is_empty(): return _seiten
	for f: String in DirAccess.get_files_at(TEXTE):
		if not f.ends_with(".dlg"): continue
		var n := ""; var z := PackedStringArray()
		for roh: String in (FileAccess.get_file_as_string(TEXTE + f) + "\n=== ").split("\n"):
			if not roh.begins_with("==="): z.append(roh); continue
			if n != "": if _seiten.has(n): push_error("Gespraech doppelt: " + n)
			if n != "": _seiten[n] = "\n".join(z)
			n = roh.substr(3).strip_edges(); z.clear()
	return _seiten
## Alle Gespraeche des Spiels
static func alle() -> Array:
	var o := Array(DirAccess.get_files_at(ORDNER)).filter(func(f: String) -> bool: return f.ends_with(".dlg")).map(func(f: String) -> String: return f.trim_suffix(".dlg")); o.append_array(_buch().keys()); return o

func lies(text: String) -> void:
	var jetzt := ""; var nr := 0
	for roh: String in text.split("\n"):
		nr += 1
		var z := roh.strip_edges()
		if z == "" or z.begins_with("#"): continue
		if z.begins_with("@"): jetzt = z.substr(1); if teile.has(jetzt): fehler.append("%s:%d Marke doppelt: %s" % [id, nr, jetzt])
		if z.begins_with("@"): teile[jetzt] = []; reihenfolge.append(jetzt); continue
		if jetzt == "": fehler.append("%s:%d Zeile vor der ersten Marke" % [id, nr]); continue
		var x := {"nr": nr}
		if z.begins_with("{"):
			var e := z.find("}"); if e < 0: fehler.append("%s:%d Klammer offen" % [id, nr]); continue
			x["wenn"] = z.substr(1, e - 1).strip_edges(); z = z.substr(e + 1).strip_edges()
		if z.begins_with("->"): x["art"] = "sprung"; x["ziel"] = z.substr(2).strip_edges()
		elif z.begins_with("~"): x["art"] = "regie"; x["was"] = z.substr(1).split(" ", false)
		elif z.begins_with("!"): x["art"] = "wirkung"; x["tun"] = _liste(z.substr(1))
		elif z.begins_with(">"):
			var p := z.find("->"); if p < 0: fehler.append("%s:%d Antwort ohne Ziel" % [id, nr]); continue
			var rest := z.substr(p + 2); var w := rest.find("!")
			x["art"] = "antwort"; x["text"] = z.substr(1, p - 1).strip_edges(); x["ziel"] = (rest if w < 0 else rest.substr(0, w)).strip_edges(); x["tun"] = [] if w < 0 else _liste(rest.substr(w + 1))
		else:
			var c := z.find(":"); if c < 0: fehler.append("%s:%d Unklare Zeile" % [id, nr]); continue
			x["art"] = "zeile"; x["wer"] = z.substr(0, c).strip_edges(); x["text"] = z.substr(c + 1).strip_edges()
			if not SPRECHER.has(x.wer): fehler.append("%s:%d Sprecher unbekannt: %s" % [id, nr, x.wer])
		teile[jetzt].append(x)

static func _liste(s: String) -> Array: return Array(s.split(";", false)).map(func(q: String) -> String: return q.strip_edges())

const TESTE := "^(!?)(flag|mit|klasse|herkunft|quest|zust|gold|gruppe|kennt|ort|stufe|teile|zeit|kraft|gewandt|geist|zaeh|gespuer|gestalt)(?::([a-z0-9_]+))?(?:(>=|<=|=)(-?\\d+))?$"
static var _re: RegEx
static func zerlege(b: String) -> Dictionary:
	if _re == null: _re = RegEx.create_from_string(TESTE)
	var m := _re.search(b)
	return {} if m == null else {"nicht": m.get_string(1) == "!", "art": m.get_string(2), "was": m.get_string(3), "op": m.get_string(4), "zahl": m.get_string(5).to_int()}

static func gilt(wenn: String) -> bool:
	for teil: String in wenn.split("&", false):
		var q := zerlege(teil.strip_edges()); if q.is_empty(): return false
		var v := 0
		match q.art:
			"flag": v = int(State.flags.get(q.was, 0))
			"mit": v = int(q.was in State.gruppe)
			"kennt": v = int(State.helden.has(q.was))
			"ort": v = int(State.gebiet.begins_with(q.was))
			"stufe": v = State.held().stufe()
			"teile": v = State.teile_von(q.was)
			"zeit": v = State.stunden
			"klasse": v = int(State.held().klasse == q.was)
			"herkunft": v = int(State.herkunft == q.was)
			"gestalt": v = int(("w" if State.held().gestalt == "w" else "m") == q.was)
			"quest": v = int(State.quests.get(q.was, 0))
			"zust": v = int(State.zustimmung.get(q.was, 0))
			"gold": v = State.gold
			"gruppe": v = State.gruppe.size()
			_: v = State.held().attribut(q.art)
		var ok: bool = v > 0 if q.op == "" else (v >= q.zahl if q.op == ">=" else (v <= q.zahl if q.op == "<=" else v == q.zahl))
		if ok == q.nicht: return false
	return true

const TUN := {"scherbe": 1, "setz": 2, "plus": 2, "teil": 2, "kapitel": 1, "rede": 1, "geh": 1, "karte": 1, "stunden": 1, "reserve": 1, "holt": 1, "klang": 1, "heile": 0, "versprechen": 2, "platz": 1, "wird": 2, "flag": 1, "zust": 2, "quest": 2, "gold": 1, "xp": 1, "item": 1, "punkt": 1, "beitritt": 1, "fort": 1, "abschied": 1, "verrat": 1, "trank": 1, "ereignis": 1}
static func tue(w: String) -> void:
	var t := w.split(" ", false)
	match t[0]:
		"flag": State.flags[t[1]] = 1; State.held()._alt = true
		"zust": State.stimme(t[1], int(t[2]))
		"setz": State.flags[t[1]] = int(t[2])
		"plus": State.flags[t[1]] = int(State.flags.get(t[1], 0)) + int(t[2])
		"teil": State.gib_teil(t[1], int(t[2]))
		"kapitel": State.beginne(t[1])
		"scherbe": State.gib_scherbe(t[1])
		"rede": State.folge = t[1]
		"geh": State.weg = t[1]
		"karte": State.entdecke(t[1])
		"stunden": State.stunden += int(t[1])
		"reserve": State.in_reserve(t[1])
		"holt": State.hole(t[1])
		"klang": State.ereignis.emit("ton_" + t[1])
		"heile": State.ereignis.emit("heile")
		"quest": State.quest(t[1], int(t[2]))
		"gold": State.gold = maxi(State.gold + int(t[1]), 0)
		"xp": State.gib_xp(int(t[1]))
		"item": State.gib_stueck(t[1])
		"versprechen": State.loese(t[1], t[2])
		"platz": State.oeffne_platz(int(t[1]))
		"wird": State.wandle_stueck(t[1], t[2])
		"punkt": State.gib_punkt(int(t[1]))
		"beitritt": State.aufnehmen(t[1])
		"abschied": State.entlassen(t[1])
		"fort": State.geht(t[1])
		"verrat": State.verrate(t[1])
		"trank": State.traenke += int(t[1])
		"ereignis": State.ereignis.emit(t[1])

## Findet Sackgassen, tote Marken und Verweise auf Unbekanntes. gesetzt/gelesen sammeln Flags ueber alle Gespraeche.
func pruefe(gesetzt: Dictionary, gelesen: Dictionary) -> PackedStringArray:
	var f := fehler.duplicate()
	if not teile.has("start"): f.append(id + ": @start fehlt"); return f
	var da := {"start": true}; var rand := ["start"]
	while not rand.is_empty():
		var m: String = rand.pop_back(); var fertig := false; var offen := false
		for x: Dictionary in teile[m]:
			var ort := "%s:%d " % [id, x.nr]
			if fertig: f.append(ort + "nicht erreichbar"); break
			for b: String in (str(x.wenn).split("&", false) if x.has("wenn") else PackedStringArray()):
				var q := zerlege(b.strip_edges())
				if q.is_empty(): f.append(ort + "Bedingung unlesbar: " + b); continue
				if q.art == "flag": gelesen[q.was] = ort
				if q.art == "quest" and not Quests.D.has(q.was): f.append(ort + "Auftrag unbekannt: " + q.was)
				if q.art in ["mit", "zust", "kennt"] and not Abilities.GEFAEHRTEN.has(q.was): f.append(ort + "Figur unbekannt: " + q.was)
				if q.art == "klasse" and not Abilities.KLASSEN.has(q.was): f.append(ort + "Klasse unbekannt: " + q.was)
				if q.art == "herkunft" and not Herkunft.D.has(q.was): f.append(ort + "Vergangenheit unbekannt: " + q.was)
			if x.art == "regie":
				var g: PackedStringArray = x.was; var gut := g.size() == 2 and g[0] == "stille" and g[1].to_float() > 0.2 and g[1].to_float() < 4.0
				if g.size() == 3 and g[0] in ["blick", "haltung"] and SPRECHER.has(g[1]): gut = (g[2] == "weg" or SPRECHER.has(g[2])) if g[0] == "blick" else CharacterBuilder.library().has_animation(g[2])
				if not gut: f.append(ort + "Regie unklar: " + " ".join(g))
			for w: String in x.get("tun", []):
				var t := w.split(" ", false)
				if not TUN.has(t[0]) or t.size() != TUN[t[0]] + 1: f.append(ort + "Wirkung unlesbar: " + w); continue
				if t[0] == "flag": gesetzt[t[1]] = true
				if t[0] == "quest" and (not Quests.D.has(t[1]) or int(t[2]) > Quests.D[t[1]].stufen.size()): f.append(ort + "Auftrag unbekannt: " + w)
				if (t[0] == "item" and not Items.gibt_es(t[1])) or (t[0] == "wird" and not (Items.gibt_es(t[1]) and Items.gibt_es(t[2]))): f.append(ort + "Gegenstand unbekannt: " + w)
				if t[0] == "versprechen" and (not Quests.D.has(t[1]) or not Quests.D[t[1]].has("von") or not t[2] in Quests.WORT or Quests.D[t[1]].ausgang[t[2]] == ""): f.append(ort + "Versprechen unbekannt: " + w)
				if t[0] == "ereignis" and not t[1] in EREIGNISSE: f.append(ort + "Ereignis unbekannt: " + w)
				if t[0] in ["setz", "plus"]: gesetzt[t[1]] = true
				if t[0] == "rede" and not gibt(t[1]): f.append(ort + "Gespraech unbekannt: " + w)
				if t[0] == "scherbe" and not t[1] in ["a", "b", "c"]: f.append(ort + "Scherbe unbekannt: " + w)
				if t[0] == "geh" and not t[1] in ["karte", "weiter", "land"] and not Gebiete.D.has(t[1].get_slice(":", 0)): f.append(ort + "Gebiet unbekannt: " + w)
				if t[0] == "karte" and not Gebiete.D.has(t[1]): f.append(ort + "Gebiet unbekannt: " + w)
				if t[0] == "teil" and not Kampagne.WERKE.has(t[1]): f.append(ort + "Werkstueck unbekannt: " + w)
				if t[0] == "kapitel" and not Kapitel.D.has(t[1]): f.append(ort + "Kapitel unbekannt: " + w)
				if t[0] in ["zust", "beitritt", "abschied", "fort", "reserve", "holt"] and not Abilities.GEFAEHRTEN.has(t[1]): f.append(ort + "Figur unbekannt: " + w)
			if x.has("ziel"):
				if x.ziel != "ende" and not teile.has(x.ziel): f.append(ort + "Ziel fehlt: " + x.ziel)
				elif x.ziel != "ende" and not da.has(x.ziel): da[x.ziel] = true; rand.append(x.ziel)
			if x.art == "sprung" and not x.has("wenn"): fertig = true
			if x.art == "antwort" and not x.has("wenn"): offen = true
		if not fertig and not offen: f.append("%s @%s: Sackgasse, weder Sprung noch immer verfügbare Antwort" % [id, m])
	for m: String in reihenfolge: if not da.has(m): f.append("%s @%s: wird nie erreicht" % [id, m])
	return f
