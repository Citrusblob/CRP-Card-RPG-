class_name MeteorEffect
extends CardEffect
## Rocks that fall on enemies one after another.

@export var scene: PackedScene
@export var count: int = 9
@export var damage: float = 48.0
@export var blast_radius: float = 95.0
@export var fall_time: float = 0.65
@export var interval: float = 0.18
## On = falls on the thickest group. Off = falls on random enemies.
@export var aim_at_groups: bool = false
@export var color: Color = Color("ff8a3d")
@export var shake: float = 4.0


func cast(run: Run, _card: CardData) -> void:
	for i: int in count:
		if aim_at_groups:
			(run.spawn(scene, run.horde.densest_point(420.0)) as Meteor).launch(self, i * interval)
			continue
		var target := run.horde.random_enemy_near(run.player.position, 480.0)
		var at := run.player.position \
				+ Vector2.from_angle(run.rng.randf() * TAU) * run.rng.randf_range(80.0, 340.0)
		if target != null:
			at = target.position
		var meteor := run.spawn(scene, at) as Meteor
		meteor.launch(self, i * interval)
