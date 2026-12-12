class_name SummaryPanel
extends Control
## What happened this night: time, kills, embers, records. One button leads to the tree.

signal continued

var result: NightResult
var records: PackedStringArray = PackedStringArray()
var night_number: int = 1
var best_seconds: float = 0.0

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
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(820.0, 0.0)
	center.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_panel.add_child(column)
	var caption: Label = _text(column, &"SectionLabel", "")
	caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	caption.text = tr("NIGHT_NUMBER").format({"n": night_number})
	caption.uppercase = true
	var title_key: String = "SUMMARY_SURVIVED" if result.survived else "SUMMARY_LOST"
	var title: Label = _text(column, &"HeaderLabel", title_key)
	title.modulate = Palette.ACCENT_BRIGHT if result.survived else Palette.NIGHT
	_text(column, &"DimLabel", "SUMMARY_SURVIVED_TEXT" if result.survived else "SUMMARY_LOST_TEXT")
	column.add_child(HSeparator.new())
	var minutes: String = "%d:%02d" % [int(result.seconds) / 60, int(result.seconds) % 60]
	_row(column, "SUMMARY_TIME", minutes, records.has("seconds"))
	_row(column, "SUMMARY_KILLS", str(result.kills), records.has("kills"))
	_row(column, "SUMMARY_PEAK", str(result.peak_enemies), false)
	_embers = _row(column, "SUMMARY_EMBERS", "0", records.has("embers"))
	_embers.modulate = Palette.ACCENT_BRIGHT
	if result.survived:
		_text(column, &"SectionLabel", "SUMMARY_BONUS")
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
