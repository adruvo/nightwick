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
var best_seconds: float = 0.0
## Nights still to survive before the last night of the place, -1 when it is behind.
var nights_to_dawn: int = -1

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
	var caption: Label = _text(column, &"SectionLabel", "")
	caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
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
	var title: Label = _text(column, &"HeaderLabel", title_key)
	title.modulate = Palette.ACCENT_BRIGHT if result.survived else Palette.NIGHT
	if result.survived and nights_to_dawn == 0:
		_text(column, &"AccentLabel", "SUMMARY_DAWN_NEAR")
	elif result.survived and nights_to_dawn > 0:
		_plain(column, &"DimLabel", tr("SUMMARY_DAWN_IN").format({"n": nights_to_dawn}))
	elif result.survived:
		_text(column, &"DimLabel", "SUMMARY_SURVIVED_TEXT")
	elif result.endless:
		_plain(column, &"DimLabel", tr("SUMMARY_DEEP_TEXT").format({"n": result.depth}))
	elif result.final_night:
		_text(column, &"DimLabel", "SUMMARY_LOST_LAST")
	else:
		var held: int = floori(result.held * 100.0)
		_plain(column, &"DimLabel", tr("SUMMARY_LOST_TEXT").format({"held": held}))
	var line: Control = Control.new()
	line.custom_minimum_size = Vector2(0.0, 34.0)
	line.draw.connect(_draw_night.bind(line))
	line.visible = not result.endless
	column.add_child(line)
	column.add_child(HSeparator.new())
	if result.endless:
		_list_runs(column)
	var minutes: String = "%d:%02d" % [int(result.seconds) / 60, int(result.seconds) % 60]
	_row(column, "SUMMARY_TIME", minutes, records.has("seconds"))
	_row(column, "SUMMARY_KILLS", str(result.kills), records.has("kills"))
	if result.survived:
		_row(column, "SUMMARY_PEAK", str(result.peak_enemies), false)
	_embers = _row(column, "SUMMARY_EMBERS", "0", records.has("embers"))
	_embers.modulate = Palette.ACCENT_BRIGHT
	if result.survived:
		_text(column, &"SectionLabel", "SUMMARY_BONUS")
	if not result.modifier.is_empty():
		var twist: String = tr(NightModifiers.name_key(result.modifier))
		var more: int = roundi(NightModifiers.reward(result.modifier) * 100.0)
		_plain(column, &"DimLabel", tr("SUMMARY_TWIST").format({"name": twist, "n": more}))
	if result.hold_embers > 0:
		_plain(column, &"DimLabel", tr("SUMMARY_HOLD").format({"n": result.hold_embers}))
	if embers_to_next == 0:
		_plain(column, &"AccentLabel", tr("SUMMARY_READY"))
	elif embers_to_next > 0:
		_plain(column, &"DimLabel", tr("SUMMARY_NEXT").format({"n": embers_to_next}))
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


## The local best list. The row of this night is lit.
func _list_runs(column: VBoxContainer) -> void:
	_text(column, &"SectionLabel", "SUMMARY_DEEP_LIST")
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


## The night as a wick from moon to sun, burnt as far as the flame was held.
func _draw_night(line: Control) -> void:
	var middle: float = line.size.y * 0.5
	var from: Vector2 = Vector2(34.0, middle)
	var to: Vector2 = Vector2(line.size.x - 40.0, middle)
	var now: Vector2 = from.lerp(to, clampf(result.held, 0.0, 1.0))
	var pen: Pen = Pen.new(line)
	pen.draw_line(from, to, Palette.OUTLINE, 8.0, true)
	pen.draw_line(from, now, Palette.NIGHT.lerp(Palette.ACCENT, result.held), 8.0, true)
	pen.draw_circle(now, 10.0, Palette.ACCENT_BRIGHT, true, -1.0, true)
	pen.draw_circle(Vector2(14.0, middle), 12.0, Palette.NIGHT, true, -1.0, true)
	pen.draw_circle(Vector2(19.0, middle - 4.0), 10.0, Palette.SURFACE, true, -1.0, true)
	var sun: Color = Palette.ACCENT if result.survived else Palette.OUTLINE_BRIGHT
	NightPainter.icon(pen, "dawn", Vector2(line.size.x - 16.0, middle - 3.0), 32.0, sun)
	pen.flush()


## A label with text that is already translated.
func _plain(parent: Control, variation: StringName, text: String) -> Label:
	var label: Label = _text(parent, variation, text)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


func _text(parent: Control, variation: StringName, key: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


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
