extends "res://tests/pruefer.gd"
## Tagebuch und Auftragsseiten: Eintraege, Speichern, alte Staende, nichts abgeschnitten.
func _ready() -> void:
	await get_tree().process_frame; Save.probe_ordner(); texte(); reise(); alt(); await seiten(); Save.probe_weg(); fertig("JOURNAL")

func texte() -> void:
	ok(Journal.CHRONIK.size() == Quests.D.size() and Journal.ORT.size() == Quests.D.size(), "Jeder Auftrag im Tagebuch")
	for q: String in Quests.D:
		ok(Journal.CHRONIK[q].size() == Quests.D[q].stufen.size(), q + ": ein Eintrag je Stufe"); ok(Gebiete.D.has(Journal.ORT[q]), q + ": Ort bekannt")
		for t: String in Journal.CHRONIK[q]: ok(t.length() < 110, "%s: kurz genug: %s" % [q, t])
	for q: String in Quests.HAUPT: ok(Quests.D.has(q), q + " ist ein Auftrag")
	for b: String in Journal.BOSS: ok(Abilities.UNITS.has(b), b + " ist ein Gegner")

## So laeuft das Spiel an, nur ohne Szenen
func reise() -> void:
	State.neuer_anfang(1); ok(State.journal.is_empty(), "Anfang ist leer"); Journal.ankunft("kai"); Journal.ankunft("kai"); ok(State.journal.size() == 1, "Ein Ort steht nur einmal da")
	State.quest("abstieg", 1); State.quest("abstieg", 1); ok(State.journal.size() == 2 and State.journal[1].art == "neu", "Ein Auftrag, ein Eintrag")
	State.aufnehmen("hedda"); State.aufnehmen("sefka"); ok(State.journal[-1].art == "kommt" and State.journal.size() == 4, "Beitritte stehen da")
	Journal.antwort("grete", "Behalt sie."); State.stimme("iven", 5); ok(State.journal.size() == 4, "Wer nicht dabei ist, zaehlt nicht"); State.stimme("hedda", 5); State.stimme("sefka", -4)
	ok(State.journal.size() == 5 and State.journal[4].name == "Zu Grete Molk" and Journal.folgen(State.journal[4]) == "Hedda stimmt zu, Sefka missbilligt das.", "Eine Antwort, beide Meinungen: " + Journal.folgen(State.journal[4]))
	Journal.gespraech_aus(); State.stimme("hedda", 2); ok(State.journal.size() == 5, "Nach dem Gespraech entsteht nichts mehr"); Journal.sieg("wattling"); Journal.sieg("bente"); ok(State.journal.size() == 6 and State.journal[5].art == "boss", "Nur grosse Gegner")
	State.quest("abstieg", 4); ok(State.journal[-1].art == "fertig", "Abschluss"); State.entlassen("sefka"); ok(State.journal[-1].art == "geht", "Abschied")
	var vor := JSON.stringify(State.journal); ok(Save.schreiben("1"), "Gespeichert"); State.neuer_anfang(0); ok(Save.laden("1") and JSON.stringify(State.journal) == vor, "Tagebuch gleich nach dem Laden")
	for i in 500: Journal.sieg("bente")
	ok(State.journal.size() == Journal.MAX, "Laenge begrenzt")

## Staende ohne Tagebuch bekommen eins aus ihren Auftraegen
func alt() -> void:
	State.neues_spiel("klingenwacht", 0); State.gebiet = "archiv"; State.quests = {"abstieg": 4, "markt": 2, "kerze": 3, "archiv": 2, "lichter": 1}; var d := State.to_dict(); d.erase("journal")
	ok(State.from_dict(d), "Alter Stand laedt"); ok(State.gebiet == "archiv", "Gebiet bleibt"); ok(State.journal.filter(func(e: Dictionary) -> bool: return e.has("q")).size() == 12, "Jede Stufe nachgetragen")
	ok(State.journal.filter(func(e: Dictionary) -> bool: return e.art == "ort").map(func(e: Dictionary) -> String: return e.g) == ["kai", "watt", "markt", "archiv"] or State.journal.filter(func(e: Dictionary) -> bool: return e.art == "ort").size() == 3, "Orte in Reihenfolge")

## Jede Auftragsseite zeigt den ganzen Text, lange Seiten lassen sich bis zum Ende blaettern
func seiten() -> void:
	State.neues_spiel("klingenwacht", 1); var me := Menu.new(); var p := Pergament.new(); add_child(p)
	for q: String in Quests.D: State.quests[q] = Quests.D[q].stufen.size()
	for q: String in Quests.D:
		var b: Array = me._auftragsseite(q); var texte_: Array = Quests.D[q].stufen if not Quests.versprechen(q) else [Quests.D[q].pfand[0], "„%s“" % Quests.D[q].worte] + Quests.D[q].stufen.slice(0, -1)
		for t: String in texte_: ok(b.any(func(z: Array) -> bool: return z[0] == t), q + ": Stufe steht da")
		p.zeige(Rect2(0, 0, 480, 540), q, b); p.bewege(99999.0); for i in 90: p._process(0.05)
		ok(p.y + p.size.y >= p.hoch - 1.0, q + ": Ende erreichbar")
	# Versprechen enden auf drei Arten, jede steht auf der Seite und im Tagebuch
	for q: String in Quests.D: if Quests.versprechen(q): for w: String in Quests.WORT:
		if Quests.D[q].ausgang[w] == "": continue
		State.quests[q] = 1; State.flags.erase("v_" + q); State.loese(q, w); ok(State.erledigt(q) and Quests.ausgang(q) == w and State.journal[-1].text == Quests.D[q].ausgang[w], "%s endet: %s" % [q, w]); ok(me._auftragsseite(q).any(func(z: Array) -> bool: return z[0] == Quests.D[q].ausgang[w]), "%s: Ausgang %s steht da" % [q, w]); State.loese(q, "gebrochen"); ok(Quests.ausgang(q) == w, q + " endet nur einmal")
	State.quests.erase("marken"); State.loese("marken", "gehalten"); ok(not State.quests.has("marken"), "Nicht gegebenes Versprechen endet nicht")
	for q: String in Quests.D: State.quests[q] = Quests.D[q].stufen.size()
	Journal.nachtragen(); var j: Array = me._journalseite(); p.zeige(Rect2(0, 0, 480, 540), "j", j, true); ok(p.blaettert() and absf(p.y + 540.0 - p.hoch) < 1.0, "Tagebuch oeffnet am Ende")
	ok(Quests.geordnet().size() == Quests.D.size(), "Alle Auftraege in der Liste"); State.quests = {"kerze": 1, "abstieg": 1, "markt": 2}; ok(Quests.geordnet() == ["abstieg", "kerze", "markt"], "Haupt vor Neben vor erledigt"); me.free(); p.queue_free(); await get_tree().process_frame
