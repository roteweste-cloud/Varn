class_name Quests
## Haupthandlung und Versprechen. Stufen zaehlen ab 1, die letzte schliesst ab und zahlt den Lohn genau einmal aus. kurz = Zeile im Bild je offener Stufe.
## Ein Versprechen hat dazu: von = wer bittet, pfand = [Name, Bild, Satz], worte = die Bitte, wie sie gesagt wurde, ausgang = wie es endete (GEHALTEN, GEBROCHEN, ANDERS).
## Versprechen werden mit State.loese() beendet, im Gespraech mit "versprechen <id> gehalten|gebrochen|anders".
static var HAUPT: Array = Kampagne.liste(["abstieg", "markt", "archiv", "glocke"], "HAUPT")
const AUSGANG := ["", "gehalten", "gebrochen", "anders"]
const WORT := {"gehalten": "gehalten", "gebrochen": "gebrochen", "anders": "anders eingelöst"}
static func versprechen(q: String) -> bool: return D[q].has("von")
static func ausgang(q: String) -> String: return AUSGANG[int(State.flags.get("v_" + q, 0))]
## Laufende Haupthandlung, laufende Versprechen, dann alles Erledigte
static func geordnet() -> Array:
	var l: Array = D.keys().filter(func(q: String) -> bool: return int(State.quests.get(q, 0)) > 0)
	return l.filter(func(q: String) -> bool: return not State.erledigt(q) and q in HAUPT) + l.filter(func(q: String) -> bool: return not State.erledigt(q) and not q in HAUPT) + l.filter(func(q: String) -> bool: return State.erledigt(q))
static var D: Dictionary = Kampagne.dazu(PROLOG, "QUESTS")
const PROLOG := {
	"abstieg": {"name": "Eine Marke für zwei", "kurz": ["Hol dir eine Marke beim Lizenzamt", "Geh mit Sefka die Ebbtreppe hinunter", "Durchquert das Watt nach Osten"], "stufen": ["Unter dem großen Banner gibt das Amt die Marken für heute Nacht aus. Ohne Marke kommt niemand an Hedda Rauk vorbei.", "Es gab nur noch eine, und sie gilt für zwei. Sefka vom Steg kommt mit. Oder du mit ihr, je nachdem, wen man fragt.", "Hinter dem Schlick steht das Stadttor von Tiefvarn. Marens Marke hat es schon einmal gesehen.", "Ihr seid durch das Tor. Beide."], "lohn": {"xp": 45}},
	"markt": {"name": "Der Zoll", "kurz": ["Findet einen Weg in den Zollhof und am Zöllner vorbei"], "stufen": ["Zum Archiv geht es nur durch den Zollhof, und das Zolltor ist zu. Den Schlüssel hat etwas gefressen, das zwischen den Ständen umgeht. Am Wasser gibt es noch einen vernagelten Steg.", "Der Zöllner hat aufgehört zu zählen."], "lohn": {"xp": 60}},
	"archiv": {"name": "Was aufgeschrieben steht", "kurz": ["Finde einen Weg zum Kartenzimmer", "Öffne das Magazin auf dem Beckengrund", "Erreich die Taufkapelle über das hohe Wasser", "Steig hinter der Kapelle zum Glockenturm"], "stufen": ["Irgendwo hier liegt das Buch, in dem dein Name steht. Die Räume sind unter Wasser, aber ein Rad im Lesesaal stellt den Pegel. Das Findbuch auf dem Tisch kennt die Wege.", "Der Schlüssel zum Magazin ist gefunden. Das Magazin liegt auf dem Grund des Beckens und ist nur bei Ebbe zu erreichen.", "Mit der Kurbel lässt sich das Rad bis auf Flut drehen. Dann tragen die Flöße bis zur Kapelle. Ihr Tor will die Geschichte der Stadt sehen: „Zweimal kam das Meer. Dazwischen lag die Stadt trocken.“", "Dein Name steht im Taufbuch: das Kind der Glöcknerin, versprochen an die Glocke. Hinter der Kapelle führt eine Treppe in den Turm.", "Das Archiv liegt hinter euch."], "lohn": {"xp": 60}},
	"glocke": {"name": "Die Glocke von Varn", "kurz": ["Finde heraus, wer die Glocke läutet", "Bring die Stimmgeberin zum Schweigen", "Entscheide, was mit der Glocke geschieht", "Lauf!"], "stufen": ["Die Glöcknerin Aldis hat die Glocke angehalten, um ihr Kind zu verstecken. Jetzt läutet sie wieder.", "Aldis ist noch da. Von ihr ist wenig übrig außer der Stimme.", "Die Stimmgeberin schweigt. Der sechste Schlag steht bevor, und die Schuld ist noch offen.", "Es ist entschieden. Das Meer kommt zurück.", "Oben am Kai wird es hell."], "lohn": {"xp": 0}},
	"kerze": {"name": "Licht für Jonte", "von": "nele", "pfand": ["Ein Kerzenstummel", "kerzenstummel", "Noch warm. Zum Zurückgeben, hat sie gesagt."],
		"worte": "Papa kommt zurück, wenn die Laterne brennt. Aber anzünden tut sie immer Papa.", "kurz": ["Besorg Öl und zünde die Kailaterne an", "Such Neles Vater bei den Wracks im Watt"],
		"stufen": ["Die Kailaterne ist aus, und der Laternenwärter ist unten im Watt. Öl hat am Kai nur Ollo Brandt. Er wird sagen, er hat keins.", "Die Laterne brennt. Man sieht sie bis weit hinaus, und nicht nur Jonte sieht sie.", "Jonte ist gefunden."],
		"ausgang": {"gehalten": "Jonte ist dem Licht nachgegangen. Karsks Leute auch.", "gebrochen": "Die Laterne blieb dunkel. Jontes Spuren führen im Kreis, zweihundert Schritte vor dem Kai.", "anders": ""}, "lohn": {"xp": 55}},
	"marken": {"name": "Neunundzwanzig Marken", "von": "harm", "pfand": ["Harros Fäustling", "lederfaeustlinge", "Nur der linke. Den anderen hat er an."],
		"worte": "Das Amt streicht nur, was auf dem Tisch liegt.", "kurz": ["Such im Archiv nach den Marken der letzten Ebbe", "Bring die Marken hinauf"],
		"stufen": ["Mutter Harm zahlt seit dreiunddreißig Jahren vier Gold im Monat, weil Harros Marke nicht zurückgekommen ist. Achtundzwanzig andere fehlen auch. Irgendwo in Tiefvarn hebt sie jemand auf.", "Die Marken hingen im Magazin, jede an ihrem Haken. Oben wartet jemand darauf.", "Die Marken liegen auf Pells Tisch."],
		"ausgang": {"gehalten": "Harro hat seine Marke hergegeben, weil der Fäustling passte.", "gebrochen": "Harro wollte sie behalten. Du hast sie trotzdem genommen.", "anders": "Achtundzwanzig Haken sind leer. An einem hängt noch ein Name."}, "lohn": {"xp": 60}},
	"marke": {"name": "Gretes Marke", "von": "grete", "pfand": ["Eine Signalpfeife", "lotsenpfeife", "Messing, blank gerieben. Sie sagt, sie braucht sie gerade nicht."],
		"worte": "Das Vieh hat meinen Mantel gefressen. Die Marke war in der Tasche. Meine. Also, die Marke.", "kurz": ["Hol Gretes Mantel aus dem Schlickfresser", "Rede mit Grete über den Mantel"],
		"stufen": ["Grete Molk sagt, ihr Trupp habe sie zurückgelassen. Ohne Marke lässt Hedda sie nicht herauf, und die Marke steckt im Schlickfresser.", "In der Manteltasche waren vier Marken, nicht eine.", "Gretes Trupp ist gezählt."],
		"ausgang": {"gehalten": "Grete ist allein hinaufgegangen. Sie hat sich zweimal umgedreht.", "gebrochen": "Die vier Marken sind bei dir geblieben. Grete sitzt noch da.", "anders": "Grete hat gepfiffen. Aus der Gasse kam Antwort."}, "lohn": {"xp": 30}},
	"lichter": {"name": "Drei Laternen", "von": "iven", "pfand": ["Ein brennendes Licht", "kerzenhalter", "Ivens Kerze. Sie darf nicht ausgehen, bis die dritte brennt."],
		"worte": "Man zündet sie an für die, die nicht heimkommen. Und man sagt den Namen dazu. Die dritte zuletzt, bitte.", "kurz": ["Zünde die drei Totenlaternen am Markt an", "Rede mit Iven über die dritte Laterne"],
		"stufen": ["Drei Totenlaternen stehen am Markt. Iven kann sie nicht allein anzünden. Warum nicht, hat er zweimal angefangen zu sagen.", "Alle drei brennen. Bei der dritten stand jemand, der Iven kennt.", "Die Laternen brennen, und Iven weiß, wer da war."],
		"ausgang": {"gehalten": "Iven ist selbst zur dritten Laterne gegangen.", "gebrochen": "Du hast Iven gesagt, es sei niemand gekommen.", "anders": "Iven weiß, dass Ansgar da war. Er ist sitzen geblieben."}, "lohn": {"xp": 35, "item": "ivens_kerze"}},
}
