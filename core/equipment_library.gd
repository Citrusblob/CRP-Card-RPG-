class_name EquipmentLibrary
extends RefCounted
## All kinds of equipment in the game, looked up by id or rarity.

## Sorted by slot, then by rarity.
var all: Array[EquipmentData] = []

var _by_id: Dictionary[String, EquipmentData] = {}


func _init(pieces: Array[EquipmentData] = []) -> void:
	for piece: EquipmentData in pieces:
		if _by_id.has(piece.id):
			push_error("Duplicate equipment id '%s' in %s" % [piece.id, piece.resource_path])
			continue
		_by_id[piece.id] = piece
		all.append(piece)
	all.sort_custom(_sort_pieces)


static func load_from(directory: String) -> EquipmentLibrary:
	var pieces: Array[EquipmentData] = []
	for file: String in ResourceLoader.list_directory(directory):
		if file.ends_with("/"):
			continue
		var piece := load(directory.path_join(file)) as EquipmentData
		if piece == null:
			continue
		var problems := piece.get_problems()
		if problems.is_empty():
			pieces.append(piece)
		else:
			push_error("Skipped equipment %s: %s" % [file, ", ".join(problems)])
	return EquipmentLibrary.new(pieces)


func get_piece(id: String) -> EquipmentData:
	return _by_id.get(id)


func with_rarity(tier: Rarity.Tier) -> Array[EquipmentData]:
	return all.filter(func(piece: EquipmentData) -> bool: return piece.rarity == tier)


## Pieces of a rarity, or of the next lower one that has any.
func pool_for(tier: Rarity.Tier) -> Array[EquipmentData]:
	for lower: int in range(tier, -1, -1):
		var pool := with_rarity(lower as Rarity.Tier)
		if not pool.is_empty():
			return pool
	return all


static func _sort_pieces(a: EquipmentData, b: EquipmentData) -> bool:
	return a.slot < b.slot if a.slot != b.slot else a.rarity < b.rarity
