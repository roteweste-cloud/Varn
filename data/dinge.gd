extends RefCounted
## Alle Gegenstaende als Daten: Grundtypen in Linien, Zusatzwerte, Buerden, Einzelstuecke. Die Regeln dazu stehen in Items.
## Linie: Platz, Typ, Haende, Streuung des Waffenschadens oder Ruestungsspannen je Stufe, Eigenheit je Stufe, dann Stuecke [Name, Genus, Stufe, Bild]. Ohne Bild gilt der eigene Name.
const LINIEN := {
	# Waffen, eine Hand
	"klinge": {"slot": "waffe", "typ": "klinge", "haende": 1, "streu": 0.25, "eigen": {"angriff_tempo": [2, 2, 3, 3, 4]}, "dinge": [["Deichschwert", "n", 1], ["Bergersäbel", "m", 2], ["Lotsenklinge", "f", 3], ["Hafenmeisterdegen", "m", 4, "hafenmeisterdegen"], ["Glockenstahlklinge", "f", 5, "hafenmeisterdegen"]]},
	"kurzklinge": {"slot": "waffe", "typ": "kurzklinge", "haende": 1, "streu": 0.25, "eigen": {"tempo": [1, 2, 2, 3, 3]}, "dinge": [["Netzmesser", "n", 1, "kappmesser"], ["Kappmesser", "n", 2], ["Bootsmannsdegen", "m", 3, "enterdegen"], ["Enterdegen", "m", 4], ["Flutschneide", "f", 5]]},
	"dolch": {"slot": "waffe", "typ": "dolch", "haende": 1, "streu": 0.2, "eigen": {"krit": [2, 2, 3, 3, 4]}, "dinge": [["Muschelmesser", "n", 1], ["Schmugglerdolch", "m", 2, "schmugglerdolche"], ["Ausbeiner", "m", 3], ["Perlenstecher", "m", 4], ["Salzzahn", "m", 5, "perlenstecher"]]},
	"kurzstab": {"slot": "waffe", "typ": "kurzstab", "haende": 1, "streu": 0.25, "eigen": {"abkling": [2, 2, 3, 3, 4]}, "dinge": [["Kerzenhalter", "m", 1], ["Taktstock", "m", 2, "kerzenhalter"], ["Tintenstab", "m", 3, "korallenstab"], ["Korallenstab", "m", 4], ["Klöppelstab", "m", 5]]},
	"axt": {"slot": "waffe", "typ": "axt", "haende": 1, "streu": 0.4, "eigen": {"haltungsschaden": [4, 5, 6, 8, 10]}, "dinge": [["Entermesserbeil", "n", 1], ["Plankenaxt", "f", 2], ["Kielbeil", "n", 3], ["Bugspalter", "m", 4], ["Wrackaxt", "f", 5, "bugspalter"]]},
	"wurfspeer": {"slot": "waffe", "typ": "wurfspeer", "haende": 1, "streu": 0.3, "eigen": {"krit": [1, 1, 2, 2, 3]}, "dinge": [["Aalstecher", "m", 1], ["Wurfspieß", "m", 2, "aalstecher"], ["Robbenspeer", "m", 3], ["Bootshaken", "m", 4, "robbenspeer"], ["Springflutspeer", "m", 5]]},
	# Waffen, zwei Haende
	"grossklinge": {"slot": "waffe", "typ": "klinge", "haende": 2, "streu": 0.3, "eigen": {"flaeche": [3, 4, 5, 6, 8]}, "dinge": [["Buhnenschwert", "n", 1], ["Rahenhauer", "m", 2, "buhnenschwert"], ["Sturmflutschwert", "n", 3], ["Kielspalter", "m", 4, "sturmflutschwert"], ["Domglockenschwert", "n", 5]]},
	"grossaxt": {"slot": "waffe", "typ": "axt", "haende": 2, "streu": 0.45, "eigen": {"haltungsschaden": [7, 9, 11, 14, 18], "angriff_tempo": [-2, -2, -3, -3, -4]}, "dinge": [["Zimmermannsaxt", "f", 1], ["Rammaxt", "f", 2, "zimmermannsaxt"], ["Deckräumer", "m", 3, "ankeraxt"], ["Ankeraxt", "f", 4], ["Sturmglockenaxt", "f", 5]]},
	"stab": {"slot": "waffe", "typ": "stab", "haende": 2, "streu": 0.3, "eigen": {"zauber": [2, 3, 4, 5, 6]}, "dinge": [["Treibholzstab", "m", 1], ["Mastsplitter", "m", 2], ["Lotstab", "m", 3], ["Walbeinstab", "m", 4], ["Leuchtturmstab", "m", 5]]},
	"harpune": {"slot": "waffe", "typ": "harpune", "haende": 2, "streu": 0.35, "eigen": {"reichweite": [4, 5, 6, 8, 10]}, "dinge": [["Stecheisen", "n", 1], ["Walharpune", "f", 2], ["Aalspeer", "m", 3], ["Dreizack", "m", 4], ["Tiefseeharpune", "f", 5]]},
	# Nebenhand
	"schild": {"slot": "nebenhand", "typ": "schild", "ruest": [[4, 6], [5, 7], [7, 9], [9, 12], [11, 14]], "eigen": {"block": [6, 7, 8, 9, 11]}, "dinge": [["Fassdeckel", "m", 1], ["Lukendeckel", "m", 2, "fassdeckel"], ["Bordwandschild", "m", 3, "muschelschild"], ["Muschelschild", "m", 4], ["Deichtorschild", "m", 5]]},
	"fokus": {"slot": "nebenhand", "typ": "fokus", "eigen": {"zauber": [3, 4, 5, 6, 8]}, "dinge": [["Seeglas", "n", 1], ["Lotsenkompass", "m", 2, "seeglas"], ["Quecksilberlot", "n", 3, "sturmglas"], ["Sturmglas", "n", 4], ["Gezeitenuhr", "f", 5]]},
	"laterne": {"slot": "nebenhand", "typ": "laterne", "eigen": {"heilung": [4, 5, 6, 8, 10], "zauber": [1, 1, 2, 2, 3]}, "dinge": [["Talglaterne", "f", 1], ["Handlaterne", "f", 2, "talglaterne"], ["Blendlaterne", "f", 3], ["Totenlaterne", "f", 4, "blendlaterne"], ["Leuchtfeuerlaterne", "f", 5]]},
	"netz": {"slot": "nebenhand", "typ": "netz", "eigen": {"netzhalt": [8, 10, 12, 15, 19]}, "dinge": [["Krabbennetz", "n", 1], ["Heringsnetz", "n", 2, "krabbennetz"], ["Stellnetz", "n", 3], ["Schleppnetz", "n", 4, "stellnetz"], ["Silbernetz", "n", 5]]},
	# Ruestung
	"muetze": {"slot": "helm", "ruest": [[1, 2], [2, 3], [2, 4], [3, 5], [4, 6]], "eigen": {"gewinn": [2, 2, 3, 3, 4]}, "dinge": [["Südwester", "m", 1], ["Teerhut", "m", 2, "suedwester"], ["Lotsenmütze", "f", 3], ["Steuermannsmütze", "f", 4, "lotsenmuetze"], ["Kapitänshut", "m", 5]]},
	"helm": {"slot": "helm", "ruest": [[2, 4], [3, 5], [4, 6], [5, 8], [7, 10]], "eigen": {"haltung_p": [3, 4, 5, 6, 8]}, "dinge": [["Kesselhaube", "f", 1], ["Beckenhaube", "f", 2, "kesselhaube"], ["Muschelhelm", "m", 3], ["Rochenhelm", "m", 4, "muschelhelm"], ["Glockenhelm", "m", 5]]},
	"leder": {"slot": "ruestung", "ruest": [[4, 7], [5, 8], [7, 10], [9, 12], [11, 15]], "eigen": {"tempo": [1, 1, 2, 2, 3]}, "dinge": [["Ölzeug", "n", 1], ["Teerleder", "n", 2], ["Robbenlederrock", "m", 3, "haihautwams"], ["Haihautwams", "n", 4], ["Nebelkoller", "n", 5]]},
	"panzer": {"slot": "ruestung", "ruest": [[7, 10], [9, 12], [11, 15], [14, 18], [17, 22]], "eigen": {"haltung_p": [4, 5, 6, 8, 10], "tempo": [-2, -2, -3, -3, -4]}, "dinge": [["Korkpanzer", "m", 1], ["Kettenwams", "n", 2], ["Schuppenrock", "m", 3], ["Deichwachtharnisch", "m", 4, "glockenharnisch"], ["Glockenharnisch", "m", 5]]},
	"umhang": {"slot": "umhang", "ruest": [[1, 2], [1, 3], [2, 3], [2, 4], [3, 4]], "eigen": {"entgehen": [1, 1.5, 2, 2.5, 3]}, "dinge": [["Segeltuchumhang", "m", 1], ["Schifferumhang", "m", 2, "segeltuchumhang"], ["Lotsenmantel", "m", 3], ["Robbenfellmantel", "m", 4, "lotsenmantel"], ["Nebelmantel", "m", 5]]},
	"handschuhe": {"slot": "handschuhe", "ruest": [[1, 1], [1, 2], [1, 3], [2, 3], [2, 4]], "eigen": {"angriff_tempo": [1, 2, 2, 3, 3]}, "dinge": [["Strickhandschuhe", "p", 1], ["Seilerhandschuhe", "p", 2, "strickhandschuhe"], ["Netzhandschuhe", "p", 3], ["Aalhauthandschuhe", "p", 4, "netzhandschuhe"], ["Perlentaucherhandschuhe", "p", 5]]},
	"faeuste": {"slot": "handschuhe", "ruest": [[1, 2], [1, 3], [2, 4], [3, 5], [4, 6]], "eigen": {"haltungsschaden": [2, 3, 4, 5, 6]}, "dinge": [["Lederfäustlinge", "p", 1], ["Enterhandschuhe", "p", 2, "lederfaeustlinge"], ["Kettenhandschuhe", "p", 3], ["Krebsscheren", "p", 4, "kettenhandschuhe"], ["Bronzefäuste", "p", 5]]},
	"guertel": {"slot": "guertel", "ruest": [[1, 1], [1, 2], [1, 3], [2, 3], [2, 4]], "eigen": {"leben": [5, 7, 9, 12, 15]}, "dinge": [["Taugürtel", "m", 1], ["Werkzeuggürtel", "m", 2, "tauguertel"], ["Lotsengürtel", "m", 3], ["Haihautgürtel", "m", 4, "lotsenguertel"], ["Glockenseil", "n", 5]]},
	"stiefel": {"slot": "stiefel", "ruest": [[1, 2], [1, 3], [2, 4], [3, 5], [4, 6]], "eigen": {"tempo": [1, 1, 2, 2, 3]}, "dinge": [["Wattstiefel", "p", 1], ["Schlickläufer", "p", 2], ["Seestiefel", "p", 3], ["Deichgängerstiefel", "p", 4, "flutstiefel"], ["Flutstiefel", "p", 5]]},
	# Schmuck und Relikte: jedes Stueck mit eigener Eigenheit
	"muschelkette": {"slot": "amulett", "eigen": {"leben": [6, 8, 10, 13, 17]}, "dinge": [["Muschelkette", "f", 1], ["Austernkette", "f", 3, "muschelkette"]]},
	"tropfen": {"slot": "amulett", "eigen": {"zauber": [2, 3, 4, 5, 6]}, "dinge": [["Bernsteintropfen", "m", 1]]},
	"pfeife": {"slot": "amulett", "eigen": {"gewinn": [3, 4, 5, 6, 8]}, "dinge": [["Lotsenpfeife", "f", 2]]},
	"schnur": {"slot": "amulett", "eigen": {"haltung_p": [4, 5, 6, 8, 10]}, "dinge": [["Knotenschnur", "f", 2], ["Silberanker", "m", 4]]},
	"zahnkette": {"slot": "amulett", "eigen": {"kritschaden": [4, 6, 8, 10, 13]}, "dinge": [["Haizahnkette", "f", 4]]},
	"glockenamulett": {"slot": "amulett", "eigen": {"abkling": [2, 3, 4, 5, 6]}, "dinge": [["Glockenamulett", "n", 5]]},
	"salzring": {"slot": "ring", "eigen": {"leben": [4, 6, 8, 10, 13]}, "dinge": [["Salzring", "m", 1]]},
	"tauring": {"slot": "ring", "eigen": {"fund": [4, 5, 6, 8, 10]}, "dinge": [["Tauring", "m", 1]]},
	"bronzering": {"slot": "ring", "eigen": {"ruestung": [2, 3, 4, 5, 7]}, "dinge": [["Bronzering", "m", 2]]},
	"perlmuttring": {"slot": "ring", "eigen": {"gewinn": [2, 3, 4, 5, 6]}, "dinge": [["Perlmuttring", "m", 3]]},
	"bernsteinring": {"slot": "ring", "eigen": {"zauber": [2, 2, 3, 4, 5]}, "dinge": [["Bernsteinring", "m", 3]]},
	"siegelring": {"slot": "ring", "eigen": {"krit": [1, 1, 2, 2, 3]}, "dinge": [["Siegelring", "m", 4]]},
	"korallenring": {"slot": "ring", "eigen": {"regen": [0.1, 0.1, 0.2, 0.2, 0.3]}, "dinge": [["Korallenring", "m", 4]]},
	"gezeitenring": {"slot": "ring", "eigen": {"abkling": [2, 2, 3, 3, 4]}, "dinge": [["Gezeitenring", "m", 5]]},
	"kerzenstummel": {"slot": "relikt", "eigen": {"heilung": [4, 5, 6, 8, 10]}, "dinge": [["Kerzenstummel", "m", 1]]},
	"haifischzahn": {"slot": "relikt", "eigen": {"krit": [1, 1, 2, 2, 3]}, "dinge": [["Haifischzahn", "m", 1]]},
	"glockensplitter": {"slot": "relikt", "eigen": {"haltungsschaden": [4, 5, 6, 8, 10]}, "dinge": [["Glockensplitter", "m", 2]]},
	"taufmuenze": {"slot": "relikt", "eigen": {"schutz": [1, 1, 1.5, 2, 2.5]}, "dinge": [["Taufmünze", "f", 3]]},
	"flaschenpost": {"slot": "relikt", "eigen": {"trank": [6, 8, 10, 13, 17]}, "dinge": [["Flaschenpost", "f", 3]]},
	"knochenwuerfel": {"slot": "relikt", "eigen": {"glueck": [1, 1, 1, 1, 1], "schaden": [-3, -4, -5, -6, -8]}, "dinge": [["Knochenwürfel", "m", 4]]},
	"buddelschiff": {"slot": "relikt", "eigen": {"dauer": [4, 5, 6, 8, 10]}, "dinge": [["Buddelschiff", "n", 4]]},
	"sextant": {"slot": "relikt", "eigen": {"flaeche": [3, 4, 5, 6, 8]}, "dinge": [["Sextant", "m", 5]]},
}

## Zusatzwerte: [Art p/s, Wert, Name (Stamm des Beiworts oder Genitiv), Plaetze oder Waffentypen, Spannen der Stufen I bis V, Vorlage].
## Vorlage: "gegen" = Zustand, "bei" = Ausloeser, dessen Feld "feld" der gewuerfelte Wert fuellt, "regel" = Sonderregel.
const AFFIX := {
	"schaden": ["p", "schaden", "Hart", ["waffe", "ring", "handschuhe", "relikt"], [[2, 3], [3, 4], [4, 5], [5, 7], [7, 9]]],
	"grund": ["p", "grund", "Spitz", ["handschuhe", "ring", "amulett"], [[0.2, 0.3], [0.3, 0.5], [0.5, 0.7], [0.7, 0.9], [0.9, 1.2]]],
	"waffe": ["p", "waffe", "Geschliffen", ["waffe"], [[5, 8], [7, 10], [10, 14], [14, 18], [18, 24]]],
	"s_klinge": ["p", "s_klinge", "Schneidend", ["klinge", "kurzklinge", "dolch"], [[4, 6], [6, 8], [8, 10], [10, 12], [12, 15]]],
	"s_wucht": ["p", "s_wucht", "Wuchtig", ["axt"], [[4, 6], [6, 8], [8, 10], [10, 12], [12, 15]]],
	"s_wurf": ["p", "s_wurf", "Treffsicher", ["harpune", "wurfspeer"], [[4, 6], [6, 8], [8, 10], [10, 12], [12, 15]]],
	"s_feuer": ["p", "s_feuer", "Glühend", ["stab", "kurzstab", "fokus"], [[4, 6], [6, 8], [8, 10], [10, 12], [12, 15]]],
	"s_licht": ["p", "s_licht", "Leuchtend", ["stab", "kurzstab", "laterne"], [[4, 6], [6, 8], [8, 10], [10, 12], [12, 15]]],
	"s_wasser": ["p", "s_wasser", "Triefend", ["stab", "kurzstab", "fokus", "netz"], [[4, 6], [6, 8], [8, 10], [10, 12], [12, 15]]],
	"s_frost": ["p", "s_frost", "Frostig", ["stab", "kurzstab", "fokus"], [[4, 6], [6, 8], [8, 10], [10, 12], [12, 15]]],
	"zauber": ["p", "zauber", "Flüsternd", ["amulett", "ring", "helm", "relikt", "fokus", "laterne"], [[2, 3], [3, 4], [4, 5], [5, 6], [6, 8]]],
	"haltungsschaden": ["p", "haltungsschaden", "Rammend", ["klinge", "axt", "harpune", "handschuhe"], [[4, 7], [7, 10], [10, 14], [14, 18], [18, 24]]],
	"ruestung": ["p", "ruestung", "Beschlagen", ["ruestung", "helm", "stiefel", "handschuhe", "guertel", "umhang", "schild"], [[2, 3], [3, 4], [4, 5], [5, 7], [6, 9]]],
	"leben": ["p", "leben", "Zäh", ["helm", "ruestung", "guertel", "stiefel", "amulett", "umhang", "laterne", "relikt"], [[6, 10], [10, 14], [14, 19], [19, 25], [25, 32]]],
	"leben_p": ["p", "leben_p", "Stämmig", ["ruestung", "guertel"], [[2, 3], [3, 4], [4, 5], [5, 7], [7, 9]]],
	"haltung_p": ["p", "haltung_p", "Standfest", ["ruestung", "stiefel", "helm", "schild"], [[4, 6], [6, 8], [8, 11], [11, 14], [14, 18]]],
	"schutz": ["p", "schutz", "Behütet", ["ruestung", "umhang", "amulett", "schild"], [[1, 1.5], [1.5, 2], [2, 2.5], [2.5, 3.2], [3.2, 4]]],
	"dornen": ["p", "dornen", "Stachlig", ["ruestung", "schild", "handschuhe"], [[8, 12], [12, 18], [18, 26], [26, 34], [34, 45]]],
	"angriff_tempo": ["p", "angriff_tempo", "Flink", ["waffe", "handschuhe"], [[2, 3], [3, 4], [4, 6], [6, 8], [8, 10]]],
	"tempo": ["p", "tempo", "Leichtfüßig", ["stiefel"], [[2, 3], [3, 4], [4, 5], [5, 6], [6, 8]]],
	"block": ["p", "block", "Wachsam", ["schild"], [[2, 3], [3, 4], [4, 5], [5, 7], [7, 9]]],
	"zustand_schaden": ["p", "zustand_schaden", "Eitrig", ["waffe", "handschuhe", "relikt"], [[4, 6], [6, 9], [9, 12], [12, 16], [16, 22]]],
	"regen": ["p", "regen", "Genesend", ["guertel", "amulett", "ruestung", "ring"], [[0.1, 0.2], [0.2, 0.3], [0.3, 0.4], [0.4, 0.5], [0.5, 0.7]]],
	"reichweite": ["p", "reichweite", "Weitreichend", ["harpune", "wurfspeer", "stab", "kurzstab", "netz"], [[3, 5], [5, 7], [7, 9], [9, 11], [11, 14]]],
	"entgehen": ["p", "entgehen", "Neblig", ["umhang", "stiefel"], [[1, 1.5], [1.5, 2], [2, 3], [3, 4], [4, 5]]],
	"gold": ["p", "gold", "Habgierig", ["guertel", "handschuhe", "ring"], [[6, 10], [10, 15], [15, 20], [20, 26], [26, 35]]],
	"krit": ["s", "krit", "des scharfen Blicks", ["helm", "waffe", "amulett", "ring"], [[1, 1], [1, 2], [2, 3], [3, 4], [4, 5]]],
	"kritschaden": ["s", "kritschaden", "der Wunden", ["waffe", "handschuhe", "ring"], [[5, 7], [7, 10], [10, 14], [14, 18], [18, 24]]],
	"lebensraub": ["s", "lebensraub", "des Blutegels", ["waffe", "ring"], [[0.4, 0.6], [0.6, 0.8], [0.8, 1.1], [1.1, 1.4], [1.4, 1.8]]],
	"abkling": ["s", "abkling", "der Stunden", ["helm", "amulett", "relikt", "stiefel", "fokus", "laterne"], [[2, 3], [3, 4], [4, 5], [5, 6], [6, 8]]],
	"gewinn": ["s", "gewinn", "der Brandung", ["amulett", "relikt", "helm", "fokus"], [[3, 4], [4, 6], [6, 8], [8, 10], [10, 13]]],
	"kosten": ["s", "kosten", "der Sparsamen", ["guertel", "relikt", "amulett"], [[2, 3], [3, 4], [4, 5], [5, 6], [6, 8]]],
	"flaeche": ["s", "flaeche", "der Weite", ["relikt", "waffe", "netz"], [[3, 4], [4, 5], [5, 7], [7, 9], [9, 12]]],
	"dauer": ["s", "dauer", "der langen Nacht", ["relikt", "umhang", "laterne"], [[4, 6], [6, 8], [8, 10], [10, 13], [13, 17]]],
	"heilung": ["s", "heilung", "der Pflege", ["relikt", "ring", "laterne", "stab", "kurzstab"], [[4, 6], [6, 8], [8, 11], [11, 14], [14, 18]]],
	"fund": ["s", "fund", "der Berger", ["ring", "stiefel", "guertel"], [[4, 6], [6, 8], [8, 11], [11, 14], [14, 18]]],
	"kraft": ["s", "kraft", "der Stärke", ["ring", "ruestung", "handschuhe"], [[1, 1], [1, 1], [1, 1], [1, 2], [2, 2]]],
	"gewandt": ["s", "gewandt", "der Katze", ["ring", "stiefel", "handschuhe"], [[1, 1], [1, 1], [1, 1], [1, 2], [2, 2]]],
	"geist": ["s", "geist", "der Gelehrten", ["ring", "amulett", "helm", "fokus"], [[1, 1], [1, 1], [1, 1], [1, 2], [2, 2]]],
	"zaeh": ["s", "zaeh", "der Ausdauer", ["ring", "ruestung", "guertel"], [[1, 1], [1, 1], [1, 1], [1, 2], [2, 2]]],
	"gespuer": ["s", "gespuer", "der Ahnung", ["ring", "relikt", "umhang"], [[1, 1], [1, 1], [1, 1], [1, 2], [2, 2]]],
	"abwehr": ["s", "abwehr", "der Wetterfesten", ["umhang", "helm", "stiefel"], [[5, 8], [8, 11], [11, 15], [15, 19], [19, 25]]],
	"kraftfluss": ["s", "kraftfluss", "der Strömung", ["amulett", "ring", "relikt"], [[0.3, 0.4], [0.4, 0.6], [0.6, 0.8], [0.8, 1.0], [1.0, 1.3]]],
	"trank": ["s", "trank", "des Schankwirts", ["guertel", "relikt"], [[8, 11], [11, 15], [15, 20], [20, 26], [26, 35]]],
	"netzhalt": ["s", "netzhalt", "der Fischer", ["netz", "harpune", "wurfspeer"], [[6, 9], [9, 12], [12, 16], [16, 21], [21, 28]]],
	"gegen_nass": ["s", "gegen_nass", "des Regens", ["waffe", "relikt"], [[5, 7], [7, 9], [9, 12], [12, 16], [16, 20]], {"gegen": "nass"}],
	"gegen_brand": ["s", "gegen_brand", "der Asche", ["waffe", "relikt"], [[5, 7], [7, 9], [9, 12], [12, 16], [16, 20]], {"gegen": "brand"}],
	"gegen_netz": ["s", "gegen_netz", "der Reuse", ["waffe", "netz"], [[5, 7], [7, 9], [9, 12], [12, 16], [16, 20]], {"gegen": "netz"}],
	"gegen_gebrochen": ["s", "gegen_gebrochen", "der Abwracker", ["waffe", "handschuhe"], [[5, 7], [7, 9], [9, 12], [12, 16], [16, 20]], {"gegen": "gebrochen"}],
	"gegen_wund": ["s", "gegen_wund", "des Gnadenstoßes", ["waffe", "relikt", "ring"], [[5, 7], [7, 9], [9, 12], [12, 16], [16, 20]], {"gegen": "wund"}],
	"gegen_fern": ["s", "gegen_fern", "des Ausgucks", ["harpune", "wurfspeer", "stab", "kurzstab", "helm"], [[4, 5], [5, 7], [7, 9], [9, 12], [12, 15]], {"gegen": "fern"}],
	"toetung_heil": ["s", "toetung_heil", "des Leichenschmauses", ["waffe", "guertel", "relikt"], [[1, 1.5], [1.5, 2], [2, 2.5], [2.5, 3], [3, 4]], {"bei": {"bei": "toetung"}, "feld": "heil"}],
	"toetung_kraft": ["s", "toetung_kraft", "der Zöllner", ["waffe", "amulett", "helm"], [[3, 4], [4, 5], [5, 7], [7, 9], [9, 12]], {"bei": {"bei": "toetung"}, "feld": "kraft"}],
	"krit_blutung": ["s", "krit_blutung", "der offenen Wunde", ["waffe", "handschuhe"], [[15, 20], [20, 27], [27, 35], [35, 45], [45, 60]], {"bei": {"bei": "krit", "status": ["blutung", 4.0]}, "feld": "chance"}],
	"treffer_nass": ["s", "treffer_nass", "der Gischt", ["waffe", "netz"], [[4, 6], [6, 8], [8, 11], [11, 14], [14, 18]], {"bei": {"bei": "treffer", "status": ["nass", 4.0]}, "feld": "chance"}],
	"rolle_feuer": ["s", "rolle_feuer", "der Brandspur", ["stiefel", "umhang"], [[8, 11], [11, 15], [15, 19], [19, 24], [24, 30]], {"bei": {"bei": "rolle", "lache": {"t": 2.6, "r": 1.4, "tag": "feuer", "status": ["brand", 2.0]}}, "feld": "lache"}],
	"getroffen_schild": ["s", "getroffen_schild", "des Wellenbrechers", ["ruestung", "umhang", "guertel", "schild"], [[4, 5], [5, 7], [7, 9], [9, 11], [11, 14]], {"bei": {"bei": "getroffen", "icd": 10.0}, "feld": "schild"}],
	"trank_gruppe": ["s", "trank_gruppe", "der letzten Runde", ["guertel", "relikt"], [[1, 1], [1, 1], [1, 1], [1, 1], [1, 1]], {"regel": "trank_gruppe"}],
	"trank_rausch": ["s", "trank_rausch", "des Grogs", ["guertel", "amulett"], [[8, 11], [11, 14], [14, 18], [18, 23], [23, 30]], {"bei": {"bei": "trank", "buff": {"t": 8.0, "mods": {"schaden": 0}}}, "feld": "buff"}],
	"block_welle": ["s", "block_welle", "des Gegenschlags", ["schild"], [[25, 35], [35, 45], [45, 60], [60, 75], [75, 95]], {"bei": {"bei": "block", "icd": 3.0, "welle": {"r": 2.8}}, "feld": "welle"}],
}

## Buerden: [Beiwort, Plaetze, Vorteil (Wert oder Vorlage aus AFFIX/BUERDEN_X), Spannen, Nachteil, Spannen (Betrag)]. Der Vorteil ist etwa doppelt so stark wie sonst.
const BUERDEN := {
	"gierig": ["Gierig", ["waffe", "ring", "amulett"], "schaden", [[5, 7], [7, 9], [9, 12], [11, 14], [14, 18]], "schutz", [[2, 3], [3, 4], [4, 5], [5, 6], [6, 8]]],
	"zerbrechlich": ["Zerbrechlich", ["waffe", "amulett", "relikt", "ring"], "kritschaden", [[12, 16], [16, 21], [21, 28], [28, 36], [36, 48]], "ruestung", [[4, 6], [6, 8], [8, 11], [11, 14], [14, 18]]],
	"bleiern": ["Bleiern", ["ruestung", "stiefel", "helm", "schild"], "ruestung", [[5, 7], [7, 9], [9, 12], [12, 15], [15, 19]], "tempo", [[2, 3], [3, 4], [4, 5], [5, 6], [6, 7]]],
	"fiebrig": ["Fiebrig", ["waffe", "handschuhe"], "angriff_tempo", [[5, 6], [6, 8], [8, 10], [10, 13], [13, 16]], "leben_p", [[3, 4], [4, 5], [5, 6], [6, 8], [8, 10]]],
	"verwuenscht": ["Verwünscht", ["helm", "amulett", "relikt", "fokus"], "abkling", [[5, 7], [7, 9], [9, 12], [12, 15], [15, 19]], "gewinn", [[6, 8], [8, 11], [11, 15], [15, 20], [20, 25]]],
	"betrunken": ["Betrunken", ["guertel", "relikt"], "trank", [[22, 28], [28, 36], [36, 46], [46, 58], [58, 75]], "krit", [[1, 2], [2, 2], [2, 3], [3, 4], [4, 5]]],
	"ertrunken": ["Ertrunken", ["waffe", "relikt", "netz"], "gegen_nass", [[11, 14], [14, 18], [18, 23], [23, 29], [29, 36]], "heilung_selbst", [[8, 10], [10, 13], [13, 16], [16, 20], [20, 26]]],
	"schreckhaft": ["Schreckhaft", ["stiefel", "umhang"], "rollen", [[1, 1], [1, 1], [1, 1], [1, 1], [1, 1]], "haltung_p", [[24, 30], [21, 26], [18, 23], [15, 20], [12, 17]]],
	"schartig": ["Schartig", ["waffe"], "waffe", [[24, 30], [28, 34], [32, 38], [37, 44], [43, 52]], "glueck", [[1, 1], [1, 1], [1, 1], [1, 1], [1, 1]]],
	"stur": ["Stur", ["ruestung", "helm", "stiefel"], "haltung_p", [[14, 18], [18, 24], [24, 31], [31, 39], [39, 50]], "rollen", [[1, 1], [1, 1], [1, 1], [1, 1], [1, 1]]],
	"droehnend": ["Dröhnend", ["relikt", "waffe"], "flaeche", [[6, 8], [8, 11], [11, 14], [14, 18], [18, 24]], "abwehr", [[12, 16], [16, 20], [20, 25], [25, 32], [32, 40]]],
	"durstig": ["Durstig", ["waffe", "ring", "handschuhe"], "lebensraub", [[1.0, 1.3], [1.3, 1.7], [1.7, 2.2], [2.2, 2.8], [2.8, 3.6]], "kraftfluss", [[0.3, 0.4], [0.4, 0.6], [0.6, 0.8], [0.8, 1.0], [1.0, 1.3]]],
	"blutig": ["Blutig", ["waffe", "amulett", "guertel"], "blutpreis", [[1, 1], [1, 1], [1, 1], [1, 1], [1, 1]], "leben", [[8, 12], [12, 16], [16, 22], [22, 30], [30, 38]]],
	"launisch": ["Launisch", ["ring", "amulett", "relikt"], "glueck", [[1, 1], [1, 1], [1, 1], [1, 1], [1, 1]], "schaden", [[4, 5], [4, 5], [5, 6], [6, 7], [7, 9]]],
}
## Vorlagen, die nur zusammen mit einer Buerde vorkommen
const BUERDEN_X := {"blutpreis": {"regel": "blut_statt_kraft"}}

## Einzelstuecke: [Name, Platz, Typ, Haende, Stufe, Waffenschaden oder Ruestung, Werte, Zusatz, Spruch]
const EINZEL := {
	"zollhaken": ["Der Zollhaken", "waffe", "klinge", 1, 3, [7, 11], {"s_klinge": 15, "kritschaden": 15}, {"bei": [{"bei": "krit", "chance": 0.5, "status": ["blutung", 5.0]}]}, "Nahm von jedem etwas."],
	"siebenschlag": ["Siebenschlag", "waffe", "klinge", 2, 4, [8, 15], {"s_wucht": 20, "angriff_tempo": -8}, {"bei": [{"bei": "kombo_ende", "icd": 2.0, "welle": {"dmg": 0.9, "r": 3.4, "farbe": Color(1.0, 0.7, 0.35)}}]}, "Klingt nach, auch wenn niemand läutet."],
	"schuldschein": ["Schuldschein", "waffe", "dolch", 1, 3, [7, 10], {"krit": 6, "s_fluch": 20}, {"bei": [{"bei": "krit", "icd": 2.0, "status": ["mark", 5.0]}]}, "Die Unterschrift ist noch feucht."],
	"witwenmacher": ["Heddas Pfand", "waffe", "axt", 1, 4, [6, 14], {"haltungsschaden": 20, "leben_p": 8}, {"bei": [{"bei": "bruch", "schild": 15}]}, "Dreimal versetzt, dreimal zurückgeholt."],
	"mutters_eisen": ["Mutters Eisen", "waffe", "harpune", 2, 3, [6, 13], {"s_wurf": 15, "geschosse": 1}, {}, "Sefkas Initialen, in einer älteren Handschrift."],
	"lotsenlicht": ["Lotsenlicht", "waffe", "stab", 2, 3, [7, 12], {"heilung": 20, "s_licht": 20, "s_feuer": 12}, {"bei": [{"bei": "toetung", "heil": 3, "wen": "gruppe"}]}, "Brennt auch unter Wasser."],
	"senkblei": ["Senkblei", "waffe", "stab", 2, 3, [7, 12], {"s_wasser": 20, "s_frost": 20}, {"gegen": [["nass", 20]]}, "Zeigt immer nach unten. Meistens."],
	"seitenstich": ["Seitenstich", "waffe", "kurzklinge", 1, 3, [6, 11], {"angriff_tempo": 6, "tempo": 4}, {"bei": [{"bei": "rolle", "buff": {"t": 3.0, "mods": {"krit": 25}}}]}, "Kommt immer ungelegen."],
	"vorschlag": ["Der Vorschlag", "waffe", "axt", 2, 4, [6, 19], {"haltungsschaden": 35, "angriff_tempo": -10}, {"gegen": [["gebrochen", 25]]}, "Man kann ihn ablehnen. Aber nur einmal."],
	"abschiedsgruss": ["Abschiedsgruß", "waffe", "wurfspeer", 1, 3, [6, 11], {"s_wurf": 12, "reichweite": 10}, {"gegen": [["fern", 15]], "bei": [{"bei": "krit", "icd": 6.0, "status": ["netz", 1.5]}]}, "Von Herzen. Aus sicherer Entfernung."],
	"zeigestock": ["Der Zeigestock", "waffe", "kurzstab", 1, 3, [6, 10], {"zauber": 10, "abkling": 8}, {"bei": [{"bei": "treffer", "icd": 6.0, "status": ["mark", 4.0]}]}, "Hat schon auf Schlimmeres gezeigt."],
	"kirchentuer": ["Die Kirchentür", "nebenhand", "schild", 0, 3, 16, {"block": 14, "tempo": -4}, {"bei": [{"bei": "block", "icd": 4.0, "welle": {"dmg": 0.7, "r": 3.0, "farbe": Color(1.0, 0.8, 0.45)}}]}, "Anklopfen hilft nicht. Umgekehrt schon."],
	"jontes_laterne": ["Jontes Laterne", "nebenhand", "laterne", 0, 3, 0, {"heilung": 15, "zauber": 8}, {"bei": [{"bei": "einsatz", "icd": 8.0, "heil": 3, "wen": "gruppe"}]}, "Sie sei nie ausgegangen, sagt er. Er sagt vieles."],
	"letztes_netz": ["Das letzte Netz", "nebenhand", "netz", 0, 3, 0, {"netzhalt": 40, "flaeche": 10}, {"gegen": [["netz", 20]]}, "So oft geflickt, dass nur noch Flicken übrig sind."],
	"taucherglocke": ["Die Taucherglocke", "helm", "", 0, 3, 14, {"leben_p": 8, "abwehr": 40, "tempo": -5}, {}, "Drinnen hört man nur sich selbst. Das ist das Unangenehme."],
	"taufkleid": ["Das Taufkleid", "ruestung", "", 0, 3, 8, {"leben_p": 12, "schutz": 5}, {"bei": [{"bei": "getroffen", "icd": 12.0, "schild": 20}]}, "Ein Name ist eingestickt. Es ist deiner."],
	"panzer": ["Schlickpanzer", "ruestung", "", 0, 4, 45, {"dornen": 60, "tempo": -5}, {}, "Riecht genau so, wie er aussieht."],
	"nebelbank": ["Die Nebelbank", "umhang", "", 0, 4, 4, {"entgehen": 6, "tempo": 3}, {"bei": [{"bei": "rolle", "buff": {"t": 2.0, "mods": {"entgehen": 25}}}]}, "Hängt am Haken und ist trotzdem schwer zu finden."],
	"langfinger": ["Langfinger", "handschuhe", "", 0, 3, 2, {"angriff_tempo": 7, "gold": 40}, {"bei": [{"bei": "krit", "icd": 1.5, "kraft": 5}]}, "Sechs Finger. Passt trotzdem."],
	"schankgurt": ["Der Schankgurt", "guertel", "", 0, 3, 3, {"trank": 20, "leben": 15}, {"regel": "trank_gruppe"}, "Vier Haken, vier Becher, eine offene Rechnung."],
	"ebbstiefel": ["Ebbstiefel", "stiefel", "", 0, 3, 4, {"tempo": 10, "rollen": 1}, {}, "Gehen immer dem Wasser davon."],
	"messingname": ["Name in Messing", "amulett", "", 0, 3, 0, {"leben": 20, "haltung_p": 10}, {"regel": "zaehes_leben"}, "Damit man weiß, wen man zurückbringt."],
	"ring_33": ["Ring der dreiunddreißig Jahre", "ring", "", 0, 4, 0, {"abkling": 15, "dauer": 15}, {}, "Er passt nur alle dreiunddreißig Jahre."],
	"harms_ring": ["Mutter Harms Ehering", "ring", "", 0, 3, 0, {"glueck": 1, "gespuer": 1}, {}, "Sie hat zweimal Nein gesagt. Das dritte Mal zählte."],
	"letzte_kerze": ["Die vorletzte Kerze", "relikt", "", 0, 3, 0, {"heilung": 15, "gewinn": 15}, {"bei": [{"bei": "einsatz", "tag": "licht", "buff": {"t": 4.0, "wen": "gruppe", "mods": {"schaden": 10}}}]}, "Iven sagt nicht, wofür die letzte war."],
	"kleingedrucktes": ["Das Kleingedruckte", "relikt", "", 0, 4, 0, {"kosten": 20, "schaden": 8, "leben": -20}, {"regel": "blut_statt_kraft"}, "Steht alles drin. Unten links."],
}

## Die Funde des Prologs, von Hand gesetzt: wie Einzelstuecke, dazu Seltenheit, Wert und Bild. Schwach mit Absicht, jeder erzaehlt etwas
static var FUNDE: Dictionary = Kampagne.dazu(FUNDE_PROLOG, "FUNDE")
const FUNDE_PROLOG := {
	"jontes_stiefel": ["Jontes Wattschuhe", "stiefel", "", 0, 1, 2, {"tempo": 3}, {}, "Links steht „L“ drin, rechts auch.", 1, 12, "wattstiefel"],
	"lotsenmantel": ["Mantel des Lotsen", "umhang", "", 0, 1, 2, {"entgehen": 2, "abwehr": 6}, {}, "In der Tasche ein Fahrschein für die Rückfahrt.", 1, 14, "segeltuchumhang"],
	"bente_klinge": ["Karsks Zweitklinge", "waffe", "klinge", 1, 2, [5, 8], {"angriff_tempo": 3}, {}, "Die erste behält sie.", 1, 16, "bergersaebel"],
	"bente_dolch": ["Karsks Zweitdolch", "waffe", "dolch", 1, 2, [5, 8], {"krit": 3}, {}, "Der erste steckt noch irgendwo.", 1, 16, "schmugglerdolche"],
	"bente_stab": ["Karsks Bootshaken", "waffe", "stab", 2, 2, [5, 10], {"zauber": 4}, {}, "Zum Heranziehen gedacht. Auch von fremden Booten.", 1, 16, "mastsplitter"],
	"bente_axt": ["Karsks Zweitbeil", "waffe", "axt", 1, 2, [5, 9], {"haltungsschaden": 5}, {}, "Das erste hat jemand behalten müssen.", 1, 16, "plankenaxt"],
	"bente_harpune": ["Karsks Zweitspieß", "waffe", "harpune", 2, 2, [5, 10], {"reichweite": 4}, {}, "Für Fische zu schwer. Sie hat nie von Fischen gesprochen.", 1, 16, "walharpune"],
	"verschluckter_ring": ["Verschluckter Ring", "ring", "", 0, 2, 0, {"leben": 10, "ruestung": 2}, {}, "Gründlich gewaschen. Trotzdem.", 1, 14, "bronzering"],
	"gretes_gurt": ["Gretes Werkzeuggurt", "guertel", "", 0, 2, 2, {"leben": 10, "trank": 8}, {}, "Drei Schlaufen sind leer. Sie weiß genau, welche.", 1, 14, "tauguertel"],
	"ivens_kerze": ["Die zweiundzwanzigste Kerze", "amulett", "", 0, 2, 0, {"heilung": 8, "gewinn": 5}, {}, "Nie angezündet. Er hat sie trotzdem mitgezählt.", 1, 16, "bernsteintropfen"],
	"zoll_klinge": ["Säbel des Eintreibers", "waffe", "klinge", 1, 3, [6, 10], {"s_klinge": 8, "kritschaden": 8}, {}, "Der Griff ist abgenutzt, die Schneide nicht.", 2, 30, "lotsenklinge"],
	"zoll_dolch": ["Brieföffner des Zolls", "waffe", "dolch", 1, 3, [6, 9], {"krit": 4, "s_fluch": 8}, {}, "Für Briefe war er nie gedacht.", 2, 30, "ausbeiner"],
	"zoll_stab": ["Eichstab von Tiefvarn", "waffe", "stab", 2, 3, [6, 12], {"zauber": 6, "abkling": 5}, {}, "Er maß, wie viel jemand noch schuldet.", 2, 30, "lotstab"],
	"zoll_axt": ["Siegelhacker", "waffe", "axt", 1, 3, [6, 11], {"haltungsschaden": 8, "s_klinge": 6}, {}, "Öffnet Kisten, bevor jemand nach dem Schlüssel fragt.", 2, 30, "plankenaxt"],
	"zoll_harpune": ["Zollspieß", "waffe", "harpune", 2, 3, [6, 12], {"reichweite": 5, "s_wurf": 8}, {}, "Man sticht damit in Heuballen. Meistens sind es Heuballen.", 2, 30, "walharpune"],
	"archivarsrock": ["Rock der Archivarin", "ruestung", "", 0, 2, 7, {"leben": 14, "abkling": 3}, {}, "Elf Taschen. In einer liegt noch ein Entschuldigungszettel.", 1, 18, "teerleder"],
	"aktendeckel": ["Aktendeckel", "helm", "", 0, 2, 4, {"haltung_p": 6}, {}, "Vorgang: Kopfbedeckung. Vermerk: erledigt.", 1, 14, "kesselhaube"],
	"marens_harpune": ["Marens Harpune", "waffe", "harpune", 2, 3, [6, 12], {"s_wurf": 10, "netzhalt": 10}, {}, "Im Schaft ein S. Die Schrift ist die einer Mutter, die es eilig hatte.", 2, 30, "walharpune"],
	"aldis_faden": ["Glockenseil der Aldis", "handschuhe", "", 0, 3, 3, {"angriff_tempo": 4, "kraftfluss": 0.5}, {}, "Dreiunddreißig mal elf Jahre festgehalten.", 2, 30, "strickhandschuhe"],
	"splitter": ["Bronzesplitter", "relikt", "", 0, 1, 0, {"gespuer": 1}, {}, "Er ist warm. Bronze sollte das nicht sein.", 1, 10, "glockensplitter"],
	"siebenklang": ["Siebenklang, erste Scherbe", "relikt", "", 0, 2, 0, {"gespuer": 1}, {"bei": [{"bei": "treffer", "chance": 0.12, "icd": 6.0, "welle": {"dmg": 0.5, "r": 2.6, "farbe": Color(1.0, 0.76, 0.40)}}]}, "Eine von sieben. Die anderen antworten noch nicht.", 3, 60, "glockensplitter"],
	# Waren am Kai
	"ollo_haube": ["Ollos beste Kesselhaube", "helm", "", 0, 1, 3, {"haltung_p": 3}, {}, "Es ist auch seine einzige.", 1, 9, "kesselhaube"],
	"ollo_handschuhe": ["Handschuhe, fast ein Paar", "handschuhe", "", 0, 1, 1, {"angriff_tempo": 2}, {}, "Der linke ist ehrlich erworben.", 1, 9, "strickhandschuhe"],
	"ollo_kette": ["Muschelkette", "amulett", "", 0, 1, 0, {"leben": 8}, {}, "Bringt Glück, sagt Ollo. Wem, sagt er nicht.", 1, 9, "muschelkette"],
	"karsk_netz": ["Netz Nummer neun", "nebenhand", "netz", 0, 1, 0, {"netzhalt": 8}, {}, "Acht brauchte sie selbst.", 1, 11, "krabbennetz"],
	"karsk_gurt": ["Gebrauchter Gurt", "guertel", "", 0, 1, 1, {"leben": 6}, {}, "Mit einem Loch, das kein Dorn gemacht hat.", 1, 9, "tauguertel"],
	"karsk_ring": ["Ring ohne Gravur", "ring", "", 0, 1, 0, {"kritschaden": 5}, {}, "Man sieht noch, wo sie war.", 1, 11, "salzring"],
}
## Funde, die es je nach Waffe der Hauptfigur gibt
const JE_WAFFE := {"bente": {"klinge": "bente_klinge", "dolch": "bente_dolch", "stab": "bente_stab", "axt": "bente_axt", "harpune": "bente_harpune"}, "zoll": {"klinge": "zoll_klinge", "dolch": "zoll_dolch", "stab": "zoll_stab", "axt": "zoll_axt", "harpune": "zoll_harpune"}}
## Was ein Boss fallen laesst. Bente gibt ihres im Gespraech her
static var BOSSFUND: Dictionary = Kampagne.dazu(BOSSFUND_PROLOG, "BOSSFUND")
const BOSSFUND_PROLOG := {"schlickfresser": "verschluckter_ring", "zoellner": "zoll", "aktenfresser": "aktendeckel", "stimme": "aldis_faden"}
static var WAREN: Dictionary = Kampagne.dazu(WAREN_PROLOG, "WAREN")
const WAREN_PROLOG := {"ollo": ["ollo_haube", "ollo_handschuhe", "ollo_kette"], "bente": ["karsk_netz", "karsk_gurt", "karsk_ring"]}

## Schlichte Stufe-I-Stuecke je Klasse fuer den Anfang
const START := {
	"klingenwacht": ["deichschwert", "oelzeug", "wattstiefel"], "schattengaenger": ["muschelmesser", "netzmesser", "oelzeug", "wattstiefel"], "glutweber": ["treibholzstab", "oelzeug", "wattstiefel"],
	"bergungsmeisterin": ["entermesserbeil", "fassdeckel", "korkpanzer", "wattstiefel"], "netzfaengerin": ["stecheisen", "oelzeug", "wattstiefel"], "kerzenmoench": ["treibholzstab", "oelzeug", "wattstiefel"], "gezeitengelehrter": ["treibholzstab", "oelzeug", "wattstiefel"]}

static func id_von(name: String) -> String: return name.to_lower().replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss").replace(" ", "_")
## Grundtypen: id -> {id, name, genus, linie, slot, typ, haende, tier, spannen (Waffe: [[min], [max]]), ruest, eigen, bild}
static var BASIS: Dictionary = _basis()
static func _basis() -> Dictionary:
	var o := {}
	for l: String in LINIEN:
		var q: Dictionary = LINIEN[l]
		for s: Array in q.dinge:
			var id := id_von(s[0]); var t: int = s[2]; var b := {"id": id, "name": s[0], "genus": s[1], "linie": l, "slot": q.slot, "typ": q.get("typ", ""), "haende": q.get("haende", 0), "tier": t, "bild": s[3] if s.size() > 3 else id, "eigen": {}}
			for k: String in q.eigen: b.eigen[k] = q.eigen[k][t - 1]
			if q.has("streu"):   # Mitte waechst je Stufe um 0,75, zwei Haende schlagen ein Fuenftel haerter
				var m: float = (5.0 + 0.75 * t) * (1.2 if q.haende == 2 else 1.0); var u: float = m * (1.0 - q.streu); var h: float = m * (1.0 + q.streu)
				b["spannen"] = [[maxi(roundi(u * 0.88), 1), roundi(u * 1.12)], [roundi(h * 0.92), roundi(h * 1.08)]]
			if q.has("ruest"): b["ruest"] = q.ruest[t - 1]
			o[id] = b
	return o
