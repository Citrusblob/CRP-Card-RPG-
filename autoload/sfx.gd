extends Node
## Autoload. Plays sound effects: Sfx.play(&"coin"). The names are the files in
## res://data/sounds/. Buttons click on their own.

signal played(sound: SoundData)

const SOUND_DIRECTORY := "res://data/sounds"
const BUS := &"Sfx"
const CARD_FALLBACK := &"card_cast"

var settings: AudioSettings
var limiter := VoiceLimiter.new()

var _sounds: Dictionary[StringName, SoundData] = {}
var _player := AudioStreamPlayer.new()
var _playback: AudioStreamPlaybackPolyphonic


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_sounds()
	var stream := AudioStreamPolyphonic.new()
	# A few spare voices, because the limiter only estimates when a sound ends.
	stream.polyphony = VoiceLimiter.MAX_VOICES + 8
	_player.stream = stream
	_player.bus = BUS
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()
	use_settings(AudioSettings.new())
	get_tree().node_added.connect(_on_node_added)


## Godot reports leaked resources when the game quits before the audio thread has
## let go of them. That thread runs at least every 0.1 seconds.
func _exit_tree() -> void:
	_player.stop()
	_playback = null
	OS.delay_msec(130)


func play(sound_name: StringName) -> void:
	var sound := get_sound(sound_name)
	if sound == null:
		push_error("There is no sound named '%s' in %s" % [sound_name, SOUND_DIRECTORY])
		return
	_start(sound)


func play_card(card: CardData) -> void:
	_start(card.cast_sound if card.cast_sound != null else get_sound(CARD_FALLBACK))


## Returns null when there is no such sound.
func get_sound(sound_name: StringName) -> SoundData:
	return _sounds.get(sound_name)


func get_sound_names() -> Array[StringName]:
	return _sounds.keys()


## Tests use this to stay away from the real settings.
func use_settings(new_settings: AudioSettings) -> void:
	settings = new_settings
	_apply_settings()


## From 0 to 1.
func set_volume(volume: float) -> void:
	settings.volume = clampf(volume, 0.0, 1.0)
	_apply_settings()
	_save_settings()


func set_muted(muted: bool) -> void:
	settings.muted = muted
	_apply_settings()
	_save_settings()


func _start(sound: SoundData) -> void:
	if settings.muted:
		return
	var stream: AudioStream = sound.streams.pick_random()
	var pitch := 1.0 + randf_range(-sound.pitch_variation, sound.pitch_variation)
	var now := Time.get_ticks_usec() / 1_000_000.0
	if not limiter.try_start(sound, stream.get_length() / pitch, now):
		return
	_playback.play_stream(stream, 0.0, sound.volume_db, pitch)
	played.emit(sound)


func _load_sounds() -> void:
	for file: String in ResourceLoader.list_directory(SOUND_DIRECTORY):
		var sound := load(SOUND_DIRECTORY.path_join(file)) as SoundData
		if sound == null:
			continue
		var problems := sound.get_problems()
		if problems.is_empty():
			_sounds[StringName(file.get_basename())] = sound
		else:
			push_error("Skipped sound %s: %s" % [file, ", ".join(problems)])


func _apply_settings() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_volume_linear(bus, settings.volume)
	AudioServer.set_bus_mute(bus, settings.muted)


func _save_settings() -> void:
	var error := settings.save()
	if error != OK:
		push_error("Could not save to %s: %s" % [settings.path, error_string(error)])


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button != null and not button.pressed.is_connected(_on_button_pressed):
		button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	play(&"ui_click")
