class_name Journal
## Tagebuch der Reise: kurze Eintraege nach Gebiet, geschrieben von State, Gespraechen und Gebieten. Liegt als State.journal im Spielstand.
## Eintrag: {art, g = Gebiet, text, q = Auftrag, name, folgen = [[Figur, stimmt zu]]}
const CHRONIK := {
	"abstieg": ["Heute Nacht weicht das Meer. Wer hinab will, braucht eine Lizenz vom Amt.", "Die Lizenz ist unterschrieben. Allein lässt die Wache niemanden hinunter.", "Der Trupp steht. Bleibt nur noch die Treppe.", "Unten im Watt. Das Stadttor von Tiefvarn liegt im Osten.", "Durch das Tor. Tiefvarn gibt es wirklich."],
	"markt": ["Das Archiv liegt hinter dem Zollhof, und das Zolltor ist zu.", "Der Zöllner hat aufgehört zu zählen. Der Weg zum Archiv ist frei."],
	"kerze": ["Neles Vater ist noch im Watt, und die Kailaterne ist aus. Es fehlt Öl.", "Die Kailaterne brennt wieder.", "Nele weiß Bescheid. Sie schaut jetzt wieder hinaus."],
	"sechs": ["Mutter Harm zahlt noch immer für ihren toten Sohn. In Pells Kassenbuch müsste mehr stehen.", "Das Amt kassiert für Tote, auch für vier aus Heddas altem Trupp.", "Über die Lizenzen der Toten ist gesprochen worden."],
	"vater": ["Jonte ist irgendwo bei den Wracks südlich des Wegs.", "Jonte ist gefunden."],
	"lichter": ["Iven will die drei Totenlaternen am Markt anzünden. Nur Gewohnheit, sagt er.", "Alle drei Laternen brennen.", "Iven hat etwas gesagt, das wie ein Gebet klang."],
	"marke": ["Der Schlickfresser hat Gretes Lizenzmarke verschluckt. Ohne sie kommt Grete nicht mehr hinauf.", "Die Marke lag im Schlick.", "Die Sache mit Gretes Lizenz ist entschieden."],
	"zollkiste": ["Eine versiegelte Kiste vom alten Zoll. Hedda will sie öffnen, Dorrin nicht.", "Über die Kiste ist entschieden."],
	"archiv": ["Irgendwo hier liegt das Taufbuch mit meinem Namen. Ein Rad im Lesesaal stellt das Wasser.", "Der Schlüssel zum Magazin ist da. Es liegt auf dem Beckengrund.", "Mit der Kurbel geht das Rad bis auf Flut. Dann tragen die Flöße bis zur Kapelle.", "Mein Name steht im Taufbuch. Das Kind der Glöcknerin, versprochen an die Glocke.", "Das Archiv liegt hinter uns."],
	"register": ["Das Archiv führt Buch über alle, die unten geblieben sind. Auch über Heddas Leute.", "Die Namen sind gelesen worden, laut und zweimal."],
	"mutter": ["Sefkas Mutter ist nicht ertrunken. Sie ist „hinterlegt an der Glocke“.", "Maren hat mich vor dreiunddreißig Jahren hinaufgetragen und mit sich selbst bezahlt.", "Maren ist frei."],
	"glocke": ["Aldis hat die siebte Glocke angehalten, um ihr Kind zu verstecken. Jetzt läutet sie wieder.", "Von Aldis ist wenig übrig außer der Stimme.", "Die Stimmgeberin schweigt. Der sechste Schlag steht bevor.", "Es ist entschieden. Das Meer kommt zurück.", "Oben am Kai wird es hell."],
}
const BOSS := {"schlickfresser": "Der Schlickfresser frisst nichts mehr.", "bente": "Bente Karsk ist geschlagen.", "aktenfresser": "Der Aktenfresser liegt zwischen seinen Akten.", "zoellner": "Der Zöllner von Tiefvarn ist gefallen.", "stimme": "Die Stimmgeberin ist verstummt."}
const MAX := 400
static var _antwort := {}    # zuletzt gegebene Antwort, bis jemand darauf reagiert

static func _dazu(art: String, text: String, mehr := {}) -> Dictionary:
	var e := {"art": art, "g": State.gebiet, "text": text}; e.merge(mehr); State.journal.append(e)
	if State.journal.size() > MAX: State.journal.pop_front()
	return e
static func auftrag(id: String, stufe: int) -> void: _dazu("fertig" if stufe >= Quests.D[id].stufen.size() else ("neu" if stufe == 1 else "auftrag"), CHRONIK[id][stufe - 1], {"q": id, "name": Quests.D[id].name})
static func ankunft(g: String) -> void:
	if State.journal.any(func(e: Dictionary) -> bool: return e.art == "ort" and e.g == g): return
	_dazu("ort", Gebiete.D[g].unter)
static func gefaehrte(u: String, kommt: bool) -> void:
	if u == "held" or not State.helden.has("held") or State.journal.is_empty(): return   # fertige Trupps fuer Tests schreiben kein Tagebuch
	_dazu("kommt" if kommt else "geht", "%s geht mit." % State.helden[u].name if kommt else "%s ist nicht mehr dabei." % State.helden[u].name, {"name": State.helden[u].name})
static func sieg(u: String) -> void: if BOSS.has(u): _dazu("boss", BOSS[u])
## Eine Antwort wird erst zum Eintrag, wenn ein Gefaehrte darauf reagiert
static func antwort(wer: String, text: String) -> void: _antwort = {"wer": wer, "text": text}
static func gespraech_aus() -> void: _antwort = {}
static func reaktion(u: String, n: int) -> void:
	if _antwort.is_empty() or n == 0 or not u in State.gruppe: return
	if not _antwort.has("e"):
		var an: String = Dialog.SPRECHER.get(_antwort.wer, ""); _antwort.e = _dazu("wahl", "„%s“" % _antwort.text, {"name": "Zu %s" % an if an != "" else "Entscheidung", "folgen": []})
	var f: Array = _antwort.e.folgen
	for q: Array in f: if q[0] == u: q[1] = n > 0; return
	f.append([u, n > 0])
static func folgen(e: Dictionary) -> String:
	var ja := []; var nein := []
	for q: Array in e.get("folgen", []): (ja if q[1] else nein).append(State.helden[q[0]].name if State.helden.has(q[0]) else str(q[0]).capitalize())
	var o := PackedStringArray(); if not ja.is_empty(): o.append("%s %s" % [_und(ja), "stimmt zu" if ja.size() == 1 else "stimmen zu"])
	if not nein.is_empty(): o.append("%s %s das" % [_und(nein), "missbilligt" if nein.size() == 1 else "missbilligen"])
	return ", ".join(o) + "."
static func _und(l: Array) -> String: return str(l[0]) if l.size() == 1 else ", ".join(l.slice(0, -1)) + " und " + str(l[-1])

const ORT := {"abstieg": "kai", "kerze": "kai", "sechs": "kai", "vater": "watt", "markt": "markt", "lichter": "markt", "marke": "markt", "zollkiste": "markt", "archiv": "archiv", "register": "archiv", "mutter": "archiv", "glocke": "turm"}
## Staende aus der Zeit vor dem Tagebuch: aus den Auftraegen nachgetragen, Gebiet fuer Gebiet
static func nachtragen() -> void:
	var war := State.gebiet; State.journal = []
	for g: String in Gebiete.D:
		State.gebiet = g; var ids := ORT.keys().filter(func(q: String) -> bool: return ORT[q] == g and int(State.quests.get(q, 0)) > 0); if ids.is_empty() and g != war: continue
		ankunft(g)
		for q: String in ids: for s in int(State.quests[q]): auftrag(q, s + 1)
		if g == war: break
	State.gebiet = war
