extends TestCase

const RUN_SCENE := preload("res://run/run.tscn")
const HUSK := preload("res://data/enemies/husk.tres")
const TEST_SETTINGS := "user://test_settings.cfg"

var _heard: Array[StringName] = []


## Starts with default settings, no busy voices and an empty list of heard sounds.
func _listen() -> void:
	DirAccess.remove_absolute(TEST_SETTINGS)
	Sfx.use_settings(AudioSettings.new(TEST_SETTINGS))
	if not Sfx.played.is_connected(_on_played):
		Sfx.played.connect(_on_played)
	_forget()


func _forget() -> void:
	Sfx.limiter = VoiceLimiter.new()
	_heard.clear()


func _on_played(sound: SoundData) -> void:
	_heard.append(StringName(sound.resource_path.get_file().get_basename()))


func _start_run() -> Run:
	var run := RUN_SCENE.instantiate() as Run
	run.deck_override = {"mend": 1}
	run.leave_when_finished = false
	host.add_child(run)
	run.set_process(false)
	run.draw_timer = 1000.0
	return run


func _new_sound(max_voices: int, cooldown: float, important: bool = false) -> SoundData:
	var sound := SoundData.new()
	sound.max_voices = max_voices
	sound.cooldown = cooldown
	sound.important = important
	return sound


func test_sound_files_are_clean() -> void:
	for sound_name: StringName in Sfx.get_sound_names():
		for stream: AudioStream in Sfx.get_sound(sound_name).streams:
			var file := stream.resource_path
			# The imported stream is compressed, so this reads the source file.
			var source := AudioStreamWAV.load_from_file(file)
			var bytes := source.data
			var peak := 0
			var first_loud := -1
			@warning_ignore("integer_division")
			var count := bytes.size() / 2
			for i: int in count:
				peak = maxi(peak, absi(bytes.decode_s16(i * 2)))
				if first_loud < 0 and peak > 1500:
					first_loud = i
			check(peak > 4000, "%s is too quiet: peak %d" % [file, peak])
			check(peak < 24000, "%s has too little headroom: peak %d" % [file, peak])
			check(first_loud >= 0 and first_loud < source.mix_rate * 0.2, "%s starts late" % file)
			check(absi(bytes.decode_s16(0)) < 400 and absi(bytes.decode_s16(count * 2 - 2)) < 400,
					"%s clicks at an end" % file)
			check(source.get_length() < 2.0, "%s is %.1f s long" % [file, source.get_length()])


func test_every_sound_of_the_list_exists() -> void:
	for sound_name: StringName in [&"gem_pickup", &"level_up", &"upgrade_choose", &"pause",
			&"magnet"] as Array[StringName]:
		check(Sfx.get_sound(sound_name) != null, sound_name)


func test_every_card_makes_one_sound() -> void:
	_listen()
	check_equal(Game.cards.all.size(), 27, "cards")
	for card: CardData in Game.cards.all:
		check(card.cast_sound != null, "%s has no sound of its own" % card.id)
		_forget()
		Sfx.play_card(card)
		check_equal(_heard.size(), 1, "sounds for %s" % card.id)
		if card.cast_sound != null:
			check(Sfx.get_sound_names().has(StringName(card.cast_sound.resource_path.get_file().get_basename())),
					"%s uses a sound that Sfx knows" % card.id)


## The boulder falls for 0.7 seconds. Its slam has to come at the end of the fall.
func test_boulder_slams_when_it_lands() -> void:
	var fall := (Game.cards.get_card("boulder").effects[0] as MeteorEffect).fall_time
	var source := AudioStreamWAV.load_from_file("res://assets/sounds/boulder.wav")
	var bytes := source.data
	var peak := 0
	var peak_at := 0
	@warning_ignore("integer_division")
	for i: int in bytes.size() / 2:
		if absi(bytes.decode_s16(i * 2)) > peak:
			peak = absi(bytes.decode_s16(i * 2))
			peak_at = i
	check_near(float(peak_at) / source.mix_rate, fall, 0.08, "time of the slam")


func test_card_without_a_sound_uses_the_general_one() -> void:
	_listen()
	Sfx.play_card(CardData.new())
	check_equal(_heard, [&"card_cast"] as Array[StringName], "fallback")


func test_a_sound_cannot_pile_up() -> void:
	var limiter := VoiceLimiter.new()
	var sound := _new_sound(2, 0.1)
	check(limiter.try_start(sound, 1.0, 0.0), "first")
	check(not limiter.try_start(sound, 1.0, 0.05), "blocked by the cooldown")
	check(limiter.try_start(sound, 1.0, 0.1), "second voice")
	check(not limiter.try_start(sound, 1.0, 0.5), "no third voice")
	check(limiter.try_start(_new_sound(2, 0.1), 1.0, 0.5), "another sound still plays")
	check(limiter.try_start(sound, 1.0, 1.05), "plays again after the first ended")


func test_important_sounds_have_reserved_voices() -> void:
	var limiter := VoiceLimiter.new()
	var started := 0
	for i: int in 100:
		if limiter.try_start(_new_sound(1, 0.0), 1.0, 0.0):
			started += 1
	check_equal(started, VoiceLimiter.MAX_VOICES - VoiceLimiter.RESERVED_VOICES, "normal voices")
	for i: int in 100:
		if limiter.try_start(_new_sound(1, 0.0, true), 1.0, 0.0):
			started += 1
	check_equal(started, VoiceLimiter.MAX_VOICES, "all voices")
	check_equal(limiter.active_count(1.0), 0, "voices after the sounds ended")


## A minute in which hundreds of enemies are hit and die in every frame.
func test_a_large_horde_stays_within_the_limits() -> void:
	var limiter := VoiceLimiter.new()
	var most := 0
	var hits := 0
	for frame: int in 60 * 60:
		var now := frame / 60.0
		for enemy: int in 20:
			for sound_name: StringName in [&"enemy_hit", &"enemy_death", &"coin"] as Array[StringName]:
				var sound := Sfx.get_sound(sound_name)
				if limiter.try_start(sound, sound.streams[0].get_length(), now) \
						and sound_name == &"enemy_hit":
					hits += 1
		most = maxi(most, limiter.active_count(now))
	check(most <= 8, "%d voices at once" % most)
	check(hits > 60 * 5 and hits < 60 * 16, "%d hit sounds in a minute" % hits)


## A minute in which gems are collected in every frame.
func test_many_gems_at_once_stay_quiet() -> void:
	var limiter := VoiceLimiter.new()
	var sound := Sfx.get_sound(&"gem_pickup")
	var most := 0
	var played := 0
	for frame: int in 60 * 60:
		var now := frame / 60.0
		for gem: int in 10:
			if limiter.try_start(sound, sound.streams[0].get_length(), now):
				played += 1
		most = maxi(most, limiter.active_count(now))
	check(most <= 2, "%d gem sounds at once" % most)
	check(played > 60 * 5 and played <= 60 * 13, "%d gem sounds in a minute" % played)


func test_overlapping_sounds_go_through_a_limiter() -> void:
	var bus := AudioServer.get_bus_index(Sfx.BUS)
	check(bus > 0, "own bus")
	var limiter := AudioServer.get_bus_effect(bus, 0) as AudioEffectHardLimiter
	check(limiter != null and limiter.ceiling_db < 0.0, "limits below 0 dB")
	check(AudioServer.is_bus_effect_enabled(bus, 0), "limiter is on")


func test_events_of_a_run() -> void:
	_listen()
	var run := _start_run()

	_forget()
	run.play_card(Game.cards.get_card("mend"))
	check_equal(_heard, [&"card_draw", &"heal"] as Array[StringName], "card")
	_forget()
	run.play_card(Game.cards.get_card("mend"), true)
	check_equal(_heard, [&"heal"] as Array[StringName], "echo of a card")

	var enemy := run.horde.spawn(HUSK, Vector2(2000, 0))
	_forget()
	run.hit(enemy, 1.0)
	check_equal(_heard, [&"enemy_hit"] as Array[StringName], "hit")
	_forget()
	run.hit(enemy, 0.0, Vector2.RIGHT)
	check(_heard.is_empty(), "a push without damage is silent")
	run.hit(enemy, 10000.0)
	var death_sounds: Array[StringName] = []
	if run.magnet_field.count() > 0:
		death_sounds.append(&"reveal_rare")
	death_sounds.append(&"enemy_death")
	check_equal(_heard, death_sounds, "death")
	_forget()
	run.hit(run.horde.spawn(run.waves.boss, Vector2(2000, 0)), 100000.0)
	var expected_boss_sounds := 3 if run.magnet_field.count() > 0 else 2
	check_equal(_heard.size(), expected_boss_sounds, "death of the boss and its drops")
	check_equal(_heard[-1], &"boss_death", "death of the boss")
	check(String(_heard[0]).begins_with("reveal_"), "the drop is announced like a card")
	_forget()
	run.boss_spawned.emit(run.waves.boss)
	check_equal(_heard, [&"boss_arrival"] as Array[StringName], "arrival of the boss")
	_forget()
	run.coin_field.collected.emit(1)
	check_equal(_heard, [&"coin"] as Array[StringName], "coin")
	_forget()
	run.gem_field.collected.emit(1)
	check_equal(_heard, [&"gem_pickup"] as Array[StringName], "gem")

	run.experience.add(run.experience.needed())
	run.step(1.0 / 60.0, Vector2.ZERO)
	check(run.is_choosing, "level-up opens the choice")
	check_equal(_heard, [&"gem_pickup", &"level_up"] as Array[StringName], "level-up")
	_forget()
	run.choose_upgrade(run.get_offered()[0])
	check_equal(_heard, [&"upgrade_choose"] as Array[StringName], "upgrade")

	var pause := run.get_node("Hud/PauseMenu") as PauseMenu
	_forget()
	pause.set_open(true)
	check_equal(_heard, [&"pause"] as Array[StringName], "pause opens")
	_forget()
	pause.set_open(false)
	check(_heard.is_empty(), "resuming is silent")

	_forget()
	run.player.vitals.add_shield(10.0, 5.0)
	run.player.take_hit(4.0)
	check_equal(_heard, [&"shield_hit"] as Array[StringName], "shield takes the hit")
	run.player.vitals.invulnerable_time = 0.0
	_forget()
	run.player.take_hit(20.0)
	check_equal(_heard, [&"player_hurt"] as Array[StringName], "player hurt")
	run.play_card(Game.cards.get_card("phoenix_soul"))
	run.player.vitals.invulnerable_time = 0.0
	_forget()
	run.player.take_hit(1000.0)
	check_equal(_heard, [&"revive"] as Array[StringName], "revival")
	run.player.vitals.invulnerable_time = 0.0
	_forget()
	run.player.take_hit(1000.0)
	check_equal(_heard, [&"player_death"] as Array[StringName], "player death")

	run.queue_free()
	await host.get_tree().process_frame


## A card can play another card, which may be reported before or after it.
func test_two_cards_at_once_are_both_heard() -> void:
	_listen()
	var run := _start_run()
	for ids: Array in [["mend", "stone_ward"], ["stone_ward", "mend"]]:
		_forget()
		for id: String in ids:
			run.card_played.emit(Game.cards.get_card(id), false)
		check(_heard.has(&"heal") and _heard.has(&"shield"), "both casts in %s" % [_heard])
		check_equal(_heard.count(&"card_draw"), 1, "draws at the same moment")
	run.queue_free()
	await host.get_tree().process_frame


func test_opening_a_pack() -> void:
	_listen()
	Game.profile.coins = Game.booster_pack.price
	var shop := (load(Screens.SHOP) as PackedScene).instantiate()
	host.add_child(shop)
	(shop.get_node("%BuyButton") as Button).pressed.emit()
	check_equal(_heard, [&"ui_click", &"pack_buy", &"pack_open"] as Array[StringName], "buying")
	_forget()
	await host.get_tree().create_timer(4.0).timeout
	check_equal(_heard.size(), Game.booster_pack.cards_per_pack, "one sound per card")
	check(_heard.all(func(id: StringName) -> bool: return id.begins_with("reveal_")), "reveals")
	shop.queue_free()
	await host.get_tree().process_frame


func test_results_screen() -> void:
	_listen()
	for record: bool in [false, true]:
		Game.last_run = RunSummary.new()
		Game.last_run.is_best_time = record
		_forget()
		var screen := (load(Screens.RESULTS) as PackedScene).instantiate()
		host.add_child(screen)
		check_equal(_heard, [&"results_record" if record else &"results"] as Array[StringName],
				"record %s" % record)
		screen.queue_free()
		await host.get_tree().process_frame


func test_volume_is_saved() -> void:
	_listen()
	check_near(Sfx.settings.volume, AudioSettings.DEFAULT_VOLUME, 0.001, "volume without a file")
	check(not Sfx.settings.muted, "sound is on without a file")
	Sfx.set_volume(0.35)
	Sfx.set_muted(true)
	var loaded := AudioSettings.new(TEST_SETTINGS)
	check_near(loaded.volume, 0.35, 0.001, "volume in the next session")
	check(loaded.muted, "muted in the next session")
	DirAccess.remove_absolute(TEST_SETTINGS)


func test_unusable_settings_fall_back() -> void:
	for text: String in ["[audio]\nvolume=\"loud\"\nmuted=3\n", "[audio]\n", ""]:
		FileAccess.open(TEST_SETTINGS, FileAccess.WRITE).store_string(text)
		var loaded := AudioSettings.new(TEST_SETTINGS)
		check_near(loaded.volume, AudioSettings.DEFAULT_VOLUME, 0.001, "volume")
		check(not loaded.muted, "muted")
	FileAccess.open(TEST_SETTINGS, FileAccess.WRITE).store_string("[audio]\nvolume=7.0\n")
	check_near(AudioSettings.new(TEST_SETTINGS).volume, 1.0, 0.001, "volume above the maximum")
	DirAccess.remove_absolute(TEST_SETTINGS)


func test_settings_do_not_touch_the_save() -> void:
	_listen()
	Game.save()
	var before := FileAccess.get_file_as_string(TEST_SAVE)
	Sfx.set_volume(0.2)
	check_equal(FileAccess.get_file_as_string(TEST_SAVE), before, "save file")


func test_volume_control() -> void:
	_listen()
	var bus := AudioServer.get_bus_index(Sfx.BUS)
	for path: String in [Screens.MAIN_MENU, Screens.RUN]:
		var screen := (load(path) as PackedScene).instantiate()
		host.add_child(screen)
		var control := screen.find_child("VolumeControl", true, false) as VolumeControl
		check(control != null, "%s has a volume control" % path)
		var slider := control.get_node("%Slider") as HSlider
		var button := control.get_node("%MuteButton") as Button
		slider.value = 0.5
		check_near(AudioServer.get_bus_volume_linear(bus), 0.5, 0.01, "slider sets the volume")
		button.pressed.emit()
		check(AudioServer.is_bus_mute(bus), "button mutes")
		_forget()
		Sfx.play(&"coin")
		check(_heard.is_empty(), "nothing plays while muted")
		button.pressed.emit()
		check(not AudioServer.is_bus_mute(bus), "button turns sound on again")
		button.pressed.emit()
		slider.value = 0.8
		check(not Sfx.settings.muted, "moving the slider turns sound on")
		screen.queue_free()
		await host.get_tree().process_frame
	DirAccess.remove_absolute(TEST_SETTINGS)
