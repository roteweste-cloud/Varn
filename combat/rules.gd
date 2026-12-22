class_name Rules
## Reine Kampfregeln ohne Szenenbezug, dadurch direkt testbar.
const BROKEN_BONUS := 1.35
const COMBO_BONUS := 1.5
const CRIT_MULT := 1.6

static func damage(base: float, mult: float, armor: float, broken: bool, combo: bool, crit: bool, faktor := 1.0, kritplus := 0.0) -> int:
	var d := base * mult * faktor * (100.0 / (100.0 + maxf(armor, 0.0)))
	if broken: d *= BROKEN_BONUS
	if combo: d *= COMBO_BONUS
	if crit: d *= CRIT_MULT + kritplus
	return maxi(1, roundi(d))

## Haltung sinkt durch Treffer. Rueckgabe: [neuer Wert, gebrochen]
static func poise_hit(poise: float, amount: float) -> Array:
	var p := poise - amount
	return [maxf(p, 0.0), p <= 0.0]

static func in_arc(from: Vector3, forward: Vector3, target: Vector3, reach: float, arc_deg: float, radius := 0.0) -> bool:
	var d := target - from
	d.y = 0.0
	var l := d.length()
	if l - radius > reach: return false
	if l < 0.6 or arc_deg >= 360.0: return true
	return rad_to_deg(forward.angle_to(d / l)) - rad_to_deg(atan2(radius, l)) <= arc_deg * 0.5

static func can_use(a: Dictionary, power: float, cooldown_left: float) -> bool:
	return cooldown_left <= 0.0 and power >= float(a.get("cost", 0.0))

## Plaetze der Formation relativ zur Fuehrung, +Z = Blickrichtung.
static func formation(kind: int, i: int) -> Vector3:
	var f := [
		[Vector3(-1.5, 0, -1.4), Vector3(1.5, 0, -1.4), Vector3(-2.4, 0, -3.0), Vector3(2.4, 0, -3.0), Vector3(0, 0, -3.4)],
		[Vector3(0, 0, -1.8), Vector3(0, 0, -3.4), Vector3(0, 0, -5.0), Vector3(0, 0, -6.6), Vector3(0, 0, -8.2)],
		[Vector3(-1.9, 0, 0), Vector3(1.9, 0, 0), Vector3(-3.8, 0, -0.4), Vector3(3.8, 0, -0.4), Vector3(0, 0, -2.0)],
		[Vector3(0, 0, 2.0), Vector3(0, 0, -2.4), Vector3(-2.0, 0, -1.0), Vector3(2.0, 0, -1.0), Vector3(0, 0, -4.0)],
	]
	return f[kind % 4][i % 5]
