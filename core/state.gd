extends Node
## Spielstand: Gruppe, Beutel, Entscheidungen, Auftraege. Alles hier landet in der Speicherdatei.
signal geaendert
signal quest_neu(id: String)
signal ereignis(name: String)
signal beitritt(unit: String)
signal abschied(unit: String)
const VERSION := 6
const GRAD := ["Erzählung", "Abenteuer", "Tiefsee"]
const GRAD_F := [0.66, 1.0, 1.35]
const BEUTEL_MAX := 120
var helden := {}
var gruppe: Array = []
var gold := 0
var beutel: Array = []
var traenke := 3
var flags := {}
var quests := {}
var journal: Array = []     # Tagebuch, siehe data/journal.gd
var zustimmung := {}
var grad := 1
var zeit := 0.0
var platz := {}            # Position der Gruppe beim Speichern, nach einer Reise stattdessen {"tor": Eingang}
var gebiet := "markt"
var erkundet := {}         # Gebiet -> aufgedeckte Karte, ein Bit je Meterfeld
var waren := {}            # Haendler -> Gegenstaende im Angebot
var herkunft := "alles"      # Vergangenheit der Hauptfigur, siehe data/herkunft.gd
var bau_fehlt := false      # Stand von vor dem Charakterbau, in dem noch keine Klasse gewaehlt war
var plaetze := 0            # Plaetze fuer gelernte Faehigkeiten, die die Geschichte schon geoeffnet hat
var kapitel: String:
	get: return Kapitel.jetzt
	set(k): Kapitel.jetzt = k
var rng := RandomNumberGenerator.new()
var stunden := 0            # Spielwelt: vergangene Stunden seit der Ebbe, waechst beim Reisen und Rasten
var folge := ""             # Gespraech, das gleich nach dem laufenden beginnt
var offen := []             # Gespraeche, die noch kommen muessen, "gebiet|gespraech": nach einem Kampf oder wenn mitten in einer Szene beendet wurde
var anker := ""             # Hafen, in dem das Schiff liegt
var reiseziel := ""         # wohin es nach einem Zwischenhalt weitergeht
var weg := ""               # Reise, die gleich nach dem laufenden Gespraech beginnt, "gebiet:tor"
## Nach dem Prolog gehen hoechstens vier mit, die anderen warten auf dem Schiff
func platzzahl() -> int: return Party.MAX_SIZE if Kapitel.wert("klein") else 5
## Bekannt, aber gerade nicht dabei. Wer die Gruppe im Streit verlassen hat, traegt die Flagge fort_<name>
func reserve() -> Array: return helden.keys().filter(func(u: String) -> bool: return u != "held" and not u in gruppe and not flags.has("fort_" + u))
func in_reserve(u: String) -> void:
	if u in gruppe: gruppe.erase(u); abschied.emit(u); geaendert.emit()
func hole(u: String) -> void:
	if helden.has(u) and not u in gruppe and gruppe.size() < platzzahl(): flags.erase("fort_" + u); gruppe.append(u); beitritt.emit(u); geaendert.emit()
	elif helden.has(u) and not u in gruppe: Game.message.emit("Mehr als vier gehen nicht mit. Die anderen warten auf dem Schiff.", Color(0.8, 0.8, 0.74))
## Einer geht fuer eine Weile: wer den Helden am meisten schaetzt, wenn Posten offen sind, sonst wer selbst die groesste Schuld hat
func verrate(wie: String) -> void:
	if wie == "geht":
		var li := helden.keys().filter(func(u: String) -> bool: return not u in ["held", "sefka", "dreistein"] and not flags.has("fort_" + u)); if li.is_empty() or flags.has("verrat"): return
		li.sort_custom(func(a: String, b: String) -> bool: return int(zustimmung.get(a, 0)) > int(zustimmung.get(b, 0))); var w: String = "dorrin" if "dorrin" in li and int(flags.get("posten", 0)) == 0 else li[0]
		flags["verrat"] = 1; flags["verrat_" + w] = 1; flags["fort_" + w] = 1; entlassen(w)   # ohne "fort" staende er auf dem Schiff und koennte vorzeitig zurueck, dann fehlte er im Amt
	else:
		for f: String in flags.keys(): if f.begins_with("verrat_") and helden.has(f.trim_prefix("verrat_")): var u := f.trim_prefix("verrat_"); flags.erase("fort_" + u); flags["zurueck_" + u] = 1; if gruppe.size() < platzzahl() and not u in gruppe: gruppe.append(u); beitritt.emit(u)
		flags["verrat_vorbei"] = 1; geaendert.emit()
## Neues Kapitel: Wer viel ausgelassen hat, wird auf die Mindeststufe gehoben
func beginne(k: String) -> void:
	kapitel = k; var b: int = Hero.schwellen()[mini(int(Kapitel.wert("boden")), Hero.schwellen().size()) - 1]
	for h: Hero in helden.values(): if h.xp < b: h.gib_xp(b - h.xp)
	geaendert.emit()
## Nach dem Prolog: der Morgen am Kai. Der Stand "prolog" beginnt damit genau dort
func nach_westen() -> void:
	beginne("k1"); gebiet = "k1_kai"; platz = {"tor": ""}; traenke = maxi(traenke, 3); stunden = 0
func entdecke(g: String) -> void:
	if flags.has("kennt_" + g): return
	flags["kennt_" + g] = 1; Game.message.emit("Neu auf der Karte: %s" % Gebiete.D[g].name, Color(0.96, 0.78, 0.4))
# --- Siebenklang: a = Pfand zurueck, b = Pfand bleibt, c = geteilt. Kennung siebenklang_<a>_<b>_<c> ---
func gib_scherbe(wie: String) -> void:
	var alt := "siebenklang"; for id: String in einzelstuecke(): if id.begins_with("siebenklang_"): alt = id
	flags["klang_" + wie] = int(flags.get("klang_" + wie, 0)) + 1; wandle_stueck(alt, "siebenklang_%d_%d_%d" % [int(flags.get("klang_a", 0)), int(flags.get("klang_b", 0)), int(flags.get("klang_c", 0))])
# --- Werkstuecke ---
func hat_teil(w: String, n: int) -> bool: return flags.has("teil_%s_%d" % [w, n])
func teile_von(w: String) -> int: return [1, 2, 3].filter(func(n: int) -> bool: return hat_teil(w, n)).size()
func gib_teil(w: String, n: int) -> void:
	if hat_teil(w, n): return
	flags["teil_%s_%d" % [w, n]] = 1; var d: Dictionary = Kampagne.WERKE[w]; Game.message.emit("%s (%d von 3: %s)" % [d.teile[n - 1][0], teile_von(w), d.name], Color(0.96, 0.62, 0.30)); Sfx.ui("befehl")
	Journal.fund(w, n); geaendert.emit()

## Fertiger Dreiertrupp am Markt, fuer Tests und Messlaeufe.
func neues_spiel(klasse: String, schwierigkeit := 1, vorschlag := false) -> void:
	_leer(schwierigkeit); gebiet = "markt"
	aufnehmen("held", klasse)
	if vorschlag: helden.held.starte_mit_vorschlag()
	aufnehmen("hedda"); aufnehmen("sefka")

## Echter Anfang: allein am Kai. bau kommt aus dem Charakterbau: klasse, gestalt, name, attr, herkunft, plus (Wert bei "alles"), haar, stoff, portraet
func neuer_anfang(schwierigkeit := 1, bau := {}) -> void:
	kapitel = "prolog"; _leer(schwierigkeit); gebiet = "kai"; aufnehmen("held", str(bau.get("klasse", "klingenwacht"))); if bau.is_empty(): return
	var h := held(); setze_aussehen(h, bau); h.attr = bau.get("attr", h.grund_attr()).duplicate(); herkunft = str(bau.get("herkunft", "alles")); var w: String = Herkunft.D[herkunft].attr if Herkunft.D[herkunft].attr != "" else str(bau.get("plus", h.grund().rat[0])); h.attr[w] += 1; h.geaendert()
static func setze_aussehen(h: Hero, bau: Dictionary) -> void:
	h.name = str(bau.get("name", h.name)); h.gestalt = str(bau.get("gestalt", "")); h.portraet = str(bau.get("portraet", "")); h.haar = int(bau.get("haar", -1)); h.stoff = int(bau.get("stoff", -1))

func _leer(schwierigkeit: int) -> void:
	offen = []; helden = {}; gruppe = []; gold = 15; beutel = []; traenke = 3; flags = {}; quests = {}; journal = []; zustimmung = {}; grad = schwierigkeit; zeit = 0.0; platz = {}; waren = {}; erkundet = {}; plaetze = 0; herkunft = "alles"; bau_fehlt = false; stunden = 0; folge = ""; weg = ""; anker = ""; reiseziel = ""
	rng.randomize()

func aufnehmen(u: String, klasse := "") -> void:
	if not helden.has(u):
		var h := Hero.neu(u, klasse); h.starte_ausruestung(); helden[u] = h
		if helden.has("held") and u != "held": h.xp = helden.held.xp; h.attr_frei = h.stufe() - 1; h.bonus_punkte = helden.held.bonus_punkte
		if u != "held": h.starte_mit_vorschlag(); zustimmung[u] = zustimmung.get(u, 0)
	if not u in gruppe and gruppe.size() < platzzahl(): gruppe.append(u); beitritt.emit(u); Journal.gefaehrte(u, true)
	geaendert.emit()

## Einer geht fuer immer. Was er an besonderen Stuecken trug, bleibt bei dir
func geht(u: String) -> void:
	if not helden.has(u): return
	var h: Hero = helden[u]; flags["fort_" + u] = 1
	for s: String in h.ausr.keys(): if int(h.ausr[s].get("rar", 0)) > 0: beutel.append(h.ausr[s]); h.ausr.erase(s)
	h.geaendert(); entlassen(u); in_reserve(u)
func entlassen(u: String) -> void:
	if u == "held" or not u in gruppe: return
	gruppe.erase(u); abschied.emit(u); Journal.gefaehrte(u, false); geaendert.emit()

func held() -> Hero: return helden.held
func mitglieder() -> Array: return gruppe.map(func(u: String) -> Hero: return helden[u])
## Alle Waffen- und Nebenhandtypen der Gruppe, je Figur einmal: was viele tragen koennen, faellt oefter
func waffentypen() -> Array:
	var o := []; for h: Hero in mitglieder(): o.append_array(Items.darf(h))
	return o

func gib_xp(n: int) -> void:
	n = Kapitel.xp(n); if helden.has("held"): n = clampi(Kapitel.deckel() - helden.held.xp, 0, n)
	var melden := {"stufen": 0, "punkte": 0}
	for u: String in helden:
		var r: Dictionary = helden[u].gib_xp(n)
		if u == "held": melden = r
	if melden.stufen > 0: Game.message.emit("Stufe %d erreicht" % held().stufe(), Color(0.96, 0.78, 0.4)); Sfx.ui("befehl")
	if melden.punkte > 0: Game.message.emit("%s im Fähigkeitenbaum" % ("Ein Punkt" if melden.punkte == 1 else "%d Punkte" % melden.punkte), Color(0.42, 0.82, 0.78))
	if melden.stufen > 0 or melden.punkte > 0: geaendert.emit()

func gib_punkt(n: int) -> void:
	for u: String in helden: helden[u].bonus_punkte += n
	geaendert.emit()

## Die Geschichte oeffnet den n-ten Platz fuer eine Faehigkeit, mit genau den Punkten, die die erste kostet. Jeder Platz oeffnet sich nur einmal
func oeffne_platz(n: int) -> void:
	if n <= plaetze: return
	gib_punkt((n - plaetze) * Kapitel.JE_PLATZ); plaetze = n
	Game.message.emit("Ein Platz für eine Fähigkeit öffnet sich, mit %d Punkten im Baum" % Kapitel.JE_PLATZ, Color(0.42, 0.82, 0.78)); Sfx.ui("befehl"); geaendert.emit()

func gib_item(it: Dictionary) -> bool:
	if beutel.size() >= BEUTEL_MAX: gold += erloes(it); Game.message.emit("Beutel voll: %s wird zu %d Gold" % [it.name, erloes(it)], Color(0.8, 0.8, 0.74)); return false
	beutel.append(it); Game.message.emit(it.name, Items.RAR_FARBE[int(it.rar)]); return true

## Ein festes Stueck aus der Geschichte. Es gibt jedes nur einmal
func gib_stueck(id: String) -> void:
	id = Items.fuer_held(id, held()); if not id in einzelstuecke(): gib_item(Items.einzel(id))
## Ein Stueck wird zu einem anderen, wo immer es gerade steckt
func wandle_stueck(alt: String, neu: String) -> void:
	var it := Items.einzel(neu); var da := false
	for i in beutel.size(): if beutel[i].get("einzel", "") == alt: beutel[i] = it; da = true
	for h: Hero in helden.values(): for s: String in h.ausr: if h.ausr[s].get("einzel", "") == alt: h.ausr[s] = it; h.geaendert(); da = true
	if not da and not neu in einzelstuecke(): gib_item(it)
	else: Game.message.emit(it.name, Items.RAR_FARBE[int(it.rar)])
	geaendert.emit()

func einzelstuecke() -> Array:
	var o := []
	for it: Dictionary in beutel: if it.has("einzel"): o.append(it.einzel)
	for h: Hero in helden.values(): for s: String in h.ausr: if h.ausr[s].has("einzel"): o.append(h.ausr[s].einzel)
	return o

## Ohne Platz gilt der erste freie. Abgelehnt wird, was nicht passt oder den Beutel sprengt.
func anlegen(h: Hero, i: int, wo := "") -> bool:
	if i < 0 or i >= beutel.size(): return false
	var it: Dictionary = beutel[i]
	if wo == "": wo = Items.platz_fuer(it, h)
	if not wo in Items.plaetze(it, h): return false
	if beutel.size() - 1 + h.kopie().lege_an(it, wo).size() > BEUTEL_MAX: return false
	var weg := h.lege_an(it, wo); beutel.remove_at(i)
	for k in weg.size(): beutel.insert(i + k, weg[k])
	geaendert.emit(); return true

func ablegen(h: Hero, slot: String) -> bool:
	if not h.ausr.has(slot) or beutel.size() >= BEUTEL_MAX: return false
	beutel.append(h.ausr[slot]); h.ausr.erase(slot); h.geaendert(); geaendert.emit(); return true

static func erloes(it: Dictionary) -> int: return maxi(roundi(float(it.wert) * 0.4), 1)
func zerlegen(i: int) -> void: gold += erloes(beutel[i]); beutel.remove_at(i); geaendert.emit()

func quest(id: String, stufe: int) -> void:
	if stufe <= int(quests.get(id, 0)): return
	quests[id] = stufe; Journal.auftrag(id, stufe); quest_neu.emit(id)
	var q: Dictionary = Quests.D[id]
	if stufe < q.stufen.size(): Game.message.emit("Du hast es %s versprochen" % Dialog.SPRECHER[q.von].get_slice(",", 0) if stufe == 1 and q.has("von") else str(q.kurz[stufe - 1]), Color(0.96, 0.78, 0.4))
	elif q.has("von"): var w := Quests.ausgang(id); Game.message.emit("Versprechen " + Quests.WORT.get(w, "eingelöst"), Color(0.9, 0.5, 0.4) if w == "gebrochen" else Color(0.96, 0.78, 0.4))
	if stufe >= q.stufen.size():
		var l: Dictionary = q.lohn
		if l.has("xp"): gib_xp(l.xp)
		if l.has("gold"): gold += int(l.gold)
		if l.has("item"): gib_stueck(l.item)
## Ein Versprechen endet: gehalten, gebrochen oder anders. Nur, wenn es gegeben wurde, und nur einmal
func loese(id: String, wie: String) -> void:
	if int(quests.get(id, 0)) < 1 or erledigt(id): return
	flags["v_" + id] = Quests.AUSGANG.find(wie); quest(id, Quests.D[id].stufen.size())
func erledigt(id: String) -> bool: return int(quests.get(id, 0)) >= Quests.D[id].stufen.size()

func stimme(u: String, n: int) -> void:
	zustimmung[u] = clampi(int(zustimmung.get(u, 0)) + n, -50, 50); Journal.reaktion(u, n)
	if u in gruppe: Game.message.emit("%s %s" % [helden[u].name, ("stimmt zu" if n > 0 else "missbilligt das")], Color(0.6, 0.85, 0.75) if n > 0 else Color(0.9, 0.5, 0.4))

# --- Speichern ---
func to_dict() -> Dictionary:
	var h := {}
	for u: String in helden: h[u] = helden[u].to_dict()
	return {"version": VERSION, "helden": h, "gruppe": gruppe, "gold": gold, "beutel": beutel, "traenke": traenke, "flags": flags, "quests": quests, "journal": journal, "zustimmung": zustimmung, "grad": grad, "zeit": zeit, "platz": platz, "gebiet": gebiet, "waren": waren, "erkundet": erkundet, "kapitel": kapitel, "plaetze": plaetze, "herkunft": herkunft, "stunden": stunden, "anker": anker, "offen": offen + ([gebiet + "|" + folge] if folge != "" and Kampagne.PLAN.has(gebiet) else []), "weg": weg if Kampagne.PLAN.has(gebiet) else "", "reiseziel": reiseziel, "wann": Time.get_datetime_string_from_system(false, true)}

func from_dict(d: Dictionary) -> bool:
	if int(d.get("version", 0)) > VERSION or not d.has("helden") or not d.helden.has("held"): return false
	if int(d.version) < 3: d = _von_version_2(d)
	if int(d.version) < 5: d = _von_version_4(d)
	kapitel = d.get("kapitel", "weite"); plaetze = int(d.get("plaetze", 0)); helden = {}
	for u: String in d.helden: helden[u] = Hero.from_dict(d.helden[u])
	gruppe = d.gruppe; gold = int(d.gold); beutel = d.beutel; traenke = int(d.traenke); flags = d.flags; zustimmung = {}; quests = {}
	for k: String in d.quests: quests[k] = int(d.quests[k])
	for k: String in flags: if flags[k] is float: flags[k] = int(flags[k])
	for k: String in d.zustimmung: zustimmung[k] = int(d.zustimmung[k])
	grad = int(d.grad); zeit = d.zeit; platz = d.platz; gebiet = d.get("gebiet", "markt"); waren = d.get("waren", {}); erkundet = d.get("erkundet", {}); rng.randomize()
	herkunft = str(d.get("herkunft", "alles")); if not Herkunft.D.has(herkunft): herkunft = "alles"
	stunden = int(d.get("stunden", 0)); folge = ""; weg = d.get("weg", ""); offen = d.get("offen", []); anker = d.get("anker", ""); reiseziel = d.get("reiseziel", "")
	bau_fehlt = int(d.version) < 5 and gebiet == "kai" and not flags.has("marke")
	if not Gebiete.D.has(gebiet): return false
	if int(d.version) < 3: for h: Hero in helden.values(): h.starte_ausruestung()
	if int(d.version) < 2: _von_version_1()
	Journal.gespraech_aus(); journal = d.get("journal", []); if not d.has("journal"): Journal.nachtragen()
	return true

## Bis 3.0.0 gab es andere Werte, und Sefka lernte im Baum der Netzfaengerin. Die Hauptfigur behaelt ihre Punkte und darf sie einmal neu setzen, Gefaehrten beginnen mit ihren neuen Werten.
func _von_version_4(alt: Dictionary) -> Dictionary:
	var d := alt.duplicate(true)
	for u: String in d.helden:
		var h: Dictionary = d.helden[u]
		if u == "held": h.umbau = 1; continue
		var g: Dictionary = Abilities.GEFAEHRTEN[u]; var neu := 0; var war := int(h.get("attr_frei", 0)); for k: String in g.attr: neu += int(g.attr[k]); war += int(h.attr[k])
		h.attr = g.attr.duplicate(); h.attr_frei = clampi(war - neu, 0, 5)
		if g.has("baum"): h.baum = [SkillTree.MITTE]; h.ausbau = {}
	return d

## Bis 1.2.0 gab es fuenf Plaetze: Waffe, Talisman, Ring und die alten Gegenstaende ziehen um. Leere Plaetze bekommen schlichte Stuecke.
func _von_version_2(alt: Dictionary) -> Dictionary:
	var d := alt.duplicate(true); d.beutel = d.get("beutel", []).map(Items.wandle)
	for w: String in d.get("waren", {}): d.waren[w] = d.waren[w].map(Items.wandle)
	for u: String in d.helden:
		var neu := {}; var a: Dictionary = d.helden[u].get("ausr", {})
		for s: String in a: if not a[s].is_empty(): neu[{"waffe": "haupthand", "ring": "ring1", "talisman": "relikt"}.get(s, s)] = Items.wandle(a[s])
		d.helden[u].ausr = neu
	return d

## Staende aus 0.2.0 kannten nur den kleineren Markt: seine Gegner stehen wieder, alles andere bleibt.
func _von_version_1() -> void:
	for k: String in flags.keys(): if k.begins_with("tot"): flags.erase(k)
	if int(quests.get("markt", 0)) > 1: quests.markt = 1
	platz = {}
