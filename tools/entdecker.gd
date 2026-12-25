extends "res://tools/geschichte.gd"
## Spielt die Kampagne ohne festen Weg: redet mit allen, benutzt alles, kaempft, reist weiter, bis eine Flagge gesetzt ist.
## -- --klasse x --kampagne <kapitel> --entdecker --bot "" - <sekunden> --ziele <art> --endflag k1_ende [--ausgang 1..3] [--sichere ordner]
static var _war := {}        # Gebiet|Text|Ort -> [Besuche, Stand beim letzten Mal]
static var _orte := {}       # Gebiet -> Besuche
static var _zuletzt := {}    # Gebiet -> Spielzeit der letzten Abreise
static var _wahl := {}
static var _posten := 0
static var _treu := {}
var _it: Interact
var _such := 0.0
func _ready() -> void:
	super()
	if not "--klein" in OS.get_cmdline_user_args() and State.kapitel != "k8": for u: String in State.reserve(): if State.gruppe.size() < State.platzzahl(): State.hole(u)   # freie Plaetze fuellen wie ein Spieler auf dem Schiff
	_orte[m.id] = _orte.get(m.id, 0) + 1; _zuletzt[m.id] = ges
	if State.kapitel != _treu.get("k", ""): _treu["k"] = State.kapitel; print("KAPITEL %s nach %.0f s: Stufe %d, XP %d, Gold %d, Gruppe %s" % [State.kapitel, ges, State.held().stufe(), State.held().xp, State.gold, State.gruppe])
	_sichere(m.id)
func _sichere(n: String) -> void:
	if not "--sichere" in OS.get_cmdline_user_args(): return
	var so := FileAccess.open("%s/%d_%s.json" % [_wert("--sichere", ""), art, n], FileAccess.WRITE); if so: so.store_string(JSON.stringify(State.to_dict()))
static func _stand() -> int:
	var s := 0; for q: String in State.quests: s += int(State.quests[q]) * 7
	for f: String in State.flags: if not "_tot" in f and not f.begins_with("war_") and not f.begins_with("da_") and not f.begins_with("lehre") and not f.begins_with("reise"): s += 1
	return s + State.gruppe.size() * 1000
func _key(i: Interact) -> String: return "%s|%s|%d:%d" % [m.id, i.text, i.global_position.x, i.global_position.z]
func _davor(p: Party, l: Actor) -> bool:
	if State.flags.has(_wert("--endflag", "ende")): _sichere("ende"); _aus("GESCHAFFT"); return true
	if int(State.flags.get("posten", 0)) > _posten: _posten = int(State.flags.posten); bericht.append("NIEDERLAGE (Posten %d) in %s nach %.0f s" % [_posten, m.id, ges])
	for c: Node in m.hud.get_parent().get_children():
		if c is Reisekarte and not Game.talking: _reise(c); return true
	for c: Node in m.hud.get_children(): if c is Werkbank: _bank(c); return true
	return super(p, l)
func _bank(w: Werkbank) -> void:
	for k: String in Kampagne.WERKE: if State.teile_von(k) == 3 and not State.flags.has("fertig_" + k): w.baue(k, art % 2); return
	w._zu()
func _reise(k: Reisekarte) -> void:
	if k._fahrt >= 0.0: return
	var li := Reisekarte.ziele(k.blatt, m.id); if li.is_empty(): k._zu(); return
	li.sort_custom(func(a: String, b: String) -> bool: return _rang(a) < _rang(b)); k.waehle(li[0])
## Zuerst Neues, dann der laengste Abschied. Fertige Orte kommen zuletzt, und jeder Bot nimmt die freie Mitte in anderer Reihenfolge
const FERTIG := {"k1": "k1_ende", "k2": "k2_ende", "tr": "tr_ende", "si": "sirr_ende", "um": "umbra_ende", "zs": "zs_ende", "sa": "sa_ende", "an": "an_ende", "f": "ende"}
const REIHEN := [["tr", "si", "um"], ["si", "um", "tr"], ["um", "tr", "si"], ["tr", "um", "si"], ["si", "tr", "um"], ["um", "si", "tr"]]
func _rang(g: String) -> float:
	var p := g.get_slice("_", 0); var r: int = maxi(REIHEN[int(_wert("--reihe", str(art))) % 6].find(p), 0)
	if p in ["zs", "k2"]: r = -1
	return (50000.0 if State.flags.has(FERTIG.get(p, "-")) else 0.0) + (0.0 if not State.flags.has("war_" + g) and not _orte.has(g) else 1000.0 + float(_zuletzt.get(g, 0.0))) + r * 5000.0
func _antworte() -> void:
	var b: DialogBox = m.hud.dialog; if b.d == null: return
	_zug += 1; if _zug % 2: return
	if b._wahl.is_empty(): b._weiter(); return
	var beste := -1; var wert := INF
	for i in b._wahl.size():
		var x: Dictionary = b._wahl[i]; var k: String = b.d.id + "|" + str(x.text); var w := float(_wahl.get(k, 0)) * 100.0 + (40.0 if str(x.ziel) == "ende" and x.get("tun", []).is_empty() else 0.0)
		w += float(i) if art == 0 else (float(b._wahl.size() - i) if art == 1 else randf() * 8.0)
		if "reserve " in str(x.get("tun", [])) and not str(b.d.id).begins_with("f_"): w += 5000.0   # Gefaehrten nicht aus Neugier an Bord schicken
		if "\"reserve\"" in str(x.get("tun", [])) and not str(b.d.id).begins_with("f_"): w += 5000.0
		if w < wert: wert = w; beste = i
	var t: String = b.d.id + "|" + str(b._wahl[beste].text); _wahl[t] = _wahl.get(t, 0) + 1; antworten += 1; b.waehle(beste)

func _ziel(l: Actor) -> void:
	_such -= get_process_delta_time(); _z += get_process_delta_time()
	if not is_instance_valid(_it) or not _it.bereit() or _such <= 0.0: _it = _naechster(l); _such = 1.2
	if _it and _z > 45.0 and not m.party.in_fight(): var h := _key(_it); print("HAENGT %s: %s bei %s, nah %s, Pause %s, Menue %s offen %s" % [m.id, _it.text, l.global_position.snapped(Vector3.ONE * 0.1), m.party.nah.text if m.party.nah else "-", Game.tactical, Game.menu_open, m.hud.get_parent().get_children().filter(func(c: Node) -> bool: return c is Ui).map(func(c: Node) -> String: return "%s:%s" % [c.name, c.get("offen")])]); _war[h] = [int(_war.get(h, [0, 0])[0]) + 3, _stand()]; _it = _naechster(l); _z = 0.0
	var wo := Vector3.INF
	var feind: Actor = null
	for e: Actor in l.foes(): if e.invuln < 100.0 and (feind == null or l.flach(e.global_position) < l.flach(feind.global_position)): feind = e
	if _it == null and feind: wo = feind.global_position
	elif _it and feind and _it.zeichen == "ausgang" and _wert("--friedlich", "") == "" and not _war.has("feind%d" % feind.get_instance_id()): wo = feind.global_position
	elif _it: wo = _it.global_position
	if wo == Vector3.INF: if _z > 25.0: _aus("NICHTS ZU TUN in %s, bei %s" % [m.id, l.global_position.snapped(Vector3.ONE * 0.1)])
	if wo == Vector3.INF: return
	if _it and m.party.nah == _it and wo == _it.global_position:
		var k := _key(_it); var alt: Array = _war.get(k, [0, 0]); _war[k] = [int(alt[0]) + 1, _stand()]; if "--spur" in OS.get_cmdline_user_args(): print("SPUR %.0f %s: %s" % [ges, m.id, _it.text])
		_z = 0.0; _fest = 0.0; var i := _it; _it = null; _such = 0.3; i.tun.call(); return
	if _fest > 1.5 and Engine.get_process_frames() % 45 == 0: l._nav.target_position = l.global_position   # steckt fest: Weg neu suchen, der alte fuehrt durch das Hindernis
	if l._nav.target_position.distance_to(wo) > 0.5: l._nav.target_position = wo
	var n := l._nav.get_next_path_position() - l.global_position; n.y = 0.0
	if n.length() < 0.15: n = wo - l.global_position; n.y = 0.0
	if _fest > 1.5 and fmod(_fest, 1.6) < 0.8: n = n.rotated(Vector3.UP, 1.7 if fmod(_fest, 3.2) < 1.6 else -1.7)
	_steer(n)
	if l.global_position.distance_to(_lz) > 0.8: _lz = l.global_position; _fest = 0.0
	else: _fest += get_process_delta_time()
	if _fest > 7.0 or _z > 70.0:
		bericht.append("UNERREICHT %s in %s, stehe bei %s, Ziel %s" % [_it.text if _it else str(feind.unit), m.id, l.global_position.snapped(Vector3.ONE * 0.1), wo.snapped(Vector3.ONE * 0.1)])
		if _it: _war[_key(_it)] = [9, _stand()]
		if feind: _war["feind%d" % feind.get_instance_id()] = 1
		_z = 0.0; _fest = 0.0; _it = null
## Erst Neues, dann Gegner, dann was sich seit dem letzten Mal geaendert haben kann, zuletzt der Weg hinaus
func _naechster(l: Actor) -> Interact:
	var best: Interact = null; var wert := INF; var st := _stand()
	for i: Interact in get_tree().get_nodes_in_group("benutzbar"):
		if i.text == "" or not i.bereit(): continue
		var alt: Array = _war.get(_key(i), [0, 0]); var w := l.flach(i.global_position)
		if i.zeichen == "ausgang" and i.ziel != "" or i.text.begins_with("Karte") or i.text in ["Die Seekarte", "An Land"]:
			w += 5000.0 + int(alt[0]) * 300.0 + (0.0 if i.ziel == "" or not _orte.has(i.ziel) else 200.0)
		elif i.text == "Rasten": w += 0.0 if int(alt[0]) == 0 or m.party.members.any(func(a: Actor) -> bool: return a.hp < a.max_hp * 0.5) else (4000.0 if int(alt[0]) < 3 else 90000.0)
		elif int(alt[0]) == 0: w += 0.0
		elif int(alt[0]) < 13 and int(alt[1]) != st: w += 1000.0 + int(alt[0]) * 200.0
		else: continue
		if w < wert and w < 80000.0: wert = w; best = i
	return best
