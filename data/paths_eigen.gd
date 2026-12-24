class_name PathsEigen
## Baeume der Gefaehrten: fuenf geliehene Pfade [Klasse, Pfad], ein eigener und sechs eigene Verbindungen. Kein Pfad steht bei zwei Gefaehrten.
## Reihenfolge = Lage im Kreis, der eigene Pfad liegt immer an letzter Stelle. syn[i] verbindet Pfad i mit seinem Nachbarn i + 1.
const D := {
"sefka": {"name": "Sefka", "text": "Fischt seit elf Jahren nach einer einzigen Person. Was sie kann, hat ihr niemand beigebracht.", "geliehen": [["netzfaengerin", "harpune"], ["netzfaengerin", "netz"], ["schattengaenger", "fallen"], ["schattengaenger", "gift"], ["gezeitengelehrter", "ebbe"]],
	"eigen": {"id": "leine", "name": "Marens Leine", "farbe": Color(0.94, 0.72, 0.58), "text": "Ein Ende hielt die Mutter. Das andere hat Sefka noch", "klein": [["s_wurf", 6], ["leben_p", 3], ["gewinn", 5]],
		"skills": [["leine_aus", "Leine aus", "Wirft die alte Leine aus und holt heran, was daran hängen bleibt. Wer hängt, ist gezeichnet.", "linie", "wurf", 1.6, 18, {"reach": 11.0, "breite": 1.4, "push": -8.0, "cd": 8, "tags": ["wurf"], "status": ["mark", 6.0], "farbe": Color(1.0, 0.78, 0.6), "ki": "immer"}],
			["muschelsporn", "Muschelsporn", "Ein Sporn aus scharfer Schale am Ende der Leine. In Gezeichneten bricht er ab und vergiftet sie.", "shot", "wurf", 2.4, 26, {"reach": 13.0, "vel": 28.0, "cost": 35, "combo": "mark", "tags": ["wurf", "gift"], "status": ["gift", 6.0], "ki": "kombo"}],
			["nie_losgelassen", "Nie losgelassen", "Eine Leine um alle. Die Gruppe hält mehr aus und heilt, solange niemand loslässt.", "buff", "boden", 0.0, 0, {"reach": 16.0, "ult": 65, "tags": ["schutz"], "wen": "gruppe", "schild": 18, "buff": {"t": 12.0, "mods": {"schutz": 12, "regen": 1.5, "tempo": 8}}, "farbe": Color(1.0, 0.76, 0.56), "ki": "buff"}]],
		"gross": [["Doppelt geknotet", {"leben_p": 8, "schutz": 3}, {}], ["Gespannte Leine", {}, {"gegen": [["mark", 20]]}], ["Kurzer Ruck", {}, {"bei": [{"bei": "treffer", "tag": "wurf", "wenn": "mark", "icd": 2.0, "kraft": 8}]}],
			["Hornige Hände", {"gewinn": 12, "angriff_tempo": 4}, {}], ["Halt dich fest", {}, {"bei": [{"bei": "getroffen", "icd": 10.0, "schild": 6, "wen": "gruppe"}]}], ["Salzharter Hanf", {"s_wurf": 24, "tempo": -4}, {}]],
		"weit": [["s_gift", 7], ["dauer", 4], ["schutz", 1]],
		"regel": ["Niemand bleibt unten", {"leben_p": 15, "heilung": 30, "krit": -10}, {}]},
	"syn": [["Am Haken", {}, {"bei": [{"bei": "krit", "tag": "wurf", "icd": 3.0, "status": ["netz", 1.5]}], "gegen": [["netz", 15]]}],
		["Krabbenkorb", {}, {"bei": [{"bei": "einsatz", "tag": "falle", "buff": {"t": 5.0, "mods": {"schutz": 12}}}], "gegen": [["netz", 20]]}],
		["Vergifteter Boden", {}, {"bei": [{"bei": "treffer", "tag": "falle", "status": ["gift", 6.0]}], "gegen": [["gift", 10]]}],
		["Brackwasser", {"lebensraub": 1.0}, {"bei": [{"bei": "treffer", "tag": "wasser", "chance": 0.5, "status": ["gift", 5.0]}]}],
		["Das Wasser gibt her", {"s_wasser": 12}, {"bei": [{"bei": "toetung", "icd": 1.0, "heil": 3, "wen": "gruppe"}]}],
		["Mutter und Tochter", {"s_wurf": 12, "krit": 4}, {"gegen": [["mark", 15]]}]]},
}
static var _fertig := {}
## Baum in derselben Form wie bei den Klassen. kacheln = Name der Bilder je Pfad, sie gehoeren der Klasse, von der er geliehen ist
static func baum(k: String) -> Dictionary:
	if not _fertig.has(k):
		var q: Dictionary = D[k]; var p := []; var ka := []
		for g: Array in q.geliehen:
			var alle: Array = SkillTree.quelle(g[0]).pfade; for j in alle.size(): if alle[j].id == g[1]: p.append(alle[j]); ka.append("%s_a%d_" % [g[0], j])
		p.append(q.eigen); ka.append("%s_a%d_" % [k, p.size() - 1]); _fertig[k] = {"name": q.name, "text": q.text, "pfade": p, "syn": q.syn, "kacheln": ka}
	return _fertig[k]
