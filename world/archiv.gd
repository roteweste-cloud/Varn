extends Gebiet
## Das Gezeitenarchiv: ein Lesesaal ueber einem Becken. Ein Rad stellt das Wasser auf drei Staende, jeder oeffnet einen anderen Weg.
## Stand 0 Ebbe: Beckenboden und Magazin. Stand 1 halb: Floesse zum Kartenzimmer. Stand 2 Flut: Floesse zur Taufkapelle.
const PEGEL := [-2.62, -1.34, -0.13]
const NAMEN := ["Ebbe", "Halbes Wasser", "Flut"]
const RAD := Vector3(-2.2, 0, -8.0)
const LAGER := Vector3(-12.4, 0, 6.6)
const MAGAZIN := Vector3(19.4, -2.4, -5.0)
const KAPELLE := Vector3(10.5, 0, -11.4)
const BUCH := Vector3(10.5, 0, -18.0)
var pegel := 1
var _wa: MeshInstance3D
var _fl: Array = []                # [Knoten, Kollision, Stand, an dem es traegt]
var _wehr: Array = []              # [Kollision, Staende, an denen es sperrt]
var _marken: Array = []
var _radbild: Node3D
var _treibt: Array = []
var _dreht := false

func _einrichten() -> void:
	id = "archiv"; klang = "ambiente_archiv"; stufe_f = 2.1; rudel_f = 2.0; tief_f = 1.3; blick = 100.0; raster = 0.5; tiefste = -3.0
	feld = Rect2(-20, -22, 53, 36); grenze = Rect2(-18, -20.5, 48, 31)
	tore = {"": Vector3(-16.0, 0.3, 1.4), "turm": Vector3(13.6, 0.3, -17.6)}
	if not State.flags.has("pegel"): State.flags["pegel"] = 1; State.flags["pegel_folge"] = 2
	pegel = int(State.flags.pegel)

func _umwelt(e: Environment, m: DirectionalLight3D) -> void:
	e.background_color = Color(0.010, 0.026, 0.034); e.ambient_light_color = Color(0.26, 0.42, 0.47); e.ambient_light_energy = 0.58
	e.fog_light_color = Color(0.05, 0.14, 0.16); e.fog_density = 0.007; e.fog_height = -0.6; e.fog_height_density = 0.10
	m.rotation_degrees = Vector3(-58, -34, 0); m.light_color = Color(0.54, 0.78, 0.86); m.light_energy = 0.85

func hoehe(x: float, z: float) -> float:
	var n := super(x, z) * 0.22
	if x < 2.0 and z < 10.6: return n
	if x > 3.0 and x < 18.0 and z < -10.5: return n
	if x < 11.0 and z > 5.0 and z < 8.6: return n + (lerpf(0.0, -1.2, (x - 2.0) / 3.2) if x < 5.2 else (-1.2 if x < 7.6 else lerpf(-1.2, -2.4, (x - 7.6) / 3.4)))
	if x > 19.0 and x < 29.6 and z > 2.0 and z < 11.4: return n - 1.2
	if x >= 2.0 and x <= 31.4 and z > -10.6 and z < 10.6: return n - 2.4
	return n - 3.4
func _boden() -> Material: return pflaster(-0.12)

func _bauen() -> void:
	_wa = wasser(PEGEL[pegel], Color(0.09, 0.25, 0.27), Color(0.010, 0.042, 0.056)); nebel(2, 0.16, 60.0)
	var st := stoff(STEIN, Color(0.52, 0.60, 0.60)); var kante := stoff(STEIN, Color(0.66, 0.72, 0.70))
	_waende(st); _becken(st, kante); _regale(); _kapelle(st, kante); _kleinkram(); _floesse(); _stelle_pegel(true)

func _waende(st: Material) -> void:
	# Lesesaal: hohe Rueckwaende nach links und hinten, vorn nur eine niedrige Kante
	quader(Vector3(-19.4, 3.4, -0.2), Vector3(1.0, 8.0, 22.0), st); quader(Vector3(-8.6, 3.4, -11.4), Vector3(22.6, 8.0, 1.0), st)
	wand(Vector2(-18.7, -11), Vector2(-18.7, 11)); wand(Vector2(-19, -10.7), Vector2(3.0, -10.7)); wand(Vector2(-19, 10.3), Vector2(2.2, 10.3))
	for i in 5: var z := -8.6 + i * 4.4; quader(Vector3(-18.9, 3.4, z), Vector3(0.7, 8.0, 0.7), stoff(STEIN, Color(0.62, 0.68, 0.66)))
	for i in 5: var x := -16.6 + i * 4.6; quader(Vector3(x, 3.4, -10.95), Vector3(0.7, 8.0, 0.7), stoff(STEIN, Color(0.62, 0.68, 0.66)))
	quader(Vector3(-8.6, -0.35, 10.7), Vector3(21.6, 0.95, 0.5), st)
	# Eingang vom Zollhof: Bogen mit Stufen nach oben
	quader(Vector3(-18.75, 1.5, 1.4), Vector3(0.5, 3.4, 2.4), _fenster(false)); for s: float in [-1.5, 1.5]: quader(Vector3(-18.5, 1.7, 1.4 + s), Vector3(0.9, 3.8, 0.5), stoff(STEIN, Color(0.7, 0.74, 0.70)))
	quader(Vector3(-18.5, 3.7, 1.4), Vector3(1.0, 0.5, 3.8), stoff(STEIN, Color(0.7, 0.74, 0.70))); for i in 3: quader(Vector3(-17.9 - i * 0.3, 0.08 + i * 0.16, 1.4), Vector3(0.4, 0.2, 2.5), st)
	# Hohe Fenster, hinter denen das Meer steht
	for x: float in [-14.3, -9.7, -5.1]: quader(Vector3(x, 5.1, -10.88), Vector3(1.5, 3.2, 0.08), _meerfenster()); quader(Vector3(x, 6.85, -10.84), Vector3(1.9, 0.3, 0.2), st); quader(Vector3(x, 5.1, -10.8), Vector3(0.09, 3.2, 0.09), st)
	for z: float in [-6.4, -2.0]: quader(Vector3(-18.88, 5.1, z), Vector3(0.08, 3.2, 1.5), _meerfenster()); quader(Vector3(-18.8, 5.1, z), Vector3(0.09, 3.2, 0.09), st)

func _meerfenster() -> StandardMaterial3D:
	if _stoffe.has("meer"): return _stoffe["meer"]
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.10, 0.42, 0.44); _stoffe["meer"] = m; return m

func _becken(st: Material, kante: Material) -> void:
	# Beckenrand: Mauer unter der Kante, Bruestung mit zwei Oeffnungen (Rampe, Anleger)
	quader(Vector3(2.25, -1.35, -8.9), Vector3(0.7, 2.7, 4.2), st); quader(Vector3(2.25, -1.35, -0.9), Vector3(0.7, 2.7, 11.8), st); quader(Vector3(2.25, -1.35, 9.6), Vector3(0.7, 2.7, 2.0), st)
	for q: Array in [[-10.4, -8.3], [-5.2, 4.8], [8.8, 10.4]]:
		wand(Vector2(2.1, q[0]), Vector2(2.1, q[1]), 0.5); quader(Vector3(2.15, 0.36, (q[0] + q[1]) * 0.5), Vector3(0.34, 0.14, q[1] - q[0]), kante)
		var n := maxi(int((q[1] - q[0]) / 1.1), 1); for i in n + 1: quader(Vector3(2.15, 0.12, lerpf(q[0], q[1], float(i) / n)), Vector3(0.24, 0.5, 0.24), kante)
	for z: float in [4.85, 8.75]: wand(Vector2(2.2, z), Vector2(11.0, z), 0.3); rampe(Vector3(2.1, 0.12, z), Vector3(5.2, -1.02, z), 0.34, kante, 1.6); rampe(Vector3(5.1, -1.02, z), Vector3(7.7, -1.02, z), 0.34, kante, 1.4); rampe(Vector3(7.6, -1.02, z), Vector3(11.0, -2.2, z), 0.34, kante, 1.2)
	quader(Vector3(6.0, -1.35, -10.75), Vector3(8.2, 2.7, 0.7), st); quader(Vector3(15.6, -1.35, -10.75), Vector3(7.4, 2.7, 0.7), st); quader(Vector3(10.6, -1.35, -10.95), Vector3(3.2, 2.7, 0.5), st)
	wand(Vector2(2.4, -10.5), Vector2(9.0, -10.5), 0.5); wand(Vector2(12.1, -10.5), Vector2(31.4, -10.5), 0.5); wand(Vector2(2.4, 10.4), Vector2(19.0, 10.4), 0.5); quader(Vector3(10.6, -2.2, 10.8), Vector3(17.0, 0.9, 0.6), st)
	# Alte Pfeiler stehen im Wasser, mit Salz bis zur Flutmarke
	for q: Array in [[6.6, -2.6, 5.4], [14.8, -2.8, 5.0], [6.2, 1.8, 3.3], [15.6, 2.4, 2.6]]:
		quader(Vector3(q[0], -2.5 + float(q[2]) * 0.5, q[1]), Vector3(0.95, q[2], 0.95), st, 8.0, true); quader(Vector3(q[0], -2.2, q[1]), Vector3(1.3, 0.7, 1.3), kante, 8.0); quader(Vector3(q[0], -0.3, q[1]), Vector3(1.02, 0.42, 1.02), stoff(STEIN, Color(0.92, 0.96, 0.92)), 8.0)
	# Magazin: Eingang mit Sturz, Seitenmauern
	quader(Vector3(19.4, -1.35, -8.8), Vector3(0.8, 2.3, 3.6), st, 0, true); quader(Vector3(19.4, -1.35, -1.4), Vector3(0.8, 2.3, 3.8), st, 0, true)
	for z: float in [-6.8, -3.2]: quader(Vector3(19.4, -1.0, z), Vector3(1.1, 3.0, 0.6), kante, 0, true)
	quader(Vector3(19.4, 0.55, -5.0), Vector3(1.2, 0.4, 4.4), kante); quader(Vector3(25.4, -0.9, -10.9), Vector3(12.0, 4.2, 0.6), st); quader(Vector3(25.4, -2.0, 0.9), Vector3(12.0, 0.9, 0.6), st); wand(Vector2(19.4, 0.8), Vector2(31.4, 0.8), 0.5); wand(Vector2(31.2, -10.6), Vector2(31.2, 0.8), 0.5); quader(Vector3(31.5, -2.1, -5.0), Vector3(0.6, 0.8, 12.0), st)
	# Kartenzimmer
	quader(Vector3(24.4, -0.7, 1.9), Vector3(10.6, 2.0, 0.5), st); for x: float in [22.2, 26.6]: quader(Vector3(x, 0.2, 1.95), Vector3(0.22, 3.0, 0.22), stoff(HOLZ, Color(0.42, 0.34, 0.28), 0.9)); wand(Vector2(19.0, 2.1), Vector2(29.6, 2.1), 0.5); wand(Vector2(19.0, 11.2), Vector2(29.6, 11.2), 0.5); wand(Vector2(29.4, 2.0), Vector2(29.4, 11.4), 0.5); quader(Vector3(24.4, -1.3, 11.5), Vector3(10.8, 0.7, 0.5), st); quader(Vector3(29.8, -1.3, 6.7), Vector3(0.5, 0.7, 9.8), st)
	for q: Array in [[2.0, 4.9], [8.7, 11.3]]: wand(Vector2(19.1, q[0]), Vector2(19.1, q[1]), 0.4); quader(Vector3(19.1, -1.2, (q[0] + q[1]) * 0.5), Vector3(0.6, 1.9, q[1] - q[0]), st)

func _regale() -> void:
	var o := []; var bu := []; var ks := {"tint": Color(0.66, 0.62, 0.56), "salt": 0.16}
	for i in 12:   # Rueckwand, zwei Reihen uebereinander, Luecken fuer die Pfeiler
		var x := -17.6 + i * 1.53; if i < 9 and absf(x - RAD.x) > 1.2: o.append(ort(Vector3(x, 0.0, -10.45), 0.0))
	for i in 13: var z := -9.4 + i * 1.53; if absf(z - 1.4) > 2.2 and z < 9.8: o.append(ort(Vector3(-18.15, 0.0, z), 90.0))
	# Freistehende Reihen, dazwischen Gaenge
	for r in 3: for i in 3: var p := Vector3(-14.6 + i * 1.5, 0, -7.0 + r * 2.7); o.append(ort(p + Vector3(0, 0, 0.2), 0.0)); o.append(ort(p - Vector3(0, 0, 0.2), 180.0))
	for r in 3: _solid(Vector3(-13.1, 1.2, -7.0 + r * 2.7), Vector3(4.6, 3.0, 0.85))
	for r in 2: o.append(ort(Vector3(-6.2, 0, 2.6 + r * 3.4), 90.0)); o.append(ort(Vector3(-6.6, 0, 2.6 + r * 3.4), 270.0)); _solid(Vector3(-6.4, 1.2, 2.6 + r * 3.4), Vector3(0.85, 3.0, 1.6))
	menge("props/Bookcase_2", o, ks)
	for t: Transform3D in o:
		for y: float in [0.19, 0.78, 1.16, 1.54, 1.93]: if randf() < 0.62: bu.append(Transform3D(t.basis, t.origin + t.basis * Vector3(randf_range(-0.1, 0.1), y, 0.06)))
	menge("props/BookGroup_Medium_1", bu.slice(0, bu.size() / 2), {"tint": Color(2.3, 1.75, 1.2), "wetness": 0.2, "salt": 0.05}); menge("props/BookGroup_Medium_2", bu.slice(bu.size() / 2), {"tint": Color(1.2, 1.9, 1.8), "wetness": 0.2, "salt": 0.05})
	# Umgestuerzt, mit Buechern davor
	put("props/Bookcase_2", Vector3(-2.6, 0.25, 3.4), 28, 1.0, Vector3(-82, 0, 0), false, ks); _solid(Vector3(-2.6, 0.3, 2.2), Vector3(1.7, 0.8, 2.4), deg_to_rad(28))
	var mz := []; for i in 6: mz.append(ort(Vector3(21.2 + i * 1.6, -2.4, -10.2), 0.0)); 
	for i in 3: mz.append(ort(Vector3(24.0 + i * 1.5, -2.4, -0.1), 180.0))
	menge("props/Bookcase_2", mz, {"tint": Color(0.46, 0.50, 0.48), "salt": 0.7}); _solid(Vector3(25.2, -1.2, -10.2), Vector3(9.8, 3.0, 0.6)); _solid(Vector3(25.5, -1.2, -0.1), Vector3(4.6, 3.0, 0.6))

func _kapelle(st: Material, kante: Material) -> void:
	quader(Vector3(10.5, 3.6, -20.9), Vector3(16.0, 8.4, 1.0), st); quader(Vector3(3.0, 2.6, -16.0), Vector3(0.9, 6.4, 10.6), st); wand(Vector2(3.6, -20.8), Vector2(3.6, -10.8)); wand(Vector2(3.0, -20.2), Vector2(18.0, -20.2)); wand(Vector2(17.7, -20.8), Vector2(17.7, -10.8))
	quader(Vector3(17.95, -0.1, -16.0), Vector3(0.4, 0.9, 10.0), st)
	for q: Array in [[3.2, 8.7], [12.3, 17.9]]: quader(Vector3((q[0] + q[1]) * 0.5, 0.5, -11.1), Vector3(q[1] - q[0], 1.4, 0.5), st, 0, true)
	for x: float in [8.6, 12.4]: quader(Vector3(x, 1.7, -11.1), Vector3(0.7, 3.8, 0.9), kante, 0, true); birne(Vector3(x, 3.85, -11.1), Color(1.0, 2.5, 2.2), 0.13)
	quader(Vector3(10.5, 3.5, -11.1), Vector3(4.6, 0.4, 0.9), kante)
	# Saeulenreihen und das grosse Fenster ueber dem Taufbecken
	for x: float in [5.6, 15.4]: for z: float in [-13.4, -16.2, -19.0]: quader(Vector3(x, 2.2, z), Vector3(0.6, 4.8, 0.6), kante, 45, true); quader(Vector3(x, 0.2, z), Vector3(0.95, 0.5, 0.95), st, 45)
	for i in 5: var x := 8.1 + i * 1.2; var h := 3.2 + 1.5 * (1.0 - absf(i - 2.0) / 2.0); quader(Vector3(x, 1.7 + h * 0.5, -20.36), Vector3(0.9, h, 0.08), _meerfenster() if i != 2 else _fenster(true)); quader(Vector3(x + 0.6, 3.2, -20.3), Vector3(0.12, 5.6, 0.14), kante)
	# Taufbecken mit gluehendem Wasser, davor das Pult
	for i in 8: var w := TAU * i / 8; quader(BUCH + Vector3(cos(w) * 0.85, 0.42, -1.5 + sin(w) * 0.85), Vector3(0.18, 0.95, 0.74), kante, -rad_to_deg(w))
	var w2 := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.82; cy.bottom_radius = 0.82; cy.height = 0.04; w2.mesh = cy; w2.position = BUCH + Vector3(0, 0.74, -1.5); w2.material_override = _meerfenster(); add_child(w2); _solid(BUCH + Vector3(0, 0.6, -1.5), Vector3(1.9, 1.6, 1.9))
	put("props/BookStand", BUCH, 0, 1.0, Vector3.ZERO, true, {"tint": Color(0.9, 0.82, 0.68), "salt": 0.1}); _buchseiten(BUCH + Vector3(0, 1.36, 0.02)); _omni(BUCH + Vector3(0, 2.3, -0.6), Color(1.0, 0.80, 0.50), 3.4, 8.5, true); _omni(BUCH + Vector3(0, 1.4, -1.6), Color(0.35, 0.95, 0.88), 2.0, 6.0, false)
	for s: float in [-1.0, 1.0]: put("props/CandleStick_Stand", BUCH + Vector3(s * 1.9, 0, -1.0), 0, 1.15, Vector3.ZERO, false, {"salt": 0.2}); var fl := Fx.orb(Color(1.0, 0.72, 0.36), 0.06); fl.position = BUCH + Vector3(s * 1.9, 1.7, -1.0); add_child(fl)
	for z: float in [-13.6, -15.2]: for x: float in [7.6, 13.4]: put("props/Bench", Vector3(x, 0, z), 0, 1.1, Vector3(0, 0, randf_range(-3, 3)))
	# Weg nach oben
	quader(Vector3(14.0, 1.6, -20.33), Vector3(1.9, 3.4, 0.1), _fenster(false)); for s: float in [-1.15, 1.15]: quader(Vector3(14.0 + s, 1.7, -20.2), Vector3(0.4, 3.8, 0.5), kante)
	quader(Vector3(14.0, 3.6, -20.2), Vector3(2.9, 0.4, 0.6), kante); _omni(Vector3(14.0, 1.8, -19.6), Color(0.35, 0.92, 0.86), 1.6, 5.0, false)

func _buchseiten(at: Vector3) -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.92, 0.86, 0.70); m.emission_enabled = true; m.emission = Color(0.5, 0.42, 0.26); m.emission_energy_multiplier = 0.5
	for s: float in [-1.0, 1.0]: quader(at + Vector3(s * 0.17, 0, 0), Vector3(0.33, 0.05, 0.42), m, 0, false, Vector3(24, 0, s * 9))

func _kleinkram() -> void:
	var p := "props/"; var t := {"tint": Color(0.70, 0.64, 0.56), "salt": 0.08}
	for q: Array in [[-4.2, -2.6, 0], [-9.2, 8.6, 0], [23.2, 7.2, 90]]:
		var y := -1.2 if q[0] > 19.0 else 0.0; put(p + "Table_Large", Vector3(q[0], y, q[1]), q[2], 1.0, Vector3.ZERO, true, t)
		for k in 4: put(p + ["Book_Stack_1", "Scroll_1", "Book_7", "Scroll_2"][k], Vector3(q[0], y + 0.83, q[1]) + Vector3(k * 0.62 - 0.95, 0.02 if k != 2 else 0.05, randf_range(-0.2, 0.2)).rotated(Vector3.UP, deg_to_rad(q[2])), randf() * 360, 1.2, Vector3.ZERO, false)
		put(p + "CandleStick_Triple", Vector3(q[0], y + 0.81, q[1] - 0.25), 20, 0.9, Vector3.ZERO, false, {"salt": 0.1}); var o := Fx.orb(Color(1.0, 0.72, 0.36), 0.05); o.position = Vector3(q[0], y + 1.32, q[1] - 0.25); add_child(o); _omni(Vector3(q[0], y + 1.9, q[1]), Color(1.0, 0.72, 0.40), 2.6, 7.0, q[0] < -3.0 and q[0] > -5.0).light_specular = 0.15
	for q: Array in [[-4.9, -1.5, 180], [-3.4, -3.8, 10], [-9.8, 9.6, 170], [21.9, 7.8, 90]]: put(p + "Chair_1", Vector3(q[0], -1.2 if q[0] > 19.0 else 0.0, q[1]), q[2] + randf_range(-20, 20), 1.0, Vector3.ZERO, false, t)
	wandlaterne(Vector3(-18.6, 2.6, -4.2), 90, true); wandlaterne(Vector3(-12.0, 2.9, -10.85), 0, false); wandlaterne(Vector3(-18.6, 2.6, 5.6), 90, false)
	var bl := []; for i in 34: var z := randf_range(-9.5, 9.6); bl.append(ort(Vector3(randf_range(-17, 1.2), 0.05, z), randf() * 360, randf_range(0.9, 1.4)))
	menge(p + "Book_5", bl.slice(0, 18), {"tint": Color(0.62, 0.54, 0.46)}); menge(p + "Scroll_1", bl.slice(18), {"tint": Color(0.92, 0.88, 0.76)})
	for q: Array in [[4.6, -7.6, 9], [16.6, 6.0, 11], [12.4, 0.6, 13], [28.6, -8.6, 12]]: _crystals(Vector3(q[0], -2.4, q[1]), q[2], 0.95)
	_crystals(Vector3(-0.2, 0, 9.0), 9, 0.7); _crystals(Vector3(27.8, -1.2, 10.0), 8, 0.7)
	for q: Array in [["Barrel", 21.0, -1.4], ["Crate_Metal", 29.6, -1.4], ["Chest_Wood", 27.8, -9.4], ["Crate_Wooden", 22.6, -1.2], ["Cage_Small", 13.4, 8.8]]: put(p + str(q[0]), Vector3(q[1], -2.4, q[2]), randf() * 360)
	for q: Array in [[8.4, 1.6, -4.8], [16.4, 1.4, -7.6], [13.4, 1.2, 4.0]]: var li := _omni(Vector3(q[0], -1.3, q[2]), Color(0.32, 0.80, 0.78), q[1], 7.5, false); li.light_specular = 0.05
	# Buecher treiben auf dem Wasser und heben sich mit ihm
	for i in 16: var x := randf_range(3.4, 18.0); var z := randf_range(-9.6, 9.4); if (z < 4.4 or z > 9.0): var b := put(p + ["Book_7", "Book_5"][i % 2], Vector3(x, 0, z), randf() * 360, 1.4, Vector3.ZERO, false, {"tint": Color(0.6, 0.55, 0.48)}); _treibt.append(b)
	# Pegelsaeule neben dem Rad: drei Marken, die aktuelle leuchtet
	quader(Vector3(0.8, 1.9, -9.6), Vector3(0.5, 4.2, 0.5), stoff(STEIN, Color(0.7, 0.74, 0.70)), 0, true)
	for i in 3: _marken.append(birne(Vector3(1.09, 1.0 + i * 1.2, -9.34), Color.BLACK, 0.17)); quader(Vector3(0.8, 0.72 + i * 1.2, -9.6), Vector3(0.6, 0.07, 0.6), stoff(STEIN, Color(0.9, 0.94, 0.9)))
	# Lose Seiten in der Luft
	var g := CPUParticles3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.16, 0.22); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.86, 0.84, 0.74); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; qm.material = mt; g.mesh = qm; g.amount = 26; g.lifetime = 14.0; g.preprocess = 14.0; g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; g.emission_box_extents = Vector3(17, 0.6, 9); g.position = Vector3(-2, 6.0, -2); g.gravity = Vector3(0, -0.02, 0); g.direction = Vector3.DOWN; g.initial_velocity_min = 0.3; g.initial_velocity_max = 0.6; g.angular_velocity_min = -40; g.angular_velocity_max = 40; g.angle_max = 360; add_child(g)

func _floesse() -> void:
	for i in 4: _floss(Vector3(9.05 + i * 2.95, 0, 6.8), Vector2(2.95, 3.2), 1)
	for q: Array in [[3.45, -6.75, 4.2, 2.6], [7.2, -6.75, 3.3, 2.6], [10.5, -6.75, 3.3, 2.6], [10.5, -9.75, 3.0, 3.4]]: _floss(Vector3(q[0], 0, q[1]), Vector2(q[2], q[3]), 2)
	# Wehre: unsichtbare Sperren je Wasserstand
	for q: Array in [[Vector2(2.3, 5.0), Vector2(2.3, 8.6), [2]], [Vector2(2.1, -8.3), Vector2(2.1, -5.2), [0, 1]], [Vector2(19.2, 4.9), Vector2(19.2, 8.7), [0, 2]],
		[Vector2(11.0, 4.95), Vector2(19.2, 4.95), [1]], [Vector2(11.0, 8.65), Vector2(19.2, 8.65), [1]], [Vector2(2.4, -5.3), Vector2(12.3, -5.3), [2]], [Vector2(12.2, -5.3), Vector2(12.2, -10.6), [2]], [Vector2(2.4, -8.2), Vector2(8.9, -8.2), [2]], [Vector2(8.9, -8.2), Vector2(8.9, -10.6), [2]]]:
		var a: Vector2 = q[0]; var b: Vector2 = q[1]; var v := b - a; _wehr.append([_solid(Vector3((a.x + b.x) * 0.5, 0.6, (a.y + b.y) * 0.5), Vector3(v.length() + 0.3, 7, 0.3), -v.angle()), q[2]])

func _floss(at: Vector3, gr: Vector2, stand: int) -> void:
	var n := Node3D.new(); n.position = at; _stat.add_child(n); var m := stoff(HOLZ, Color(0.50, 0.46, 0.38), 0.6); var anz := int(gr.x / 0.46)
	for i in anz: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(gr.x / anz * 0.93, 0.16, gr.y + randf_range(-0.16, 0.16)); b.mesh = bm; b.position = Vector3((i + 0.5) * gr.x / anz - gr.x * 0.5, -0.08 + randf_range(-0.015, 0.015), 0); b.material_override = m; n.add_child(b)
	for z: float in [-gr.y * 0.32, gr.y * 0.32]: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(gr.x * 0.98, 0.12, 0.22); b.mesh = bm; b.position = Vector3(0, -0.2, z); b.material_override = m; n.add_child(b)
	var k := StaticBody3D.new(); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(gr.x + 0.06, 0.2, gr.y); c.shape = s; c.position.y = -0.1; k.add_child(c); n.add_child(k); _fl.append([n, c, stand])

func _hoehe_floss(q: Array) -> float: return {0: -2.26, 1: -1.2, 2: -1.2 if q[2] == 1 else 0.0}[pegel]
func _stelle_pegel(sofort: bool) -> void:
	for q: Array in _wehr: ((q[0] as Node).get_child(0) as CollisionShape3D).set_deferred("disabled", not pegel in q[1]); if sofort: ((q[0] as Node).get_child(0) as CollisionShape3D).disabled = not pegel in q[1]
	for q: Array in _fl: (q[1] as CollisionShape3D).disabled = pegel != q[2]
	for i in _marken.size(): ((_marken[i] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(0.7, 2.9, 2.6) if i == pegel else Color(0.05, 0.09, 0.09)
	var z := 0.0 if sofort else 2.6
	if sofort:
		_wa.position.y = PEGEL[pegel]; for q: Array in _fl: (q[0] as Node3D).position.y = _hoehe_floss(q)
		for b: Node3D in _treibt: b.position.y = PEGEL[pegel] + 0.03 if pegel > 0 else -2.33
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE); tw.tween_property(_wa, "position:y", PEGEL[pegel], z)
	for q: Array in _fl: tw.tween_property(q[0], "position:y", _hoehe_floss(q), z)
	for b: Node3D in _treibt: tw.tween_property(b, "position:y", PEGEL[pegel] + 0.03 if pegel > 0 else -2.33, z)
	tw.tween_property(_radbild, "rotation:z", _radbild.rotation.z + TAU, z); await tw.finished

## Das Rad dreht sich: Wasser faellt oder steigt, wer noch unten steht, wird heraufgeholt, danach gilt eine neue Wegkarte.
func _dreh(n: int) -> void:
	await _ruhe()
	if n == pegel or _dreht or _over: return
	_dreht = true; pegel = n; State.flags["pegel"] = n; State.flags["pegel_folge"] = (int(State.flags.get("pegel_folge", 2)) * 10 + n + 1) % 1000
	Sfx.play("sog", RAD); Sfx.play("bruch", RAD); Game.shake = 0.35; Game.message.emit("Das Wasser %s: %s" % ["fällt" if n < 1 else "steht neu", NAMEN[n]] if n != 2 else "Das Wasser steigt: Flut", Hud.TEAL)
	var l := party.leader(); var k := 0
	for m in party.members:
		if m != l and (m.global_position.x > 1.6 or m.flach(l.global_position) > 9.0): m.global_position = l.global_position + Vector3(-1.2 - 0.8 * (k % 2), 0.2, 1.0 + 0.7 * k); m.velocity = Vector3.ZERO
		k += 1
	for q: Variant in _unten: if is_instance_valid(q): (q as Actor).queue_free()
	_unten.clear(); await _stelle_pegel(false); _nav.bake_navigation_mesh(DisplayServer.get_name() != "headless"); _bevoelkern(); _dreht = false; _sichern()

func _inhalt() -> void:
	if State.quests.has("markt"): State.quest("markt", 2)
	State.quest("archiv", 1); var f := State.flags
	# Das Rad im Lesesaal
	_radbild = Node3D.new(); _radbild.position = RAD + Vector3(0, 1.35, -0.7); add_child(_radbild); var me := Materials.make("MI_Trim_Metal", {"wetness": 0.6, "salt": 0.35, "tint": Color(0.85, 0.66, 0.42)})
	var to := TorusMesh.new(); to.inner_radius = 0.86; to.outer_radius = 1.0; to.rings = 40; to.ring_segments = 10; var tm := MeshInstance3D.new(); tm.mesh = to; tm.rotation.x = PI * 0.5; tm.material_override = me; _radbild.add_child(tm)
	for i in 4: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(2.3, 0.10, 0.10); b.mesh = bm; b.rotation.z = PI * i / 4.0; b.material_override = me; _radbild.add_child(b)
	quader(RAD + Vector3(0, 0.75, -1.05), Vector3(0.5, 1.7, 0.4), stoff(STEIN, Color(0.62, 0.68, 0.66)), 0, true); _omni(RAD + Vector3(0.6, 2.4, 0.6), Color(1.0, 0.74, 0.42), 2.4, 6.5, false)
	ding(RAD, "Das Pegelrad", "pegelrad", func() -> bool: return not _dreht, 0.5)
	lager(LAGER); ding(Vector3(-17.2, 0, 1.4), "Hinauf zum Zollhof", "archiv_zurueck", Callable(), 0.3)
	ding(Vector3(-4.2, 0, -1.5), "Aufgeschlagenes Findbuch", "findbuch", Callable(), 0.2)
	# Kartenzimmer
	_karte(Vector3(24.4, 0.35, 2.2)); ding(Vector3(24.4, -1.2, 3.2), "Gezeitenkarte", "gezeitenkarte", Callable(), 0.4); _omni(Vector3(24.4, 0.6, 3.6), Color(1.0, 0.76, 0.46), 2.2, 6.0, false).light_specular = 0.1
	put("props/Chest_Wood", Vector3(27.6, -1.2, 5.0), 250, 1.1, Vector3.ZERO, true, {"tint": Color(0.66, 0.6, 0.5)}); ding(Vector3(27.0, -1.2, 5.2), "Lotsentruhe", "truhe_archiv", func() -> bool: return not f.has("truhe_archiv"), 0.2)
	# Magazintor und das, was dahinter liegt
	var gi := _gitter(MAGAZIN + Vector3(0, 1.3, 0), 3.0, 2.6, true)
	sperre("magazin_offen", gi, MAGAZIN + Vector3.UP * 1.5, Vector3(0.6, 5, 3.4), func(n: Node3D) -> void: n.create_tween().tween_property(n, "position:y", -4.4, 1.2))
	ding(MAGAZIN + Vector3(-1.0, 0, 0), "Magazintor", "magazintor", func() -> bool: return pegel == 0 and not State.flags.has("magazin_offen"), 0.4)
	put("props/Table_Large", Vector3(29.6, -2.4, -5.4), 90, 1.0, Vector3.ZERO, true, {"salt": 0.6}); put("props/Book_7", Vector3(29.6, -1.53, -5.0), 30, 2.0, Vector3.ZERO, false); put("props/Key_Gold", Vector3(29.5, -1.55, -6.2), 30, 1.6, Vector3.ZERO, false)
	ding(Vector3(28.7, -2.4, -4.7), "Register der letzten Ebbe", "register", func() -> bool: return pegel == 0, 0.0)
	ding(Vector3(28.7, -2.4, -6.7), "Schwere Kurbel", "flutkurbel", func() -> bool: return pegel == 0 and not State.flags.has("flutkurbel"), 0.0)
	ding(Vector3(27.8, -2.4, -8.6), "Fach ohne Nummer", "fach", func() -> bool: return pegel == 0 and not State.flags.has("maren_spur") and "sefka" in State.gruppe, 0.0)
	_omni(Vector3(28.4, -0.4, -5.4), Color(0.36, 0.92, 0.86), 2.2, 7.0, false)
	# Taufkapelle
	var kt := _gitter(KAPELLE + Vector3(0, 1.5, 0.3), 3.1, 3.0, false)
	sperre("kapelle_offen", kt, KAPELLE + Vector3(0, 1.5, 0.3), Vector3(3.4, 5, 0.6), func(n: Node3D) -> void: n.create_tween().tween_property(n, "position:y", -2.2, 1.6))
	ding(KAPELLE + Vector3(0, 0, 1.4), "Tor der Taufkapelle", "kapellentor", func() -> bool: return pegel == 2 and not State.flags.has("kapelle_offen"), 0.3)
	ding(BUCH + Vector3(0, 0, 0.7), "Das Taufbuch", "taufbuch", Callable(), 0.3); ding(Vector3(14.0, 0, -19.4), "Stufen zum Glockenturm", "turmtreppe", Callable(), 0.4)
	_haken()

## Neunundzwanzig Haken an der Wand des Magazins, am letzten sitzt Harro
func _haken() -> void:
	var ei := Materials.make("MI_Trim_Metal", {"wetness": 0.6, "salt": 0.4, "tint": Color(0.70, 0.56, 0.36)}); var leer := State.flags.has("marken_da")
	for i in 29:
		var p := Vector3(31.2, -0.5 - 0.42 * (i / 10), -8.6 + 0.34 * (i % 10)); quader(p, Vector3(0.12, 0.05, 0.05), ei)
		if not leer: quader(p + Vector3(-0.05, -0.15, 0), Vector3(0.03, 0.17, 0.13), ei)
	if not State.flags.has("harro_gab") and not State.flags.has("harro_genommen"): var n := Npc.neu("ertrunkener", Vector3(30.2, -2.4, -5.0), 270, "Sitting_Idle"); add_child(n); _npcs["harro"] = [n]

## Grosse Karte der alten Stadt, aus Rauschen gezeichnet: Kueste, Tiefenlinien, Raster
func _karte(at: Vector3) -> void:
	var b := 320; var h := 170; var im := Image.create(b, h, true, Image.FORMAT_RGB8); var r := FastNoiseLite.new(); r.seed = 5; r.frequency = 0.013; r.fractal_octaves = 4; var tinte := Color(0.20, 0.13, 0.08)
	for y in h: for x in b:
		var v := r.get_noise_2d(x, y) + (x - 170.0) / 420.0; var c := Color(0.80, 0.68, 0.46).lerp(Color(0.62, 0.50, 0.32), absf(r.get_noise_2d(x * 3.0, y * 3.0)))
		if v > 0.02: c = c.lerp(Color(0.30, 0.44, 0.42), 0.35)
		if absf(v - 0.02) < 0.008 or (v > 0.02 and absf(fposmod(v, 0.09) - 0.045) < 0.0035): c = c.lerp(tinte, 0.85)
		if x % 40 == 0 or y % 40 == 0: c = c.lerp(tinte, 0.16)
		if v < -0.05 and v > -0.24 and (x / 6 + y / 5) % 2 == 0 and x % 6 > 1 and y % 5 > 1: c = c.lerp(tinte, 0.45)
		if x < 5 or y < 5 or x > b - 6 or y > h - 6: c = c.lerp(tinte, 0.6)
		im.set_pixel(x, y, c)
	im.generate_mipmaps(); var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im); m.roughness = 0.9; var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(3.9, 2.05); mi.mesh = q; mi.position = at; mi.rotation_degrees.x = -7; mi.material_override = m; add_child(mi)
	for y: float in [-1.06, 1.06]: quader(at + Vector3(0, y, 0.0), Vector3(4.2, 0.09, 0.12), stoff(HOLZ, Color(0.42, 0.30, 0.22), 0.8))

func _gitter(at: Vector3, breit: float, h: float, quer: bool) -> Node3D:
	var n := Node3D.new(); n.position = at; if quer: n.rotation.y = PI * 0.5
	_stat.add_child(n); var me := Materials.make("MI_Trim_Metal", {"wetness": 0.6, "salt": 0.5, "tint": Color(0.80, 0.64, 0.42)}); var teile := [[Vector3(0, h * 0.36, 0), Vector3(breit, 0.14, 0.14)], [Vector3(0, -h * 0.36, 0), Vector3(breit, 0.14, 0.14)]]
	for i in 7: teile.append([Vector3((i - 3) * breit / 7.0, 0, 0), Vector3(0.11, h, 0.11)])
	for q: Array in teile: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = q[1]; b.mesh = bm; b.position = q[0]; b.material_override = me; n.add_child(b)
	return n

var _unten: Array = []
func _feinde() -> void:
	gruppe(0, [["schreiber", -9.4, -8.4], ["ertrunkener", -9.0, -5.6], ["ertrunkener", -8.4, -3.4]], 7.0)
	falle(3, Vector3(-3.0, 0, 7.4), 4.0, [["irrlicht", -0.6, 6.0], ["salzling", -4.4, 9.2], ["salzling", -1.0, 8.8]])
	_bevoelkern()

## Was unter Wasser liegt, kaempft nicht: jeder Stand bringt nur seine eigenen Gegner mit.
func _bevoelkern() -> void:
	_fallen = _fallen.filter(func(q: Array) -> bool: return q[0].x < 2.0)
	match pegel:
		0:
			falle(20, Vector3(12.6, 0, 3.0), 5.0, [["ertrunkener", 10.6, 0.6], ["wattling", 14.6, 5.2], ["wattling", 12.4, -1.4], ["schreiber", 17.0, 0.0]])
			if not State.flags.has(_tot(24)): var a := _spawn("aktenfresser", Vector3(25.4, -2.1, -5.2), false, 24); a.sicht = 6.5; a.facing = -PI * 0.5; _unten.append(a)
			for i in 2: if not State.flags.has(_tot(25 + i)): var b := _spawn("schreiber", Vector3(27.0, -2.1, -8.0 + i * 5.4), false, 25 + i); b.sicht = 6.5; b.facing = -PI * 0.5; _unten.append(b)
		1: falle(10, Vector3(22.0, 0, 6.8), 2.6, [["schreiber", 26.4, 8.8], ["ertrunkener", 24.8, 4.6], ["irrlicht", 27.0, 6.6], ["ertrunkener", 23.4, 9.6]])
		2: if State.flags.has("kapelle_offen"): _chor()
func _chor() -> void: falle(30, Vector3(10.5, 0, -14.6), 2.6, [["chor", 7.4, -17.4], ["chor", 13.6, -17.4], ["echo", 7.0, -14.4], ["echo", 14.0, -14.2]])

func _gefallen(a: Actor, nr: int) -> void:
	if a.unit == "aktenfresser" and nr >= 0: Game.message.emit("Aus seinem Bauch fallen dreihundert Jahre Papier", Hud.GOLD)

var _stimme := false
func _tick(_d: float) -> void:
	if not State.flags.has("archiv_begonnen") and hud.fade < 0.05 and not Game.talking: State.flags["archiv_begonnen"] = 1; _rede("archiv_start", null)
	# Tiefen Schlaf der Floesse: leichtes Wiegen, wo sie tragen
	if pegel > 0 and not _dreht: for i in _fl.size(): if _fl[i][2] == pegel: (_fl[i][0] as Node3D).rotation.z = sin(State.zeit * 0.9 + i) * 0.008

func _ereignis(n: String) -> void:
	match n:
		"pegel0": _dreh(0)
		"pegel1": _dreh(1)
		"pegel2": _dreh(2)
		"magazin_auf": oeffne_sperre("magazin_offen")
		"kapelle_auf": oeffne_sperre("kapelle_offen"); _chor()
		"schlag4": await schlagkarte(4, "Der vierte Schlag", "Noch zwei, dann kommt das Wasser zurück", "archiv")
		"harro_weg": npc_weg("harro")
		"konflikt":
			await _ruhe(); if not _npcs.has("dorrin"): var do := Npc.neu("dorrin", Vector3(14.0, 0, -15.6), 250); add_child(do); _npcs["dorrin"] = [do]
			_rede("konflikt", _npcs.dorrin[0])
		"kapelle_leer": await _ruhe(); npc_weg("dorrin")
		"zum_markt": await _ruhe(); reise("markt", "archiv")
		"zum_turm": await _ruhe(); reise("turm", "")
