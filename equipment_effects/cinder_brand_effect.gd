class_name CinderBrandEffect
extends EquipmentEffect
## Ember Bolt and Boulder impacts brand the ground. Brands erupt after a delay,
## or at once when a card is played while an enemy stands on them.

@export var damage: float = 36.0
@export var radius: float = 72.0
@export var delay: float = 1.6

const MAX_BRANDS := 16


class Brand:
	var at: Vector2
	var left: float
	var erupt_now: bool = false


var _brands: Array[Brand] = []


func on_impact(run: Run, effect: CardEffect, at: Vector2) -> void:
	var brands := effect is ProjectileEffect \
			or (effect is MeteorEffect and (effect as MeteorEffect).aim_at_groups)
	if not brands or _brands.size() >= MAX_BRANDS:
		return
	var brand := Brand.new()
	brand.at = at
	brand.left = delay
	_brands.append(brand)
	run.pulse(at, radius, Color("ff8a3d"))


func on_cast(run: Run, _card: CardData, _is_echo: bool) -> void:
	for brand: Brand in _brands:
		if run.horde.any_in_radius(brand.at, radius):
			brand.erupt_now = true


func tick(run: Run, delta: float) -> void:
	for i: int in range(_brands.size() - 1, -1, -1):
		var brand := _brands[i]
		brand.left -= delta
		if brand.left > 0.0 and not brand.erupt_now:
			continue
		_brands.remove_at(i)
		run.explode(brand.at, radius, damage, Color("ff8a3d"))
