class_name Effects
## Wirkungen, die Baum, Beute und Faehigkeiten gemeinsam nutzen: Ausloeser, Druckwellen, Heilung.
static func fire(who: Actor, bei: String, tags: Array = [], ziel: Actor = null) -> void:
	if who.hero == null: return
	for t: Dictionary in who.hero.extra().bei:
		if t.bei != bei or (t.has("tag") and not t.tag in tags): continue
		if t.has("wenn") and (ziel == null or not ziel.hat(t.wenn)): continue
		if t.has("icd"):
			if who.icd.get(t, 0.0) > 0.0: continue
		if t.has("chance") and randf() > float(t.chance): continue
		if t.has("icd"): who.icd[t] = float(t.icd)
		_tun(who, t, ziel)

static func _tun(who: Actor, t: Dictionary, ziel: Actor) -> void:
	var wen: Array = [who]
	match t.get("wen", ""):
		"gruppe": wen = who.friends()
		"ziel": wen = [ziel] if ziel else []
	if t.has("status") and ziel and not ziel.is_dead(): ziel.setze(t.status[0], float(t.status[1]) * who.dauer(), who)
	for a: Actor in wen:
		if t.has("kraft"): a.power = minf(a.power + float(t.kraft), 100.0)
		if t.has("heil"): a.heile(a.max_hp * float(t.heil) / 100.0, null)
		if t.has("schild"): a.schild_auf(a.max_hp * float(t.schild) / 100.0)
		if t.has("cd"): a.lade(t.cd[0], float(t.cd[1]))
	if t.has("buff"):
		var bw: Array = who.friends() if t.buff.get("wen", "") == "gruppe" else ([ziel] if t.buff.get("wen", "") == "ziel" and ziel else [who])
		for a: Actor in bw: a.staerke("t%d" % hash(t), t.buff.mods, float(t.buff.t) * who.dauer())
	if t.has("lache"): lache.call_deferred(who, who.global_position, t.lache)
	if t.has("welle"): welle(who, ziel.global_position if ziel and t.bei != "getroffen" and t.bei != "einsatz" else who.global_position, t.welle)

## Flaeche am Boden, die eine Weile weiter schadet. Wie die Druckwelle ohne eigene Treffer-Ausloeser.
static func lache(who: Actor, at: Vector3, l: Dictionary) -> void:
	if not is_instance_valid(who) or not who.is_inside_tree(): return
	var a := {"proc": true, "tags": [l.tag], "kind": "zone", "radius": float(l.r), "t": float(l.t), "takt": 0.5}
	if l.has("status"): a["status"] = l.status
	var z := Zone.new(); z.setup(who, a, {"dmg": float(l.dmg) * maxf(1.0 + (who.mod("schaden") + who.mod("s_" + str(l.tag))) / 100.0, 0.2), "poise": 0.0, "push": 0.0, "color": Texts.STATUS_FARBE.get("brand" if l.tag == "feuer" else str(l.tag), Color(0.5, 0.8, 1.0))}, at); who.get_parent().add_child(z)

## Zusaetze aus dem Ausbau. Der Schaden ist schon fertig gerechnet, eigene Ausloeser haben sie nie.
static func feld(who: Actor, at: Vector3, a: Dictionary, col: Color) -> void:
	if not who.is_inside_tree(): return
	var l: Dictionary = a.feld; var x := {"proc": true, "tags": a.get("tags", []), "kind": "zone", "radius": float(l.r), "t": float(l.t), "takt": 0.5}
	for k: String in ["status", "heil", "folgt"]: if l.has(k): x[k] = l[k]
	var z := Zone.new(); z.setup(who, x, {"dmg": float(l.get("dmg", 0.0)), "poise": 0.0, "push": 0.0, "color": Texts.STATUS_FARBE[l.status[0]] if l.has("status") else col}, at); who.get_parent().add_child(z)
static func knall(who: Actor, at: Vector3, a: Dictionary, col: Color) -> void:
	if not who.is_inside_tree(): return
	var k: Dictionary = a.knall; Fx.ring(who.get_parent(), at, k.r, col); Sfx.play("wucht", at); if who.brain is PlayerBrain: Game.shake = maxf(Game.shake, 0.3)
	for e: Actor in who.foes(): if e.flach(at) <= float(k.r) + e.radius(): e.take_hit(who, {"proc": true, "tags": a.get("tags", []), "kind": "burst"}, {"dmg": float(k.dmg), "poise": 18.0, "push": float(k.push), "heavy": true})
## Reisst Gegner zu einem Punkt. Die Staerke richtet sich nach der Entfernung, damit niemand darueber hinausschiesst
static func ziehe(who: Actor, at: Vector3, r: float) -> void:
	for e: Actor in who.foes():
		var to := at - e.global_position; to.y = 0.0; var l := to.length()
		if l > r + e.radius() or l < 1.0: continue
		e._push = to / l * minf(sqrt(44.0 * (l - 0.8)), 15.0) * (0.25 if e.d.get("boss", false) else 1.0)

## Druckwelle aus einem Ausloeser. Loest selbst keine weiteren Treffer-Ausloeser aus.
static func welle(who: Actor, at: Vector3, w: Dictionary) -> void:
	var c: Color = w.get("farbe", Color(1, 0.8, 0.5))
	Fx.ring(who.get_parent(), at, w.r, c)
	var a := {"proc": true, "tags": [], "kind": "burst"}
	if w.has("status"): a["status"] = w.status
	var st := {"dmg": float(w.dmg) * maxf(1.0 + who.mod("schaden") / 100.0, 0.2), "poise": 12.0, "push": 2.5}
	for e: Actor in who.foes(): if e.flach(at) <= float(w.r) + e.radius(): e.take_hit(who, a, st)
