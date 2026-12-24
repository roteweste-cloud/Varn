extends Node
## Bildschirmfotos des Charakterbaus. Aufruf: res://tools/bau_bilder.tscn -- <ordner> [--groesse 1920x1080] [--maus]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var g := a.find("--groesse"); get_window().size = Vector2i(1280, 800) if g < 0 else Vector2i(int(a[g + 1].get_slice("x", 0)), int(a[g + 1].get_slice("x", 1)))
	Game.using_pad = not "--maus" in a; var b := Charakterbau.new(); add_child(b); await _w(5); b.oeffne()
	for k: String in ["klingenwacht", "kerzenmoench", "bergungsmeisterin"]: b.waehle_klasse(k); b.fokus = "k" + k; b._neu(); await _foto(b, a[0], "bau_klasse_" + k)
	b.lies_baum("gezeitengelehrter"); await _w(40); await _foto(b, a[0], "bau_baum"); b._lesen = false
	b.zu(1); b.gib("geist", -1); b._neu(); await _foto(b, a[0], "bau_werte"); b.gib("zaeh", 1); b._neu(); b.zu(2); b.herkunft = "alles"; b.fokus = "halles"; b._neu(); await _foto(b, a[0], "bau_vergangenheit"); b.herkunft = "nebel"; b.fokus = "hnebel"; await _foto(b, a[0], "bau_vergangenheit2")
	b.zu(3); b.waehle_gestalt("w"); b.haar = 4; b.stoff = 1; b._neu(); await _w(30); await _foto(b, a[0], "bau_gestalt"); b.zu(4); await _foto(b, a[0], "bau_name"); b.zu(5); await _w(20); await _foto(b, a[0], "bau_uebersicht")
	for k: String in Abilities.KLASSEN: for ge: String in ["", "w"]: b.klasse = k; b.gestalt = ge; b.haar = -1; b.stoff = -1; b._neu(); await _w(25); (b._figur.get_texture().get_image()).save_png("%s/figur_%s_%s.png" % [a[0], k, ge])
	get_tree().quit()
func _w(n: int) -> void: for i in n: await get_tree().process_frame
func _foto(b: Charakterbau, wo: String, n: String) -> void: b._ab = 1 << 40; await _w(6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [wo, n], 0.9)
