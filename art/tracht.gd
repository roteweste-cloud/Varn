class_name Tracht
## Uebersetzt angelegte Gegenstaende in Modellteile. teile: Platz -> [Linie, Stufe, Farbton oder null]
## Leere Plaetze behalten das Aussehen aus CharacterBuilder.LOOKS.
const SICHTBAR := ["helm", "ruestung", "handschuhe", "guertel", "stiefel", "haupthand", "nebenhand"]
## Ruestung: Schnitt, Textur, Farbe, Guertelzeug, Schulterstueck, Schale [Muster, Farbe, Rauheit, Metall, Teile, Dicke]
const LEDER := [["Peasant", "T_Peasant_2_BaseColor", Color(1.0, 0.80, 0.42), false, false], ["Ranger", "T_Ranger_3_BaseColor", Color(0.58, 0.54, 0.52), false, false], ["Ranger", "T_Ranger_2_BaseColor", Color(0.80, 0.74, 0.70), true, false], ["Ranger", "T_Ranger_3_BaseColor", Color(0.62, 0.80, 0.98), true, true], ["Ranger", "T_Ranger_3_BaseColor", Color(1.10, 1.14, 1.20), true, true]]
const PANZER := [["Peasant", "T_Peasant_3_BaseColor", Color(0.86, 0.78, 0.70), false, false, ["kork", Color(0.52, 0.36, 0.22), 0.9, 0.0, "voll", 0.022]], ["Ranger", "T_Ranger_3_BaseColor", Color(0.66, 0.64, 0.64), true, false, ["ketten", Color(0.62, 0.64, 0.66), 0.42, 0.85, "lang", 0.010]], ["Ranger", "T_Ranger_2_BaseColor", Color(0.62, 0.72, 0.70), true, false, ["schuppen", Color(0.42, 0.62, 0.56), 0.4, 0.7, "lang", 0.014]], ["Ranger", "T_Ranger_3_BaseColor", Color(0.62, 0.70, 0.82), true, true, ["", Color(0.60, 0.68, 0.76), 0.3, 0.9, "voll", 0.018]], ["Ranger", "T_Ranger_BaseColor", Color(0.62, 0.50, 0.40), true, true, ["", Color(0.88, 0.64, 0.34), 0.28, 0.9, "voll", 0.020]]]
const HAND := [Color(0.66, 0.58, 0.46), Color(0.42, 0.30, 0.20), Color(0.30, 0.38, 0.38), Color(0.18, 0.24, 0.28), Color(0.80, 0.82, 0.86)]
const FAUST := [["leder", Color(0.40, 0.28, 0.20), 0.7, 0.0], ["leder", Color(0.28, 0.18, 0.14), 0.6, 0.0], ["ketten", Color(0.60, 0.62, 0.64), 0.4, 0.85], ["", Color(0.70, 0.32, 0.24), 0.35, 0.3], ["", Color(0.86, 0.60, 0.32), 0.28, 0.9]]
const STIEFEL := [Color(0.92, 0.80, 0.66), Color(0.62, 0.56, 0.52), Color(0.48, 0.42, 0.40), Color(0.62, 0.50, 0.40), Color(0.42, 0.62, 0.70)]
const GURT := [Color(1.1, 0.96, 0.72), Color(0.90, 0.68, 0.48), Color(0.60, 0.52, 0.50), Color(0.52, 0.66, 0.78), Color(1.15, 0.86, 0.46)]
## Teile der Schale -> Knochen
const ZONEN := {"brust": ["spine_02", "spine_03"], "lang": ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"], "voll": ["spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"]}
const UNTER_KAPUZE := {"sefka": "Hair_Long", "schatten": "Hair_Buzzed", "schatten_w": "Hair_BuzzedFemale"}
const STABART := {"glut": "glut", "glut_w": "glut", "moench": "kerze", "moench_w": "kerze", "iven": "kerze", "dorrin": "salz"}

static func aussehen(look: String, teile: Dictionary) -> Dictionary:
	var d: Dictionary = CharacterBuilder.LOOKS[look].duplicate(true); if teile.is_empty() or not d.has("body"): return d   # Wesen ohne Menschenleib tragen ihre Sachen unsichtbar
	var g := "Female_" if "Female" in d.body else "Male_"; var schalen := []; var faerben := {}
	var weg := func(w: Array) -> void: d.parts = (d.parts as Array).filter(func(x: String) -> bool: return not w.any(func(y: String) -> bool: return y in x))
	if teile.has("ruestung"):
		var q: Array = teile.ruestung; var r: Array = (PANZER if q[0] == "panzer" else LEDER)[q[1] - 1]; weg.call(["_Arms", "_Body", "_Legs", "Pauldron"]); var bracer: bool = CharacterBuilder.LOOKS[look].parts.any(func(x: String) -> bool: return "Bracer" in x)
		d.parts.append_array([g + r[0] + "_Arms", g + r[0] + "_Body", g + r[0] + "_Legs"]); if bracer: d.parts.append(g + "Ranger_Arms_Bracer")
		if r[3]: d.parts.append(g + "Ranger_Body_Belts")
		if r[4]: d.parts.append(g + "Ranger_Acc_Pauldron" + ("s" if g == "Female_" else ""))
		var f: Color = r[2]; if q[2] != null: f = q[2]
		d.skin = r[1]; d.tint = (d.tint as Color).lerp(f, 0.72)
		if r.size() > 5:
			var s: Array = r[5].duplicate(); if q[2] != null: s[1] = q[2]
			schalen.append(s)
	if teile.has("guertel"): weg.call(["Body_Belts"]); d.parts.append(g + "Ranger_Body_Belts"); faerben["Body_Belts"] = _ton(teile.guertel, GURT)
	if teile.has("stiefel"):
		weg.call(["Feet"]); d.parts.append(g + "Ranger_Feet_Boots"); if teile.stiefel[1] >= 4: d.parts.append(g + "Ranger_Feet_Knee" + ("pads" if g == "Female_" else "Pads"))
		faerben["Feet"] = _ton(teile.stiefel, STIEFEL)
	if teile.has("handschuhe"):
		var q: Array = teile.handschuhe
		if q[0] == "faeuste": var f: Array = FAUST[q[1] - 1]; schalen.append([f[0], q[2] if q[2] != null else f[1], f[2], f[3], "faust", 0.010]); weg.call(["Bracer"])
		else: schalen.append(["leder", _ton(q, HAND), 0.75, 0.0, "hand", 0.004])
	if teile.has("helm"):
		var kapuze: bool = (d.parts as Array).any(func(x: String) -> bool: return "Hood" in x); weg.call(["Hood"]); if kapuze and UNTER_KAPUZE.has(look): d.parts.append(UNTER_KAPUZE[look])
		d["hut"] = teile.helm
	if teile.has("haupthand"): d["right"] = teile.haupthand; if teile.haupthand[0] in ["grossklinge", "grossaxt", "stab", "harpune"]: d.erase("left"); d["zweihand"] = true
	if teile.has("nebenhand"): d["left"] = teile.nebenhand
	elif teile.has("haupthand"): d.erase("left")
	d["stabart"] = STABART.get(look, "salz"); d["schalen"] = schalen; d["faerben"] = faerben; return d
static func _ton(q: Array, li: Array) -> Color: return q[2] if q[2] != null else li[q[1] - 1]

static func ding(q: Array, art: String) -> Node3D:
	var f: Color = q[2] if q.size() > 2 and q[2] != null else Color(0, 0, 0, 0); var t: int = q[1]
	match q[0]:
		"klinge", "kurzklinge", "dolch", "grossklinge": return Schmiede.klinge(q[0], t, f)
		"axt", "grossaxt": return Schmiede.axt(q[0] == "grossaxt", t, f)
		"wurfspeer", "harpune": return Schmiede.speer(q[0] == "wurfspeer", t, f)
		"stab", "kurzstab": return Schmiede.stab(q[0] == "kurzstab", t, art, f)
		"schild": return Schmiede.schild(t, f)
		"fokus": return Schmiede.fokus(t, f)
		"laterne": return Schmiede.laterne(t, f)
		"netz": return Schmiede.netz(t, f)
	return Node3D.new()

## Haut aus dem Koerpernetz: alle Dreiecke einer Zone, entlang der Normalen aufgedickt. Bewegt sich mit dem Skelett.
static var _sch := {}
static func schale(mesh: Mesh, skin: Skin, skel: Skeleton3D, zone: String, dick: float) -> Mesh:
	var key := [mesh, zone, dick]; if _sch.has(key): return _sch[key]
	var an := {}
	for i in skin.get_bind_count():
		var bn := str(skin.get_bind_name(i)); if bn == "": bn = skel.get_bone_name(skin.get_bind_bone(i))
		if zone == "hand" or zone == "faust": an[i] = ["hand_", "index_", "middle_", "ring_", "pinky_", "thumb_"].any(func(h: String) -> bool: return bn.begins_with(h)) or (zone == "faust" and bn.begins_with("lowerarm"))
		else: an[i] = bn in ZONEN[zone]
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s); for c: int in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_TEX_UV2]: arr[c] = null
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]; var ve: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var no: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var per := bo.size() / ve.size(); var uv := PackedVector2Array(); uv.resize(ve.size()); var ok := PackedByteArray(); ok.resize(ve.size())
		for v in ve.size():
			var w := 0.0; for k in per: if an[bo[v * per + k]]: w += we[v * per + k]
			ok[v] = int(w > 0.5); uv[v] = Vector2(atan2(ve[v].x, ve[v].z) * 0.16 if absf(ve[v].x) < 0.22 else ve[v].z, ve[v].y if absf(ve[v].x) < 0.22 else ve[v].x) * 7.0
		var ni := PackedInt32Array(); for t in range(0, idx.size(), 3): if ok[idx[t]] and ok[idx[t + 1]] and ok[idx[t + 2]]: ni.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if ni.is_empty(): continue
		for v in ve.size(): ve[v] += no[v] * dick
		arr[Mesh.ARRAY_VERTEX] = ve; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ni; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	_sch[key] = out; return out
## Haar unter dem Hutrand
static func gestutzt(mesh: Mesh, hoehe: float) -> Mesh:
	var key := [mesh, "haar", hoehe]; if _sch.has(key): return _sch[key]
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s); for c: int in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_TEX_UV2]: arr[c] = null
		var ve: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var ni := PackedInt32Array()
		for t in range(0, idx.size(), 3): if maxf(ve[idx[t]].y, maxf(ve[idx[t + 1]].y, ve[idx[t + 2]].y)) < hoehe: ni.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if ni.is_empty(): continue
		arr[Mesh.ARRAY_INDEX] = ni; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() / ve.size() == 8 else 0); out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	_sch[key] = out; return out

## Angelegte Gegenstaende -> Modellteile. Einzelstuecke haben eigene Farben, der Rest folgt Linie und Stufe
const EINZEL := {"zollhaken": ["klinge", 2, Color(0.60, 0.36, 0.30)], "siebenschlag": ["grossklinge", 5, null], "schuldschein": ["dolch", 4, Color(0.62, 0.46, 0.72)], "witwenmacher": ["axt", 4, null], "mutters_eisen": ["harpune", 3, null], "lotsenlicht": ["stab", 5, Color(1.0, 0.86, 0.46)], "senkblei": ["stab", 3, Color(0.42, 0.66, 1.0)], "seitenstich": ["kurzklinge", 4, Color(0.46, 0.74, 0.72)], "vorschlag": ["grossaxt", 4, Color(0.44, 0.42, 0.46)], "abschiedsgruss": ["wurfspeer", 4, Color(0.80, 0.56, 0.44)], "zeigestock": ["kurzstab", 2, Color(0.90, 0.62, 1.0)], "kirchentuer": ["schild", 3, Color(0.44, 0.26, 0.18)], "jontes_laterne": ["laterne", 2, Color(1.0, 0.80, 0.42)], "letztes_netz": ["netz", 1, null], "taucherglocke": ["taucherglocke", 3, null], "taufkleid": ["leder", 5, Color(1.25, 1.18, 1.02)], "panzer": ["panzer", 3, Color(0.40, 0.40, 0.30)], "langfinger": ["handschuhe", 4, Color(0.10, 0.10, 0.12)], "schankgurt": ["guertel", 2, null], "ebbstiefel": ["stiefel", 5, Color(0.34, 0.78, 0.76)]}
static func teile(ausr: Dictionary) -> Dictionary:
	var o := {}
	for p: String in SICHTBAR:
		var it: Dictionary = ausr.get(p, {}); if it.is_empty(): continue
		if it.has("einzel") and EINZEL.has(it.einzel): o[p] = EINZEL[it.einzel]; continue
		var l: String = Items.Dinge.BASIS.get(it.get("basis", ""), {}).get("linie", {"helm": "mutze", "ruestung": "leder"}.get(p, it.typ if it.typ != "" else p)); if int(it.haende) == 2: l = {"klinge": "grossklinge", "axt": "grossaxt"}.get(l, l)
		o[p] = [l, clampi(int(it.tier), 1, 5), null]
	return o
