class_name Zuege
## Bewegungen der Faehigkeiten als Choreografie. Jede besteht aus Zuegen (Ausholen, Treffer, Nachschwung) zu den Trefferzeiten der alten Bewegung,
## damit Steuerung und Balance gleich bleiben. tools/zuege.tscn rechnet daraus fertige Animationen nach PFAD, im Spiel wird nur geladen.
const PFAD := "res://art/models/anim/zuege.res"
static var _lib: AnimationLibrary
static func bibliothek() -> AnimationLibrary:
	if _lib == null: _lib = load(PFAD) if ResourceLoader.exists(PFAD) else AnimationLibrary.new()
	return _lib
static func name_von(id: String, schritt: int) -> String: return "%s_%d" % [id, schritt]
static func gibt(id: String, schritt: int) -> bool: return bibliothek().has_animation(name_von(id, schritt))

## Klinge schwingt durch die Luft: bei Zweihandwaffen bleibt die linke Hand am Schaft
static func schwingt(id: String, schritt: int) -> bool: return T[id][schritt][0][0] in ["quer", "rueck", "schraeg", "auf", "hoch", "stich", "stab", "wehr"]

static func wirft(id: String) -> bool: return T[id][0][0][0] == "wurf"

## Kanaele einer Haltung. Winkel in Grad: 0 = nach vorn, positiv = zur eigenen linken Seite. Masse in Metern
## r, l = Hand [Winkel um den Koerper, Abstand, Hoehe]   rk, lk = Richtung der Waffe [Winkel, Neigung nach oben]
## o = Brust, bd = Becken [drehen, vorbeugen, seitlich]  b = Becken verschoben [links, hoch, vor]  k = Kopf [drehen, nicken]
## fl, fr = Fuss [links, vor, gedreht]  d = ganzer Koerper gedreht  s = Sprunghoehe  lf, rf = Faust 0..1  zw = linke Hand am Schaft
const STAND := {"r": [-42, 0.34, 1.02], "rk": [6, 38], "l": [40, 0.32, 1.06], "lk": [-10, 40], "o": [-14, 6, 0], "bd": [-10, 2, 0], "b": [0, -0.06, 0], "k": [0, 4], "fl": [0.13, 0.17, 8], "fr": [-0.15, -0.17, -38], "d": [0], "s": [0], "lf": [0.6], "rf": [1.0], "zw": [0], "zo": [-0.36]}
## Grundhaltung im Kampf je Waffe, dazu der ruhige Stand mit aufgestelltem Stab oder Speer
const HALTUNG := {
	"klinge": {},
	"dolch": {"r": [-36, 0.38, 1.10], "rk": [16, 14], "l": [36, 0.40, 1.16], "lk": [-16, 14], "o": [-8, 16, 0], "bd": [-8, 8, 0], "b": [0, -0.13, 0.02], "fl": [0.14, 0.22, 10], "fr": [-0.16, -0.20, -40], "lf": [1.0], "k": [0, -2]},
	"stab": {"r": [-34, 0.32, 1.14], "rk": [34, 58], "zw": [1], "l": [20, 0.34, 1.0], "o": [-20, 4, 0], "bd": [-14, 2, 0]},
	"speer": {"r": [-74, 0.30, 1.06], "rk": [8, 9], "zw": [1], "zo": [0.42], "l": [10, 0.5, 1.1], "o": [-34, 8, 0], "bd": [-22, 4, 0], "b": [0, -0.09, 0], "fl": [0.12, 0.24, 6], "fr": [-0.15, -0.22, -56]},
	"leer": {"r": [-30, 0.36, 1.06], "rk": [0, 30], "l": [34, 0.40, 1.12], "o": [-10, 12, 0], "bd": [-8, 4, 0], "b": [0, -0.10, 0], "rf": [0.4], "lf": [0.4]},
	"wache": {"r": [-62, 0.32, 0.88], "rk": [0, 88], "l": [78, 0.22, 0.84], "lk": [0, -80], "o": [-4, 0, 2], "bd": [-3, 0, -2], "b": [-0.03, -0.012, 0], "k": [4, 2], "fl": [0.10, 0.06, 16], "fr": [-0.09, -0.02, -18], "lf": [0.35]},
}
static func stand(art: String) -> Dictionary: var s := STAND.duplicate(true); s.merge(HALTUNG[art], true); return s
## Welche Waffe eine Faehigkeit fuehrt, danach richtet sich die Haltung davor und danach
static var _wer := {}
static func waffe_von(id: String) -> String:
	if _wer.is_empty():
		for q: Array in [[PathsHero.D, "schattengaenger", "dolch"], [PathsHero.D, "glutweber", "stab"], [PathsParty.D, "netzfaengerin", "speer"]]: for f: Dictionary in q[0][q[1]].pfade: for s: Array in f.skills: _wer[s[0]] = q[2]
		for s: Array in PathsEigen.D.sefka.eigen.skills: _wer[s[0]] = "speer"
		_wer.merge({"stichfolge": "dolch", "kehrtwende": "dolch", "glutball": "stab", "flammenstoss": "stab", "harpune": "speer", "widerhaken": "speer", "fangnetz": "speer", "sog": "speer", "speerwurf": "speer", "kratzen": "leer", "keule": "leer", "irrfunke": "leer", "wuchtschlag": "leer", "walze": "leer", "tintenwurf": "leer", "tintenlache": "leer", "klagelaut": "leer", "choral": "leer", "stimmgabel": "stab", "dissonanz": "stab"})
	return _wer.get(id, "klinge")

## Zuege: [Ausholen, Treffer, Nachschwung]
const Z := {
	# Klinge von rechts nach links
	"quer": [{"r": [-112, 0.46, 1.40], "rk": [-172, 32], "l": [22, 0.46, 1.24], "o": [-54, 2, -5], "bd": [-26, 0, 0], "b": [-0.04, -0.07, -0.10], "fl": [0.12, 0.20, 5], "fr": [-0.16, -0.20, -60]},
		{"r": [-6, 0.66, 1.18], "rk": [-22, 2], "l": [88, 0.46, 1.16], "o": [10, 13, 3], "bd": [6, 6, 0], "b": [0.02, -0.15, 0.13], "fl": [0.13, 0.40, 8], "fr": [-0.16, -0.24, -50]},
		{"r": [96, 0.44, 1.02], "rk": [150, 6], "l": [142, 0.42, 1.02], "o": [58, 12, 6], "bd": [28, 6, 0], "b": [0.05, -0.14, 0.12], "fr": [-0.14, -0.20, -20]}],
	# Rueckhand von links nach rechts
	"rueck": [{"r": [92, 0.36, 1.30], "rk": [158, 26], "l": [66, 0.34, 1.02], "o": [52, 6, 4], "bd": [24, 2, 0], "b": [0.05, -0.08, -0.04]},
		{"r": [-4, 0.66, 1.22], "rk": [16, 0], "l": [76, 0.44, 1.06], "o": [-4, 13, -2], "bd": [-6, 6, 0], "b": [0, -0.15, 0.14], "fr": [-0.12, 0.36, -10], "fl": [0.14, -0.20, 40]},
		{"r": [-112, 0.52, 1.24], "rk": [-158, 10], "l": [48, 0.52, 1.16], "o": [-56, 8, -5], "bd": [-28, 4, 0], "b": [-0.04, -0.12, 0.12]}],
	# Schraeg von oben rechts nach unten links
	"schraeg": [{"r": [-128, 0.34, 1.82], "rk": [-165, 62], "l": [12, 0.48, 1.36], "o": [-44, -10, -10], "bd": [-22, -4, 0], "b": [-0.03, -0.02, -0.11], "fl": [0.12, 0.18, 5]},
		{"r": [-8, 0.66, 1.26], "rk": [-14, 8], "l": [82, 0.40, 1.10], "o": [8, 20, 4], "bd": [6, 8, 0], "b": [0.02, -0.17, 0.16], "fl": [0.13, 0.42, 6]},
		{"r": [78, 0.46, 0.66], "rk": [128, -38], "l": [138, 0.44, 1.08], "o": [48, 30, 8], "bd": [22, 12, 0], "b": [0.04, -0.22, 0.16]}],
	# Von unten links nach oben rechts
	"auf": [{"r": [74, 0.40, 0.72], "rk": [138, -36], "l": [60, 0.30, 1.0], "o": [44, 26, 6], "bd": [20, 10, 0], "b": [0.04, -0.24, -0.02]},
		{"r": [2, 0.66, 1.18], "rk": [18, -4], "l": [80, 0.44, 1.0], "o": [-2, 8, 0], "bd": [-4, 4, 0], "b": [0, -0.10, 0.14], "fr": [-0.12, 0.34, -10], "fl": [0.14, -0.18, 38]},
		{"r": [-96, 0.48, 1.86], "rk": [-120, 62], "l": [52, 0.54, 0.98], "o": [-46, -14, -6], "bd": [-22, -4, 0], "b": [-0.03, -0.01, 0.10]}],
	# Ueber den Kopf gerade herunter
	"hoch": [{"r": [-34, 0.12, 2.02], "rk": [178, 42], "l": [18, 0.30, 1.86], "o": [-16, -20, 0], "bd": [-8, -8, 0], "b": [0, 0.02, -0.12], "fl": [0.13, 0.16, 6]},
		{"r": [-4, 0.68, 1.18], "rk": [0, 6], "l": [14, 0.50, 1.14], "o": [4, 26, 0], "bd": [2, 12, 0], "b": [0, -0.18, 0.18], "fl": [0.13, 0.44, 6]},
		{"r": [4, 0.52, 0.62], "rk": [4, -36], "l": [30, 0.42, 0.72], "o": [8, 44, 0], "bd": [4, 20, 0], "b": [0, -0.30, 0.18]}],
	# Gerader Stich mit Ausfallschritt
	"stich": [{"r": [-86, 0.34, 1.10], "rk": [-4, 4], "l": [16, 0.50, 1.26], "o": [-52, 4, 0], "bd": [-28, 2, 0], "b": [-0.02, -0.12, -0.14], "fl": [0.10, 0.22, 4], "fr": [-0.16, -0.24, -70]},
		{"r": [-3, 0.92, 1.24], "rk": [0, 1], "l": [152, 0.46, 1.20], "o": [30, 16, 0], "bd": [18, 8, 0], "b": [0.02, -0.24, 0.30], "fl": [0.12, 0.56, 4], "fr": [-0.16, -0.34, -60]},
		{"r": [-10, 0.78, 1.20], "rk": [2, 6], "l": [140, 0.42, 1.14], "o": [20, 14, 0], "bd": [12, 8, 0], "b": [0.02, -0.22, 0.24]}],
	# Klinge oder Stab in den Boden
	"boden": [{"r": [-14, 0.26, 1.92], "rk": [0, -84], "l": [14, 0.26, 1.98], "o": [0, -18, 0], "bd": [0, -6, 0], "b": [0, 0.04, -0.06], "k": [0, -10]},
		{"r": [-6, 0.42, 0.98], "rk": [0, -86], "l": [8, 0.42, 1.06], "o": [0, 40, 0], "bd": [0, 16, 0], "b": [0, -0.36, 0.02], "fl": [0.17, 0.30, 12], "fr": [-0.18, -0.26, -24], "k": [0, 20]},
		{"r": [-6, 0.42, 0.94], "rk": [0, -86], "l": [8, 0.42, 1.02], "o": [0, 46, 0], "bd": [0, 18, 0], "b": [0, -0.42, 0.02], "k": [0, 10]}],
	# Wurf ueber die Schulter, Waffe zeigt nach vorn
	"wurf": [{"r": [-142, 0.42, 1.66], "rk": [-6, 8], "l": [4, 0.58, 1.52], "o": [-66, -8, -8], "bd": [-38, -4, 0], "b": [-0.05, -0.08, -0.18], "fl": [0.11, 0.24, 4], "fr": [-0.18, -0.30, -80], "lf": [0.1]},
		{"r": [0, 0.70, 1.62], "rk": [0, 4], "l": [120, 0.42, 1.18], "o": [30, 14, 6], "bd": [18, 8, 0], "b": [0.03, -0.12, 0.20], "fl": [0.13, 0.48, 6]},
		{"r": [54, 0.48, 0.80], "rk": [40, -50], "l": [150, 0.44, 1.10], "o": [56, 36, 8], "bd": [30, 14, 0], "b": [0.04, -0.18, 0.22], "fr": [-0.15, -0.16, -24], "lf": [0.6]}],
	# Netz oder Beutel im Kreis geschleudert
	"schleuder": [{"r": [-150, 0.40, 1.24], "rk": [-20, 20], "l": [-70, 0.36, 1.20], "o": [-74, 8, -4], "bd": [-42, 4, 0], "b": [-0.05, -0.16, -0.10], "lf": [0.9], "fr": [-0.18, -0.22, -80]},
		{"r": [-20, 0.62, 1.46], "rk": [-30, 30], "l": [14, 0.66, 1.56], "o": [22, 2, 4], "bd": [12, 2, 0], "b": [0.03, -0.05, 0.16], "lf": [0.0], "fl": [0.13, 0.42, 8]},
		{"r": [30, 0.50, 1.30], "rk": [20, 30], "l": [70, 0.60, 1.60], "o": [50, 6, 6], "bd": [26, 4, 0], "b": [0.04, -0.07, 0.14], "lf": [0.0]}],
	# Unterhand geworfen, flach ueber den Boden
	"unter": [{"r": [-160, 0.46, 0.86], "rk": [-30, -20], "l": [12, 0.44, 1.20], "o": [-46, 24, -6], "bd": [-28, 10, 0], "b": [-0.03, -0.20, -0.10], "lf": [0.3]},
		{"r": [-10, 0.62, 0.92], "rk": [0, 10], "l": [110, 0.42, 1.10], "o": [16, 24, 0], "bd": [10, 10, 0], "b": [0.02, -0.24, 0.18], "fl": [0.13, 0.46, 6]},
		{"r": [14, 0.52, 1.52], "rk": [10, 50], "l": [130, 0.40, 1.06], "o": [34, 4, 4], "bd": [18, 4, 0], "b": [0.03, -0.10, 0.16]}],
	# Freie Hand stoesst Kraft nach vorn, Waffe bleibt zurueck
	"stoss": [{"r": [-70, 0.36, 1.06], "rk": [-20, 62], "l": [66, 0.24, 1.18], "o": [36, -4, 0], "bd": [18, -2, 0], "b": [0.02, -0.08, -0.12], "lf": [0.5]},
		{"r": [-112, 0.44, 1.12], "rk": [-50, 50], "l": [2, 0.78, 1.40], "o": [-34, 12, 0], "bd": [-18, 6, 0], "b": [-0.02, -0.13, 0.18], "lf": [0.0], "fr": [-0.13, 0.38, -8], "fl": [0.15, -0.20, 40]},
		{"r": [-108, 0.42, 1.10], "rk": [-46, 54], "l": [4, 0.74, 1.46], "o": [-28, 6, 0], "bd": [-14, 4, 0], "b": [-0.02, -0.10, 0.15], "lf": [0.0]}],
	# Stab mit beiden Haenden nach vorn gestossen
	"stab": [{"r": [-92, 0.32, 1.16], "rk": [-16, 20], "zw": [1], "o": [-40, -2, 0], "bd": [-22, 0, 0], "b": [-0.02, -0.10, -0.14], "l": [40, 0.3, 1.1], "fr": [-0.16, -0.24, -60]},
		{"r": [-10, 0.66, 1.26], "rk": [2, 12], "zw": [1], "o": [18, 12, 0], "bd": [10, 6, 0], "b": [0.02, -0.17, 0.20], "l": [20, 0.5, 1.2], "fl": [0.12, 0.44, 6]},
		{"r": [-14, 0.60, 1.30], "rk": [4, 20], "zw": [1], "o": [12, 8, 0], "bd": [6, 4, 0], "b": [0.02, -0.14, 0.17], "l": [22, 0.45, 1.2]}],
	# Beide Arme heben etwas aus dem Boden
	"heben": [{"r": [-46, 0.40, 0.72], "rk": [-30, 20], "l": [46, 0.40, 0.72], "o": [0, 34, 0], "bd": [0, 14, 0], "b": [0, -0.30, -0.02], "lf": [0.1], "k": [0, 16]},
		{"r": [-44, 0.50, 1.76], "rk": [-20, 80], "l": [44, 0.50, 1.80], "o": [0, -8, 0], "bd": [0, -2, 0], "b": [0, -0.02, 0.06], "lf": [0.0], "k": [0, -12]},
		{"r": [-58, 0.52, 1.96], "rk": [-30, 84], "l": [58, 0.52, 2.00], "o": [0, -16, 0], "bd": [0, -6, 0], "b": [0, 0.02, 0.05], "lf": [0.0], "k": [0, -18]}],
	# Beide Arme reissen etwas von oben herab
	"herab": [{"r": [-40, 0.24, 2.02], "rk": [-160, 60], "l": [40, 0.24, 2.04], "o": [0, -20, 0], "bd": [0, -8, 0], "b": [0, 0.03, -0.10], "lf": [0.0], "k": [0, -18]},
		{"r": [-24, 0.60, 1.16], "rk": [-10, 30], "l": [24, 0.62, 1.14], "o": [0, 26, 0], "bd": [0, 10, 0], "b": [0, -0.18, 0.12], "lf": [0.3], "fl": [0.15, 0.34, 10]},
		{"r": [-30, 0.46, 0.80], "rk": [-20, 4], "l": [30, 0.48, 0.78], "o": [0, 36, 0], "bd": [0, 16, 0], "b": [0, -0.28, 0.10], "lf": [0.6]}],
	# Arme vor der Brust gekreuzt und aufgerissen
	"auftun": [{"r": [44, 0.30, 1.30], "rk": [60, 40], "l": [-44, 0.30, 1.24], "o": [0, 24, 0], "bd": [0, 10, 0], "b": [0, -0.20, -0.04], "lf": [0.9], "k": [0, 22]},
		{"r": [-88, 0.60, 1.36], "rk": [-88, 24], "l": [88, 0.60, 1.36], "o": [0, -12, 0], "bd": [0, -4, 0], "b": [0, -0.06, 0.06], "lf": [0.0], "k": [0, -8]},
		{"r": [-112, 0.58, 1.30], "rk": [-112, 20], "l": [112, 0.58, 1.30], "o": [0, -18, 0], "bd": [0, -6, 0], "b": [0, -0.05, 0.05], "lf": [0.0], "k": [0, -12]}],
	# Waffe gereckt, Ruf an alle
	"ruf": [{"r": [-60, 0.34, 0.92], "rk": [-20, 20], "l": [40, 0.30, 1.10], "o": [-10, 20, 0], "bd": [-6, 8, 0], "b": [0, -0.14, -0.04], "k": [0, 14]},
		{"r": [-30, 0.26, 2.06], "rk": [-20, 84], "l": [60, 0.46, 1.04], "o": [-14, -14, -4], "bd": [-6, -4, 0], "b": [-0.02, 0.02, 0.06], "k": [0, -16]},
		{"r": [-34, 0.28, 2.04], "rk": [-30, 80], "l": [66, 0.46, 1.06], "o": [-16, -16, -4], "bd": [-6, -4, 0], "b": [-0.02, 0.01, 0.06], "k": [0, -14]}],
	# Waffe zeigt auf einen Gegner
	"zeigen": [{"r": [-80, 0.36, 1.50], "rk": [-100, 60], "l": [40, 0.30, 1.04], "o": [-34, -4, 0], "bd": [-18, 0, 0], "b": [-0.02, -0.04, -0.08]},
		{"r": [-4, 0.74, 1.44], "rk": [0, 4], "l": [120, 0.36, 1.02], "o": [22, 6, 0], "bd": [12, 2, 0], "b": [0.01, -0.09, 0.12], "fl": [0.13, 0.32, 8]},
		{"r": [-6, 0.72, 1.46], "rk": [2, 6], "l": [118, 0.36, 1.02], "o": [20, 4, 0], "bd": [10, 2, 0], "b": [0.01, -0.08, 0.11]}],
	# Schaft quer vor den Koerper gerammt, Stand
	"wehr": [{"r": [-70, 0.34, 1.50], "rk": [-60, 70], "l": [50, 0.36, 1.36], "o": [-20, -8, 0], "bd": [-10, -2, 0], "b": [0, 0.0, -0.08]},
		{"r": [-32, 0.46, 1.28], "rk": [76, 30], "l": [34, 0.46, 1.20], "o": [-6, 14, 0], "bd": [-4, 6, 0], "b": [0, -0.22, 0.08], "fl": [0.20, 0.32, 16], "fr": [-0.20, -0.24, -36]},
		{"r": [-32, 0.44, 1.26], "rk": [78, 28], "l": [34, 0.44, 1.18], "o": [-6, 16, 0], "bd": [-4, 7, 0], "b": [0, -0.24, 0.07]}],
	# Faust gerade durch
	"faust": [{"l": [120, 0.32, 1.12], "r": [-30, 0.38, 1.16], "rk": [-60, 60], "o": [52, 4, 0], "bd": [28, 2, 0], "b": [0.03, -0.12, -0.14], "lf": [1.0], "fl": [0.15, -0.22, 60], "fr": [-0.12, 0.20, -6]},
		{"l": [0, 0.80, 1.34], "r": [-120, 0.40, 1.08], "rk": [-90, 40], "o": [-40, 16, 0], "bd": [-24, 8, 0], "b": [-0.02, -0.18, 0.26], "lf": [1.0], "fl": [0.12, 0.50, 6], "fr": [-0.15, -0.20, -30]},
		{"l": [-30, 0.62, 1.30], "r": [-122, 0.40, 1.06], "rk": [-90, 40], "o": [-56, 16, 0], "bd": [-32, 8, 0], "b": [-0.03, -0.17, 0.24], "lf": [1.0]}],
	# Klauen: beide Arme reissen nacheinander herunter
	"klaue": [{"r": [-70, 0.42, 1.78], "rk": [-100, 60], "l": [30, 0.44, 1.20], "o": [-38, 2, -10], "bd": [-16, 4, 0], "b": [0, -0.12, -0.06], "rf": [0.3], "lf": [0.3], "k": [10, 14]},
		{"r": [4, 0.66, 1.22], "rk": [0, 0], "l": [40, 0.36, 1.50], "o": [22, 32, 4], "bd": [10, 14, 0], "b": [0, -0.22, 0.18], "fr": [-0.14, 0.34, -6], "fl": [0.15, -0.16, 30], "rf": [0.3], "lf": [0.3], "k": [-6, 2]},
		{"r": [54, 0.46, 0.72], "rk": [70, -40], "l": [12, 0.52, 1.10], "o": [46, 42, 8], "bd": [20, 18, 0], "b": [0.02, -0.26, 0.18], "rf": [0.3], "lf": [0.3], "k": [-10, -8]}],
	# Zeichen in die Luft schreiben
	"zeichen": [{"l": [58, 0.40, 1.66], "r": [-76, 0.34, 1.02], "rk": [-20, 30], "o": [20, -4, 0], "bd": [10, 0, 0], "b": [0, -0.05, -0.06], "lf": [0.4]},
		{"l": [-14, 0.62, 1.34], "r": [-88, 0.36, 1.04], "rk": [-26, 34], "o": [-18, 10, 0], "bd": [-10, 4, 0], "b": [0, -0.09, 0.10], "lf": [0.4]},
		{"l": [18, 0.70, 1.52], "r": [-88, 0.36, 1.04], "rk": [-26, 34], "o": [-10, 6, 0], "bd": [-6, 2, 0], "b": [0, -0.08, 0.10], "lf": [0.0]}],
	# Umhang um sich ziehen
	"huellen": [{"r": [-104, 0.56, 1.30], "rk": [-120, -20], "l": [104, 0.56, 1.30], "o": [0, -6, 0], "bd": [0, 0, 0], "b": [0, -0.02, 0]},
		{"r": [30, 0.30, 1.32], "rk": [60, -30], "l": [-26, 0.32, 1.42], "o": [16, 26, 0], "bd": [8, 10, 0], "b": [0, -0.26, 0.04], "k": [0, 24]},
		{"r": [40, 0.28, 1.28], "rk": [70, -34], "l": [-34, 0.30, 1.40], "o": [22, 30, 0], "bd": [10, 12, 0], "b": [0, -0.30, 0.04], "k": [0, 20]}],
}

## Faehigkeit -> Schritte der Kette -> Zuege. Ein Zug je Treffer: [Name, Zusaetze]
## w = Wucht, h = Hoehe dazu, sp = Sprung, dr = Drehung beim Schlag, tief = tiefer in die Knie, li = spiegelverkehrt mit links, zw = beidhaendig, eil = kuerzer ausgeholt
const T := {
	# Klingenwacht
	"hieb": [[["quer", {"w": 0.85}]], [["rueck", {"w": 0.9}]], [["hoch", {"w": 1.1, "sp": 0.10}]]],
	"gezeitenschnitt": [[["quer", {"w": 1.25, "tief": 0.10, "h": -0.10}]]],
	"brandungsstoss": [[["stich", {"w": 1.15, "tief": 0.05}]]],
	"glockenschlag": [[["boden", {"sp": 0.34, "w": 1.1}]]],
	"kielwasser": [[["quer", {"dr": 360, "tief": 0.08}]]],
	"doppelflut": [[["quer", {}], ["rueck", {"w": 1.1}], ["quer", {"dr": 360, "w": 1.2, "sp": 0.08}]]],
	"springflut": [[["auf", {"w": 1.1}], ["quer", {"dr": 360}], ["rueck", {"dr": -360, "tief": 0.1}], ["hoch", {"sp": 0.38, "w": 1.3}]]],
	"salzschnitt": [[["schraeg", {"w": 0.8, "eil": 1}]]],
	"aderlass": [[["auf", {"w": 1.25, "tief": 0.06}]]],
	"roter_strom": [[["schraeg", {}], ["auf", {"w": 1.1}], ["quer", {"dr": 360}], ["boden", {"sp": 0.2}]]],
	"gischtsprung": [[["hoch", {"sp": 0.55, "w": 1.2}]]],
	"sturmlauf": [[["stich", {}], ["rueck", {"w": 1.1}], ["stich", {"tief": 0.08}], ["quer", {"dr": 360, "w": 1.2}]]],
	"sammelruf": [[["ruf", {}]]],
	"angriffszeichen": [[["zeigen", {}]]],
	"langes_banner": [[["boden", {"w": 0.8}]]],
	"deichstand": [[["wehr", {}]]],
	"wellenbrecher": [[["hoch", {"w": 1.35, "sp": 0.16}]]],
	"unverrueckbar": [[["wehr", {"w": 1.2, "tief": 0.10, "sp": 0.10}]]],
	"nachhall": [[["schraeg", {"w": 1.3, "tief": 0.12}]]],
	"siebter_schlag": [[["boden", {"sp": 0.62, "w": 1.35}]]],
	# Schattengaenger, zwei Klingen
	"stichfolge": [[["stich", {"li": 1, "w": 0.8, "eil": 1}]], [["rueck", {"w": 0.8, "eil": 1, "tief": 0.05}]]],
	"kehrtwende": [[["quer", {"dr": 360, "tief": 0.12, "beide": 1}]]],
	"rippenstich": [[["stich", {"h": -0.16, "tief": 0.12}]]],
	"klingentanz": [[["rueck", {"w": 0.8}], ["schraeg", {"li": 1, "w": 0.9}], ["quer", {"dr": 360, "beide": 1}]]],
	"tausend_stiche": [[["stich", {"li": 1}], ["stich", {}], ["schraeg", {"beide": 1, "dr": 360}], ["stich", {"beide": 1, "w": 1.2}]]],
	"nebelschritt": [[["stich", {"h": 0.10, "w": 1.1, "tief": 0.05}]]],
	"schleier": [[["huellen", {}]]],
	"niemand": [[["quer", {"dr": 360, "tief": 0.14}], ["rueck", {"dr": -360, "beide": 1}], ["schraeg", {"li": 1}], ["quer", {"dr": 720, "beide": 1, "tief": 0.1}]]],
	"schuldzeichen": [[["zeichen", {}]]],
	"eintreiben": [[["stich", {"beide": 1, "w": 1.25, "tief": 0.06}]]],
	"letzte_rate": [[["hoch", {"beide": 1, "sp": 0.30, "w": 1.25}]]],
	"giftklinge": [[["auf", {"w": 0.8, "eil": 1, "tief": 0.08}]]],
	"giftwolke": [[["schleuder", {"w": 0.9}]]],
	"schwarze_muschel": [[["auftun", {"tief": 0.10, "w": 1.2}]]],
	"fussangel": [[["unter", {}]]],
	"schwarzpulver": [[["wurf", {"li": 1}]]],
	"schmugglergruss": [[["schleuder", {"w": 1.3, "sp": 0.08}]]],
	"messerfaecher": [[["rueck", {"w": 1.05, "h": 0.06}]]],
	"querschlaeger": [[["wurf", {"w": 0.85, "h": -0.12, "tief": 0.06}]]],
	"klingenregen": [[["heben", {"w": 1.1, "sp": 0.12}]]],
	# Glutweber
	"glutball": [[["stoss", {"w": 0.85, "eil": 1}]]],
	"flammenstoss": [[["stab", {"w": 1.1}]]],
	"feuerlanze": [[["stab", {"w": 1.25, "tief": 0.06, "h": 0.04}]]],
	"sonnenkern": [[["wurf", {"li": 1, "w": 1.15}]]],
	"zweite_sonne": [[["heben", {"w": 1.25}]]],
	"aschefeld": [[["unter", {"li": 1}]]],
	"ascheatem": [[["quer", {"zw": 1, "w": 1.0, "h": 0.05}]]],
	"aschewinter": [[["boden", {"fuss": 1, "w": 1.2, "sp": 0.14}]]],
	"glutfaust": [[["faust", {}]]],
	"schlackenhaut": [[["huellen", {"w": 1.0, "tief": 0.04}]]],
	"hochofen": [[["hoch", {"zw": 1}], ["quer", {"zw": 1, "dr": 360}], ["auf", {"zw": 1}], ["boden", {"fuss": 1, "sp": 0.32, "w": 1.2}]]],
	"laternenschein": [[["ruf", {"h": -0.06}]]],
	"leuchtfeuer": [[["boden", {"fuss": 1, "w": 0.7}]]],
	"morgenrot": [[["heben", {"w": 1.3, "sp": 0.10}]]],
	"dampfstoss": [[["auftun", {}]]],
	"bruehnebel": [[["schleuder", {"li": 1, "w": 0.9}]]],
	"kesselbruch": [[["herab", {"w": 1.2, "sp": 0.24, "tief": 0.10}]]],
	"kettenfunke": [[["zeigen", {"li": 1, "w": 1.1}]]],
	"entladung": [[["stoss", {"w": 1.25, "tief": 0.06, "h": 0.08}]]],
	"elmsfeuer": [[["ruf", {"w": 1.2, "sp": 0.12}]]],
	# Sefka
	"harpune": [[["wurf", {"w": 0.9}]]],
	"widerhaken": [[["wurf", {"w": 1.2, "sp": 0.12, "tief": 0.04}]]],
	"fangnetz": [[["schleuder", {}]]],
	"sog": [[["zeichen", {"w": 1.1, "h": -0.12}]]],
	"dreizack": [[["wurf", {"w": 1.05, "h": -0.10, "tief": 0.10}]]],
	"walfang": [[["wurf", {"w": 1.35, "sp": 0.22}]]],
	"harpunenregen": [[["wurf", {"w": 1.1, "steil": 55}]]],
	"stachelnetz": [[["unter", {"w": 1.1}]]],
	"schleppnetz": [[["schleuder", {"w": 1.3, "dr": 360}]]],
	"unterstroemung": [[["stoss", {"w": 1.1, "h": -0.24, "tief": 0.10}]]],
	"mahlstrom": [[["heben", {"dr": 360}]]],
	"kiemenschnitt": [[["quer", {"w": 0.7, "zw": 1}], ["rueck", {"w": 0.7, "zw": 1}], ["schraeg", {"w": 0.9, "zw": 1}]]],
	"hakenwurf": [[["rueck", {"w": 0.95, "h": 0.12, "li": 1}]]],
	"ausnehmen": [[["auf", {"zw": 1}], ["schraeg", {"zw": 1}], ["rueck", {"zw": 1, "tief": 0.1}], ["stich", {"zw": 1, "w": 1.2}]]],
	"halse": [[["quer", {"dr": 360, "zw": 1}]]],
	"boeenwurf": [[["wurf", {"w": 1.15, "dr": 360}]]],
	"windstaerke_zwoelf": [[["quer", {"dr": 720, "w": 1.1, "h": 0.25, "zw": 1}]]],
	"dritter_knoten": [[["auftun", {"w": 0.8, "h": 0.05}]]],
	"klabauter": [[["zeigen", {"li": 1, "tief": 0.05}]]],
	"galionsfigur": [[["auftun", {"w": 1.1, "h": 0.12, "sp": 0.06}]]],
	"leine_aus": [[["schleuder", {"w": 1.05}]]],
	"muschelsporn": [[["wurf", {"w": 1.05, "tief": 0.05}]]],
	"nie_losgelassen": [[["auftun", {"w": 1.05, "h": 0.10}]]],
	# Gegner
	"kratzen": [[["klaue", {}]]],
	"keule": [[["schraeg", {"w": 1.1, "sp": 0.14}]]],
	"saebel": [[["schraeg", {"w": 1.0}]]],
	"speerwurf": [[["wurf", {"w": 1.0}]]],
	"irrfunke": [[["stoss", {"w": 1.0}]]],
	"doppelhieb": [[["quer", {}], ["rueck", {"w": 1.1}]]],
	"ansturm": [[["stich", {"w": 1.2, "tief": 0.05}]]],
	"wuchtschlag": [[["herab", {"w": 1.3, "tief": 0.08}]]],
	"walze": [[["faust", {"w": 1.2, "tief": 0.10}]]],
	"zollhammer": [[["hoch", {"w": 1.35, "zw": 1}]], [["boden", {"w": 1.3, "sp": 0.3, "zw": 1}]]],
	"zollkette": [[["schleuder", {"w": 1.2}]]],
	"flutmarke": [[["heben", {"w": 1.1}]]],
	"tintenwurf": [[["wurf", {"li": 1, "w": 0.9}]]],
	"tintenlache": [[["unter", {"li": 1}]]],
	"klagelaut": [[["auftun", {"w": 0.9}]]],
	"choral": [[["heben", {"w": 1.0}]]],
	"echohieb": [[["rueck", {"w": 1.1, "tief": 0.08}]]],
	"schwengel": [[["hoch", {"w": 1.25, "zw": 1}]]],
	"stimmgabel": [[["quer", {"w": 1.2, "zw": 1}]], [["rueck", {"zw": 1}], ["schraeg", {"zw": 1, "w": 1.1}]]],
	"dissonanz": [[["stab", {"w": 1.2, "h": 0.1}]]],
}

# ------------------------------------------------------------------ Rechnen (nur in tools/zuege.tscn)
const BILDER := 40.0
static func alle(sk: Skeleton3D, faust: Animation) -> AnimationLibrary:
	var l := AnimationLibrary.new()
	for id: String in T:
		var kette: Array = Abilities.D[id].chain
		for i in mini(kette.size(), T[id].size()): l.add_animation(name_von(id, i), _rechne(sk, faust, _tasten(kette[i], T[id][i], stand(waffe_von(id)))))
	for h: String in HALTUNG:   # atmende Grundhaltungen
		var s := stand(h); var z := s.duplicate(true); var ruhig := h == "wache"; z.o[1] = float(z.o[1]) + (1.2 if ruhig else 2.4); z.b[1] = float(z.b[1]) - (0.004 if ruhig else 0.014); z.b[0] = float(z.b[0]) + 0.008; z.r[2] = float(z.r[2]) - (0.0 if ruhig else 0.018); z.l[2] = float(z.l[2]) + 0.012; z.rk[1] = float(z.rk[1]) + (0.0 if ruhig else 2.5); z.k[1] = float(z.k[1]) - 1.5
		var k := {"_": [0.0, 3.2 if ruhig else 1.9]}; for n: String in s: k[n] = [[0.0, s[n]], [k._[1] * 0.5, z[n]], [k._[1], s[n]]]
		var a := _rechne(sk, faust, k); a.loop_mode = Animation.LOOP_LINEAR; l.add_animation("steht_" + h, a)
	return l

static func _spiegel(p: Dictionary) -> Dictionary:
	var o := {}
	for k: String in p:
		var v: Array = p[k].duplicate(); var n: String = {"r": "l", "l": "r", "rk": "lk", "lk": "rk", "fl": "fr", "fr": "fl", "lf": "rf"}.get(k, k)
		if n == "rf": continue   # die Waffenhand bleibt zu
		if k in ["r", "l", "rk", "lk", "o", "bd", "b", "k", "fl", "fr", "d"]: v[0] = -v[0]
		if k in ["o", "bd", "fl", "fr"]: v[2] = -v[2]
		o[n] = v
	return o

## Haltung eines Zugs mit Zusaetzen. teil 0 = Ausholen, 1 = Treffer, 2 = Nachschwung
static func _haltung(z: Array, teil: int) -> Dictionary:
	var e: Dictionary = z[1]; var p: Dictionary = (Z[z[0]][teil] as Dictionary).duplicate(true); var w := float(e.get("w", 1.0))
	if e.has("li"): p = _spiegel(p)
	if e.has("beide"):   # zweite Klinge spiegelt die erste
		var q := _spiegel({"r": p.r, "rk": p.get("rk", [0, 0])}); p["l"] = q.l; p["lk"] = q.lk; p.l[0] = lerpf(p.l[0], p.r[0], 0.25); p["lf"] = [1.0]
	for k: String in ["o", "bd"]: if p.has(k): for i in 3: p[k][i] = float(p[k][i]) * lerpf(1.0, w, 0.8)
	if p.has("b"): p.b[1] = float(p.b[1]) * w - (float(e.get("tief", 0.0)) if teil > 0 else float(e.get("tief", 0.0)) * 0.5); p.b[2] = float(p.b[2]) * w
	for k: String in ["r", "l"]: if p.has(k): p[k][1] = float(p[k][1]) * lerpf(1.0, w, 0.35); p[k][2] = float(p[k][2]) + float(e.get("h", 0.0)) * (1.0 if teil == 1 else 0.6)
	if e.has("fuss"): p.rk = [float(p.rk[0]), 88.0]; p.r[2] = float(p.r[2]) + [-0.36, 0.0, 0.0][teil]; p.l[2] = p.r[2] - 0.18; p.l[0] = p.r[0] + 6.0; p.l[1] = p.r[1]
	if e.has("steil"): for k: String in ["rk"]: p[k][1] = float(p[k][1]) + float(e.steil) * [0.6, 1.0, 0.2][teil]; if teil < 2: p.o[1] = float(p.o[1]) - 14.0
	p["zw"] = [1.0 if e.has("zw") or p.has("zw") else 0.0]
	return p

static func _tasten(st: Dictionary, zuege: Array, STAND: Dictionary) -> Dictionary:
	var ab := float(st.get("from", 0.0)); var hits: Array = st.hits; var ende := float(st.end); var dr := 0.0; var k := {}
	var tast := func(t: float, p: Dictionary) -> void: for n: String in p: if not k.has(n): k[n] = []; k[n].append([t, p[n]]) else: k[n].append([t, p[n]])
	tast.call(ab, STAND); var v := ab; var letzte := ab
	for i in hits.size():
		var h := float(hits[i]); var z: Array = zuege[mini(i, zuege.size() - 1)]; var e: Dictionary = z[1]; var luft := h - v; var hol := h - clampf(luft * (0.40 if e.has("eil") else 0.46), 0.045, 0.30); if i > 0: hol = maxf(hol, v + 0.02)
		var nach := minf(0.17, ((float(hits[i + 1]) - h) * 0.42) if i + 1 < hits.size() else 0.17); var sp := float(e.get("sp", 0.0)); var dre := float(e.get("dr", 0.0))
		var a := _haltung(z, 0); var b := _haltung(z, 1); var c := _haltung(z, 2)
		a["d"] = [dr]; b["d"] = [dr + dre * 0.62]; dr += dre; c["d"] = [dr]; a["s"] = [sp * 0.55]; b["s"] = [0.0 if z[0] in ["boden", "hoch", "herab", "faust", "wehr"] else sp * 0.6]; c["s"] = [0.0]
		if sp > 0.0: k.get_or_add("s", []).append([lerpf(hol, h, 0.35), [sp]])
		tast.call(hol, a); tast.call(h, b); tast.call(h + nach, c); v = h + nach; letzte = v
	# Nachschwung ausklingen lassen, dann zurueck in den Stand
	var c2 := _haltung(zuege[mini(hits.size(), zuege.size()) - 1], 2)
	for q: String in ["r", "l", "o", "bd", "b"]: if c2.has(q): for i in (c2[q] as Array).size(): c2[q][i] = lerpf(float(c2[q][i]), float(STAND[q][i]), 0.12)
	var halt := maxf(letzte + 0.10, lerpf(letzte, ende, 0.45)); c2["d"] = [dr]; tast.call(halt, c2); var fuss := maxf(ende + 0.12, halt + 0.34); var s := STAND.duplicate(true); s["d"] = [dr]; tast.call(fuss, s); tast.call(fuss + 0.6, s)
	k["_"] = [ab, fuss + 0.6]
	for n: String in k: if n != "_": k[n].sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return k

## Kurve ohne Ueberschwingen: an Umkehrpunkten steht sie kurz still, dazwischen fliesst sie durch
static func _wert(li: Array, t: float) -> Array:
	if t <= li[0][0]: return li[0][1]
	if t >= li[-1][0]: return li[-1][1]
	var i := 0
	while i < li.size() - 2 and t > li[i + 1][0]: i += 1
	var x0 := float(li[i][0]); var h := maxf(float(li[i + 1][0]) - x0, 0.001); var u := (t - x0) / h; var o := []
	for c in (li[i][1] as Array).size():
		var y0 := float(li[i][1][c]); var y1 := float(li[i + 1][1][c]); var s := (y1 - y0) / h
		var vor := 0.0 if i == 0 else (y0 - float(li[i - 1][1][c])) / maxf(x0 - float(li[i - 1][0]), 0.001); var nach := 0.0 if i + 2 >= li.size() else (float(li[i + 2][1][c]) - y1) / maxf(float(li[i + 2][0]) - float(li[i + 1][0]), 0.001)
		var m0 := 0.0 if vor * s <= 0.0 else 2.0 / (1.0 / vor + 1.0 / s); var m1 := 0.0 if s * nach <= 0.0 else 2.0 / (1.0 / s + 1.0 / nach)
		var u2 := u * u; var u3 := u2 * u; o.append((2.0 * u3 - 3.0 * u2 + 1.0) * y0 + (u3 - 2.0 * u2 + u) * h * m0 + (3.0 * u2 - 2.0 * u3) * y1 + (u3 - u2) * h * m1)
	return o

static func _dreh(v: Array) -> Basis: return Basis(Vector3.UP, deg_to_rad(v[0])) * Basis(Vector3.RIGHT, deg_to_rad(v[1])) * Basis(Vector3.BACK, deg_to_rad(v[2]))
static func _richtung(v: Array) -> Vector3: var a := deg_to_rad(v[0]); var e := deg_to_rad(v[1]); return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))

static func _rechne(sk: Skeleton3D, faust: Animation, k: Dictionary) -> Animation:
	var an := Animation.new(); var ab: float = k._[0]; var bis: float = k._[1]; an.length = bis; an.step = 1.0 / BILDER; var spur := {}; var bn := []
	for i in sk.get_bone_count(): var n := sk.get_bone_name(i); if not "leaf" in n: bn.append(i); var s := an.add_track(Animation.TYPE_ROTATION_3D); an.track_set_path(s, "Skeleton3D:" + n); spur[i] = s
	var bk := sk.find_bone("pelvis"); var ps := an.add_track(Animation.TYPE_POSITION_3D); an.track_set_path(ps, "Skeleton3D:pelvis")
	var griff_r := CharacterBuilder._grip(sk, "_r", ""); var griff_l := CharacterBuilder._grip(sk, "_l", ""); var letzt := {}; var n_b := ceili((bis - ab) * BILDER)
	for f in n_b + 1:
		var t := minf(ab + f / BILDER, bis); var w := func(n: String, vor := 0.0) -> Array: return _wert(k[n], t + vor)
		sk.reset_bone_poses(); var d := Basis(Vector3.UP, deg_to_rad(w.call("d")[0]))
		# Huefte fuehrt, Brust folgt, Hand und Klinge zuletzt: daher die kleinen Vorlaeufe
		var b: Array = w.call("b", 0.025); var hoch: float = w.call("s")[0]; var beck := d * _dreh(w.call("bd", 0.03)); var brust := d * _dreh(w.call("o", 0.015)); var r0 := sk.get_bone_global_rest(bk)
		var mitte := d * Vector3(b[0], 0.0, b[2]); var bo := Vector3(mitte.x, r0.origin.y + float(b[1]) + hoch, mitte.z)
		# Fuesse zuerst, damit das Becken nie weiter weg ist, als die Beine reichen
		var fuesse := {}
		for e: String in ["l", "r"]:
			var q: Array = w.call("f" + e); var q2: Array = w.call("f" + e, 0.03); var tempo := Vector2(q2[0] - q[0], q2[1] - q[1]).length() / 0.03; var dd := absf(float(w.call("d", 0.03)[0]) - float(w.call("d")[0])) / 0.03
			var heb := minf(tempo * 0.045, 0.11) + minf(dd / 1400.0, 1.0) * 0.07 * (0.5 + 0.5 * sin(deg_to_rad(float(w.call("d")[0])) * 1.5 + (0.0 if e == "l" else PI))) + hoch * (0.9 if e == "l" else 1.0)
			var ro := sk.get_bone_global_rest(sk.find_bone("foot_" + e)); fuesse[e] = Transform3D(d * Basis(Vector3.UP, deg_to_rad(q[2])) * Basis(Vector3.RIGHT, clampf(heb * 3.0, 0.0, 0.6)) * ro.basis, d * Vector3(q[0], 0, q[1]) + Vector3.UP * (ro.origin.y + heb))
			var hu := bo + beck * (sk.get_bone_global_rest(sk.find_bone("thigh_" + e)).origin - r0.origin); var l := sk.get_bone_rest(sk.find_bone("calf_" + e)).origin.length() + sk.get_bone_rest(sk.find_bone("foot_" + e)).origin.length(); var ab_f: Vector3 = hu - fuesse[e].origin; var fl := Vector2(ab_f.x, ab_f.z).length(); var maxh := sqrt(maxf(pow(l * 0.985, 2) - fl * fl, 0.04)); if ab_f.y > maxh: bo.y -= ab_f.y - maxh
		sk.set_bone_global_pose(bk, Transform3D(beck * r0.basis, bo))
		for i in 3:
			var bi := sk.find_bone("spine_0%d" % (i + 1)); var dr := Basis(beck.get_rotation_quaternion().slerp(brust.get_rotation_quaternion(), (i + 1) / 3.0)); _setze(sk, bi, dr * sk.get_bone_global_rest(bi).basis)
		# Der Kopf bleibt beim Gegner, soweit der Hals mitmacht
		var kv: Array = w.call("k", 0.03); var kopf := d * _dreh([kv[0], kv[1], 0]); var rel := brust.get_rotation_quaternion().inverse() * kopf.get_rotation_quaternion(); var wi := rel.get_angle(); if wi > PI: wi = TAU - wi
		var ant := minf(1.0, deg_to_rad(62.0) / maxf(wi, 0.01)); for q: Array in [["neck_01", 0.45], ["Head", 1.0]]: var bi := sk.find_bone(q[0]); _setze(sk, bi, Basis(brust.get_rotation_quaternion().slerp(kopf.get_rotation_quaternion(), ant * float(q[1]))) * sk.get_bone_global_rest(bi).basis)
		for e: String in ["l", "r"]: _bein(sk, e, fuesse[e], d * Basis(Vector3.UP, deg_to_rad(float(w.call("f" + e)[2]) * 0.7)) * Vector3(0.12 if e == "l" else -0.12, 0, 1))
		# Arme
		var ziel := {}; var kl := {}
		for e: String in ["r", "l"]: var q: Array = w.call(e); kl[e] = d * _richtung(w.call(e + "k", -0.012)); var hp := _richtung([q[0], 0.0]) * float(q[1]); ziel[e] = d * (hp + Vector3(b[0], 0, b[2]) * 0.8) + Vector3.UP * (float(q[2]) + hoch + float(b[1]) * 0.55)
		var zw: float = w.call("zw")[0]
		for e: String in ["r", "l"]:
			_schulter(sk, e, ziel[e], brust); var griff := griff_r if e == "r" else griff_l; var sch := sk.get_bone_global_pose(sk.find_bone("upperarm_" + e)).origin; var y: Vector3 = kl[e]; var hin: Vector3 = ziel[e] - sch; var ort: Vector3 = ziel[e]
			if e == "l" and zw > 0.0: ort = ort.lerp(sk.get_bone_global_pose(sk.find_bone("hand_r")) * griff_r * Vector3(0, w.call("zo")[0], 0), zw); y = y.lerp(kl.r, zw).normalized(); hin = ort - sch
			var lage := Beidhand._an(ort, y, hin) * griff.affine_inverse(); _arm(sk, e, lage, d, brust)
		for e: String in ["l", "r"]: _finger(sk, faust, e, w.call(e + "f")[0])
		for i: int in bn:
			var q := sk.get_bone_pose_rotation(i); if letzt.has(i) and (letzt[i] as Quaternion).dot(q) < 0.0: q = -q
			letzt[i] = q; an.rotation_track_insert_key(spur[i], t, q)
		an.position_track_insert_key(ps, t, sk.get_bone_pose_position(bk))
	return an

static func _setze(sk: Skeleton3D, b: int, basis: Basis) -> void: var g := sk.get_bone_global_pose(b); sk.set_bone_global_pose(b, Transform3D(basis.orthonormalized(), g.origin))
## Hebt sich die Hand ueber die Schulter oder greift sie weit vor, geht das Schluesselbein mit
static func _schulter(sk: Skeleton3D, e: String, ziel: Vector3, brust: Basis) -> void:
	var c := sk.find_bone("clavicle_" + e); var g := sk.get_bone_global_pose(c); var s := sk.get_bone_global_pose(sk.find_bone("upperarm_" + e)).origin; var hin := brust.inverse() * (ziel - s); var vz := 1.0 if e == "l" else -1.0
	var heb := clampf(hin.y * 0.75, -0.12, 0.42); var vor := clampf(hin.z * 0.45, -0.25, 0.30); g.basis = brust * Basis(Vector3.BACK, heb * vz) * Basis(Vector3.UP, -vor * vz) * brust.inverse() * g.basis; sk.set_bone_global_pose(c, g)
static func _arm(sk: Skeleton3D, e: String, ziel: Transform3D, d: Basis, brust: Basis) -> void:
	var ob := sk.find_bone("upperarm_" + e); var un := sk.find_bone("lowerarm_" + e); var ha := sk.find_bone("hand_" + e); var a := sk.get_bone_global_pose(ob); var b := sk.get_bone_global_pose(un); var c := sk.get_bone_global_pose(ha); var vz := 1.0 if e == "l" else -1.0
	var l1 := a.origin.distance_to(b.origin); var l2 := b.origin.distance_to(c.origin); var v := ziel.origin - a.origin; var dl := clampf(v.length(), 0.16, (l1 + l2) * 0.992); v = v.normalized()
	# Hand nicht durch den Bauch: Ellbogen nach unten, aussen und etwas nach hinten
	var x := (l1 * l1 - l2 * l2 + dl * dl) / (2.0 * dl); var lok := brust.inverse() * v; var pol := brust * Vector3(vz * (0.75 + 0.35 * maxf(lok.y, 0.0)), -0.85 + 0.55 * maxf(lok.y, 0.0), -0.45 + 0.4 * maxf(lok.y, 0.0)); pol -= v * pol.dot(v); if pol.length() < 0.05: pol = brust * Vector3(vz, 0, 0) - v * (brust * Vector3(vz, 0, 0)).dot(v)
	var knick := a.origin + v * x + pol.normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0)); var ende := a.origin + v * dl
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (knick - a.origin).normalized())) * a.basis; sk.set_bone_global_pose(ob, a)
	b = sk.get_bone_global_pose(un); c = sk.get_bone_global_pose(ha); var arm := (ende - b.origin).normalized(); b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), arm)) * b.basis; sk.set_bone_global_pose(un, b)
	# Drehung der Hand um die Laengsachse zur Haelfte auf den Unterarm verteilen, sonst wringt sich das Gelenk aus
	c = sk.get_bone_global_pose(ha); var q := (ziel.basis * c.basis.inverse()).get_rotation_quaternion(); var lang := Vector3(q.x, q.y, q.z).dot(arm); var dr := 2.0 * atan2(lang, q.w); dr = wrapf(dr, -PI, PI); b.basis = Basis(arm, dr * 0.5) * b.basis; sk.set_bone_global_pose(un, b)
	c = sk.get_bone_global_pose(ha); c.basis = ziel.basis.orthonormalized(); sk.set_bone_global_pose(ha, c)
static func _bein(sk: Skeleton3D, e: String, ziel: Transform3D, knie: Vector3) -> void:
	var ob := sk.find_bone("thigh_" + e); var un := sk.find_bone("calf_" + e); var fu := sk.find_bone("foot_" + e); var a := sk.get_bone_global_pose(ob); var b := sk.get_bone_global_pose(un); var c := sk.get_bone_global_pose(fu)
	var l1 := a.origin.distance_to(b.origin); var l2 := b.origin.distance_to(c.origin); var v := ziel.origin - a.origin; var dl := clampf(v.length(), 0.25, (l1 + l2) * 0.998); v = v.normalized(); var x := (l1 * l1 - l2 * l2 + dl * dl) / (2.0 * dl); var pol := knie - v * knie.dot(v)
	var knick := a.origin + v * x + pol.normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0)); var ende := a.origin + v * dl
	# Oberschenkel mit Drehung: die Kniescheibe zeigt dahin, wohin das Knie knickt
	var alt_y := (b.origin - a.origin).normalized(); var neu_y := (knick - a.origin).normalized(); a.basis = Basis(Quaternion(alt_y, neu_y)) * a.basis; var vorn := a.basis * sk.get_bone_global_rest(ob).basis.inverse() * Vector3.BACK; vorn -= neu_y * vorn.dot(neu_y); var soll := pol - neu_y * pol.dot(neu_y)
	if vorn.length() > 0.01 and soll.length() > 0.01: a.basis = Basis(neu_y, vorn.normalized().signed_angle_to(soll.normalized(), neu_y)) * a.basis
	sk.set_bone_global_pose(ob, a); b = sk.get_bone_global_pose(un); c = sk.get_bone_global_pose(fu); b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (ende - b.origin).normalized())) * b.basis; sk.set_bone_global_pose(un, b); _setze(sk, fu, ziel.basis)
static func _finger(sk: Skeleton3D, faust: Animation, e: String, zu: float) -> void:
	for n: String in ["index", "middle", "ring", "pinky", "thumb"]: for i in 3:
		var name_ := "%s_0%d_%s" % [n, i + 1, e]; var b := sk.find_bone(name_); if b < 0: continue
		var s := faust.find_track(NodePath("Skeleton3D:" + name_), Animation.TYPE_ROTATION_3D); if s < 0: continue
		sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion().slerp(faust.rotation_track_interpolate(s, 0.0), clampf(zu, 0.12, 1.0)))
