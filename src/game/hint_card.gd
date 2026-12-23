class_name HintCard
extends Control
## One line of advice beside the thing it talks about, tied to it by a thread of light. The
## card looks for the spot that covers least: never the lantern, the thing itself or the HUD,
## and as few posts and nightmares as it can. It stays where it is until that gets much worse.

const WIDTH: float = 330.0
## On a phone the card and its words are this much larger.
const PHONE_GROWTH: float = 1.3
## Space between the card and what it points at, and to the border of the screen.
const MARGINS: float = 40.0
const GAP: float = 46.0
const BORDER: float = 24.0
const LANTERN: float = 74.0
const LOOK_EVERY: float = 0.4
## How much better another spot must be before the card moves there.
const STAY: float = 8.0
## Directions tried around the target, at two distances.
const WAYS: int = 12
const FAR: float = 130.0
## Nightmares looked at per try at most: a sample is enough to find the empty side.
const SAMPLE: int = 160
const FADED: float = 0.86
## Up to this radius the target gets a whole ring, a larger one only an arc this wide to each side.
const WHOLE_RING: float = 60.0
const NEAR_SIDE: float = 0.5
## The thread never leaves the picture: what lies further out gets an arrow so far inside its edge.
const EDGE: float = 34.0
const ARROW: float = 20.0

## Where the card may stand, the whole control while this is empty.
var field: Rect2 = Rect2()

var _card: PanelContainer
var _label: Label
var _text: String = ""
var _target: Vector2 = Vector2.ZERO
var _room: float = 0.0
## The way to a thing that lies outside the picture, zero for one that is seen.
var _beyond: Vector2 = Vector2.ZERO
var _offset: Vector2 = Vector2.ZERO
var _look_wait: float = 0.0
var _shown: float = 0.0
var _covers: float = 0.0
var _fresh: bool = false
var _width: float = WIDTH
var _bodies: PackedVector2Array = PackedVector2Array()
var _posts: PackedVector2Array = PackedVector2Array()
var _walls: Array[Rect2] = []
var _lantern: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = PanelContainer.new()
	_card.theme_type_variation = &"CoachPanel"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_width = WIDTH * (PHONE_GROWTH if Mobile.is_phone() else 1.0)
	_card.custom_minimum_size.x = _width
	add_child(_card)
	_label = Label.new()
	_label.theme_type_variation = &"CoachLabel"
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiText.grow_on_phone(_label, &"CoachLabel", PHONE_GROWTH)
	_card.add_child(_label)
	modulate.a = 0.0


## Shows translated text, or hides the card with "".
func say(text: String) -> void:
	if text == _text:
		return
	_text = text
	if text.is_empty():
		return
	# The height of a wrapped label follows from its width, so that is set first.
	_label.size.x = _width - MARGINS
	_label.text = text
	_fresh = true
	_look_wait = 0.0


func text() -> String:
	return _text


func area() -> Rect2:
	return Rect2(_card.global_position, _card.size)


func target() -> Vector2:
	return _target


## Only lets the card fade, for the moments when the night stands still.
func fade(delta: float) -> void:
	_shown = move_toward(_shown, 0.0 if _text.is_empty() else 1.0, delta * 5.0)
	modulate.a = _shown
	# Over a crowd only the card lets the night through, never the words on it.
	_card.self_modulate.a = FADED if _covers >= 3.0 else 1.0
	queue_redraw()


## Keeps the card beside a world position. room: how big the thing is, in world units.
## walls: what the card must not cover.
func follow(
	delta: float, sim: NightSim, view: NightView, at: Vector2, room: float, walls: Array[Rect2]
) -> void:
	_shown = move_toward(_shown, 0.0 if _text.is_empty() else 1.0, delta * 5.0)
	modulate.a = _shown
	# Over a crowd only the card lets the night through, never the words on it.
	_card.self_modulate.a = FADED if _covers >= 3.0 else 1.0
	if _shown <= 0.0:
		return
	_card.reset_size()
	var thing: Vector2 = view.to_screen(at)
	var goal: Vector2 = in_picture(thing)
	_beyond = (
		(thing - goal).normalized() if thing.distance_to(goal) > room * view.zoom else Vector2.ZERO
	)
	_target = goal if _fresh else _target.lerp(goal, minf(delta * 8.0, 1.0))
	_room = ARROW if _beyond != Vector2.ZERO else room * view.zoom
	_lantern = view.to_screen(Vector2.ZERO)
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = LOOK_EVERY
		_walls = walls
		_gather(sim, view)
		_choose()
	var spot: Vector2 = _inside(_target + _offset)
	if _fresh:
		_card.position = spot
		Juice.punch(_card, 0.06, 0.3)
	else:
		_card.position = _card.position.lerp(spot, minf(delta * 7.0, 1.0))
	_fresh = false
	queue_redraw()


func _gather(sim: NightSim, view: NightView) -> void:
	_bodies.clear()
	_posts.clear()
	var stride: int = maxi(sim.e_count / SAMPLE, 1)
	for index: int in range(0, sim.e_count, stride):
		_bodies.append(view.to_screen(Vector2(sim.e_x[index], sim.e_y[index])))
	for index: int in sim.towers.count:
		_posts.append(view.to_screen(sim.towers.position(index)))


func _choose() -> void:
	var best: float = INF
	var offset: Vector2 = _offset
	for step: int in WAYS * 2:
		var way: Vector2 = Vector2.RIGHT.rotated(float(step % WAYS) * TAU / float(WAYS))
		var away: float = _room + GAP + (FAR if step >= WAYS else 0.0)
		var tried: Vector2 = _beside(way, away)
		var cost: float = cost_of(Rect2(_inside(_target + tried), _card.size))
		cost += 3.0 if step >= WAYS else 0.0
		if cost < best:
			best = cost
			offset = tried
	var now: float = cost_of(Rect2(_inside(_target + _offset), _card.size))
	if _fresh or now > best + STAY:
		_offset = offset
		now = best
	_covers = now


## Corner of a card that stands off its target in a direction, so that its near edge keeps
## the distance.
func _beside(way: Vector2, away: float) -> Vector2:
	var half: Vector2 = _card.size * 0.5
	return way * away + Vector2(way.x * half.x, way.y * half.y) - half


## The place itself, or the point of the picture that is closest to it.
func in_picture(place: Vector2) -> Vector2:
	var window: Rect2 = _window().grow(-EDGE)
	return place.clamp(window.position, window.end.max(window.position))


func _window() -> Rect2:
	return field if field.has_area() else Rect2(Vector2.ZERO, size)


func _inside(spot: Vector2) -> Vector2:
	var window: Rect2 = _window()
	var least: Vector2 = window.position + Vector2(BORDER, BORDER)
	var most: Vector2 = window.end - _card.size - Vector2(BORDER, BORDER)
	return spot.clamp(least, most.max(least))


## How bad it would be to cover this part of the screen.
func cost_of(place: Rect2) -> float:
	var cost: float = 0.0
	for wall: Rect2 in _walls:
		if place.intersects(wall.grow(8.0)):
			cost += 200.0
	if _touches(place, _lantern, LANTERN):
		cost += 400.0
	if _touches(place, _target, _room + 12.0):
		cost += 300.0
	for post: Vector2 in _posts:
		if place.grow(22.0).has_point(post):
			cost += 12.0
	for body: Vector2 in _bodies:
		if place.has_point(body):
			cost += 1.0
	return cost


static func _touches(place: Rect2, at: Vector2, reach: float) -> bool:
	return at.clamp(place.position, place.end).distance_to(at) < reach


## The thread ends in a small ring at the thing.
func _draw() -> void:
	if _shown <= 0.0:
		return
	var from: Vector2 = _target.clamp(_card.position, _card.position + _card.size)
	var way: Vector2 = _target - from
	if way.length() < 6.0:
		return
	var ring: float = maxf(_room, 11.0)
	var to: Vector2 = _target - way.normalized() * minf(ring, way.length())
	draw_line(from, to, Color(Palette.BACKGROUND_DEEP, 0.8), 8.0, true)
	draw_line(from, to, Palette.ACCENT, 3.0, true)
	if _beyond != Vector2.ZERO:
		_draw_arrow()
		return
	# A whole ring would lie across a boss and its own rings: there only the near side is drawn.
	var half: float = PI if ring < WHOLE_RING else NEAR_SIDE
	var middle: float = (-way).angle()
	var shade: Color = Color(Palette.BACKGROUND_DEEP, 0.7)
	draw_arc(_target, ring, middle - half, middle + half, 40, shade, 7.0, true)
	draw_arc(_target, ring, middle - half, middle + half, 40, Palette.ACCENT, 2.5, true)


## It is over there, outside of what is seen.
func _draw_arrow() -> void:
	var side: Vector2 = _beyond.orthogonal() * ARROW * 0.62
	var head: PackedVector2Array = [
		_target + _beyond * ARROW, _target + side - _beyond * 4.0, _target - side - _beyond * 4.0
	]
	var rim: PackedVector2Array = head.duplicate()
	rim.append(head[0])
	draw_colored_polygon(head, Palette.ACCENT)
	draw_polyline(rim, Color(Palette.BACKGROUND_DEEP, 0.8), 4.0, true)
