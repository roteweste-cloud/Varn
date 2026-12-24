class_name Abilities
## Alle Faehigkeiten. Zeiten in Sekunden der Originalanimation, Trefferzeitpunkte gemessen.
## Grundstock steht hier, die Pfadfaehigkeiten kommen aus PathsHero und PathsParty dazu.
static var D: Dictionary = _build()

## Bewegungen, aus denen Pfadfaehigkeiten bestehen.
const ANIM := {
	"schwung": {"clip": "Sword_Attack", "speed": 1.35, "from": 0.05, "hits": [0.38], "end": 0.85, "lunge": 1.2, "side": 1, "heavy": true},
	"stich": {"clip": "Melee_Hook", "speed": 1.1, "hits": [0.27], "end": 0.46, "rec": "Melee_Hook_Rec", "lunge": 1.0, "side": -1},
	"kombo": {"clip": "Sword_Regular_Combo", "speed": 1.4, "hits": [0.27, 0.73, 1.57], "end": 2.0, "lunge": 1.0, "side": 1},
	"raserei": {"clip": "Sword_Heavy_Combo", "speed": 1.55, "from": 0.1, "hits": [0.42, 1.10, 1.85, 2.60], "end": 3.05, "lunge": 1.0, "side": -1, "heavy": true},
	"schwer": {"clip": "Sword_Regular_C", "speed": 1.5, "from": 0.28, "hits": [0.65], "end": 1.05, "lunge": 1.4, "side": 1, "heavy": true},
	"hack": {"clip": "TreeChopping", "speed": 0.9, "hits": [0.16], "end": 0.75, "lunge": 0.8, "side": 1, "heavy": true},
	"boden": {"clip": "NinjaJump_Land", "speed": 1.4, "hits": [0.14], "end": 0.75, "lunge": 0.0, "heavy": true},
	"wurf": {"clip": "OverhandThrow", "speed": 1.6, "hits": [0.42], "end": 0.95, "lunge": 0.0},
	"zauber": {"clip": "Spell_Simple_Shoot", "speed": 0.9, "hits": [0.12], "end": 0.45, "lunge": 0.0},
	"faust": {"clip": "Punch_Cross", "speed": 1.25, "hits": [0.20], "end": 0.70, "lunge": 1.4, "side": 1, "heavy": true},
	"ruf": {"clip": "Sword_Block", "speed": 1.2, "hits": [0.25], "end": 0.8, "lunge": 0.0},
}

static func _build() -> Dictionary:
	var out := {}
	for k: String in BASE: out[k] = (BASE[k] as Dictionary).duplicate(true)
	for src: Dictionary in [PathsHero.D, PathsParty.D, PathsEigen.D]:
		for kl: String in src:
			for p: Dictionary in (src[kl].pfade if src[kl].has("pfade") else [src[kl].eigen]):
				for q: Array in p.skills:
					if q.size() == 1: continue
					var x: Dictionary = (q[7] as Dictionary).duplicate(true)
					var st: Dictionary = (ANIM[q[4]] as Dictionary).duplicate(true)
					st["dmg"] = q[5]; st["poise"] = q[6]; st["color"] = x.get("farbe", p.farbe); st["speed"] *= x.get("tempo", 1.0)
					for f: String in ["push", "vel", "lunge"]: if x.has(f): st[f] = x[f]
					x["name"] = q[1]; x["desc"] = q[2]; x["kind"] = q[3]; x["chain"] = [st]
					if not x.has("arc"): x["arc"] = 360
					if x.has("ult"): x["cd"] = x.ult
					out[q[0]] = x
	for k: String in out:
		out[k]["id"] = k
		if not out[k].has("tags"): out[k]["tags"] = []
	return out

## Art des Platzes: grund, kern (kostet Kraft), fertig (Abklingzeit), ult
static func typ(a: Dictionary) -> String:
	if a.get("grund", false): return "grund"
	if a.has("ult"): return "ult"
	return "kern" if a.has("cost") else "fertig"

const BASE := {
	# Hauptfigur, Klingenwacht
	"hieb": {"name": "Hieb", "grund": true, "tags": ["klinge"], "desc": "Dreierfolge, baut Atem auf.", "kind": "melee", "reach": 2.3, "arc": 120, "gain": 12, "chain": [
		{"clip": "Sword_Regular_A", "speed": 1.25, "hits": [0.25], "end": 0.43, "rec": "Sword_Regular_A_Rec", "dmg": 1.0, "poise": 8, "lunge": 1.0, "side": 1},
		{"clip": "Sword_Regular_B", "speed": 1.3, "hits": [0.27], "end": 0.53, "rec": "Sword_Regular_B_Rec", "dmg": 1.1, "poise": 9, "lunge": 1.0, "side": -1},
		{"clip": "Sword_Regular_C", "speed": 1.5, "from": 0.28, "hits": [0.65], "end": 1.05, "dmg": 1.8, "poise": 20, "lunge": 1.6, "side": 1, "heavy": true}]},
	"gezeitenschnitt": {"name": "Gezeitenschnitt", "tags": ["klinge"], "ki": "immer", "desc": "Weiter Schwung gegen alle vor dir.", "kind": "melee", "reach": 3.3, "arc": 220, "cost": 30, "chain": [
		{"clip": "Sword_Attack", "speed": 1.35, "from": 0.05, "hits": [0.38], "end": 0.85, "dmg": 2.4, "poise": 26, "lunge": 1.2, "side": 1, "heavy": true}]},
	"brandungsstoss": {"name": "Brandungsstoß", "tags": ["sturm"], "ki": "nah", "desc": "Stürmt vor und trifft alles auf dem Weg.", "kind": "melee", "reach": 2.6, "arc": 150, "cd": 6, "far": 7.0, "chain": [
		{"clip": "Sword_Dash", "speed": 1.35, "hits": [0.33], "end": 0.80, "dmg": 1.9, "poise": 30, "lunge": 5.5, "side": -1, "heavy": true}]},
	"glockenschlag": {"name": "Glockenschlag", "tags": ["wucht"], "ki": "kombo", "desc": "Erschüttert den Boden. Zerreißt Netze für Zusatzschaden.", "kind": "burst", "reach": 4.2, "arc": 360, "cd": 12, "combo": "netz", "chain": [
		{"clip": "NinjaJump_Land", "speed": 1.4, "hits": [0.14], "end": 0.75, "dmg": 2.6, "poise": 55, "lunge": 0.0, "heavy": true, "color": Color(1.0, 0.72, 0.32)}]},
	# Hedda Rauk
	"axthieb": {"name": "Axthieb", "grund": true, "tags": ["wucht"], "desc": "Schwerer Schlag, baut Atem auf.", "kind": "melee", "reach": 2.2, "arc": 110, "gain": 16, "chain": [
		{"clip": "Sword_Regular_A", "speed": 1.05, "hits": [0.25], "end": 0.43, "rec": "Sword_Regular_A_Rec", "dmg": 1.1, "poise": 14, "lunge": 0.8, "side": 1},
		{"clip": "Sword_Regular_B", "speed": 1.05, "hits": [0.27], "end": 0.53, "rec": "Sword_Regular_B_Rec", "dmg": 1.2, "poise": 16, "lunge": 0.8, "side": -1}]},
	"schildstoss": {"name": "Schildstoß", "tags": ["wucht", "schutz"], "ki": "immer", "desc": "Bricht Haltung.", "kind": "melee", "reach": 2.4, "arc": 90, "cost": 25, "chain": [
		{"clip": "Shield_OneShot", "speed": 1.2, "hits": [0.10], "end": 0.6, "dmg": 1.0, "poise": 48, "lunge": 1.4, "push": 5.0, "heavy": true}]},
	"rammbock": {"name": "Rammbock", "tags": ["sturm"], "ki": "nah", "desc": "Rennt mit dem Schild voran.", "kind": "melee", "reach": 2.3, "arc": 140, "cd": 8, "far": 7.0, "chain": [
		{"clip": "Shield_Dash", "speed": 1.2, "hits": [0.30], "end": 0.85, "dmg": 1.4, "poise": 40, "lunge": 6.0, "push": 7.0, "heavy": true}]},
	"zu_mir": {"name": "Zu mir!", "tags": ["schutz"], "ki": "schutz", "desc": "Zieht Gegner auf sich und senkt erlittenen Schaden.", "kind": "taunt", "reach": 9.0, "arc": 360, "cd": 14, "chain": [
		{"clip": "Sword_Block", "speed": 1.2, "hits": [0.25], "end": 0.8, "dmg": 0.0, "poise": 0, "lunge": 0.0, "color": Color(1.0, 0.45, 0.25)}]},
	# Sefka
	"harpune": {"name": "Harpune", "grund": true, "tags": ["wurf"], "desc": "Wurf auf Distanz, baut Atem auf.", "kind": "shot", "reach": 12.0, "gain": 14, "chain": [
		{"clip": "OverhandThrow", "speed": 1.7, "hits": [0.42], "end": 0.95, "dmg": 1.0, "poise": 9, "lunge": 0.0, "vel": 24.0}]},
	"widerhaken": {"name": "Widerhaken", "tags": ["wurf"], "ki": "immer", "desc": "Durchschlägt alle Gegner in einer Linie.", "kind": "shot", "reach": 14.0, "cost": 30, "pierce": true, "chain": [
		{"clip": "OverhandThrow", "speed": 1.4, "hits": [0.42], "end": 1.0, "dmg": 2.2, "poise": 24, "lunge": 0.0, "vel": 30.0, "heavy": true}]},
	"fangnetz": {"name": "Fangnetz", "tags": ["falle"], "ki": "gruppe", "t": 0.4, "status": ["netz", 3.0], "desc": "Hält Gegner 3 s fest. Verbindet sich mit Glockenschlag.", "kind": "zone", "reach": 11.0, "cd": 10, "radius": 2.6, "chain": [
		{"clip": "OverhandThrow", "speed": 1.5, "hits": [0.42], "end": 0.95, "dmg": 0.4, "poise": 5, "lunge": 0.0, "color": Color(0.45, 0.95, 0.8)}]},
	"sog": {"name": "Sogfalle", "tags": ["wasser"], "ki": "gruppe", "t": 3.2, "takt": 0.5, "sog": 40.0, "desc": "Ein Strudel zieht Gegner zusammen und schadet ihnen.", "kind": "zone", "reach": 10.0, "cd": 16, "radius": 3.4, "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 1.0, "hits": [0.12], "end": 0.45, "dmg": 0.35, "poise": 6, "lunge": 0.0, "color": Color(0.25, 0.7, 0.95)}]},
	# Schattengaenger
	"stichfolge": {"name": "Stichfolge", "desc": "Zwei schnelle Schnitte, baut Atem auf.", "grund": true, "tags": ["klinge"], "kind": "melee", "reach": 2.0, "arc": 100, "gain": 9, "chain": [
		{"clip": "Melee_Hook", "speed": 1.3, "hits": [0.27], "end": 0.46, "rec": "Melee_Hook_Rec", "dmg": 0.8, "poise": 6, "lunge": 1.0, "side": -1},
		{"clip": "Sword_Regular_B", "speed": 1.7, "hits": [0.27], "end": 0.53, "rec": "Sword_Regular_B_Rec", "dmg": 0.95, "poise": 7, "lunge": 1.0, "side": 1}]},
	"kehrtwende": {"name": "Kehrtwende", "desc": "Ein schneller Halbkreis mit langer Klinge.", "tags": ["klinge"], "ki": "immer", "kind": "melee", "reach": 2.8, "arc": 200, "cost": 28, "chain": [
		{"clip": "Sword_Attack", "speed": 1.8, "from": 0.05, "hits": [0.38], "end": 0.80, "dmg": 2.3, "poise": 18, "lunge": 1.4, "side": 1, "heavy": true}]},
	# Glutweber
	"glutball": {"name": "Glutball", "desc": "Ein Funke auf Distanz, baut Atem auf.", "grund": true, "tags": ["feuer"], "kind": "shot", "look": "glut", "reach": 11.0, "gain": 11, "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 0.85, "hits": [0.12], "end": 0.45, "dmg": 1.3, "poise": 7, "lunge": 0.0, "vel": 20.0}]},
	"flammenstoss": {"name": "Flammenstoß", "desc": "Ein Kegel aus Feuer setzt Gegner in Brand.", "tags": ["feuer"], "ki": "nah_dran", "kind": "melee", "reach": 4.4, "arc": 90, "cost": 30, "status": ["brand", 4.0], "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 0.8, "hits": [0.12], "end": 0.45, "dmg": 2.0, "poise": 18, "lunge": 0.0, "side": 1, "heavy": true, "color": Color(1.0, 0.5, 0.2)}]},
	# Iven Tallow
	"kerzenwurf": {"name": "Lichtfunke", "desc": "Ein Funken Kerzenlicht, baut Atem auf.", "grund": true, "tags": ["licht"], "kind": "shot", "look": "licht", "reach": 10.0, "gain": 13, "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 0.75, "hits": [0.12], "end": 0.45, "dmg": 0.85, "poise": 6, "lunge": 0.0, "vel": 18.0}]},
	"lichtstoss": {"name": "Lichtstoß", "desc": "Drängt Gegner zurück und schwächt sie.", "tags": ["licht"], "ki": "nah_dran", "kind": "burst", "reach": 3.4, "arc": 360, "cost": 30, "status": ["schwach", 4.0], "chain": [
		{"clip": "Sword_Block", "speed": 1.2, "hits": [0.25], "end": 0.8, "dmg": 1.5, "poise": 22, "lunge": 0.0, "push": 6.0, "color": Color(1.0, 0.88, 0.55)}]},
	# Dorrin Asch
	"wassergeschoss": {"name": "Tropfen", "desc": "Hart wie Stein geworfenes Wasser, baut Atem auf.", "grund": true, "tags": ["wasser"], "kind": "shot", "look": "wasser", "reach": 11.0, "gain": 12, "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 0.8, "hits": [0.12], "end": 0.45, "dmg": 1.0, "poise": 8, "lunge": 0.0, "vel": 19.0}]},
	"woge": {"name": "Woge", "desc": "Eine Woge in gerader Linie macht Gegner nass.", "tags": ["wasser"], "ki": "immer", "kind": "linie", "reach": 8.0, "breite": 1.2, "cost": 30, "status": ["nass", 6.0], "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 0.8, "hits": [0.12], "end": 0.45, "dmg": 2.0, "poise": 20, "lunge": 0.0, "push": 3.0, "color": Color(0.35, 0.7, 1.0)}]},
	# Gegner
	"kratzen": {"name": "Kratzen", "grund": true, "kind": "melee", "reach": 1.9, "arc": 90, "cd": 1.6, "chain": [
		{"clip": "Zombie_Scratch", "speed": 1.0, "hits": [0.57], "end": 1.35, "dmg": 1.0, "poise": 10, "lunge": 0.9, "side": 1}]},
	"keule": {"name": "Keule", "grund": true, "kind": "melee", "reach": 1.9, "arc": 100, "cd": 1.2, "far": 4.0, "chain": [
		{"clip": "Sword_Attack", "speed": 0.95, "hits": [0.38], "end": 0.95, "dmg": 0.8, "poise": 8, "lunge": 2.4, "side": 1}]},
	"wuchtschlag": {"name": "Wuchtschlag", "grund": true, "kind": "burst", "reach": 3.4, "arc": 360, "cd": 3.4, "chain": [
		{"clip": "Sword_Regular_C", "speed": 0.62, "hits": [0.65], "end": 1.5, "dmg": 1.7, "poise": 30, "lunge": 0.6, "heavy": true, "warn": true, "color": Color(1.0, 0.3, 0.2)}]},
	"walze": {"name": "Walze", "kind": "melee", "reach": 2.6, "arc": 160, "cd": 8, "far": 9.0, "chain": [
		{"clip": "Shield_Dash", "speed": 0.8, "hits": [0.42], "end": 1.05, "dmg": 1.3, "poise": 25, "lunge": 7.0, "push": 6.0, "heavy": true}]},
	"irrfunke": {"name": "Irrfunke", "grund": true, "tags": ["frost"], "kind": "shot", "look": "eis", "reach": 11.0, "cd": 2.3, "chain": [
		{"clip": "OverhandThrow", "speed": 1.0, "hits": [0.42], "end": 0.95, "dmg": 0.9, "poise": 6, "lunge": 0.0, "vel": 11.0}]},
	"speerwurf": {"name": "Speerwurf", "grund": true, "tags": ["wurf"], "kind": "shot", "look": "harpune", "reach": 11.0, "cd": 2.6, "chain": [
		{"clip": "OverhandThrow", "speed": 0.9, "hits": [0.42], "end": 0.95, "dmg": 1.0, "poise": 9, "lunge": 0.0, "vel": 15.0}]},
	"saebel": {"name": "Säbelhieb", "grund": true, "kind": "melee", "reach": 2.0, "arc": 100, "cd": 1.5, "chain": [
		{"clip": "Sword_Attack", "speed": 0.9, "hits": [0.38], "end": 1.0, "dmg": 0.9, "poise": 9, "lunge": 1.6, "side": 1}]},
	"doppelhieb": {"name": "Doppelhieb", "grund": true, "kind": "melee", "reach": 2.3, "arc": 120, "cd": 1.9, "chain": [
		{"clip": "Sword_Regular_Combo", "speed": 1.05, "hits": [0.27, 0.73], "end": 1.3, "dmg": 0.75, "poise": 9, "lunge": 1.6, "side": 1}]},
	"ansturm": {"name": "Ansturm", "kind": "melee", "reach": 2.3, "arc": 120, "cd": 7, "far": 9.0, "chain": [
		{"clip": "Shield_Dash", "speed": 0.8, "hits": [0.42], "end": 1.05, "dmg": 1.2, "poise": 22, "lunge": 6.5, "push": 4.0, "heavy": true}]},
	"zollhammer": {"name": "Zollhammer", "grund": true, "kind": "burst", "reach": 3.9, "arc": 360, "cd": 2.9, "chain": [
		{"clip": "Sword_Regular_C", "speed": 0.55, "hits": [0.65], "end": 1.5, "dmg": 1.55, "poise": 30, "lunge": 0.4, "heavy": true, "warn": true, "color": Color(1.0, 0.45, 0.2)},
		{"clip": "NinjaJump_Land", "speed": 0.24, "hits": [0.20], "end": 0.75, "dmg": 1.2, "poise": 24, "lunge": 0.0, "heavy": true, "warn": true, "color": Color(1.0, 0.45, 0.2)}]},
	"zollkette": {"name": "Eintreiben", "kind": "linie", "reach": 9.5, "breite": 1.0, "cd": 7, "far": 9.5, "chain": [
		{"clip": "OverhandThrow", "speed": 0.42, "hits": [0.42], "end": 0.95, "dmg": 0.8, "poise": 12, "lunge": 0.0, "push": -9.0, "heavy": true, "warn": true, "color": Color(1.0, 0.72, 0.32)}]},
	"flutmarke": {"name": "Steigendes Wasser", "tags": ["wasser"], "kind": "zone", "reach": 20.0, "radius": 2.3, "t": 1.35, "erst": 1.15, "takt": 9.0, "status": ["nass", 5.0], "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 1.0, "hits": [0.12], "end": 0.45, "dmg": 1.25, "poise": 18, "lunge": 0.0, "push": 1.0, "color": Color(0.25, 0.75, 1.0)}]},
	# Archiv und Turm
	"tintenwurf": {"name": "Tintenwurf", "grund": true, "tags": ["fluch"], "kind": "shot", "look": "tinte", "reach": 11.0, "cd": 2.5, "status": ["schwach", 3.0], "chain": [
		{"clip": "OverhandThrow", "speed": 0.95, "hits": [0.42], "end": 0.95, "dmg": 0.85, "poise": 7, "lunge": 0.0, "vel": 12.0}]},
	"tintenlache": {"name": "Tintenlache", "tags": ["fluch"], "kind": "zone", "reach": 9.0, "radius": 2.1, "cd": 9, "t": 4.0, "erst": 1.1, "takt": 0.8, "status": ["kaelte", 1.5], "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 0.7, "hits": [0.12], "end": 0.45, "dmg": 0.35, "poise": 3, "lunge": 0.0, "push": 0.0, "color": Color(0.45, 0.30, 0.95)}]},
	"klagelaut": {"name": "Klagelaut", "grund": true, "tags": ["ruf"], "kind": "shot", "look": "klang", "reach": 12.0, "cd": 2.8, "pierce": true, "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 0.6, "hits": [0.12], "end": 0.45, "dmg": 0.9, "poise": 10, "lunge": 0.0, "vel": 9.0}]},
	"choral": {"name": "Choral", "tags": ["ruf"], "kind": "burst", "reach": 6.0, "arc": 360, "cd": 11, "heil": 3.2, "chain": [
		{"clip": "Sword_Block", "speed": 0.5, "hits": [0.55], "end": 0.9, "dmg": 0.5, "poise": 10, "lunge": 0.0, "push": 3.0, "warn": true, "color": Color(0.42, 0.95, 0.88)}]},
	"echohieb": {"name": "Echohieb", "grund": true, "tags": ["klinge"], "kind": "melee", "reach": 2.1, "arc": 110, "cd": 1.4, "far": 5.0, "chain": [
		{"clip": "Sword_Dash", "speed": 1.0, "hits": [0.33], "end": 0.80, "dmg": 0.85, "poise": 9, "lunge": 3.6, "side": -1}]},
	"schwengel": {"name": "Schwengel", "grund": true, "kind": "burst", "reach": 3.6, "arc": 360, "cd": 3.2, "chain": [
		{"clip": "Sword_Regular_C", "speed": 0.58, "hits": [0.65], "end": 1.5, "dmg": 1.5, "poise": 28, "lunge": 0.6, "heavy": true, "warn": true, "color": Color(1.0, 0.6, 0.25)}]},
	"stimmgabel": {"name": "Gabelhieb", "grund": true, "kind": "melee", "reach": 3.4, "arc": 200, "cd": 2.3, "chain": [
		{"clip": "Sword_Attack", "speed": 0.62, "hits": [0.38], "end": 1.05, "dmg": 1.2, "poise": 22, "lunge": 1.6, "side": 1, "heavy": true},
		{"clip": "Sword_Regular_Combo", "speed": 0.85, "hits": [0.27, 0.73], "end": 1.3, "dmg": 0.8, "poise": 14, "lunge": 1.6, "side": -1, "heavy": true}]},
	"dissonanz": {"name": "Dissonanz", "kind": "linie", "tags": ["ruf"], "reach": 12.0, "breite": 1.2, "cd": 6.5, "far": 11.0, "chain": [
		{"clip": "OverhandThrow", "speed": 0.42, "hits": [0.42], "end": 0.95, "dmg": 1.35, "poise": 26, "lunge": 0.0, "push": 5.0, "heavy": true, "warn": true, "color": Color(0.42, 0.95, 0.88)}]},
}
## eigen = Eigenschaften eines Gegners, hoechstens zwei, die Regeln stehen in Rules.eigen:
## gepanzert, schwarm, stuetzer (je true), anfaellig und widersteht (Listen von Schulen). Metall leitet Blitz, Menschen bluten.
static var UNITS: Dictionary = Kampagne.dazu(UNITS_PROLOG, "UNITS")
const UNITS_PROLOG := {
	"held": {"name": "Joris", "team": 0, "look": "held", "hp": 220, "base": 13, "armor": 20, "poise": 60, "speed": 5.2, "idle": "Sword_Idle", "slots": {"attack": "hieb", "core": "gezeitenschnitt"}, "range": 1.9, "ai": "aggressiv"},
	"hedda": {"name": "Hedda", "team": 0, "look": "hedda", "hp": 320, "base": 10, "armor": 60, "poise": 100, "speed": 5.0, "idle": "Idle_Shield", "slots": {"attack": "axthieb", "core": "schildstoss"}, "range": 1.8, "ai": "defensiv"},
	"sefka": {"name": "Sefka", "team": 0, "look": "sefka", "hp": 165, "base": 11, "armor": 10, "poise": 40, "speed": 5.4, "idle": "Idle", "slots": {"attack": "harpune", "core": "widerhaken"}, "range": 8.5, "ai": "unterstützend"},
	"iven": {"name": "Iven", "team": 0, "look": "iven", "hp": 175, "base": 10, "armor": 10, "poise": 45, "speed": 4.9, "idle": "Idle", "slots": {"attack": "kerzenwurf", "core": "lichtstoss"}, "range": 8.0, "ai": "unterstützend"},
	"dorrin": {"name": "Dorrin", "team": 0, "look": "dorrin", "hp": 180, "base": 12, "armor": 5, "poise": 40, "speed": 5.0, "idle": "Idle", "slots": {"attack": "wassergeschoss", "core": "woge"}, "range": 8.5, "ai": "unterstützend"},
	"ertrunkener": {"name": "Ertrunkener", "team": 1, "xp": 9, "look": "ertrunkener", "hp": 150, "base": 27, "armor": 0, "poise": 46, "speed": 1.9, "idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd", "walk_speed": 1.02, "eigen": {"anfaellig": ["feuer", "licht"], "widersteht": ["wasser"]}, "slots": {"attack": "kratzen"}, "range": 1.5},
	"salzling": {"name": "Salzling", "team": 1, "xp": 10, "look": "salzling", "hp": 110, "base": 25, "armor": 0, "poise": 32, "speed": 5.6, "idle": "Idle", "eigen": {"anfaellig": ["wucht", "wasser"], "widersteht": ["klinge"]}, "slots": {"attack": "keule"}, "range": 2.8},
	"schlickfresser": {"name": "Schlickfresser", "team": 1, "xp": 70, "look": "schlickfresser", "hp": 1350, "base": 42, "armor": 25, "poise": 260, "speed": 3.6, "idle": "Zombie_Idle", "walk": "Walk", "walk_speed": 1.04, "radius": 0.75, "eigen": {"anfaellig": ["blitz", "frost"], "widersteht": ["wasser", "gift"]}, "slots": {"attack": "wuchtschlag", "skill1": "walze"}, "range": 2.3, "boss": true, "musik": "boss_tier"},
	"wattling": {"name": "Wattling", "team": 1, "xp": 4, "look": "wattling", "hp": 44, "base": 15, "armor": 0, "poise": 26, "speed": 5.2, "idle": "Idle", "eigen": {"schwarm": true}, "slots": {"attack": "keule"}, "range": 2.8},
	"irrlicht": {"name": "Irrlicht", "team": 1, "xp": 12, "look": "irrlicht", "hp": 92, "base": 22, "armor": 0, "poise": 28, "speed": 3.6, "idle": "Idle", "eigen": {"stuetzer": true, "anfaellig": ["wasser", "schatten"]}, "slots": {"attack": "irrfunke"}, "range": 8.5},
	"buettel": {"name": "Zollbüttel", "team": 1, "xp": 16, "look": "buettel", "hp": 230, "base": 28, "armor": 25, "poise": 85, "speed": 3.0, "idle": "Idle_Shield", "eigen": {"gepanzert": true, "anfaellig": ["blitz"]}, "slots": {"attack": "saebel"}, "range": 1.6},
	"karsk_klinge": {"name": "Karsks Klinge", "team": 1, "xp": 12, "look": "karsk_klinge", "hp": 150, "base": 22, "armor": 15, "poise": 46, "speed": 4.6, "idle": "Sword_Idle", "eigen": {"anfaellig": ["blut", "gift"]}, "slots": {"attack": "saebel"}, "range": 1.6},
	"karsk_speer": {"name": "Karsks Werfer", "team": 1, "xp": 12, "look": "karsk_speer", "hp": 110, "base": 20, "armor": 5, "poise": 34, "speed": 4.4, "idle": "Idle", "eigen": {"anfaellig": ["blut", "gift"]}, "slots": {"attack": "speerwurf"}, "range": 8.0},
	"bente": {"name": "Bente Karsk", "team": 1, "xp": 50, "look": "bente", "hp": 620, "base": 27, "armor": 25, "poise": 130, "speed": 5.0, "idle": "Sword_Idle", "eigen": {"anfaellig": ["blut", "gift"]}, "slots": {"attack": "doppelhieb", "skill1": "ansturm"}, "range": 1.7, "boss": true, "musik": "boss_tier"},
	"maren": {"name": "Maren", "team": 0, "look": "maren", "hp": 185, "base": 14, "armor": 10, "poise": 50, "speed": 5.3, "idle": "Idle", "slots": {"attack": "harpune", "core": "widerhaken"}, "range": 8.5, "ai": "aggressiv"},
	"schreiber": {"name": "Schreiber", "team": 1, "xp": 13, "look": "schreiber", "hp": 120, "base": 23, "armor": 0, "poise": 34, "speed": 3.4, "idle": "Idle", "eigen": {"anfaellig": ["feuer", "wasser"], "widersteht": ["fluch"]}, "slots": {"attack": "tintenwurf", "skill1": "tintenlache"}, "range": 8.0},
	"aktenfresser": {"name": "Aktenfresser", "team": 1, "xp": 60, "look": "aktenfresser", "hp": 1500, "base": 38, "armor": 20, "poise": 240, "speed": 4.0, "idle": "Zombie_Idle", "walk": "Walk", "walk_speed": 1.04, "radius": 0.75, "eigen": {"anfaellig": ["feuer", "klinge"], "widersteht": ["wucht"]}, "slots": {"attack": "wuchtschlag", "skill1": "walze"}, "range": 2.3, "boss": true, "musik": "boss_tier"},
	"chor": {"name": "Chorsängerin", "team": 1, "xp": 15, "look": "chor", "hp": 130, "base": 24, "armor": 0, "poise": 36, "speed": 3.2, "idle": "Idle", "eigen": {"stuetzer": true, "widersteht": ["ruf"]}, "slots": {"attack": "klagelaut", "skill1": "choral"}, "range": 8.5},
	"echo": {"name": "Echo", "team": 1, "xp": 14, "look": "echo", "hp": 135, "base": 24, "armor": 5, "poise": 40, "speed": 5.4, "idle": "Sword_Idle", "eigen": {"anfaellig": ["ruf", "wucht"], "widersteht": ["gift", "blut"]}, "slots": {"attack": "echohieb"}, "range": 2.6},
	"glockenwaechter": {"name": "Glockenwächter", "team": 1, "xp": 26, "look": "glockenwaechter", "hp": 420, "base": 30, "armor": 25, "poise": 130, "speed": 3.0, "idle": "Idle_Shield", "radius": 0.5, "eigen": {"gepanzert": true, "anfaellig": ["blitz"]}, "slots": {"attack": "schwengel", "skill1": "ansturm"}, "range": 2.2},
	"stimme": {"name": "Die Stimmgeberin", "team": 1, "xp": 0, "look": "stimme", "hp": 6200, "base": 36, "armor": 30, "poise": 320, "speed": 3.6, "idle": "Idle", "radius": 0.55, "eigen": {"anfaellig": ["wucht", "schatten"], "widersteht": ["ruf", "licht"]}, "slots": {"attack": "stimmgabel", "skill1": "dissonanz"}, "range": 2.6, "boss": true, "musik": "boss_stimme"},
	"zoellner": {"name": "Der Zöllner von Tiefvarn", "team": 1, "xp": 140, "look": "zoellner", "hp": 3400, "base": 38, "armor": 20, "poise": 300, "speed": 3.1, "idle": "Idle_Shield", "radius": 0.6, "eigen": {"gepanzert": true, "anfaellig": ["blitz"]}, "slots": {"attack": "zollhammer", "skill1": "zollkette"}, "range": 2.2, "boss": true, "musik": "boss_zoellner"},
}

## Klassen der Hauptfigur: Grundwerte, Aussehen, Startfaehigkeiten. vorschlag = erste Punkte fuer Eilige und den Bot, attr = empfohlene Werte (zusammen 12), rat = worauf es ankommt.
## eigenheit und kehrseite = [Name, Text, Boni, Zusatz]: beides gilt immer und steht so im Charakterbau. Der Name der Klasse richtet sich nach der Gestalt.
const KLASSEN := {
	"klingenwacht": {"name": "Klingenwacht", "name_w": "Klingenwacht", "hp": 220, "base": 13, "armor": 20, "poise": 60, "speed": 5.2, "range": 1.9, "idle": "Sword_Idle", "ai": "aggressiv", "look": "held", "waffe": "klinge", "slots": {"attack": "hieb", "core": "gezeitenschnitt"}, "attr": {"kraft": 4, "gewandt": 2, "geist": 1, "zaeh": 3, "gespuer": 2}, "rat": ["kraft", "zaeh"], "vorschlag": ["brandungsstoss", "glockenschlag"],
		"stufe": 1, "kurz": "Steht vorn und trifft viele", "stark": ["Weite Hiebe gegen ganze Gruppen", "Hält auch ohne Heilung lange durch"], "schwach": ["Muss an jeden Gegner heran", "Kommt schlecht wieder weg"],
		"eigenheit": ["Im Takt", "Jeder dritte Treffer in Folge gibt 30 % Haltung zurück und einen kleinen Schild.", {}, {"regel": "im_takt"}], "kehrseite": ["Schwere Schritte", "Ausweichrollen laden 25 % langsamer nach.", {}, {"regel": "schwere_schritte"}]},
	"schattengaenger": {"name": "Schattengänger", "name_w": "Schattengängerin", "hp": 190, "base": 13, "armor": 10, "poise": 42, "speed": 5.7, "range": 1.6, "idle": "Sword_Idle", "ai": "aggressiv", "look": "schatten", "waffe": "dolch", "slots": {"attack": "stichfolge", "core": "kehrtwende"}, "attr": {"kraft": 2, "gewandt": 4, "geist": 1, "zaeh": 2, "gespuer": 3}, "rat": ["gewandt", "gespuer"], "vorschlag": ["nebelschritt", "schuldzeichen"],
		"stufe": 2, "kurz": "Schnell da, schnell wieder fort", "stark": ["Höchster Schaden gegen ein einzelnes Ziel", "Gift und Fallen arbeiten weiter, wenn du längst fort bist"], "schwach": ["Verzeiht keinen stehengebliebenen Moment", "Lange Kämpfe gegen viele sind mühsam"],
		"eigenheit": ["Aus dem Rücken", "Treffer von hinten richten 30 % mehr Schaden an.", {}, {"regel": "ruecken"}], "kehrseite": ["Leichtes Tuch", "8 % weniger Leben.", {"leben_p": -8}, {}]},
	"glutweber": {"name": "Glutweber", "name_w": "Glutweberin", "hp": 155, "base": 14, "armor": 5, "poise": 38, "speed": 5.1, "range": 8.0, "idle": "Idle", "ai": "unterstützend", "look": "glut", "waffe": "stab", "slots": {"attack": "glutball", "core": "flammenstoss"}, "attr": {"kraft": 3, "gewandt": 2, "geist": 3, "zaeh": 1, "gespuer": 3}, "rat": ["kraft", "geist"], "vorschlag": ["feuerlanze", "aschefeld"],
		"stufe": 2, "kurz": "Feuer aus der Ferne, je länger, je heißer", "stark": ["Viel Schaden auf Abstand und in der Fläche", "Wird stärker, solange nichts abkühlt"], "schwach": ["Hält wenig aus", "Verbrennt sich bei voller Hitze selbst"],
		"eigenheit": ["Überhitzt", "Jeder Angriff und jede Fähigkeit gibt 5 % Schaden für 4 s, bis zu 30 %.", {}, {"regel": "ueberhitzt"}], "kehrseite": ["Eigene Glut", "Bei voller Hitze kostet jede Fähigkeit 3 % deines Lebens.", {}, {}]},
	"bergungsmeisterin": {"name": "Bergungsmeister", "name_w": "Bergungsmeisterin", "hp": 300, "base": 12, "armor": 50, "poise": 95, "speed": 5.2, "range": 1.8, "idle": "Idle_Shield", "ai": "defensiv", "look": "berg", "waffe": "axt", "slots": {"attack": "axthieb", "core": "schildstoss"}, "attr": {"kraft": 3, "gewandt": 1, "geist": 1, "zaeh": 5, "gespuer": 2}, "rat": ["zaeh", "kraft"], "vorschlag": ["rammbock", "zu_mir"],
		"stufe": 1, "kurz": "Stellt sich zwischen andere und den Rest", "stark": ["Steckt am meisten weg", "Zieht Gegner heran und bricht ihre Haltung"], "schwach": ["Wenig eigener Schaden", "Langsam, holt niemanden ein"],
		"eigenheit": ["Dazwischen", "Fängt ein Fünftel des Schadens ab, der andere in der Nähe trifft. Ist niemand da, erleidest du selbst 10 % weniger.", {}, {"regel": "dazwischen"}], "kehrseite": ["Schweres Gerät", "10 % weniger Schaden, 4 % langsamer.", {"schaden": -10, "tempo": -4}, {}]},
	"kerzenmoench": {"name": "Kerzenmönch", "name_w": "Kerzennonne", "hp": 185, "base": 13, "armor": 12, "poise": 48, "speed": 5.0, "range": 8.0, "idle": "Idle", "ai": "unterstützend", "look": "moench", "waffe": "stab", "slots": {"attack": "kerzenwurf", "core": "lichtstoss"}, "attr": {"kraft": 1, "gewandt": 1, "geist": 5, "zaeh": 3, "gespuer": 2}, "rat": ["geist", "zaeh"], "vorschlag": ["kerzenlicht", "lichtkreis"],
		"stufe": 2, "kurz": "Heilt, segnet und verflucht", "stark": ["Beste Heilung, auch für sich selbst", "Gefürchtet bei allem, was ertrunken ist"], "schwach": ["Kämpfe gegen Lebende dauern", "Auf Gefährten angewiesen, die zuschlagen"],
		"eigenheit": ["Geteiltes Licht", "Heilt eine deiner Fähigkeiten über das volle Leben hinaus, wird die Hälfte davon zum Schild.", {}, {"regel": "geteiltes_licht"}], "kehrseite": ["Friedfertig", "12 % weniger Schaden. Gegen Ertrunkene, auch Büttel und Schreiber, dafür 20 % mehr.", {"schaden": -12}, {"gegen": [["ertrunken", 20]]}]},
	"netzfaengerin": {"name": "Netzfänger", "name_w": "Netzfängerin", "hp": 175, "base": 12, "armor": 10, "poise": 42, "speed": 5.4, "range": 8.5, "idle": "Idle", "ai": "unterstützend", "look": "fang", "waffe": "harpune", "slots": {"attack": "harpune", "core": "widerhaken"}, "attr": {"kraft": 2, "gewandt": 4, "geist": 1, "zaeh": 2, "gespuer": 3}, "rat": ["gewandt", "gespuer"], "vorschlag": ["fangnetz", "sog"],
		"stufe": 2, "kurz": "Hält fest und trifft aus der Ferne", "stark": ["Bestimmt, wer sich bewegen darf", "Große Reichweite"], "schwach": ["Schwach, sobald jemand direkt davorsteht", "Netze wollen vorbereitet sein"],
		"eigenheit": ["Fester Griff", "20 % mehr Schaden gegen Gefesselte und Gezeichnete.", {}, {"gegen": [["netz", 20], ["mark", 20]]}], "kehrseite": ["Zu nah", "15 % weniger Schaden gegen Gegner unter 3,5 m Abstand.", {}, {"gegen": [["nah", -15]]}]},
	"gezeitengelehrter": {"name": "Gezeitengelehrter", "name_w": "Gezeitengelehrte", "hp": 180, "base": 13, "armor": 5, "poise": 44, "speed": 5.1, "range": 8.5, "idle": "Idle", "ai": "unterstützend", "look": "gelehrt", "waffe": "stab", "slots": {"attack": "wassergeschoss", "core": "woge"}, "attr": {"kraft": 2, "gewandt": 2, "geist": 4, "zaeh": 1, "gespuer": 3}, "rat": ["geist", "gespuer"], "vorschlag": ["flutwelle", "tiefendruck"],
		"stufe": 3, "kurz": "Wasser, Kälte und geliehene Zeit", "stark": ["Beherrscht das ganze Feld", "Bremst, durchnässt, dehnt die Zeit"], "schwach": ["Kommt leicht aus dem Tritt", "Richtet sich nach der Tide, nicht umgekehrt"],
		"eigenheit": ["Gezeitenwechsel", "Alle 8 s wechseln Flut und Ebbe. Flut: 15 % mehr Schaden. Ebbe: Fähigkeiten laden um ein Drittel schneller.", {}, {"regel": "gezeiten"}], "kehrseite": ["Unsicherer Stand", "20 % weniger Haltung. Der Wechsel lässt sich nicht aufhalten.", {"haltung_p": -20}, {}]},
}
## Name der Klasse passend zur Gestalt ("" oder "w")
static func klassenname(k: String, gestalt := "") -> String: return KLASSEN[k]["name_w" if gestalt == "w" else "name"]

## Gefaehrten: Klasse fuer Ausruestung und Haltung, eigener Baum (baum, siehe PathsEigen), eigene Werte und Eigenheit
static var GEFAEHRTEN: Dictionary = Kampagne.dazu(GEFAEHRTEN_PROLOG, "GEFAEHRTEN")
const GEFAEHRTEN_PROLOG := {
	"hedda": {"klasse": "bergungsmeisterin", "titel": "Bergungsmeisterin", "waffe": "axt", "attr": {"kraft": 3, "gewandt": 1, "geist": 1, "zaeh": 5, "gespuer": 2}, "vorschlag": ["rammbock", "zu_mir"]},
	"sefka": {"klasse": "netzfaengerin", "titel": "Fischerin", "baum": "sefka", "waffe": "harpune", "attr": {"kraft": 2, "gewandt": 4, "geist": 1, "zaeh": 2, "gespuer": 4}, "vorschlag": ["fangnetz", "leine_aus"],
		"eigenheit": ["Erster Wurf", "Trifft Sefka einen unverletzten Gegner, ist der Treffer kritisch und zeichnet ihn für 5 s.", {}, {"regel": "erster_wurf"}]},
	"iven": {"klasse": "kerzenmoench", "titel": "Kerzenmönch", "waffe": "stab", "attr": {"kraft": 1, "gewandt": 1, "geist": 5, "zaeh": 3, "gespuer": 2}, "vorschlag": ["kerzenlicht", "lichtkreis"]},
	"dorrin": {"klasse": "gezeitengelehrter", "titel": "Gezeitengelehrter", "waffe": "stab", "attr": {"kraft": 1, "gewandt": 2, "geist": 5, "zaeh": 1, "gespuer": 3}, "vorschlag": ["flutwelle", "tiefendruck"]},
	"maren": {"klasse": "netzfaengerin", "titel": "Netzfängerin", "waffe": "harpune", "attr": {"kraft": 3, "gewandt": 4, "geist": 1, "zaeh": 3, "gespuer": 3}, "vorschlag": ["fangnetz", "sog"]},
}
