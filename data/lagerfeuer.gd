class_name Lagerfeuer
## Gespraeche am Feuer und an Bord. LAGER in den Kapiteldateien: [Kennung, Bedingung, Gespraech]. Jedes kommt einmal, hoechstens eines je Rast.
static var D: Array = Kampagne.liste(preload("res://kampagne/liebe.gd").STREIT.duplicate(), "LAGER")   # Streit geht vor
static func naechstes() -> String:
	for q: Array in D: if not State.flags.has("lf_" + q[0]) and Dialog.gilt(q[1]): State.flags["lf_" + q[0]] = 1; return q[2]
	return ""
## "@lager" und "@werkbank" entstehen erst beim Oeffnen: Wer dabei ist und etwas zu sagen hat, steht zur Wahl
static func text(n: String) -> String:
	var z := PackedStringArray(["@start"])
	match n:
		"@lager":
			z.append("erzaehler: Das Feuer ist klein, aber es ist eures.")
			for u: String in State.gruppe: if u != "held" and Dialog.gibt("gef_" + u): z.append("> Mit %s reden. -> ende ! rede gef_%s" % [State.helden[u].name, u])
			z.append_array(["> Umlernen und umpacken. -> ende ! setz lager_menue 1", "> Weiter. -> ende"])
	return "\n".join(z)
