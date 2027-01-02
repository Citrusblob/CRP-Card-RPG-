class_name GameBalance
extends Resource
## Numbers for the player and the card timer.

@export_group("Cards")
## Seconds between automatic draws.
@export var draw_interval: float = 2.0
## Seconds before the first draw of a run.
@export var first_draw_delay: float = 0.8
## Cards cannot make the time between draws shorter than this.
@export var min_draw_interval: float = 1.0
## Cards that can be drawn instantly between two timed draws. This is what stops
## Inner Sight when it keeps drawing itself.
@export var max_instant_draws: int = 50
## Seconds between a cast and its echo.
@export var echo_delay: float = 0.2
## Enemies further away than this are not targeted.
@export var targeting_range: float = 620.0

@export_group("Experience")
## XP from level 1 to level 2.
@export var base_xp: int = 5
## Extra XP needed per level already gained.
@export var xp_per_level: float = 4.0
## Extra growth with the square of the levels gained.
@export var xp_per_level_squared: float = 0.5
## Cards to choose from after a level-up.
@export_range(1, 3) var upgrade_choices: int = 3
## HP restored by a level-up when every card in the deck is fully upgraded.
@export var maxed_level_heal: float = 20.0

@export_group("Player")
@export var max_hp: float = 100.0
## Cards cannot take maximum HP below this.
@export var min_max_hp: float = 10.0
@export var move_speed: float = 190.0
@export var radius: float = 13.0
## Seconds without damage after a hit.
@export var hit_invulnerability: float = 0.45
## Seconds without damage after a revive.
@export var revive_invulnerability: float = 2.0
## Coins and XP gems closer than this fly to the player.
@export var pickup_radius: float = 85.0
## Most HP per second that lifesteal can restore.
@export var lifesteal_cap_per_second: float = 8.0

@export_group("Magnet")
## Chance that a normal enemy drops a magnet. 1/800 = 0.125%.
@export_range(0.0, 1.0, 0.0001) var magnet_chance_normal: float = 0.00125
## Chance that a boss drops a magnet.
@export_range(0.0, 1.0, 0.0001) var magnet_chance_boss: float = 0.4

@export_group("Shrines")
## Seconds until the first shrine of a run.
@export var shrine_first_delay: float = 12.0
## Seconds between shrines after the first.
@export var shrine_interval: float = 24.0
## Seconds a shrine stays before it fades.
@export var shrine_lifetime: float = 14.0
## How far from the player a shrine appears.
@export var shrine_distance: float = 340.0
## Radius of the circle the player must stand in.
@export var shrine_circle_radius: float = 64.0
## Seconds the player must stay inside the circle to take the reward.
@export var shrine_hold: float = 3.0
## Coins paid by a coin shrine.
@export var shrine_coins: int = 12
## Damage bonus of a buff shrine. 0.4 = 40% more damage.
@export var shrine_buff_amount: float = 0.4
## Seconds a shrine buff lasts.
@export var shrine_buff_duration: float = 6.0

@export_group("Elites")
## Seconds until the first elite of a run.
@export var elite_first_delay: float = 18.0
## Seconds between elites after the first.
@export var elite_interval: float = 32.0


func xp_for_next_level(level: int) -> int:
	var gained := level - 1
	return maxi(roundi(base_xp + xp_per_level * gained + xp_per_level_squared * gained * gained), 1)
