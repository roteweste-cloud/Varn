class_name Themen
## Aussehen der Laender: Boden, Licht, Randbewuchs. Farben in linear gedachten sRGB-Werten.
## boden = [Textur, Farbe a, Farbe b], weg, fels = [Textur, Farbe], rand = [Netz, Dichte, von, bis, kleinste, groesste Groesse, Farbe, nur hinten], streu = dasselbe fuer innen
const PFLASTER := "ph_cobblestone_floor_08"
const SCHIEFER := "ph_castle_wall_slates"
const FELS := "ph_rock_wall_10"
const HOLZ := "ph_wood_planks_grey"
const MAUER := "ph_broken_wall"
const D := {
	"karr": {"boden": [FELS, Color(0.60, 0.53, 0.43), Color(0.47, 0.44, 0.38)], "weg": [PFLASTER, Color(0.70, 0.62, 0.51)], "fels": [FELS, Color(0.52, 0.45, 0.37)], "nass": 0.25, "klippe": 3.4, "wasser": -0.75, "muster": 0.7,
		"himmel": Color(0.20, 0.25, 0.28), "umgebung": [Color(0.52, 0.60, 0.66), 0.62], "sonne": [Color(1.0, 0.86, 0.68), 1.35, Vector3(-42, -35, 0)], "dunst": [Color(0.36, 0.40, 0.40), 0.007], "lampe": Color(1.0, 0.76, 0.46), "klang": "ambiente_kai",
		"rand": [["fels", 0.30, 0.3, 2.2, 0.5, 1.5, Color(0.56, 0.49, 0.41), false], ["muschel", 0.16, 0.2, 1.4, 0.35, 0.9, Color(0.80, 0.68, 0.56), false], ["rippe", 0.05, 0.8, 2.4, 1.2, 2.4, Color(0.82, 0.75, 0.63), true]], "streu": [["kiesel", 0.07, 0, 0, 0.12, 0.34, Color(0.62, 0.56, 0.48), false], ["muschel", 0.02, 0, 0, 0.14, 0.3, Color(0.85, 0.72, 0.62), false]]},
	"molen": {"boden": [HOLZ, Color(0.52, 0.43, 0.33), Color(0.44, 0.38, 0.31)], "weg": [HOLZ, Color(0.62, 0.52, 0.40)], "fels": [HOLZ, Color(0.30, 0.25, 0.20)], "nass": 0.0, "klippe": 0.0, "wasser": -0.55, "muster": 0.95,
		"himmel": Color(0.26, 0.36, 0.42), "umgebung": [Color(0.58, 0.68, 0.74), 0.68], "sonne": [Color(1.0, 0.92, 0.76), 1.55, Vector3(-52, -30, 0)], "dunst": [Color(0.42, 0.52, 0.55), 0.005], "lampe": Color(1.0, 0.72, 0.40), "klang": "ambiente_kai",
		"rand": [["pfosten", 0.22, -0.1, 0.3, 0.8, 1.3, Color(0.38, 0.31, 0.24), false], ["tonne", 0.05, -0.1, 0.4, 0.7, 1.0, Color(0.66, 0.50, 0.34), false]], "streu": [["tau", 0.012, 0, 0, 0.6, 1.0, Color(0.72, 0.62, 0.45), false]]},
	"sirrin": {"boden": [SCHIEFER, Color(0.17, 0.21, 0.31), Color(0.13, 0.17, 0.27)], "weg": [PFLASTER, Color(0.32, 0.36, 0.48)], "fels": [SCHIEFER, Color(0.16, 0.18, 0.28)], "nass": 0.35, "klippe": 4.2, "wasser": -9.0, "muster": 0.7,
		"himmel": Color(0.018, 0.022, 0.055), "umgebung": [Color(0.28, 0.34, 0.60), 0.55], "sonne": [Color(0.66, 0.74, 1.0), 0.95, Vector3(-50, -25, 0)], "dunst": [Color(0.08, 0.09, 0.20), 0.009], "lampe": Color(0.72, 0.80, 1.0), "klang": "ambiente_turm",
		"rand": [["fels", 0.22, 0.3, 2.4, 0.6, 1.8, Color(0.20, 0.23, 0.35), true], ["halm", 0.55, -0.2, 1.4, 0.5, 1.1, Color(0.30, 0.42, 0.60), false], ["lichtblume", 0.10, -0.3, 1.0, 0.4, 0.9, Color(0.55, 0.70, 1.0), false]], "streu": [["halm", 0.05, 0, 0, 0.25, 0.5, Color(0.26, 0.36, 0.52), false]]},
	"umbrer": {"boden": [FELS, Color(0.13, 0.15, 0.16), Color(0.09, 0.11, 0.13)], "weg": [FELS, Color(0.21, 0.23, 0.23)], "fels": [FELS, Color(0.11, 0.12, 0.14)], "nass": 0.6, "klippe": 5.0, "wasser": -9.0, "muster": 0.85, "ader": [Color(0.10, 0.62, 0.60), 0.28],
		"himmel": Color(0.004, 0.008, 0.012), "umgebung": [Color(0.16, 0.32, 0.36), 0.36], "sonne": [Color(0.40, 0.70, 0.78), 0.34, Vector3(-64, -20, 0)], "dunst": [Color(0.015, 0.05, 0.06), 0.022], "lampe": Color(0.30, 0.95, 0.85), "klang": "ambiente_archiv",
		"rand": [["fels", 0.34, 0.3, 2.4, 0.6, 2.0, Color(0.14, 0.15, 0.17), false], ["koralle", 0.16, 0.0, 1.6, 0.5, 1.3, Color(0.42, 0.16, 0.22), false], ["leuchtpilz", 0.09, -0.2, 1.2, 0.3, 0.9, Color(0.20, 0.90, 0.80), false]], "streu": [["kiesel", 0.06, 0, 0, 0.12, 0.35, Color(0.20, 0.21, 0.22), false]]},
	"salz": {"boden": [SCHIEFER, Color(0.46, 0.52, 0.53), Color(0.32, 0.39, 0.41)], "weg": [PFLASTER, Color(0.42, 0.46, 0.46)], "fels": [SCHIEFER, Color(0.36, 0.44, 0.46)], "nass": 0.55, "klippe": 3.6, "wasser": -0.6, "muster": 0.75,
		"himmel": Color(0.035, 0.06, 0.07), "umgebung": [Color(0.34, 0.52, 0.56), 0.5], "sonne": [Color(0.72, 0.90, 0.98), 0.95, Vector3(-52, -28, 0)], "dunst": [Color(0.10, 0.19, 0.21), 0.011], "lampe": Color(0.40, 0.92, 0.86), "klang": "ambiente_watt",
		"rand": [["kristall", 0.20, 0.0, 2.0, 0.4, 1.6, Color(0.62, 0.92, 0.92), false], ["fels", 0.18, 0.3, 2.0, 0.5, 1.4, Color(0.42, 0.48, 0.49), false]], "streu": [["kristall", 0.012, 0, 0, 0.12, 0.3, Color(0.75, 0.95, 0.95), false], ["kiesel", 0.05, 0, 0, 0.12, 0.3, Color(0.5, 0.55, 0.55), false]]},
	"stadt": {"boden": [PFLASTER, Color(0.40, 0.39, 0.37), Color(0.32, 0.32, 0.32)], "weg": [PFLASTER, Color(0.50, 0.47, 0.43)], "fels": [MAUER, Color(0.34, 0.32, 0.30)], "nass": 0.45, "klippe": 0.0, "wasser": -0.9, "muster": 0.9,
		"himmel": Color(0.10, 0.13, 0.17), "umgebung": [Color(0.40, 0.50, 0.60), 0.55], "sonne": [Color(1.0, 0.82, 0.62), 1.05, Vector3(-46, -32, 0)], "dunst": [Color(0.20, 0.24, 0.27), 0.009], "lampe": Color(1.0, 0.68, 0.34), "klang": "ambiente_kai",
		"rand": [["fels", 0.05, 0.4, 2.0, 0.3, 0.8, Color(0.4, 0.4, 0.38), false]], "streu": [["kiesel", 0.02, 0, 0, 0.08, 0.18, Color(0.5, 0.48, 0.44), false]]},
	"nacht": {"wie": "stadt", "himmel": Color(0.012, 0.022, 0.04), "umgebung": [Color(0.22, 0.32, 0.46), 0.42], "sonne": [Color(0.54, 0.70, 0.92), 0.72, Vector3(-52, -28, 0)], "dunst": [Color(0.05, 0.09, 0.13), 0.011]},
	"schiff": {"wie": "molen", "himmel": Color(0.14, 0.20, 0.25), "umgebung": [Color(0.46, 0.56, 0.64), 0.60], "sonne": [Color(1.0, 0.84, 0.64), 1.3, Vector3(-40, -40, 0)], "wasser": -1.7, "steil": true, "rand": [], "streu": []},
	"tiefe": {"boden": [FELS, Color(0.36, 0.23, 0.20), Color(0.27, 0.19, 0.18)], "weg": [FELS, Color(0.42, 0.30, 0.25)], "fels": [FELS, Color(0.38, 0.23, 0.20)], "nass": 0.75, "klippe": 4.6, "wasser": -9.0, "muster": 0.8, "ader": [Color(0.95, 0.36, 0.14), 0.14],
		"himmel": Color(0.014, 0.008, 0.008), "umgebung": [Color(0.44, 0.30, 0.28), 0.42], "sonne": [Color(1.0, 0.74, 0.58), 0.55, Vector3(-62, -24, 0)], "dunst": [Color(0.09, 0.045, 0.035), 0.016], "lampe": Color(1.0, 0.58, 0.30), "klang": "ambiente_archiv",
		"rand": [["rippe", 0.10, 0.4, 2.2, 1.0, 2.6, Color(0.72, 0.62, 0.52), true], ["fels", 0.24, 0.3, 2.4, 0.5, 1.8, Color(0.36, 0.24, 0.21), false], ["knolle", 0.12, 0.0, 1.4, 0.3, 0.9, Color(0.62, 0.30, 0.24), false]], "streu": [["knolle", 0.02, 0, 0, 0.12, 0.3, Color(0.55, 0.30, 0.25), false]]},
	"innen": {"boden": [HOLZ, Color(0.40, 0.29, 0.21), Color(0.34, 0.25, 0.19)], "weg": [HOLZ, Color(0.46, 0.34, 0.24)], "fels": [MAUER, Color(0.34, 0.29, 0.25)], "nass": 0.0, "klippe": 0.0, "wand": 3.0, "wasser": -9.0, "muster": 0.95, "steil": true,
		"himmel": Color(0.008, 0.007, 0.008), "umgebung": [Color(0.48, 0.42, 0.40), 0.46], "sonne": [Color(1.0, 0.86, 0.70), 0.42, Vector3(-60, -30, 0)], "dunst": [Color(0.05, 0.04, 0.035), 0.004], "lampe": Color(1.0, 0.68, 0.36), "klang": "ambiente", "rand": [], "streu": []},
	"halle": {"wie": "innen", "boden": [SCHIEFER, Color(0.36, 0.36, 0.38), Color(0.28, 0.29, 0.32)], "weg": [PFLASTER, Color(0.44, 0.42, 0.42)], "fels": [SCHIEFER, Color(0.36, 0.36, 0.39)], "nass": 0.2, "wand": 4.0, "umgebung": [Color(0.40, 0.46, 0.56), 0.46], "sonne": [Color(0.80, 0.88, 1.0), 0.5, Vector3(-60, -30, 0)]},
	"siebte": {"boden": [SCHIEFER, Color(0.74, 0.70, 0.62), Color(0.62, 0.62, 0.56)], "weg": [PFLASTER, Color(0.84, 0.79, 0.69)], "fels": [SCHIEFER, Color(0.70, 0.68, 0.62)], "nass": 0.1, "klippe": 2.2, "wasser": -0.8, "muster": 0.6,
		"himmel": Color(0.20, 0.42, 0.46), "umgebung": [Color(0.62, 0.78, 0.80), 0.78], "sonne": [Color(1.0, 0.95, 0.80), 1.35, Vector3(-58, -30, 0)], "dunst": [Color(0.34, 0.54, 0.56), 0.008], "lampe": Color(1.0, 0.84, 0.54), "klang": "ambiente",
		"rand": [["halm", 0.50, -0.3, 1.8, 0.5, 1.2, Color(0.72, 0.66, 0.34), false], ["busch", 0.12, 0.2, 2.0, 0.5, 1.3, Color(0.36, 0.48, 0.30), false], ["fels", 0.08, 0.4, 2.0, 0.4, 1.0, Color(0.72, 0.69, 0.62), false]], "streu": [["halm", 0.03, 0, 0, 0.2, 0.4, Color(0.66, 0.62, 0.34), false]]},
}
static func hole(n: String, mehr := {}) -> Dictionary:
	var t: Dictionary = D[n].duplicate(true); if t.has("wie"): t = hole(t.wie).merged(t, true)
	t.merge(mehr, true); return t
