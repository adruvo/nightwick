class_name FindMarks
extends RefCounted
## Thin lines on the ground that show where the keepsakes work: the rim of the light, the feet of
## the keeper, the reach of the ember eye, the post that was touched last. They stand still.

const RIM: Color = Color(1.0, 0.82, 0.48, 0.55)
const FEET: Color = Color(1.0, 0.72, 0.4, 0.55)
const EYE: Color = Color(1.0, 0.42, 0.2, 0.62)
const HAND: Color = Color(1.0, 0.9, 0.62, 0.95)
const BREATH: Color = Color(1.0, 0.55, 0.2, 0.85)
const POINTS: int = 72


static func ground(ci: Pen, sim: NightSim, shown: PackedVector2Array) -> void:
	var params: NightParams = sim.params
	var finds: NightFinds = sim.finds
	if params.rim_haste > 0.0:
		_dashes(ci, _rim(sim), RIM)
	if params.feet_haste > 0.0:
		_dashes(ci, _circle(params.light_radius * NightFinds.FEET_TO), FEET)
	if params.close_damage > 0.0:
		_dashes(ci, _circle(NightFinds.CLOSE), EYE)
	if params.rested_flare > 0.0 and not sim.flaring:
		# Full when the next flare begins with a burst.
		var share: float = clampf(finds.rested / NightFinds.REST, 0.0, 1.0)
		NightPosts.foot_ring(ci, Vector2(0.0, 12.0), HAND if share >= 1.0 else FEET, share, 46.0)
	for index: int in mini(sim.towers.count, shown.size()):
		if params.hand_haste > 0.0 and index == finds.hand:
			NightPosts.foot_ring(ci, shown[index], HAND, 1.0, 39.0, 3.4)
		if finds.breath > 0.0 and sim.towers.active[index] == 1:
			NightPosts.foot_ring(ci, shown[index], BREATH, finds.breath / NightFinds.BREATH, 29.0)


static func _rim(sim: NightSim) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in POINTS + 1:
		var angle: float = TAU * float(step) / float(POINTS)
		var far: float = sim.light * sim.base_at(angle) * NightFinds.RIM_FROM
		points.append(Vector2.RIGHT.rotated(angle) * far)
	return points


static func _circle(reach: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in POINTS + 1:
		points.append(Vector2.RIGHT.rotated(TAU * float(step) / float(POINTS)) * reach)
	return points


## Every other piece of the line: chalk on stone, not a wall.
static func _dashes(ci: Pen, points: PackedVector2Array, color: Color) -> void:
	for step: int in range(0, points.size() - 1, 2):
		ci.draw_line(points[step], points[step + 1], color, 3.2)
