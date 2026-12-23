class_name NightGuests
extends Control
## Who comes in the nights of a place, on the card of the road: a portrait of its boss and of every
## kind that is new there, with one thing worth knowing about each. What the player has not met yet
## is only a shape. Fills the room it gets, rows without room are left out.

const PORTRAIT: float = 92.0
const PHONE_PORTRAIT: float = 108.0
const NOTE_KEYS: PackedStringArray = [
	"NOTE_MITE",
	"NOTE_SKITTER",
	"NOTE_BROOD",
	"NOTE_HULK",
	"NOTE_GLOOM",
	"NOTE_MOTH",
	"NOTE_SHADE",
	"NOTE_SNUFFER",
	"NOTE_GLEANER",
	"NOTE_STAG",
	"NOTE_SHELL",
	"NOTE_WHISPER",
	"NOTE_WEAVER",
	"NOTE_NIGHT",
	"NOTE_WISP",
	"NOTE_HOWLER",
	"NOTE_STONE",
	"NOTE_SHIP",
]

var _rows: VBoxContainer


func _init() -> void:
	name = "Guests"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override("separation", 12)
	_rows.sort_children.connect(_leave_out)
	add_child(_rows)
	resized.connect(_fit)


## The kinds that come to a place for the first time on the road, the last to come first.
static func newcomers(place: int) -> PackedInt32Array:
	var before: int = Places.LAST_DEPTH[place - 1] if place > 0 else -1
	var kinds: PackedInt32Array = PackedInt32Array()
	for depth: int in range(Places.LAST_DEPTH[place], before, -1):
		for kind: int in EnemyTypes.COMMON:
			if EnemyTypes.MIN_DEPTH[kind] == depth:
				kinds.append(kind)
	return kinds


## The boss that waits in a place now: another one on the way back.
static func boss_of(progress: Progress, place: int) -> int:
	return WayBack.BOSS[place] if progress.is_finished() else Places.BOSS[place]


static func is_met(progress: Progress, kind: int) -> bool:
	return progress.seen_types & (1 << kind) != 0


func show_place(progress: Progress, place: int) -> void:
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	var boss: int = boss_of(progress, place)
	if boss != EnemyTypes.NONE:
		UiText.key(_rows, &"SectionLabel", "GUESTS_BOSS")
		_add_row(boss, is_met(progress, boss))
	UiText.key(_rows, &"SectionLabel", "GUESTS_NEW")
	for kind: int in newcomers(place):
		_add_row(kind, is_met(progress, kind))
	if newcomers(place).is_empty():
		UiText.key(_rows, &"DimLabel", "GUESTS_ALL")
	_fit()


## How many portraits have room now.
func shown() -> int:
	var count: int = 0
	for row: Node in _rows.get_children():
		if row is HBoxContainer and (row as HBoxContainer).modulate.a > 0.0:
			count += 1
	return count


func _add_row(kind: int, met: bool) -> void:
	_rows.add_child(row(kind, met))


## A portrait with the name and the one thing worth knowing.
static func row(kind: int, met: bool) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 16)
	var picture: Control = Control.new()
	var side: float = PHONE_PORTRAIT if Mobile.is_phone() else PORTRAIT
	picture.custom_minimum_size = Vector2(side, side)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(_draw_portrait.bind(picture, kind, met))
	line.add_child(picture)
	var words: VBoxContainer = VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	line.add_child(words)
	UiText.key(words, &"CoachLabel", EnemyTypes.NAME_KEYS[kind] if met else "GUESTS_UNKNOWN")
	UiText.key(words, &"DimLabel", NOTE_KEYS[kind] if met else "GUESTS_UNKNOWN_NOTE")
	return line


func _fit() -> void:
	_rows.size = Vector2(size.x, 0.0)


## A row that would run into the buttons is not shown, and a caption without a row neither.
func _leave_out() -> void:
	var last: Control = null
	for child: Node in _rows.get_children():
		var row: Control = child as Control
		var fits: bool = row.position.y + row.size.y <= size.y
		row.modulate.a = 1.0 if fits else 0.0
		if not fits and last is Label:
			last.modulate.a = 0.0
		last = row


static func _draw_portrait(target: Control, kind: int, met: bool) -> void:
	var pen: Pen = Pen.new(target)
	portrait(pen, target.size * 0.5, target.size.x, kind, met)
	pen.flush()


## A nightmare in an iron round. One that nobody has met is black with a cold light behind it.
static func portrait(pen: Pen, at: Vector2, side: float, kind: int, met: bool) -> void:
	var radius: float = side * 0.5 - 2.0
	var boss: bool = EnemyTypes.IS_BOSS[kind] == 1
	var rim: Color = Palette.ACCENT if boss and met else Palette.OUTLINE_BRIGHT
	pen.draw_circle(at, radius, Color("0b070b"), true, -1.0, true)
	var back: Color = Color("1b1a33") if met else Color("4a5f96")
	pen.draw_circle(at, radius - 3.0, back, true, -1.0, true)
	var behind: Color = Color(1.0, 0.55, 0.22, 0.5) if met else Color(0.55, 0.72, 1.0, 1.0)
	NightPainter.glow(pen, at + Vector2(0.0, radius * 0.2), radius * 0.95, behind)
	pen.draw_arc(at, radius - 1.5, 0.0, TAU, 40, rim, 3.0, true)
	var tint: Color = Color.WHITE if met else Color(0.05, 0.05, 0.11)
	PictureSheet.draw_nightmare(pen, kind, at, radius * 1.72, tint)
