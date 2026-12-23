class_name SummaryPanel
extends Control
## What happened this night: time, kills, embers, records. The button leads to the tree, and when
## nothing there can be paid yet, the first one leads right into the next night.

signal continued
signal night_asked
## One of the two things the night left was taken.
signal found

## A panel with two columns: on a phone, and wherever one column would be taller than the
## screen (a lost night with its culprit, a deep one with its list, a candle with its words).
const WIDE_WIDTH: float = 1640.0
## A lost last night was close from this share of it on, before that nobody is told so.
const CLOSE: float = 0.7

var result: NightResult
var records: PackedStringArray = PackedStringArray()
var night_number: int = 1
## Embers still missing for the cheapest node within reach, 0 when one can be lit now and
## -1 when there is nothing left to light.
var embers_to_next: int = -1
## Where the player stands after the night. When the night left something behind, the choice
## stands beside the numbers.
var progress: Progress
## Words of the button into the next night.
var next_night: String = ""
## Nights still to survive before the last night of the place, -1 when it is behind.
var nights_to_dawn: int = -1

## Candles that burn on the way back now.
var candles: int = 0

## The longest deep nights of the place and which of them was this one.
var runs: Array[LeaderboardEntry] = []
var run: String = ""

var _continue: Button
var _next: Button
## The one of them that has the focus first.
var _first: Button
var _cards: KeepsakeCards
var _embers: Label
var _panel: PanelContainer


func _ready() -> void:
	name = "SummaryPanel"
	if progress != null:
		night_number = progress.nights
		candles = WayBack.candles(progress)
		next_night = TreeScreen.begin_words(progress)
		nights_to_dawn = progress.nights_to_dawn() if not progress.dawn_reached else -1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	SafeArea.keep(center)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(820.0, 0.0)
	center.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	# Two columns show the words on the left and the numbers on the right, so that a phone can
	# grow its text and a long summary still fits a low screen.
	var body: VBoxContainer = column
	var finds: bool = progress != null and not Keepsakes.offer(progress).is_empty()
	if finds or Mobile.is_phone() or not result.survived or not result.candle.is_empty():
		_panel.custom_minimum_size = Vector2(WIDE_WIDTH, 0.0)
		var sides: HBoxContainer = HBoxContainer.new()
		sides.add_theme_constant_override("separation", 56)
		_panel.add_child(sides)
		sides.add_child(column)
		body = VBoxContainer.new()
		body.add_theme_constant_override("separation", 12)
		for side: VBoxContainer in [column, body]:
			side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.alignment = BoxContainer.ALIGNMENT_END
		sides.add_child(body)
	else:
		_panel.add_child(column)
	var caption: Label = UiText.plain(column, &"SectionLabel", "")
	caption.text = (
		"%s - %s"
		% [
			tr(Places.NAME_KEYS[maxi(result.place, 0)]),
			tr("NIGHT_NUMBER").format({"n": night_number}),
		]
	)
	caption.uppercase = true
	var title_key: String = "SUMMARY_SURVIVED" if result.survived else "SUMMARY_LOST"
	if result.endless:
		title_key = "SUMMARY_DEEP"
	var title: Label = UiText.key(column, &"HeaderLabel", title_key)
	title.modulate = Palette.ACCENT_BRIGHT if result.survived else Palette.NIGHT
	if not result.candle.is_empty():
		_tell_candle(column)
	elif result.survived and nights_to_dawn == 0:
		UiText.key(column, &"AccentLabel", "SUMMARY_DAWN_NEAR")
	elif result.survived and nights_to_dawn > 0:
		UiText.plain(column, &"DimLabel", tr("SUMMARY_DAWN_IN").format({"n": nights_to_dawn}))
	elif result.survived:
		UiText.key(column, &"DimLabel", "SUMMARY_SURVIVED_TEXT")
	elif result.endless:
		UiText.plain(column, &"DimLabel", tr("SUMMARY_DEEP_TEXT").format({"n": result.depth}))
	elif result.final_night:
		var close: bool = result.held >= CLOSE
		UiText.key(column, &"DimLabel", "SUMMARY_LOST_LAST" if close else "SUMMARY_LOST_LAST_FAR")
	else:
		var held: int = floori(result.held * 100.0)
		UiText.plain(column, &"DimLabel", tr("SUMMARY_LOST_TEXT").format({"held": held}))
	var line: Control = Control.new()
	line.custom_minimum_size = Vector2(0.0, 34.0)
	var sun: Color = Palette.ACCENT if result.survived else Palette.OUTLINE_BRIGHT
	line.draw.connect(HudPainter.wick.bind(line, result.held, sun, Palette.SURFACE))
	line.visible = not result.endless
	column.add_child(line)
	if not result.survived and not result.endless and result.culprit != EnemyTypes.NONE:
		UiText.key(column, &"SectionLabel", "SUMMARY_CULPRIT")
		column.add_child(NightGuests.row(result.culprit, true))
	if body == column:
		column.add_child(HSeparator.new())
	if result.endless:
		_list_runs(column)
	var right: VBoxContainer = body
	if finds:
		# The numbers go under the words, the right side belongs to the choice.
		body = column
		if Mobile.is_phone():
			column.add_theme_constant_override("separation", 3)
	var minutes: String = "%d:%02d" % [int(result.seconds) / 60, int(result.seconds) % 60]
	_row(body, "SUMMARY_TIME", minutes, _is_record("seconds"))
	_row(body, "SUMMARY_KILLS", str(result.kills), _is_record("kills"))
	_embers = _row(body, "SUMMARY_EMBERS", "0", _is_record("embers"))
	_embers.modulate = Palette.ACCENT_BRIGHT
	var extras: PackedStringArray = _extras()
	if not extras.is_empty():
		var line_text: String = ", ".join(extras)
		UiText.plain(column, &"DimLabel", line_text.left(1).to_upper() + line_text.substr(1))
	if embers_to_next == 0:
		UiText.plain(column, &"AccentLabel", tr("SUMMARY_READY"))
	elif embers_to_next > 0:
		UiText.plain(column, &"DimLabel", tr("SUMMARY_NEXT").format({"n": embers_to_next}))
	body = right
	if finds:
		_cards = KeepsakeCards.new(progress)
		_cards.taken.connect(_on_taken)
		body.add_child(_cards)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, 10.0)
	body.add_child(gap)
	# With nothing to pay for in the tree the way through it would be two empty presses.
	var straight_on: bool = embers_to_next > 0 and not next_night.is_empty()
	if straight_on:
		_next = _button(body, "Next", next_night, night_asked)
	_continue = _button(body, "Continue", "SUMMARY_CONTINUE", continued)
	if straight_on:
		_continue.theme_type_variation = &"SmallButton"
		_continue.custom_minimum_size.y = 64.0
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept"], ["HINT_SELECT"])
	body.add_child(hints)
	_grow_on_phone(_panel)
	_first = _next if straight_on else _continue
	if finds:
		_wait_for_choice(true)
		UiOverlay.focus(_cards.cards()[0])
	else:
		UiOverlay.focus(_first)
	Juice.fade_in(self, 0.3)
	_count_up()
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.3, 0.9)


## The ways on open when one thing is taken: a press too many must not leave it behind.
func _wait_for_choice(waits: bool) -> void:
	for way: Button in [_next, _continue]:
		if way != null:
			way.disabled = waits


func _on_taken(_id: String) -> void:
	_wait_for_choice(false)
	UiOverlay.focus(_first)
	found.emit()


## The choice of what the night left, null when it left nothing.
func finds_cards() -> KeepsakeCards:
	return _cards


## A night of the way back: the candle, how many burn, and what that many bring.
func _tell_candle(column: VBoxContainer) -> void:
	if not result.survived:
		UiText.key(column, &"DimLabel", "CANDLE_LOST")
		return
	var told: Dictionary[String, Variant] = {
		"name": tr("CANDLE_" + result.candle.to_upper()), "n": candles, "all": WayBack.ALL
	}
	UiText.plain(column, &"AccentLabel", tr("CANDLE_LIT").format(told))
	var key: String = ""
	if candles == WayBack.SECOND_OATH:
		key = "CANDLE_SECOND_OATH"
	elif candles == WayBack.THIRD_OATH:
		key = "CANDLE_THIRD_OATH"
	if not key.is_empty():
		UiText.key(column, &"AccentLabel", key)
	elif candles < WayBack.SECOND_OATH:
		var left: int = WayBack.SECOND_OATH - candles
		UiText.plain(column, &"DimLabel", tr("CANDLE_TO_SECOND").format({"n": left}))


## What the embers are made of besides the ones that were picked up.
func _extras() -> PackedStringArray:
	var extras: PackedStringArray = PackedStringArray()
	if result.survived:
		extras.append(tr("SUMMARY_BONUS"))
	if not result.modifier.is_empty():
		var twist: String = tr(NightModifiers.name_key(result.modifier))
		var more: int = roundi(NightModifiers.reward(result.modifier) * 100.0)
		extras.append(tr("SUMMARY_TWIST").format({"name": twist, "n": more}))
	if result.hold_embers > 0:
		extras.append(tr("SUMMARY_HOLD").format({"n": result.hold_embers}))
	return extras


## The first night is the best one by nature, that is nothing to point at.
func _is_record(id: String) -> bool:
	return night_number > 1 and records.has(id)


## The local best list. The row of this night is lit.
func _list_runs(column: VBoxContainer) -> void:
	UiText.key(column, &"SectionLabel", "SUMMARY_DEEP_LIST")
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for entry: LeaderboardEntry in runs:
		var words: PackedStringArray = [
			"%d." % entry.rank,
			tr("NIGHT_NUMBER").format({"n": entry.player_name}),
			"%d:%02d" % [entry.score / 60, entry.score % 60],
		]
		for word: String in words:
			var cell: Label = Label.new()
			cell.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			cell.text = word
			cell.theme_type_variation = &"AccentLabel" if entry.player_id == run else &"DimLabel"
			grid.add_child(cell)
	column.add_child(HSeparator.new())


## Every word grows on a phone; the title is large enough already.
func _grow_on_phone(under: Node) -> void:
	if not Mobile.is_phone():
		return
	for child: Node in under.get_children():
		if child is HintBar:
			continue
		if child is Label or child is Button:
			var control: Control = child
			if control.theme_type_variation != &"HeaderLabel":
				UiText.grow_in_tree_on_phone(control)
		_grow_on_phone(child)


func continue_button() -> Button:
	return _continue


## The way right into the next night, null when the tree has something to offer.
func next_button() -> Button:
	return _next


func _button(parent: Control, id: String, words: String, asks: Signal) -> Button:
	var button: Button = Button.new()
	button.name = id
	button.text = words
	button.theme_type_variation = &"PrimaryButton"
	button.custom_minimum_size = Vector2(0.0, 88.0)
	button.pressed.connect(
		func() -> void:
			Audio.play_ui(&"ui_confirm")
			asks.emit()
	)
	parent.add_child(button)
	return button


func _count_up() -> void:
	if Juice.reduced_motion or result.embers <= 0:
		_set_embers(result.embers)
		return
	var tween: Tween = create_tween()
	tween.tween_method(_set_embers, 0, result.embers, 0.9).set_ease(Tween.EASE_OUT).set_delay(0.25)


func _set_embers(amount: int) -> void:
	_embers.text = "+%d" % amount


func _row(parent: Control, key: String, value: String, record: bool) -> Label:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	parent.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	panel.add_child(row)
	var caption: Label = Label.new()
	caption.text = key
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	if record:
		var badge: PanelContainer = PanelContainer.new()
		badge.theme_type_variation = &"BadgePanel"
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var badge_label: Label = Label.new()
		badge_label.theme_type_variation = &"SectionLabel"
		badge_label.text = "SUMMARY_RECORD"
		badge.add_child(badge_label)
		row.add_child(badge)
	var number: Label = Label.new()
	number.theme_type_variation = &"StatLabel"
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number.text = value
	row.add_child(number)
	return number
