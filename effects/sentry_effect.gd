class_name SentryEffect
extends CardEffect
## A turret left where the player stood. It shoots the nearest enemy in range.

@export var scene: PackedScene
@export var damage: float = 18.0
@export var fire_interval: float = 0.4
@export var range: float = 300.0
@export var duration: float = 8.0


func cast(run: Run, _card: CardData) -> void:
	var sentry := run.spawn(scene, run.player.position + Vector2(46, 18)) as Sentry
	sentry.launch(self)
