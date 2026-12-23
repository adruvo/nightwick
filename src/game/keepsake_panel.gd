class_name KeepsakePanel
extends Control
## The two things of the last night once more, for who closed the game on the summary without
## taking one: nothing the night left is lost.

signal finished

var progress: Progress

var _done: Button


func _ready() -> void:
	name = "KeepsakePanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, TwistPanel.DIM)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	SafeArea.keep(center)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(860.0, 0.0)
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	var cards: KeepsakeCards = KeepsakeCards.new(progress)
	cards.taken.connect(_on_taken)
	column.add_child(cards)
	_done = Button.new()
	_done.name = "Continue"
	_done.theme_type_variation = &"PrimaryButton"
	_done.text = "SUMMARY_CONTINUE"
	_done.custom_minimum_size = Vector2(0.0, 88.0)
	_done.disabled = true
	_done.pressed.connect(_finish)
	column.add_child(_done)
	UiText.grow_all_on_phone(column)
	UiOverlay.focus(cards.cards()[0])
	Juice.fade_in(self, 0.18)


func _unhandled_input(event: InputEvent) -> void:
	# There is no way around the choice, and no pause menu on top of it.
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()


## Opens over the tree when something still waits. on_taken saves it.
static func ask(of: Progress, blocked: Control, parent: Node, on_taken: Callable) -> KeepsakePanel:
	if Keepsakes.offer(of).is_empty():
		return null
	var panel: KeepsakePanel = KeepsakePanel.new()
	panel.progress = of
	panel.finished.connect(on_taken)
	UiOverlay.open(blocked, panel, parent)
	return panel


func _on_taken(_id: String) -> void:
	_done.disabled = false
	UiOverlay.focus(_done)


func _finish() -> void:
	Audio.play_ui(&"ui_confirm")
	UiOverlay.close(self)
	finished.emit()
