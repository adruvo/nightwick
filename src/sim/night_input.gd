class_name NightInput
extends RefCounted
## What the player does during one tick of a night.

## Pointer position in world units (lantern at 0,0). Embers near it fly to the lantern.
var cursor: Vector2 = Vector2.ZERO
## False when there is no pointer (gamepad idle, finger lifted).
var cursor_active: bool = false
## Held: the lantern flares and burns oil.
var flare: bool = false
## Pressed this tick: push the nightmares back.
var pulse: bool = false
## Pressed this tick: every post walks to the side the pointer shows.
var march: bool = false
