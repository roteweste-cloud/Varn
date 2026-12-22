class_name Abilities
## Alle Faehigkeiten der Qualitaetsprobe. Zeiten in Sekunden der Originalanimation, Trefferzeitpunkte gemessen.
const D := {
	# Hauptfigur, Klingenwacht
	"hieb": {"name": "Hieb", "desc": "Dreierfolge, baut Kraft auf.", "kind": "melee", "reach": 2.3, "arc": 120, "gain": 12, "chain": [
		{"clip": "Sword_Regular_A", "speed": 1.25, "hits": [0.25], "end": 0.43, "rec": "Sword_Regular_A_Rec", "dmg": 1.0, "poise": 8, "lunge": 1.0, "side": 1},
		{"clip": "Sword_Regular_B", "speed": 1.3, "hits": [0.27], "end": 0.53, "rec": "Sword_Regular_B_Rec", "dmg": 1.1, "poise": 9, "lunge": 1.0, "side": -1},
		{"clip": "Sword_Regular_C", "speed": 1.5, "from": 0.28, "hits": [0.65], "end": 1.05, "dmg": 1.8, "poise": 20, "lunge": 1.6, "side": 1, "heavy": true}]},
	"gezeitenschnitt": {"name": "Gezeitenschnitt", "desc": "Weiter Schwung gegen alle vor dir.", "kind": "melee", "reach": 3.3, "arc": 220, "cost": 30, "chain": [
		{"clip": "Sword_Attack", "speed": 1.35, "from": 0.05, "hits": [0.38], "end": 0.85, "dmg": 2.4, "poise": 26, "lunge": 1.2, "side": 1, "heavy": true}]},
	"brandungsstoss": {"name": "Brandungsstoß", "desc": "Stürmt vor und trifft alles auf dem Weg.", "kind": "melee", "reach": 2.6, "arc": 150, "cd": 6, "far": 7.0, "chain": [
		{"clip": "Sword_Dash", "speed": 1.35, "hits": [0.33], "end": 0.80, "dmg": 1.9, "poise": 30, "lunge": 5.5, "side": -1, "heavy": true}]},
	"glockenschlag": {"name": "Glockenschlag", "desc": "Erschüttert den Boden. Zerreißt Netze für Zusatzschaden.", "kind": "burst", "reach": 4.2, "arc": 360, "cd": 12, "combo": "netz", "chain": [
		{"clip": "NinjaJump_Land", "speed": 1.4, "hits": [0.14], "end": 0.75, "dmg": 2.6, "poise": 55, "lunge": 0.0, "heavy": true, "color": Color(1.0, 0.72, 0.32)}]},
	# Hedda Rauk
	"axthieb": {"name": "Axthieb", "desc": "Schwerer Schlag, baut Kraft auf.", "kind": "melee", "reach": 2.2, "arc": 110, "gain": 16, "chain": [
		{"clip": "Sword_Regular_A", "speed": 1.05, "hits": [0.25], "end": 0.43, "rec": "Sword_Regular_A_Rec", "dmg": 1.1, "poise": 14, "lunge": 0.8, "side": 1},
		{"clip": "Sword_Regular_B", "speed": 1.05, "hits": [0.27], "end": 0.53, "rec": "Sword_Regular_B_Rec", "dmg": 1.2, "poise": 16, "lunge": 0.8, "side": -1}]},
	"schildstoss": {"name": "Schildstoß", "desc": "Bricht Haltung.", "kind": "melee", "reach": 2.4, "arc": 90, "cost": 25, "chain": [
		{"clip": "Shield_OneShot", "speed": 1.2, "hits": [0.10], "end": 0.6, "dmg": 1.0, "poise": 48, "lunge": 1.4, "push": 5.0, "heavy": true}]},
	"rammbock": {"name": "Rammbock", "desc": "Rennt mit dem Schild voran.", "kind": "melee", "reach": 2.3, "arc": 140, "cd": 8, "far": 7.0, "chain": [
		{"clip": "Shield_Dash", "speed": 1.2, "hits": [0.30], "end": 0.85, "dmg": 1.4, "poise": 40, "lunge": 6.0, "push": 7.0, "heavy": true}]},
	"zu_mir": {"name": "Zu mir!", "desc": "Zieht Gegner auf sich und senkt erlittenen Schaden.", "kind": "taunt", "reach": 9.0, "arc": 360, "cd": 14, "chain": [
		{"clip": "Sword_Block", "speed": 1.2, "hits": [0.25], "end": 0.8, "dmg": 0.0, "poise": 0, "lunge": 0.0, "color": Color(1.0, 0.45, 0.25)}]},
	# Sefka
	"harpune": {"name": "Harpune", "desc": "Wurf auf Distanz, baut Kraft auf.", "kind": "shot", "reach": 12.0, "gain": 14, "chain": [
		{"clip": "OverhandThrow", "speed": 1.7, "hits": [0.42], "end": 0.95, "dmg": 1.0, "poise": 9, "lunge": 0.0, "vel": 24.0}]},
	"widerhaken": {"name": "Widerhaken", "desc": "Durchschlägt alle Gegner in einer Linie.", "kind": "shot", "reach": 14.0, "cost": 30, "pierce": true, "chain": [
		{"clip": "OverhandThrow", "speed": 1.4, "hits": [0.42], "end": 1.0, "dmg": 2.2, "poise": 24, "lunge": 0.0, "vel": 30.0, "heavy": true}]},
	"fangnetz": {"name": "Fangnetz", "desc": "Hält Gegner 3 s fest. Verbindet sich mit Glockenschlag.", "kind": "zone", "reach": 11.0, "cd": 10, "radius": 2.6, "effect": "netz", "chain": [
		{"clip": "OverhandThrow", "speed": 1.5, "hits": [0.42], "end": 0.95, "dmg": 0.4, "poise": 5, "lunge": 0.0, "color": Color(0.45, 0.95, 0.8)}]},
	"sog": {"name": "Sogfalle", "desc": "Ein Strudel zieht Gegner zusammen und schadet ihnen.", "kind": "zone", "reach": 10.0, "cd": 16, "radius": 3.4, "effect": "sog", "chain": [
		{"clip": "Spell_Simple_Shoot", "speed": 1.0, "hits": [0.12], "end": 0.45, "dmg": 0.35, "poise": 6, "lunge": 0.0, "color": Color(0.25, 0.7, 0.95)}]},
	# Gegner
	"kratzen": {"name": "Kratzen", "kind": "melee", "reach": 1.9, "arc": 90, "cd": 1.6, "chain": [
		{"clip": "Zombie_Scratch", "speed": 1.0, "hits": [0.57], "end": 1.35, "dmg": 1.0, "poise": 10, "lunge": 0.9, "side": 1}]},
	"keule": {"name": "Keule", "kind": "melee", "reach": 1.9, "arc": 100, "cd": 1.2, "far": 4.0, "chain": [
		{"clip": "Sword_Attack", "speed": 0.95, "hits": [0.38], "end": 0.95, "dmg": 0.8, "poise": 8, "lunge": 2.4, "side": 1}]},
	"wuchtschlag": {"name": "Wuchtschlag", "kind": "burst", "reach": 3.4, "arc": 360, "cd": 3.4, "chain": [
		{"clip": "Sword_Regular_C", "speed": 0.62, "hits": [0.65], "end": 1.5, "dmg": 1.7, "poise": 30, "lunge": 0.6, "heavy": true, "warn": true, "color": Color(1.0, 0.3, 0.2)}]},
	"walze": {"name": "Walze", "kind": "melee", "reach": 2.6, "arc": 160, "cd": 8, "far": 9.0, "chain": [
		{"clip": "Shield_Dash", "speed": 0.8, "hits": [0.42], "end": 1.05, "dmg": 1.3, "poise": 25, "lunge": 7.0, "push": 6.0, "heavy": true}]},
}
const UNITS := {
	"held": {"name": "Joris", "team": 0, "look": "held", "hp": 220, "base": 13, "armor": 20, "poise": 60, "speed": 5.2, "idle": "Sword_Idle", "slots": {"attack": "hieb", "core": "gezeitenschnitt", "skill1": "brandungsstoss", "skill2": "glockenschlag"}, "range": 1.9, "ai": "aggressiv"},
	"hedda": {"name": "Hedda", "team": 0, "look": "hedda", "hp": 320, "base": 10, "armor": 60, "poise": 100, "speed": 5.0, "idle": "Idle_Shield", "slots": {"attack": "axthieb", "core": "schildstoss", "skill1": "rammbock", "skill2": "zu_mir"}, "range": 1.8, "ai": "defensiv"},
	"sefka": {"name": "Sefka", "team": 0, "look": "sefka", "hp": 165, "base": 11, "armor": 10, "poise": 40, "speed": 5.4, "idle": "Idle", "slots": {"attack": "harpune", "core": "widerhaken", "skill1": "fangnetz", "skill2": "sog"}, "range": 8.5, "ai": "unterstützend"},
	"ertrunkener": {"name": "Ertrunkener", "team": 1, "look": "ertrunkener", "hp": 150, "base": 27, "armor": 0, "poise": 46, "speed": 1.9, "idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd", "walk_speed": 1.02, "slots": {"attack": "kratzen"}, "range": 1.5},
	"salzling": {"name": "Salzling", "team": 1, "look": "salzling", "hp": 110, "base": 25, "armor": 0, "poise": 32, "speed": 5.6, "idle": "Idle", "slots": {"attack": "keule"}, "range": 2.8},
	"schlickfresser": {"name": "Schlickfresser", "team": 1, "look": "schlickfresser", "hp": 1350, "base": 42, "armor": 25, "poise": 260, "speed": 3.6, "idle": "Zombie_Idle", "walk": "Walk", "walk_speed": 1.04, "radius": 0.75, "slots": {"attack": "wuchtschlag", "skill1": "walze"}, "range": 2.3, "boss": true},
}
