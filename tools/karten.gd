extends Node
## Fotografiert die ganze Karte eines Gebiets. Aufruf: -- --klasse x --gebiet g --karten <ordner>
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var g: Gebiet = get_parent(); var a := OS.get_cmdline_user_args(); var out := a[a.find("--karten") + 1]; get_window().size = Vector2i(1280, 800); Game.using_pad = true
	for i in 60: await get_tree().process_frame
	if g.hud.dialog.visible: g.hud.dialog._springe("ende")
	g.karte._zellen.fill(255); g.karte.nebel.update(g.karte._als_bild()); g.hud.menu.oeffne(Menu.KARTE)
	for i in 15: await get_tree().process_frame
	await _foto(out, g.id)
	if "pegel" in g:
		for n in [0, 2]:
			g.hud.menu.schliesse(); g.call("_drehe" if g.has_method("_drehe") else "_ereignis", n if g.has_method("_drehe") else "pegel%d" % n)
			for i in 900: await get_tree().process_frame
			if g.hud.dialog.visible: g.hud.dialog._springe("ende")
			g.hud.menu.oeffne(Menu.KARTE); for i in 15: await get_tree().process_frame
			await _foto(out, g.id + str(n))
	Save.probe_weg(); get_tree().quit()
func _foto(o: String, n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [o, n], 0.9)
