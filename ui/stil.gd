class_name Stil
## Aussehen der ganzen Oberflaeche: Schriften, Bilder und Rahmen. Alle Bilder sind doppelt so gross gezeichnet, wie sie bei 1280x800 erscheinen.
const O := "res://art/ui/"
static var _bilder := {}
static var _schriften := {}
static func bild(n: String) -> Texture2D:
	if not _bilder.has(n):
		var t: Texture2D = null
		for e: String in [".png", ".webp"]: if ResourceLoader.exists(O + n + e): t = load(O + n + e); break
		if t == null: push_warning("Bild fehlt: " + n)
		_bilder[n] = t
	return _bilder[n]
static func gibt(n: String) -> bool: return ResourceLoader.exists(O + n + ".png") or ResourceLoader.exists(O + n + ".webp")

# --- Schrift ---
## Alegreya laeuft kleiner als die alte Schrift, deshalb gleicht px() die Groesse an.
static func px(gr: int) -> int: return maxi(roundi(gr * 1.13), 17)
static func schrift(art := "text") -> Font:
	if not _schriften.has(art):
		var v := FontVariation.new(); var q: Array = {"text": ["Alegreya", 500], "fett": ["Alegreya", 700], "kursiv": ["Alegreya-Kursiv", 500], "titel": ["Cinzel", 640], "eng": ["Alegreya", 500], "engfett": ["Alegreya", 700]}[art]
		v.base_font = load(O + "schrift/%s.ttf" % q[0]); v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): q[1]}
		if art.begins_with("eng"): v.spacing_top = -2; v.spacing_bottom = -3   # enge Zeilen fuer lange Listen
		v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
		v.fallbacks = ([load(O + "schrift/Alegreya.ttf")] if art == "titel" else []) + [ThemeDB.fallback_font]; _schriften[art] = v
	return _schriften[art]

# --- Rahmen ---
## Neun Felder: Ecken bleiben, Kanten und Mitte dehnen sich. rand in Bildschirmpunkten, mass = Verkleinerung der Vorlage
static func neun(ci: CanvasItem, n: String, r: Rect2, rand: float, f := Color.WHITE, mitte := true, mass := 0.5, wiederholt := false) -> void:
	var t := bild(n); if t == null: return
	rand = minf(rand, minf(r.size.x, r.size.y) * 0.5); var q := rand / mass; var g := t.get_size(); q = minf(q, minf(g.x, g.y) * 0.5)
	var sx := [0.0, q, g.x - q, g.x]; var sy := [0.0, q, g.y - q, g.y]; var zx := [r.position.x, r.position.x + rand, r.end.x - rand, r.end.x]; var zy := [r.position.y, r.position.y + rand, r.end.y - rand, r.end.y]
	for i in 3: for j in 3:
		if (i == 1 and j == 1 and not mitte) or zx[i + 1] - zx[i] < 0.01 or zy[j + 1] - zy[j] < 0.01: continue
		var z := Rect2(zx[i], zy[j], zx[i + 1] - zx[i], zy[j + 1] - zy[j]); var s := Rect2(sx[i], sy[j], maxf(sx[i + 1] - sx[i], 1.0), maxf(sy[j + 1] - sy[j], 1.0))
		if wiederholt and (i == 1) != (j == 1):   # Muster der Kanten aneinanderreihen statt dehnen
			var a := 0 if i == 1 else 1; var m := maxi(roundi(z.size[a] / (s.size[a] * mass)), 1); z.size[a] /= m
			for k in m: ci.draw_texture_rect_region(t, z, s, f); z.position[a] += z.size[a]
			continue
		ci.draw_texture_rect_region(t, z, s, f)
## Drei Felder: die Enden wachsen mit der Hoehe, die Mitte dehnt sich. ende in Pixeln der Vorlage
static func drei(ci: CanvasItem, n: String, r: Rect2, ende: float, f := Color.WHITE) -> void:
	var t := bild(n); if t == null: return
	var g := t.get_size(); var e := minf(ende * r.size.y / g.y, r.size.x * 0.5)
	for q: Array in [[r.position.x, e, 0.0, ende], [r.position.x + e, r.size.x - 2.0 * e, ende, g.x - 2.0 * ende], [r.end.x - e, e, g.x - ende, ende]]:
		if q[1] > 0.01: ci.draw_texture_rect_region(t, Rect2(q[0], r.position.y, q[1], r.size.y), Rect2(q[2], 0, q[3], g.y), f)
## Geschnitzte Leiste um eine Tafel, r ist die Tafel ohne den Ueberstand. Die Kerben der Kanten werden aneinandergereiht
static func leiste(ci: CanvasItem, r: Rect2, f := Color.WHITE) -> void: neun(ci, "leiste", r.grow(3), 18.0, f, false, 0.5, true)
## Gekachelte Flaeche aus Schiefer, Leder oder Pergament
static func flaeche(ci: CanvasItem, n: String, r: Rect2, f := Color.WHITE) -> void: ci.draw_texture_rect_region(bild(n), r, Rect2(r.position * 2.0, r.size * 2.0), f)
static func symbol(ci: CanvasItem, n: String, c: Vector2, gr: float, f := Color.WHITE) -> void:
	var t := bild("symbol/" + n); if t: ci.draw_texture_rect(t, Rect2(c - Vector2(gr, gr) * 0.5, Vector2(gr, gr)), false, f)
## Gemaltes Bild einer Faehigkeit oder eines Passivs (art/ui/kachel). Falsch, wenn es noch keins gibt, dann bleibt das gezeichnete Symbol
static func kachel(ci: CanvasItem, n: String, c: Vector2, gr: float, f := Color.WHITE) -> bool:
	if not _da("kachel/" + n): return false
	ci.draw_texture_rect(bild("kachel/" + n), Rect2(c - Vector2(gr, gr) * 0.5, Vector2(gr, gr)), false, f); return true
## Dasselbe im Umriss eines Medaillons: ecken und drehung wie der Rahmen, r = Innenmass
static func kachel_form(ci: CanvasItem, n: String, c: Vector2, r: float, ecken: int, drehung: float, f := Color.WHITE) -> void:
	var p := PackedVector2Array(); var uv := PackedVector2Array()
	for i in ecken: var v := Vector2.from_angle(TAU * i / ecken + drehung); p.append(c + v * r); uv.append(Vector2(0.5, 0.5) + v * 0.49)
	ci.draw_polygon(p, PackedColorArray([f]), uv, bild("kachel/" + n))
static var _gibt := {}
static func _da(n: String) -> bool:
	if not _gibt.has(n): _gibt[n] = gibt(n)
	return _gibt[n]
## Bild ohne Verzerrung in ein Feld legen, Ueberstand abschneiden. oben = wie weit der Ausschnitt nach oben rueckt (0 bis 1)
static func fuellend(ci: CanvasItem, n: String, r: Rect2, f := Color.WHITE, oben := 0.5) -> void:
	var t := bild(n); if t == null: return
	var g := t.get_size(); var s := minf(g.x / r.size.x, g.y / r.size.y); var q := r.size * s; ci.draw_texture_rect_region(t, r, Rect2(Vector2((g.x - q.x) * 0.5, (g.y - q.y) * oben), q), f)
## Ausschnitt aus einem Portraet rund ums Gesicht. breit = gezeigter Anteil der Bildbreite
static func gesicht(ci: CanvasItem, wer: String, r: Rect2, breit: float, f := Color.WHITE) -> void:
	var t := bild("portraet/" + wer); if t == null: return
	var g := t.get_size(); var q := Vector2(g.x * breit, g.x * breit * r.size.y / r.size.x); var o := Vector2(clampf(g.x * 0.47 - q.x * 0.5, 0.0, g.x - q.x), clampf(g.y * 0.43 - q.y * 0.46, 0.0, g.y - q.y)); ci.draw_texture_rect_region(t, r, Rect2(o, q), f)

## Bild, dessen Raender sich in den Untergrund aufloesen. aus = Breite des Verlaufs links, oben, rechts, unten in Anteilen des Feldes
static func weich(ci: CanvasItem, t: Texture2D, r: Rect2, quelle: Rect2, aus: Vector4, f := Color.WHITE) -> void:
	const N := 16
	var p := PackedVector2Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var g := t.get_size()
	var a := func(v: float, von: float, bis: float) -> float: return (smoothstep(0.0, von, v) if von > 0.0 else 1.0) * (smoothstep(0.0, bis, 1.0 - v) if bis > 0.0 else 1.0)
	for j in N + 1: for i in N + 1:
		var u := Vector2(i, j) / N; p.append(r.position + r.size * u); uv.append((quelle.position + quelle.size * u) / g); c.append(Color(f, f.a * a.call(u.x, aus.x, aus.z) * a.call(u.y, aus.y, aus.w)))
		if i < N and j < N: var k := j * (N + 1) + i; ix.append_array([k, k + 1, k + N + 2, k, k + N + 2, k + N + 1])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), ix, p, c, uv, PackedInt32Array(), PackedFloat32Array(), t.get_rid())

# --- Zuordnung ---
static func ding(it: Dictionary) -> String:
	var n := "ding/" + Items.bild(it)
	return n if _da(n) else platzsymbol(str(it.get("slot", "")))
## Zeichen fuer einen leeren Platz oder ein Ding ohne Gemaelde. s = Art oder Platz
const PLATZSYMBOL := {"waffe": "p_waffe", "haupthand": "p_waffe", "nebenhand": "schutz", "helm": "regel", "ruestung": "p_ruestung", "umhang": "schleier", "handschuhe": "kraft", "guertel": "m_beute", "stiefel": "p_stiefel", "amulett": "p_talisman", "ring": "p_ring", "ring1": "p_ring", "ring2": "p_ring", "relikt": "geist"}
static func platzsymbol(s: String) -> String: return "symbol/" + str(PLATZSYMBOL.get(s, "gross"))
const KOPF := {"grete": "bergerin", "ollo3": "ollo2", "salz": "salzling", "alle_molen": "mole"}
static func sprecher(wer: String) -> String:
	if wer == "held": return figur(State.held())
	return KOPF.get(wer, wer)
## Name des Aussehens einer Spielfigur, zugleich Name von Portraet und Ganzfigur
static func figur(h: Hero) -> String: return h.bild()
## Symbol eines Baumknotens: seine Schule, sonst sein wichtigster Wert
static func knoten(k: Dictionary, baum: SkillTree = null) -> String:
	if baum and k.art in ["gross", "regel", "synergie"] and _da("kachel/" + baum.kachel(k.id)): return baum.kachel(k.id)
	if k.skill != "": return k.skill
	if k.art in ["regel", "synergie"]: return k.art
	for m: String in k.mods: if float(k.mods[m]) > 0.0: return m
	for t: Dictionary in k.extra.get("bei", []): if t.has("tag"): return "s_" + str(t.tag)
	for g: Array in k.extra.get("gegen", []): if gibt("symbol/st_" + str(g[0])): return "st_" + str(g[0])
	return "gross"
## Kategorie eines Werts, bestimmt Form und Farbe kleiner Knoten im Baum: angriff, schutz, attribut, kraft oder zustand
static func kategorie(mod: String) -> String:
	if mod in SkillTree.ATTR: return "attribut"
	if mod in ["leben", "leben_p", "ruestung", "haltung_p", "schutz", "heilung", "heilung_selbst", "schilde", "lebensraub", "regen", "dornen", "tempo", "rollen", "aura_schutz"]: return "schutz"
	if mod in ["gewinn", "kosten", "abkling", "fund"]: return "kraft"
	return "zustand" if mod in ["dauer", "zustand_schaden", "s_gift", "s_blut"] else "angriff"
