class_name KeepsakeCards
extends VBoxContainer
## The two things the night left behind. One press takes one, the other goes out, and what is
## already kept stands below.

signal taken(id: String)

const HEIGHT: float = 158.0
const PICTURE: float = 104.0
## The one that was left behind.
const LEFT: Color = Color(0.42, 0.42, 0.5, 0.45)

var progress: Progress

var _cards: Dictionary[String, Button] = {}
var _kept: KeepsakeRow
var _title: Label
var _text: Label


func _init(of: Progress) -> void:
	name = "KeepsakeCards"
	progress = of
	add_theme_constant_override("separation", 10)


func _ready() -> void:
	_title = UiText.key(self, &"AccentLabel", "KEEP_TITLE")
	for id: String in Keepsakes.offer(progress):
		_add_card(id)
	_text = UiText.key(self, &"DimLabel", "KEEP_TEXT")
	_kept = KeepsakeRow.new(progress)
	add_child(_kept)


func cards() -> Array[Button]:
	return _cards.values()


func _add_card(id: String) -> void:
	var card: Button = Button.new()
	card.name = "Keep_" + id
	card.custom_minimum_size = Vector2(0.0, HEIGHT)
	card.pressed.connect(_take.bind(id))
	card.mouse_entered.connect(card.grab_focus)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	# A button does not grow with what stands in it: a long word or a large text would hang out.
	margin.minimum_size_changed.connect(
		func() -> void:
			card.custom_minimum_size.y = maxf(HEIGHT, margin.get_combined_minimum_size().y)
	)
	card.add_child(margin)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	margin.add_child(row)
	var picture: Control = Control.new()
	picture.custom_minimum_size = Vector2(PICTURE, 0.0)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(_draw_sign.bind(picture, Keepsakes.icon(id)))
	row.add_child(picture)
	var words: VBoxContainer = VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	UiText.key(words, &"CoachLabel", Keepsakes.name_key(id))
	# What it does is the choice, so it is told on every screen. How a thing looks is not.
	var rule: Label = UiText.plain(words, &"AccentLabel", gain(id))
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Keepsakes.is_small(id):
		if not Mobile.is_phone():
			UiText.key(words, &"DimLabel", Keepsakes.desc_key(id))
	elif Keepsakes.count(progress, id) > 0:
		UiText.key(words, &"DimLabel", "KEEP_AGAIN")
	add_child(card)
	_cards[id] = card


## What the thing does: its rule, or the number it makes larger in the words of the tree.
func gain(id: String) -> String:
	if not Keepsakes.is_small(id):
		return tr(Keepsakes.desc_key(id))
	var fx: Dictionary = Keepsakes.effects(id)
	for key: String in fx:
		var value: float = fx[key]
		var number: String = "%+d" % roundi(value)
		if key.ends_with("_mult"):
			number = "%+d %%" % roundi((value - 1.0) * 100.0)
		var name_key: String = NodeChange.name_of(key)
		if name_key.is_empty():
			return tr("KEEP_GAIN_MATCH")
		return "%s  %s" % [tr(name_key), number]
	return ""


func _take(id: String) -> void:
	if not Keepsakes.take(progress, id):
		return
	Audio.play_ui(&"ui_confirm")
	for other: String in _cards:
		var card: Button = _cards[other]
		card.disabled = true
		card.focus_mode = Control.FOCUS_NONE
		if other != id:
			card.modulate = LEFT
	_title.text = "KEEP_TAKEN"
	_text.modulate.a = 0.0
	_kept.refresh()
	taken.emit(id)


func _draw_sign(picture: Control, sign_name: String) -> void:
	var middle: Vector2 = picture.size * 0.5
	var pen: Pen = Pen.new(picture)
	NightPainter.glow(pen, middle, 66.0, Color(Palette.EMBER, 0.24))
	PictureSheet.draw(pen, sign_name, middle, 88.0, Color.WHITE)
	pen.flush()
