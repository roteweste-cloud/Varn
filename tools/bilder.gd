extends Node
## Bildschirmfotos aller Fenster. Aufruf: -- --klasse x --bilder <ordner>
var out := ""
var m: Node3D
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; m = get_parent(); var a := OS.get_cmdline_user_args(); out = a[a.find("--bilder") + 1]; get_window().size = Vector2i(1280, 800); Game.using_pad = true; _lauf()
func _w(n: int) -> void: for i in n: await get_tree().process_frame
func _baum(id: String) -> void:
	var b: TreeView = m.hud.menu.baum; b.ziel = id; b.zeiger = b.h.tree().nodes[id].pos; await _w(90); b.ziel = id; b.zeiger = b.h.tree().nodes[id].pos
func _foto(n: String) -> void: Game.using_pad = true; await _w(6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9)
func _lauf() -> void:
	await _w(90); for u: String in ["iven", "dorrin"]: State.aufnehmen(u)
	State.gib_xp(700); State.quest("lichter", 1); State.stimme("sefka", 12); State.stimme("hedda", -10)
	await _w(400)
	for i in 17: State.gib_item(Items.wuerfle(State.rng, 1 + i % 5, State.waffentypen(), 60.0))
	State.gib_item(Items.einzel("siebenschlag")); State.anlegen(State.held(), State.beutel.size() - 1); State.gib_item(Items.einzel("taufkleid")); var h := State.held()
	h.nimm("a0_s2"); h.nimm("a1_l5"); State.helden.sefka.regeln = [{"wenn": "ziel_3", "dann": "skill2"}, {"wenn": "ich_50", "dann": "rueckzug"}]; State.geaendert.emit()
	await _w(60); await _foto("welt"); var me: Menu = m.hud.menu; me.oeffne(0); await _w(4); me.baum.zoom = TreeView.MIN; me.baum.zeiger = h.tree().nodes["mitte"].pos; await _w(60); await _foto("baum_ganz")
	me.baum.zoom = 0.85; await _baum("syn0"); await _foto("baum_synergie"); await _baum("a2_s3"); await _foto("baum_ende")
	me.wer = 3; await _w(3); me.baum.zoom = TreeView.MIN; await _w(60); await _foto("baum_iven"); me.wer = 0
	for q: Array in [[1, "skills", "pcore"], [2, "beutel", "i17"], [3, "taktik", "d0"], [4, "auftraege", ""], [5, "system", ""]]: me.reiter = q[0]; me.fokus = q[2]; if q[0] == 3: me.wer = 2
	me.reiter = 1; me.wer = 0; me.fokus = "pcore"; await _foto("skills"); me.reiter = 2; await _w(4); me.fokus = "i%d" % (State.beutel.size() - 1); await _foto("beutel"); me.reiter = 3; me.wer = 2; await _w(4); me.fokus = "d0"; await _foto("taktik"); me.reiter = 4; await _w(4); me.fokus = "qlichter"; await _foto("auftraege"); me.reiter = 5; me.fokus = ""; await _foto("system"); me.schliesse()
	await _w(10); m._rede("kiste", null); await _w(120); for i in 3: m.hud.dialog._lauf = 9999.0; await _w(2); if m.hud.dialog._wahl.is_empty(): m.hud.dialog._weiter()
	for i in 4: if m.hud.dialog._wahl.is_empty(): m.hud.dialog._weiter()
	m.hud.dialog._lauf = 9999.0; await _w(60); await _foto("gespraech"); Save.probe_weg(); get_tree().quit()
