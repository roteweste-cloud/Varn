extends Node
## Sucht neue Versionen auf GitHub, laedt und prueft das Paket und tauscht die Spieldateien aus.
## Ablauf: laden, Pruefsumme, entpacken nach user://update, das entpackte neue Spiel als Helfer starten, beenden.
## Der Helfer (--installiere) wartet auf das Ende des alten Spiels, tauscht die Dateien und startet neu.
const QUELLE := "https://api.github.com/repos/roteweste-cloud/Varn/releases/latest"
const PAKETE := "https://github.com/roteweste-cloud/Varn/releases/download/"
const SEITE := "https://github.com/roteweste-cloud/Varn/releases/latest"
const LAGER := "user://update"
const ALT := ".varn-alt"
const NEU := ".varn-neu"
enum {RUHE, SUCHT, AKTUELL, NEUES, LAEDT, ENTPACKT, FEHLER}
var zustand := RUHE
var meldung := ""
## Angebotene Version: version, notizen, url, groesse, summe
var neu := {}
## Das Ergebnis des letzten Updates zeigt das Titelbild nur einmal
var gemeldet := false
var _http: HTTPRequest
var _faden: Thread
var _bytes := 0
var _still := 0.0

static func version() -> String: return str(ProjectSettings.get_setting("application/config/version"))
static func moeglich() -> bool: return OS.has_feature("template") and paket() != ""
static func paket() -> String:
	if OS.has_feature("windows"): return "Varn-Windows-ARM64.zip" if OS.has_feature("arm64") else "Varn-Windows-x64.zip" if OS.has_feature("x86_64") else ""
	return "Varn-SteamDeck.tar.gz" if OS.has_feature("linux") and OS.has_feature("x86_64") else ""
static func programm() -> String: return "Varn.exe" if OS.has_feature("windows") else "Varn.x86_64"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; set_process(false); var a := OS.get_cmdline_user_args(); var i := a.find("--installiere")
	if i >= 0 and a.size() > i + 1: _installiere(a[i + 1]); return
	if not moeglich() or not Game._echt() or DisplayServer.get_name() == "headless": return
	if "--aktualisiert" in a: get_window().grab_focus.call_deferred()
	_raeume_auf()
	if Game.update_suchen: suche()

# --- Suchen ---
func suche() -> void:
	if not moeglich() or zustand in [SUCHT, LAEDT, ENTPACKT]: return
	zustand = SUCHT; meldung = ""; _anfrage("", 15.0, _gefunden)
	if _http.request(QUELLE, ["User-Agent: Varn", "Accept: application/vnd.github+json"]) != OK: _scheitert("Die Suche nach Updates ließ sich nicht starten.")
func _anfrage(datei: String, frist: float, fertig: Callable) -> void:
	_http_weg(); _http = HTTPRequest.new(); _http.use_threads = true; _http.timeout = frist; _http.download_file = datei; add_child(_http); _http.request_completed.connect(fertig)
func _http_weg() -> void:
	if _http != null: _http.cancel_request(); _http.queue_free(); _http = null
func _scheitert(s: String) -> void: zustand = FEHLER; meldung = s; set_process(false); _http_weg()
func _gefunden(r: int, code: int, _k: PackedStringArray, inhalt: PackedByteArray) -> void:
	_http_weg()
	if r != HTTPRequest.RESULT_SUCCESS: _scheitert("Keine Verbindung zu GitHub. Das Spiel läuft auch ohne Internet."); return
	if code != 200: _scheitert("GitHub antwortet gerade nicht wie erwartet (%d). Versuch es später noch einmal." % code); return
	var q: Variant = JSON.parse_string(inhalt.get_string_from_utf8())
	if not q is Dictionary or teile(str(q.get("tag_name", ""))).is_empty(): _scheitert("Die Antwort von GitHub war nicht lesbar."); return
	if not neuer(q.tag_name, version()): zustand = AKTUELL; return
	neu = lies(q, paket())
	if neu.is_empty(): _scheitert("Version %s ist da, aber das Paket für dieses Gerät fehlt oder ist unvollständig." % str(q.tag_name).trim_prefix("v")); return
	zustand = NEUES
## "v1.10.2" -> [1, 10, 2], leer wenn es keine Version ist
static func teile(s: String) -> Array:
	var z := []
	for t: String in s.trim_prefix("v").split("."):
		if not t.is_valid_int() or int(t) < 0: return []
		z.append(int(t))
	return z
static func neuer(a: String, b: String) -> bool:
	var x := teile(a); var y := teile(b)
	for i in maxi(x.size(), y.size()):
		var p: int = x[i] if i < x.size() else 0; var q: int = y[i] if i < y.size() else 0
		if p != q: return p > q
	return false
## Holt aus der Antwort das passende Paket. Ohne Pruefsumme oder mit fremder Adresse gilt es als unbrauchbar.
static func lies(q: Dictionary, name_: String) -> Dictionary:
	var liste: Variant = q.get("assets"); if not liste is Array: return {}
	for p: Variant in liste:
		if not p is Dictionary or p.get("name") != name_: continue
		var url := str(p.get("browser_download_url", "")); var summe := str(p.get("digest", "")); var gr := int(p.get("size", 0))
		if not url.begins_with(PAKETE) or not summe.begins_with("sha256:") or summe.length() != 71 or gr <= 0: return {}
		return {"version": str(q.tag_name).trim_prefix("v"), "notizen": notizen(str(q.get("body", ""))), "url": url, "groesse": gr, "summe": summe.trim_prefix("sha256:").to_lower()}
	return {}
## Der Teil der Veroeffentlichung, der im Spiel steht: alles vor den Hinweisen zum Herunterladen
static func notizen(s: String) -> String: return s.replace("\r", "").get_slice("\n## Herunterladen", 0).strip_edges()

# --- Laden ---
static func ordner() -> String: return OS.get_executable_path().get_base_dir()
static func beschreibbar(o: String) -> bool:
	var p := o.path_join("probe" + NEU); var f := FileAccess.open(p, FileAccess.WRITE); if f == null: return false
	f.close(); return DirAccess.remove_absolute(p) == OK
func lade() -> void:
	if neu.is_empty() or zustand in [SUCHT, LAEDT, ENTPACKT]: return
	if OS.get_executable_path().get_file() != programm() or not beschreibbar(ordner()): _scheitert("In diesem Ordner darf Varn sich nicht selbst ändern. Lade die neue Version bitte von der Downloadseite."); return
	leere(LAGER); DirAccess.make_dir_recursive_absolute(LAGER)
	zustand = LAEDT; meldung = ""; _bytes = 0; _still = 0.0; _anfrage(LAGER.path_join("paket"), 0.0, _geladen); set_process(true)
	if _http.request(neu.url, ["User-Agent: Varn"]) != OK: _scheitert("Das Herunterladen ließ sich nicht starten.")
func brich_ab() -> void:
	if zustand != LAEDT: return
	_http_weg(); set_process(false); leere(LAGER); zustand = NEUES
func anteil() -> float: return clampf(float(_bytes) / float(neu.get("groesse", 1)), 0.0, 1.0)
func _process(delta: float) -> void:
	if zustand == LAEDT and _http != null:
		var b := _http.get_downloaded_bytes(); _still = 0.0 if b != _bytes else _still + delta; _bytes = b
		if _still > 30.0: _scheitert("Die Verbindung ist abgerissen. Versuch es noch einmal.")
	elif zustand == ENTPACKT and _faden != null and not _faden.is_alive():
		var f: String = _faden.wait_to_finish(); _faden = null; set_process(false)
		if f != "": leere(LAGER); _scheitert(f)
		else: _uebergib()
func _geladen(r: int, code: int, _k: PackedStringArray, _i: PackedByteArray) -> void:
	_http_weg()
	if r != HTTPRequest.RESULT_SUCCESS or code != 200: leere(LAGER); _scheitert("Das Herunterladen hat nicht geklappt. Prüfe Verbindung und Speicherplatz und versuch es noch einmal."); return
	zustand = ENTPACKT; _faden = Thread.new(); _faden.start(_pruefe_und_entpacke.bind(LAGER.path_join("paket"), str(neu.summe), LAGER.path_join("neu"), paket().ends_with(".zip"), programm()))
static func _pruefe_und_entpacke(datei: String, summe: String, ziel: String, zip: bool, prog: String) -> String:
	if FileAccess.get_sha256(datei) != summe: return "Das Paket kam beschädigt an und wurde verworfen. Versuch es noch einmal."
	DirAccess.make_dir_recursive_absolute(ziel)
	if not (entpacke_zip(datei, ziel) if zip else entpacke_tar(datei, ziel)): return "Das Paket ließ sich nicht entpacken. Ist genug Speicherplatz frei?"
	for n: String in [prog, "Varn.pck"]: if not FileAccess.file_exists(ziel.path_join(n)): return "Im Paket fehlt %s. Es wurde nichts verändert." % n
	return ""
## Im Paket liegen alle Dateien direkt im Ordner Varn. Alles andere wird abgelehnt. Leer = Ordner oder ungueltig.
static func _dateiname(p: String) -> String:
	var n := p.trim_prefix("Varn/"); return n if p.begins_with("Varn/") and n.is_valid_filename() and not n.begins_with(".") else ""
static func _schreibe(p: String, b: PackedByteArray) -> bool:
	var f := FileAccess.open(p, FileAccess.WRITE); if f == null: return false
	var gut := f.store_buffer(b); f.close(); return gut and groesse(p) == b.size()
static func groesse(p: String) -> int:
	var f := FileAccess.open(p, FileAccess.READ); return f.get_length() if f != null else -1
static func entpacke_zip(datei: String, ziel: String) -> bool:
	var z := ZIPReader.new(); if z.open(datei) != OK: return false
	var gut := true
	for p: String in z.get_files():
		if p.ends_with("/"): continue
		var n := _dateiname(p); if n == "" or not _schreibe(ziel.path_join(n), z.read_file(p)): gut = false; break
	z.close(); return gut
static func entpacke_tar(datei: String, ziel: String) -> bool:
	var b := FileAccess.get_file_as_bytes(datei).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP); var o := 0
	if b.is_empty(): return false
	while o + 512 <= b.size() and b[o] != 0:
		var p := b.slice(o, o + 100).get_string_from_utf8(); var l := 0; var art := b[o + 156]
		for i in 11: if b[o + 124 + i] >= 48 and b[o + 124 + i] <= 55: l = l * 8 + b[o + 124 + i] - 48
		o += 512
		if art == 48 or art == 0:
			var n := _dateiname(p); if n == "" or o + l > b.size() or not _schreibe(ziel.path_join(n), b.slice(o, o + l)): return false
		elif art != 53: return false   # nur Dateien und Ordner, keine Verknuepfungen
		o += ceili(l / 512.0) * 512
	return true

# --- Austauschen ---
func _uebergib() -> void:
	var p := ProjectSettings.globalize_path(LAGER.path_join("neu").path_join(programm()))
	if not OS.has_feature("windows"): FileAccess.set_unix_permissions(p, 493)   # 0755
	if OS.create_process(p, ["--headless", "--", "--installiere", ordner()]) <= 0: _scheitert("Das Update ließ sich nicht starten. Es wurde nichts verändert."); return
	get_tree().quit()
## Laeuft im Helfer. Solange das alte Spiel laeuft, laesst sich sein Programm nicht zum Schreiben oeffnen.
func _installiere(ziel: String) -> void:
	var prog := ziel.path_join(programm()); var frei := false
	for i in 120:
		var f := FileAccess.open(prog, FileAccess.READ_WRITE); if f != null: f.close(); frei = true; break
		await get_tree().create_timer(0.25).timeout
	var gut := frei and tausche(ordner(), ziel)
	OS.create_process(prog, ["--", "--aktualisiert" if gut else "--update-fehler"]); get_tree().quit()
## Kopiert erst alles neben die alten Dateien und benennt dann um. Klappt etwas nicht, kommt der alte Stand zurueck.
static func tausche(von: String, ziel: String) -> bool:
	var liste := DirAccess.get_files_at(von); var gut := not liste.is_empty()
	for n: String in liste:
		var a := von.path_join(n); var b := ziel.path_join(n) + NEU
		if DirAccess.copy_absolute(a, b) != OK or groesse(a) != groesse(b): gut = false; break
		if not OS.has_feature("windows") and (n.ends_with(".x86_64") or n.ends_with(".sh")) and FileAccess.set_unix_permissions(b, 493) != OK: gut = false; break
	var getan: Array[String] = []
	if gut:
		for n: String in liste:
			var p := ziel.path_join(n); getan.append(n)
			if FileAccess.file_exists(p):
				if FileAccess.file_exists(p + ALT): DirAccess.remove_absolute(p + ALT)
				if not _benenne(p, p + ALT): gut = false; getan.pop_back(); break
			if not _benenne(p + NEU, p): gut = false; break
	if not gut:
		for n: String in getan:
			var p := ziel.path_join(n); if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
			if FileAccess.file_exists(p + ALT): _benenne(p + ALT, p)
		for n: String in liste: if FileAccess.file_exists(ziel.path_join(n) + NEU): DirAccess.remove_absolute(ziel.path_join(n) + NEU)
	return gut
## Virenscanner halten frische Dateien gern kurz fest, deshalb mehrere Versuche
static func _benenne(a: String, b: String) -> bool:
	for i in 20:
		if DirAccess.rename_absolute(a, b) == OK: return true
		OS.delay_msec(150)
	return false
## Reste des letzten Updates entfernen, sobald der Helfer sicher beendet ist
func _raeume_auf() -> void:
	await get_tree().create_timer(4.0).timeout
	if zustand in [LAEDT, ENTPACKT]: return
	leere(LAGER)
	for n: String in DirAccess.get_files_at(ordner()): if n.ends_with(ALT) and FileAccess.file_exists(ordner().path_join(n.trim_suffix(ALT))): DirAccess.remove_absolute(ordner().path_join(n))
static func leere(o: String) -> void:
	if not DirAccess.dir_exists_absolute(o): return
	for d: String in DirAccess.get_directories_at(o): leere(o.path_join(d))
	for f: String in DirAccess.get_files_at(o): DirAccess.remove_absolute(o.path_join(f))
	DirAccess.remove_absolute(o)
func _exit_tree() -> void: if _faden != null: _faden.wait_to_finish()
