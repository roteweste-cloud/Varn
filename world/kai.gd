extends Gebiet
## Laternenkai, am Abend vor der Ebbe: Lizenzamt, Gefaehrten, Haendler, zwei Nebenauftraege. Kein Kampf.
const AMT := Vector3(-2.0, 0, -8.6)
const LATERNE := Vector3(15.4, 0, 6.6)
var _intro := false

func _einrichten() -> void:
	id = "kai"; klang = "ambiente_kai"; blick = 135.0
	feld = Rect2(-30, -13, 62, 44); grenze = Rect2(-14.4, -10.4, 31.0, 18.6)
	tore = {"": Vector3(-12.0, 0.3, 5.2), "treppe": Vector3(9.8, 0.3, 6.2)}

func _umwelt(e: Environment, m: DirectionalLight3D) -> void:
	e.background_color = Color(0.045, 0.075, 0.10); e.ambient_light_color = Color(0.40, 0.46, 0.60); e.ambient_light_energy = 0.50
	e.fog_light_color = Color(0.13, 0.17, 0.21); e.fog_density = 0.006; e.fog_height = -1.0; e.fog_height_density = 0.12
	m.rotation_degrees = Vector3(-36, -52, 0); m.light_color = Color(1.0, 0.66, 0.46); m.light_energy = 0.95

func hoehe(x: float, z: float) -> float:
	var n := super(x, z); return lerpf(n * 0.3, -2.45 + n * 1.6, maxf(smoothstep(8.4, 9.4, z), smoothstep(17.4, 18.4, x)))
func _boden() -> Material: return pflaster(-0.16)

func _bauen() -> void:
	wasser(-2.42, Color(0.12, 0.24, 0.27), Color(0.02, 0.055, 0.075))
	fassade(Vector3(-14, 0, -11.6), 0.0, 16, [], true, 6); fassade(Vector3(-15.6, 0, -10.6), 90.0, 10, [], true, 4)
	baukoerper(Vector3(1, 2.9, -15), Vector3(32, 6, 6)); baukoerper(Vector3(-19, 2.9, -1.6), Vector3(6, 6, 20))
	for q: Array in [["6x8", -11.0, 5.9, -15.4, 90], ["6x8", -3.0, 5.9, -15.4, 90], ["6x8", 5.0, 5.9, -15.4, 90], ["6x8", 13.0, 5.9, -15.4, 90], ["6x10", -19.0, 5.9, -5.6, 0], ["6x10", -19.0, 5.9, 4.4, 0]]: dach(q[0], Vector3(q[1], q[2], q[3]), q[4], true)
	for q: Array in [[-8.0, 5.95], [4.0, 5.95], [10.5, 5.95]]: put("village/Prop_Chimney", Vector3(q[0], q[1], -13.4), 0, 1.0, Vector3.ZERO, false)
	# Kaikante mit Abdeckplatten
	var st := stoff(STEIN, Color(0.62, 0.62, 0.60)); var platte := stoff(STEIN, Color(0.86, 0.84, 0.78), 0.8)
	for q: Array in [[Vector3(-4.9, -1.3, 9.0), Vector3(26.2, 2.7, 0.9)], [Vector3(14.8, -1.3, 9.0), Vector3(6.4, 2.7, 0.9)], [Vector3(17.9, -1.3, -2.0), Vector3(0.9, 2.7, 22.6)]]:
		quader(q[0], q[1], st); quader(Vector3(q[0].x, 0.05, q[0].z), Vector3(q[1].x + 0.1, 0.16, q[1].z + 0.12), platte)
	# Ebbtreppe: zwischen zwei Pfeilern hinab ins trockengefallene Becken
	for i in 9: quader(Vector3(9.9, -0.12 - i * 0.28, 8.9 + i * 0.46), Vector3(3.2, 0.3, 0.5), platte)
	for x: float in [8.0, 11.8]:
		quader(Vector3(x, 1.2, 8.8), Vector3(0.7, 2.6, 0.7), st, 0.0, true); quader(Vector3(x, 2.6, 8.8), Vector3(0.9, 0.18, 0.9), platte); birne(Vector3(x, 3.0, 8.8), Color(3.0, 1.8, 0.8), 0.16); quader(Vector3(x, -1.6, 11.0), Vector3(0.5, 2.2, 4.4), st)
	_omni(Vector3(9.9, 2.9, 8.2), Color(1.0, 0.68, 0.36), 3.2, 7.0, false); put("props/Banner_2", Vector3(8.0, 2.3, 8.4), 90, 1.0, Vector3.ZERO, false, {"tint": Color(0.16, 0.34, 0.36), "salt": 0.1})
	wand(Vector2(-15, 8.5), Vector2(-8.4, 8.5)); wand(Vector2(-5.6, 8.5), Vector2(17.4, 8.5)); wand(Vector2(17.2, -12), Vector2(17.2, 9))
	# Steg
	bohlen(Rect2(-8.2, 8.3, 2.4, 9.0), 0.06, false, 0.0); wand(Vector2(-8.5, 8.6), Vector2(-8.5, 17.4)); wand(Vector2(-5.5, 8.6), Vector2(-5.5, 17.4)); wand(Vector2(-8.5, 17.3), Vector2(-5.5, 17.3))
	for z: float in [10.2, 13.2, 16.8]: for x: float in [-8.3, -5.7]: quader(Vector3(x, -0.9, z), Vector3(0.24, 3.4, 0.24), stoff(HOLZ, Color(0.34, 0.30, 0.26), 0.9))
	# Boote, die das Meer gerade abgesetzt hat
	schiff(Vector3(-1.5, -2.5, 14.0), 78, 6.0, 2.1, 1.0, 0.04, Vector3(0, 0, 17), 0.0, 1.0, Color(0.52, 0.42, 0.34), 3); schiff(Vector3(-12.6, -2.5, 13.0), -20, 5.0, 1.8, 0.9, 0.0, Vector3(0, 0, -15), 0.0, 1.0, Color(0.36, 0.46, 0.46), 4)
	schiff(Vector3(5.2, -2.6, 17.6), 40, 9.0, 3.0, 1.6, 0.05, Vector3(0, 0, -11), 0.0, 1.0, Color(0.50, 0.42, 0.36), 5); quader(Vector3(5.3, 0.6, 17.0), Vector3(0.2, 6.0, 0.2), stoff(HOLZ, Color(0.5, 0.42, 0.34), 0.9), 0, false, Vector3(0, 0, -11)); schiff(Vector3(21.0, -2.5, 3.0), 10, 6.4, 2.2, 1.1, 0.1, Vector3(0, 0, 14), 0.0, 1.0, Color(0.44, 0.36, 0.32), 6)
	_kran(Vector3(3.2, 0, 6.6)); _laternen(); _kram()

func _kran(at: Vector3) -> void:
	var h := stoff(HOLZ, Color(0.44, 0.36, 0.30), 0.8); quader(at + Vector3(0, 1.9, 0), Vector3(0.32, 3.8, 0.32), h, 20, true); quader(at + Vector3(0.0, 3.5, 1.5), Vector3(0.24, 0.24, 4.2), h, 0, false, Vector3(-14, 0, 0)); quader(at + Vector3(0, 2.8, 0.7), Vector3(0.16, 0.16, 2.0), h, 0, false, Vector3(-46, 0, 0))
	quader(at + Vector3(0, 2.5, 3.4), Vector3(0.05, 3.2, 0.05), h); put("props/Crate_Wooden", at + Vector3(0, 0.2, 3.4), 24, 0.95, Vector3.ZERO, false, {"salt": 0.1})

func _laternen() -> void:
	wandlaterne(Vector3(-5.0, 1.6, -11.45), 0.0, true, 1.1); wandlaterne(Vector3(9.0, 1.6, -11.45), 0.0); wandlaterne(Vector3(-15.45, 1.6, -1.0), 90.0)
	pfahl(Vector3(-13.4, 0, 7.4), 135); pfahl(Vector3(-4.6, 0, 7.6), 135); pfahl(Vector3(13.6, 0, -1.0), 225)
	for q: Array in [[Vector3(-13.4, 2.9, 7.4), Vector3(-4.6, 2.9, 7.6)], [Vector3(-4.6, 2.9, 7.6), Vector3(3.2, 3.7, 6.6)], [Vector3(-5, 4.6, -11.2), Vector3(-4.6, 2.9, 7.6)], [Vector3(-15.2, 4.6, -1.0), Vector3(-5, 4.6, -11.2)], [Vector3(3.2, 3.7, 6.6), Vector3(13.6, 2.9, -1.0)], [Vector3(13.6, 2.9, -1.0), Vector3(9, 4.6, -11.2)]]: kette(q[0], q[1], 13, 1.0)
	# Die grosse Kailaterne
	var st := stoff(STEIN, Color(0.70, 0.68, 0.64)); quader(LATERNE + Vector3.UP * 0.5, Vector3(1.8, 1.0, 1.8), st, 45, true); quader(LATERNE + Vector3.UP * 2.1, Vector3(1.0, 2.4, 1.0), st, 45)
	var ei := Materials.make("MI_Trim_Metal", {"wetness": 0.4, "salt": 0.2, "tint": Color(0.7, 0.6, 0.48)}); quader(LATERNE + Vector3.UP * 3.35, Vector3(1.5, 0.14, 1.5), ei, 45); quader(LATERNE + Vector3.UP * 4.65, Vector3(1.5, 0.2, 1.5), ei, 45); quader(LATERNE + Vector3.UP * 4.9, Vector3(0.8, 0.4, 0.8), ei, 45)
	for i in 4: var w := i * PI * 0.5; quader(LATERNE + Vector3(cos(w) * 0.9, 4.0, sin(w) * 0.9), Vector3(0.09, 1.3, 0.09), ei)
	if State.flags.has("kailicht"): _leuchten()

func _leuchten() -> void:
	birne(LATERNE + Vector3.UP * 4.0, Color(5.0, 3.2, 1.4), 0.5); var l := _omni(LATERNE + Vector3.UP * 4.0, Color(1.0, 0.76, 0.44), 0.0, 17.0, false); l.create_tween().tween_property(l, "light_energy", 7.5, 1.6)

func _kram() -> void:
	var p := "props/"; var o := {"salt": 0.1, "tint": Color(0.92, 0.88, 0.82)}
	# Lizenzamt: das Amt stellt zur Ebbe die Tische auf die Strasse
	put(p + "Table_Large", AMT, 0, 1.0, Vector3.ZERO, true, o); put(p + "Table_Large", AMT + Vector3(-3.6, 0, 0.5), 12, 0.9, Vector3.ZERO, true, o); put(p + "Bookcase_2", AMT + Vector3(-1.9, 0, -2.5), 0, 1.0, Vector3.ZERO, true, o); put(p + "Bookcase_2", AMT + Vector3(1.9, 0, -2.5), 0, 1.0, Vector3.ZERO, true, o)
	for q: Array in [["Book_Stack_1", -0.9, 0.0, 20], ["Book_Stack_2", 1.05, -0.1, -30], ["Scroll_1", 0.35, 0.25, 70], ["CandleStick_Triple", -0.35, -0.2, 0], ["Chalice", 0.75, 0.3, 0]]: put(p + str(q[0]), AMT + Vector3(q[1], 0.81, q[2]), q[3], 1.0, Vector3.ZERO, false, o)
	put(p + "Book_Stack_1", AMT + Vector3(-4.3, 0.73, 0.4), 50, 1.0, Vector3.ZERO, false, o); put(p + "Book_Simplified_Single", AMT + Vector3(-3.4, 0.73, 0.7), 12, 1.7, Vector3.ZERO, false, {"tint": Color(0.7, 0.4, 0.3), "salt": 0.0}); put(p + "CandleStick", AMT + Vector3(-3.0, 0.73, 0.3), 0, 1.0, Vector3.ZERO, false, o)
	_omni(AMT + Vector3(-0.3, 1.7, 0.2), Color(1.0, 0.74, 0.42), 2.2, 4.5, false)
	for x: float in [-3.4, 3.2]: put(p + "Banner_1", AMT + Vector3(x, 3.6, -2.7), -90, 1.5, Vector3.ZERO, false, {"tint": Color(0.16, 0.36, 0.38), "salt": 0.0})
	# Ollos Stand
	put(p + "Stall_Empty", Vector3(-12.6, 0, -4.6), 90, 1.0, Vector3.ZERO, true, o); for q: Array in [["Potion_1", -5.4], ["Potion_2", -5.0], ["SmallBottles_1", -4.3], ["Rope_2", -3.8]]: put(p + str(q[0]), Vector3(-12.35, 1.0, q[1]), 30, 1.1, Vector3.ZERO, false, o)
	for q: Array in [["Barrel", -13.8, -1.9, 0], ["Barrel", -13.2, -1.3, 40], ["Crate_Wooden", -13.9, -7.2, 12], ["FarmCrate_Apple", -12.9, -7.6, 60], ["WeaponStand", -13.6, 1.4, 90]]: put(p + str(q[0]), Vector3(q[1], 0, q[2]), q[3], 1.0, Vector3.ZERO, true, o)
	# Kisten bei Hedda, Faesser bei Karsk, Netze und Taue ueberall
	for q: Array in [["Crate_Wooden", 5.6, 1.6, 14], ["Crate_Wooden", 6.6, 1.9, 40], ["Crate_Metal", 5.9, 0.6, 5], ["Barrel", 7.4, 1.0, 0], ["Barrel", 11.8, -8.6, 0], ["Barrel", 12.6, -8.2, 70], ["Crate_Wooden", 13.6, -8.8, 25], ["Bench", -8.6, -8.9, 0], ["Bench", 14.8, 2.4, 90], ["Workbench", 6.0, -10.2, 0]]: put(p + str(q[0]), Vector3(q[1], 0, q[2]), q[3], 1.0, Vector3.ZERO, true, o)
	put(p + "Crate_Wooden", Vector3(5.9, 0.76, 1.6), 50, 0.8, Vector3.ZERO, false, o); put("village/Prop_Wagon", Vector3(-9.6, 0, 1.4), 24, 1.0, Vector3.ZERO, true, o)
	for q: Array in [["Rope_1", -3.0, 6.0], ["Rope_3", 6.4, 7.3], ["Chain_Coil", 14.2, 5.0], ["Bucket_Wooden_1", -4.0, 5.2], ["Rope_1", 11.0, -6.6], ["Bag", 7.6, 2.4], ["Bucket_Metal", 1.6, 7.6]]: put(p + str(q[0]), Vector3(q[1], 0.03, q[2]), randf() * 360, 1.2, Vector3.ZERO, false, o)
	for q: Array in [[-10.6, 6.9], [0.4, 7.4], [16.2, -5.0], [16.2, 1.4]]: quader(Vector3(q[0], 0.3, q[1]), Vector3(0.34, 0.6, 0.34), Materials.make("MI_Trim_Metal", {"wetness": 0.5, "salt": 0.3, "tint": Color(0.4, 0.4, 0.4)}), 45, true)

func _inhalt() -> void:
	_npc("pell", "pell", AMT + Vector3(0, 0, -1.05), 0, "pell", "Am Lizenzamt vorsprechen", "Idle", Vector3(0, 0, 1.9))
	_npc("harm", "harm", AMT + Vector3(2.8, 0, 1.6), 200, "harm", "Mit der alten Frau sprechen", "Idle_FoldArms")
	_npc("ollo", "ollo", Vector3(-13.5, 0, -4.6), 90, "ollo", "Mit dem Händler sprechen", "Idle", Vector3(1.9, 0, 0))
	_npc("wache", "wache", Vector3(12.6, 0, 7.5), 225, "treppe", "Mit der Treppenwache sprechen", "Idle_FoldArms")
	_npc("nele", "nele", Vector3(7.0, 0, 7.5), 200, "nele", "Mit dem Kind sprechen", "Idle")
	if State.flags.has("jonte_da"): add_child(Npc.neu("jonte", Vector3(6.0, 0, 7.7), 170, "Sitting_Idle"))
	if not "hedda" in State.gruppe and not State.flags.has("weg_hedda"): _npc("hedda", "hedda", Vector3(4.4, 0, 1.4), 250, "hedda", "Mit der Bergungsmeisterin sprechen", "Idle_FoldArms")
	if not State.flags.has("unten"):
		if not "sefka" in State.gruppe: _npc("sefka", "sefka", Vector3(-7.0, 0.06, 15.6), 180, "sefka", "Mit der Frau am Steg sprechen", "Idle")
		_npc("bente", "bente", Vector3(11.2, 0, -5.4), 250, "karsk", "Mit Bente Karsk sprechen", "Idle_FoldArms"); add_child(Npc.neu("karsk_klinge", Vector3(12.6, 0, -6.4), 230, "Idle_Talking")); add_child(Npc.neu("karsk_speer", Vector3(12.4, 0, -4.6), 260, "Idle"))
	ding(AMT + Vector3(-3.4, 0, 1.4), "Kassenbuch", "kassenbuch", func() -> bool: return State.quests.get("sechs", 0) == 1)
	ding(LATERNE + Vector3(-0.9, 0, -0.9), "Kailaterne", "kailaterne", func() -> bool: return not State.flags.has("kailicht"), 0.4)
	ding(Vector3(9.9, 0, 7.6), "Die Ebbtreppe", "treppe", Callable(), 0.4)
	if not State.flags.has("marke"): add_child(Lehre.neu(hud, [
		["gehen", "Linker Stick: gehen. Unter dem großen Banner im Norden steht der Tisch des Lizenzamts." if Game.using_pad else "WASD: gehen. Unter dem großen Banner im Norden steht der Tisch des Lizenzamts.", func() -> bool: return State.quests.has("abstieg"), func() -> bool: return party.leader().flach(AMT) < 4.5],
		["reden", "{interact}: sprechen und benutzen. Der Hinweis erscheint, sobald du nah genug bist.", func() -> bool: return State.quests.has("abstieg"), func() -> bool: return State.flags.has("marke")],
		["baum", "Du hast acht freie Punkte. Drei davon reichen für eine erste Fähigkeit, und jede Schule hilft unten gegen andere Gegner. {gruppe} öffnet den Fähigkeitenbaum.", func() -> bool: return State.flags.has("marke") and State.held().punkte_frei() > 0, func() -> bool: return State.held().punkte_frei() < 6]]))

func _tick(_d: float) -> void:
	if not _intro and hud.fade < 0.05: _intro = true; if not State.quests.has("abstieg"): _rede("ankunft", null)
	if State.quests.get("abstieg", 0) == 2 and State.gruppe.size() > 1: State.quest("abstieg", 3)

func _ereignis(n: String) -> void:
	match n:
		"lizenz": await _ruhe(); hud.lizenz.oeffne(); var k: String = await hud.lizenz.gewaehlt; State.setze_klasse(k); await _ruhe(); _rede("pell_marke", _npcs.pell[0])
		"leuchtfeuer": _leuchten(); Sfx.play("glocke", LATERNE)
		"zum_watt": await _ruhe(); reise("watt", "treppe")
