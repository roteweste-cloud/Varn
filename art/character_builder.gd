class_name CharacterBuilder
## Setzt Figuren aus Einzelteilen auf einem gemeinsamen Skelett zusammen.
const DIR := "res://art/models/"
static var _lib: AnimationLibrary

static var LOOKS: Dictionary = Kampagne.dazu(LOOKS_PROLOG, "LOOKS")
const LOOKS_PROLOG := {
	"held": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Arms_Bracer", "Male_Ranger_Body", "Male_Ranger_Body_Belts", "Male_Ranger_Feet_Boots", "Male_Ranger_Legs", "Male_Ranger_Acc_Pauldron", "Hair_SimpleParted"], "skin": "T_Ranger_2_BaseColor", "tint": Color(0.80, 0.88, 0.95), "right": "Sword_Bronze"},
	"hedda": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Ranger_Arms", "Female_Ranger_Arms_Bracer", "Female_Ranger_Body", "Female_Ranger_Body_Belts", "Female_Ranger_Feet_Boots", "Female_Ranger_Feet_Kneepads", "Female_Ranger_Legs", "Female_Ranger_Acc_Pauldrons", "Hair_Buns"], "skin": "T_Ranger_3_BaseColor", "tint": Color(1.0, 0.86, 0.74), "right": "Axe_Bronze", "left": "Shield_Wooden", "scale": 1.04},
	"sefka": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Peasant_Body", "Female_Peasant_Legs", "Female_Ranger_Feet_Boots", "Female_Ranger_Arms_Bracer", "Female_Ranger_Head_Hood"], "skin": "T_Peasant_2_BaseColor", "tint": Color(0.72, 0.92, 0.88), "right": "harpoon", "scale": 0.97},
	"schatten": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Body", "Male_Ranger_Feet_Boots", "Male_Ranger_Feet_KneePads", "Male_Ranger_Legs", "Male_Ranger_Head_Hood"], "skin": "T_Ranger_3_BaseColor", "tint": Color(0.50, 0.54, 0.66), "right": "dolch", "left": "dolch", "scale": 0.98},
	"glut": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Ranger_Arms_Bracer", "Male_Peasant_Body", "Male_Ranger_Body_Belts", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Hair_Buzzed"], "skin": "T_Peasant_2_BaseColor", "tint": Color(1.0, 0.70, 0.52), "right": "glutstab"},
	"iven": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Peasant_Body", "Male_Peasant_Legs", "Male_Peasant_Feet", "Hair_Beard"], "skin": "T_Peasant_BaseColor", "tint": Color(0.96, 0.88, 0.72), "right": "kerzenstab", "scale": 1.02, "hands": true},
	"dorrin": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Peasant_Body", "Male_Ranger_Acc_Pauldron", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Hair_Long"], "skin": "T_Ranger_2_BaseColor", "tint": Color(0.60, 0.70, 0.95), "right": "salzstab", "scale": 1.0},
	"bergerin": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Peasant_Body", "Female_Peasant_Legs", "Female_Peasant_Feet", "Hair_Long"], "skin": "T_Peasant_3_BaseColor", "tint": Color(0.88, 0.80, 0.78)},
	"ertrunkener": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Peasant_Body", "Male_Peasant_Legs", "Male_Peasant_Feet", "Hair_Beard"], "skin": "T_Peasant_3_BaseColor", "tint": Color(0.46, 0.66, 0.64), "drowned": true, "hands": true},
	"salzling": {"scene": "monsters/Imp.glb", "skin": "T_Imp_BaseColor_2", "saturation": 0.3, "tint": Color(0.62, 0.86, 0.9), "drowned": true, "scale": 0.86},
	"schlickfresser": {"scene": "monsters/Puglin.glb", "skin": "T_Puglin_BaseColor_3", "saturation": 0.45, "tint": Color(0.42, 0.52, 0.46), "drowned": true, "scale": 1.35},
	"held_w": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Ranger_Arms", "Female_Ranger_Arms_Bracer", "Female_Ranger_Body", "Female_Ranger_Body_Belts", "Female_Ranger_Feet_Boots", "Female_Ranger_Legs", "Female_Ranger_Acc_Pauldrons", "Hair_Long"], "skin": "T_Ranger_2_BaseColor", "tint": Color(0.80, 0.88, 0.95), "right": "Sword_Bronze"},
	"schatten_w": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Ranger_Arms", "Female_Ranger_Body", "Female_Ranger_Feet_Boots", "Female_Ranger_Feet_Kneepads", "Female_Ranger_Legs", "Female_Ranger_Head_Hood"], "skin": "T_Ranger_3_BaseColor", "tint": Color(0.50, 0.54, 0.66), "right": "dolch", "left": "dolch", "scale": 0.98},
	"glut_w": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Ranger_Arms_Bracer", "Female_Peasant_Body", "Female_Ranger_Body_Belts", "Female_Ranger_Legs", "Female_Ranger_Feet_Boots", "Hair_BuzzedFemale"], "skin": "T_Peasant_2_BaseColor", "tint": Color(1.0, 0.70, 0.52), "right": "glutstab"},
	# Klassen der Hauptfigur ohne Vorbild unter den Gefaehrten
	"berg": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Arms_Bracer", "Male_Ranger_Body", "Male_Ranger_Body_Belts", "Male_Ranger_Feet_Boots", "Male_Ranger_Feet_KneePads", "Male_Ranger_Legs", "Male_Ranger_Acc_Pauldron", "Hair_Buzzed", "Hair_Beard"], "skin": "T_Ranger_3_BaseColor", "tint": Color(1.0, 0.86, 0.74), "right": "Axe_Bronze", "left": "Shield_Wooden", "scale": 1.05},
	"berg_w": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Ranger_Arms", "Female_Ranger_Arms_Bracer", "Female_Ranger_Body", "Female_Ranger_Body_Belts", "Female_Ranger_Feet_Boots", "Female_Ranger_Feet_Kneepads", "Female_Ranger_Legs", "Female_Ranger_Acc_Pauldrons", "Hair_Long"], "skin": "T_Ranger_3_BaseColor", "tint": Color(1.0, 0.86, 0.74), "right": "Axe_Bronze", "left": "Shield_Wooden", "scale": 1.03},
	"moench": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Peasant_Body", "Male_Peasant_Legs", "Male_Ranger_Feet_Boots", "Hair_Buzzed"], "skin": "T_Peasant_BaseColor", "tint": Color(0.94, 0.88, 0.76), "right": "kerzenstab", "hands": true},
	"moench_w": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Peasant_Body", "Female_Peasant_Legs", "Female_Ranger_Feet_Boots", "Hair_Buns"], "skin": "T_Peasant_BaseColor", "tint": Color(0.94, 0.88, 0.76), "right": "kerzenstab", "hands": true},
	"fang": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Ranger_Arms_Bracer", "Male_Peasant_Body", "Male_Peasant_Legs", "Male_Ranger_Feet_Boots", "Hair_Long"], "skin": "T_Peasant_2_BaseColor", "tint": Color(0.70, 0.86, 0.84), "right": "harpoon"},
	"fang_w": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Ranger_Arms_Bracer", "Female_Peasant_Body", "Female_Peasant_Legs", "Female_Ranger_Feet_Boots", "Hair_Buns"], "skin": "T_Peasant_2_BaseColor", "tint": Color(0.70, 0.86, 0.84), "right": "harpoon", "scale": 0.98},
	"gelehrt": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Peasant_Body", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Male_Ranger_Body_Belts", "Hair_SimpleParted"], "skin": "T_Ranger_2_BaseColor", "tint": Color(0.60, 0.72, 0.95), "right": "salzstab"},
	"gelehrt_w": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Ranger_Arms", "Female_Peasant_Body", "Female_Ranger_Legs", "Female_Ranger_Feet_Boots", "Female_Ranger_Body_Belts", "Hair_Long"], "skin": "T_Ranger_2_BaseColor", "tint": Color(0.60, 0.72, 0.95), "right": "salzstab"},
	"pell": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Peasant_Body", "Male_Peasant_Legs", "Male_Ranger_Feet_Boots", "Hair_SimpleParted"], "skin": "T_Peasant_3_BaseColor", "tint": Color(0.52, 0.60, 0.68), "scale": 0.96},
	"ollo": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Peasant_Body", "Male_Ranger_Body_Belts", "Male_Peasant_Legs", "Male_Peasant_Feet", "Hair_Beard"], "skin": "T_Peasant_2_BaseColor", "tint": Color(1.0, 0.82, 0.60), "scale": 1.05},
	"nele": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Peasant_Body", "Female_Peasant_Legs", "Female_Peasant_Feet", "Hair_Buns"], "skin": "T_Peasant_BaseColor", "tint": Color(1.0, 0.86, 0.62), "scale": 0.68},
	"harm": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Peasant_Body", "Female_Peasant_Legs", "Female_Peasant_Feet", "Female_Ranger_Head_Hood"], "skin": "T_Peasant_3_BaseColor", "tint": Color(0.66, 0.68, 0.72), "scale": 0.92},
	"jonte": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Peasant_Body", "Male_Peasant_Legs", "Male_Ranger_Feet_Boots", "Hair_Buzzed"], "skin": "T_Peasant_BaseColor", "tint": Color(0.86, 0.80, 0.66)},
	"bente": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Ranger_Arms", "Female_Ranger_Arms_Bracer", "Female_Ranger_Body", "Female_Ranger_Body_Belts", "Female_Ranger_Feet_Boots", "Female_Ranger_Feet_Kneepads", "Female_Ranger_Legs", "Female_Ranger_Acc_Pauldrons", "Hair_BuzzedFemale"], "skin": "T_Ranger_BaseColor", "tint": Color(0.98, 0.52, 0.42), "right": "Sword_Bronze", "scale": 1.05},
	"karsk_klinge": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Body", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Hair_Buzzed"], "skin": "T_Ranger_BaseColor", "tint": Color(0.82, 0.50, 0.42), "right": "Sword_Bronze"},
	"karsk_speer": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Ranger_Arms_Bracer", "Male_Ranger_Body", "Male_Peasant_Legs", "Male_Ranger_Feet_Boots", "Male_Ranger_Head_Hood"], "skin": "T_Ranger_BaseColor", "tint": Color(0.80, 0.55, 0.45), "right": "harpoon", "scale": 0.97},
	"wache": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Body", "Male_Ranger_Body_Belts", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Male_Ranger_Acc_Pauldron", "Hair_Beard"], "skin": "T_Ranger_3_BaseColor", "tint": Color(0.62, 0.72, 0.70), "right": "harpoon", "scale": 1.04},
	"wattling": {"scene": "monsters/Imp.glb", "skin": "T_Imp_BaseColor_1", "saturation": 0.25, "tint": Color(0.52, 0.46, 0.38), "drowned": true, "scale": 0.74},
	"irrlicht": {"scene": "monsters/Imp.glb", "skin": "T_Imp_BaseColor_3", "saturation": 0.35, "tint": Color(0.55, 0.85, 1.0), "drowned": true, "scale": 0.8, "glow": 5.0, "schein": Color(0.4, 0.85, 1.0)},
	"buettel": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Arms_Bracer", "Male_Ranger_Body", "Male_Ranger_Body_Belts", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Male_Ranger_Acc_Pauldron", "Male_Ranger_Head_Hood"], "skin": "T_Ranger_3_BaseColor", "tint": Color(0.48, 0.62, 0.62), "drowned": true, "hands": true, "right": "Sword_Bronze", "left": "Shield_Wooden", "scale": 1.06},
	"maren": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Peasant_Body", "Female_Peasant_Legs", "Female_Ranger_Feet_Boots", "Female_Ranger_Arms_Bracer", "Hair_Long"], "skin": "T_Peasant_2_BaseColor", "tint": Color(0.62, 0.78, 0.80), "right": "harpoon", "scale": 0.98},
	"schreiber": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Peasant_Arms", "Male_Peasant_Body", "Male_Peasant_Legs", "Male_Peasant_Feet", "Male_Ranger_Head_Hood"], "skin": "T_Peasant_2_BaseColor", "tint": Color(0.52, 0.48, 0.72), "drowned": true, "hands": true, "glow": 3.0},
	"aktenfresser": {"scene": "monsters/Puglin.glb", "skin": "T_Puglin_BaseColor_1", "saturation": 0.25, "tint": Color(0.74, 0.68, 0.52), "drowned": true, "scale": 1.4},
	"chor": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Peasant_Body", "Female_Peasant_Legs", "Female_Peasant_Feet", "Hair_Long"], "skin": "T_Peasant_BaseColor", "tint": Color(0.60, 0.86, 0.84), "drowned": true, "hands": true, "glow": 4.0, "schein": Color(0.4, 0.95, 0.88)},
	"echo": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Body", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Male_Ranger_Acc_Pauldron", "Hair_SimpleParted"], "skin": "T_Ranger_2_BaseColor", "tint": Color(0.40, 0.72, 0.78), "drowned": true, "hands": true, "glow": 4.5, "right": "Sword_Bronze"},
	"glockenwaechter": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Arms_Bracer", "Male_Ranger_Body", "Male_Ranger_Body_Belts", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Male_Ranger_Feet_KneePads", "Male_Ranger_Acc_Pauldron", "Male_Ranger_Head_Hood"], "skin": "T_Ranger_BaseColor", "tint": Color(0.78, 0.66, 0.44), "drowned": true, "hands": true, "right": "hammer", "scale": 1.28},
	"stimme": {"body": "Superhero_Female_FullBody", "head_only": true, "parts": ["Female_Peasant_Arms", "Female_Peasant_Body", "Female_Ranger_Body_Belts", "Female_Peasant_Legs", "Female_Peasant_Feet", "Female_Ranger_Acc_Pauldrons", "Hair_Long"], "skin": "T_Peasant_3_BaseColor", "tint": Color(0.82, 0.90, 0.86), "drowned": true, "hands": true, "glow": 3.5, "right": "gabel", "scale": 1.55, "schein": Color(0.42, 0.95, 0.88)},
	"zoellner": {"body": "Superhero_Male_FullBody", "head_only": true, "parts": ["Male_Ranger_Arms", "Male_Ranger_Arms_Bracer", "Male_Ranger_Body", "Male_Ranger_Body_Belts", "Male_Ranger_Legs", "Male_Ranger_Feet_Boots", "Male_Ranger_Feet_KneePads", "Male_Ranger_Acc_Pauldron", "Hair_Beard"], "skin": "T_Ranger_2_BaseColor", "tint": Color(0.70, 0.72, 0.62), "drowned": true, "hands": true, "right": "hammer", "scale": 1.62, "schein": Color(1.0, 0.72, 0.35)},
}

## Neue Gestalten vor gemalter Kulisse nach den Portraets, siehe Gewand. umhang und rock = [Farbe, Fetzen am Saum, Laenge]
## dazu = zusaetzliche Teile, tuch = Teile aus gewebtem Stoff (Farbe), faerben = Teile getoent, schmal = Schulterbreite, haar und haut = Farben, straehnen = [Farbe, Laenge]. Ein Name mit $ meint nur Teile, die so enden
const NEU := {
	"sefka": {"tint": Color(0.78, 0.74, 0.62), "faerben": {"Legs": Color(0.42, 0.33, 0.25), "Peasant_Body": Color(0.62, 0.46, 0.34), "Boots": Color(0.62, 0.48, 0.38), "Bracer": Color(0.36, 0.27, 0.20)}, "umhang": [Color(0.095, 0.195, 0.16), 0.20, 0.66], "rock": [Color(0.21, 0.165, 0.115), 0.10, 0.84], "netz": true, "kragen": Color(0.115, 0.235, 0.19), "tuch": {"Hood": Color(0.11, 0.225, 0.185), "_Arms$": Color(0.27, 0.225, 0.165)}, "straehnen": [Color(0.075, 0.058, 0.05), 0.30], "schmal": 0.95},
	"held": {"dazu": ["Male_Ranger_Acc_Pauldron"], "faerben": {"Pauldron": Color(0.92, 0.64, 0.32)}, "tuch": {"_Arms$": Color(0.115, 0.13, 0.115)}, "umhang": [Color(0.085, 0.155, 0.27), 0.06, 0.95], "rock": [Color(0.20, 0.125, 0.075), 0.04, 0.56], "haar": Color(0.66, 0.47, 0.28), "schmal": 0.89},
	"held_w": {"dazu": ["Female_Ranger_Acc_Pauldrons"], "faerben": {"Pauldron": Color(0.92, 0.64, 0.32)}, "tuch": {"_Arms$": Color(0.23, 0.055, 0.052)}, "umhang": [Color(0.085, 0.155, 0.27), 0.06, 0.95], "rock": [Color(0.20, 0.125, 0.075), 0.04, 0.56], "haar": Color(0.36, 0.27, 0.21), "schmal": 0.95},
	"schatten": {"faerben": {"_Legs$": Color(0.36, 0.34, 0.36)}, "umhang": [Color(0.10, 0.125, 0.185), 0.26, 0.60], "kragen": Color(0.12, 0.15, 0.215), "tuch": {"Hood": Color(0.125, 0.155, 0.225), "_Arms$": Color(0.20, 0.052, 0.05)}, "haar": Color(0.16, 0.13, 0.12), "dazu": ["Hair_Beard"], "schmal": 0.87},
	"schatten_w": {"faerben": {"_Legs$": Color(0.36, 0.34, 0.36)}, "umhang": [Color(0.10, 0.125, 0.185), 0.26, 0.60], "kragen": Color(0.12, 0.15, 0.215), "tuch": {"Hood": Color(0.125, 0.155, 0.225), "_Arms$": Color(0.20, 0.052, 0.05)}, "straehnen": [Color(0.06, 0.05, 0.05), 0.20], "schmal": 0.94},
	"glut": {"rock": [Color(0.33, 0.085, 0.045), 0.08, 1.30], "tuch": {"_Arms$": Color(0.36, 0.095, 0.055)}, "haar": Color(0.13, 0.10, 0.09), "haut": Color(0.80, 0.66, 0.56), "schuerze": [Color(0.17, 0.105, 0.065), 0.98], "schmal": 0.90},
	"glut_w": {"rock": [Color(0.33, 0.085, 0.045), 0.08, 1.30], "tuch": {"_Arms$": Color(0.36, 0.095, 0.055)}, "haar": Color(0.13, 0.10, 0.09), "haut": Color(0.80, 0.66, 0.56), "schuerze": [Color(0.17, 0.105, 0.065), 0.98], "schmal": 0.95},
	"berg": {"faerben": {"Pauldron": Color(0.80, 0.60, 0.42), "_Legs$": Color(0.42, 0.34, 0.28)}, "tuch": {"_Arms$": Color(0.13, 0.10, 0.075)}, "kragen": Color(0.30, 0.14, 0.055), "rock": [Color(0.24, 0.115, 0.05), 0.05, 0.62], "haar": Color(0.36, 0.21, 0.13), "schmal": 0.95},
	"berg_w": {"faerben": {"Pauldron": Color(0.80, 0.60, 0.42), "_Legs$": Color(0.42, 0.34, 0.28)}, "tuch": {"_Arms$": Color(0.13, 0.10, 0.075)}, "kragen": Color(0.30, 0.14, 0.055), "rock": [Color(0.24, 0.115, 0.05), 0.05, 0.62], "haar": Color(0.62, 0.45, 0.28), "schmal": 0.97},
	"moench": {"rock": [Color(0.27, 0.215, 0.145), 0.03, 1.34], "tuch": {"_Arms$": Color(0.29, 0.235, 0.16)}, "kragen": Color(0.42, 0.34, 0.22), "haar": Color(0.30, 0.22, 0.16), "schmal": 0.90},
	"moench_w": {"rock": [Color(0.27, 0.215, 0.145), 0.03, 1.34], "tuch": {"_Arms$": Color(0.29, 0.235, 0.16)}, "kragen": Color(0.42, 0.34, 0.22), "haar": Color(0.30, 0.22, 0.16), "schmal": 0.95},
	"fang": {"tint": Color(0.74, 0.76, 0.68), "faerben": {"Legs": Color(0.40, 0.34, 0.28), "Boots": Color(0.58, 0.47, 0.38), "Bracer": Color(0.36, 0.27, 0.20)}, "umhang": [Color(0.12, 0.17, 0.20), 0.18, 0.60], "rock": [Color(0.17, 0.15, 0.12), 0.10, 0.70], "netz": true, "tuch": {"_Arms$": Color(0.22, 0.205, 0.17)}, "haar": Color(0.42, 0.29, 0.19), "schmal": 0.90},
	"fang_w": {"tint": Color(0.74, 0.76, 0.68), "faerben": {"Legs": Color(0.40, 0.34, 0.28), "Boots": Color(0.58, 0.47, 0.38), "Bracer": Color(0.36, 0.27, 0.20)}, "umhang": [Color(0.12, 0.17, 0.20), 0.18, 0.60], "rock": [Color(0.17, 0.15, 0.12), 0.10, 0.70], "netz": true, "tuch": {"_Arms$": Color(0.22, 0.205, 0.17)}, "haar": Color(0.42, 0.29, 0.19), "schmal": 0.95},
	"gelehrt": {"umhang": [Color(0.07, 0.13, 0.27), 0.04, 1.05], "rock": [Color(0.12, 0.135, 0.20), 0.04, 1.10], "kragen": Color(0.10, 0.18, 0.34), "tuch": {"_Arms$": Color(0.14, 0.155, 0.22)}, "haar": Color(0.24, 0.17, 0.12), "schmal": 0.89},
	"gelehrt_w": {"umhang": [Color(0.07, 0.13, 0.27), 0.04, 1.05], "rock": [Color(0.12, 0.135, 0.20), 0.04, 1.10], "kragen": Color(0.10, 0.18, 0.34), "tuch": {"_Arms$": Color(0.14, 0.155, 0.22)}, "haar": Color(0.24, 0.17, 0.12), "schmal": 0.95},
	"karsk_klinge": {"skin": "T_Ranger_3_BaseColor", "tint": Color(0.80, 0.62, 0.55), "faerben": {"_Legs$": Color(0.34, 0.30, 0.30), "Boots": Color(0.50, 0.42, 0.38)}, "tuch": {"_Arms$": Color(0.075, 0.07, 0.075)}, "kragen": Color(0.34, 0.045, 0.04), "rock": [Color(0.13, 0.05, 0.045), 0.22, 0.60], "haar": Color(0.15, 0.12, 0.11), "schmal": 0.92},
	"karsk_speer": {"skin": "T_Ranger_3_BaseColor", "tint": Color(0.74, 0.60, 0.54), "faerben": {"_Legs$": Color(0.34, 0.30, 0.30), "Boots": Color(0.50, 0.42, 0.38)}, "tuch": {"Hood": Color(0.29, 0.045, 0.04), "_Arms$": Color(0.16, 0.125, 0.095)}, "rock": [Color(0.10, 0.075, 0.06), 0.22, 0.70], "schmal": 0.90},
	"bente": {"umhang": [Color(0.10, 0.03, 0.03), 0.08, 0.85], "tuch": {"_Arms$": Color(0.075, 0.07, 0.075)}, "faerben": {"Pauldron": Color(1.5, 0.52, 0.42)}, "haar": Color(0.15, 0.12, 0.11), "schmal": 0.95},
	"ertrunkener": {"dazu": ["Hair_Long"], "kragen": Color(0.06, 0.115, 0.075), "rock": [Color(0.075, 0.12, 0.085), 0.55, 0.80], "netz": true, "tuch": {"Body": Color(0.115, 0.145, 0.13), "_Arms$": Color(0.13, 0.155, 0.135)}, "haar": Color(0.14, 0.22, 0.17), "schmal": 0.90},
	"salzling": {"tint": Color(0.92, 0.96, 0.96), "saturation": 0.14},
}
static func _passt(teil: String, q: String) -> bool: return teil.ends_with(q.trim_suffix("$")) if q.ends_with("$") else q in teil
static func library() -> AnimationLibrary:
	if _lib: return _lib
	_lib = AnimationLibrary.new()
	for f: String in ["UAL1_Standard", "UAL2_Standard"]:
		var s: Node = (load(DIR + "anim/%s.glb" % f) as PackedScene).instantiate()
		var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
		for n in ap.get_animation_list():
			if _lib.has_animation(n): continue
			var a: Animation = ap.get_animation(n).duplicate(true)
			for t in range(a.get_track_count() - 1, -1, -1):   # Laengen der Knochen gehoeren der Figur: nur Drehungen und die Huefte uebernehmen
				if a.track_get_type(t) == Animation.TYPE_SCALE_3D or (a.track_get_type(t) == Animation.TYPE_POSITION_3D and not str(a.track_get_path(t)).ends_with("pelvis")): a.remove_track(t); continue
				a.track_set_path(t, NodePath("Skeleton3D:" + str(a.track_get_path(t).get_concatenated_subnames())))
			# "_Loop" entfernt der Import selbst und setzt dabei die Schleife.
			if n == "Sword_Idle": a.loop_mode = Animation.LOOP_LINEAR
			_lib.add_animation(n, a)
		s.free()
	return _lib

## teile: angelegte Ausruestung, siehe Tracht
static func build(look: String, teile := {}) -> Node3D:
	var d: Dictionary = Tracht.aussehen(look, teile)
	if Materials.kulisse and NEU.has(look):
		var neu: Dictionary = NEU[look].duplicate(true); d = d.duplicate(true); if not neu.has("faerben"): neu["faerben"] = {}
		neu.faerben.merge(d.get("faerben", {}), true); if teile.has("ruestung"): neu.erase("tint")   # angelegte Ruestung und Stiefel behalten ihre Farbe
		d.merge(neu, true); for p: String in neu.get("dazu", []): if not p in d.parts: d.parts.append(p)
	if teile.has("_haar") or teile.has("_stoff"): d = d.duplicate(true); Gestalt.faerbe(d, teile)
	var root := Node3D.new()
	root.name = "Figur"
	var drowned: bool = d.get("drowned", false)
	var opts := {"character": true, "tint": d.tint, "rim": 0.42 if not drowned else 0.8, "wetness": 0.25 if not drowned else 0.8, "salt": 0.0 if not drowned else 0.4, "glow": 0.0 if not drowned else d.get("glow", 2.2), "saturation": d.get("saturation", 0.82)}
	var base: Node = (load(DIR + d.get("scene", "chars/%s.gltf" % d.get("body", ""))) as PackedScene).instantiate()
	var skel: Skeleton3D = base.find_children("*", "Skeleton3D", true, false)[0]
	skel.get_parent().remove_child(skel); skel.owner = null
	base.free()
	skel.name = "Skeleton3D"; skel.transform = Transform3D.IDENTITY
	if d.has("schmal"): for e: String in ["upperarm_l", "upperarm_r"]: var b := skel.find_bone(e); var r := skel.get_bone_rest(b); r.origin *= float(d.schmal); skel.set_bone_rest(b, r); skel.reset_bone_pose(b)
	skel.motion_scale = skel.get_bone_global_rest(skel.find_bone("pelvis")).origin.y / 0.9491   # Bewegungen sind fuer die Huefthoehe des Helden gemacht, kurze Beine schwebten sonst
	root.add_child(skel); var netze: Array[MeshInstance3D] = []; var kopf := AABB()
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		var o := opts.duplicate()
		if d.has("scene"): o.skin = d.skin
		else: o.tint = Color(0.62, 0.78, 0.76) if drowned else d.get("haut", Color.WHITE)
		if "brow" in mi.name.to_lower(): o.tint = Color(0.20, 0.30, 0.29) if drowned else Color(0.30, 0.24, 0.20)
		if d.get("head_only", false) and "superhero" in mi.name.to_lower(): mi.mesh = _head_only(mi.mesh, mi.skin, skel, d.get("hands", false) or "Male_Peasant_Arms" in d.get("parts", []), d.get("parts", []).any(func(p: String) -> bool: return "Hood" in p)); netze.append(mi); kopf = _schaedel(mi.mesh)
		_dress(mi, o)
	for p: String in d.get("parts", []):
		var s: Node = (load(DIR + "chars/%s.gltf" % p) as PackedScene).instantiate()
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			mi.get_parent().remove_child(mi); mi.owner = null
			skel.add_child(mi); mi.transform = Transform3D.IDENTITY; mi.skeleton = NodePath("..")
			netze.append(mi); if d.has("hut") and p.begins_with("Hair") and not "Beard" in p: mi.mesh = Tracht.gestutzt(mi.mesh, kopf.end.y - 0.075)
			var o := opts.duplicate(); for q: String in d.get("faerben", {}): if _passt(p, q): o.tint = d.faerben[q]
			if p.begins_with("Hair"): o.tint = d.get("haar", Color(0.5, 0.42, 0.36) if not drowned else Color(0.3, 0.42, 0.4))
			else: o.skin = d.skin if ("Peasant" in p) == ("Peasant" in d.skin) else ("T_Ranger_2_BaseColor" if "Ranger" in p else "T_Peasant_2_BaseColor")
			_dress(mi, o)
			if Materials.kulisse: for q: String in d.get("tuch", {}): if _passt(p, q):
				var st := Gewand.stoff(d.tuch[q]); var alt := mi.get_surface_override_material(0) as ShaderMaterial; for w: String in ["normal_tex", "orm_tex", "ao_strength"]: st.set_shader_parameter(w, alt.get_shader_parameter(w))
				st.set_shader_parameter("vertex_tint", 0.0); mi.material_override = st
		s.free()
	if Materials.kulisse:
		for mi in netze: if mi.skin and mi.mesh.get_surface_count() > 0: mi.mesh = Gewand.schlank(mi.mesh, mi.skin, skel)
		var st := Gewand.Stand.new(); st.name = "Stand"; skel.add_child(st)
		if d.has("kragen"): Gewand.kragen(skel, d.kragen)
		if d.has("umhang"): Gewand.umhang(skel, d.umhang[0], d.umhang[1], d.umhang[2])
		if d.has("rock"): Gewand.rock(skel, d.rock[0], d.rock[1], d.rock[2])
		if d.has("schuerze"): Gewand.schuerze(skel, d.schuerze[0], d.schuerze[1])
		if d.has("straehnen") and (d.parts as Array).any(func(x: String) -> bool: return "Hood" in x or "Beard" in x): Gewand.straehnen(skel, d.straehnen[0], d.straehnen[1])
		if d.get("netz", false): Gewand.schaerpe(skel, Gewand.stoff(Color(0.34, 0.27, 0.17), "netz")); Gewand.schaerpe(skel, Gewand.stoff(Color(0.12, 0.085, 0.055), "netz"), 0.10, 0.006)
	for q: Array in d.get("schalen", []):
		for mi in netze:
			if mi.mesh.get_surface_count() == 0 or mi.skin == null: continue
			var h := Tracht.schale(mi.mesh, mi.skin, skel, q[4], q[5]); if h.get_surface_count() == 0: continue
			var n := MeshInstance3D.new(); n.mesh = h; n.skin = mi.skin; n.material_override = Schmiede.stoff(q[1], q[2], q[3], q[0]); skel.add_child(n); n.skeleton = NodePath("..")
	if d.has("hut"):
		var at := BoneAttachment3D.new(); at.name = "Hut"; skel.add_child(at); at.bone_name = "Head"; var hu := Schmiede.hut(d.hut[0], d.hut[1], kopf.size.x * 0.5, kopf.size.z * 0.5, d.hut[2] if d.hut[2] != null else Color(0, 0, 0, 0)); at.add_child(hu)
		hu.transform = skel.get_bone_global_rest(skel.find_bone("Head")).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(kopf.get_center().x, kopf.end.y, kopf.get_center().z))
	if d.has("right"): _hold(skel, "hand_r", d.right, d.get("stabart", ""))
	if d.has("left"): _hold(skel, "hand_l", d.left, d.get("stabart", ""))
	if d.get("zweihand", false):
		var b := Beidhand.new(); b.name = "Beidhand"; b.griff = _grip(skel, "_r", ""); b.links = _grip(skel, "_l", ""); b.ort = {"grossklinge": -0.17, "grossaxt": -0.30, "stab": -0.34, "harpune": -0.36}[d.right[0]]; b.ruhe = d.right[0] in ["grossklinge", "grossaxt"]; skel.add_child(b)
	if d.has("zier"): Getier.schmuecke(skel, d.zier)
	root.scale = Vector3.ONE * d.get("scale", 1.0) * (d.wuchs if d.has("wuchs") else Vector3.ONE)
	if d.has("schein"): var li := OmniLight3D.new(); li.light_color = d.schein; li.light_energy = 1.3; li.omni_range = 4.0; li.position.y = 1.2; root.add_child(li)
	if Materials.kulisse:
		var dm := ShaderMaterial.new(); dm.shader = load("res://art/shaders/durchblick.gdshader"); for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false): mi.material_overlay = dm
		var fl := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(1.15, 1.0); fl.mesh = pl; var fm := ShaderMaterial.new(); fm.shader = load("res://art/shaders/fleck.gdshader"); fl.material_override = fm; fl.position.y = 0.09; fl.name = "Fleck"; root.add_child(fl)
	var ap := AnimationPlayer.new()
	ap.name = "Anim"; root.add_child(ap); ap.root_node = NodePath("..")
	ap.add_animation_library("", library()); ap.add_animation_library("z", Zuege.bibliothek())
	return root

## Waffe, die eine fertige Figur fuehrt: klinge, dolch, stab, speer oder leer
static func waffe(fig: Node3D) -> String:
	var w := fig.get_node_or_null("Skeleton3D/Halt_hand_r"); if w == null: return "leer"
	return w.get_meta("fuehrt", "klinge")
## Waffen wegstecken oder ziehen. Klingen an die Huefte, schwere auf den Ruecken, Staebe bleiben in der Hand
static func ziehen(fig: Node3D, an: bool) -> void:
	var sk: Skeleton3D = fig.get_node("Skeleton3D")
	for e: String in ["_r", "_l"]:
		var h := sk.get_node_or_null("Halt_hand" + e); if h == null or not h.get_meta("fuehrt", "") in ["klinge", "dolch"]: continue
		var s: Node = sk.get_node_or_null("Scheide" + e); var schwer: bool = h.get_meta("schwer", false)
		if s == null:
			if an: continue
			s = BoneAttachment3D.new(); s.name = "Scheide" + e; sk.add_child(s); s.bone_name = "spine_03" if schwer else "pelvis"
		var w: Node3D = (s if an else h).get_node_or_null("Waffe"); if w == null: continue
		w.reparent(h if an else s, false); var ort := h.get_meta("griff") as Transform3D
		if not an:
			var li := 1.0 if e == "_r" and h.get_meta("fuehrt") == "klinge" or e == "_l" else -1.0; var o := Vector3(-0.17, 1.52, -0.20) if schwer else Vector3(0.185 * li, 1.00, 0.055); var y := (Vector3(0.42, -0.90, 0.0) if schwer else (Vector3(0.16 * li, -0.72, -0.62) if h.get_meta("fuehrt") == "klinge" else Vector3(0.10 * li, -0.95, -0.22))).normalized()
			var x := (Vector3.RIGHT if schwer else Vector3.FORWARD); x = (x - y * x.dot(y)).normalized(); ort = sk.get_bone_global_rest(sk.find_bone(s.bone_name)).affine_inverse() * Transform3D(Basis(x, y, x.cross(y)), o)
		w.transform = ort

## Oberer Teil des Kopfes in Ruhehaltung: Breite und Laenge fuer Huete
static func _schaedel(mesh: Mesh) -> AABB:
	var o := mesh.get_aabb().end.y; var b := AABB(); var da := false
	for s in mesh.get_surface_count(): for v: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
		if v.y < o - 0.11 or v.y > o + 0.001: continue
		if not da: b = AABB(v, Vector3.ZERO); da = true
		b = b.expand(v)
	return b

static func _dress(mi: MeshInstance3D, o: Dictionary) -> void:
	for i in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(i)
		var n := src.resource_name if src else ""
		var oo := o.duplicate()
		if n == "MI_Eyes" or n.begins_with("MI_Hair"): oo.erase("skin")
		mi.set_surface_override_material(i, Materials.make(n, oo))

const HAND := ["lowerarm_", "hand_", "index_", "middle_", "ring_", "pinky_", "thumb_"]
static var _heads := {}
## Unter der Kleidung liegender Koerper wuerde durchstechen: nur Kopf und Hals behalten.
static func _head_only(mesh: Mesh, skin: Skin, skel: Skeleton3D, hands := false, kapuze := false) -> Mesh:
	var key := [mesh, hands, kapuze]
	if _heads.has(key): return _heads[key]
	var keep := {}
	for i in skin.get_bind_count():
		var bn := skin.get_bind_name(i)
		if bn == &"": bn = skel.get_bone_name(skin.get_bind_bone(i))
		if bn in [&"Head", &"neck_01"] or (hands and HAND.any(func(h: String) -> bool: return str(bn).begins_with(h))): keep[i] = true
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		for c: int in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_TEX_UV2]: arr[c] = null
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var per := bones.size() / verts.size()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var ok := PackedByteArray(); ok.resize(verts.size())
		var oben := INF   # unter einer Kapuze faellt die Schaedeldecke weg
		if kapuze: oben = mesh.get_aabb().end.y - 0.085
		for v in verts.size():
			var w := 0.0
			for k in per: if keep.has(bones[v * per + k]): w += weights[v * per + k]
			ok[v] = 1 if w > 0.45 and verts[v].y < oben else 0
		var ni := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if ok[idx[t]] and ok[idx[t + 1]] and ok[idx[t + 2]]: ni.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if ni.is_empty(): continue
		arr[Mesh.ARRAY_INDEX] = ni
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	_heads[key] = out
	return out

static func _hold(skel: Skeleton3D, bone: String, was: Variant, art := "") -> void:
	var at := BoneAttachment3D.new()
	at.name = "Halt_" + bone
	skel.add_child(at); at.bone_name = bone
	var node: Node3D; var item: String = was if was is String else ""
	if was is Array: node = Tracht.ding(was, art); item = "Shield_Wooden" if was[0] == "schild" else ""
	elif item == "harpoon": node = harpoon()
	elif item == "dolch": node = knife()
	elif item == "hammer": node = hammer()
	elif item == "gabel": node = gabel()
	elif item.ends_with("stab"): node = staff(item)
	else:
		node = (load(DIR + "props/%s.gltf" % item) as PackedScene).instantiate()
		Materials.apply(node, {"character": true, "wetness": 0.5, "rim": 0.4})
	node.name = "Waffe"
	at.add_child(node)
	node.transform = _grip(skel, bone.right(2), item); var n: String = was[0] if was is Array else item.to_lower()
	at.set_meta("griff", node.transform); at.set_meta("schwer", n.begins_with("gross") or n == "hammer"); at.set_meta("fuehrt", "schild" if n.begins_with("schild") or n.begins_with("shield") else ("speer" if n in ["harpune", "harpoon"] else ("dolch" if n == "dolch" else ("stab" if n.ends_with("stab") or n == "gabel" else "klinge"))))

## Handachsen aus der Ruhepose: Fingerrichtung, Daumenseite, Handruecken.
static func _grip(skel: Skeleton3D, side: String, item: String) -> Transform3D:
	var hand := skel.get_bone_global_rest(skel.find_bone("hand" + side)).affine_inverse()
	var at := func(b: String) -> Vector3: return hand * skel.get_bone_global_rest(skel.find_bone(b + side)).origin
	var mid: Vector3 = at.call("middle_01")
	var fingers := mid.normalized()
	var thumb: Vector3 = (at.call("index_01") - at.call("pinky_01")).normalized()
	thumb = (thumb - fingers * thumb.dot(fingers)).normalized()
	var palm := fingers.cross(thumb)
	if palm.dot(at.call("middle_03") - mid) + palm.dot(at.call("thumb_02") - mid * 0.3) < 0.0: palm = -palm
	var center := mid * 0.92 + palm * 0.035
	match item:
		"Axe_Bronze":
			# Stiel laeuft im Modell entlang X, der Kopf sitzt bei -X.
			return Transform3D(Basis(-thumb, -fingers, thumb.cross(fingers)), center + thumb * 0.08)
		"Shield_Wooden":
			var back := -palm
			return Transform3D(Basis(thumb, back.cross(thumb), back), mid * 0.1 + back * 0.05)
	return Transform3D(Basis(fingers, thumb, fingers.cross(thumb)), center)

static func harpoon() -> Node3D:
	var n := Node3D.new()
	var parts := [[0.016, 0.016, 1.5, 0.0, "MI_Trim_Furniture"], [0.0, 0.035, 0.24, 0.87, "MI_Trim_Metal"], [0.04, 0.0, 0.10, 0.70, "MI_Trim_Metal"]]
	for p: Array in parts:
		var c := CylinderMesh.new()
		c.top_radius = p[0]; c.bottom_radius = p[1]; c.height = p[2]; c.radial_segments = 8; c.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = c; mi.position.y = p[3]
		mi.material_override = Materials.make(p[4], {"character": true, "wetness": 0.4, "rim": 0.4})
		n.add_child(mi)
	return n

## Schwerer Zollhammer mit Siegelplatte
static func hammer() -> Node3D:
	var n := Node3D.new(); var o := {"character": true, "wetness": 0.6, "rim": 0.6, "salt": 0.4}
	for p: Array in [[Vector3(0.05, 1.15, 0.05), Vector3(0, 0.28, 0), "MI_Trim_Furniture"], [Vector3(0.24, 0.22, 0.44), Vector3(0, 0.86, 0), "MI_Trim_Metal"], [Vector3(0.28, 0.26, 0.05), Vector3(0, 0.86, 0.23), "MI_Trim_Metal"], [Vector3(0.28, 0.26, 0.05), Vector3(0, 0.86, -0.23), "MI_Trim_Metal"]]:
		var b := BoxMesh.new(); b.size = p[0]; var mi := MeshInstance3D.new(); mi.mesh = b; mi.position = p[1]; mi.material_override = Materials.make(p[2], o); n.add_child(mi)
	return n

## Stimmgabel der Stimmgeberin: Schaft mit zwei Zinken
static func gabel() -> Node3D:
	var n := Node3D.new(); var o := {"character": true, "wetness": 0.7, "rim": 0.9, "salt": 0.2, "tint": Color(0.9, 0.78, 0.5)}
	for p: Array in [[Vector3(0.035, 1.2, 0.035), Vector3(0, 0.1, 0)], [Vector3(0.05, 0.05, 0.26), Vector3(0, 0.72, 0)], [Vector3(0.04, 0.72, 0.045), Vector3(0, 1.08, 0.11)], [Vector3(0.04, 0.72, 0.045), Vector3(0, 1.08, -0.11)]]:
		var b := BoxMesh.new(); b.size = p[0]; var mi := MeshInstance3D.new(); mi.mesh = b; mi.position = p[1]; mi.material_override = Materials.make("MI_Trim_Metal", o); n.add_child(mi)
	var k := Fx.orb(Color(0.42, 0.95, 0.88), 0.05); k.position.y = 1.05; k.scale = Vector3(0.6, 3.0, 0.6); n.add_child(k); return n

static func knife() -> Node3D:
	var n := Node3D.new()
	for p: Array in [[Vector3(0.026, 0.13, 0.026), 0.0, "MI_Trim_Furniture"], [Vector3(0.10, 0.02, 0.03), 0.07, "MI_Trim_Metal"]]:
		var b := BoxMesh.new(); b.size = p[0]; var mi := MeshInstance3D.new(); mi.mesh = b; mi.position.y = p[1]; mi.material_override = Materials.make(p[2], {"character": true, "wetness": 0.5, "rim": 0.4}); n.add_child(mi)
	var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.032; c.height = 0.42; c.radial_segments = 4; c.rings = 1
	var k := MeshInstance3D.new(); k.mesh = c; k.position.y = 0.29; k.scale = Vector3(1.0, 1.0, 0.3); k.material_override = Materials.make("MI_Trim_Metal", {"character": true, "wetness": 0.6, "rim": 0.7}); n.add_child(k)
	return n

## Staebe der Zauberkundigen: gleicher Schaft, eigene Spitze mit eigenem Leuchten.
static func staff(art: String) -> Node3D:
	var n := Node3D.new(); var o := {"character": true, "wetness": 0.4, "rim": 0.4}
	var teil := func(r0: float, r1: float, h: float, y: float, m: String) -> void:
		var c := CylinderMesh.new(); c.top_radius = r0; c.bottom_radius = r1; c.height = h; c.radial_segments = 8; c.rings = 1
		var mi := MeshInstance3D.new(); mi.mesh = c; mi.position.y = y; mi.material_override = Materials.make(m, o); n.add_child(mi)
	teil.call(0.018, 0.022, 1.45, 0.0, "MI_Trim_Furniture"); teil.call(0.05, 0.022, 0.09, 0.76, "MI_Trim_Metal")
	var f: Color = {"glutstab": Color(1.0, 0.48, 0.18), "kerzenstab": Color(1.0, 0.82, 0.5), "salzstab": Color(0.45, 0.72, 1.0)}[art]
	if art == "kerzenstab": teil.call(0.03, 0.034, 0.14, 0.87, "MI_Plaster")
	var k := Fx.orb(f, 0.035 if art == "kerzenstab" else 0.055); k.position.y = 0.98 if art == "kerzenstab" else 0.88; n.add_child(k)
	if art == "salzstab": k.scale = Vector3(0.7, 1.9, 0.7)
	return n
