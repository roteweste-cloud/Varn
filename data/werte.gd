class_name Werte
## Die fuenf Werte: was jeder Punkt bringt und was bei 1, ab 5 und ab 8 geschieht. Text und Regel stehen nebeneinander.
## je = Boni je Punkt ueber 1. stufen = Schwelle -> [Name, Text, Regel, Boni]. Regeln wertet der Actor aus, Boni gehen in die Summe der Figur.
const MIN := 1
const START_MAX := 5
const START_SUMME := 12
const D := {
	"kraft": {"name": "Kraft", "kurz": "Wie hart alles trifft, was du tust.", "je": {"schaden": 3.0, "haltungsschaden": 3.0}, "je_text": "Schaden mit allem, auch mit Zaubern, Gift und Fallen: +3 %. Haltungsschaden: +3 %.", "stufen": {
		1: ["Schwach", "Schwere Treffer werfen dich zurück und unterbrechen, was du gerade tust.", "schwach", {}],
		5: ["Wuchtig", "Deine schweren Treffer werfen Gegner um. Jeden höchstens alle 6 s, besonders starke nie.", "wuchtig", {}],
		8: ["Unaufhaltsam", "Nichts unterbricht deine Angriffe und Zauber.", "unaufhaltsam", {}]}},
	"gewandt": {"name": "Gewandtheit", "kurz": "Wie schnell und genau du bist.", "je": {"krit": 1.0, "angriff_tempo": 1.5}, "je_text": "Kritische Treffer: +1 %. Tempo von Angriffen und Zaubern: +1,5 %.", "stufen": {
		1: ["Schwerfällig", "Ausweichrollen laden 40 % langsamer nach.", "schwerfaellig", {}],
		5: ["Flink", "Der erste Treffer nach einer Ausweichrolle ist immer kritisch.", "flink", {}],
		8: ["Nicht zu fassen", "Eine Ausweichrolle mehr.", "", {"rollen": 1.0}]}},
	"geist": {"name": "Geist", "kurz": "Wie weit und wie lange deine Fähigkeiten wirken.", "je": {"heilung": 4.0, "schilde": 2.0, "flaeche": 3.0, "dauer": 3.0}, "je_text": "Heilung und Schilde: +4 %. Wirkungsbereich und Dauer: +3 %.", "stufen": {
		1: ["Zerstreut", "Stärkungen auf dir halten ein Drittel kürzer.", "zerstreut", {}],
		5: ["Nachhall", "Jede fünfte Fähigkeit wirkt mit halber Stärke ein zweites Mal.", "nachhall", {}],
		8: ["Klar", "Nach der ultimativen Fähigkeit bleibt ein Drittel ihrer Ladung.", "klar", {}]}},
	"zaeh": {"name": "Zähigkeit", "kurz": "Wie viel du wegsteckst.", "je": {"leben_p": 4.0, "haltung_p": 3.0}, "je_text": "Leben: +4 %. Eigene Haltung: +3 %.", "stufen": {
		1: ["Dünnhäutig", "Gift, Brand, Blutung und Kälte halten auf dir doppelt so lange.", "duennhaeutig", {}],
		5: ["Standfest", "Unter 30 % Leben erleidest du 20 % weniger Schaden.", "standfest", {}],
		8: ["Nicht totzukriegen", "Einmal je Kampf überlebst du einen tödlichen Treffer.", "totgesagt", {}]}},
	"gespuer": {"name": "Gespür", "kurz": "Wie früh du merkst, was gleich geschieht.", "je": {"abkling": 2.0, "gewinn": 3.0}, "je_text": "Fähigkeiten laden 2 % schneller. Du gewinnst 3 % mehr Atem.", "stufen": {
		1: ["Ahnungslos", "Treffer in den Rücken schaden dir 25 % mehr.", "ahnungslos", {}],
		5: ["Witterung", "+15 % Schaden gegen Gegner, auf denen ein Zustand liegt. Deine Karte zeigt, was andere übersehen.", "witterung", {}],
		8: ["Vorahnung", "Alle 12 s geht ein Treffer von selbst daneben.", "vorahnung", {}]}},
}
const SCHWELLEN := [1, 5, 8]

## Alle Boni aus den Werten, ohne Regeln
static func boni(a: Dictionary) -> Dictionary:
	var o := {}
	for k: String in D:
		var v := int(a.get(k, 1)); for m: String in D[k].je: o[m] = o.get(m, 0.0) + float(D[k].je[m]) * maxi(v - 1, 0)
		for s: int in SCHWELLEN: if gilt(s, v): for m: String in D[k].stufen[s][3]: o[m] = o.get(m, 0.0) + float(D[k].stufen[s][3][m])
	return o
static func regeln(a: Dictionary) -> Array:
	var o := []
	for k: String in D: for s: int in SCHWELLEN: if gilt(s, int(a.get(k, 1))) and D[k].stufen[s][2] != "": o.append(D[k].stufen[s][2])
	return o
## Schwelle 1 ist die Schwaeche und gilt nur ganz unten, die anderen ab ihrem Wert
static func gilt(schwelle: int, v: int) -> bool: return v <= 1 if schwelle == 1 else v >= schwelle
static func name(k: String) -> String: return D[k].name
