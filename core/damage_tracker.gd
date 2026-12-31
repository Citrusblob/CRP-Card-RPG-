class_name DamageTracker
extends RefCounted
## Damage dealt in one run, grouped by the card or equipment effect that dealt it.

enum Kind { CARD, EQUIPMENT }


class Entry:
	var id: String = ""
	var display_name: String = ""
	var kind: Kind = Kind.CARD
	var icon: Texture2D
	var total: float = 0.0


var _entries: Dictionary[String, Entry] = {}


func record(id: String, display_name: String, kind: Kind, icon: Texture2D, amount: float) -> void:
	if amount <= 0.0 or id.is_empty():
		return
	var key := _key(kind, id)
	var entry: Entry = _entries.get(key)
	if entry == null:
		entry = Entry.new()
		entry.id = id
		entry.display_name = display_name
		entry.kind = kind
		entry.icon = icon
		_entries[key] = entry
	entry.total += amount


## Sources that have dealt damage, highest total first.
func rows() -> Array[Entry]:
	var list: Array[Entry] = []
	for entry: Entry in _entries.values():
		if entry.total > 0.0:
			list.append(entry)
	list.sort_custom(_higher_first)
	return list


func total_damage() -> float:
	var sum := 0.0
	for entry: Entry in _entries.values():
		sum += entry.total
	return sum


func has(kind: Kind, id: String) -> bool:
	return _entries.has(_key(kind, id))


func total_of(kind: Kind, id: String) -> float:
	var entry: Entry = _entries.get(_key(kind, id))
	return entry.total if entry != null else 0.0


## Copies of the current rows, for the results screen after the run is gone.
func snapshot() -> Array[Entry]:
	var copies: Array[Entry] = []
	for entry: Entry in rows():
		var copy := Entry.new()
		copy.id = entry.id
		copy.display_name = entry.display_name
		copy.kind = entry.kind
		copy.icon = entry.icon
		copy.total = entry.total
		copies.append(copy)
	return copies


static func dps(total: float, elapsed: float) -> float:
	return total / elapsed if elapsed > 0.0 else 0.0


static func format_dps(value: float) -> String:
	if value >= 100.0:
		return str(roundi(value))
	return "%.1f" % value


static func format_total(value: float) -> String:
	return str(roundi(value))


static func _key(kind: Kind, id: String) -> String:
	return ("card:" if kind == Kind.CARD else "equipment:") + id


static func _higher_first(a: Entry, b: Entry) -> bool:
	if not is_equal_approx(a.total, b.total):
		return a.total > b.total
	return a.display_name < b.display_name
