class_name Save
## Speicherdateien als JSON. Erst fertig schreiben, dann tauschen; der vorige Stand bleibt als .alt erhalten.
const PLAETZE := ["auto", "1", "2", "3"]
## Staende von vor Version 3 des Spiels: Gruppe, Punkte und Geschichte passen nicht mehr. Sie bleiben sichtbar und werden vor dem Ueberschreiben gesichert
const AB := 4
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
	_sichere_alten(p)
	if FileAccess.file_exists(ziel): DirAccess.rename_absolute(ziel, ziel + ".alt")
	return DirAccess.rename_absolute(ziel + ".neu", ziel) == OK

static func veraltet(d: Dictionary) -> bool: return not d.is_empty() and int(d.get("version", 0)) < AB
static func fortsetzbar(p: String) -> bool: var d := daten(p); return not d.is_empty() and not veraltet(d)
static func _sichere_alten(p: String) -> void:
	for q: String in [pfad(p), pfad(p) + ".alt"]:
		var d := _lesen(q); if not veraltet(d): continue
		var ziel := ordner + "vor_version_3_%s_%s.json" % [p, str(d.get("wann", "")).replace(":", "-").replace(" ", "_")]
		if not FileAccess.file_exists(ziel): DirAccess.copy_absolute(q, ziel)

## Aus dem Abspann fuehrt "Fortsetzen" wieder vor die Glocke, nicht in die laufende Flucht.
static func kopiere(von: String, nach: String) -> bool:
	var d := daten(von); if d.is_empty(): return false
	_sichere_alten(nach); d.wann = Time.get_datetime_string_from_system(false, true); var f := FileAccess.open(pfad(nach) + ".neu", FileAccess.WRITE); if f == null: return false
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
	return not d.is_empty() and not veraltet(d) and State.from_dict(d)

static func zeile(p: String) -> String:
	var d := daten(p); var n := "Automatisch" if p == "auto" else "Platz " + p
	if d.is_empty(): return n + "  ·  leer"
	var h: Dictionary = d.helden.held; var war := Kapitel.jetzt; Kapitel.jetzt = str(d.get("kapitel", "prolog")) if Kapitel.D.has(d.get("kapitel", "prolog")) else "prolog"; var s := Hero.stufe_bei(int(h.xp)); Kapitel.jetzt = war
	if veraltet(d): return "%s  ·  %s, Stufe %d  ·  aus Version 2, dort noch spielbar  ·  %s" % [n, h.name, s, str(d.wann).substr(0, 16)]
	var ort: String = Gebiete.D.get(d.get("gebiet", "markt"), {"name": "?"}).name
	return "%s  ·  %s, %s %d  ·  %s  ·  %d:%02d h  ·  %s" % [n, h.name, Abilities.klassenname(h.klasse, h.get("gestalt", "")), s, ort, int(d.zeit) / 3600, int(d.zeit) / 60 % 60, str(d.wann).substr(0, 16)]

static func neuester() -> String:
	var best := ""; var wann := ""
	for p: String in PLAETZE:
		var d := daten(p)
		if not d.is_empty() and not veraltet(d) and str(d.wann) > wann: wann = d.wann; best = p
	return best
