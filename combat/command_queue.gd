class_name CommandQueue
## Bis zu drei vorgemerkte Befehle je Figur.
const MAX := 3
var items: Array[Dictionary] = []

func add(cmd: Dictionary) -> bool:
	if items.size() >= MAX: return false
	items.append(cmd)
	return true

func undo() -> void:
	if not items.is_empty(): items.pop_back()

func clear() -> void: items.clear()
func is_empty() -> bool: return items.is_empty()

## Naechster gueltiger Befehl. Befehle auf tote oder entfernte Ziele fallen weg.
func current() -> Dictionary:
	while not items.is_empty():
		var c := items[0]
		if c.has("target") and (not is_instance_valid(c.target) or c.target.is_dead()): items.pop_front()
		else: return c
	return {}

func done() -> void:
	if not items.is_empty(): items.pop_front()
