class_name Quests
## Auftraege. Stufen zaehlen ab 1, die letzte Stufe schliesst ab und zahlt den Lohn genau einmal aus.
const D := {
	"markt": {"name": "Der Weg zum Archiv", "stufen": ["Hinter dem Ertrunkenen Markt liegt das Gezeitenarchiv. Etwas Großes haust zwischen den Ständen und lässt niemanden durch.", "Der Schlickfresser ist tot. Der Weg zum Archiv ist frei, sobald die Gruppe bereit ist."], "lohn": {"xp": 60, "punkt": 1}},
	"lichter": {"name": "Drei Laternen", "stufen": ["Iven will die drei Totenlaternen des Markts wieder anzünden. Er sagt, es sei nur Gewohnheit.", "Alle drei Laternen brennen. Iven wartet auf ein Wort.", "Die Laternen brennen, und Iven hat zum ersten Mal seit Jahren etwas gesagt, das wie ein Gebet klang."], "lohn": {"xp": 50, "punkt": 1, "item": "letzte_kerze"}},
	"marke": {"name": "Gretes Lizenz", "stufen": ["Grete Molk gehört zu einem fremden Bergungstrupp. Ohne ihre Lizenzmarke lässt der Kai sie nicht mehr hinauf. Der Schlickfresser hat sie verschluckt.", "Die Marke lag im Schlick. Grete wartet am rechten Rand des Markts.", "Die Sache mit der Lizenz ist entschieden."], "lohn": {"xp": 40}},
	"zollkiste": {"name": "Zollgut", "stufen": ["Eine versiegelte Kiste des alten Zolls. Hedda könnte ihre Schulden damit halbieren. Dorrin will, dass sie zu bleibt.", "Über das Zollgut ist entschieden."], "lohn": {"xp": 30}},
}
