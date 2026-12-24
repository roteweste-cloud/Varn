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
const SPRECHER := {"held": "", "hedda": "Hedda", "sefka": "Sefka", "iven": "Iven", "dorrin": "Dorrin", "grete": "Grete Molk", "pell": "Pell, Lizenzamt", "ollo": "Ollo Brandt", "nele": "Nele", "harro": "Harro", "ansgar": "Bruder Ansgar", "fremder": "Jemand im Wasser", "harm": "Mutter Harm", "jonte": "Jonte", "bente": "Bente Karsk", "zoellner": "Der Zöllner", "wache": "Treppenwache", "maren": "Maren", "stimme": "Die Stimmgeberin", "erzaehler": ""}
## Alles, was ein Gespraech ausserhalb ausloesen darf. handel_x oeffnet den Laden von x.
const EREIGNISSE := ["feuer", "schlag4", "laterne1", "laterne2", "laterne3", "salzling_weg", "harro_weg", "lizenz", "treppe", "leuchtfeuer", "bente_kampf", "bente_weg", "bente_tot", "steg_auf", "tor_auf", "schleuse", "zoellner_kampf", "handel_ollo", "handel_bente", "zum_kai", "zum_watt", "zum_markt", "zum_archiv", "zum_turm", "pegel0", "pegel1", "pegel2", "magazin_auf", "kapelle_auf", "kapelle_leer", "konflikt", "stimme_kampf", "maren_frei", "entscheidung", "ausgang1", "ausgang2", "ausgang3", "abspann"]
## Text mit %name% fuer den Namen der Hauptfigur
static func fuelle(t: String) -> String: return t.replace("%name%", State.held().name)
const ORDNER := "res://story/dialoge/"
var id := ""
var teile := {}
var reihenfolge: Array = []
var fehler := PackedStringArray()

static func lade(n: String) -> Dialog:
	var d := Dialog.new(); d.id = n; d.lies(FileAccess.get_file_as_string(ORDNER + n + ".dlg")); return d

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

const TESTE := "^(!?)(flag|mit|klasse|quest|zust|gold|gruppe|kraft|gewandt|geist|zaeh|gespuer)(?::([a-z0-9_]+))?(?:(>=|<=|=)(-?\\d+))?$"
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
			"klasse": v = int(State.held().klasse == q.was)
			"quest": v = int(State.quests.get(q.was, 0))
			"zust": v = int(State.zustimmung.get(q.was, 0))
			"gold": v = State.gold
			"gruppe": v = State.gruppe.size()
			_: v = State.held().attribut(q.art)
		var ok: bool = v > 0 if q.op == "" else (v >= q.zahl if q.op == ">=" else (v <= q.zahl if q.op == "<=" else v == q.zahl))
		if ok == q.nicht: return false
	return true

const TUN := {"versprechen": 2, "platz": 1, "wird": 2, "flag": 1, "zust": 2, "quest": 2, "gold": 1, "xp": 1, "item": 1, "punkt": 1, "beitritt": 1, "abschied": 1, "trank": 1, "ereignis": 1, "neigung": 1, "plus": 1, "name": 1, "gestalt": 1}
static func tue(w: String) -> void:
	var t := w.split(" ", false)
	match t[0]:
		"flag": State.flags[t[1]] = 1
		"zust": State.stimme(t[1], int(t[2]))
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
		"trank": State.traenke += int(t[1])
		"ereignis": State.ereignis.emit(t[1])
		"neigung": State.flags["neigung_" + t[1]] = int(State.flags.get("neigung_" + t[1], 0)) + 1
		"plus": State.flags["plus_" + t[1]] = int(State.flags.get("plus_" + t[1], 0)) + 1
		"name": State.held().name = t[1]; State.geaendert.emit()
		"gestalt": State.held().gestalt = "w" if t[1] == "w" else ""; State.held_neu.emit()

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
				if q.art in ["mit", "zust"] and not Abilities.GEFAEHRTEN.has(q.was): f.append(ort + "Figur unbekannt: " + q.was)
				if q.art == "klasse" and not Abilities.KLASSEN.has(q.was): f.append(ort + "Klasse unbekannt: " + q.was)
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
				if t[0] == "neigung" and not Abilities.KLASSEN.has(t[1]): f.append(ort + "Klasse unbekannt: " + w)
				if t[0] == "plus" and not t[1] in SkillTree.ATTR: f.append(ort + "Attribut unbekannt: " + w)
				if t[0] in ["zust", "beitritt", "abschied"] and not Abilities.GEFAEHRTEN.has(t[1]): f.append(ort + "Figur unbekannt: " + w)
			if x.has("ziel"):
				if x.ziel != "ende" and not teile.has(x.ziel): f.append(ort + "Ziel fehlt: " + x.ziel)
				elif x.ziel != "ende" and not da.has(x.ziel): da[x.ziel] = true; rand.append(x.ziel)
			if x.art == "sprung" and not x.has("wenn"): fertig = true
			if x.art == "antwort" and not x.has("wenn"): offen = true
		if not fertig and not offen: f.append("%s @%s: Sackgasse, weder Sprung noch immer verfügbare Antwort" % [id, m])
	for m: String in reihenfolge: if not da.has(m): f.append("%s @%s: wird nie erreicht" % [id, m])
	return f
