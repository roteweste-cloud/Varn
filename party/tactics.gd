class_name Tactics
## Wenn-dann-Regeln der Gefaehrten. Regeln kommen vor dem allgemeinen Verhalten.
const MAX := 4
const VERHALTEN := {"aggressiv": "Sucht den Nahkampf und nutzt alles, sobald es bereit ist.", "defensiv": "Schützt andere: greift an, wer die Gruppe bedroht.", "unterstützend": "Hält Abstand, heilt früher, beendet angeschlagene Gegner."}
const WENN := {
	"immer": "Immer im Kampf", "ich_50": "Eigenes Leben unter 50 %", "freund_50": "Jemand unter 50 % Leben", "freund_30": "Jemand unter 30 % Leben", "nah_3": "3 oder mehr Gegner nah bei mir",
	"ziel_3": "3 oder mehr Gegner am Ziel", "ziel_stark": "Ziel ist ein starker Gegner", "ziel_panzer": "Ziel ist gepanzert", "ziel_stuetzer": "Ziel stärkt andere Gegner", "ziel_netz": "Ziel gefesselt", "ziel_brand": "Ziel brennt", "ziel_nass": "Ziel ist nass", "ziel_mark": "Ziel ist gezeichnet", "ziel_gift": "Ziel ist vergiftet", "ziel_blutung": "Ziel blutet", "ziel_kaelte": "Ziel ist verlangsamt", "ziel_gebrochen": "Haltung des Ziels gebrochen", "ziel_wund": "Ziel unter 35 % Leben", "kraft_80": "Kraft über 80", "held_ziel": "Ziel ist von mir festgelegt"}
const DANN := {"core": "Kernfähigkeit", "skill1": "Fähigkeit 1", "skill2": "Fähigkeit 2", "skill3": "Fähigkeit 3", "ult": "Ultimative", "rueckzug": "Zurückweichen", "trank": "Trank nehmen"}

static func gilt(w: String, me: Actor, ziel: Actor, party: Party) -> bool:
	match w:
		"immer": return true
		"ich_50": return me.hp < me.max_hp * 0.5
		"freund_50": return me.friends().any(func(f: Actor) -> bool: return f.hp < f.max_hp * 0.5)
		"freund_30": return me.friends().any(func(f: Actor) -> bool: return f.hp < f.max_hp * 0.3)
		"nah_3": return anzahl(me, me.global_position, 4.0) >= 3
		"ziel_3": return anzahl(me, ziel.global_position, 3.4) >= 3
		"ziel_stark": return ziel.d.get("boss", false)
		"ziel_panzer": return ziel.d.get("eigen", {}).has("gepanzert") and not ziel.is_broken()
		"ziel_stuetzer": return ziel.d.get("eigen", {}).has("stuetzer")
		"kraft_80": return me.power >= 80.0
		"held_ziel": return ziel == party.focus
	return ziel.hat(w.trim_prefix("ziel_"))

static func anzahl(me: Actor, p: Vector3, r: float) -> int:
	return me.foes().filter(func(e: Actor) -> bool: return e.alert and e.flach(p) < r).size()

## Schwaechstes Gruppenmitglied und sein Lebensanteil
static func schwaechster(me: Actor) -> Actor:
	var b: Actor = me
	for f: Actor in me.friends(): if f.hp / f.max_hp < b.hp / b.max_hp: b = f
	return b

## Entscheidet anhand des Hinweises einer Faehigkeit, ob sich der Einsatz lohnt.
static func lohnt(a: Dictionary, me: Actor, ziel: Actor, dist: float) -> bool:
	var stark: bool = ziel.d.get("boss", false)
	var weit := maxf(a.reach, a.get("far", 0.0)) + ziel.radius()
	var eigen: bool = a.kind in ["buff", "taunt", "heil"] or (a.kind == "burst")
	if not eigen and dist > weit: return false
	if a.kind == "burst" and dist > float(a.reach) * 0.85: return false
	var traf := anzahl(me, ziel.global_position if a.kind != "burst" else me.global_position, maxf(a.get("radius", 0.0), 3.2))
	var schwach := schwaechster(me)
	if a.has("ult"):
		if a.kind == "heil" or a.get("ki", "") == "heil": return schwach.hp < schwach.max_hp * 0.4 or me.get_tree().get_nodes_in_group("team0").any(func(f: Actor) -> bool: return f.is_dead())
		return traf >= 4 or (stark and ziel.hp > ziel.max_hp * 0.15)
	if a.has("wecken"): return false
	match a.get("ki", "immer"):
		"nah": return dist > 3.0 and dist < weit
		"nah_dran": return dist < float(a.reach) * 0.9
		"gruppe": return traf >= 2 or stark
		"schutz": return anzahl(me, me.global_position, 8.0) >= 2 or stark
		"bedroht": return anzahl(me, me.global_position, 3.5) >= 2 or me.hp < me.max_hp * 0.55
		"heil": return schwach.hp < schwach.max_hp * (0.78 if me.d.ai == "unterstützend" else 0.6)
		"buff": return anzahl(me, me.global_position, 11.0) >= 3 or stark
		"kombo": return ziel.hat(a.combo) or (a.kind == "burst" and me.foes().any(func(e: Actor) -> bool: return e.hat(a.combo) and e.flach(me.global_position) < a.reach)) or (a.has("cd") and traf >= 3)
		"ohne_status": return not ziel.hat(a.status[0]) and ziel.hp > ziel.max_hp * 0.3
	return true

## Faktor aus den Eigenschaften des Ziels: ueber 1 anfaellig, unter 1 widerstaendig. Was nicht schadet, zaehlt immer 1.
static func wirkt(a: Dictionary, ziel: Actor) -> float:
	if a.is_empty() or a.chain.all(func(s: Dictionary) -> bool: return s.dmg <= 0.0): return 1.0
	return Rules.eigen(ziel.d.get("eigen", {}), a.get("tags", []), Rules.flaechig(a), ziel.is_broken())

## Was die Gruppe gegen dieses Ziel in der Hand hat: je Figur hoechstens eine Faehigkeit [Figur, Faehigkeit, Faktor], das Beste zuerst.
static func antworten(ziel: Actor, wer: Array) -> Array:
	var e: Dictionary = ziel.d.get("eigen", {}); var o := []; var ab: float = 1.0 if e.has("gepanzert") else 1.01
	for m: Actor in wer:
		var best := []
		for s: String in Hero.SLOTS:
			var a := m.ability(s); if a.is_empty() or a.chain.all(func(x: Dictionary) -> bool: return x.dmg <= 0.0): continue
			var w := Rules.eigen(e, a.get("tags", []), Rules.flaechig(a)); if w >= ab and (best.is_empty() or w > best[2] or (w == best[2] and s != "attack" and best[3] == "attack")): best = [m, a, w, s]
		if not best.is_empty() and not m.is_dead(): o.append(best)
	o.sort_custom(func(x: Array, y: Array) -> bool: return x[2] > y[2]); return o
## Wer die Haltung am schnellsten bricht: [Figur, Faehigkeit]
static func brecher(wer: Array) -> Array:
	var o := []; var b := 0.0
	for m: Actor in wer:
		for s: String in Hero.SLOTS:
			var a := m.ability(s); if a.is_empty() or a.has("ult") or m.is_dead(): continue
			var p := 0.0; for x: Dictionary in a.chain: p = maxf(p, float(x.poise) * x.hits.size())
			if p > b: b = p; o = [m, a]
	return o
