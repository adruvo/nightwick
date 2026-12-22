extends GdUnitTestSuite
## Walks the real main menu scene with simulated keyboard and gamepad input.

const MENU: String = "res://src/ui/main_menu/main_menu.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("menu_navigation")


func before_test() -> void:
	var settings_path: String = _dir.path_join("settings.cfg")
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	Settings.use_path(settings_path)
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(_dir.path_join("save.json"))
	Save.data = SaveMigrations.defaults()
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func after() -> void:
	Settings.set_reduced_motion(false)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _focused() -> String:
	var owner_control: Control = get_viewport().gui_get_focus_owner()
	return String(owner_control.name) if owner_control != null else ""


func _key(runner: GdUnitSceneRunner, key: Key) -> void:
	runner.simulate_key_pressed(key)
	await runner.await_input_processed()
	await runner.simulate_frames(2)


func _pad(runner: GdUnitSceneRunner, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await runner.await_input_processed()
	await runner.simulate_frames(2)


func test_play_is_focused_first() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	assert_str(_focused()).is_equal("Play")


func test_keyboard_moves_focus_down_and_up() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Settings")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Quit")
	await _key(runner, KEY_UP)
	assert_str(_focused()).is_equal("Settings")
	await _key(runner, KEY_UP)
	assert_str(_focused()).is_equal("Records")


func test_gamepad_moves_focus_and_switches_hints() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var hints: HintBar = runner.find_child("Hints")
	assert_array(Array(hints.shown_glyphs())).is_equal(["Enter", "Escape"])
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	assert_str(_focused()).is_equal("Settings")
	assert_array(Array(hints.shown_glyphs())).is_equal(["A", "B"])
	await _key(runner, KEY_UP)
	assert_array(Array(hints.shown_glyphs())).is_equal(["Enter", "Escape"])


func test_enter_opens_settings_and_escape_returns_focus() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var screen: SettingsScreen = runner.find_child("SettingsScreen")
	assert_object(screen).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_instanceof(HSlider)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsScreen", true, false)).is_null()
	assert_str(_focused()).is_equal("Settings")


func test_records_open_with_both_tabs_and_close_with_escape() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Records")
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(2)
	var screen: RecordsScreen = runner.find_child("RecordsScreen", true, false)
	assert_object(screen).is_not_null()
	assert_int(screen.rows().size()).is_equal(Achievements.IDS.size())
	assert_object(get_viewport().gui_get_focus_owner()).is_equal(screen.tab_buttons()[0])
	await _key(runner, KEY_DOWN)
	assert_bool(screen.rows().has(get_viewport().gui_get_focus_owner())).is_true()
	screen.show_tab(RecordsScreen.Tab.BOARDS)
	await runner.simulate_frames(2)
	assert_int(screen.rows().size()).is_equal(Places.COUNT)
	# The heading of the column stands once over all places, not in every row.
	var heads: int = 0
	for label: Label in screen.find_children("*", "Label", true, false):
		heads += 1 if label.text == "RECORDS_LOCAL" else 0
	assert_int(heads).is_equal(1)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("RecordsScreen", true, false)).is_null()
	assert_str(_focused()).is_equal("Records")


func test_credits_open_from_the_menu_and_close_with_escape() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	for step: int in 4:
		await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Credits")
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(2)
	var screen: CreditsScreen = runner.find_child("CreditsScreen", true, false)
	assert_object(screen).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.back_button())
	# The roll goes round: at its end it starts again from the bottom.
	screen.roll().finish()
	assert_bool(screen.roll().is_done()).is_false()
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("CreditsScreen", true, false)).is_null()
	assert_str(_focused()).is_equal("Credits")


func test_gamepad_b_closes_the_credits() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var credits: Button = runner.find_child("Credits")
	credits.grab_focus()
	await _pad(runner, JOY_BUTTON_A)
	await runner.simulate_frames(2)
	assert_object(runner.find_child("CreditsScreen", true, false)).is_not_null()
	await _pad(runner, JOY_BUTTON_B)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("CreditsScreen", true, false)).is_null()
	assert_str(_focused()).is_equal("Credits")


func test_gamepad_a_opens_settings_and_b_closes_it() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_A)
	assert_object(runner.find_child("SettingsScreen")).is_not_null()
	await _pad(runner, JOY_BUTTON_B)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsScreen", true, false)).is_null()


func test_settings_slider_changes_volume_with_keyboard() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_LEFT)
	assert_float(Settings.data.master_volume).is_equal_approx(0.9, 0.001)
	await _key(runner, KEY_ESCAPE)
	var saved: SettingsData = SettingsData.new()
	saved.load_from(_dir.path_join("settings.cfg"))
	assert_float(saved.master_volume).is_equal_approx(0.9, 0.001)


func test_settings_focus_cannot_escape_to_the_menu_below() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var screen: SettingsScreen = runner.find_child("SettingsScreen")
	for step: int in 30:
		await _key(runner, KEY_DOWN)
		var focused: Control = get_viewport().gui_get_focus_owner()
		assert_bool(focused != null and screen.is_ancestor_of(focused)).is_true()


func test_language_cycle_switches_texts_live() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	for step: int in 20:
		await _key(runner, KEY_DOWN)
		var owner: Control = get_viewport().gui_get_focus_owner()
		if owner is OptionCycle and (owner as OptionCycle).current_text() == "English":
			break
	assert_object(get_viewport().gui_get_focus_owner()).is_instanceof(OptionCycle)
	var cycle: OptionCycle = get_viewport().gui_get_focus_owner()
	assert_str(cycle.current_text()).is_equal("English")
	await _key(runner, KEY_RIGHT)
	assert_str(cycle.current_text()).is_equal("Slovenčina")
	assert_str(TranslationServer.get_locale()).is_equal("sk")
	assert_str(tr("MENU_SETTINGS")).is_equal("Nastavenia")
	await _key(runner, KEY_LEFT)
	assert_str(TranslationServer.get_locale()).is_equal("en")


func test_rebinding_a_key_from_the_settings_screen() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var screen: SettingsScreen = runner.find_child("SettingsScreen")
	for step: int in 24:
		await _key(runner, KEY_DOWN)
		var owner: Control = get_viewport().gui_get_focus_owner()
		if owner is Button and (owner as Button).text == "W":
			break
	var button: Button = get_viewport().gui_get_focus_owner()
	assert_str(button.text).is_equal("W")
	await _key(runner, KEY_ENTER)
	assert_bool(screen.is_listening()).is_true()
	await _key(runner, KEY_I)
	assert_bool(screen.is_listening()).is_false()
	assert_str(button.text).is_equal("I")
	assert_str(InputGlyphs.action_text(&"move_up", InputGlyphs.Device.KEYBOARD)).is_equal("I")
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_ESCAPE)
	assert_bool(screen.is_listening()).is_false()
	assert_str(button.text).is_equal("I")
	Settings.reset_bindings()


func test_escape_asks_before_quitting_and_cancel_is_default() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_ESCAPE)
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	assert_object(dialog).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.cancel_button())
	await _key(runner, KEY_RIGHT)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.confirm_button())
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("ConfirmDialog", true, false)).is_null()
	assert_str(_focused()).is_equal("Play")


func test_progress_is_shown_from_save_and_new_game_resets_it() -> void:
	var progress: Progress = Progress.new()
	progress.embers = 12
	progress.nights = 4
	progress.owned["pulse"] = true
	progress.write_save(Save.data)
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var label: Label = runner.find_child("Progress")
	assert_str(label.text).is_equal("The Standing Stones. 12 embers, 1 lights lit")
	var play: Button = runner.find_child("Play")
	assert_str(play.text).is_equal("Continue - night 5")
	var new_game: Button = runner.find_child("NewGame")
	assert_bool(new_game.visible).is_true()
	new_game.pressed.emit()
	await runner.simulate_frames(2)
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	dialog.confirm_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_bool(Progress.from_save(Save.data).is_fresh()).is_true()
	assert_str(play.text).is_equal("Light the wick")
	assert_bool(new_game.visible).is_false()


func test_backdrop_plays_a_night_behind_the_menu() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(30)
	var backdrop: NightView = runner.find_child("Backdrop")
	assert_int(backdrop.sim.ticks).is_greater(0)
	assert_int(backdrop.sim.towers.count).is_equal(3)
