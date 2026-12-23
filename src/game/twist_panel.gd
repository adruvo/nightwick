class_name TwistPanel
extends Control
## Before a night that was tried before: two twists, pick one. Each changes how the night is
## played and pays for it. When the last night is open it waits here as a third card, and after
## the dawn of the place the deep night does. Who lost the same night twice may
## have it without a twist.

## choice goes into Game.start_night, "" when the player went back.
signal finished(choice: String)

const CARD: Vector2 = Vector2(430.0, 510.0)
## A candle tells its boss and its twist, so after the end all cards are taller.
const CARD_TALL: Vector2 = Vector2(430.0, 620.0)
## Dark enough that the words of the tree behind do not read through between the cards.
const DIM: float = 0.985

var progress: Progress

var _cards: Array[Button] = []
var _row: HBoxContainer
var _done: bool = false


func _ready() -> void:
	name = "TwistPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, DIM)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	SafeArea.keep(center)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	var title: Label = UiText.key(column, &"HeaderLabel", "TWIST_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var text: Label = UiText.key(column, &"DimLabel", "TWIST_TEXT")
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 26)
	column.add_child(_row)
	var offered: PackedStringArray = progress.choices()
	if progress.is_finished():
		# The road is walked: one plain twist is enough, the rest is the way back.
		offered.resize(mini(offered.size(), 1))
	for id: String in offered:
		var percent: int = roundi(NightModifiers.reward(id) * 100.0)
		var more: String = tr("TWIST_REWARD").format({"n": percent})
		var title_text: String = tr(NightModifiers.name_key(id))
		var words: String = tr(NightModifiers.desc_key(id))
		_row.add_child(_card(id, NightModifiers.icon(id), title_text, words, more))
	var last_open: bool = progress.is_last_night()
	if progress.may_rest() and not progress.is_finished():
		var plain: String = tr("TWIST_PLAIN")
		var same: String = tr("TWIST_PLAIN_DESC")
		_row.add_child(_card(Progress.PLAIN_NIGHT, "flame", plain, same, tr("TWIST_PLAIN_REWARD")))
	if last_open:
		var more: String = tr("TWIST_LAST_REWARD")
		_row.add_child(_card(Progress.LAST_NIGHT, "dawn", tr("NIGHT_LAST"), _last_words(), more))
	if progress.dawn_reached:
		var best: int = int(progress.place_deep[progress.place])
		var more: String = tr("TWIST_DEEP_REWARD")
		if best > 0:
			more = tr("TWIST_DEEP_BEST").format({"time": Progress.clock(best)})
		_row.add_child(
			_card(Progress.DEEP_NIGHT, "deep", tr("NIGHT_DEEP"), tr("TWIST_DEEP_DESC"), more)
		)
	for oath: String in WayBack.offers(progress):
		_add_candle(oath)
	var hints: HintBar = HintBar.new()
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_BACK"])
	column.add_child(hints)
	var back: Button = Button.new()
	back.name = "Back"
	back.theme_type_variation = &"SmallButton"
	back.text = "COMMON_BACK"
	back.custom_minimum_size = Vector2(220.0, 64.0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_finish.bind(""))
	column.add_child(back)
	var waits: bool = last_open or progress.is_finished()
	UiOverlay.focus(_cards[-1] if waits else _cards[0])
	Juice.fade_in(self, 0.18)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish("")


func cards() -> Array[Button]:
	return _cards


## What the last night asks for: to hold on, or to bring somebody down.
func _last_words() -> String:
	var again: bool = progress.place_lost[progress.place] > 0
	var boss: int = Places.BOSS[progress.place]
	if boss == EnemyTypes.NONE:
		return tr("TWIST_LAST_AGAIN" if again else "TWIST_LAST_DESC")
	if again and NightGuests.is_met(progress, boss):
		return tr("TWIST_LAST_BOSS").format({"boss": tr(EnemyTypes.NAME_KEYS[boss])})
	return tr("TWIST_LAST_SOMEBODY")


## The way back: who waits here for this oath, and what the next candles bring.
func _add_candle(oath: String) -> void:
	var words: String = (
		tr("CANDLE_DESC")
		. format(
			{
				"boss": tr(EnemyTypes.NAME_KEYS[WayBack.BOSS[progress.place]]),
				"twist": tr(NightModifiers.name_key(WayBack.twist(progress.place, oath))),
				"what": tr(NightModifiers.desc_key(WayBack.twist(progress.place, oath))),
			}
		)
	)
	var burning: int = WayBack.candles(progress)
	var more: String = tr("CANDLE_COUNT").format({"n": burning, "all": WayBack.ALL})
	var title: String = tr("CANDLE_" + oath.to_upper())
	_row.add_child(_card(WayBack.CHOICE + oath, "candle", title, words, more))


func _card(id: String, icon: String, title: String, text: String, reward: String) -> Button:
	var card: Button = Button.new()
	card.name = "Card_" + id.replace(":", "_")
	card.custom_minimum_size = CARD_TALL if progress.is_finished() else CARD
	card.pressed.connect(_finish.bind(id))
	card.mouse_entered.connect(card.grab_focus)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	card.add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var picture: Control = Control.new()
	picture.custom_minimum_size = Vector2(0.0, 120.0)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if id == Progress.LAST_NIGHT and Places.BOSS[progress.place] != EnemyTypes.NONE:
		picture.draw.connect(_draw_boss.bind(picture, Places.BOSS[progress.place]))
	else:
		picture.draw.connect(_draw_icon.bind(picture, icon))
	column.add_child(picture)
	UiText.plain(column, &"SubHeaderLabel", title, true)
	var words: Label = UiText.plain(column, &"", text, true)
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	UiText.plain(column, &"AccentLabel", reward, true)
	_cards.append(card)
	return card


func _draw_icon(picture: Control, icon: String) -> void:
	var middle: Vector2 = picture.size * 0.5
	var pen: Pen = Pen.new(picture)
	NightPainter.glow(pen, middle, 96.0, Color(Palette.EMBER, 0.3))
	PictureSheet.draw(pen, icon, middle, 118.0, Color.WHITE)
	pen.flush()


## The face of the boss, only its outline before it was met.
func _draw_boss(picture: Control, boss: int) -> void:
	var middle: Vector2 = picture.size * 0.5
	var met: bool = NightGuests.is_met(progress, boss)
	var pen: Pen = Pen.new(picture)
	NightPainter.glow(pen, middle, 96.0, Color(Palette.EMBER, 0.3))
	NightGuests.portrait(pen, middle, 132.0, boss, met)
	pen.flush()


func _finish(choice: String) -> void:
	if _done:
		return
	_done = true
	Audio.play_ui(&"ui_back" if choice.is_empty() else &"ui_confirm")
	UiOverlay.close(self)
	finished.emit(choice)
