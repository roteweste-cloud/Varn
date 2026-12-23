class_name Icons
## Bild je Faehigkeit: gemalt (art/ui/kachel), sonst das gezeichnete Symbol (art/ui/symbol). col faerbt oder dunkelt ab.
static func zeichne(ci: CanvasItem, c: Vector2, a: Dictionary, col := Color.WHITE, gr := 1.0) -> void:
	var n := str(a.get("id", "")); if not Stil.kachel(ci, n, c, 46.0 * gr, col): Stil.symbol(ci, symbolname(n), c, 50.0 * gr, col)
## Ohne eigenes Symbol steht das Zeichen der Schule fuer die Faehigkeit
static func symbolname(n: String) -> String:
	if not Abilities.D.has(n) or Stil._da("symbol/" + n): return n
	var t: Array = Abilities.D[n].tags; return "gross" if t.is_empty() else "s_" + str(t[0])
