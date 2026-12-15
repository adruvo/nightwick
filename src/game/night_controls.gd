class_name NightControls
extends RefCounted
## What the hands of the player do right now, from mouse, keys, pad and the buttons of the
## HUD together. Game turns it into orders for the sim.

const CURSOR_SPEED: float = 430.0

## Where the player points, in world units.
var cursor: Vector2 = Vector2(0.0, -90.0)
## The pointer is moved with keys or a stick and has to be drawn.
var pad_cursor: bool = false
## Index of the post being carried, -1 for none, and where the button went down.
var held: int = -1
var press_at: Vector2 = Vector2.ZERO
var flare_key: bool = false
var flare_button: bool = false
var flare_mouse: bool = false
var pulse_asked: bool = false
## A march is being aimed: with the key held, or after a press of its button.
var march_key: bool = false
var march_button: bool = false
var march_asked: bool = false


## Everything is let go, the pointer stays where it is.
func reset() -> void:
	held = -1
	flare_key = false
	flare_button = false
	flare_mouse = false
	pulse_asked = false
	march_asked = false
	stop_aiming()


func stop_aiming() -> void:
	march_key = false
	march_button = false


func is_aiming() -> bool:
	return march_key or march_button


## The pointer follows a mouse or a finger.
func point(at: Vector2) -> void:
	pad_cursor = false
	cursor = at


## Moves the pointer with the stick or the keys, not further than reach from the lantern.
func steer(move: Vector2, delta: float, reach: float) -> void:
	if move == Vector2.ZERO:
		return
	pad_cursor = true
	cursor = (cursor + move * CURSOR_SPEED * delta).limit_length(reach)


## Writes the orders for one step. A press counts once.
func fill(input: NightInput) -> void:
	input.cursor = cursor
	input.cursor_active = true
	input.flare = flare_key or flare_button or flare_mouse
	input.pulse = pulse_asked
	input.march = march_asked
	pulse_asked = false
	march_asked = false


## Shows on the field what a click would do now: where the posts would march, or where the post
## in the hand would stand. type is the kind that is picked, below 0 when a bot plays.
func show_ghost(view: NightView, sim: NightSim, type: int) -> void:
	var towers: NightTowers = sim.towers
	view.held_tower = held
	view.hover_tower = -1
	view.ghost_type = -1
	view.glare = 0.0
	view.march_spots.clear()
	if type < 0:
		return
	if is_aiming():
		view.march_spots = towers.plan_march(sim, cursor.angle()).duplicate()
		view.march_ok = towers.can_march(sim)
		return
	if held >= 0:
		view.ghost_type = towers.type[held]
		view.ghost_ok = towers.can_place(sim, towers.type[held], cursor, held)
		view.ghost_range = towers.reach(sim, held)
	elif towers.at(cursor) >= 0:
		view.hover_tower = towers.at(cursor)
	elif towers.slots_free(sim) > 0 and cursor.length() < sim.light * 1.5:
		view.ghost_type = type
		view.ghost_ok = towers.can_place(sim, type, cursor)
		view.ghost_range = NightTowers.reach_of(sim, type)
	view.ghost_at = cursor
	if view.ghost_type >= 0:
		view.glare = towers.nearest(sim)
