class_name Items
## Beute: vier Seltenheiten, Zusatzwerte nach Platz, zwoelf handgemachte Einzelstuecke. Gegenstaende sind reine Daten und speicherbar.
const SLOTS := ["waffe", "ruestung", "stiefel", "ring", "talisman"]
const SLOT_NAME := {"waffe": "Waffe", "ruestung": "Rüstung", "stiefel": "Stiefel", "ring": "Ring", "talisman": "Talisman"}
const RAR := ["Schlicht", "Solide", "Kostbar", "Einzelstück"]
const RAR_FARBE := [Color(0.80, 0.80, 0.74), Color(0.42, 0.82, 0.78), Color(0.96, 0.78, 0.40), Color(1.0, 0.50, 0.30)]
const BASIS := {
	"waffe": {"klinge": ["Deichschwert", "Bergersäbel", "Lotsenklinge"], "dolch": ["Muschelmesser", "Schmugglerdolche", "Ausbeiner"], "axt": ["Entermesserbeil", "Plankenaxt", "Kielbeil"], "harpune": ["Stecheisen", "Walharpune", "Aalspeer"], "stab": ["Treibholzstab", "Mastsplitter", "Lotstab"]},
	"ruestung": ["Ölzeug", "Kettenwams", "Teerleder", "Schuppenrock"], "stiefel": ["Wattstiefel", "Schlickläufer", "Seestiefel"], "ring": ["Salzring", "Tauring", "Bronzering", "Perlmuttring"], "talisman": ["Kerzenstummel", "Glockensplitter", "Haifischzahn", "Taufmünze"]}
## Wert -> [min, max, Beiname, Plaetze]
const AFFIX := {
	"schaden": [4, 10, "der Härte", ["waffe", "ring"]], "krit": [2, 5, "des scharfen Blicks", ["waffe", "ring", "talisman"]], "kritschaden": [10, 25, "der Wunden", ["waffe", "ring"]], "angriff_tempo": [4, 10, "der Eile", ["waffe", "stiefel"]],
	"haltungsschaden": [8, 20, "des Rammsporns", ["waffe"]], "lebensraub": [1, 2.5, "des Blutegels", ["waffe", "ring"]], "ruestung": [8, 22, "der Mauer", ["ruestung", "stiefel"]], "leben": [14, 40, "der Zähen", ["ruestung", "stiefel", "talisman"]],
	"haltung_p": [8, 20, "des Ankers", ["ruestung"]], "schutz": [2, 5, "der Hüter", ["ruestung", "talisman"]], "dornen": [15, 40, "der Seeigel", ["ruestung"]], "tempo": [3, 8, "der Flut", ["stiefel"]], "abkling": [4, 10, "der Stunden", ["ring", "talisman", "stiefel"]],
	"gewinn": [6, 15, "der Brandung", ["ring", "talisman"]], "flaeche": [5, 12, "der Weite", ["talisman", "waffe"]], "dauer": [8, 18, "der langen Nacht", ["talisman"]], "heilung": [8, 20, "der Pflege", ["talisman", "ring"]], "fund": [8, 20, "der Berger", ["ring", "stiefel"]],
	"kraft": [1, 2, "der Stärke", ["ring", "ruestung"]], "gewandt": [1, 2, "der Katze", ["ring", "stiefel"]], "geist": [1, 2, "der Gelehrten", ["ring", "talisman"]], "zaeh": [1, 2, "der Ausdauer", ["ring", "ruestung"]]}
## Einzelstuecke: [Name, Platz, Waffentyp, Wucht, Werte, Zusatz, Text]
const EINZEL := {
	"zollhaken": ["Der Zollhaken", "waffe", "klinge", 3, {"s_klinge": 15, "kritschaden": 15}, {"bei": [{"bei": "krit", "chance": 0.5, "status": ["blutung", 5.0]}]}, "Nahm von jedem etwas."],
	"siebenschlag": ["Siebenschlag", "waffe", "klinge", 4, {"s_wucht": 20, "angriff_tempo": -8}, {"bei": [{"bei": "kombo_ende", "icd": 2.0, "welle": {"dmg": 0.9, "r": 3.4, "farbe": Color(1.0, 0.7, 0.35)}}]}, "Klingt nach, auch wenn niemand läutet."],
	"schuldschein": ["Schuldschein", "waffe", "dolch", 3, {"krit": 6, "s_fluch": 20}, {"bei": [{"bei": "krit", "icd": 2.0, "status": ["mark", 5.0]}]}, "Die Unterschrift ist noch feucht."],
	"witwenmacher": ["Heddas Pfand", "waffe", "axt", 4, {"haltungsschaden": 20, "leben_p": 8}, {"bei": [{"bei": "bruch", "schild": 15}]}, "Dreimal versetzt, dreimal zurückgeholt."],
	"mutters_eisen": ["Mutters Eisen", "waffe", "harpune", 3, {"s_wurf": 15, "geschosse": 1}, {}, "Sefkas Initialen, in einer älteren Handschrift."],
	"lotsenlicht": ["Lotsenlicht", "waffe", "stab", 3, {"heilung": 20, "s_licht": 20, "s_feuer": 12}, {"bei": [{"bei": "toetung", "heil": 3, "wen": "gruppe"}]}, "Brennt auch unter Wasser."],
	"senkblei": ["Senkblei", "waffe", "stab", 3, {"s_wasser": 20, "s_frost": 20}, {"gegen": [["nass", 20]]}, "Zeigt immer nach unten. Meistens."],
	"taufkleid": ["Das Taufkleid", "ruestung", "", 0, {"leben_p": 12, "schutz": 5}, {"bei": [{"bei": "getroffen", "icd": 12.0, "schild": 20}]}, "Ein Name ist eingestickt. Es ist deiner."],
	"panzer": ["Schlickpanzer", "ruestung", "", 0, {"ruestung": 45, "dornen": 60, "tempo": -5}, {}, "Riecht genau so, wie er aussieht."],
	"ebbstiefel": ["Ebbstiefel", "stiefel", "", 0, {"tempo": 10, "rollen": 1}, {}, "Gehen immer dem Wasser davon."],
	"ring_33": ["Ring der dreiunddreißig Jahre", "ring", "", 0, {"abkling": 15, "dauer": 15}, {}, "Er passt nur alle dreiunddreißig Jahre."],
	"letzte_kerze": ["Die vorletzte Kerze", "talisman", "", 0, {"heilung": 15, "gewinn": 15}, {"bei": [{"bei": "einsatz", "tag": "licht", "buff": {"t": 4.0, "wen": "gruppe", "mods": {"schaden": 10}}}]}, "Iven sagt nicht, wofür die letzte war."],
}

static func einzel(id: String) -> Dictionary:
	var e: Array = EINZEL[id]
	return {"einzel": id, "name": e[0], "slot": e[1], "typ": e[2], "wucht": e[3], "mods": (e[4] as Dictionary).duplicate(), "rar": 3, "wert": 60}
static func extra(it: Dictionary) -> Dictionary: return EINZEL[it.einzel][5] if it.has("einzel") else {}
static func spruch(it: Dictionary) -> String: return EINZEL[it.einzel][6] if it.has("einzel") else ""

static func seltenheit(wurf: float, fund: float, boss: bool) -> int:
	var f := 1.0 + fund / 100.0 + (2.0 if boss else 0.0)
	return 3 if wurf < 0.015 * f else (2 if wurf < 0.13 * f else (1 if wurf < 0.5 * f else 0))

## typen = Waffentypen der Gruppe, damit Waffen auch jemand tragen kann
static func wuerfle(rng: RandomNumberGenerator, stufe: int, typen: Array, fund := 0.0, boss := false, haben: Array = []) -> Dictionary:
	var rar := seltenheit(rng.randf(), fund, boss)
	if rar == 3:
		var frei := EINZEL.keys().filter(func(k: String) -> bool: return not k in haben and (EINZEL[k][2] == "" or EINZEL[k][2] in typen))
		if not frei.is_empty(): return einzel(frei[rng.randi() % frei.size()])
		rar = 2
	var slot: String = SLOTS[rng.randi() % SLOTS.size()]; var typ := ""; var namen: Array
	if slot == "waffe": typ = typen[rng.randi() % typen.size()]; namen = BASIS.waffe[typ]
	else: namen = BASIS[slot]
	var it := {"name": namen[rng.randi() % namen.size()], "slot": slot, "typ": typ, "wucht": 0.0, "mods": {}, "rar": rar, "wert": 4 + rar * 9 + stufe * 2}
	var kraft := 0.75 + 0.12 * stufe
	if slot == "waffe": it.wucht = snappedf(rng.randf_range(0.8, 1.6) * kraft + rar * 0.4, 0.1)
	if slot == "ruestung": it.mods["ruestung"] = roundf(rng.randf_range(6, 11) * kraft)
	var pool := AFFIX.keys().filter(func(k: String) -> bool: return slot in AFFIX[k][3]); var beiname := ""
	for i in rar + 1:
		if pool.is_empty(): break
		var k: String = pool.pop_at(rng.randi() % pool.size()); var a: Array = AFFIX[k]
		var v := rng.randf_range(a[0], a[1]) * (1.0 if k in SkillTree.ATTR else kraft)
		it.mods[k] = float(it.mods.get(k, 0.0)) + (snappedf(v, 0.1) if a[1] < 4 and not k in SkillTree.ATTR else roundf(v))
		if beiname == "": beiname = a[2]
	if rar > 0: it.name += " " + beiname
	return it

static func text(it: Dictionary) -> PackedStringArray:
	var o := PackedStringArray()
	if float(it.wucht) > 0.0: o.append("Grundschaden +" + Texts.zahl(it.wucht))
	o.append_array(Texts.mods(it.mods))
	var x := extra(it)
	for g: Array in x.get("gegen", []): o.append(Texts.gegen(g))
	for t: Dictionary in x.get("bei", []): o.append(Texts.trigger(t))
	return o

static func passt(it: Dictionary, h: Hero) -> bool: return it.slot != "waffe" or it.typ == h.waffentyp()
