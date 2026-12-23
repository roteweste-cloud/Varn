class_name Save
## Speicherdateien als JSON. Erst fertig schreiben, dann tauschen; der vorige Stand bleibt als .alt erhalten.
const PLAETZE := ["auto", "1", "2", "3"]
static var ordner := "user://"
## Bot und Tests schreiben in einen eigenen Ordner, nie in die echten Spielstaende.
static func probe_ordner() -> void:
	ordner = "user://probe_%d/" % OS.get_process_id(); DirAccess.make_dir_recursive_absolute(ordner)
static func probe_weg() -> void:
	if not ordner.begins_with("user://probe_"): return
	for f: String in DirAccess.get_files_at(ordner): DirAccess.remove_absolute(ordner + f)
	DirAccess.remove_absolute(ordner)
static func pfad(p: String) -> String: return ordner + "spielstand_%s.json" % p

static func schreiben(p: String) -> bool:
	var ziel := pfad(p); var f := FileAccess.open(ziel + ".neu", FileAccess.WRITE)
	if f == null: return false
	var ok := f.store_string(JSON.stringify(State.to_dict())); f.close()
	if not ok or _lesen(ziel + ".neu").is_empty(): return false
	if FileAccess.file_exists(ziel): DirAccess.rename_absolute(ziel, ziel + ".alt")
	return DirAccess.rename_absolute(ziel + ".neu", ziel) == OK

## Aus dem Abspann fuehrt "Fortsetzen" wieder vor die Glocke, nicht in die laufende Flucht.
static func kopiere(von: String, nach: String) -> bool:
	var d := daten(von); if d.is_empty(): return false
	d.wann = Time.get_datetime_string_from_system(false, true); var f := FileAccess.open(pfad(nach) + ".neu", FileAccess.WRITE); if f == null: return false
	var ok := f.store_string(JSON.stringify(d)); f.close(); return ok and DirAccess.rename_absolute(pfad(nach) + ".neu", pfad(nach)) == OK

static func _lesen(datei: String) -> Dictionary:
	if not FileAccess.file_exists(datei): return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(datei)) != OK or not j.data is Dictionary: return {}
	return j.data

static func daten(p: String) -> Dictionary:
	var d := _lesen(pfad(p))
	return d if not d.is_empty() else _lesen(pfad(p) + ".alt")

static func laden(p: String) -> bool:
	var d := daten(p)
	return not d.is_empty() and State.from_dict(d)

static func zeile(p: String) -> String:
	var d := daten(p); var n := "Automatisch" if p == "auto" else "Platz " + p
	if d.is_empty(): return n + "  ·  leer"
	var h: Dictionary = d.helden.held; var s := 1
	for i in Hero.SCHWELLEN.size(): if int(h.xp) >= Hero.SCHWELLEN[i]: s = i + 1
	var ort: String = Gebiete.D.get(d.get("gebiet", "markt"), {"name": "?"}).name
	return "%s  ·  %s, %s %d  ·  %s  ·  %d:%02d h  ·  %s" % [n, h.name, SkillTree.quelle(h.klasse).name, s, ort, int(d.zeit) / 3600, int(d.zeit) / 60 % 60, str(d.wann).substr(0, 16)]

static func neuester() -> String:
	var best := ""; var wann := ""
	for p: String in PLAETZE:
		var d := daten(p)
		if not d.is_empty() and str(d.wann) > wann: wann = d.wann; best = p
	return best
