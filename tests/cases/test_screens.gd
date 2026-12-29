extends TestCase


func test_every_screen_opens() -> void:
	for path: String in [Screens.MAIN_MENU, Screens.SHOP, Screens.DECK_EDITOR, Screens.EQUIPMENT,
			Screens.RESULTS, Screens.RUN]:
		var screen := (load(path) as PackedScene).instantiate()
		host.add_child(screen)
		for frame: int in 3:
			await host.get_tree().process_frame
		check(screen.is_inside_tree(), path)
		screen.queue_free()
		await host.get_tree().process_frame
