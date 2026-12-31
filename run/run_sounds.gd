class_name RunSounds
extends Node
## Listens to the run and plays the matching sounds.

@onready var _run: Run = owner as Run


func _ready() -> void:
	await _run.ready
	_run.card_played.connect(_on_card_played)
	_run.boss_spawned.connect(func(_data: EnemyData) -> void: Sfx.play(&"boss_arrival"))
	_run.player.damaged.connect(_on_player_damaged)
	_run.player.revived.connect(Sfx.play.bind(&"revive"))
	_run.player.died.connect(Sfx.play.bind(&"player_death"))
	_run.horde.enemy_hit.connect(func(_enemy: Enemy) -> void: Sfx.play(&"enemy_hit"))
	_run.horde.enemy_died.connect(_on_enemy_died)
	_run.coin_field.collected.connect(func(_value: int) -> void: Sfx.play(&"coin"))
	_run.gem_field.collected.connect(func(_value: int) -> void: Sfx.play(&"gem_pickup"))
	_run.level_up_offered.connect(func(_ids: Array[String]) -> void: Sfx.play(&"level_up"))
	_run.drop_field.dropped.connect(_on_equipment_dropped)
	_run.equipment_found.connect(func(_item: EquipmentItem) -> void: Sfx.play(&"gem_pickup"))
	_run.magnet_field.dropped.connect(func() -> void: Sfx.play(&"reveal_rare"))
	_run.magnet_found.connect(func() -> void: Sfx.play(&"magnet"))
	_run.magnet_used.connect(func() -> void: Sfx.play(&"magnet"))


const REVEAL_SOUNDS: Array[StringName] = [&"reveal_common", &"reveal_rare", &"reveal_super_rare",
		&"reveal_mythic"]


func _on_card_played(card: CardData, is_echo: bool) -> void:
	if not is_echo:
		Sfx.play(&"card_draw")
	Sfx.play_card(card)


func _on_player_damaged() -> void:
	# A deadly hit has its own sound: death or revival.
	if not _run.player.vitals.is_dead():
		Sfx.play(&"shield_hit" if _run.player.vitals.shield > 0.0 else &"player_hurt")


## The reveal sound of the piece's rarity, like a card of that rarity from a pack.
func _on_equipment_dropped(item: EquipmentItem) -> void:
	Sfx.play(REVEAL_SOUNDS[item.data.rarity])


func _on_enemy_died(enemy: Enemy) -> void:
	Sfx.play(&"boss_death" if enemy.data.is_boss else &"enemy_death")
