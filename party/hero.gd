class_name Hero
extends RefCounted
## Fortschritt einer Figur: Stufe, Attribute, Baum, Ausruestung, Belegung, KI. Rechnet daraus die Kampfwerte.
const SLOTS := ["attack", "core", "skill1", "skill2", "skill3", "ult"]
var unit := ""
var klasse := ""
var name := ""
var gestalt := ""                   # "" oder "w": Aussehen der Hauptfigur
var portraet := ""                  # frei gewaehltes Bild, leer = das der Klasse
var haar := -1                      # Haar- und Kleiderfarbe aus Gestalt, -1 = wie gemalt
var stoff := -1
var xp := 0
var bonus_punkte := 0
var attr := {}
var attr_frei := 0
var umbau := 0                      # 1 = Werte duerfen einmal neu verteilt werden (Stand aus 3.0.0), 2 = schon angefangen
var baum: Array = [SkillTree.MITTE]
var ausbau := {}                    # Faehigkeit -> [Knoten] in ihrem eigenen kleinen Baum
var belegung := {}
var ausr := {}
var verhalten := "aggressiv"
var regeln: Array = []
var nur_befehl: Array = []         # Plaetze, die der Gefaehrte nie von sich aus nutzt
var hp_anteil := 1.0
const WAFFENTEIL := 6.0            # so viel vom Grundschaden einer Figur steckt in ihrer Waffe
const FAUST := [2.0, 4.0]
var _m := {}
var _extra := {"bei": [], "gegen": [], "regel": {}}
var _alt := true

static func neu(u: String, k := "") -> Hero:
	var h := Hero.new(); h.unit = u
	var g: Dictionary = Abilities.GEFAEHRTEN.get(u, {})
	h.klasse = k if k != "" else g.klasse
	h.name = Abilities.UNITS[u].name
	h.attr = (g.attr if not g.is_empty() else Abilities.KLASSEN[h.klasse].attr).duplicate()
	h.verhalten = Abilities.UNITS[u].ai
	var s := h.start_slots(); h.belegung = {"attack": s.attack, "core": s.core}
	return h

## Die Hauptfigur richtet sich nach ihrer Klasse, Gefaehrten bringen eigene Werte, Eigenheiten und meist einen eigenen Baum mit
func _wesen() -> Dictionary: return Abilities.KLASSEN[klasse] if unit == "held" else Abilities.GEFAEHRTEN[unit]
func grund_attr() -> Dictionary: return _wesen().attr
func grund() -> Dictionary: return Abilities.KLASSEN[klasse] if unit == "held" else Abilities.UNITS[unit]
func titel() -> String: return Abilities.klassenname(klasse, gestalt) if unit == "held" else str(_wesen().titel)
## [Eigenheit, Kehrseite], jede als [Name, Text, Boni, Zusatz]. Gefaehrten haben nur eine Eigenheit
func eigenheiten() -> Array:
	var w := _wesen(); var l := ["eigenheit", "kehrseite"].filter(func(q: String) -> bool: return w.has(q)).map(func(q: String) -> Array: return w[q])
	if ring_verliehen(): l.append(["Was allen gehört", "Seit Treib ist dein zweiter Ring immer gerade bei jemand anderem. Er wirkt bei dir nicht.", {}, {}])
	return l
## Name des Portraets. Klassen ohne eigenes Gemaelde leihen sich eins
func bild() -> String:
	if portraet != "": return portraet
	var l := str(grund().look) + ("_" + gestalt if gestalt != "" else ""); return l if Stil.gibt("portraet/" + l) else Gestalt.ersatz(klasse, gestalt)
## Sichtbare Teile der Figur: Ausruestung und gewaehlte Farben
func tracht() -> Dictionary:
	var t := Tracht.teile(ausr); if haar >= 0: t["_haar"] = Gestalt.HAAR[haar][1]
	if stoff >= 0: t["_stoff"] = Gestalt.STOFF[stoff][1]
	elif unit == "held" and not Materials.kulisse and Gestalt.UEBLICH.has(klasse): t["_stoff"] = Gestalt.STOFF[Gestalt.UEBLICH[klasse]][1]
	return t
func start_slots() -> Dictionary: return grund().slots
func waffentyp() -> String: return _wesen().waffe
func vorschlag() -> Array: return _wesen().vorschlag
func baum_id() -> String: return klasse if unit == "held" else str(_wesen().get("baum", klasse))
func tree() -> SkillTree: return SkillTree.fuer(baum_id())

## Verteilt die Startpunkte nach Vorschlag
func starte_mit_vorschlag() -> void:
	for s: String in vorschlag(): nimm(tree().knoten_mit(s))

static func schwellen() -> Array: return Kapitel.wert("schwellen")
static func stufe_bei(e: int) -> int:
	var l := schwellen(); var s := 1
	for i in l.size(): if e >= l[i]: s = i + 1
	return s
func stufe() -> int: return stufe_bei(xp)
func fortschritt() -> float:
	var s := stufe(); var l := schwellen(); if s >= l.size(): return 1.0
	return float(xp - l[s - 1]) / (l[s] - l[s - 1])
## Eine Stufe bringt mehrere Baumpunkte, gleichmaessig ueber den Weg zu ihr verteilt.
func punkte_gesamt() -> int:
	var s := stufe(); var je: int = Kapitel.wert("je_stufe")
	var bis: int = Kapitel.wert("bis"); if s >= bis: return int(Kapitel.wert("start")) + (bis - 1) * je + bonus_punkte   # danach kommt keine Kraft mehr aus dem Baum
	return int(Kapitel.wert("start")) + (s - 1) * je + (0 if s >= schwellen().size() else floori(fortschritt() * je + 0.0001)) + bonus_punkte
func punkte_frei() -> int: return punkte_gesamt() - (baum.size() - 1) - ausbau_kosten()

func gib_xp(n: int) -> Dictionary:
	var s := stufe(); var p := punkte_gesamt()
	xp = mini(xp + n, schwellen()[-1]); attr_frei += stufe() - s; _alt = true
	return {"stufen": stufe() - s, "punkte": punkte_gesamt() - p}

func gelernt(b: Array = baum) -> int: return b.filter(func(id: String) -> bool: return tree().nodes[id].skill != "").size()
## Warum das Kapitel einen Knoten noch nicht hergibt: "nebel" (zu weit draussen), "platz" (kein offener Platz fuer die Faehigkeit) oder leer
func gesperrt(id: String) -> String:
	var t := tree(); if int(t.nodes[id].tiefe) > int(Kapitel.wert("tiefe")): return "nebel"
	if id in baum: return ""
	var w := t.weg(baum, id); if w.any(func(k: String) -> bool: return int(t.nodes[k].tiefe) > int(Kapitel.wert("tiefe"))): return "nebel"
	return "platz" if Kapitel.offen() < Kapitel.PLAETZE.size() and gelernt(w) > 0 and gelernt(baum + w) > Kapitel.offen() else ""

func nimm(id: String) -> bool:
	var t := tree(); var w := t.weg(baum, id)
	if w.is_empty() or w.size() > punkte_frei() or gesperrt(id) != "": return false
	var probe := baum + w
	if not t.erfuellt(probe, id): return false
	baum = probe; _alt = true
	for k: String in w: if t.nodes[k].skill != "": _einordnen(t.nodes[k].skill)
	return true

func vergiss(id: String) -> bool:
	if not tree().darf_vergessen(baum, id): return false
	baum.erase(id); _alt = true; _aufraeumen(); return true

func vergiss_alles() -> void: baum = [SkillTree.MITTE]; ausbau = {}; _alt = true; _aufraeumen()

# --- Ausbau einzelner Faehigkeiten ---
func ausbau_von(s: String) -> Array: return ausbau.get(s, [])
func ausbau_punkte(s: String) -> int: return Ausbau.kosten(s, ausbau_von(s))
func ausbau_kosten() -> int:
	var n := 0; for s: String in ausbau: n += ausbau_punkte(s)
	return n
func baue_aus(s: String, k: String) -> bool:
	var da := ausbau_von(s); if not Kapitel.wert("ausbau") or not s in bekannt() or not Ausbau.gueltig(s, da + [k]) or Ausbau.KOSTEN[Ausbau.knoten(s)[k].ebene] > punkte_frei(): return false
	ausbau[s] = da + [k]; _alt = true; return true
func darf_abbauen(s: String, k: String) -> bool: return k in ausbau_von(s) and Ausbau.gueltig(s, ausbau_von(s).filter(func(x: String) -> bool: return x != k))
func baue_ab(s: String, k: String) -> bool:
	if not darf_abbauen(s, k): return false
	ausbau[s] = ausbau_von(s).filter(func(x: String) -> bool: return x != k); if ausbau[s].is_empty(): ausbau.erase(s)
	_alt = true; return true
func baue_alles_ab(s: String) -> void: ausbau.erase(s); _alt = true
## Uebrige Punkte in die belegten Faehigkeiten stecken, eine nach der anderen. Wahr, wenn sich etwas geaendert hat
func verteile_ausbau() -> bool:
	var neu := false
	for runde in 2: for p: String in ["core", "skill1", "attack", "ult", "skill2", "skill3"]:   # erst je eine Umwandlung, dann der Rest
		var s: String = belegung.get(p, "")
		while s != "" and (runde == 1 or Ausbau.umwandlung(s, ausbau_von(s)).is_empty()):
			var k := Ausbau.naechster(s, ausbau_von(s), punkte_frei()); if k == "" or not baue_aus(s, k): break
			neu = true
	return neu

func _einordnen(s: String) -> void:
	var p: Array = {"kern": ["core"], "fertig": ["skill1", "skill2", "skill3"], "ult": ["ult"]}[Abilities.typ(Abilities.D[s])]
	for k: String in p: if not belegung.has(k) and Kapitel.platz_offen(k): belegung[k] = s; return

func bekannt() -> Array:
	var o: Array = start_slots().values()
	for id: String in baum: if tree().nodes[id].skill != "": o.append(tree().nodes[id].skill)
	return o

func passt(slot: String, s: String) -> bool:
	return Kapitel.platz_offen(slot) and s in bekannt() and Abilities.typ(Abilities.D[s]) == {"attack": "grund", "core": "kern", "ult": "ult"}.get(slot, "fertig")

func belege(slot: String, s: String) -> bool:
	if not passt(slot, s): return false
	for k: String in belegung.keys(): if belegung[k] == s and k != slot:
		if belegung.has(slot): belegung[k] = belegung[slot]
		else: belegung.erase(k)
	belegung[slot] = s; _alt = true; return true

func _aufraeumen() -> void:
	var b := bekannt()
	for k: String in belegung.keys(): if not belegung[k] in b or not Kapitel.platz_offen(k): belegung.erase(k)
	for k: String in ["attack", "core"]: if not belegung.has(k): belegung[k] = start_slots()[k]
	for s: String in ausbau.keys(): if not s in b: ausbau.erase(s)

func geaendert() -> void: _alt = true

# --- Ausruestung ---
## Schlichte Stuecke fuer alle freien Plaetze
func starte_ausruestung() -> void:
	for id: String in Items.Dinge.START[klasse]:
		var it := Items.schlicht(id); var p := Items.plaetze(it, self); var zwei: bool = int(ausr.get("haupthand", {}).get("haende", 0)) == 2
		for s: String in p: if not ausr.has(s) and not (s == "nebenhand" and zwei) and not (int(it.haende) == 2 and ausr.has("nebenhand")): lege_an(it, s); break
## Legt an und gibt zurueck, was dafuer weichen muss: das alte Stueck, bei Zweihandwaffen auch die andere Hand.
func lege_an(it: Dictionary, wo: String) -> Array:
	if wo == "nebenhand" and it.slot == "waffe" and int(ausr.get("haupthand", {}).get("haende", 2)) == 2: wo = "haupthand"
	var weg := []; var leer := [wo]
	if wo == "haupthand" and int(it.haende) == 2: leer.append("nebenhand")
	elif wo == "nebenhand" and int(ausr.get("haupthand", {}).get("haende", 0)) == 2: leer.append("haupthand")
	for s: String in leer: if ausr.has(s): weg.append(ausr[s]); ausr.erase(s)
	ausr[wo] = it; _alt = true; return weg
## Fluechtige Kopie fuer Anproben, teilt alles ausser der Ausruestung
func kopie() -> Hero:
	var h := Hero.new()
	for k: String in ["unit", "klasse", "name", "gestalt", "portraet", "haar", "stoff", "xp", "bonus_punkte", "attr", "attr_frei", "baum", "ausbau", "belegung", "verhalten"]: h.set(k, get(k))
	h.ausr = ausr.duplicate(); return h
func kampfstil() -> String:
	var n: Dictionary = ausr.get("nebenhand", {})
	if int(ausr.get("haupthand", {}).get("haende", 0)) == 2: return "zweihand"
	if n.is_empty(): return "einhand"
	return {"schild": "schild", "fokus": "fokus", "laterne": "fokus", "netz": "netz"}.get(n.typ, "zwei_waffen" if ausr.has("haupthand") else "einhand")

## In Treib geteilt: Was du am zweiten Ring traegst, gehoert allen und wirkt bei dir nicht
func ring_verliehen() -> bool: return unit == "held" and State.flags.has("ring_allen")
func _rechne() -> void:
	if not _alt: return
	_alt = false; _m = {}; _extra = {"bei": [], "gegen": [], "regel": {}}
	var t := tree()
	for id: String in baum:
		var k: Dictionary = t.nodes[id]; _dazu(k.mods); _mehr(k.extra)
	for s: String in ausr:
		if s == "ring2" and ring_verliehen(): continue
		var it: Dictionary = ausr[s]
		if not it.is_empty(): _dazu(it.mods); _mehr(Items.extra(it))
	if ausr.has("haupthand") or ausr.has("nebenhand"): _dazu(Items.STIL[kampfstil()][1])
	for e: Array in eigenheiten(): _dazu(e[2]); _mehr(e[3])
	var a := {}
	for k: String in attr: a[k] = attr[k] + _m.get(k, 0)
	_dazu(Werte.boni(a)); for r: String in Werte.regeln(a): _extra.regel[r] = true

func _dazu(m: Dictionary) -> void: for k: String in m: _m[k] = _m.get(k, 0.0) + float(m[k])
func _mehr(x: Dictionary) -> void:
	_extra.bei.append_array(x.get("bei", [])); _extra.gegen.append_array(x.get("gegen", []))
	for r: String in ([x.regel] if x.get("regel") is String else x.get("regel", [])): _extra.regel[r] = true

func mod(k: String) -> float: _rechne(); return _m.get(k, 0.0)
func mods() -> Dictionary: _rechne(); return _m
func extra() -> Dictionary: _rechne(); return _extra
## Einen verteilten Punkt zuruecknehmen, nur beim einmaligen Umbau alter Staende
func nimm_wert(k: String) -> bool:
	if umbau == 0 or int(attr[k]) <= Werte.MIN: return false
	attr[k] -= 1; attr_frei += 1; umbau = 2; _alt = true; return true
func attribut(k: String) -> int: return int(attr[k]) + int(mod(k))

## Datenblatt fuer den Actor
func blatt() -> Dictionary:
	_rechne()
	var g := grund(); var d: Dictionary = (Abilities.UNITS[unit] as Dictionary).duplicate(true); d.merge(g, true)
	var s := float(mini(stufe(), 25) - 1) + maxi(stufe() - 25, 0) * 0.75   # ab Stufe 25 waechst nur noch wenig
	d.name = name; d.ai = verhalten
	if gestalt != "": d.look = str(d.look) + "_" + gestalt
	# Grundschaden je Hand als Spanne, base ist der Mittelwert ueber alle Haende
	var wu := []; var ma := 0.0
	for p: String in ["haupthand", "nebenhand"]: if ausr.has(p) and ausr[p].spanne.size() == 2: wu.append(ausr[p].spanne)
	if wu.is_empty(): wu = [FAUST]
	d.wuerfe = wu.map(func(q: Array) -> Array: return q.map(func(v: float) -> float: return maxf(float(g.base) - WAFFENTEIL + v * maxf(1.0 + mod("waffe") / 100.0, 0.2) + mod("grund"), 1.0) * (1.0 + 0.07 * s)))
	d.base_min = INF; d.base_max = 0.0
	for q: Array in d.wuerfe: d.base_min = minf(d.base_min, q[0]); d.base_max = maxf(d.base_max, q[1]); ma += (q[0] + q[1]) * 0.5
	d.base = ma / wu.size()
	if float(d.range) > 5.0: d.range = float(d.range) * clampf(1.0 + mod("reichweite") / 100.0, 0.5, 1.6)
	d.hp = maxf(roundf((float(g.hp) + mod("leben")) * (1.0 + 0.08 * s) * maxf(1.0 + mod("leben_p") / 100.0, 0.2)), 10.0)
	d.armor = maxf(float(g.armor) + mod("ruestung"), 0.0)
	d.poise = float(g.poise) * maxf(1.0 + mod("haltung_p") / 100.0, 0.3)
	d.speed = float(g.speed) * clampf(1.0 + mod("tempo") / 100.0, 0.5, 1.5)
	d.slots = belegung.duplicate()
	return d

const ZAUBER := ["feuer", "blitz", "licht", "wasser", "frost", "fluch", "zeit"]
## Faehigkeit mit allen festen Boni der Figur eingerechnet
## knoten = probeweise ein anderer Ausbau (Vergleich in der Ansicht)
func wirksam(id: String, knoten: Variant = null) -> Dictionary:
	_rechne()
	var a: Dictionary = Abilities.D[id].duplicate(true)
	var fl := maxf(1.0 + mod("flaeche") / 100.0, 0.4); var sch := mod("schaden")
	for t: String in a.tags: sch += mod("s_" + t)
	if a.tags.any(func(t: String) -> bool: return t in ZAUBER): sch += mod("zauber")
	var f := maxf(1.0 + sch / 100.0, 0.1) * maxf(1.0 + mod("mehr") / 100.0, 0.1); var at := clampf(1.0 + mod("angriff_tempo") / 100.0, 0.5, 2.0)
	for st: Dictionary in a.chain:
		st.dmg *= f; st.poise *= 1.0 + mod("haltungsschaden") / 100.0; st.speed *= at
	if a.has("cost"): a.cost = maxf(a.cost * (1.0 - mod("kosten") / 100.0), 5.0)
	if a.has("cd"): a.cd = a.cd / maxf(1.0 + mod("abkling") / 100.0, 0.4)
	if a.has("gain"): a.gain *= maxf(1.0 + mod("gewinn") / 100.0, 0.1)
	if a.has("radius"): a.radius *= fl
	elif a.kind in ["burst", "melee"]: a.reach *= sqrt(fl)
	if a.has("breite"): a.breite *= fl
	if a.has("platzt"): a.platzt *= fl
	if a.has("status"): a.status[1] *= maxf(1.0 + (mod("dauer") + (mod("netzhalt") if a.status[0] == "netz" else 0.0)) / 100.0, 0.2)
	if a.has("halt"): a.halt *= maxf(1.0 + mod("netzhalt") / 100.0, 0.2)
	if a.kind in ["shot", "kette", "linie", "zone"]: a.reach *= clampf(1.0 + mod("reichweite") / 100.0, 0.5, 1.6)
	if a.has("buff"): a.buff.t *= maxf(1.0 + mod("dauer") / 100.0, 0.2)
	if a.has("heil"): a.heil *= maxf(1.0 + mod("heilung") / 100.0, 0.0)
	if a.has("schild"): a.schild *= maxf(1.0 + mod("heilung") / 200.0 + mod("schilde") / 100.0, 0.2)
	if a.kind == "shot" and mod("geschosse") > 0.0: a.n = a.get("n", 1) + int(mod("geschosse")); a.streu = maxf(a.get("streu", 0.0), 9.0 * (a.n - 1))
	if a.kind == "shot" and mod("durchschlag") > 0.0: a.pierce = true
	if a.has("spruenge"): a.spruenge += int(mod("spruenge"))
	Ausbau.wende_an(a, ausbau_von(id) if knoten == null else knoten, f)
	return a

func to_dict() -> Dictionary:
	return {"unit": unit, "klasse": klasse, "name": name, "gestalt": gestalt, "portraet": portraet, "haar": haar, "stoff": stoff, "xp": xp, "bonus": bonus_punkte, "attr": attr, "attr_frei": attr_frei, "umbau": umbau, "baum": baum, "ausbau": ausbau, "belegung": belegung, "ausr": ausr, "verhalten": verhalten, "regeln": regeln, "nur_befehl": nur_befehl, "hp": hp_anteil}

static func from_dict(d: Dictionary) -> Hero:
	var h := Hero.neu(d.unit, d.klasse)
	h.name = d.name; h.gestalt = d.get("gestalt", ""); h.portraet = d.get("portraet", ""); h.haar = clampi(int(d.get("haar", -1)), -1, Gestalt.HAAR.size() - 1); h.stoff = clampi(int(d.get("stoff", -1)), -1, Gestalt.STOFF.size() - 1); h.xp = int(d.xp); h.bonus_punkte = int(d.bonus); h.attr_frei = int(d.attr_frei); h.umbau = int(d.get("umbau", 0)); h.verhalten = d.verhalten; h.regeln = d.regeln; h.nur_befehl = d.nur_befehl; h.hp_anteil = d.hp; h.ausr = d.ausr
	for k: String in d.attr: h.attr[k] = int(d.attr[k])
	# Hat sich der Baum seit dem Speichern geaendert, gibt es alle Punkte zurueck statt eines kaputten Baums.
	var b: Array = d.baum
	if h.tree().gueltig(b) and b.size() - 1 <= h.punkte_gesamt() and (Kapitel.offen() >= Kapitel.PLAETZE.size() or h.gelernt(b) <= Kapitel.offen()): h.baum = b
	# Ungueltiger Ausbau einer Faehigkeit gibt ihre Punkte zurueck, zu viele Punkte alle
	var au: Variant = d.get("ausbau", {}); if au is Dictionary: for s: Variant in au: if Kapitel.wert("ausbau") and au[s] is Array and not au[s].is_empty() and Ausbau.gueltig(str(s), au[s]): h.ausbau[str(s)] = (au[s] as Array).duplicate()
	h.belegung = d.belegung; h._alt = true; h._aufraeumen(); if h.punkte_frei() < 0: h.ausbau = {}
	return h
