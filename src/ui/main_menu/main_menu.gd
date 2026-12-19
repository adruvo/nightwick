extends Control
## Main menu: play or continue, records, settings, quit, credits, new game. Behind it a small
## night plays by itself. Works with keyboard, gamepad, mouse and touch.

const SETTINGS_SCENE: PackedScene = preload("res://src/ui/settings/settings_screen.tscn")
## On a phone the words of the menu grow by this much, the buttons by the other.
const PHONE_GROWTH: float = 1.4
const PHONE_BUTTON: Vector2 = Vector2(1.3, 1.22)
const PHONE_SEPARATION: int = 12
const PHONE_GAP: float = 12.0

var _view: NightView
var _sim: NightSim
var _bot: BotPlayer = BotPlayer.new()
var _ticker: FixedTick = FixedTick.new(60)

@onready var _content: MarginContainer = %Content
@onready var _play: Button = %Play
@onready var _records: Button = %Records
@onready var _settings: Button = %Settings
@onready var _quit: Button = %Quit
@onready var _new_game: Button = %NewGame
@onready var _credits: Button = %Credits
@onready var _small: HBoxContainer = %Small
@onready var _progress: Label = %Progress
@onready var _demo_badge: PanelContainer = %DemoBadge
@onready var _version: Label = %Version
@onready var _hints: HintBar = %Hints
@onready var _column: VBoxContainer = %Column
@onready var _tagline: Label = %Tagline
@onready var _gap: Control = %Gap


func _ready() -> void:
	_start_attract()
	SafeArea.keep(_content)
	_play.pressed.connect(_on_play)
	_records.pressed.connect(_on_records)
	_settings.pressed.connect(_on_settings)
	_quit.pressed.connect(_on_quit)
	_new_game.pressed.connect(_on_new_game)
	_credits.pressed.connect(_on_credits)
	_demo_badge.visible = Platform.entitlements.is_demo()
	_version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	# The night behind it can put a nightmare right under the number: a dark edge keeps it read.
	_version.add_theme_color_override("font_outline_color", Palette.BACKGROUND_DEEP)
	_version.add_theme_constant_override("outline_size", 10)
	_hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_QUIT"])
	# Quit makes no sense on phones and consoles handle it themselves.
	_quit.visible = not OS.has_feature("mobile")
	_play.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_progress.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_refresh_progress()
	_grow_for_phone()
	# An old save earns what it already did, before the list is ever opened.
	Platform.achievements.record(Progress.from_save(Save.data), null)
	Audio.play_night_loops()
	UiOverlay.focus(_play)
	Juice.slide_in(_content, Vector2(-60.0, 0.0), 0.4)


func _process(delta: float) -> void:
	for tick: int in _ticker.advance(delta):
		_sim.step(_bot.decide(_sim))
		_view.consume_events(_sim)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_progress()


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_quit()


## A night that never ends, played by the bot, as the living background.
func _start_attract() -> void:
	var params: NightParams = NightParams.new()
	params.seed_value = 2026
	params.depth = 2
	params.place = Progress.from_save(Save.data).place
	params.duration = 100000.0
	params.flame_max = 1000000.0
	params.light_radius = 190.0
	params.horde_mult = 9.0
	params.tower_slots = 3
	params.damage_mult = 2.5
	params.auto_collect = true
	_sim = NightSim.new(params)
	_bot.place_towers(_sim)
	for tick: int in 1500:
		_sim.step(_bot.decide(_sim))
	_view = NightView.new()
	_view.name = "Backdrop"
	_view.anchor = Vector2(0.68, 0.52)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.sim = _sim
	_view.zoom = 1.35
	_view.show_gauges = false
	add_child(_view)
	_view.show_place(params.place)
	move_child(_view, 0)
	# The night fades out under the words: nothing crawls over the title and the buttons.
	var shade: TextureRect = TextureRect.new()
	var fade: GradientTexture2D = GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(Palette.BACKGROUND_DEEP, 0.94))
	fade.gradient.set_color(1, Color(Palette.BACKGROUND_DEEP, 0.0))
	fade.gradient.add_point(0.7, Color(Palette.BACKGROUND_DEEP, 0.86))
	shade.texture = fade
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_right = 0.55
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)
	move_child(shade, 1)


## A phone shows the 1920x1080 menu on a small glass: words and buttons grow there, the gaps
## between them shrink so that everything still fits above the footer.
func _grow_for_phone() -> void:
	if not Mobile.is_phone():
		return
	for button: Button in [_play, _records, _settings, _quit, _new_game, _credits]:
		UiText.grow_in_tree_on_phone(button, PHONE_GROWTH)
		button.custom_minimum_size = button.custom_minimum_size * PHONE_BUTTON
	for label: Label in [_tagline, _progress, _version]:
		UiText.grow_in_tree_on_phone(label, PHONE_GROWTH)
	_small.custom_minimum_size.x *= PHONE_BUTTON.x
	_column.add_theme_constant_override(&"separation", PHONE_SEPARATION)
	_gap.custom_minimum_size.y = PHONE_GAP


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _refresh_progress() -> void:
	var progress: Progress = Progress.from_save(Save.data)
	var fresh: bool = progress.is_fresh()
	_new_game.visible = not fresh
	if fresh:
		_play.text = tr("MENU_PLAY")
		_progress.text = ""
		return
	_play.text = tr("MENU_CONTINUE").format({"n": progress.night_number()})
	_progress.text = (
		tr("MENU_PROGRESS")
		. format(
			{
				"place": tr(Places.NAME_KEYS[progress.place]),
				"embers": progress.embers,
				"lit": progress.owned_count() - 1,
			}
		)
	)


func _on_play() -> void:
	Audio.play_ui(&"ui_confirm")
	SceneRouter.go_to_game()


func _on_records() -> void:
	UiOverlay.open(_content, RecordsScreen.new(), self)


func _on_settings() -> void:
	var screen: Control = SETTINGS_SCENE.instantiate()
	UiOverlay.open(_content, screen, self)


func _on_credits() -> void:
	UiOverlay.open(_content, CreditsScreen.new(), self)


func _on_new_game() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"NEW_GAME_TITLE", "NEW_GAME_TEXT", "NEW_GAME_CONFIRM"
	)
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_new_game_answer)


func _on_new_game_answer(confirmed: bool) -> void:
	if not confirmed:
		return
	Save.data = SaveMigrations.defaults()
	Save.save_game()
	_refresh_progress()
	UiOverlay.focus(_play)


func _on_quit() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM")
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_quit_answer)


func _on_quit_answer(confirmed: bool) -> void:
	if confirmed:
		SceneRouter.quit_game()
