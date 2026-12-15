class_name SummaryPanel
extends Control
## What happened this night: time, kills, embers, records. One button leads to the tree.

signal continued

var result: NightResult
var records: PackedStringArray = PackedStringArray()
var night_number: int = 1
## Embers still missing for the cheapest node within reach, 0 when one can be lit now and
## -1 when there is nothing left to light.
var embers_to_next: int = -1
## Nights still to survive before the last night of the place, -1 when it is behind.
var nights_to_dawn: int = -1

## Candles that burn on the way back now.
var candles: int = 0

## The longest deep nights of the place and which of them was this one.
var runs: Array[LeaderboardEntry] = []
var run: String = ""

var _continue: Button
var _embers: Label
var _panel: PanelContainer


func _ready() -> void:
	name = "SummaryPanel"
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
		UiText.key(column, &"DimLabel", "SUMMARY_LOST_LAST")
	else:
		var held: int = floori(result.held * 100.0)
		UiText.plain(column, &"DimLabel", tr("SUMMARY_LOST_TEXT").format({"held": held}))
	var line: Control = Control.new()
	line.custom_minimum_size = Vector2(0.0, 34.0)
	var sun: Color = Palette.ACCENT if result.survived else Palette.OUTLINE_BRIGHT
	line.draw.connect(HudPainter.wick.bind(line, result.held, sun, Palette.SURFACE))
	line.visible = not result.endless
	column.add_child(line)
	column.add_child(HSeparator.new())
	if result.endless:
		_list_runs(column)
	var minutes: String = "%d:%02d" % [int(result.seconds) / 60, int(result.seconds) % 60]
	_row(column, "SUMMARY_TIME", minutes, _is_record("seconds"))
	_row(column, "SUMMARY_KILLS", str(result.kills), _is_record("kills"))
	_embers = _row(column, "SUMMARY_EMBERS", "0", _is_record("embers"))
	_embers.modulate = Palette.ACCENT_BRIGHT
	var extras: PackedStringArray = _extras()
	if not extras.is_empty():
		var line_text: String = ", ".join(extras)
		UiText.plain(column, &"DimLabel", line_text.left(1).to_upper() + line_text.substr(1))
	if embers_to_next == 0:
		UiText.plain(column, &"AccentLabel", tr("SUMMARY_READY"))
	elif embers_to_next > 0:
		UiText.plain(column, &"DimLabel", tr("SUMMARY_NEXT").format({"n": embers_to_next}))
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, 10.0)
	column.add_child(gap)
	_continue = Button.new()
	_continue.name = "Continue"
	_continue.text = "SUMMARY_CONTINUE"
	_continue.theme_type_variation = &"PrimaryButton"
	_continue.custom_minimum_size = Vector2(0.0, 88.0)
	_continue.pressed.connect(_on_continue)
	column.add_child(_continue)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept"], ["HINT_SELECT"])
	column.add_child(hints)
	UiOverlay.focus(_continue)
	Juice.fade_in(self, 0.3)
	_count_up()
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.3, 0.9)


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


func continue_button() -> Button:
	return _continue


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


func _on_continue() -> void:
	Audio.play_ui(&"ui_confirm")
	continued.emit()
