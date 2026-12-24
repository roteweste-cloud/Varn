class_name Gestalt
## Was man im Charakterbau am Aussehen waehlen kann: Haar, Kleiderfarbe, Portraet.
const HAAR := [["Stroh", Color(0.82, 0.64, 0.38)], ["Sand", Color(0.62, 0.45, 0.28)], ["Kastanie", Color(0.36, 0.21, 0.13)], ["Rabe", Color(0.11, 0.09, 0.09)], ["Fuchs", Color(0.64, 0.27, 0.12)], ["Salz", Color(0.70, 0.70, 0.68)]]
const STOFF := [["Hafenblau", Color(0.085, 0.155, 0.27)], ["Ochsenblut", Color(0.31, 0.06, 0.05)], ["Tang", Color(0.09, 0.21, 0.14)], ["Rost", Color(0.38, 0.17, 0.06)], ["Teer", Color(0.075, 0.075, 0.085)], ["Segeltuch", Color(0.44, 0.38, 0.27)], ["Pflaume", Color(0.21, 0.09, 0.23)], ["Eisvogel", Color(0.05, 0.27, 0.30)]]
## Farbe der Kleidung, wenn niemand etwas anderes waehlt: Nummer in STOFF
const UEBLICH := {"klingenwacht": 0, "schattengaenger": 6, "glutweber": 1, "bergungsmeisterin": 3, "kerzenmoench": 5, "netzfaengerin": 2, "gezeitengelehrter": 7}
## Bis es eigene Gemaelde gibt, leihen sich Klassen das Bild einer anderen
const ERSATZ := {"bergungsmeisterin": "held", "kerzenmoench": "glut", "netzfaengerin": "schatten", "gezeitengelehrter": "glut"}
static func ersatz(klasse: String, gestalt: String) -> String: return str(ERSATZ.get(klasse, "held")) + ("_" + gestalt if gestalt != "" else "")
## Alle Heldenbilder, die es schon gibt. Personen der Geschichte bleiben draussen, man stuende ihnen sonst selbst gegenueber
static func portraets() -> Array:
	var o := []
	for g: String in ["", "_w"]: for k: String in Abilities.KLASSEN: var n: String = str(Abilities.KLASSEN[k].look) + g; if Stil.gibt("portraet/" + n): o.append(n)
	return o
## Gewaehlte Farben in die Beschreibung einer Figur einsetzen, siehe CharacterBuilder.NEU
static func faerbe(d: Dictionary, teile: Dictionary) -> void:
	if teile.has("_haar"): d["haar"] = teile._haar; if d.has("straehnen"): d.straehnen[0] = (teile._haar as Color) * Color(0.6, 0.6, 0.6)
	if not teile.has("_stoff"): return
	var c: Color = teile._stoff; var da := false
	if d.has("umhang"): d.umhang[0] = c; da = true
	if d.has("rock") and (not da or d.get("rockfarbe", false)): d.rock[0] = c; da = true
	if d.has("kragen"): d.kragen = c * Color(1.22, 1.22, 1.22)
	if d.has("tuch"): for q: String in d.tuch: if q == "Hood" or not d.has("umhang"): d.tuch[q] = c * Color(1.15, 1.15, 1.15)
	if not Materials.kulisse: var m := maxf(maxf(c.r, c.g), maxf(c.b, 0.14)) * 1.1; d.tint = (d.tint as Color).lerp(Color(c.r / m, c.g / m / 0.85, c.b / m / 0.55), 0.58)   # die Stoffbilder sind braun, Gruen und Blau muessen dagegen an
