class_name Unterwegs
## Kurze Wortwechsel beim Gehen. Sie halten das Spiel nicht an, kommen einmal und nur, wenn Sefka dabei ist und nicht gekaempft wird.
## [Kennung, Gebiet, Ort (x, z), Umkreis, Bedingung wie in Gespraechen, Zeilen]
static var D: Array = Kampagne.liste(PROLOG, "UNTERWEGS")
const PROLOG := [
	["kai_schnur", "kai", Vector2(-1.0, -4.0), 4.0, "flag:marke", [["sefka", "Die Schnur ist wirklich sehr kurz."], ["held", "Pell hatte wohl keine längere."], ["sefka", "Pell hat eine ganze Schublade voll."]]],
	["kai_aussen", "kai", Vector2(7.0, 4.0), 4.5, "flag:marke", [["sefka", "Ich gehe außen."], ["held", "Da ist es glatt."], ["sefka", "Deshalb."]]],
	["watt_boden", "watt", Vector2(-21.0, 1.0), 6.0, "", [["sefka", "Nicht stehen bleiben, wenn der Boden einatmet."], ["held", "Woran merkt man das?"], ["sefka", "Daran, dass du kleiner wirst."]]],
	["watt_laut", "watt", Vector2(0.0, 1.0), 6.0, "!flag:feuer_watt", [["sefka", "Du gehst zu laut."], ["held", "Es ist Schlamm."], ["sefka", "Meine Mutter sagt, Schlamm hört besser als Leute."]]],
	["watt_kalt", "watt", Vector2(17.0, -4.0), 8.0, "flag:feuer_watt & flag:mantel_vorwurf", [["sefka", "Ist dir kalt?"], ["held", "Nein."], ["sefka", "Sag, wenn dir kalt ist."]]],
	["watt_seite", "watt", Vector2(17.0, -4.0), 8.0, "flag:feuer_watt & !flag:mantel_vorwurf", [["sefka", "Auf welcher Seite gehst du am liebsten?"], ["held", "Ich hatte nie die Wahl."], ["sefka", "Dann links. Rechts höre ich besser."]]],
	["watt_bente", "watt", Vector2(26.0, -8.0), 5.0, "flag:bente_verschont", [["sefka", "Bente hätte dich nicht laufen lassen."], ["held", "Ich weiß."], ["sefka", "Gut. Nur, damit es einer gesagt hat."]]],
	["markt_hering", "markt", Vector2(-7.0, 6.0), 6.0, "flag:feuer_markt", [["sefka", "Dreihundert Jahre, und es riecht immer noch nach Hering."], ["held", "Vielleicht sind wir das."], ["sefka", "Sprich für dich."]]],
	["markt_stein", "markt", Vector2(-3.0, -5.0), 5.5, "flag:salzling_gelegt", [["sefka", "Er sieht uns nach."], ["held", "Wer?"], ["sefka", "Dein Freund mit den Steinen."]]],
	["markt_splitter", "markt", Vector2(-3.0, -5.0), 5.5, "flag:salzling_zertreten", [["sefka", "Er hat nicht einmal die Hände gehoben."]]],
	["markt_namen", "markt", Vector2(3.0, 0.0), 9.0, "flag:licht1 & flag:licht2", [["sefka", "Falls du mich mal rufen musst, an so einer Laterne: laut."], ["held", "Hörst du schlecht?"], ["sefka", "Wenn ich beleidigt bin."]]],
	["markt_verzaehlt", "markt", Vector2(31.0, -8.0), 5.0, "flag:sefka_weiss", [["sefka", "Dreihundert Jahre lang zählen. Da verzählt man sich einmal."], ["held", "Sefka."], ["sefka", "Einmal."]]],
	["markt_nichts", "markt", Vector2(31.0, -8.0), 5.0, "flag:sefka_luege", [["sefka", "Nichts, hat er gesagt."], ["held", "Ja."], ["sefka", "Ein ziemlich langes Nichts."]]],
	["archiv_papier", "archiv", Vector2(-9.0, 3.0), 5.0, "", [["sefka", "So viel Papier, und alles trocken. Bei mir schimmelt der Kalender."]]],
	["archiv_beutel", "archiv", Vector2(12.0, 0.0), 8.0, "flag:harro_gab", [["sefka", "Neunundzwanzig Leute in einem Beutel."], ["held", "Er ist leichter, als ich dachte."], ["sefka", "Lass das nicht Harm hören."]]],
	["turm_aussen", "turm", Vector2(8.0, 13.0), 6.0, "flag:einig", [["sefka", "Ich gehe außen."], ["held", "Da ist kein Geländer."], ["sefka", "Deshalb."]]],
	["turm_oben", "turm", Vector2(-12.0, -3.0), 6.0, "", [["sefka", "Wenn sie mich nicht erkennt, sagst du bitte nichts."], ["held", "Was mache ich dann?"], ["sefka", "Danebenstehen. Das kannst du."]]],
]
static func passend(gebiet: String, p: Vector3) -> Array:
	for q: Array in D:
		if (q[1] == gebiet or (str(q[1]).ends_with("*") and gebiet.begins_with(str(q[1]).trim_suffix("*")))) and not State.flags.has("uw_" + q[0]) and Vector2(p.x, p.z).distance_to(q[2]) < q[3] and (q[4] == "" or Dialog.gilt(q[4])) and _da(q[5]): return q
	return []
## Alle, die reden, gehen auch mit
static func _da(z: Array) -> bool: return z.all(func(x: Array) -> bool: return x[0] == "held" or Dialog.EIGEN.get(x[0], x[0]) in State.gruppe)
