# Card RPG

A horde survival game. You move, and your deck fights: every 2 seconds a card is
drawn and cast on its own. Enemies drop XP gems, and each level upgrades one card
of the deck until the run ends. Coins from a run buy booster packs, and new cards
go into the deck for the next run. A deck has 10 to 20 cards, with up to 5 copies
of each.

Made with **Godot 4.8 stable** (`4.8.stable.official.6b1d9928d`), standard build,
not .NET. The code is statically typed GDScript. All art is original SVG.

## Run it

1. Download [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/), the standard version.
2. Start Godot, click **Import**, and choose `project.godot` from this folder.
3. Press **F5** to play. **F6** starts only the open scene, for example `run/run.tscn`.

From a terminal: `godot --path .`

| Key | Action |
| --- | --- |
| WASD or arrow keys | Move |
| Space | Use a held magnet |
| Mouse, or 1, 2 and 3 | Choose an upgrade after a level-up |
| Esc | Pause, or go back |
| F3 | Show FPS and enemy count |

While a boss is alive, a wide health bar at the top of the screen shows its name
and remaining HP. The bar flashes when the boss is hit and goes away when it dies.
If two bosses are alive, both bars are shown.

A shrine appears away from you 12 seconds into a run, then every 24 seconds. It
shows its reward and a countdown, and stays for 14 seconds. Walk onto it before
it fades to take coins, a card, or a short damage buff. If it fades first, it
pays nothing.

Elites appear at the edge of the screen, first at 18 seconds and then every 32
seconds. They are tougher than normal enemies and drop more XP and gold. Normal
enemies now drop less gold: husk 50% → 25% chance of 1 coin, gnat 35% → 18%,
brute always 4 → 2 coins, hexer 80% → 40% chance of 2 coins, ooze 50% → 25%,
oozeling 20% → 10%. Boss gold is unchanged.

During a run, a damage meter on the left lists every card and equipment effect
that has dealt damage. Each row shows damage per second (total damage divided by
the time of the run) and the total. Echoes add to the card that was cast.
Equipment that deals damage itself, such as shatter or a shield burst, has its
own row. The same list is on the results screen. Cards and equipment that deal
no damage stay off the meter.

Bosses rotate: The Warden charges, The Anvil slams a marked circle, The Broodmother
calls gnats, and The Prism fires a spread. Each one shows a warning on the ground
before the hit. Later appearances are tougher, because enemy strength grows with time.

The save is `save.json` in the user data folder (**Project > Open User Data Folder**).
Delete it to start over.

## Add a card

1. In the FileSystem dock, right-click a card in `data/cards/` and choose **Duplicate**.
   Pick one whose effect is close to what you want.
2. Open the new file and change it in the Inspector:
   - **Id**: unique, and never changed later, because saves refer to it. Use the file name.
   - **Display Name**, **Rarity**, **Icon** and **Tint**.
   - **Effects**: what the card does. A card can have several effects.
   - **Description**: write `{damage}` to show the number from the effect. `{1.damage}`
     reads the second effect, and `{amount%}` shows 0.5 as 50.
   - **Upgrades**: what grows at each upgrade in a run. Each entry names an effect
     property, such as `damage`, and how much is added. The text on the level-up
     screen comes from these entries. **Max Upgrade Level** limits them.
   - **Leaves Deck**: on for a card that can be played once per run and copy.
3. Run the game. Every card in `data/cards/` is found automatically and can appear in packs.
4. Change the expected card counts in `tests/cases/test_cards.gd` and
   `tests/cases/test_sounds.gd`.

For a new kind of effect, add a script to `effects/` that extends `CardEffect`,
exports its numbers, and implements `cast()`. `effects/heal_effect.gd` is the
shortest example. If it puts something into the arena, make a scene in
`run/abilities/` whose script extends `Ability`, and create it with `run.spawn()`.

How cards that change drawing work together:

- An echo is a full second cast, with the drawbacks: an echoed Boulder delays the
  next draw twice, and an echoed Healthy Sacrifice costs maximum HP twice. An echo is
  not a card from the deck, so no second copy leaves the deck.
- An echoed Inner Sight draws another card. At most 5 cards are drawn instantly
  between two timed draws. After that, Inner Sight does nothing until the next one.
- Maximum HP never drops below 10, and timed draws never come faster than 1 second.
  All three limits are in `data/game_balance.tres`.

## Equipment

Helm, chest, gloves, pants and boots. Bosses always drop one piece, at least rare:
55% rare, 32% super rare and 13% mythic. Other enemies drop one in 1,500 kills,
with 75% common, 20% rare, 4.3% super rare and 0.7% mythic. The player walks over a
piece to pick it up. It is saved right away, so it stays after a death. Equipment
is changed in the main menu under **Equipment** and counts from the next run on.

## Magnet

A rare consumable. Normal enemies drop one in 800 kills. Bosses drop one 40% of
the time. Walk over it to hold it, then press **Space** to collect every XP gem
and coin currently on the map. The XP and gold are granted the same way as
walking over those pickups, including level-ups. Magnets last only for the run.

To add a piece, duplicate a file in `data/equipment/` and change it in the Inspector:

- **Id**: unique, and never changed later, because saves refer to it. Use the file name.
- **Slot**, **Rarity**, **Display Name** and **Icon**.
- **Stats**: each has a type and a range. Every piece that drops rolls its own values.
  A save keeps the roll as a percentage of the range, so a changed range also applies
  to pieces that were already found.
- **Effect**: a special effect with its numbers. `{damage}` in its description shows a
  number, as on cards.

Change the expected piece counts in `tests/cases/test_equipment.gd`. For a new kind of
effect, add a script to `equipment_effects/` that extends `EquipmentEffect` and
overrides the hooks it needs, such as `on_cast()` or `on_enemy_died()`.

How equipment adds up with everything else:

- **Damage**: the card's number with its upgrades, times 1 plus all bonuses added
  together: equipment, Martyr's Heart, War Cry and Stasis.
- **Time between draws**: 2 seconds, minus Healthy Sacrifice, minus equipment.
  Equipment takes off 0.3 seconds at most, and the limit of 1 second always holds.
- **Maximum HP**: equipment adds to it at the start of the run. Healthy Sacrifice takes
  from the total, down to 10.
- **Damage taken**: the reduction applies before a shield and ends at 25%.
- **Echoes**: an echo triggers equipment effects like a normal cast. The free echo of
  Crown of Echoes uses no Echo Rune charge, and a card never gets two echoes. While the crown is worn, an echoed Boulder or Healthy Sacrifice does
  not delay the next draw. An echoed Healthy Sacrifice still costs max HP, and an echoed Inner Sight draws no extra card. Martyr's Heart counts only
  Healthy Sacrifices that were not echoes. While the
  crown is worn, no echo has drawbacks.
- A card cast by equipment is not drawn. It uses no echo and stays in the deck.

## Change the balance

| File | Contents |
| --- | --- |
| `data/game_balance.tres` | Draw interval, XP per level, player HP and speed, pickup radius, magnet drop chances, shrines, elites, limits |
| `data/wave_table.tres` | Which enemies spawn when, spawn rate, growth, elites, bosses |
| `data/enemies/*.tres` | HP, speed, damage, XP and coins per enemy |
| `data/deck_rules.tres` | Deck size, copy limit, starter deck |
| `data/equipment_drops/*.tres` | Drop chance and rarity odds for bosses and other enemies |
| `data/equipment_rules.tres` | Limits for equipment stats, selling prices |
| `data/packs/standard_pack.tres` | Pack price and rarity odds. The shop shows these odds. |

## Tests

```bash
godot --headless --path . --import   # only needed once, on a fresh clone
godot --headless --path . res://tests/test_runner.tscn
```

The command exits with 1 if a test fails or a script logs an error. In the editor,
open `tests/test_runner.tscn` and press **F6**. Tests use their own save file.

Two more tools in the same folder:

- `res://tests/simulate_runs.tscn` lets a bot play whole runs and prints survival
  time, coins and levels. Useful after a balance change. Add `-- worn` to compare runs
  without equipment and with a full set of each rarity.
- `res://tests/benchmark.tscn` keeps 600 enemies and 500 pickups on the field while
  all cards are cast and all equipment effects are active, and prints frame times.

## Structure

| Folder | Contents |
| --- | --- |
| `data/` | Cards, equipment, enemies and balance as `.tres` files |
| `data_types/` | The Resource scripts behind those files |
| `core/` | Deck, XP, upgrades, packs, equipment, damage tracking, profile, saving, waves. No scene nodes, covered by tests. |
| `effects/` | What cards do |
| `equipment_effects/` | What super rare and mythic equipment does |
| `run/` | The run: player, horde, abilities, pickups, magnets, shrines, HUD |
| `screens/`, `ui/` | Menu, shop, deck editor, results, and shared UI |
| `autoload/` | `Game` holds data and profile, `Screens` switches scenes |

Enemies have no physics bodies or scripts of their own. `run/enemies/horde.gd` moves
all of them in one loop and finds neighbours through a grid.
