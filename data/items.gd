class_name Items
## Beute und Ausruestung: zwoelf Plaetze, Grundtypen in fuenf Stufen, Zusatzwerte mit Spannen, Buerden, Einzelstuecke. Gegenstaende sind reine Daten und speicherbar.
const Dinge := preload("res://data/dinge.gd")
const EINZEL := Dinge.EINZEL
const PLAETZE := ["haupthand", "nebenhand", "helm", "ruestung", "umhang", "handschuhe", "guertel", "stiefel", "amulett", "ring1", "ring2", "relikt"]
const PLATZ_NAME := {"haupthand": "Haupthand", "nebenhand": "Nebenhand", "helm": "Kopf", "ruestung": "Rüstung", "umhang": "Umhang", "handschuhe": "Handschuhe", "guertel": "Gürtel", "stiefel": "Stiefel", "amulett": "Amulett", "ring1": "Linker Ring", "ring2": "Rechter Ring", "relikt": "Relikt"}
## Art eines Gegenstands -> Name und Haeufigkeit in der Beute
const SLOT_NAME := {"waffe": "Waffe", "nebenhand": "Nebenhand", "helm": "Kopfbedeckung", "ruestung": "Rüstung", "umhang": "Umhang", "handschuhe": "Handschuhe", "guertel": "Gürtel", "stiefel": "Stiefel", "amulett": "Amulett", "ring": "Ring", "relikt": "Relikt"}
const HAEUFIG := {"waffe": 18, "nebenhand": 9, "helm": 9, "ruestung": 10, "umhang": 8, "handschuhe": 8, "guertel": 8, "stiefel": 9, "amulett": 7, "ring": 14, "relikt": 7}
const TYP_NAME := {"klinge": "Klinge", "kurzklinge": "Kurze Klinge", "dolch": "Dolch", "axt": "Axt", "stab": "Stab", "kurzstab": "Kurzstab", "harpune": "Harpune", "wurfspeer": "Wurfspeer", "schild": "Schild", "fokus": "Fokus", "laterne": "Laterne", "netz": "Netz"}
const RAR := ["Schlicht", "Solide", "Kostbar", "Legendär"]
const RAR_FARBE := [Color(0.80, 0.80, 0.74), Color(0.42, 0.82, 0.78), Color(0.96, 0.78, 0.40), Color(1.0, 0.50, 0.30)]
const ROEMISCH := ["", "I", "II", "III", "IV", "V"]
## Klasse -> Waffentypen, Typen der Nebenhand, darf zwei Waffen fuehren
const DARF := {
	"klingenwacht": [["klinge", "kurzklinge"], ["schild"], true], "schattengaenger": [["dolch", "kurzklinge"], [], true], "glutweber": [["stab", "kurzstab"], ["fokus", "laterne"], false],
	"bergungsmeisterin": [["axt"], ["schild"], false], "netzfaengerin": [["harpune", "wurfspeer"], ["netz"], false], "kerzenmoench": [["stab", "kurzstab"], ["laterne", "fokus"], false], "gezeitengelehrter": [["stab", "kurzstab"], ["fokus", "laterne"], false]}
## Kampfstile: Name, Werte, Text
const STIL := {
	"zweihand": ["Zweihändig", {"schaden": 5.0, "haltungsschaden": 15.0}], "schild": ["Waffe und Schild", {"ruestung": 5.0, "block": 6.0}], "zwei_waffen": ["Zwei Waffen", {"angriff_tempo": 8.0}],
	"fokus": ["Waffe und Fokus", {"zauber": 6.0, "abkling": 4.0}], "netz": ["Speer und Netz", {"reichweite": 6.0, "netzhalt": 15.0}], "einhand": ["Einhändig, freie Hand", {"krit": 3.0}]}

## Einzelstueck oder fester Fund der Geschichte. Funde nennen am Ende Seltenheit, Wert und Bild
static func _quelle(id: String) -> Array: return _klang(id) if id.begins_with("siebenklang_") else EINZEL[id] if EINZEL.has(id) else Dinge.FUNDE[id]
static func gibt_es(id: String) -> bool: return id.begins_with("siebenklang_") or EINZEL.has(id) or Dinge.FUNDE.has(id) or Dinge.JE_WAFFE.has(id)
## Der Siebenklang waechst mit jeder Scherbe. Was die Entscheidung am Ort war, bestimmt, was dazukommt
static func _klang(id: String) -> Array:
	var q := id.split("_"); var a := int(q[1]); var b := int(q[2]); var c := int(q[3]); var n := a + b + c; var w := {"gespuer": 1}
	if a > 0: w["waffe"] = a * 4; w["zauber"] = a * 4
	if b > 0: w["leben_p"] = b * 4; w["schutz"] = b * 2
	if c > 0: w["abkling"] = c * 3; w["heilung"] = c * 5
	return ["Siebenklang, %s" % ["eine Scherbe", "zwei Scherben", "drei Scherben", "vier Scherben", "fünf Scherben", "sechs Scherben", "vollständig"][clampi(n - 1, 0, 6)], "relikt", "", 0, mini(1 + n, 5), 0, w, {"bei": [{"bei": "treffer", "chance": 0.10 + 0.02 * n, "icd": 6.0 - 0.4 * n, "welle": {"dmg": 0.45 + 0.09 * n, "r": 2.6 + 0.18 * n, "farbe": Color(1.0, 0.76, 0.40)}}]}, ["Sie zeigt aufs Meer, egal, wie du sie hinlegst.", "Zwei antworten einander. Es klingt nach einem Streit, den beide mögen.", "Drei. Man könnte es fast eine Melodie nennen.", "Vier. In der Mitte ist eine Lücke, und sie klingt auch.", "Fünf. Nachts hörst du, was fehlt.", "Sechs. Jetzt hörst du die Richtung.", "Sieben. Es ist kein Lied. Es ist eine Frage."][clampi(n - 1, 0, 6)], 3, 60 + 20 * n, "glockensplitter"]
## Manche Funde gibt es je Waffe der Hauptfigur: "bente" wird zu "bente_klinge"
static func fuer_held(id: String, h: Hero) -> String: return Dinge.JE_WAFFE[id][h.waffentyp()] if Dinge.JE_WAFFE.has(id) else id
static func einzel(id: String) -> Dictionary:
	var e := _quelle(id)
	var it := {"einzel": id, "name": e[0], "slot": e[1], "typ": e[2], "basis": "", "haende": e[3], "tier": e[4], "rar": e[9] if e.size() > 9 else 3, "wert": e[10] if e.size() > 10 else 60, "spanne": [], "ruest": 0, "eigen": (e[6] as Dictionary).duplicate(), "werte": []}
	if e[5] is Array: it.spanne = (e[5] as Array).duplicate()
	else: it.ruest = e[5]
	return rechne(it)
static func spruch(it: Dictionary) -> String: return _quelle(it.einzel)[8] if it.has("einzel") else ""
## Ausloeser, Boni gegen Zustaende und Sonderregeln eines Gegenstands
static func extra(it: Dictionary) -> Dictionary:
	var o := {"bei": [], "gegen": [], "regel": []}
	if it.has("einzel"): _sammle(o, _quelle(it.einzel)[7])
	for w: Dictionary in it.get("werte", []): if w.has("extra"): _sammle(o, w.extra)
	return o
static func _sammle(o: Dictionary, x: Dictionary) -> void:
	o.bei.append_array(x.get("bei", [])); o.gegen.append_array(x.get("gegen", []))
	if x.has("regel"): o.regel.append(x.regel)

## Bild ohne Ordner. Alte Gegenstaende ohne Grundtyp nehmen ihren ersten Namensteil.
static func bild(it: Dictionary) -> String:
	if it.has("einzel"): return it.einzel if EINZEL.has(it.einzel) else _quelle(it.einzel)[11]
	return Dinge.BASIS[it.basis].bild if Dinge.BASIS.has(it.get("basis", "")) else Dinge.id_von(str(it.get("name", "")).get_slice(" ", 0))

# --- Wuerfeln ---
static func seltenheit(wurf: float, fund: float, boss: bool) -> int:
	var f := 1.0 + fund / 100.0 + (2.0 if boss else 0.0)
	return 3 if wurf < 0.012 * f else (2 if wurf < 0.12 * f else (1 if wurf < 0.5 * f else 0))
## Stufe des Grundtyps zur Stufe der Gruppe
static func tier_fuer(rng: RandomNumberGenerator, stufe: int) -> int: return clampi(roundi(stufe * 0.8 + rng.randf_range(-0.9, 0.7)), 1, 5)

## typen = Waffentypen und Nebenhandtypen der Gruppe (State.waffentypen), damit Waffen auch jemand tragen kann. nicht = Arten, die nicht vorkommen sollen
static func wuerfle(rng: RandomNumberGenerator, stufe: int, typen: Array, fund := 0.0, boss := false, haben: Array = [], nicht: Array = []) -> Dictionary:
	var rar := seltenheit(rng.randf(), fund, boss)
	if rar == 3:
		var frei := EINZEL.keys().filter(func(k: String) -> bool: return not k in haben and not EINZEL[k][1] in nicht and (EINZEL[k][2] == "" or EINZEL[k][2] in typen))
		if not frei.is_empty(): return einzel(frei[rng.randi() % frei.size()])
		rar = 2
	var li := {}; var sum := 0
	for s: String in HAEUFIG: if not s in nicht and (not s in ["waffe", "nebenhand"] or typen.any(func(t: String) -> bool: return slot_von(t) == s)): li[s] = HAEUFIG[s]; sum += int(HAEUFIG[s])
	var w := rng.randi() % maxi(sum, 1); var slot := ""
	for s: String in li: slot = s; w -= int(li[s]); if w < 0: break
	var typ := ""
	if slot in ["waffe", "nebenhand"]: var tl := typen.filter(func(t: String) -> bool: return slot_von(t) == slot); typ = tl[rng.randi() % tl.size()]
	var tier := tier_fuer(rng, stufe); var b := Dinge.BASIS.keys().filter(func(k: String) -> bool: return Dinge.BASIS[k].slot == slot and Dinge.BASIS[k].typ == typ and Dinge.BASIS[k].tier == tier)
	return schmiede(rng, b[rng.randi() % b.size()], rar)
static func slot_von(typ: String) -> String: return "nebenhand" if typ in ["schild", "fokus", "laterne", "netz"] else "waffe"

## Schlichtes Stueck ohne Zusatzwerte, alles in der Mitte der Spanne
static func schlicht(id: String) -> Dictionary:
	var b: Dictionary = Dinge.BASIS[id]; var it := _grund(b); it.wert = _wert(0, b.tier)
	if b.has("spannen"): it.spanne = b.spannen.map(func(q: Array) -> int: return roundi((q[0] + q[1]) * 0.5))
	if b.has("ruest"): it.ruest = roundi((b.ruest[0] + b.ruest[1]) * 0.5)
	return rechne(it)
static func _grund(b: Dictionary) -> Dictionary: return {"name": b.name, "slot": b.slot, "typ": b.typ, "basis": b.id, "haende": b.haende, "tier": b.tier, "rar": 0, "wert": 0, "spanne": [], "ruest": 0, "eigen": b.eigen.duplicate(), "werte": []}
static func _wert(rar: int, tier: int) -> int: return 2 + rar * 8 + tier * 3

static func schmiede(rng: RandomNumberGenerator, id: String, rar: int) -> Dictionary:
	var b: Dictionary = Dinge.BASIS[id]; var it := _grund(b); it.rar = rar; it.wert = _wert(rar, b.tier)
	if b.has("spannen"): it.spanne = b.spannen.map(func(q: Array) -> int: return rng.randi_range(q[0], q[1]))
	if b.has("ruest"): it.ruest = rng.randi_range(b.ruest[0], b.ruest[1])
	var offen: Array = [[["p", "s"][rng.randi() % 2]] if rng.randf() < 0.5 else [], ["p", "s"], ["p", "s", ["p", "s"][rng.randi() % 2]] + (["p", "s"] if rng.randf() < 0.35 else [])][rar]
	if offen.count("p") > 2: offen.erase("p")
	if offen.count("s") > 2: offen.erase("s")
	var vorn := ""; var hinten := ""; var belegt := []
	if "p" in offen and rng.randf() < [0.0, 0.13, 0.28][rar]:
		var bu := Dinge.BUERDEN.keys().filter(func(k: String) -> bool: return _geht(Dinge.BUERDEN[k][1], it))
		if not bu.is_empty():
			var q: Array = Dinge.BUERDEN[bu[rng.randi() % bu.size()]]; var s := _stufe(rng, b.tier); offen.erase("p"); vorn = q[0]; belegt = [q[2], q[4]]
			it.werte.append(eintrag(rng, q[2], "praefix", q[3][s - 1], s, _vorlage(q[2]))); it.werte.append(eintrag(rng, q[4], "buerde", q[5][s - 1], s))
	for a: String in offen:
		var pool := Dinge.AFFIX.keys().filter(func(k: String) -> bool: return Dinge.AFFIX[k][0] == a and not Dinge.AFFIX[k][1] in belegt and _geht(Dinge.AFFIX[k][3], it))
		if pool.is_empty(): continue
		var q: Array = Dinge.AFFIX[pool[rng.randi() % pool.size()]]; var s := _stufe(rng, b.tier); belegt.append(q[1])
		it.werte.append(eintrag(rng, q[1], "praefix" if a == "p" else "suffix", q[4][s - 1], s, q[5] if q.size() > 5 else {}))
		if a == "p" and vorn == "": vorn = q[2]
		if a == "s" and hinten == "": hinten = q[2]
	if rar > 0: it.name = ((vorn + {"m": "er ", "f": "e ", "n": "es ", "p": "e "}[b.genus]) if vorn != "" else "") + b.name + (" " + hinten if hinten != "" else "")
	return rechne(it)
static func _geht(wo: Array, it: Dictionary) -> bool: return it.slot in wo or it.typ in wo
static func _stufe(rng: RandomNumberGenerator, tier: int) -> int: return clampi(tier - int([0, 0, 1, 1, 2][rng.randi() % 5]), 1, 5)
static func _vorlage(k: String) -> Dictionary:
	if Dinge.BUERDEN_X.has(k): return Dinge.BUERDEN_X[k]
	return Dinge.AFFIX[k][5] if Dinge.AFFIX.has(k) and Dinge.AFFIX[k].size() > 5 else {}

## Ein gewuerfelter Wert. Ganze Spannen ergeben ganze Zahlen, die anderen Zehntel. Buerden zaehlen negativ.
static func eintrag(rng: RandomNumberGenerator, k: String, art: String, sp: Array, stufe: int, vorlage := {}) -> Dictionary:
	var ganz: bool = sp.all(func(x: Variant) -> bool: return is_equal_approx(float(x), roundf(float(x)))); var v: float = rng.randi_range(int(sp[0]), int(sp[1])) if ganz else clampf(snappedf(rng.randf_range(sp[0], sp[1]), 0.1), sp[0], sp[1])
	var o := {"k": k, "v": v, "min": sp[0], "max": sp[1], "stufe": stufe, "art": art}
	if art == "buerde": o.v = -v; o.min = -sp[1]; o.max = -sp[0]
	if not vorlage.is_empty(): o["extra"] = _fuelle(vorlage, v)
	return o
static func _fuelle(q: Dictionary, v: float) -> Dictionary:
	if q.has("gegen"): return {"gegen": [[q.gegen, v]]}
	if q.has("regel"): return {"regel": q.regel}
	var t: Dictionary = q.bei.duplicate(true)
	match q.feld:
		"chance": t["chance"] = v / 100.0
		"welle", "lache": t[q.feld]["dmg"] = v / 100.0
		"buff": for k: String in t.buff.mods: t.buff.mods[k] = v
		_: t[q.feld] = v
	return {"bei": [t]}

## Alle festen Werte zusammengezaehlt nach mods. Nach jeder Aenderung am Gegenstand aufrufen.
static func rechne(it: Dictionary) -> Dictionary:
	var m := {}
	if float(it.ruest) != 0.0: m["ruestung"] = float(it.ruest)
	for k: String in it.eigen: m[k] = m.get(k, 0.0) + float(it.eigen[k])
	for w: Dictionary in it.werte: if not w.has("extra"): m[w.k] = snappedf(m.get(w.k, 0.0) + float(w.v), 0.01)
	it["mods"] = m; return it

# --- Anzeige ---
static func _bis(a: float, b: float) -> String: return "" if is_equal_approx(a, b) else "%s–%s" % [Texts.zahl(minf(absf(a), absf(b))), Texts.zahl(maxf(absf(a), absf(b)))]
static func _extratext(x: Dictionary) -> PackedStringArray:
	var o := PackedStringArray()
	for g: Array in x.get("gegen", []): o.append(Texts.gegen(g))
	for t: Dictionary in x.get("bei", []): o.append(Texts.trigger(t))
	for r: String in ([x.regel] if x.get("regel", []) is String else x.get("regel", [])): o.append(Texts.REGEL[r])
	return o
## Zeilen fuer die Anzeige: {text, art, stufe, spanne}
static func zeilen(it: Dictionary) -> Array[Dictionary]:
	var o: Array[Dictionary] = []; var b: Dictionary = Dinge.BASIS.get(it.get("basis", ""), {}); var t := int(it.get("tier", 1))
	if it.spanne.size() == 2: o.append({"text": "Schaden %s–%s" % [Texts.zahl(it.spanne[0]), Texts.zahl(it.spanne[1])], "art": "spanne", "stufe": t, "spanne": "%s, %s" % [_bis(b.spannen[0][0], b.spannen[0][1]), _bis(b.spannen[1][0], b.spannen[1][1])] if b.has("spannen") else ""})
	if float(it.ruest) != 0.0: o.append({"text": "Rüstung %s" % Texts.zahl(it.ruest), "art": "spanne", "stufe": t, "spanne": _bis(b.ruest[0], b.ruest[1]) if b.has("ruest") else ""})
	for s: String in Texts.mods(it.eigen): o.append({"text": s, "art": "eigen", "stufe": t, "spanne": ""})
	for a: String in ["praefix", "suffix", "buerde"]: for w: Dictionary in it.werte: if w.art == a: o.append({"text": " ".join(_extratext(w.extra)) if w.has("extra") else Texts.mod(w.k, w.v), "art": a, "stufe": int(w.stufe), "spanne": _bis(w.min, w.max)})
	if it.has("einzel"): for s: String in _extratext(_quelle(it.einzel)[7]): o.append({"text": s, "art": "wirkung", "stufe": t, "spanne": ""})
	return o
static func text(it: Dictionary) -> PackedStringArray: return PackedStringArray(zeilen(it).map(func(z: Dictionary) -> String: return z.text))
## Unterzeile: Seltenheit, Art, Stufe
static func artname(it: Dictionary) -> String:
	var n: String = TYP_NAME.get(it.typ, SLOT_NAME[it.slot])
	return "%s, %s%s, Stufe %s" % [RAR[int(it.rar)], n, "" if int(it.haende) == 0 else (" einhändig" if int(it.haende) == 1 else " zweihändig"), ROEMISCH[int(it.tier)]]

# --- Anlegen ---
static func darf(h: Hero) -> Array: return DARF[h.klasse][0] + DARF[h.klasse][1]
## Plaetze, an denen diese Figur den Gegenstand tragen kann
static func plaetze(it: Dictionary, h: Hero) -> Array:
	var d: Array = DARF[h.klasse]
	match it.slot:
		"waffe": return [] if not it.typ in d[0] else (["haupthand", "nebenhand"] if int(it.haende) == 1 and d[2] else ["haupthand"])
		"nebenhand": return ["nebenhand"] if it.typ in d[1] else []
		"ring": return ["ring1", "ring2"]
	return [it.slot]
static func passt(it: Dictionary, h: Hero) -> bool: return not plaetze(it, h).is_empty()
## Platz ohne ausdruecklichen Wunsch: der erste freie, sonst der erste. "" = passt nicht
static func platz_fuer(it: Dictionary, h: Hero) -> String:
	var p := plaetze(it, h); if p.is_empty(): return ""
	for s: String in p: if not h.ausr.has(s) and not (s == "nebenhand" and int(h.ausr.get("haupthand", {}).get("haende", 1)) == 2): return s
	return p[0]

## Vergleich durch Anprobe auf einer Kopie: [{name, vorher, nachher, besser, gleich}]. Kampfwerte immer, andere Werte nur bei Aenderung. alt = getragenes Stueck, das ersetzt wird, leer = freier Platz
static func vergleich(neu: Dictionary, alt: Dictionary, h: Hero) -> Array:
	var platz := platz_fuer(neu, h); if platz == "": return []
	if not alt.is_empty(): for s: String in plaetze(neu, h): if is_same(h.ausr.get(s, {}), alt): platz = s
	var k := h.kopie(); k.lege_an(neu, platz); var a := h.blatt(); var b := k.blatt(); var o := []
	var dazu := func(n: String, x: float, y: float, vorher: String, nachher: String) -> void: o.append({"name": n, "vorher": vorher, "nachher": nachher, "besser": y > x and vorher != nachher, "gleich": vorher == nachher})
	dazu.call("Leben", a.hp, b.hp, Texts.zahl(a.hp), Texts.zahl(b.hp)); dazu.call("Schaden", a.base, b.base, "%d–%d" % [roundi(a.base_min), roundi(a.base_max)], "%d–%d" % [roundi(b.base_min), roundi(b.base_max)])
	dazu.call("Rüstung", a.armor, b.armor, Texts.zahl(a.armor), Texts.zahl(b.armor)); dazu.call("Haltung", a.poise, b.poise, Texts.zahl(a.poise), Texts.zahl(b.poise))
	dazu.call("Kritische Treffer", h.mod("krit"), k.mod("krit"), Texts.zahl(8.0 + h.mod("krit")) + " %", Texts.zahl(8.0 + k.mod("krit")) + " %"); dazu.call("Tempo", a.speed, b.speed, Texts.zahl(a.speed), Texts.zahl(b.speed))
	var alle := h.mods().duplicate(); alle.merge(k.mods())
	for m: String in alle:
		if m in ["leben", "leben_p", "ruestung", "haltung_p", "krit", "tempo", "grund", "waffe"] or m in SkillTree.ATTR or is_equal_approx(h.mod(m), k.mod(m)): continue
		dazu.call("Schadensbonus" if m == "schaden" else Texts.modname(m), h.mod(m), k.mod(m), Texts.modwert(m, h.mod(m)), Texts.modwert(m, k.mod(m)))
	# Kraft, Gewandtheit und Geist heben viele Schadensarten gleich: eine Zeile statt sieben
	var gr := {}
	for m: String in alle: if m.begins_with("s_") and not is_equal_approx(h.mod(m), k.mod(m)): var d := snappedf(k.mod(m) - h.mod(m), 0.01); gr[d] = gr.get(d, []) + [m]
	for d: float in gr:
		var l: Array = gr[d]; if l.size() < 5: continue
		var namen := l.map(func(m: String) -> String: return Texts.modname(m)); var za := "s_feuer" in l or "s_frost" in l; var wa := "s_klinge" in l or "s_wucht" in l
		o = o.filter(func(q: Dictionary) -> bool: return not q.name in namen); o.append({"name": "Schaden aller Arten" if za and wa else ("Schaden aller Zauber" if za else "Schaden aller Waffen"), "vorher": "0 %", "nachher": Texts.modwert(l[0], d), "besser": d > 0.0, "gleich": false})
	return o

# --- Alte Spielstaende ---
## Version 2: Talisman wird Relikt, wucht wird Schadensspanne, die alten Werte bleiben und bekommen Stufe und Spanne.
static func wandle(it: Dictionary) -> Dictionary:
	if it.is_empty() or it.has("werte"): return it
	if it.has("einzel") and EINZEL.has(it.einzel): return einzel(it.einzel)
	var slot: String = {"talisman": "relikt"}.get(it.get("slot", ""), it.get("slot", "relikt")); var rar := int(it.get("rar", 0)); var id := Dinge.id_von(str(it.name).get_slice(" ", 0)); id = {"schmugglerdolche": "schmugglerdolch"}.get(id, id)
	var b: Dictionary = Dinge.BASIS.get(id, {}); var tier := clampi(roundi((float(it.get("wert", 4)) - 4.0 - rar * 9.0) * 0.5 * 0.8), 1, 5); var w := float(it.get("wucht", 0.0)); var typ: String = it.get("typ", "")
	var o := {"name": it.name, "slot": slot, "typ": typ, "basis": id if not b.is_empty() else "", "haende": int(b.get("haende", 2 if typ in ["stab", "harpune"] else 1)) if slot == "waffe" else 0, "tier": tier, "rar": rar, "wert": int(it.get("wert", 4)), "spanne": [], "ruest": 0, "eigen": {}, "werte": []}
	if slot == "waffe": o.spanne = [maxi(roundi((Hero.WAFFENTEIL + w) * 0.75), 1), roundi((Hero.WAFFENTEIL + w) * 1.25)]
	for k: String in it.get("mods", {}):
		var v := float(it.mods[k])
		if k == "ruestung" and slot == "ruestung": o.ruest = roundi(v); continue
		var a: Array = Dinge.AFFIX.get(k, []); var s := 1
		if a.is_empty(): o.eigen[k] = v; continue
		for i in 5: if v >= float(a[4][i][0]): s = i + 1
		o.werte.append({"k": k, "v": v, "min": minf(a[4][s - 1][0], v), "max": maxf(a[4][s - 1][1], v), "stufe": s, "art": "praefix" if a[0] == "p" else "suffix"})
	return rechne(o)
