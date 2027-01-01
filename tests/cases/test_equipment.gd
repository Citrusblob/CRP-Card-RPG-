extends TestCase
## Equipment data, drop odds, stats, inventory, selling and saves.

const T := EquipmentStat.Type


func _write(text: String) -> void:
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(text)


func test_there_is_a_piece_for_every_slot_and_rarity() -> void:
	check_equal(Game.equipment.all.size(), 28, "pieces")
	var found: Dictionary[Vector2i, bool] = {}
	var effects: Dictionary[Script, bool] = {}
	var super_rare := 0
	var mythic := 0
	for piece: EquipmentData in Game.equipment.all:
		found[Vector2i(piece.slot, piece.rarity)] = true
		check_equal(piece.get_problems().size(), 0, piece.id)
		check_equal(piece.id, piece.resource_path.get_file().get_basename(), "id matches file name")
		var stat_count: int = [1, 2, 2, 3][piece.rarity]
		check_equal(piece.stats.size(), stat_count, "%s stats" % piece.id)
		check_equal(piece.effect != null, piece.rarity >= Rarity.Tier.SUPER_RARE,
				"%s has a special effect" % piece.id)
		if piece.effect != null:
			effects[piece.effect.get_script()] = true
		if piece.rarity == Rarity.Tier.SUPER_RARE:
			super_rare += 1
		elif piece.rarity == Rarity.Tier.MYTHIC:
			mythic += 1
	check_equal(found.size(), 20, "slot and rarity combinations")
	check_equal(super_rare, 9, "super rare pieces")
	check_equal(mythic, 9, "mythic pieces")
	check_equal(effects.size(), 18, "different special effects")


func test_rolls_stay_in_range_and_differ() -> void:
	var rng := seeded_rng()
	for piece: EquipmentData in Game.equipment.all:
		for i: int in piece.stats.size():
			var stat := piece.stats[i]
			check(stat.minimum > 0.0 and stat.maximum > stat.minimum, "%s range" % piece.id)
			check_near(stat.value_at(0), stat.minimum, 0.0001, "%s worst roll" % piece.id)
			check_near(stat.value_at(100), stat.maximum, 0.0001, "%s best roll" % piece.id)
		var values: Dictionary[float, bool] = {}
		for i: int in 60:
			values[EquipmentItem.roll(piece, rng).stat(piece.stats[0].type)] = true
		check(values.size() >= 3, "%s has %d different values" % [piece.id, values.size()])


func test_boss_always_drops_one_piece_at_the_listed_odds() -> void:
	var drops: EquipmentDrops = Game.wave_table.boss.equipment_drops
	check_near(drops.chance, 1.0, 0.0001, "a boss always drops")
	check_near(drops.odds.chance(Rarity.Tier.COMMON), 0.0, 0.0001, "boss common")
	check_near(drops.odds.chance(Rarity.Tier.RARE), 0.55, 0.0001, "boss rare")
	check_near(drops.odds.chance(Rarity.Tier.SUPER_RARE), 0.32, 0.0001, "boss super rare")
	check_near(drops.odds.chance(Rarity.Tier.MYTHIC), 0.13, 0.0001, "boss mythic")
	var counts: Dictionary[Rarity.Tier, int] = {}
	var ids: Dictionary[String, bool] = {}
	var rng := seeded_rng(3)
	var rolls := 20000
	for i: int in rolls:
		var item := drops.roll(Game.equipment, rng)
		if item == null:
			check(false, "a boss dropped nothing")
			return
		if item.data.rarity == Rarity.Tier.COMMON:
			check(false, "a boss dropped a common piece")
			return
		counts[item.data.rarity] = counts.get(item.data.rarity, 0) + 1
		ids[item.piece_id] = true
	for tier: Rarity.Tier in Rarity.TIERS:
		check_near(float(counts.get(tier, 0)) / rolls, drops.odds.chance(tier), 0.01,
				Rarity.label(tier))
	check_equal(ids.size(), 23, "every rare or better piece can drop")


func test_normal_enemies_drop_very_rarely() -> void:
	var boss := Game.wave_table.boss
	var normal: EquipmentDrops = Game.wave_table.entries[0].enemy.equipment_drops
	for entry: SpawnEntry in Game.wave_table.entries:
		check_equal(entry.enemy.equipment_drops, normal, entry.enemy.display_name)
	check_near(normal.chance, 1.0 / 1500.0, 0.00001, "listed chance per kill")
	check_near(normal.odds.chance(Rarity.Tier.COMMON), 0.75, 0.0001, "normal common")
	check_near(normal.odds.chance(Rarity.Tier.RARE), 0.20, 0.0001, "normal rare")
	check_near(normal.odds.chance(Rarity.Tier.SUPER_RARE), 0.043, 0.0001, "normal super rare")
	check_near(normal.odds.chance(Rarity.Tier.MYTHIC), 0.007, 0.0001, "normal mythic")
	var rng := seeded_rng(9)
	var dropped := 0
	var kills := 400000
	for i: int in kills:
		if normal.roll(Game.equipment, rng) != null:
			dropped += 1
	check_near(float(dropped) / kills, 1.0 / 1500.0, 0.0002, "chance per kill")
	var counts: Dictionary[Rarity.Tier, int] = {}
	var rolls := 20000
	for i: int in rolls:
		var tier := normal.odds.roll(rng)
		counts[tier] = counts.get(tier, 0) + 1
	for tier: Rarity.Tier in Rarity.TIERS:
		check_near(float(counts.get(tier, 0)) / rolls, normal.odds.chance(tier), 0.01,
				Rarity.label(tier))
	for tier: Rarity.Tier in [Rarity.Tier.RARE, Rarity.Tier.SUPER_RARE, Rarity.Tier.MYTHIC]:
		check(boss.equipment_drops.odds.chance(tier) > normal.odds.chance(tier),
				"bosses are better for %s" % Rarity.label(tier))


func test_totals_add_up_and_have_limits() -> void:
	var rules := Game.equipment_rules
	var totals := rules.totals([make_item("quilted_vest", 100), make_item("ranger_leggings", 100),
			make_item("chain_hauberk", 0)])
	check_near(totals[T.MAX_HP], 6.0 + 5.0 + 5.0, 0.001, "max HP")
	check_near(totals[T.PROTECTION], 0.03 + 0.01, 0.001, "protection")
	check_near(totals[T.DAMAGE], 0.0, 0.001, "damage")
	var many: Array[EquipmentItem] = []
	for i: int in 30:
		many.append(make_item("cinderfall_gauntlets", 100))
		many.append(make_item("permafrost_greaves", 100))
	totals = rules.totals(many)
	check_near(totals[T.DRAW_TIME], rules.max_draw_time, 0.001, "most time saved between draws")
	check_near(totals[T.PROTECTION], rules.max_protection, 0.001, "most protection")


func test_full_sets_stay_slight() -> void:
	for tier: Rarity.Tier in Rarity.TIERS:
		var items: Array[EquipmentItem] = []
		for slot: EquipmentData.Slot in EquipmentData.SLOTS:
			var best: EquipmentData
			for piece: EquipmentData in Game.equipment.with_rarity(tier):
				if piece.slot != slot:
					continue
				if best == null or _slot_power(piece) > _slot_power(best):
					best = piece
			check(best != null, "%s has a %s" % [EquipmentData.slot_label(slot), Rarity.label(tier)])
			if best != null:
				items.append(make_item(best.id, 100))
		var totals := Game.equipment_rules.totals(items)
		check(totals[T.DAMAGE] <= 0.15, "%s damage" % Rarity.label(tier))
		check(totals[T.MAX_HP] <= 25.0, "%s max HP" % Rarity.label(tier))
		check(totals[T.DRAW_TIME] < Game.equipment_rules.max_draw_time, "%s draw time"
				% Rarity.label(tier))
		check(totals[T.PROTECTION] < Game.equipment_rules.max_protection, "%s protection"
				% Rarity.label(tier))


func _slot_power(piece: EquipmentData) -> float:
	var item := make_item(piece.id, 100)
	return item.stat(T.DAMAGE) + item.stat(T.MAX_HP) / 100.0 + item.stat(T.DRAW_TIME) \
			+ item.stat(T.MOVE_SPEED) + item.stat(T.PROTECTION) + item.stat(T.PICKUP_RANGE)


func test_text_shows_the_sign_that_helps() -> void:
	check_equal(EquipmentStat.describe(T.MAX_HP, 8.0), "+8 max HP", "max HP")
	check_equal(EquipmentStat.describe(T.DAMAGE, 0.045), "+4.5% damage", "damage")
	check_equal(EquipmentStat.describe(T.DRAW_TIME, 0.05), "-0.05 s between draws", "draws")
	check_equal(EquipmentStat.describe(T.PROTECTION, 0.03), "-3% damage taken", "protection")


func test_equipping_replaces_the_piece_in_the_slot() -> void:
	var inventory := EquipmentInventory.new()
	var first := make_item("leather_cap", 10)
	var second := make_item("iron_visor", 10)
	var boots := make_item("worn_boots", 10)
	check(not inventory.equip(first), "a piece that is not owned")
	for item: EquipmentItem in [first, second, boots]:
		inventory.add(item)
	check(inventory.equip(first) and inventory.equip(boots), "equip")
	check(inventory.equip(second), "equip over another piece")
	check_equal(inventory.in_slot(EquipmentData.Slot.HELM), second, "helm")
	check_equal(inventory.worn().size(), 2, "worn pieces")
	check_equal(inventory.items.size(), 3, "the old helm is still owned")
	check_equal(inventory.worn_with(first).size(), 2, "preview replaces the helm")
	check(inventory.unequip(EquipmentData.Slot.HELM), "take off")
	check(inventory.in_slot(EquipmentData.Slot.HELM) == null, "empty slot")


func test_selling_gives_coins_once_and_not_for_worn_pieces() -> void:
	Game.profile.equipment = EquipmentInventory.new()
	Game.profile.coins = 100
	var item := make_item("stormcaller_hood", 50)
	Game.collect_equipment(item)
	Game.equip(item)
	check_equal(Game.sell_equipment(item), 0, "worn piece")
	check_equal(Game.profile.equipment.items.size(), 1, "still owned")
	Game.unequip(EquipmentData.Slot.HELM)
	check_equal(Game.sell_equipment(item), Game.equipment_rules.super_rare_price, "price")
	check_equal(Game.sell_equipment(item), 0, "sold twice")
	check_equal(Game.profile.coins, 100 + Game.equipment_rules.super_rare_price, "coins")
	var saved := SaveStore.new(TEST_SAVE).load_profile()
	check_equal(saved.coins, Game.profile.coins, "coins in the save")
	check_equal(saved.equipment.items.size(), 0, "pieces in the save")


func test_equipment_survives_a_save() -> void:
	Game.profile.equipment = EquipmentInventory.new()
	var worn := make_item("crown_of_echoes", 37)
	worn.rolls = [3, 50, 98]
	for item: EquipmentItem in [make_item("crown_of_echoes", 80), worn, make_item("worn_boots", 5)]:
		Game.collect_equipment(item)
	Game.equip(worn)
	Game.mark_seen(worn)
	var loaded := SaveStore.new(TEST_SAVE).load_profile()
	loaded.equipment.repair(Game.equipment)
	check_equal(loaded.equipment.to_array(), Game.profile.equipment.to_array(), "loaded pieces")
	var helm := loaded.equipment.in_slot(EquipmentData.Slot.HELM)
	check_equal(helm.rolls, [3, 50, 98] as Array[int], "the worn one of two equal pieces")
	check_equal(loaded.equipment.count_new(), 2, "new pieces")
	check_equal(Game.equipment_rules.totals(loaded.equipment.worn()),
			Game.equipment_rules.totals(Game.profile.equipment.worn()), "stats")
	Game.profile.equipment = EquipmentInventory.new()


func test_save_without_equipment_loads() -> void:
	_write("""{"best_time": 207.8, "coins": 46, "collection": {"ember_bolt": 3, "mend": 7},
		"deck": {"ember_bolt": 5, "mend": 5}, "packs_opened": 1, "runs_played": 3,
		"total_kills": 612, "version": 1}""")
	var profile := SaveStore.new(TEST_SAVE).load_profile()
	profile.equipment.repair(Game.equipment)
	check_equal(profile.coins, 46, "coins")
	check_equal(profile.equipment.items.size(), 0, "no pieces")
	check_equal(profile.equipment.worn().size(), 0, "nothing worn")


func test_broken_equipment_in_a_save_is_repaired() -> void:
	_write(JSON.stringify({"version": 1, "equipment": [
		{"piece": "removed_piece", "rolls": [50], "equipped": 1},
		{"piece": "iron_visor", "rolls": [900], "equipped": 4},
		{"piece": "leather_cap", "rolls": ["x", 3, 4], "equipped": 77},
		{"rolls": [1]}, 7, null, {"piece": "worn_boots", "rolls": "bad"},
	]}))
	var inventory := SaveStore.new(TEST_SAVE).load_profile().equipment
	inventory.repair(Game.equipment)
	check_equal(inventory.items.size(), 3, "pieces that still exist")
	check_equal(inventory.items[0].rolls, [100, 50] as Array[int], "roll in range, missing roll")
	check_equal(inventory.items[1].rolls.size(), 1, "extra rolls are dropped")
	check_equal(inventory.in_slot(EquipmentData.Slot.HELM), inventory.items[0], "slot is corrected")
	check_equal(inventory.worn().size(), 1, "worn pieces")
	for text: String in ["7", "{}", "null", "\"x\""]:
		_write("{\"version\": 1, \"equipment\": %s}" % text)
		check_equal(SaveStore.new(TEST_SAVE).load_profile().equipment.items.size(), 0, text)


func test_equipment_screen_equips_and_sells() -> void:
	Game.profile.equipment = EquipmentInventory.new()
	var before := Game.profile.coins
	var crown := make_item("crown_of_echoes", 50)
	var cap := make_item("leather_cap", 50)
	Game.collect_equipment(crown)
	Game.collect_equipment(cap)
	var screen := (load(Screens.EQUIPMENT) as PackedScene).instantiate()
	host.add_child(screen)
	var equip_button := screen.get_node(^"%EquipButton") as Button
	var sell_button := screen.get_node(^"%SellButton") as Button
	screen.call(&"_select", cap)
	sell_button.pressed.emit()
	check_equal(Game.profile.coins, before + Game.equipment_rules.common_price, "common piece sold")
	screen.call(&"_select", crown)
	sell_button.pressed.emit()
	check_equal(Game.profile.equipment.items.size(), 1, "a mythic piece needs a second click")
	equip_button.pressed.emit()
	check_equal(Game.profile.equipment.in_slot(EquipmentData.Slot.HELM), crown, "equipped")
	check(sell_button.disabled, "worn pieces cannot be sold")
	equip_button.pressed.emit()
	check(Game.profile.equipment.in_slot(EquipmentData.Slot.HELM) == null, "taken off")
	screen.queue_free()
	Game.profile.equipment = EquipmentInventory.new()
	await host.get_tree().process_frame
