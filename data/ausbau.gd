class_name Ausbau
## Kleiner Baum je Faehigkeit: fuenf Knoten, vier Knoten, zuletzt eine von zwei bis drei Umwandlungen. Bezahlt mit denselben Punkten wie der grosse Baum.
## Die Knoten der ersten beiden Ebenen entstehen aus dem, was die Faehigkeit wirklich kann, die Umwandlungen sind von Hand verteilt.
const KOSTEN := [0, 2, 2, 3]
const AB := [0, 0, 4, 8]                 # so viele Punkte muessen schon in der Faehigkeit stecken
const STILL := ["buff", "heil", "taunt"]  # Arten ohne eigenen Schaden

## Umwandlungen je Faehigkeit: Mechanik und Name
const UM := {
	# Klingenwacht
	"hieb": "kreis Rundschliff, raub Salz auf der Klinge, echo Zweiter Schwapp", "gezeitenschnitt": "kreis Volle Tide, echo Zweite Welle, feld Nasse Spur",
	"kielwasser": "sog Heckwirbel, echo Doppelte Schraube, raub Blut im Wasser", "doppelflut": "kreis Flut von allen Seiten, knall Hohe Brandung, richten Ausgezählte Wellen", "springflut": "raub Nährende Flut, knall Flutwarnung",
	"salzschnitt": "raub Rotes Salz, richten Bis auf den Knochen, kreis Salzrad", "aderlass": "frei Offene Ader, gruppe Geteiltes Blut, wucht Letzter Schnitt", "roter_strom": "sog Blutstrudel, schild Geronnen",
	"brandungsstoss": "sog Rückströmung, frei Kein Ufer, feld Kielspur", "gischtsprung": "knall Wasserbombe, feld Gischtlache, frei Von Kamm zu Kamm", "sturmlauf": "sog Im Schlepptau, frei Ohne Atem",
	"sammelruf": "wucht Ein einziger Schrei, raub Blutschwur, schild Schulter an Schulter", "angriffszeichen": "kreis Alle sind gemeint, gruppe Vorbild, starre Angewurzelt", "langes_banner": "folgt Wanderndes Banner, wucht Letzter Abend",
	"deichstand": "sog Her mit euch, starre Festgesetzt, gruppe Das ganze Dorf", "wellenbrecher": "knall Berstender Damm, schild Hinter dem Deich, wucht Grundbrecher", "unverrueckbar": "knall Dammbruch, gruppe Für alle ein Fels",
	"glockenschlag": "echo Nachläuten, starre Betäubender Ton, wucht Sturmglocke", "nachhall": "folgt Klang im Nacken, sog Schallgrube, knall Schlusston", "siebter_schlag": "echo Achter Schlag, starre Stehendes Herz",
	# Schattengaenger
	"stichfolge": "richten Genickstich, raub Blutegel, echo Doppelgänger", "kehrtwende": "kreis Ganze Wende, frei Weiter im Takt, echo Schattenhand",
	"rippenstich": "wucht Angehaltener Atem, frei Der Nächste, feld Blutlache", "klingentanz": "kreis Kreiseltanz, raub Roter Walzer, knall Letzter Akkord", "tausend_stiche": "richten Der Tausendste, raub Blutdurst",
	"nebelschritt": "frei Von Nebel zu Nebel, echo Zwilling aus Dunst, feld Nebellache", "schleier": "gruppe Dichter Nebel, knall Aufreißender Dunst, folgt Kalter Hauch", "niemand": "sog Sog der Leere, frei Nie gesehen",
	"schuldzeichen": "kreis Rundschreiben, starre Zahlungsstopp, sog Vorgeladen", "eintreiben": "frei Nächster Schuldner, gruppe Ausgezahlt, richten Zwangsvollzug", "letzte_rate": "frei Offene Posten, raub Verzugszinsen",
	"giftklinge": "feld Tropfende Klinge, raub Egelgift, kreis Giftrad", "giftwolke": "folgt Mit dem Wind, sog Schwere Luft, knall Faulgas", "schwarze_muschel": "feld Schwarzer Schlick, echo Zweite Schale",
	"fussangel": "drei Drei Eisen, knall Sprungfeder, feld Krähenfüße", "schwarzpulver": "drei Drei kleine Fässer, feld Brennendes Pech, sog Neugier", "schmugglergruss": "feld Alles in Flammen, sog Einstürzende Decke",
	"messerfaecher": "kreis Messerkranz, kehrt Heimkehrende Klingen, richten Fangstoß", "querschlaeger": "teilen Zwei Klingen, kehrt Und wieder zurück, raub Blutige Runde", "klingenregen": "folgt Wolke aus Stahl, starre Festgenagelt",
	# Glutweber
	"glutball": "teilen Funkenflug, platzen Glutkern, feld Schwelbrand", "flammenstoss": "kreis Flammenkranz, feld Brandschneise, wucht Blasebalg",
	"feuerlanze": "teilen Dreizack aus Glut, feld Brennende Spur, kehrt Flamme im Rückwind", "sonnenkern": "teilen Nebensonnen, feld Geschmolzener Stein, sog Fallende Sonne", "zweite_sonne": "folgt Wandernde Sonne, knall Sonnensturz",
	"aschefeld": "folgt Glutschritt, drei Brandnester, sog Kaminzug", "ascheatem": "feld Heiße Asche, starre Erstickt, raub Geborgter Atem", "aschewinter": "sog Feuersturm, knall Letzte Glut",
	"glutfaust": "knall Hammerschlag, feld Glühende Lache, raub Fremde Wärme", "schlackenhaut": "folgt Offene Ofentür, knall Platzende Schlacke, gruppe Geteilte Rüstung", "hochofen": "feld Flüssiges Eisen, schild Gehärtete Haut",
	"laternenschein": "echo Zweites Licht, feld Warmer Boden, wucht Ganzer Docht", "leuchtfeuer": "folgt Getragene Laterne, drei Drei Laternen, schild Lichthülle", "morgenrot": "schild Erster Strahl, feld Sonniger Boden",
	"dampfstoss": "sog Unterdruck, echo Zweites Ventil, feld Heiße Pfütze", "bruehnebel": "folgt Dampfwolke, knall Kesselknall, starre Zäher Dunst", "kesselbruch": "echo Nachbeben, sog Implosion",
	"kettenfunke": "teilen Gegabelter Blitz, kehrt Rückschlag, starre Krampf", "entladung": "knall Donnerschlag, frei Überschuss, wucht Alles auf einmal", "elmsfeuer": "starre Zuckende Glieder, raub Gestohlene Ladung",
	# Hedda
	"axthieb": "wucht Baumfäller, knall Splitternde Planken, schild Dicke Haut", "schildstoss": "starre Benommen, schild Festes Holz, echo Doppelstoß",
	"zu_mir": "sog Eingeholt, starre Keiner geht, gruppe Hinter den Schild", "schulterschluss": "echo Nachrücken, wucht Schildwall, feld Fester Boden", "rumpf": "knall Berstender Rumpf, gruppe Rettungsboot",
	"spaltschlag": "knall Splitterregen, wucht Kielspalter, richten Gnadenhieb", "rundumschlag": "sog Axtwirbel, echo Zweite Runde, raub Beute machen", "wrackbrecher": "kreis Kahlschlag, schild Planke um Planke",
	"rammbock": "sog Mitgeschleift, knall Aufprall, gruppe Hinter mir her", "kettenzug": "knall Kettenriss, starre Angekettet, drei Ketten überall", "ankerwurf": "sog Ankerzug, echo Zweiter Anker",
	"hol_ein": "wucht Alle auf einmal, frei Neu gepackt, raub Beuteanteil", "bootspfiff": "kreis Rundpfiff, starre Alle Mann still, gruppe Kommando", "alle_mann": "schild Keiner fällt zweimal, echo Zweiter Aufruf",
	"koederkiste": "drei Drei Köder, feld Brennendes Gold, starre Zugeschnappt", "winsch": "teilen Drei Leinen, starre Fest am Haken, kehrt Auslaufende Leine", "letzte_fracht": "feld Brennende Ladung, sog Sinkendes Wrack",
	"luft_holen": "gruppe Luft für alle, knall Ausatmen, echo Zweiter Atemzug", "schwall": "sog Abfluss, feld Stehendes Wasser, raub Kaltes Bad", "druckausgleich": "echo Taucherkrankheit, sog Druckkammer",
	# Sefka und Maren
	"harpune": "kehrt Harpune am Seil, abprall Von Stein zu Stein, raub Fangquote", "widerhaken": "kehrt Eingeholte Leine, starre Aufgespießt, feld Rote Spur",
	"dreizack": "kreis Stachelkranz, kehrt Alle drei zurück, richten Fangstich", "walfang": "wucht Für den ganz Großen, kehrt Walleine, richten Todesstoß", "harpunenregen": "starre Angeheftet, folgt Verfolgende Eisen",
	"fangnetz": "drei Drei Netze, sog Zugnetz, feld Scherben im Netz", "stachelnetz": "drei Zerrissenes Netz, raub Blutfang, knall Angezogene Haken", "schleppnetz": "sog Eingeholter Fang, feld Dornen am Grund",
	"sog": "folgt Strudel an der Leine, knall Auftrieb, raub Zehrender Strudel", "unterstroemung": "kehrt Rücklauf, teilen Drei Arme, sog Grundsee", "mahlstrom": "knall Speiender Schlund, raub Verschlungen",
	"kiemenschnitt": "raub Frischer Fang, kreis Schuppenrad, frei Nächster Fisch", "hakenwurf": "abprall Springender Haken, feld Blutiges Deck, kehrt Haken am Faden", "ausnehmen": "frei Volle Kiste, kreis Rundum ausgenommen",
	"halse": "knall Schlagendes Segel, echo Zweite Halse, frei Wind im Rücken", "boeenwurf": "platzen Windhose, kehrt Drehender Wind, sog Sogwind", "windstaerke_zwoelf": "sog Auge des Sturms, folgt Eigener Sturm",
	"dritter_knoten": "teilen Vierter Knoten, starre Verknotet, kehrt Gelöster Knoten", "klabauter": "echo Viertes Klopfen, starre Starr vor Schreck, richten Klabauters Lohn", "galionsfigur": "wucht Letzte Fahrt, schild Eichenholz",
	"leine_aus": "kehrt Und noch ein Ruck, starre Straff gezogen, teilen Drei lose Enden", "muschelsporn": "platzen Splitternde Schale, feld Giftige Scherben, abprall Von Rippe zu Rippe", "nie_losgelassen": "wucht Mit beiden Händen, echo Noch einmal nachgefasst",
	# Iven
	"kerzenwurf": "gruppe Gabe des Lichts, teilen Drei Dochte, feld Kerzenwachs", "lichtstoss": "gruppe Segnende Welle, echo Zweites Flackern, schild Lichtkleid",
	"kerzenlicht": "gruppe Lichterkette, schild Wachsschicht, echo Nachleuchten", "stundengebet": "schild Stille Andacht, wucht Stoßgebet, feld Geweihter Boden", "osterlicht": "schild Auferstanden, feld Osterfeuer",
	"lichtkreis": "folgt Pilgerlicht, drei Drei Kerzen, knall Aufleuchten", "lichtbalken": "kehrt Spiegelglas, teilen Dreifaches Licht, gruppe Im Schein", "taghell": "feld Mittagsglut, starre Geblendet",
	"zweifel": "teilen Zwiespalt, starre Lähmender Zweifel, raub Geraubter Mut", "opfergabe": "schild Erhörtes Opfer, wucht Großes Opfer, frei Neuer Atem", "stille_gottes": "folgt Schweigen im Gefolge, richten Kein Wort mehr",
	"grabkerze": "knall Erlöschen, folgt Totenlicht, raub Letzter Hauch", "aussegnung": "abprall Von Grab zu Grab, frei Ruhe sanft, gruppe Trost der Lebenden", "stille_prozession": "starre Stillstand, raub Zehn Gaben",
	"wachssiegel": "knall Gebrochenes Siegel, echo Zweites Siegel, frei Frisch gesiegelt", "heisses_wachs": "drei Drei Tropfen, knall Siedendes Wachs, feld Wachslache", "zwoelf_heilige": "knall Niedergebrannt, gruppe Fürbitte",
	"handglocke": "echo Zweiter Anschlag, starre Klingende Ohren, gruppe Andachtsglocke", "mahnruf": "kreis Ruf in alle Winde, kehrt Widerhall, starre Ermahnt", "sturmgelaeut": "knall Letzter Anschlag, wucht Feueralarm",
	# Dorrin
	"wassergeschoss": "abprall Hüpfender Stein, platzen Wasserblase, kehrt Ebbe und Flut", "woge": "kehrt Ablaufendes Wasser, teilen Flussdelta, sog Wasserzug",
	"flutwelle": "kehrt Rückflut, echo Zweite Flutwelle, feld Überschwemmt", "geysir": "drei Drei Quellen, feld Heiße Quelle, sog Quelltrichter", "heimkehr": "sog Heimweh, knall Letzte Welle",
	"tiefendruck": "starre Tausend Faden tief, sog Druckgefälle, wucht Voller Druck", "eissplitter": "kreis Eisstern, abprall Springendes Eis, starre Frostbiss", "graben": "sog Abgrund, feld Ewiges Eis",
	"geliehene_zeit": "frei Zinslose Stunde, wucht Geraffte Zeit, schild Geborgte Haut", "zaehe_stunde": "folgt Eigene Zeit, starre Stehende Uhr, knall Zeitriss", "siebte_stunde": "schild Außer der Zeit, echo Achte Stunde",
	"trockenlegen": "raub Abgezapft, drei Drei Abflüsse, starre Festgefahren", "priel": "folgt Mitlaufendes Wasser, schild Deichschutz, knall Springtide", "lange_ebbe": "knall Das Wasser kehrt um, starre Im Schlick versunken",
	"mondsicheln": "kehrt Abnehmender Mond, kreis Mondhof, richten Sichelschnitt", "mondbahn": "teilen Drei Bahnen, echo Zweiter Mond, gruppe Mondsegen", "neumond": "sog Schwarzer Mond, raub Verschlucktes Licht",
	"geladener_krug": "teilen Drei Krüge, feld Geladene Pfütze, sog Statischer Sog", "kupferdraht": "teilen Zwei Leitungen, kehrt Rückleitung, wucht Kurzschluss", "grosser_rochen": "folgt An der Leine, starre Zitterrochen",
}
## Zonen, die mit der eigenen Figur wandern. Alle anderen haengen sich an das Ziel
const MIT_MIR := ["aschefeld", "leuchtfeuer", "lichtkreis", "windstaerke_zwoelf", "stille_gottes", "bruehnebel", "zaehe_stunde", "priel"]
const UM_ART := {"teilen": "Teilen", "platzen": "Platzen", "feld": "Feld", "abprall": "Abprall", "kehrt": "Kehrt zurück", "echo": "Echo", "kreis": "Kreis", "sog": "Sog", "richten": "Hinrichten", "starre": "Starre", "gruppe": "Gruppe", "raub": "Raub", "schild": "Schild", "drei": "Drei Zonen", "folgt": "Folgt", "knall": "Knall", "frei": "Sofort bereit", "wucht": "Wucht"}
## Zeichen, solange es die gemalte Kachel um_... nicht gibt
const UM_ZEICHEN := {"teilen": "geschosse", "platzen": "s_feuer", "feld": "flaeche", "abprall": "spruenge", "kehrt": "rollen", "echo": "mehr", "kreis": "rundumschlag", "sog": "sog", "richten": "gefallen", "starre": "st_netz", "gruppe": "aura_schutz", "raub": "lebensraub", "schild": "st_schild", "drei": "synergie", "folgt": "tempo", "knall": "s_wucht", "frei": "abkling", "wucht": "kraft"}

## Bausteine der normalen Knoten: [Zeichen, Namen zur Wahl]
const BAU := {
	"dmg": ["schaden", []], "poise": ["haltungsschaden", ["Bruchlast", "Aus dem Stand", "Schwer im Nacken"]], "speed": ["angriff_tempo", ["Leichte Hand", "Kurz ausgeholt", "Ohne Zögern"]], "cost": ["kosten", ["Sparsame Hand", "Ruhiger Atem", "Nur das Nötige"]],
	"cd": ["abkling", ["Eingeübt", "Kurze Rast", "Gleich noch einmal"]], "gain": ["gewinn", ["Im Takt", "Zweiter Wind", "Guter Rhythmus"]], "reach": ["durchschlag", ["Langer Arm", "Weiter hinaus", "Bis zum Horizont"]], "arc": ["flaeche", ["Weiter Schwung", "Breite Schulter"]],
	"radius": ["flaeche", ["Weite Kreise", "Größerer Umkreis", "Breite Spur"]], "breite": ["flaeche", ["Breite Bahn", "Volles Bett"]], "status": ["dauer", ["Sitzt tief", "Klingt nach", "Hält länger"]], "krit": ["krit", ["Wunder Punkt", "Genau dazwischen", "Gutes Auge"]],
	"n": ["geschosse", ["Eins mehr", "Aus dem Ärmel"]], "sprung": ["spruenge", ["Noch ein Sprung", "Weitergereicht"]], "t": ["dauer", ["Langer Atem", "Will nicht enden", "Zäher Rest"]], "takt": ["angriff_tempo", ["Schneller Puls", "Dichter Takt"]], "zug": ["sog", ["Starker Zug", "Tiefer Strudel"]],
	"push": ["s_sturm", ["Fort mit dir", "Breitseite"]], "far": ["tempo", ["Langer Anlauf", "Weiter Satz"]], "raub": ["lebensraub", ["Kräftiger Schluck"]], "heil": ["heilung", ["Warme Hände", "Gute Pflege", "Volle Kelle"]], "schild": ["st_schild", ["Dickes Holz", "Doppelte Naht", "Fest vernietet"]],
	"buff_t": ["dauer", ["Hallt lange nach", "Bis zum Morgen", "Bleibt bei euch"]], "buff_m": ["aura_schaden", ["Aus voller Brust", "Mit Nachdruck", "Von Herzen"]], "wehr": ["schutz", ["Standfest", "Harter Kern"]], "kraft": ["kraft", ["Ein Schluck Mut", "Frische Kräfte"]], "opfer": ["leben", ["Kleineres Opfer"]], "wecken": ["leben", ["Ganz wach"]],
	"gegen": ["", []], "tod": ["gefallen", ["Letzte Schuld", "Beutezug", "Weiter geht es"]], "menge": ["kampf", ["Je mehr, desto besser", "Volle Netze", "Mitten im Getümmel"]], "status2": ["", []], "nach": ["", []], "dazu": ["", []], "heil_neu": ["heilung", ["Trost dazu", "Ein warmes Wort"]], "schild_neu": ["st_schild", ["Etwas Deckung", "Schützende Hand"]], "rein": ["heilung_selbst", ["Klares Wasser", "Abgewaschen"]], "laedt": ["abkling", ["Auf ein Neues", "Weiter im Text"]], "panzer": ["st_schild", ["Etwas Deckung"]],
}
const NAME_DMG := {"klinge": "Frisch geschliffen", "blut": "Tiefer Schnitt", "sturm": "Mehr Wind", "ruf": "Volle Stimme", "schutz": "Eisenkante", "wucht": "Mehr Gewicht", "schatten": "Dunkler Stahl", "fluch": "Schwere Schuld", "gift": "Starker Sud", "falle": "Mehr Zunder", "wurf": "Harte Spitze", "feuer": "Heißere Glut", "licht": "Helleres Licht", "wasser": "Schwerere See", "blitz": "Höhere Spannung", "frost": "Tieferer Frost", "zeit": "Schwere Stunde"}
const NAME_GEGEN := {"brand": "Öl ins Feuer", "nass": "Bis auf die Haut", "kaelte": "Sprödes Eis", "gebrochen": "Nachgesetzt", "voll": "Erster Eindruck", "fern": "Freies Schussfeld", "gift": "Offene Poren", "blutung": "Salz in die Wunde", "mark": "Unter dem Zeichen", "schwach": "Ohne Gnade", "netz": "In der Falle", "wund": "Schluss jetzt", "boss": "Große Fische"}
const NAME_STATUS := {"blutung": "Gezackter Rand", "schwach": "In die Knie", "mark": "Im Visier", "kaelte": "Klamme Finger", "brand": "Funke im Rock", "nass": "Nasse Füße"}
const NAME_NACH := {"tempo": "Weitergetrieben", "schutz": "Fester Stand", "angriff_tempo": "In Schwung", "regen": "Durchatmen"}
const NAME_DAZU := {"tempo": "Leichte Füße", "schutz": "Dickes Fell", "krit": "Wache Augen", "angriff_tempo": "Flinke Hände", "schaden": "Geballte Faust", "regen": "Warmer Tee"}
## Schule -> Zustand, gegen den sie besonders gut ist, und Zustand, den sie zusaetzlich bringen kann
const GEGEN := {"klinge": "gebrochen", "blut": "blutung", "sturm": "voll", "ruf": "gebrochen", "schutz": "gebrochen", "wucht": "gebrochen", "schatten": "voll", "fluch": "mark", "gift": "gift", "falle": "netz", "wurf": "fern", "feuer": "brand", "licht": "schwach", "wasser": "nass", "blitz": "nass", "frost": "kaelte", "zeit": "kaelte"}
const ZWEIT := {"klinge": "blutung", "blut": "schwach", "sturm": "kaelte", "ruf": "schwach", "schutz": "schwach", "wucht": "schwach", "schatten": "mark", "fluch": "kaelte", "gift": "schwach", "falle": "kaelte", "wurf": "blutung", "feuer": "brand", "licht": "mark", "wasser": "nass", "blitz": "kaelte", "frost": "nass", "zeit": "schwach"}
## Was am Boden liegen bleibt
const LACHE := {"feuer": "brand", "wasser": "nass", "gift": "gift", "blut": "blutung", "frost": "kaelte", "blitz": "kaelte", "licht": "schwach", "schatten": "schwach", "falle": "blutung", "wurf": "blutung", "sturm": "nass", "klinge": "nass", "wucht": "kaelte"}

static var _knoten := {}
## Alle Knoten einer Faehigkeit: Knoten-ID -> {id, ebene, name, zeichen, bau, wert} oder {id, ebene, name, um}
static func knoten(s: String) -> Dictionary:
	if not _knoten.has(s): _knoten[s] = _bauen(s)
	return _knoten[s]
static func hat(s: String) -> bool: return UM.has(s)
static func ebene(s: String, e: int) -> Array: return knoten(s).values().filter(func(k: Dictionary) -> bool: return k.ebene == e)

static func _bauen(s: String) -> Dictionary:
	var o := {}; if not UM.has(s): return o
	var a: Dictionary = Abilities.D[s]; var t := _topf(a)
	for e in 2: for i in t[e].size(): var q: Array = t[e][i]; var id := "%s%d" % ["ab"[e], i]; o[id] = {"id": id, "ebene": e + 1, "bau": q[0], "wert": q[1], "name": _name(a, q), "zeichen": _zeichen(q)}
	for u: String in str(UM[s]).split(", "): var m := u.get_slice(" ", 0); o["um_" + m] = {"id": "um_" + m, "ebene": 3, "um": m, "name": u.substr(m.length() + 1), "zeichen": UM_ZEICHEN[m]}
	return o

static func _tag(a: Dictionary) -> String: return a.tags[0] if not a.tags.is_empty() else "klinge"
static func _name(a: Dictionary, q: Array) -> String:
	match q[0]:
		"dmg": return NAME_DMG[_tag(a)]
		"gegen": return NAME_GEGEN[q[1][0]]
		"status2": return NAME_STATUS[q[1][0]]
		"nach": return NAME_NACH[q[1].mods.keys()[0]]
		"dazu": return NAME_DAZU[q[1].mods.keys()[0]]
	var l: Array = BAU[q[0]][1]; return l[absi(hash(a.id + q[0])) % l.size()]
static func _zeichen(q: Array) -> String:
	match q[0]:
		"gegen": return {"voll": "gross", "wund": "st_blutung", "boss": "m_boss", "fern": "durchschlag"}.get(q[1][0], "st_" + q[1][0])
		"status2": return "st_" + q[1][0]
		"nach", "dazu": return q[1].mods.keys()[0]
	return BAU[q[0]][0]

## Welche Bausteine passen: [Ebene 1, Ebene 2]. Jeder veraendert etwas, das diese Faehigkeit wirklich hat.
static func _topf(a: Dictionary) -> Array:
	var g: bool = a.get("grund", false); var ult: bool = a.has("ult"); var k: String = a.kind; var st: Dictionary = a.chain[0]; var z := absi(hash(a.id)); var e1 := []; var e2 := []
	var preis: Array = ["gain", 22] if a.has("gain") else ["cost", -15] if a.has("cost") else ["cd", -10 if ult else -14]
	if k in STILL:
		if a.has("schild"): e1.append(["schild", 20])
		if a.has("heil"): e1.append(["heil", 18])
		if a.has("buff"): e1.append_array([["buff_m", 18], ["buff_t", 22]])
		if k == "taunt": e1.append_array([["wehr", 30], ["reach", 25]])
		e1.append(preis)
		if a.has("opfer"): e1.append(["opfer", -35])
		if a.has("wecken"): e1.append(["wecken", 20])
		if a.has("kraft") and not ult: e1.append(["kraft", 6])
		e1.append(["speed", 35])
		if not a.has("kraft"): e1.append(["kraft", 6])
		if not a.has("schild"): e1.append(["schild_neu", 5])
		if not a.has("heil"): e1.append(["heil_neu", 1.2])
		var da: Dictionary = a.get("buff", {"mods": {}}).mods
		for m: Array in [["schutz", 6], ["tempo", 10], ["krit", 5], ["angriff_tempo", 7], ["regen", 0.6], ["schaden", 7]]: if not da.has(m[0]): e2.append(["dazu", {"t": 6.0, "mods": {m[0]: m[1]}}])
		var x := e2.slice(z % (e2.size() - 1)) + e2.slice(0, z % (e2.size() - 1)); e2 = [x[0], ["rein", 1], ["laedt", 1.5] if not a.has("frisch") else x[2], x[1]]   # frisch setzt ohnehin alles zurueck
		return [e1.slice(0, 5), e2]
	var lang: bool = k == "zone" and float(a.get("t", 0.4)) >= 1.5 and not a.has("erst")
	var matt: bool = not lang and k != "zone" and float(st.dmg) < 0.75 or (k == "zone" and summe(a) < 0.75); var zw: String = ZWEIT[_tag(a)]; var zweit: Array = []
	for w: String in [zw, "schwach", "kaelte"]: if zweit.is_empty() and (not a.has("status") or a.status[0] != w): zweit = ["status2", [w, 3.0]]
	var art: String = {"sturm": "tempo", "klinge": "tempo", "wurf": "tempo", "falle": "tempo", "wucht": "schutz", "schutz": "schutz", "licht": "regen", "wasser": "regen"}.get(_tag(a), "angriff_tempo"); var nach := ["nach", {"t": 3.0, "mods": {art: {"tempo": 14, "schutz": 9, "regen": 0.8, "angriff_tempo": 9}[art]}}]
	# Fallen und Zeichen schaden kaum: dort zaehlt, was sie sonst bewirken
	if matt: return [[preis, ["radius", 18] if a.has("radius") else ["arc", 45], ["status", 30], ["speed", 25], ["reach", 25]], [zweit, nach, ["dmg", 100], ["panzer", 5]]]
	e1 = [["dmg", 18], preis]
	match k:
		"melee": e1.append(["arc", 45] if a.arc < 300 else ["reach", 16])
		"burst": e1.append(["reach", 15])
		"blink": e1.append(["far", 30])
		"shot": e1.append(["radius", 22] if a.has("platzt") else ["reach", 25])
		"zone": e1.append(["radius", 15])
		"linie": e1.append(["breite", 30])
		"kette": e1.append(["reach", 25])
	if a.has("heil"): e1.append(["heil", 20])
	if a.has("raub"): e1.append(["raub", 25])
	if a.has("status"): e1.append(["status", 30])
	if float(st.poise) >= 14.0: e1.append(["poise", 30])
	if lang: e1.append(["t", 20])
	e1.append_array([["krit", 12], ["speed", 14], ["reach", 18]])
	var schon := {}; e1 = e1.filter(func(q: Array) -> bool: var neu := not schon.has(q[0]); schon[q[0]] = 1; return neu).slice(0, 5); schon = {}; for q: Array in e1: schon[q[0]] = 1
	# Zweite Ebene: Bedingungen und Besonderes
	var ge: String = a.status[0] if a.has("status") else a.combo if a.has("combo") else GEGEN[_tag(a)]; if ge == "fern" and a.reach < 8.0: ge = "gebrochen"
	e2.append(["gegen", [ge, 22]])
	match k:
		"shot": e2.append(["n", 1])
		"kette": e2.append(["sprung", 1])
		"zone": e2.append(["zug", 35] if a.has("sog") else ["takt", -16] if lang else ["speed", 25])
		"blink": e2.append(["nach", {"t": 3.0, "mods": {"schutz": 15}}])
		_: e2.append(["menge", 5.0 if g else 0.35])
	var rest := [["tod", {"heil": 8.0} if ult else {"heil": 2.0} if g else {"kraft": roundf(a.cost * 0.5)} if a.has("cost") else {"cd": roundf(a.cd * 0.3)}]]
	rest.append(zweit); if k != "blink": rest.append(nach)
	rest.append(["push", 60] if float(st.get("push", 0.0)) > 0.0 and not schon.has("push") else ["gegen", ["boss" if z % 2 else "wund" if ge != "wund" else "voll", 20]])
	e2.append(rest[z % 2]); e2.append(rest[2 + z / 7 % (rest.size() - 2)] if z % 3 else rest[1 - z % 2])
	return [e1, e2]

# --- Regeln ---
static func kosten(s: String, da: Array) -> int:
	var n := 0; var k := knoten(s); for id: String in da: n += KOSTEN[k[id].ebene]
	return n
## Gibt es eine Reihenfolge, in der sich diese Knoten nehmen lassen?
static func gueltig(s: String, da: Array) -> bool:
	var k := knoten(s); var je := [0, 0, 0, 0]; var schon := {}
	for id: Variant in da:
		if not k.has(id) or schon.has(id): return false
		schon[id] = 1; je[k[id].ebene] += KOSTEN[k[id].ebene]
	return (je[2] == 0 or je[1] >= AB[2]) and (je[3] == 0 or je[1] + je[2] >= AB[3]) and je[3] <= KOSTEN[3]
static func umwandlung(s: String, da: Array) -> Dictionary:
	for id: String in da: if id.begins_with("um_"): return knoten(s)[id]
	return {}
## Punkte sinnvoll verteilen (Bot, Gefaehrten): erst die Schwellen, dann eine Umwandlung, dann der Rest
static func naechster(s: String, da: Array, frei: int) -> String:
	var n := absi(hash(s)); var um := ebene(s, 3); var stufen := [[ebene(s, 1), 2], [ebene(s, 2), 2], [[um[n % um.size()]], 1], [ebene(s, 2), 4], [ebene(s, 1), 5]]
	for q: Array in stufen:
		var hab: Array = q[0].filter(func(k: Dictionary) -> bool: return k.id in da)
		if hab.size() < q[1]:
			for k: Dictionary in q[0]: if not k.id in da and KOSTEN[k.ebene] <= frei and gueltig(s, da + [k.id]): return k.id
			return ""
	return ""

# --- Wirkung ---
## Rechnet die Knoten in eine fertige Faehigkeit ein. f = Schadensfaktor der Figur fuer Wirkungen, die eigenen Schaden mitbringen
static func wende_an(a: Dictionary, da: Array, f := 1.0) -> void:
	if da.is_empty(): return
	var k := knoten(a.id); for id: String in k: if id in da and not k[id].has("um"): _baustein(a, k[id].bau, k[id].wert)
	var u := umwandlung(a.id, da); if not u.is_empty(): a["um"] = u.um; _um(a, u.um, f)

static func _mal(a: Dictionary, feld: String, v: float) -> void: if a.has(feld): a[feld] = float(a[feld]) * (1.0 + v / 100.0)
static func _kette(a: Dictionary, feld: String, p: float) -> void: for st: Dictionary in a.chain: if st.has(feld): st[feld] = float(st[feld]) * p
static func _baustein(a: Dictionary, b: String, v: Variant) -> void:
	match b:
		"dmg", "poise", "push", "speed": _kette(a, b, 1.0 + float(v) / 100.0)
		"cost", "cd", "gain", "breite", "raub", "heil", "schild", "opfer", "takt": _mal(a, b, v)
		"reach": _mal(a, "reach", v); _kette(a, "vel", 1.0 + float(v) / 200.0)
		"arc": a.arc = minf(float(a.arc) + float(v), 360.0); a.reach = float(a.reach) * 1.08
		"radius": _mal(a, "platzt" if a.has("platzt") else "radius", v)
		"far": a.far = float(a.get("far", 6.0)) * (1.0 + float(v) / 100.0); a.reach = float(a.reach) * 1.08
		"zug": _mal(a, "sog", v)
		"t": _mal(a, "t", v)
		"status": a.status[1] = float(a.status[1]) * (1.0 + float(v) / 100.0); _mal(a, "halt", v)
		"krit": a["kritplus"] = float(a.get("kritplus", 0.0)) + float(v)
		"n": var n := int(a.get("n", 1)); a["n"] = n + int(v); a["streu"] = maxf(a.get("streu", 0.0), 12.0 * n); _kette(a, "dmg", minf(1.22 * n / (n + 1.0), 1.0))
		"sprung": a.spruenge = int(a.spruenge) + int(v)
		"buff_t": a.buff.t = float(a.buff.t) * (1.0 + float(v) / 100.0)
		"buff_m": for m: String in a.buff.mods: a.buff.mods[m] = float(a.buff.mods[m]) * (1.0 + float(v) / 100.0)
		"wehr": a["wehr"] = float(a.get("wehr", 6.0)) * (1.0 + float(v) / 100.0)
		"kraft": a["kraft"] = float(a.get("kraft", 0.0)) + float(v)
		"wecken": a.wecken = minf(float(a.wecken) + float(v), 100.0)
		"heil_neu": a["heil"] = float(a.get("heil", 0.0)) + float(v)
		"schild_neu": a["schild"] = float(a.get("schild", 0.0)) + float(v)
		"rein": a["rein"] = true
		"laedt", "panzer": a[b] = float(a.get(b, 0.0)) + float(v)
		"gegen": a["gegen"] = a.get("gegen", []) + [v]
		"status2": a["status2"] = v
		"tod": a["tod"] = (v as Dictionary).duplicate()
		"nach": a["nach"] = v
		"menge": a["menge"] = {"kraft": float(v)} if a.has("grund") else {"kraft": roundf(float(a.cost) * float(v))} if a.has("cost") else {"cd": snappedf(float(a.cd) * float(v), 0.1)}
		"dazu":
			if not a.has("buff"): a["buff"] = {"t": v.t, "mods": {}}
			for m: String in v.mods: a.buff.mods[m] = float(a.buff.mods.get(m, 0.0)) + float(v.mods[m])

## Takte einer Zone, solange sie liegt
static func takte(t: float, takt: float, erst := 0.0) -> int: return 1 + maxi(floori((t - erst) / takt + 0.01), 0)
## Schaden eines ganzen Einsatzes an einem einzelnen Ziel in Vielfachen des Grundschadens, ohne Zusatzwirkungen
static func summe(a: Dictionary) -> float:
	var s := 0.0; for st: Dictionary in a.chain: s += float(st.dmg) * st.hits.size() / a.chain.size()
	match a.kind:
		"shot": return s * (1 if float(a.get("streu", 0.0)) >= 300.0 else int(a.get("n", 1)))
		"zone": return s * takte(a.get("t", 0.4), a.get("takt", 0.5), a.get("erst", 0.0))
		"kette": return s * (int(a.spruenge) + 1 if a.get("wieder", false) else 1)
	return s
## Dasselbe mit Feld, Echo, Rueckweg und Druckwelle
static func einzelziel(a: Dictionary) -> float:
	var s := summe(a); var o := s
	if a.has("kehrt") and a.kind == "shot": o += s * float(a.kehrt)
	if a.has("echo"): o += s * float(a.echo.f)
	if a.has("feld"): o += float(a.feld.get("dmg", 0.0)) * takte(a.feld.t, 0.5)
	if a.has("knall"): o += float(a.knall.dmg)
	return o

static func _p(v: float) -> String: return "%d %%" % roundi(v)
## Preis der Umwandlung: weniger Schaden und Heilung
static func _preis(a: Dictionary, p: float) -> String:
	_kette(a, "dmg", p); if a.has("heil"): a.heil = float(a.heil) * p
	return ("Schaden und Heilung" if a.has("heil") else "Schaden") + " −%s." % _p((1.0 - p) * 100.0)
static func _teurer(a: Dictionary, p: float) -> String:
	var k := "cost" if a.has("cost") else "cd"; if not a.has(k): return ""
	a[k] = float(a[k]) * p; return " %s +%s." % ["Atemkosten" if k == "cost" else "Abklingzeit", _p((p - 1.0) * 100.0)]
static func _lache(a: Dictionary) -> Array:
	for t: String in a.tags: if LACHE.has(t): return [LACHE[t], 2.0]
	return []

## Setzt die Umwandlung in die Faehigkeit ein und beschreibt sie, damit Text und Wirkung nicht auseinanderlaufen. Endfaehigkeiten bekommen kleinere Zugaben
static func _um(a: Dictionary, m: String, f: float) -> String:
	if a.kind in STILL: return _um_still(a, m, f)
	var ult: bool = a.has("ult"); var g: bool = a.get("grund", false); var u := 0.75 if ult else 1.0; var s := summe(a); var k: String = a.kind; var nah: bool = k in ["melee", "burst", "blink"]
	match m:
		"teilen":
			if k == "shot": var n := int(a.get("n", 1)); var p := 1.35 * n / (n + 2.0); a["n"] = n + 2; a["streu"] = maxf(a.get("streu", 0.0), 15.0 * (n + 1)); _kette(a, "dmg", p); return "%d Geschosse statt %s fliegen im Fächer, jedes mit %s Schaden." % [n + 2, "eines" if n == 1 else str(n), _p(p * 100.0)]
			if k == "linie": a["strahlen"] = 3; a["winkel"] = 24.0; return "Drei Bahnen im Fächer statt einer. Jeder Gegner wird einmal getroffen. " + _preis(a, 0.78)
			a["ketten"] = 2; a.spruenge = maxi(ceili(int(a.spruenge) * 0.6), 1); return "Zwei Ketten starten an verschiedenen Gegnern, jede mit %d %s. " % [a.spruenge, "Sprung" if a.spruenge == 1 else "Sprüngen"] + _preis(a, 0.8)
		"platzen": a["platzt"] = 2.0 if g else 2.6; a.erase("pierce"); return "Zerplatzt beim Aufprall und trifft alles im Umkreis von %s m. " % Texts.zahl(a.platzt) + ("Durchschlägt keine Gegner mehr. " if Abilities.D[a.id].has("pierce") else "") + _preis(a, 0.82)
		"abprall": a["abprall"] = 2; a.erase("pierce"); return "Springt vom Ziel zu bis zu zwei weiteren Gegnern, jedes Mal mit 75 % des vorigen Schadens. " + _preis(a, 0.92)
		"kehrt":
			if k == "shot": a["kehrt"] = 1.0; a["pierce"] = true; return "Durchschlägt alles, kehrt am Ende der Bahn um und trifft auf dem Rückweg noch einmal. " + _preis(a, 0.7).replace("Schaden", "Schaden je Weg")
			if k == "linie": a["echo"] = {"f": 1.0, "nach": 0.5, "push": -7.0}; return "Läuft kurz darauf zurück, trifft noch einmal und zieht Gegner zu dir. " + _preis(a, 0.7).replace("Schaden", "Schaden je Weg")
			a["kehrt"] = 1.0; return "Läuft am Ende der Kette denselben Weg zurück. " + _preis(a, 0.8)
		"kreis":
			if k == "shot":   # rundum trifft ein Ziel nur noch ein Geschoss: wer vorher einen Faecher warf, bekommt dafuer schwerere
				var p := maxf(0.85, 0.45 * int(a.get("n", 1))); a["n"] = maxi(int(a.get("n", 1)) + 4, 7) | 1; a["streu"] = 360.0; a.reach = float(a.reach) * 0.7; _kette(a, "dmg", p)
				return "%d Geschosse in alle Richtungen statt nach vorn. Reichweite −30 %%, Schaden je Geschoss %s%s." % [a.n, "+" if p > 1.0 else "−", _p(absf(p - 1.0) * 100.0)]
			if k == "linie": a["strahlen"] = 6; a["winkel"] = 60.0; a.reach = float(a.reach) * 0.7; return "Sechs Bahnen in alle Richtungen. Reichweite −30 %. " + _preis(a, 0.8)
			var r := 0.65 if float(a.reach) > 5.0 else 0.95; a.arc = 360.0; a.reach = float(a.reach) * r; return "Trifft alles rings um dich. Reichweite −%s. " % _p((1.0 - r) * 100.0) + _preis(a, 0.85)
		"feld":
			var t := 3.0 + (1.0 if ult else 0.0); var q := _lache(a); a["feld"] = {"dmg": s * 0.55 * u / takte(t, 0.5), "r": clampf(float(a.get("radius", 0.0)) * 0.8, 1.6, 4.5), "t": t}; if not q.is_empty(): a.feld["status"] = q
			return "Hinterlässt für %s s ein Feld, das Gegnern darin schadet%s.%s " % [Texts.zahl(t), " und sie %s macht" % Texts.STATUS[q[0]] if not q.is_empty() and q[0] != "brand" else " und sie in Brand hält" if not q.is_empty() else "", " Höchstens eins je Sekunde." if g else ""] + _preis(a, 0.8)
		"echo": a["echo"] = {"f": 0.6 * u, "nach": float(a.get("t", 0.4)) + 0.4 if k == "zone" else 0.6}; return "Schlägt %s noch einmal mit %s des Schadens zu. " % ["danach" if k == "zone" else "nach einem Augenblick", _p(60.0 * u)] + _preis(a, 0.85)
		"sog":
			if k == "zone": a["sog"] = float(a.get("sog", 0.0)) + 45.0; a["t"] = maxf(a.get("t", 0.4), 1.0 if not a.has("takt") else 0.4); a.radius = maxf(float(a.radius) * 1.1, 3.0); a["takt"] = a.get("takt", 9.0)
			else: a["zieht"] = maxf(float(a.reach) * 1.25, 4.5) if nah else 4.0; _kette(a, "push", 0.0); for st: Dictionary in a.chain: st["push"] = 0.0
			return ("Zieht Gegner zur Mitte der etwas größeren Fläche. " if k == "zone" else "Zieht Gegner im Umkreis zusammen, statt sie wegzustoßen. ") + _preis(a, 0.85)
		"richten": a["hinrichten"] = float(a.get("hinrichten", 0.0)) + 90.0 * u; return "Gegner unter 35 %% Leben erleiden %s mehr Schaden. " % _p(a.hinrichten) + _preis(a, 0.85)
		"starre": a["starre"] = 1.8 if ult else 1.0; return "Getroffene Gegner können sich %s s lang nicht vom Fleck rühren. " % Texts.zahl(a.starre) + _preis(a, 0.8)
		"gruppe": var v := 12.0 if ult else 1.2 if g else 5.0; a["segen"] = {"schild": v, "heil": 2.0 if ult else 0.25 if g else 1.0}; return "Jeder erfolgreiche Einsatz heilt die Gruppe in der Nähe und gibt ihr einen Schild über %s %% Leben. " % Texts.zahl(v) + _preis(a, 0.8)
		"raub": a["saugt"] = 8.0 if ult or k == "zone" or k == "kette" else 14.0; return "%s des Schadens heilen dich. " % _p(a.saugt) + _preis(a, 0.85)
		"schild": a["panzer"] = float(a.get("panzer", 0.0)) + (20.0 if ult else 1.5 if g else 8.0); return "Trifft der Angriff, bekommst du einen Schild über %s %% deines Lebens. " % Texts.zahl(a.panzer) + _preis(a, 0.85)
		"drei": a["drei"] = true; a.radius = float(a.radius) * 0.78; return "Drei kleinere Flächen nebeneinander statt einer. Radius −22 %. " + _preis(a, 0.8)
		"folgt":
			var mit: bool = a.id in MIT_MIR; a["folgt"] = "ich" if mit else "ziel"; a.t = float(a.t) * 1.15; if mit: a.reach = float(a.radius) * 0.95
			return ("Die Fläche entsteht um dich und wandert mit dir. " if mit else "Die Fläche heftet sich an das Ziel und wandert mit ihm. ") + "Dauer +15 %. " + _preis(a, 0.82)
		"knall": var r := clampf(float(a.get("radius", 0.0)) * 1.25, 3.2 if not ult else 5.0, 8.5); a["knall"] = {"dmg": s * 0.6 * u, "r": r, "push": 5.0, "nach": 0.0 if k == "zone" and float(a.get("t", 0.4)) > 0.5 else 0.4}; return "Endet mit einer Druckwelle über %s m, die %s des Schadens macht und Gegner fortschleudert. " % [Texts.zahl(r), _p(60.0 * u)] + _preis(a, 0.78)
		"frei":
			var t: Dictionary = a.get("tod", {}); if a.has("cost"): t["kraft"] = float(a.cost) * 1.2
			else: t["cd"] = float(a.cd) * (0.4 if ult else 2.0)
			a["tod"] = t; return ("Stirbt ein Gegner daran, kehrt der ganze Atem zurück." if a.has("cost") else "Stirbt ein Gegner daran, sinkt die Abklingzeit um 40 %." if ult else "Stirbt ein Gegner daran, ist die Fähigkeit sofort wieder bereit.") + _teurer(a, 1.2)
		"wucht": var p := 1.35 if ult else 1.5; _kette(a, "dmg", p); _kette(a, "poise", 1.6); _kette(a, "speed", 0.62 if g else 0.7); _kette(a, "vel", 0.8); return "Holt viel länger aus und trifft mit +%s Schaden und +60 %% Haltungsschaden." % _p((p - 1.0) * 100.0) + _teurer(a, 1.25)
	return ""

static func _schwaecher(a: Dictionary, p: float) -> String:
	for q: String in ["heil", "schild", "kraft"]: if a.has(q): a[q] = float(a[q]) * p
	if a.has("buff"): for m: String in a.buff.mods: a.buff.mods[m] = float(a.buff.mods[m]) * p
	if a.kind == "taunt": a["wehr"] = float(a.get("wehr", 6.0)) * p
	return ("Alle übrigen Werte" if p < 1.0 else "Alle Werte") + (" −" if p < 1.0 else " +") + _p(absf(1.0 - p) * 100.0) + "."
static func _um_still(a: Dictionary, m: String, f: float) -> String:
	var ult: bool = a.has("ult"); var ende: float = a.buff.t if a.has("buff") else float(a.get("wehr", 6.0)) if a.kind == "taunt" else 0.5
	match m:
		"gruppe":
			if a.kind == "taunt": var p := _schwaecher(a, 0.75); a["segen"] = {"schild": 20.0 if ult else 9.0}; return "Auch die übrige Gruppe erhält einen Schild über %s Leben. " % _p(a.segen.schild) + p
			var einer: bool = a.get("wen", "") == "einer"; a["wen"] = "gruppe"; return "Wirkt auf die ganze Gruppe statt auf %s. " % ("eine Figur" if einer else "dich allein") + _schwaecher(a, 0.42 if einer else 0.55)
		"echo": var p := _schwaecher(a, 0.78); a["echo"] = {"f": 0.65, "nach": 3.0}; return "%s nach 3 s noch einmal mit 65 %%. " % ("Heilung und Schild kommen" if a.has("heil") and a.has("schild") else "Die Heilung kommt" if a.has("heil") else "Der Schild kommt" if a.has("schild") else "Die Kraft kommt") + p
		"feld": var h := (float(a.heil) * 0.6 if a.has("heil") else 2.6) / takte(5.0, 0.5); var p := _schwaecher(a, 0.8); a["feld"] = {"heil": h, "r": 3.4, "t": 5.0}; return "Zu deinen Füßen bleibt 5 s lang ein Lichtfeld, das Verbündete heilt. " + p
		"knall": var p := _schwaecher(a, 0.8); a["knall"] = {"dmg": (4.5 if ult else 2.2) * f, "r": 6.0 if ult else 4.0, "push": 6.0, "nach": ende}; return ("Endet nach %s s mit einer Druckwelle um dich. " % Texts.zahl(ende) if ende > 1.0 else "Dazu geht eine Druckwelle von dir aus. ") + p
		"schild": var p := _schwaecher(a, 0.75); var v := 20.0 if ult else 9.0; a["schild"] = float(a.get("schild", 0.0)) + v; return "Gibt zusätzlich einen Schild über %s Leben. " % _p(v) + p
		"raub": var p := _schwaecher(a, 0.8); a.buff.mods["lebensraub"] = float(a.buff.mods.get("lebensraub", 0.0)) + 4.0; return "Wer davon gestärkt ist, heilt sich mit 4 % seines Schadens. " + p
		"frei": var p := _schwaecher(a, 0.75); a["laedt"] = float(a.get("laedt", 0.0)) + 3.0; return "Laufende Abklingzeiten der Begünstigten sinken sofort um 3 s. " + p
		"wucht":
			if a.has("buff"): var p := 1.5 if ult else 1.7; _schwaecher(a, p); a.buff.t = float(a.buff.t) * 0.5; return "Kurz und heftig: Alle Werte +%s, aber nur halb so lange." % _p((p - 1.0) * 100.0) + _teurer(a, 1.1)
			return "Ein einziger, viel stärkerer Einsatz. " + _schwaecher(a, 1.6) + _teurer(a, 1.4)
		"starre": var p := _schwaecher(a, 0.78); a["bann"] = [minf(float(a.reach), 8.0), 1.6]; return "Gegner im Umkreis können sich 1,6 s lang nicht vom Fleck rühren. " + p
		"sog": var p := _schwaecher(a, 0.8); a["zieht"] = float(a.reach); return "Reißt alle Gegner in Reichweite zu dir. " + p
		"folgt":
			var gut: bool = a.has("heil"); var p := _schwaecher(a, 0.8); var q := _lache(a); a["feld"] = {"r": 4.0 if gut else 2.8, "t": ende, "folgt": "ich"}; a.feld["heil" if gut else "dmg"] = 0.3 if gut else 0.28 * f; if not gut and not q.is_empty(): a.feld["status"] = q
			return ("Ein Feld wandert mit dir und heilt Verbündete darin weiter. " if gut else "Ein Feld wandert mit dir und schadet Gegnern in deiner Nähe. ") + p
	return ""

## Beschreibung eines Knotens fuer die Faehigkeit a (fertig gerechnet, ohne Umwandlung)
static func text(k: Dictionary, a: Dictionary) -> String:
	if k.has("um"): return _um(a.duplicate(true), k.um, 1.0)
	var v: Variant = k.wert; var pr := func(n: String) -> String: return "%s %s %%" % [n, Texts._vz(float(v))]
	match k.bau:
		"dmg": return pr.call("Schaden dieser Fähigkeit")
		"poise": return pr.call("Haltungsschaden")
		"speed": return pr.call("Tempo der Ausführung")
		"cost": return pr.call("Atemkosten")
		"cd": return pr.call("Abklingzeit")
		"gain": return pr.call("Atemgewinn je Treffer")
		"reach": return pr.call("Reichweite")
		"arc": return "Bogen +%d Grad, Reichweite +8 %%" % v
		"far": return "Vorstoß +%d %%, Reichweite +8 %%" % v
		"radius": return pr.call("Radius")
		"breite": return pr.call("Breite der Bahn")
		"status": return pr.call("Dauer von „%s“" % Texts.STATUS[a.status[0]])
		"krit": return "Kritische Treffer +%d %%-Punkte" % v
		"n": return "Ein Geschoss mehr" + (", jedes mit %d %% Schaden" % roundi(122.0 * int(a.get("n", 1)) / (int(a.get("n", 1)) + 1.0)) if int(a.get("n", 1)) < 5 else "")
		"sprung": return "Ein Sprung mehr"
		"t": return pr.call("Dauer der Fläche")
		"takt": return "Die Fläche wirkt %d %% öfter" % roundi(100.0 / (1.0 + float(v) / 100.0) - 100.0)
		"zug": return pr.call("Stärke des Sogs")
		"push": return pr.call("Rückstoß")
		"raub": return pr.call("Geraubtes Leben")
		"heil": return pr.call("Heilung")
		"schild": return pr.call("Stärke des Schilds")
		"buff_t": return pr.call("Dauer der Stärkung")
		"buff_m": return pr.call("Werte der Stärkung")
		"wehr": return pr.call("Dauer des Schadensschutzes")
		"kraft": return "Gibt jedem Begünstigten zusätzlich %d Atem" % v
		"opfer": return pr.call("Eigenes Lebensopfer")
		"wecken": return "Geweckte stehen mit %d %% mehr Leben auf" % v
		"heil_neu": return "Heilt zusätzlich ein wenig"
		"schild_neu": return "Gibt zusätzlich einen Schild über %d %% Leben" % v
		"rein": return "Nimmt Begünstigten alle schädlichen Zustände und Fesseln"
		"laedt": return "Laufende Abklingzeiten der Begünstigten sinken um %s s" % Texts.zahl(v)
		"panzer": return "Nach einem Treffer schützt dich ein Schild über %d %% Leben" % v
		"gegen": return Texts.gegen(v)
		"status2": return "Getroffene sind zusätzlich %s s lang %s" % [Texts.zahl(v[1]), Texts.STATUS[v[0]]]
		"tod": return "Stirbt ein Gegner daran: " + _beute(v)
		"menge": return "Trifft ein Schlag drei oder mehr Gegner: " + _beute({"kraft": v} if a.has("grund") else {"kraft": roundf(float(a.cost) * float(v))} if a.has("cost") else {"cd": snappedf(float(a.cd) * float(v), 0.1)})
		"nach": return "Nach einem Treffer %s s lang: %s" % [Texts.zahl(v.t), ", ".join(Texts.mods(v.mods))]
		"dazu": return "Gibt außerdem: " + ", ".join(Texts.mods(v.mods)) + ("" if a.has("buff") else " für %s s" % Texts.zahl(v.t))
	return ""
static func _beute(v: Dictionary) -> String: return "+%d Atem" % roundi(v.kraft) if v.has("kraft") else "heilt dich um %s %% Leben" % Texts.zahl(v.heil) if v.has("heil") else "Abklingzeit −%s s" % Texts.zahl(v.cd)
