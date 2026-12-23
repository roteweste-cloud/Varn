class_name Icons
## Bild je Faehigkeit: gemalt (art/ui/kachel), sonst das gezeichnete Symbol (art/ui/symbol). col faerbt oder dunkelt ab.
static func zeichne(ci: CanvasItem, c: Vector2, a: Dictionary, col := Color.WHITE, gr := 1.0) -> void:
	var n := str(a.get("id", "")); if not Stil.kachel(ci, n, c, 46.0 * gr, col): Stil.symbol(ci, n, c, 50.0 * gr, col)
