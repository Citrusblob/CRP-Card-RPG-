class_name ProjectileEffect
extends CardEffect
## Shoots projectiles at the nearest enemy, as a fan or as a burst.

@export var scene: PackedScene
@export var count: int = 1
@export var damage: float = 10.0
@export var speed: float = 480.0
## Total angle of the fan.
@export var spread_degrees: float = 0.0
## Seconds between projectiles. Each one picks its own target when it leaves.
@export var burst_interval: float = 0.0
## How many enemies a projectile passes through before it stops.
@export var pierce: int = 0
@export var lifetime: float = 1.4
@export var knockback: float = 60.0
## Above 0, the projectile explodes on impact.
@export var splash_radius: float = 0.0


func cast(run: Run, _card: CardData) -> void:
	for i: int in count:
		var angle := 0.0
		if count > 1:
			angle = lerpf(-0.5, 0.5, float(i) / (count - 1)) * spread_degrees
		var projectile := run.spawn(scene, run.player.position) as Projectile
		projectile.launch(self, deg_to_rad(angle), i * burst_interval)
