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
| Mouse, or 1, 2 and 3 | Choose an upgrade after a level-up |
| Esc | Pause, or go back |
| F3 | Show FPS and enemy count |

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
4. Change the expected card counts in `tests/cases/test_cards.gd`.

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

## Change the balance

| File | Contents |
| --- | --- |
| `data/game_balance.tres` | Draw interval, XP per level, player HP and speed, pickup radius, limits |
| `data/wave_table.tres` | Which enemies spawn when, spawn rate, growth, bosses |
| `data/enemies/*.tres` | HP, speed, damage, XP and coins per enemy |
| `data/deck_rules.tres` | Deck size, copy limit, starter deck |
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
  time, coins and levels. Useful after a balance change.
- `res://tests/benchmark.tscn` keeps 600 enemies and 500 pickups on the field while
  all cards are cast, and prints frame times.

## Structure

| Folder | Contents |
| --- | --- |
| `data/` | Cards, enemies and balance as `.tres` files |
| `data_types/` | The Resource scripts behind those files |
| `core/` | Deck, XP, upgrades, packs, profile, saving, waves. No scene nodes, covered by tests. |
| `effects/` | What cards do |
| `run/` | The run: player, horde, abilities, pickups, HUD |
| `screens/`, `ui/` | Menu, shop, deck editor, results, and shared UI |
| `autoload/` | `Game` holds data and profile, `Screens` switches scenes |

Enemies have no physics bodies or scripts of their own. `run/enemies/horde.gd` moves
all of them in one loop and finds neighbours through a grid.
