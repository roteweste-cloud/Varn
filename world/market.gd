extends Gebiet
## Ertrunkener Markt: offener Marktplatz, dazu Salzsteg und Zollhof. Zwei Wege fuehren zum Zoellner.
const LATERNEN := [Vector3(-5.6, 0, -0.8), Vector3(3.6, 0, 4.4), Vector3(10.6, 0, -1.2)]
const LAGER := Vector3(-8.2, 0, 11.0)
const TOR := Vector3(18.6, 0, -3.0)
const BRETTER := Vector3(-10.6, 0, 13.3)
const ZOLL := Vector3(33.0, 0.3, -5.6)
var zoellner: Actor
var _welle := false
var _angesprochen := false

func _einrichten() -> void:
	id = "markt"; stille = "Der Markt schweigt"; stufe_f = 1.35
	feld = Rect2(-15, -13, 60, 37); grenze = Rect2(-13.2, -11, 54.4, 29.0)
	tore = {"": Vector3(-9.0, 0.3, 8.6)}

func hoehe(x: float, z: float) -> float:
	var h := super(x, z); var pool := Vector2(x - 11.0, (z - 7.0) * 1.15).length()   # abgesackte Ecke mit Restwasser
	return h - smoothstep(6.5, 2.5, pool) * 1.3 - smoothstep(13.6, 14.8, z) * 1.5

func _bauen() -> void:
	wasser(-0.16); nebel(3, 0.30, 62.0)
	for q: Array in [[Vector3(14, 2, -12.4), Vector3(62, 6, 1)], [Vector3(-13.9, 2, 5), Vector3(1, 6, 44)], [Vector3(3.0, 2, 13.4), Vector3(24.4, 6, 0.8)], [Vector3(-13.6, 2, 13.4), Vector3(3.0, 6, 0.8)], [Vector3(11.5, 1, 7.4), Vector3(7, 4, 6)], [Vector3(42.6, 2, 0), Vector3(1, 6, 44)]]: _solid(q[0], q[1])
	_haeuser(); _kram(); _steg(); _zollhof()
	for q: Array in [[Vector3(-7.0, 1.6, -11.45), 0.0], [Vector3(-13.4, 1.6, 3.0), 90.0], [Vector3(7.0, 1.6, -11.45), 0.0], [Vector3(26.0, 1.6, -11.45), 0.0], [Vector3(37.0, 1.6, -11.45), 0.0]]: wandlaterne(q[0], q[1], q[0].x < 30.0)

func _haeuser() -> void:
	var v := "village/"; fassade(Vector3(-12, 0, -11.6), 0.0, 13, [6]); fassade(Vector3(-13.6, 0, -10), 90.0, 11, [7]); fassade(Vector3(20, 0, -11.6), 0.0, 5); fassade(Vector3(34, 0, -11.6), 0.0, 5)
	for q: Array in [[-13.4, -11.4], [-1.0, -11.5], [1.0, -11.5], [13.0, -11.5]]:
		put(v + "Corner_Exterior_Brick", Vector3(q[0], 0, q[1]), 0, 1.0, Vector3.ZERO, false); put(v + "Corner_Exterior_Brick", Vector3(q[0], 3.0, q[1]), 0, 1.0, Vector3.ZERO, false)
	for q: Array in [[Vector3(-7.4, 1.5, -15.0), Vector3(12.0, 3.0, 6.0)], [Vector3(7.4, 1.5, -15.0), Vector3(12.0, 3.0, 6.0)], [Vector3(-17.0, 1.5, -4.2), Vector3(6.0, 3.0, 15.5)], [Vector3(-17.0, 1.5, 9.5), Vector3(6.0, 3.0, 8.0)], [Vector3(24, 1.5, -15.0), Vector3(10.0, 3.0, 6.0)], [Vector3(38.6, 1.5, -15.0), Vector3(10.0, 3.0, 6.0)]]: baukoerper(q[0], q[1])
	for q: Array in [["6x8", -10.0, 5.6, -15.4, 0], ["4x6", -4.2, 3.0, -14.9, 90], ["6x8", 5.4, 3.2, -15.2, 90], ["4x4", 11.2, 5.6, -14.6, 0], ["6x10", -17.2, 5.6, -6.2, 0], ["4x6", -16.6, 3.0, 1.0, 0], ["6x6", -17.2, 3.1, 10.0, 0], ["6x8", 23.6, 5.6, -15.4, 90], ["6x8", 38.4, 3.2, -15.2, 90]]: dach(q[0], Vector3(q[1], q[2], q[3]), q[4])
	# Truemmer im Vordergrund bleiben niedrig, damit die Sicht frei ist
	truemmer([Vector2(7.5, -9.0), Vector2(-12.0, 6.5), Vector2(4.5, 11.0)], 26); truemmer([Vector2(21.0, 9.5), Vector2(39.5, 7.0)], 14)
	for q: Array in [[-12.9, -4.0, 90], [-12.9, 2.0, 90], [-6.0, -11.2, 0], [8.0, -11.2, 0], [22.0, -11.2, 0]]: put(v + "Prop_Vine%d" % [1, 2, 4, 5][randi() % 4], Vector3(q[0], 2.6, q[1]), q[2], 1.2, Vector3.ZERO, false, {"tint": Color(0.35, 0.6, 0.5)})

func _kram() -> void:
	var p := "props/"
	put(p + "Stall_Empty", Vector3(-8.2, 0, -8.6), 8); put(p + "Stall_Empty", Vector3(-4.6, 0.02, -9.0), -6, 1.0, Vector3(0, 0, 5))
	put(p + "Stall_Cart_Empty", Vector3(-10.6, 0, 1.0), 74); put(p + "Stall_Empty", Vector3(6.6, -0.05, -7.6), -28, 1.0, Vector3(4, 0, -9))
	put("village/Prop_Wagon", Vector3(3.2, 0.05, 8.2), 118, 1.0, Vector3(0, 0, 7))
	for q: Array in [[-11.4, -9.6], [-10.7, -10.2], [-11.8, -8.7], [9.8, -9.2], [10.5, -8.6], [-12.2, 4.4], [2.0, 10.4], [17.4, 9.6]]: put(p + "Barrel", Vector3(q[0], 0, q[1]), randf() * 360, randf_range(0.95, 1.1))
	put(p + "Barrel", Vector3(-6.4, 0.3, 4.6), 40, 1.0, Vector3(90, 0, 0), false); _solid(Vector3(-6.4, 0.4, 4.9), Vector3(0.9, 0.8, 0.9))
	for q: Array in [[-6.5, -9.9, 10], [-12.4, -2.0, 30], [5.0, -9.8, -12], [11.6, -6.4, 24], [-12.6, 9.4, 50], [16.8, -7.6, 15]]: put(p + "Crate_Wooden", Vector3(q[0], 0, q[1]), q[2])
	put(p + "Crate_Wooden", Vector3(-6.3, 0.75, -9.8), 32, 0.8, Vector3.ZERO, false)
	for q: Array in [[-9.0, -8.0], [-3.6, -8.2], [5.6, -7.0], [-9.8, 1.9], [4.4, 7.4]]: put(p + ["Vase_2", "Vase_4", "Bucket_Wooden_1", "Pot_1", "Vase_Rubble_Medium"][randi() % 5], Vector3(q[0], 0.02, q[1]), randf() * 360, 1.1, Vector3.ZERO, false)
	put(p + "Rope_1", Vector3(-2.2, 0.03, 5.8), 20, 1.3, Vector3.ZERO, false); put(p + "Chain_Coil", Vector3(7.6, 0.02, -2.4), 0, 1.3, Vector3.ZERO, false)
	put(p + "Banner_1", Vector3(-3.0, 3.5, -11.3), -90, 1.25, Vector3.ZERO, false, {"tint": Color(0.16, 0.34, 0.36)}); put(p + "Banner_2", Vector3(-13.2, 3.5, -1.0), 0, 1.25, Vector3.ZERO, false, {"tint": Color(0.42, 0.24, 0.13)})
	# Salzkristalle: Wahrzeichen von Tiefvarn
	for c: Array in [[Vector3(0.4, 0, 0.2), 22, 1.25], [Vector3(8.2, -0.1, 3.6), 14, 0.9], [Vector3(-12.6, 0, 7.2), 11, 0.8], [Vector3(12.6, 0, -4.0), 16, 1.0], [Vector3(-3.6, 0, 11.6), 12, 0.8], [Vector3(40.4, 0, -8.6), 18, 1.2], [Vector3(20.6, 0, 6.4), 10, 0.8]]: _crystals(c[0], c[1], c[2])

## Salzsteg: Bohlenweg ueber dem Wasser, verbindet Lagerplatz und Zollhof
func _steg() -> void:
	bohlen(Rect2(-12.0, 13.0, 2.8, 1.8), 0.05, false); bohlen(Rect2(-12.0, 14.6, 36.6, 3.6), 0.05, true, 0.05); bohlen(Rect2(21.0, 12.6, 3.6, 2.2), 0.05, false)
	wand(Vector2(-12.4, 18.4), Vector2(25, 18.4)); wand(Vector2(24.9, 13), Vector2(24.9, 18.4)); wand(Vector2(-12.4, 13), Vector2(-12.4, 18.4)); wand(Vector2(-9.0, 14.3), Vector2(20.7, 14.3)); wand(Vector2(25.0, 13.4), Vector2(42.6, 13.4))
	var h := stoff(HOLZ, Color(0.34, 0.33, 0.29), 0.9)
	for i in 10: for z: float in [14.5, 18.3]: var x := -11.4 + i * 3.9; quader(Vector3(x, 0.1 + randf() * 0.35, z), Vector3(0.24, 2.4, 0.24), h, randf() * 40, false, Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)))
	for q: Array in [["Barrel", 2.0, 17.6], ["Crate_Wooden", 9.4, 15.2], ["Cage_Small", 16.0, 17.5]]: put("props/" + str(q[0]), Vector3(q[1], 0.05, q[2]), randf() * 360)
	pfahl(Vector3(-1.6, 0.05, 18.0), 180); pfahl(Vector3(12.8, 0.05, 18.0), 180, false, false); schiff(Vector3(6.0, -0.5, 21.6), 84, 7.0, 2.4, 1.3, 0.3, Vector3(0, 0, -14), 0.0, 1.0, Color(0.42, 0.42, 0.38), 21)

func _zollhof() -> void:
	mauer(Vector2(18.6, -12.2), Vector2(18.6, -4.9), 2.9); mauer(Vector2(18.6, -1.1), Vector2(18.6, 13.4), 2.9); var st := stoff(STEIN, Color(0.62, 0.67, 0.66)); var ei := Materials.make("MI_Trim_Metal", {"wetness": 0.6, "salt": 0.5, "tint": Color(0.80, 0.64, 0.42)})
	for z: float in [-5.0, -1.0]: quader(Vector3(18.6, 1.9, z), Vector3(1.3, 4.0, 0.9), st, 0.0, true); quader(Vector3(18.6, 4.0, z), Vector3(1.5, 0.25, 1.1), st); birne(Vector3(18.6, 4.35, z), Color(3.0, 1.8, 0.8), 0.13)
	# Gezaehlte Kisten in Reihen, Tische mit Muenzen, eine grosse Waage
	for i in 9: put("props/Crate_%s" % ("Metal" if i % 3 == 1 else "Wooden"), Vector3(21.0 + (i % 3) * 1.15, 0, -9.8 + (i / 3) * 1.15), 0, 0.95)
	for i in 6: put("props/Barrel", Vector3(38.0 + (i % 3) * 1.0, 0, 9.6 + (i / 3) * 1.0), 0, 0.95)
	for q: Array in [[27.6, -9.6, 0], [38.6, -4.0, 90]]:
		put("props/Table_Large", Vector3(q[0], 0, q[1]), q[2]); for k in 4: put("props/Coin_Pile%s" % ["", "_2"][k % 2], Vector3(q[0], 0.81, q[1]) + Vector3(k * 0.6 - 0.9, 0, 0.1).rotated(Vector3.UP, deg_to_rad(q[2])), k * 70, 1.0, Vector3.ZERO, false, {"tint": Color(1.0, 0.86, 0.55), "salt": 0.2})
	var w := Vector3(24.6, 0, 7.6); quader(w + Vector3.UP * 1.5, Vector3(0.22, 3.0, 0.22), ei, 0, true); quader(w + Vector3(0, 2.8, 0), Vector3(3.0, 0.14, 0.14), ei, 24, false, Vector3(0, 0, 9))
	for s: float in [-1.0, 1.0]: var c := w + Vector3(s * 1.35, 1.35 + s * 0.24, -s * 0.6); quader(c + Vector3.UP * 0.65, Vector3(0.03, 1.3, 0.03), ei); quader(c, Vector3(0.9, 0.07, 0.9), ei, 24)
	for q: Array in [[22.6, 2.0], [40.6, 3.0], [30.0, 11.4]]: quader(Vector3(q[0], 0.7, q[1]), Vector3(0.8, 1.5, 0.8), st, 12, true); quader(Vector3(q[0], 1.5, q[1]), Vector3(1.0, 0.16, 1.0), st, 12); birne(Vector3(q[0], 1.8, q[1]), Color(1.0, 2.5, 2.2), 0.12); _omni(Vector3(q[0], 2.1, q[1]), Color(0.36, 0.9, 0.84), 1.8, 6.0, false)
	mauer(Vector2(15.0, 13.2), Vector2(20.9, 13.2), 0.7); mauer(Vector2(25.0, 13.2), Vector2(42.4, 13.2), 0.7); mauer(Vector2(42.4, -12), Vector2(42.4, 13.2), 0.8)
	for x: float in [25.2, 36.4]: put("props/Banner_1", Vector3(x, 3.6, -11.3), -90, 1.4, Vector3.ZERO, false, {"tint": Color(0.44, 0.34, 0.14)})
	# Tor zum Archiv
	for x: float in [29.4, 33.0]: quader(Vector3(x, 2.3, -11.6), Vector3(1.1, 5.0, 1.5), st, 0.0, true)
	quader(Vector3(31.2, 4.9, -11.6), Vector3(5.0, 0.8, 1.6), st); var offen := State.erledigt("markt"); var tuer := quader(Vector3(31.2, 1.9, -12.0 if not offen else -13.4), Vector3(2.7, 4.6, 0.3), ei); tuer.name = "Archivtor"; quader(Vector3(31.2, 1.9, -14.4), Vector3(4.4, 5.0, 0.1), _fenster(false))
	_omni(Vector3(31.2, 2.0, -12.4), Color(0.34, 0.92, 0.86), 2.8 if offen else 0.6, 7.0, false); _solid(Vector3(31.2, 2, -11.9), Vector3(3.4, 5, 0.6))

func _inhalt() -> void:
	if State.quests.has("abstieg"): State.quest("abstieg", 5)
	State.quest("markt", 1); var f := State.flags
	if not "iven" in State.gruppe and not f.has("weg_iven"): _npc("iven", "iven", Vector3(-5.6, 0, 10.0), 200, "iven", "Mit dem Mönch sprechen", "Idle")
	if not "dorrin" in State.gruppe and not f.has("weg_dorrin"): _npc("dorrin", "dorrin", Vector3(0.0, 0, -10.6), 10, "dorrin", "Den Fremden ansprechen", "Idle_FoldArms")
	if not f.has("grete_gerettet") or f.has("grete_verraten"): _npc("grete", "bergerin", Vector3(14.2, 0, -8.6), 250, "grete", "Mit der Bergerin sprechen", "Crouch_Idle")
	if f.has("bente_verschont"): _npc("bente", "bente", Vector3(-11.2, 0, 10.4), 110, "bente_markt", "Mit Bente Karsk sprechen", "Idle_FoldArms")
	if f.has("bente_hilft"): f["steg_offen"] = 1
	lager(LAGER); ding(Vector3(-12.6, 0, 4.0), "Zurück ins Watt", "markt_zurueck", Callable(), 0.4)
	for i in 3:
		put("props/CandleStick_Stand", LATERNEN[i], 0, 1.25, Vector3.ZERO, false); var n := "licht%d" % (i + 1)
		if f.has(n): _flamme(LATERNEN[i])
		else: add_child(Interact.neu(LATERNEN[i], "Laterne anzünden", _anzuenden.bind(i), func() -> bool: return State.quests.get("lichter", 0) >= 1 and not State.flags.has(n)))
	var k := put("props/Chest_Wood", Vector3(5.4, 0, -10.4), 0, 1.15, Vector3.ZERO, true, {"tint": Color(0.7, 0.62, 0.5)}); k.name = "Kiste"
	ding(Vector3(5.4, 0, -9.6), "Versiegelte Kiste", "kiste", func() -> bool: return not State.erledigt("zollkiste"))
	# Uebungsglocke: beliebig viele, staerker werdende Wellen
	_glocke(Vector3(1.4, 0, 11.4)); add_child(Interact.neu(Vector3(1.4, 0, 10.8), "Glocke läuten: Gegnerwelle", _laeuten, func() -> bool: return State.erledigt("markt")))
	# Zwei Wege in den Zollhof
	var tor := Node3D.new(); tor.position = TOR; _stat.add_child(tor); var ei := StandardMaterial3D.new(); ei.albedo_color = Color(0.46, 0.33, 0.17); ei.metallic = 0.35; ei.roughness = 0.45
	for q: Array in [[Vector3(0, 1.5, -0.86), Vector3(0.22, 3.0, 1.68)], [Vector3(0, 1.5, 0.86), Vector3(0.22, 3.0, 1.68)], [Vector3(-0.14, 1.6, 0), Vector3(0.12, 0.7, 0.7)], [Vector3(0, 2.6, 0), Vector3(0.3, 0.16, 3.5)], [Vector3(0, 0.6, 0), Vector3(0.3, 0.16, 3.5)]]: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = q[1]; b.mesh = bm; b.position = q[0]; b.material_override = ei; tor.add_child(b)
	sperre("tor_offen", tor, TOR + Vector3.UP * 2, Vector3(0.9, 6, 3.6), func(n: Node3D) -> void: n.create_tween().tween_property(n, "position:y", -3.3, 1.4))
	ding(TOR + Vector3(-0.8, 0, 0), "Zolltor", "zolltor", func() -> bool: return not State.flags.has("tor_offen"), 0.4)
	var br := Node3D.new(); br.position = BRETTER; _stat.add_child(br)
	for i in 6: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(3.0, 0.3, 0.08); b.mesh = bm; b.position = Vector3(randf_range(-0.1, 0.1), 0.35 + i * 0.36, randf_range(-0.08, 0.08)); b.rotation.z = randf_range(-0.16, 0.16); b.material_override = stoff(HOLZ, Color(0.46, 0.42, 0.36), 0.8); br.add_child(b)
	sperre("steg_offen", br, BRETTER + Vector3.UP * 2, Vector3(2.9, 6, 0.8), func(n: Node3D) -> void: n.create_tween().set_parallel().tween_property(n, "rotation:x", PI * 0.49, 0.5); n.create_tween().tween_property(n, "position:y", -0.25, 0.5))
	for q: Array in [[-1.0, "steg"], [1.1, "steg_innen"]]: ding(BRETTER + Vector3(0, 0, q[0]), "Vernagelter Durchgang", q[1], func() -> bool: return not State.flags.has("steg_offen") and (party.leader().global_position.z > BRETTER.z) == (q[0] > 0.0), 0.2)
	ding(Vector3(31.2, 0, -10.6), "Tor zum Gezeitenarchiv", "archiv", Callable(), 0.6)

func _feinde() -> void:
	gruppe(0, [["ertrunkener", -2.2, 3.0], ["ertrunkener", -0.4, 4.2], ["ertrunkener", -1.6, 5.2]], 5.5)
	gruppe(3, [["salzling", -8.6, -4.4], ["salzling", -6.4, -5.8], ["salzling", -9.8, -6.0], ["ertrunkener", -7.4, -3.0]])
	gruppe(7, [["schlickfresser", 6.4, -3.2], ["salzling", 8.2, -5.0], ["salzling", 4.6, -5.4]])
	gruppe(10, [["irrlicht", 8.6, 16.6], ["ertrunkener", 4.6, 16.2], ["irrlicht", 18.4, 16.8], ["wattling", 14.8, 16.0]], 9.0)
	gruppe(14, [["buettel", 25.0, 2.6], ["salzling", 23.4, -1.6], ["irrlicht", 27.4, 5.8]], 7.0)
	if not State.flags.has(_tot(20)):
		zoellner = _spawn("zoellner", ZOLL, false, 20); zoellner.facing = PI * 1.15; zoellner.sicht = 0.0; zoellner.invuln = 9999.0; (zoellner.brain as BossBrain).phase.connect(_phase)

func _tick(_d: float) -> void:
	if State.flags.has("marke_da") and State.quests.get("marke", 0) == 1: State.quest("marke", 2)
	if zoellner and is_instance_valid(zoellner) and not zoellner.is_dead() and not zoellner.alert and not _angesprochen and not Game.talking and not _over and not party.in_fight() and party.leader().flach(ZOLL) < 8.0:
		_angesprochen = true; _rede("zoellner", null); party.redet_mit = zoellner
	if not _welle:
		for e: Actor in get_tree().get_nodes_in_group("team1"):
			if e.unit == "schlickfresser" and e.hp < e.max_hp * 0.55 and not State.flags.has(_tot(7)):
				_welle = true; Game.message.emit("Aus dem Wasser steigen Ertrunkene!", Color(0.5, 0.9, 0.85)); Sfx.play("glocke", e.global_position)
				for q: Vector3 in [Vector3(5.6, 0.2, 5.4), Vector3(6.6, 0.2, 2.2), Vector3(9.4, 0.2, 1.8)]: _spawn("ertrunkener", q, true)
				break

## Was vorher entschieden wurde, bestimmt, wie der Zoellner in den Kampf geht.
func _eintreiben() -> void:
	_schranke(true)
	var f := State.flags; zoellner.invuln = 0.0; zoellner.alert = true
	if f.has("zoll_bezahlt"): zoellner.hp *= 0.88; Game.message.emit("Quittung: Der Eingang ist bezahlt", Hud.GOLD)
	if f.has("zoll_name"): zoellner.brich(); Game.message.emit("Dein Name bringt ihn aus dem Takt", Hud.TEAL)
## Waehrend des Kampfs ist der Hof verschlossen. Wer noch draussen steht, rueckt nach.
var _schranken: Array = []
func _schranke(zu: bool) -> void:
	for n: Node in _schranken: n.queue_free()
	_schranken.clear()
	if zu:
		var l := party.leader().global_position
		for i in party.members.size():
			var f := party.members[i]; if f.global_position.x < 19.6 or f.global_position.z > 12.4: var p := _boden_nahe(Vector3(maxf(l.x, 21.5), 0, minf(l.z, 11.0)) + Vector3(0.9 * (i % 3), 0, 0.9 * (i / 3))); f.global_position = Vector3(p.x, 0.3, p.z)
		var ei := StandardMaterial3D.new(); ei.albedo_color = Color(0.20, 0.52, 0.50); ei.emission_enabled = true; ei.emission = Color(0.12, 0.55, 0.50); ei.emission_energy_multiplier = 0.8; ei.roughness = 0.3
		for q: Array in [[Vector3(18.6, 0, -3.0), Vector3(0, 0, 1)], [Vector3(22.8, 0, 12.7), Vector3(1, 0, 0)]]:
			_schranken.append(_solid(q[0] + Vector3.UP * 2.0, Vector3(4.2, 6, 0.9) if q[1].x > 0.0 else Vector3(0.9, 6, 4.2)))
			for k in 7: var s := quader(q[0] + q[1] * (k - 3) * 0.55 + Vector3.DOWN * 2.2, Vector3(0.12, 2.1, 0.12), ei, 45); _schranken.append(s); s.create_tween().tween_property(s, "position:y", 1.0, 0.4 + k * 0.05)
		Sfx.play("bruch", l); Game.message.emit("Der Hof ist verschlossen", Hud.TEAL)
	await get_tree().process_frame; _nav.bake_navigation_mesh(DisplayServer.get_name() != "headless")
func _phase(n: int) -> void:
	match n:
		2:
			var wie_viele := clampi(2 + (1 if State.gruppe.size() >= 5 else 0) + (1 if State.flags.has("kiste_hedda") else 0) - (1 if State.flags.has("zoll_milde") else 0), 1, 4); var h: BossBrain = zoellner.brain
			for i in wie_viele: var w := TAU * i / wie_viele + 0.6; var p := _boden_nahe(ZOLL + Vector3(cos(w) * 5.0, 0, sin(w) * 4.0 + 2.0)); var b := _spawn("buettel", Vector3(p.x, 0.3, p.z), true); h.buettel.append(b)
			Game.message.emit("Ein Siegel schützt ihn: Erst müssen die Büttel fallen!", Hud.GOLD)
		3: Game.message.emit("Das Siegel bricht!", Hud.TEAL)
		4: Game.message.emit("Das Wasser steigt. Bleibt in Bewegung!", Color(0.4, 0.8, 1.0)); Sfx.play("glocke", zoellner.global_position)

func _gefallen(a: Actor, nr: int) -> void:
	if a.unit == "schlickfresser" and nr >= 0:
		State.flags["torschluessel"] = 1; Game.message.emit("Ein bronzener Schlüssel in Form einer Waage", Hud.GOLD)
		if State.quests.get("marke", 0) == 1: State.quest("marke", 2)
		else: State.flags["marke_da"] = 1
	if a.unit == "zoellner":
		_schranke(false)
		for e: Actor in get_tree().get_nodes_in_group("team1"): if e.unit == "buettel" and e != a and not e.is_dead(): e.leide(e.max_hp * 9.0, party.leader(), "zustand")
		var st: String = {"klinge": "zollhaken", "dolch": "schuldschein", "stab": "lotsenlicht"}[State.held().waffentyp()]
		if not st in State.einzelstuecke(): add_child.call_deferred(Loot.neu(a.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 0), party, Items.einzel(st)))
		_nachspiel()
func _nachspiel() -> void:
	await get_tree().create_timer(2.8).timeout
	while party.in_fight() or Game.talking: await get_tree().process_frame
	if _over: return
	await _rede("zoellner_ende", null); var t: MeshInstance3D = _stat.get_node_or_null("Archivtor"); if t: t.create_tween().tween_property(t, "position:z", -13.4, 1.6)

func _ereignis(n: String) -> void:
	match n:
		"zum_watt": await _ruhe(); reise("watt", "stadt")
		"steg_auf": oeffne_sperre("steg_offen")
		"tor_auf": oeffne_sperre("tor_offen")
		"zoellner_kampf": _eintreiben()

func _anzuenden(i: int) -> void:
	State.flags["licht%d" % (i + 1)] = 1; _flamme(LATERNEN[i]); Sfx.play("glocke", LATERNEN[i]); State.gib_xp(8)
	if range(1, 4).all(func(k: int) -> bool: return State.flags.has("licht%d" % k)): State.quest("lichter", 2)
	_sichern()

func _glocke(at: Vector3) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pr := [Vector2(0.0, 0.95), Vector2(0.20, 0.92), Vector2(0.28, 0.80), Vector2(0.31, 0.50), Vector2(0.38, 0.22), Vector2(0.52, 0.0), Vector2(0.44, 0.0), Vector2(0.28, 0.45)]; var n := 20
	for i in n: for j in pr.size() - 1:
		var pk := func(k: int, m: int) -> Vector3: return Vector3(cos(TAU * k / n) * pr[m].x, pr[m].y, sin(TAU * k / n) * pr[m].x)
		for q: Array in [[i, j], [i, j + 1], [i + 1, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]: st.set_uv(Vector2(float(q[0]) / n * 3.0, float(q[1]) * 0.3)); st.add_vertex(pk.call(q[0], q[1]))
	st.index(); st.generate_normals(); st.generate_tangents(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.position = at + Vector3.UP * 0.95; mi.material_override = Materials.make("MI_Trim_Metal", {"wetness": 0.7, "salt": 0.5, "tint": Color(0.85, 0.66, 0.42)}); add_child(mi)
	for q: Array in [[Vector3(-0.8, 1.1, 0), Vector3(0.14, 2.2, 0.14)], [Vector3(0.8, 1.1, 0), Vector3(0.14, 2.2, 0.14)], [Vector3(0, 2.1, 0), Vector3(1.9, 0.16, 0.18)]]: quader(at + q[0], q[1], Materials.make("MI_WoodTrim", {"wetness": 0.6, "salt": 0.5}))
	_solid(at + Vector3.UP, Vector3(1.8, 2.0, 0.7))

func _laeuten() -> void:
	var w := int(State.flags.get("welle", 0)) + 1; State.flags["welle"] = w; Sfx.play("glocke", party.leader().global_position); Game.message.emit("Welle %d" % w, Hud.GOLD)
	var li := []; for i in mini(3 + w, 9): li.append(["ertrunkener", "salzling", "wattling" if w < 3 else "irrlicht"][i % 3])
	if w % 3 == 0: li.append("schlickfresser")
	for i in li.size():
		var a := TAU * i / li.size(); var p := _boden_nahe(Vector3(0.5 + cos(a) * 5.5, 0, 3.0 + sin(a) * 4.5)); _spawn(li[i], Vector3(p.x, 0.3, p.z), true, -1, 1.2 + 0.22 * w)
