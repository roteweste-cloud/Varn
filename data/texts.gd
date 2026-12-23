class_name Texts
## Beschreibungen entstehen aus denselben Daten wie die Wirkung, Text und Regel koennen nicht auseinanderlaufen.
const TAG := {"klinge": "Klinge", "blut": "Blut", "sturm": "Sturm", "ruf": "Ruf", "schutz": "Schutz", "wucht": "Wucht", "schatten": "Schatten", "fluch": "Fluch", "gift": "Gift", "falle": "Fallen", "wurf": "Wurf", "feuer": "Feuer", "licht": "Licht", "wasser": "Wasser", "blitz": "Blitz", "frost": "Frost", "zeit": "Zeit"}
const STATUS := {"netz": "gefesselt", "brand": "brennend", "blutung": "blutend", "gift": "vergiftet", "nass": "nass", "kaelte": "verlangsamt", "mark": "gezeichnet", "schwach": "geschwächt", "gebrochen": "haltungslos", "wund": "schwer verletzt", "fern": "entfernt", "nah": "nah", "voll": "unverletzt", "boss": "besonders stark"}
const STATUS_FARBE := {"netz": Color(0.45, 0.95, 0.8), "brand": Color(1.0, 0.5, 0.2), "blutung": Color(0.9, 0.2, 0.2), "gift": Color(0.55, 0.9, 0.3), "nass": Color(0.4, 0.7, 1.0), "kaelte": Color(0.7, 0.82, 1.0), "mark": Color(0.75, 0.5, 0.95), "schwach": Color(0.75, 0.72, 0.6)}
const ATTR := {"kraft": "Kraft", "gewandt": "Gewandtheit", "geist": "Geist", "zaeh": "Zähigkeit", "gespuer": "Gespür"}
const ATTR_TEXT := {"kraft": "Klinge, Wucht, Wurf +3 % je Punkt", "gewandt": "Kritische Treffer +1 %, Tempo +1 %", "geist": "Zauber und Heilung +3 %", "zaeh": "Leben +4 %", "gespuer": "Abklingzeiten −2 %, Kraftgewinn +3 %"}
## Schluessel -> [Text, Einheit]. Einheit % oder leer
const MOD := {
	"schaden": ["Schaden", "%"], "mehr": ["Gesamtschaden, eigener Faktor", "%"], "leben_p": ["Leben", "%"], "leben": ["Leben", ""], "ruestung": ["Rüstung", ""], "haltung_p": ["Eigene Haltung", "%"],
	"tempo": ["Lauftempo", "%"], "angriff_tempo": ["Angriffstempo", "%"], "krit": ["Kritische Treffer", "%"], "kritschaden": ["Kritischer Schaden", "%"], "gewinn": ["Kraftgewinn", "%"],
	"kosten": ["Kernfähigkeiten günstiger", "%"], "abkling": ["Abklingtempo", "%"], "flaeche": ["Wirkungsbereich", "%"], "heilung": ["Heilung", "%"], "heilung_selbst": ["Erhaltene Heilung", "%"], "dauer": ["Dauer von Zuständen", "%"],
	"schutz": ["Weniger erlittener Schaden", "%"], "lebensraub": ["Lebensraub", "%"], "haltungsschaden": ["Haltungsschaden", "%"], "zustand_schaden": ["Schaden durch Zustände", "%"], "dornen": ["Dornen, vom Grundschaden", "%"],
	"rollen": ["Ausweichrollen", ""], "geschosse": ["Geschosse", ""], "durchschlag": ["Geschosse durchschlagen Gegner", "!"], "spruenge": ["Sprünge von Ketten", ""], "aura_schaden": ["Schaden der ganzen Gruppe", "%"], "aura_schutz": ["Schutz der ganzen Gruppe", "%"], "regen": ["Leben pro Sekunde", "%"], "fund": ["Beutefund", "%"],
	"grund": ["Grundschaden", ""], "waffe": ["Schaden der Waffen", "%"], "zauber": ["Zauberschaden", "%"], "reichweite": ["Reichweite", "%"], "block": ["Treffer blocken", "%"], "entgehen": ["Treffern entgehen", "%"], "abwehr": ["Widerstand gegen Zustände", "%"],
	"trank": ["Wirkung von Tränken", "%"], "gold": ["Goldfunde", "%"], "kraftfluss": ["Kraft pro Sekunde", ""], "netzhalt": ["Dauer von Fesseln", "%"], "glueck": ["Schaden wird zweimal gewürfelt, der höhere Wurf zählt", "!"],
}
const MINUS := {"glueck": "Schaden wird zweimal gewürfelt, der niedrigere Wurf zählt"}
static func zahl(v: float) -> String: return ("%d" % roundi(v)) if absf(v - roundf(v)) < 0.05 else ("%.1f" % v).replace(".", ",")
static func mod(k: String, v: float) -> String:
	if ATTR.has(k): return "%s %+d" % [ATTR[k], int(v)]
	if k.begins_with("s_"): return "%s %+s %%" % [TAG[k.substr(2)] + "-Schaden", _vz(v)]
	var m: Array = MOD[k]
	if v < 0.0 and MINUS.has(k): return MINUS[k]
	return m[0] if m[1] == "!" else "%s %s%s" % [m[0], _vz(v), " %" if m[1] == "%" else m[1]]
static func _vz(v: float) -> String: return ("+" if v >= 0.0 else "−") + zahl(absf(v))

## Name und Zahl getrennt, fuer Vergleiche
static func modname(k: String) -> String: return ATTR[k] if ATTR.has(k) else (TAG[k.substr(2)] + "-Schaden" if k.begins_with("s_") else ({"glueck": "Glück beim Schaden"}.get(k, MOD[k][0])))
static func modwert(k: String, v: float) -> String: return ({-1.0: "Pech", 0.0: "keins", 1.0: "ja"}[signf(v)] if k == "glueck" else ("ja" if v > 0.0 else "nein")) if MOD.has(k) and MOD[k][1] == "!" else _vz(v) + (" %" if k.begins_with("s_") or (MOD.has(k) and str(MOD[k][1]).contains("%")) else "")

static func mods(d: Dictionary) -> PackedStringArray:
	var o := PackedStringArray()
	for k: String in d: o.append(mod(k, d[k]))
	return o

const BEI := {"treffer": "Treffer", "krit": "Kritische Treffer", "toetung": "Besiegte Gegner", "rolle": "Ausweichen", "bruch": "Gebrochene Haltung", "getroffen": "Erlittene Treffer", "einsatz": "Einsatz", "kombo": "Verbundtreffer", "kombo_ende": "Der dritte Hieb einer Folge", "heilung": "Heilen", "trank": "Trank getrunken", "block": "Geblockte Treffer"}
static func trigger(t: Dictionary) -> String:
	var s: String = BEI[t.bei]
	if t.has("tag"): s = {"treffer": "%s-Treffer", "einsatz": "Einsatz von %s", "krit": "Kritische Treffer mit %s", "kombo_ende": "Der dritte Hieb einer Folge"}[t.bei].replace("%s", TAG[t.tag])
	if t.has("wenn"): s += " (Ziel %s)" % STATUS[t.wenn]
	var w := PackedStringArray(); var wer: String = {"gruppe": " für die Gruppe", "ziel": " für das Ziel"}.get(t.get("wen", ""), "")
	if t.has("status"): w.append("Ziel %s für %s s" % [STATUS[t.status[0]], zahl(t.status[1])])
	if t.has("kraft"): w.append("+%d Kraft%s" % [t.kraft, wer])
	if t.has("heil"): w.append("heilt %s %%%s" % [zahl(t.heil), wer])
	if t.has("schild"): w.append("Schild über %s %% Leben%s" % [zahl(t.schild), wer])
	if t.has("cd"): w.append("%s laden %s s schneller%s" % ["alle Fähigkeiten" if t.cd[0] == "" else TAG[t.cd[0]] + "-Fähigkeiten", zahl(t.cd[1]), wer])
	if t.has("buff"): w.append("%s für %s s%s" % [", ".join(mods(t.buff.mods)), zahl(t.buff.t), {"gruppe": " (Gruppe)", "ziel": " (Ziel)"}.get(t.buff.get("wen", ""), "")])
	if t.has("welle"): w.append("Druckwelle mit %d %% Schaden%s" % [roundi(float(t.welle.dmg) * 100), ", Ziele %s" % STATUS[t.welle.status[0]] if t.welle.has("status") else ""])
	if t.has("lache"): w.append("hinterlässt für %s s eine Fläche mit %d %% %s-Schaden je halbe Sekunde%s" % [zahl(t.lache.t), roundi(float(t.lache.dmg) * 100), TAG[t.lache.tag], ", Ziele %s" % STATUS[t.lache.status[0]] if t.lache.has("status") else ""])
	var r := "%s: %s" % [s, "; ".join(w)]
	if t.has("chance"): r += " (%d %% Aussicht)" % roundi(float(t.chance) * 100)
	if t.has("icd"): r += ", höchstens alle %s s" % zahl(t.icd)
	return r

static func gegen(g: Array) -> String: return "%s %% Schaden gegen %s Gegner" % [_vz(g[1]), {"mark": "gezeichnete", "nah": "nahe", "fern": "entfernte", "gebrochen": "haltungslose", "wund": "schwer verletzte", "voll": "unverletzte", "boss": "besonders starke", "netz": "gefesselte", "brand": "brennende", "blutung": "blutende", "gift": "vergiftete", "nass": "nasse", "kaelte": "verlangsamte", "schwach": "geschwächte"}[g[0]]]
const REGEL := {"blut_statt_kraft": "Kernfähigkeiten kosten Leben statt Kraft (je 3 Kraft 1 % Leben).", "trank_gruppe": "Deine Tränke wirken zur Hälfte auch auf die übrige Gruppe.", "zaehes_leben": "Ein tödlicher Treffer lässt dir 10 % Leben, höchstens alle 90 s."}

static func knoten(k: Dictionary) -> PackedStringArray:
	var o := mods(k.mods)
	var x: Dictionary = k.extra
	for g: Array in x.get("gegen", []): o.append(gegen(g))
	for t: Dictionary in x.get("bei", []): o.append(trigger(t))
	if x.has("regel"): o.append(REGEL[x.regel])
	return o

static func knotenname(k: Dictionary) -> String: return k.name if k.name != "" else ", ".join(mods(k.mods))

## Zahlenzeile einer Faehigkeit mit den Werten der Figur
static func faehigkeit(a: Dictionary, base: float) -> PackedStringArray:
	var o := PackedStringArray(); var st: Dictionary = a.chain[-1]
	var art: String = {"grund": "Grundangriff", "kern": "Kernfähigkeit", "fertig": "Fähigkeit", "ult": "Ultimative Fähigkeit"}[Abilities.typ(a)]
	o.append(art + ("  ·  " + ", ".join(a.tags.map(func(t: String) -> String: return TAG[t])) if not a.tags.is_empty() else ""))
	var z := PackedStringArray()
	if st.dmg > 0.0:
		var n: int = st.hits.size() * int(a.get("n", 1)); z.append("Schaden %s%d" % ["%d × " % n if n > 1 else "", roundi(base * st.dmg)] + (" je Takt" if a.kind == "zone" and a.get("t", 0.4) > a.get("takt", 0.5) else ""))
	if st.poise >= 30: z.append("Haltung %d" % roundi(st.poise))
	if a.has("cost"): z.append("%d Kraft" % roundi(a.cost))
	if a.has("cd"): z.append("%s s Abklingzeit" % zahl(a.cd))
	if not z.is_empty(): o.append("  ·  ".join(z))
	if a.has("heil"): o.append("Heilung %d%s" % [roundi(base * a.heil), " je Takt" if a.kind == "zone" else ""])
	if a.has("schild"): o.append("Schild über %d %% Leben" % roundi(a.schild))
	if a.has("buff"): o.append("%s für %s s" % [", ".join(mods(a.buff.mods)), zahl(a.buff.t)])
	if a.has("status"): o.append("Gegner %s für %s s" % [STATUS[a.status[0]], zahl(a.status[1])])
	if a.has("combo"): o.append("Verbund: +50 %% Schaden an %sen Zielen" % STATUS[a.combo] if a.combo != "nass" else "Verbund: +50 % Schaden an nassen Zielen")
	if a.has("opfer"): o.append("Kostet %d %% des eigenen Lebens" % a.opfer)
	if a.has("wecken"): o.append("Weckt Gefallene mit %d %% Leben" % a.wecken)
	if a.has("um"): o.append("Umwandlung: " + Ausbau.knoten(a.id)["um_" + a.um].name)
	return o

## Alle Zahlen einer Faehigkeit einzeln, fuer den Vergleich im Ausbau: [Name, Text, Zahl, Richtung]. Richtung 1 = mehr ist besser, -1 = weniger ist besser, 0 = weder noch
static func werte(a: Dictionary, base: float) -> Array:
	var o := []; var n := float(a.chain.size()); var dmg := 0.0; var pz := 0.0; var sek := 0.0; var hits := 0
	for st: Dictionary in a.chain: dmg += float(st.dmg) / n; pz += float(st.poise) / n; sek += (float(st.end) - float(st.get("from", 0.0))) / float(st.speed) / n; hits = maxi(hits, st.hits.size())
	var mal := hits * int(a.get("n", 1)); var wie: Dictionary = a.get("echo", {})
	var m := func(v: float) -> String: return zahl(snappedf(v, 0.1)) + " m"
	var s := func(v: float) -> String: return ("%.1f" % v).replace(".", ",").trim_suffix(",0") + " s"
	var p := func(v: float) -> String: return zahl(v) + " %"
	if dmg > 0.0: o.append(["Schaden", ("%d × " % mal if mal > 1 else "") + str(roundi(base * dmg)), base * dmg * mal, 1])
	if a.has("t") and float(a.t) >= 1.0: o.append(["Dauer der Fläche", s.call(a.t), a.t, 1]); if dmg > 0.0 and not a.has("erst"): o.append(["Wirkt alle", ("%.2f s" % float(a.get("takt", 0.5))).replace(".", ","), a.get("takt", 0.5), -1])
	if a.has("feld"):
		if a.feld.has("dmg"): o.append(["Feld, je halbe Sekunde", zahl(snappedf(base * float(a.feld.dmg), 0.1)) + " Schaden", a.feld.dmg, 1])
		else: o.append(["Feld, je halbe Sekunde", zahl(snappedf(base * float(a.feld.heil), 0.1)) + " Heilung", a.feld.heil, 1])
	if a.has("knall"): o.append(["Druckwelle", str(roundi(base * float(a.knall.dmg))) + " Schaden", a.knall.dmg, 1])
	if not wie.is_empty() and float(wie.f) < 1.0: o.append(["Echo", p.call(float(wie.f) * 100.0), wie.f, 1])
	if a.has("kehrt") or float(wie.get("f", 0.0)) >= 1.0: o.append(["Rückweg", "trifft erneut", 1, 1])
	if pz > 0.0: o.append(["Haltungsschaden", str(roundi(pz)), pz, 1])
	if a.has("kritplus"): o.append(["Kritische Treffer", "+" + p.call(a.kritplus), a.kritplus, 1])
	if a.has("hinrichten"): o.append(["Gegen schwer verletzte", "+" + p.call(a.hinrichten), a.hinrichten, 1])
	for g: Array in a.get("gegen", []): o.append([gegen(g).get_slice("gegen ", 1).trim_suffix(" Gegner").insert(0, "Gegen "), "+" + p.call(g[1]), g[1], 1])
	if a.has("heil"): o.append(["Heilung", str(roundi(base * float(a.heil))), a.heil, 1])
	if a.has("schild"): o.append(["Schild", p.call(roundf(a.schild)) + " Leben", a.schild, 1])
	if a.has("buff"):
		for k: String in a.buff.mods: o.append([modname(k), modwert(k, snappedf(a.buff.mods[k], 0.1)), a.buff.mods[k], 1])
		o.append(["Stärkung hält", s.call(a.buff.t), a.buff.t, 1])
	if a.kind == "taunt": o.append(["Schadensschutz", s.call(a.get("wehr", 6.0)), a.get("wehr", 6.0), 1])
	if a.has("kraft"): o.append(["Gibt Kraft", str(roundi(a.kraft)), a.kraft, 1])
	if a.has("laedt"): o.append(["Abklingzeiten der Gruppe" if a.get("wen", "") == "gruppe" else "Andere Abklingzeiten", "−" + s.call(a.laedt), a.laedt, 1])
	if a.has("rein"): o.append(["Nimmt Zustände", "ja", 1, 1])
	if a.has("wecken"): o.append(["Geweckte Leben", p.call(a.wecken), a.wecken, 1])
	if a.get("wen", "") != "" and a.kind != "taunt": o.append(["Wirkt auf", {"gruppe": "die Gruppe", "einer": "eine Figur", "selbst": "dich"}[a.wen], {"gruppe": 3, "einer": 1, "selbst": 1}[a.wen], 1])
	if a.has("status"): o.append([str(STATUS[a.status[0]]).capitalize(), s.call(a.status[1]), a.status[1], 1])
	if a.has("halt"): o.append(["Hält fest", s.call(a.halt), a.halt, 1])
	if a.has("status2"): o.append([str(STATUS[a.status2[0]]).capitalize(), s.call(a.status2[1]), a.status2[1], 1])
	if a.has("starre"): o.append(["Festgehalten", s.call(a.starre), a.starre, 1])
	if a.has("bann"): o.append(["Festgehalten", s.call(a.bann[1]), a.bann[1], 1])
	if a.has("raub"): o.append(["Geraubtes Leben", p.call(a.raub), a.raub, 1])
	if a.has("saugt"): o.append(["Vom Schaden geheilt", p.call(a.saugt), a.saugt, 1])
	if a.has("panzer"): o.append(["Schild bei Treffer", p.call(a.panzer) + " Leben", a.panzer, 1])
	if a.has("segen"): o.append(["Schild der Gruppe", p.call(a.segen.schild) + " Leben", a.segen.schild, 1])
	if a.has("nach"): for k: String in a.nach.mods: o.append(["Danach " + modname(k), modwert(k, a.nach.mods[k]), a.nach.mods[k], 1])
	if a.has("menge"): o.append(["Ab drei Getroffenen", _lohn(a.menge), a.menge.values()[0], 1])
	if a.has("tod"): for k: String in a.tod: o.append(["Bei Tötung", _lohn({k: a.tod[k]}), a.tod[k], 1])
	if a.has("cost"): o.append(["Kosten", "%d Kraft" % roundi(a.cost), a.cost, -1])
	if a.has("cd"): o.append(["Abklingzeit", s.call(a.cd), a.cd, -1])
	if a.has("gain"): o.append(["Kraftgewinn", str(roundi(a.gain)), a.gain, 1])
	if a.has("opfer"): o.append(["Eigenes Opfer", p.call(a.opfer) + " Leben", a.opfer, -1])
	o.append(["Ausführung", ("%.2f s" % sek).replace(".", ","), sek, -1])
	if a.kind == "shot" and int(a.get("n", 1)) > 1: o.append(["Fächer", "ringsum" if a.streu >= 300.0 else "%d Grad" % roundi(a.streu), a.streu, 0])
	if a.has("abprall"): o.append(["Springt weiter", "%d ×" % a.abprall, a.abprall, 1])
	if a.kind == "kette": o.append(["Sprünge", str(int(a.spruenge)), a.spruenge, 1]); if a.has("ketten"): o.append(["Ketten", str(a.ketten), a.ketten, 1])
	if a.has("strahlen"): o.append(["Bahnen", str(a.strahlen), a.strahlen, 1])
	if a.has("drei"): o.append(["Flächen", "3", 3, 1])
	if a.has("folgt"): o.append(["Fläche", "wandert mit dir" if a.folgt == "ich" else "folgt dem Ziel", 1, 1])
	if a.has("platzt"): o.append(["Explosion", m.call(a.platzt), a.platzt, 1])
	if a.has("radius"): o.append(["Radius", m.call(a.radius), a.radius, 1])
	if a.has("breite"): o.append(["Breite", m.call(float(a.breite) * 2.0), a.breite, 1])
	if a.kind in ["melee", "blink"]: o.append(["Bogen", "ringsum" if a.arc >= 360 else "%d Grad" % roundi(a.arc), a.arc, 1])
	if a.has("far"): o.append(["Vorstoß", m.call(a.far), a.far, 1])
	if not a.kind in ["buff", "heil"]: o.append(["Reichweite", m.call(a.reach), a.reach, 1])
	if a.has("sog") or a.has("zieht"): o.append(["Sog", m.call(a.zieht) if a.has("zieht") else str(roundi(a.sog)), a.get("zieht", a.get("sog", 0.0)), 1])
	var stoss := float(a.chain[0].get("push", 0.0)); if stoss > 3.5: o.append(["Rückstoß", zahl(snappedf(stoss, 0.1)), stoss, 1])
	return o
static func _lohn(v: Dictionary) -> String: return "+%d Kraft" % roundi(v.kraft) if v.has("kraft") else "+%s %% Leben" % zahl(v.heil) if v.has("heil") else "−%s s" % zahl(v.cd)
# --- Eigenschaften der Gegner ---
## Art -> [Symbol, Kurzwort, was es heisst, was hilft]. {p} = Prozentwert der Regel
const EIGEN := {
	"gepanzert": ["ruestung", "gepanzert", "Treffer richten {p} % weniger Schaden an.", "Wucht und Fluch gehen hindurch, auch Brand, Gift und Blutung. Mit gebrochener Haltung schützt der Panzer nicht."],
	"schwarm": ["geschosse", "Schwarm", "Viele auf einmal, jeder mit wenig Leben.", "Was mehrere zugleich trifft, schadet ihnen {p} % mehr."],
	"stuetzer": ["aura_schaden", "stärkt andere", "Alle ringsum nehmen {p} % weniger Schaden und schlagen {q} % härter zu.", "Zuerst ausschalten. Auch eine gebrochene Haltung unterbricht die Wirkung."],
	"anfaellig": ["s_", "anfällig", "Nimmt {p} % mehr Schaden durch {t}.", ""],
	"widersteht": ["s_", "widersteht", "Nimmt {p} % weniger Schaden durch {t}, außer mit gebrochener Haltung.", ""]}
const EIGEN_FARBE := {"gepanzert": Color(0.80, 0.86, 0.92), "schwarm": Color(0.95, 0.82, 0.58), "stuetzer": Color(1.0, 0.56, 0.42), "anfaellig": Color(1.0, 0.78, 0.34), "widersteht": Color(0.62, 0.70, 0.76)}
static func und(l: Array) -> String: return str(l[0]) if l.size() == 1 else ", ".join(l.slice(0, -1)) + " und " + str(l[-1])
static func schulen(l: Array) -> String: return und(l.map(func(t: String) -> String: return TAG[t]))
## Alles zu einem Gegner: je Eigenschaft [Art, Kurzwort, Erklaerung mit Hilfe]
static func eigen(e: Dictionary) -> Array:
	var o := []
	for k: String in EIGEN:
		if not e.has(k): continue
		var p: float = {"gepanzert": 1.0 - Rules.PANZER, "stuetzer": Rules.STUETZE.schutz / 100.0, "widersteht": 1.0 - Rules.WIDERSTEHT}.get(k, Rules.ANFAELLIG - 1.0); var q: Array = EIGEN[k]; var li: bool = e[k] is Array
		var s: String = (str(q[2]) + " " + str(q[3])).strip_edges().replace("{p}", str(roundi(p * 100.0))).replace("{q}", str(Rules.STUETZE.schaden)).replace("{t}", schulen(e[k]) if li else "")
		o.append([k, "%s: %s" % [q[1], ", ".join(e[k].map(func(t: String) -> String: return TAG[t]))] if li else q[1], s])
	return o
