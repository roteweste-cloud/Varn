extends "res://tools/bot.gd"
## Spielt die Geschichte von selbst: -- --geschichte --bot <ordner> - <sekunden> --ziele <spielart 0..2> [--ab watt]
## --nackt = keine Punkte verteilen, nichts anlegen. --tode <n> = so oft faellt die Gruppe, bevor der Lauf endet (sonst 5).
## Spielart 0 = freundlich, 1 = hart, 2 = zufaellig. Prueft, dass jedes Gebiet ohne Fenster bis zum Ende durchgeht.
const ZIELE := {
	"kai": ["Am Lizenzamt vorsprechen", "Mit der alten Frau sprechen", "Mit dem Kind sprechen", "Mit dem Händler sprechen", "Kailaterne", "Kassenbuch", "Am Lizenzamt vorsprechen", "Mit Bente Karsk sprechen", "Mit Hedda Rauk sprechen", "Die Ebbtreppe"],
	"watt": ["Seekiste", "Dem Mann aufhelfen", "Reglose Gestalt", "Gebrochener Mast", "Rasten", "Stadttor von Tiefvarn"],
	"markt": ["Mit Bente Karsk sprechen", "Den Fremden ansprechen", "Was macht er da?", "Versiegelte Kiste", "Mit der Bergerin sprechen", "Laterne anzünden", "Laterne anzünden", "Rasten", "!schlickfresser", "Laterne anzünden", "Mit der Bergerin sprechen", "Mit dem Mönch sprechen", "Rasten", "Vernagelter Durchgang", "@20:16.4", "@23:11", "Vernagelter Durchgang", "Zolltor", "@26:4", "Rasten", "!zoellner", "Tor zum Gezeitenarchiv"],
	"archiv": ["Aufgeschlagenes Findbuch", "~1", "Gezeitenkarte", "Lotsentruhe", "Rasten", "~0", "Magazintor", "!aktenfresser", "Register der letzten Ebbe", "Schwere Kurbel", "Fach ohne Nummer", "Rasten", "~2", "Tor der Taufkapelle", "~0", "~2", "Tor der Taufkapelle", "@10.5:-14", "Das Taufbuch", "Stufen zum Glockenturm"],
	"turm": ["Rasten", "@-4:13", "Rasten", "@-3:-3", "Rasten", "@-20:-3.2", "!stimme", "Rasten", "Vor die Glocke treten"],
	"flut": ["@-229:0"]}
## ~n = Rad auf Stand n stellen
const STAND := ["Auf Ebbe", "halbes Wasser", "auf Flut"]
const AUSGANG := [["zerschlage", "Zuschlagen"], ["sie halte", "Die Hand auf die Glocke"], ["beide Zeilen", "Noch ein letztes Mal"]]
var _rad := ""
const HART := ["nicht versprechen", "Das sage ich nur", "Dann nicht", "Nichts sagen", "Dann nimm sie dir", "Du hättest uns", "Nur den Mantel", "liegen lassen", "Die Laterne mitnehmen", "lass es", "dunkel", "Hol ihn dir selbst", "Die Reihe zertreten", "Aufbrechen", "Wir zahlen nicht", "Nichts.", "Die Marken bleiben", "Vier alte Marken", "Niemand.", "Die Finger aufbiegen", "Hätte es etwas", "Weitergehen", "Dann holen wir sie"]
const WUNSCH := ["Hinunter ins Archiv", "Aufschließen", "Hinauf.", "Gehen wir", "Ich bringe sie alle", "Dann zünde ich", "Ich zünde sie an", "Öl. Für", "Jonte ist noch", "Oben drehen", "Und die da", "Nimm deine Leute", "Links oben", "[", "Einen Kristall", "Gib mir das Licht", "Wir holen dir", "Hier ist deine Pfeife", "Ansgar war da. Er steht", "„Geske", "„Ansgar", "Schlüssel", "Riegel", "Fünfzig Gold", "Was kostet", "Hindurch", "Dass deine Mutter", "Harro. Harm schickt", "Aldis. Ich bin wach", "Hinunter ins Watt", "Sefka machen lassen", "Sefka, fass", "Weiter"]
static var art := 0
static var ges := 0.0
var _puls := 5.0 if "--spur" in OS.get_cmdline_user_args() else 30.0
static var _versatz := 0
static var _summe := 0.0
static var tode := 0
static var antworten := 0
static var bericht: Array = []
var _i := 0
var _z := 0.0
var _hat := {}
var _zug := 0
var _lz := Vector3.ZERO
var _fest := 0.0
var _ruf := 0.0
var _gezaehlt := {}
var _nochmal := 0
var _kampf := {}
## Haelt je Kampf fest, wie knapp er war.
func _miss(p: Party, d: float) -> void:
	if p.in_fight():
		if _kampf.is_empty(): _kampf = {"t": 0.0, "vor": _taken, "wer": {}, "min": 1.0, "summe": 1.0, "tot": {}}
		if int(_kampf.t / 90.0) != int((_kampf.t + d) / 90.0) and _kampf.t < 400.0:
			print("LANGER KAMPF in %s, Spielfigur bei %s" % [m.id, p.leader().global_position.snapped(Vector3.ONE * 0.1)])
			for e: Actor in p.leader().foes(): if e.alert: print("LANG   %s bei %s, Kraft %d/%d, Zustand %d, Hirn %s" % [e.unit, e.global_position.snapped(Vector3.ONE * 0.1), e.hp, e.max_hp, e.state, e.brain.get("stand")])
			for e: Actor in p.members: print("LANG   - %s bei %s, Ziel %s" % [e.unit, e.global_position.snapped(Vector3.ONE * 0.1), e.brain.get("ziel") if e.brain else "?"])
		_kampf.t += d; for e: Actor in p.leader().foes(): if e.alert: _kampf.wer[e.get_instance_id()] = e.unit
		var hat := 0.0; var voll := 0.0
		for x in p.members: hat += x.hp; voll += x.max_hp; _kampf.min = minf(_kampf.min, x.hp / x.max_hp); if x.is_dead(): _kampf.tot[x.unit] = 1
		_kampf.summe = minf(_kampf.summe, hat / voll)
	elif not _kampf.is_empty():
		var z := {}; for u: String in _kampf.wer.values(): z[u] = z.get(u, 0) + 1
		if _kampf.t > 1.0: bericht.append("Kampf %.0f s in %s gegen %s: Schaden %d, Gruppe tief %d %%, Einzelne tief %d %%, gefallen %s, Stufe %d" % [_kampf.t, m.id, z, _taken - _kampf.vor, _kampf.summe * 100.0, _kampf.min * 100.0, _kampf.tot.keys(), State.held().stufe()]); if "--spur" in OS.get_cmdline_user_args(): print("KAMPF %d Leute, " % State.gruppe.size(), bericht[-1])
		_kampf = {}
func _ready() -> void:
	super(); var a := OS.get_cmdline_user_args(); art = (int(a[a.find("--ziele") + 1]) + _versatz) % 3; seed(7 + art); State.rng.seed = 7 + art; _paused = true
	if "--boss" in a and m.id == "markt":   # gleich zum Zoellner, fuer Bilder und Messungen
		_i = ZIELE.markt.find("!zoellner"); State.gib_xp(560); var n := 0
		for f: Actor in m.party.members: f.global_position = Vector3(23.0 + n % 3, 0.4, 2.0 + n / 3); n += 1
		m.party._cam_at = m.party.leader().global_position
	if "--boss" in a and m.id == "turm":   # gleich zur Stimmgeberin
		_i = ZIELE.turm.size() - 1; var n := 0
		for f: Actor in m.party.members: f.global_position = m.MITTE + Vector3(7.0 + n % 3, 0.4, 7.0 + n / 3); n += 1
		m.party._cam_at = m.party.leader().global_position
	if "--saat" in a: seed(100 + int(_wert("--saat", "0"))); State.rng.seed = 100 + int(_wert("--saat", "0"))
	if "--wert" in a:   # Wertevergleich: 5 in einem Wert, 2 in allen anderen, nichts mehr zu verteilen
		var h := State.held(); for k: String in h.attr: h.attr[k] = 5 if k == _wert("--wert", "") else 2
		h.attr_frei = 0; h.geaendert(); m.party.auffrischen()
	if "--pfad" in a and "--stand" in a and tode == 0: State.held().vergiss_alles()   # gleicher Stand, anderer Pfad
	if "--sichere" in a and tode == 0: var so := FileAccess.open("%s/%d_%s.json" % [a[a.find("--sichere") + 1], art, m.id], FileAccess.WRITE); so.store_string(JSON.stringify(State.to_dict()))
	bericht.append("%s ab %.0f s, Stufe %d, Gruppe %d, Gold %d" % [m.id, ges, State.held().stufe(), State.gruppe.size(), State.gold])
func _wert(s: String, sonst: String) -> String: var a := OS.get_cmdline_user_args(); var i := a.find(s); return a[i + 1] if i >= 0 else sonst
func _geraeumt() -> void: pass
func _gegner(l: Actor) -> Array: return l.foes().filter(func(e: Actor) -> bool: return e.alert and e.invuln < 100.0)
func _klasse() -> String: var a := OS.get_cmdline_user_args(); var i := a.find("--klasse"); return a[i + 1] if i >= 0 else ["klingenwacht", "schattengaenger", "glutweber"][art]
func _process(d: float) -> void:
	if _done: return
	if int(ges / _puls) != int((ges + d) / _puls): print("PULS %d s, echt %d s, %s Ziel %d, Figur %s, Kampf %s, redet %s, Bild %.1f ms, Physik %.1f ms, Knoten %d, Musik %s, Leben %s" % [ges, Time.get_ticks_msec() / 1000, m.id, _i, m.party.leader().global_position.snapped(Vector3.ONE * 0.1), m.party.in_fight(), Game.talking, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "%s %d %s" % [Musik.jetzt, Musik.lage, Musik._db.map(func(x: float) -> int: return roundi(x))], m.party.members.map(func(x: Actor) -> String: return "%.1f%s%d" % [x.hp, "t" if x.is_dead() else "l", x.state])])
	ges += d; _miss(m.party, d); super(d)
	if ges > limit and not _done: _aus("ZEIT UM bei %s" % _wo())
	if m.hud.banner != "" and not _done:
		tode += 1; m.hud.banner = ""; bericht.append("GEFALLEN in %s bei %s nach %.0f s" % [m.id, _wo(), ges])
		if tode >= int(_wert("--tode", "5")): _aus("ZU OFT GEFALLEN"); return
		_done = true; Save.laden("auto"); Gebiete.lade()
func _wo() -> String: return str(ZIELE[m.id][mini(_i, ZIELE[m.id].size() - 1)]) if ZIELE.has(m.id) else str(m.party.leader().global_position.snapped(Vector3.ONE * 0.1))
func _finish(r: String) -> void:
	if r != "VERLOREN": _aus(r)
	else: print("GRUPPE TOT in %s nach %.0f s, over %s, Banner %s, redet %s" % [m.id, ges, m._over, m.hud.banner, Game.talking])
func _aus(r: String) -> void:
	if _done: return
	_done = true; for a: String in Game.ACTIONS: _press(a, false)
	print("GESCHICHTE Art %d, %s: %s nach %.0f s Spielzeit, %d mal gefallen, Stufe %d (%d XP), Gold %d, Gruppe %s" % [art, State.held().klasse, r, ges, tode, State.held().stufe(), State.held().xp, State.gold, State.gruppe])
	for b: String in bericht: print("   ", b)
	if "--nackt" in OS.get_cmdline_user_args(): print("NACKT unverändert" if _nackt() else "FEHLER  --nackt hat Punkte verteilt oder etwas angelegt")
	var f := Array(_frames); f.sort(); if f.size() > 50: print("LEISTUNG %s Median %.1f ms | 95 %% %.1f ms | 99 %% %.1f ms | max. Zeichenaufrufe %d | %s" % [m.id, f[f.size() / 2], f[int(f.size() * 0.95)], f[int(f.size() * 0.99)], _draws, _teiltext()])
	print("   Auftraege ", State.quests, " Zustimmung ", State.zustimmung); print("   Flags ", State.flags.keys().filter(func(k: String) -> bool: return not "_tot" in k and not k.begins_with("lehre")))
	print("   Ausbau ", State.mitglieder().filter(func(h: Hero) -> bool: return not h.ausbau.is_empty()).map(func(h: Hero) -> String: return "%s %s" % [h.unit, h.ausbau]))
	print("   Leben ", m.party.members.map(func(x: Actor) -> String: return "%s %d/%d" % [x.unit, x.hp, x.max_hp]))
	var fl := FileAccess.open("user://leistung.txt", FileAccess.WRITE)
	if fl and f.size() > 50: fl.store_string("Varn %s | %s | %s\n%s: Median %.1f ms, 95 %% %.1f ms, 99 %% %.1f ms, Zeichenaufrufe %d, %s nach %.0f s\n%s\n" % [ProjectSettings.get_setting("application/config/version"), OS.get_name(), RenderingServer.get_video_adapter_name(), m.id, f[f.size() / 2], f[int(f.size() * 0.95)], f[int(f.size() * 0.99)], _draws, r, ges, _teiltext()])
	print("SPEICHER %.0f MB, Grafik %.0f MB, Objekte %d, Knoten %d, verwaist %d" % [OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	# Dauerlauf: --dauer <Sekunden> beginnt nach jedem Ende mit der naechsten Klasse von vorn
	var ar := OS.get_cmdline_user_args(); _summe += ges
	if "--dauer" in ar and _summe < float(ar[ar.find("--dauer") + 1]): _versatz += 1; ges = 0.0; tode = 0; antworten = 0; bericht = []; State.neuer_anfang(1, {"klasse": _klasse()}); Gebiete.lade(); return
	Save.probe_weg(); get_tree().quit(0 if r.begins_with("GESCHAFFT") else 1)

func _davor(p: Party, l: Actor) -> bool:
	if m.id == "flut" and State.erledigt("glocke"): _aus("GESCHAFFT, Ausgang %d, Vorsprung zuletzt %.0f m" % [int(State.flags.ausgang), m.welle - l.global_position.x]); return true
	if m._over: return true
	if Game.tactical: Game.tactical = false; return true
	if m.hud.handel.offen: m.hud.handel.schliesse(); return true
	if m.hud.menu.offen: m.hud.menu.schliesse(); return true
	if Game.talking: _antworte(); return true
	if m.id == "flut":
		if m._fertig: return true
		_ziel(l); return true
	if p.in_fight():
		_z = 0.0; for x in p.members: if x.hp < x.max_hp * 0.35 and not x.is_dead() and _ruf <= 0.0 and State.traenke > 0: p.trinke(x); _ruf = 4.0
		_ruf -= get_process_delta_time()
		if not CompanionBrain.schutz.is_empty():   # siebter Schlag: in den naechsten stillen Kreis
			var o: Vector3 = CompanionBrain.schutz[0]; for q: Vector3 in CompanionBrain.schutz: if l.flach(q) < l.flach(o): o = q
			if l.flach(o) > 1.2: _steer(o - l.global_position); return true
		for c: Node in m.get_children():
			if c is Klangring and not c._hat.has(l): var ab := l.flach(c.global_position) - (c as Klangring).r; if ab > 0.0 and ab < 0.9 and l.dodges >= 1.0 and randf() < 0.4: _steer(c.global_position - l.global_position); _press("dodge", true); return true
		return false
	_pflege(); _ziel(l); return true

func _antworte() -> void:
	var b: DialogBox = m.hud.dialog; if b.d == null: return
	_zug += 1; if _zug % 3: return
	if b._wahl.is_empty(): b._weiter(); return
	var k := -1
	if b.d.id == "pegelrad": k = _suche(b._wahl, [_rad, "Stehen lassen"]); b.waehle(maxi(k, 0)); return
	if b.d.id == "glocke":
		var a := OS.get_cmdline_user_args(); var n: int = int(a[a.find("--ausgang") + 1]) if "--ausgang" in a else [3, 1, 2][art]
		if n == 3 and not State.flags.has("seite_name"): n = 1
		k = _suche(b._wahl, AUSGANG[n - 1]); if k >= 0: b.waehle(k); return
	if art == 1: k = _suche(b._wahl, HART)
	if k < 0 and (art != 2 or b.d.id in ["steg", "steg_innen", "zolltor", "watt_tor", "treppe", "archiv", "magazintor", "turmtreppe"]): k = _suche(b._wahl, WUNSCH)
	# Schon Gefragtes nicht endlos wiederholen
	if k < 0 or _gezaehlt.get(b._wahl[k].text, 0) > 2: k = randi() % b._wahl.size()
	var tx: String = b._wahl[k].text; _gezaehlt[tx] = _gezaehlt.get(tx, 0) + 1; antworten += 1; b.waehle(k)
func _suche(w: Array, li: Array) -> int:
	for s: String in li: for k in w.size(): if s in w[k].text and _gezaehlt.get(w[k].text, 0) < 2: return k
	return -1

## Traegt jeder noch die Startausruestung und nur die Punkte, mit denen er dazukam?
func _nackt() -> bool:
	return State.mitglieder().all(func(h: Hero) -> bool:
		var n := Hero.neu(h.unit, h.klasse if h.unit == "held" else ""); n.starte_ausruestung(); if h.unit != "held": n.starte_mit_vorschlag()
		var gl := func(d: Dictionary) -> String: return JSON.stringify(JSON.parse_string(JSON.stringify(d)))   # ein geladener Stand hat Kommazahlen
		var gut: bool = gl.call(h.ausr) == gl.call(n.ausr) and h.baum.size() == n.baum.size() and h.attr_frei >= h.stufe() - 1
		if not gut: print("   %s: Baum %d statt %d, Attribute frei %d auf Stufe %d, trägt %s" % [h.unit, h.baum.size(), n.baum.size(), h.attr_frei, h.stufe(), h.ausr.values().map(func(i: Dictionary) -> String: return i.name)])
		return gut)

## Punkte verteilen und bessere Ausruestung anlegen, wie es ein Spieler nebenbei tut. Mit --nackt bleibt alles, wie es am Anfang war
func _pflege() -> void:
	if "--nackt" in OS.get_cmdline_user_args(): return
	for h: Hero in State.mitglieder():
		if h.unit == "held" and m.id == "kai" and not State.flags.has("marke"): continue
		if h.attr_frei > 0:   # abwechselnd der staerkste Wert der Figur und Zaehigkeit
			var st := "kraft"; for k: String in h.grund_attr(): if h.grund_attr()[k] > h.grund_attr()[st]: st = k
			while h.attr_frei > 0: h.attr[st if h.attr_frei % 2 == 0 or st == "zaeh" else "zaeh"] += 1; h.attr_frei -= 1
			h.geaendert(); State.geaendert.emit()
		if h.punkte_frei() > 0 and _hat.get(h.unit + "x", -1) != h.punkte_frei():
			var pf := int(_wert("--pfad", str(art))) % h.tree().pfade.size(); var li := ["a%d_s2" % pf, "a%d_s3" % pf]
			for z: String in li: for id: String in h.tree().weg(h.baum, z): if h.punkte_frei() > 0 and not id in h.baum: h.nimm(id)
			if ("a%d_s3" % pf) in h.baum: h.verteile_ausbau()   # uebrige Punkte in den Ausbau der belegten Faehigkeiten
			for z: String in h.tree().nodes: if h.punkte_frei() > 0 and h.tree().nodes[z].pfad == pf and h.tree().nodes[z].art in ["gross", "skill"]: h.nimm(z)
			_hat[h.unit + "x"] = h.punkte_frei(); State.geaendert.emit()
	for i in range(State.beutel.size() - 1, -1, -1):
		var it: Dictionary = State.beutel[i]
		for h: Hero in State.mitglieder():
			var da := false; var zwei: bool = int(h.ausr.get("haupthand", {}).get("haende", 0)) == 2
			for p: String in Items.plaetze(it, h):
				# Der Kampfstil bleibt, sonst tauschten Schild und Zweihandwaffe endlos
				if (p == "nebenhand" and zwei) or (p == "haupthand" and h.ausr.has(p) and (int(it.haende) == 2) != zwei): continue
				if not h.ausr.has(p) or int(h.ausr[p].wert) < int(it.wert): da = State.anlegen(h, i, p); break
			if da: break

func _ziel(l: Actor) -> void:
	var li: Array = ZIELE[m.id]; _z += get_process_delta_time()
	if _i >= li.size() and _z < 3.0: return
	var ar := OS.get_cmdline_user_args(); if "--bis" in ar and ar[ar.find("--bis") + 1] == m.id and _fertig_hier() and not m.party.in_fight(): _aus("GESCHAFFT"); return
	if _i >= li.size() and _nochmal < 2: _nochmal += 1; _i = li.size() - 1; _z = 0.0; return
	if _i >= li.size(): _aus("KEINE ZIELE MEHR in " + str(m.id)); return
	var z: String = li[_i]; var wo := Vector3.INF; var it: Interact
	if z.begins_with("~"):
		if m._dreht: return
		if m.pegel == int(z.substr(1)): _naechstes(""); return
		z = "Das Pegelrad"; _rad = STAND[int(li[_i].substr(1))]
	if z.begins_with("!"):
		for e: Actor in l.foes(): if e.unit == z.substr(1): wo = e.global_position
	elif z.begins_with("@"): var q := z.substr(1).split(":"); wo = Vector3(float(q[0]), 0, float(q[1]))
	else:
		for x: Interact in get_tree().get_nodes_in_group("benutzbar"):
			if x.text == z and x.bereit() and (wo == Vector3.INF or l.flach(x.global_position) < l.flach(wo)): wo = x.global_position; it = x
	if wo == Vector3.INF:
		if _z > 0.4: _naechstes("")
		return
	if z.begins_with("@") and l.flach(wo) < 1.6: _naechstes(""); return
	if it and m.party.nah == it:
		if z != "Das Pegelrad": _naechstes("")
		it.tun.call(); return
	if l._nav.target_position.distance_to(wo) > 0.5: l._nav.target_position = wo
	var n := l._nav.get_next_path_position() - l.global_position; n.y = 0.0
	if n.length() < 0.15: n = wo - l.global_position; n.y = 0.0
	if _fest > 1.5 and fmod(_fest, 1.6) < 0.8: n = n.rotated(Vector3.UP, 1.7 if fmod(_fest, 3.2) < 1.6 else -1.7)   # festgelaufen: seitlich ausweichen wie ein Mensch
	_steer(n)
	if l.global_position.distance_to(_lz) > 0.8: _lz = l.global_position; _fest = 0.0
	else: _fest += get_process_delta_time()
	if _fest > 6.0 or _z > 60.0: _naechstes("UNERREICHT %s in %s, stehe bei %s, Ziel %s" % [z, m.id, l.global_position.snapped(Vector3.ONE * 0.1), wo.snapped(Vector3.ONE * 0.1)])
func _fertig_hier() -> bool: return State.erledigt("markt") if m.id == "markt" else (State.flags.has("konflikt") if m.id == "archiv" else (State.flags.has("aldis_ende") if m.id == "turm" else false))
func _naechstes(f: String) -> void:
	if "--spur" in OS.get_cmdline_user_args(): print("SPUR %.0f %s %d %s" % [ges, m.id, _i, f])
	_i += 1; _z = 0.0; _fest = 0.0; if f != "": bericht.append(f)
