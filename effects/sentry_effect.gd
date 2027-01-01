class_name SentryEffect
extends CardEffect
## A turret left where the player stood. It shoots the nearest enemy in range.

@export var scene: PackedScene
@export var count: int = 1
@export var damage: float = 18.0
@export var fire_interval: float = 0.4
@export var range: float = 300.0
@export var duration: float = 8.0


func cast(run: Run, _card: CardData) -> void:
	for i: int in count:
		var existing := run.get_abilities(scene).size()
		var offset := Vector2(46, 18)
		if existing > 0:
			offset += Vector2.from_angle(-0.7 + existing * 1.1) * 40.0
		var sentry := run.spawn(scene, run.player.position + offset) as Sentry
		sentry.launch(self)
