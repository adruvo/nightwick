class_name NightHorde
extends RefCounted
## How the nightmares of a night walk and what they notice. Works on the enemy arrays of
## NightSim.

## A nightmare looks where it stands once in so many ticks, see _look_around.
const LOOK_EVERY: int = 4
## Value of e_wet of a snuffer that has put out its post and goes for the flame now.
const SPENT: int = 2
## Value of e_wet of a whisperer that waits in the dark, and of one that runs in.
const WAITS: int = 1
const RUNS: int = 2
## Value of e_hit while no post can see a shade, so the picture knows it too.
const UNSEEN: float = -1.0
## Seconds a nightmare stays slow after the flare with the node Heavy Light.
const HOLD_SECONDS: float = 0.35
## Strength of the burning cone of the flame oath without posts in it, what posts add
## (with the square of their number: they must stand together), the most of it, and how close
## to the aim they must stand, in radians.
const BOSS_CATCHES: float = 5.0
const BEAM_ALONE: float = 0.1
const BEAM_FED: float = 0.18
const BEAM_MOST: float = 1.3
## Seconds a post feeds the cone fully after it walked, and what it gives later.
const BEAM_FRESH: float = 22.0
const BEAM_STALE: float = 0.6
const BEAM_HEART: float = 0.65
## Per kind: 0 only walks to the flame, 1 has a will of its own, 2 is moved by its boss class.
const WILL: PackedByteArray = [0, 0, 0, 0, 1, 2, 0, 1, 0, 2, 0, 1, 2, 2, 1, 0, 2, 2]
## A lamp may shine this much further than the distance of a nightmare says, for rounding.
const LAMP_SLACK: float = 2.0

## What each kind has bitten off the flame tonight. Only the summary reads it.
var bitten: PackedFloat32Array = PackedFloat32Array()

## Glooms that were seen at the edge per direction since the wedges were last built.
var _settled: PackedInt32Array = PackedInt32Array()
## Whisperers that were seen waiting, and whether they run in during this round of looks.
var _whispers: int = 0
var _rush: bool = false


func _init() -> void:
	bitten.resize(EnemyTypes.COUNT)
	_settled.resize(NightSim.SECTORS)


## The hottest loop of the game. Every nightmare walks every tick; what it sees, whether it
## is lit, wet, settled or scorched is asked once in LOOK_EVERY ticks, a part of the horde at
## a time. Local names share the packed arrays of the sim and are much faster to read.
func walk(sim: NightSim) -> void:
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var types: PackedInt32Array = sim.e_type
	var speeds: PackedFloat32Array = sim.e_speed
	var dists: PackedFloat32Array = sim.e_dist
	var slows: PackedFloat32Array = sim.e_slow
	var stuns: PackedFloat32Array = sim.e_stun
	var hits: PackedFloat32Array = sim.e_hit
	var wets: PackedByteArray = sim.e_wet
	var tick: float = sim.dt
	var push: float = sim.params.pulse_push * 2.0 / (NightSim.PULSE_STUN * NightSim.PULSE_STUN)
	var hit_fade: float = tick * 6.0
	var has_water: bool = not sim.terrain.pools.is_empty()
	var stone_near: float = sim.terrain.stones_from()
	var stone_far: float = sim.terrain.stones_to()
	# Further out than this nothing waits for a step but the step itself.
	var open_from: float = maxf(stone_far, NightSim.LANTERN_CORE)
	var look: int = sim.ticks % LOOK_EVERY
	_look_around(sim, look)
	for index: int in sim.e_count:
		if hits[index] > 0.0:
			hits[index] -= hit_fade
		var type: int = types[index]
		var will: int = WILL[type]
		if will == 2:
			continue
		var distance: float = dists[index]
		var stun: float = stuns[index]
		if stun > 0.0:
			stuns[index] = stun - tick
			if distance > 0.001:
				var grown: float = 1.0 + push * stun * tick / distance
				xs[index] *= grown
				ys[index] *= grown
				dists[index] = distance * grown
			continue
		var advance: float = speeds[index] * tick
		var slow: float = slows[index]
		if slow != 0.0:
			if slow > 0.0:
				slows[index] = slow - tick
				advance *= TowerTypes.BELL_SLOW
			else:
				# Below zero: maddened by a howl, see howl().
				slows[index] = minf(slow + tick, 0.0)
				advance *= EnemyTypes.HOWL_HASTE
		if will == 1:
			var mood: int = wets[index]
			if type == EnemyTypes.GLOOM:
				if mood == 1:
					continue
			elif type == EnemyTypes.SNUFFER:
				if distance > advance:
					_hunt(sim, index, advance)
					if dists[index] < NightSim.LANTERN_CORE:
						_bite(sim, index)
					continue
			elif type == EnemyTypes.WHISPER:
				if mood == WAITS:
					continue
				if mood == RUNS:
					advance *= EnemyTypes.WHISPER_RUSH
			elif mood == 1:
				# A wisp in the flare.
				advance *= EnemyTypes.WISP_RUSH
		elif has_water and wets[index] == 1 and type != EnemyTypes.SKITTER:
			advance *= Terrain.WATER_SLOW
		if distance <= advance:
			continue
		var left: float = 1.0 - advance / distance
		xs[index] *= left
		ys[index] *= left
		distance -= advance
		dists[index] = distance
		if distance >= open_from:
			continue
		if distance < NightSim.LANTERN_CORE:
			_bite(sim, index)
		elif distance < stone_far and distance > stone_near and type != EnemyTypes.GLOOM:
			var free: Vector2 = sim.terrain.around_stones(
				Vector2(xs[index], ys[index]), EnemyTypes.RADIUS[type], advance
			)
			xs[index] = free.x
			ys[index] = free.y
			dists[index] = free.length()


## Every LOOK_EVERY-th nightmare, another one each tick, finds out where it stands: in the
## light, in water, at the edge it wants to eat, in the burning cone.
func _look_around(sim: NightSim, look: int) -> void:
	if look == 0:
		_darken(sim)
		_rush = _whispers >= EnemyTypes.WHISPER_GROUP
		sim.ev_rush = _rush
		_whispers = 0
	var types: PackedInt32Array = sim.e_type
	var edge: PackedFloat32Array = sim.shape
	var lit_reach: float = sim.light * sim.shape_max + 40.0
	var lit_always: float = sim.light * sim.shape_min
	var span: float = sim.dt * float(LOOK_EVERY)
	var burn: float = (
		sim.params.flare_power * NightSim.FLARE_BURN * sim.params.gloom_burn_mult * span
	)
	var scorch: float = 0.0
	if sim.flaring and sim.params.cone_burn > 0.0:
		_feed_beam(sim)
		scorch = sim.params.cone_burn * sim.beam_feed * sim.params.damage_mult * span
		_scorch_boss(sim, scorch / float(LOOK_EVERY))
	var hold: bool = sim.flaring and sim.params.flare_hold
	var aim_x: float = cos(sim.aim_angle)
	var aim_y: float = sin(sim.aim_angle)
	var has_water: bool = not sim.terrain.pools.is_empty()
	var per_radian: float = float(NightSim.SECTORS) / TAU
	var xs: PackedFloat32Array = sim.e_x
	var ys: PackedFloat32Array = sim.e_y
	var dists: PackedFloat32Array = sim.e_dist
	var lits: PackedByteArray = sim.e_lit
	var wets: PackedByteArray = sim.e_wet
	var light: float = sim.light
	var lamp_reach: float = _lamp_reach(sim.terrain)
	var burns: bool = scorch > 0.0 or hold
	for index: int in range(look, sim.e_count, LOOK_EVERY):
		var type: int = types[index]
		var will: int = WILL[type]
		if will == 2:
			continue
		var distance: float = dists[index]
		var x: float = xs[index]
		var y: float = ys[index]
		var lit: int = 0
		if distance <= lit_always:
			lit = 1
		elif distance <= lit_reach:
			var at: float = atan2(y, x) * per_radian + float(NightSim.SECTORS)
			var first: int = int(at)
			var here: float = edge[first % NightSim.SECTORS]
			here += (edge[(first + 1) % NightSim.SECTORS] - here) * (at - float(first))
			if distance <= light * here + EnemyTypes.RADIUS[type] * 0.5:
				lit = 1
		if lit == 0 and distance <= lamp_reach and sim.terrain.lamp_lit(x, y):
			lit = 1
		if type == EnemyTypes.SHADE:
			lit = _unveil(sim, index, lit, x, y, distance)
		lits[index] = lit
		if will == 1:
			if type == EnemyTypes.GLOOM:
				_settle(sim, index, x, y, distance, burn)
			elif type == EnemyTypes.WHISPER:
				_whisper(sim, index, x, y, distance)
			elif type == EnemyTypes.WISP:
				_lure(sim, index, lit, x, y, distance, span)
		elif has_water:
			wets[index] = 1 if sim.terrain.is_water(x, y) else 0
		if burns and lit == 1 and distance > 0.001:
			# The cone that water throws back shines, but it does not burn.
			var along: float = (x * aim_x + y * aim_y) / distance
			var strength: float = along * along * along
			if strength > 0.1:
				if hold:
					sim.e_slow[index] = maxf(sim.e_slow[index], HOLD_SECONDS)
				if scorch > 0.0:
					sim.e_hp[index] -= scorch * strength
					if sim.e_hp[index] <= 0.0:
						sim.any_fell = true
					sim.e_hit[index] = maxf(sim.e_hit[index], 0.3)


## Nobody further from the lantern than this can stand in the light of a lamp.
static func _lamp_reach(terrain: Terrain) -> float:
	var far: float = -1.0
	for index: int in terrain.lamps:
		var lamp: Vector3 = terrain.lamp_at[index]
		far = maxf(far, sqrt(lamp.x * lamp.x + lamp.y * lamp.y) + lamp.z + LAMP_SLACK)
	return far


## The burning cone does not spare a boss that lies bare: its body catches all of it.
func _scorch_boss(sim: NightSim, heat: float) -> void:
	if sim.boss == null or sim.boss.mood != NightBoss.Mood.BARE:
		return
	var along: float = cos(sim.boss.angle - sim.aim_angle)
	if along > 0.0:
		sim.boss.hurt(heat * BOSS_CATCHES * along * along * along)


## A whisperer stops just outside of the light and waits for others. The light itself wakes it
## as well: when it is suddenly lit it runs at once.
func _whisper(sim: NightSim, index: int, x: float, y: float, distance: float) -> void:
	if sim.e_wet[index] == RUNS:
		return
	var edge: float = sim.light * sim.base_at(atan2(y, x)) * EnemyTypes.WHISPER_AT
	if distance > edge:
		sim.e_wet[index] = 0
		return
	if _rush or distance < edge * 0.8:
		sim.e_wet[index] = RUNS
		return
	sim.e_wet[index] = WAITS
	_whispers += 1


## A wisp in the cone of the flare rushes in and drinks the oil that feeds it.
func _lure(
	sim: NightSim, index: int, lit: int, x: float, y: float, distance: float, span: float
) -> void:
	var drawn: bool = false
	if sim.flaring and lit == 1 and distance > 0.001:
		drawn = sim.cone(cos(atan2(y, x) - sim.aim_angle)) > EnemyTypes.WISP_CONE
	sim.e_wet[index] = 1 if drawn else 0
	if drawn:
		sim.oil = maxf(sim.oil - EnemyTypes.WISP_DRINK * span, 0.0)


## A howler fell: whatever stands near shakes off its stun and runs mad for a while.
func howl(sim: NightSim, x: float, y: float) -> int:
	var maddened: int = 0
	var reach: float = EnemyTypes.HOWL_REACH * EnemyTypes.HOWL_REACH
	for index: int in sim.e_count:
		if EnemyTypes.IS_BOSS[sim.e_type[index]] == 1 or sim.e_slow[index] > 0.0:
			continue
		var dx: float = sim.e_x[index] - x
		var dy: float = sim.e_y[index] - y
		if dx * dx + dy * dy <= reach:
			sim.e_stun[index] = 0.0
			sim.e_slow[index] = -EnemyTypes.HOWL_SECONDS
			maddened += 1
	return maddened


## A burst down the cone, when a long flare is let go or a rested one begins.
func burst(sim: NightSim, aim: float, hit: float, stun: float) -> void:
	var way: Vector2 = Vector2.RIGHT.rotated(aim)
	var reach: float = sim.light * (1.0 + sim.params.flare_power * NightSim.FLARE_REACH)
	for index: int in sim.e_count:
		var distance: float = maxf(sim.e_dist[index], 0.001)
		if distance > reach or EnemyTypes.IS_BOSS[sim.e_type[index]] == 1:
			continue
		var along: float = (sim.e_x[index] * way.x + sim.e_y[index] * way.y) / distance
		if along < NightSim.FLASHOVER_CONE:
			continue
		sim.e_stun[index] = maxf(sim.e_stun[index], stun)
		sim.damage(index, hit * sim.params.damage_mult)


## Posts that stand in the cone feed it, the more the shorter ago they walked. Alone the beam
## only singes.
func _feed_beam(sim: NightSim) -> void:
	var inside: float = 0.0
	for index: int in sim.towers.count:
		var off: float = angle_difference(sim.aim_angle, sim.towers.position(index).angle())
		if absf(off) < BEAM_HEART:
			# On a night of rooted posts none can walk, so none is blamed for standing.
			var fresh: bool = sim.params.rooted or sim.towers.stood[index] < BEAM_FRESH
			inside += 1.0 if fresh else BEAM_STALE
	sim.beam_feed = minf(BEAM_ALONE + BEAM_FED * inside * inside, BEAM_MOST)


func _bite(sim: NightSim, index: int) -> void:
	if sim.e_hp[index] <= 0.0:
		return
	var bite: float = EnemyTypes.BITE[sim.e_type[index]] * float(sim.e_pack[index])
	sim.flame -= bite
	sim.ev_bite += bite
	bitten[sim.e_type[index]] += bite
	sim.e_hp[index] = NightSim.BITTEN
	sim.any_fell = true


## Removes the dead: counts kills, drops embers, splits broods.
func reap(sim: NightSim) -> void:
	if not sim.any_fell:
		return
	sim.any_fell = false
	var index: int = sim.e_count - 1
	var hps: PackedFloat32Array = sim.e_hp
	var pays: bool = not sim.ash_is_cold()
	while index >= 0:
		if hps[index] <= 0.0:
			var type: int = sim.e_type[index]
			var x: float = sim.e_x[index]
			var y: float = sim.e_y[index]
			var bag: float = sim.e_bag[index]
			var members: int = sim.e_pack[index]
			var was_killed: bool = sim.e_hp[index] > NightSim.BITTEN * 0.5
			sim.remove_enemy(index)
			if was_killed:
				sim.kills += members
				sim.kills_by_type[type] += members
				sim.terrain.add_smoke(x, y, float(members) / sim.params.density())
				sim.ev_kills.append(x)
				sim.ev_kills.append(y)
				sim.ev_kills.append(float(type))
				if pays or EnemyTypes.IS_BOSS[type] == 1:
					var worth: float = EnemyTypes.EMBERS[type] * sim.params.ember_scale()
					for member: int in members:
						sim.embers.drop(x, y, worth)
				if sim.params.cone_oil > 0.0 and sim.flaring and sim.flare_at(atan2(y, x)) > 0.3:
					sim.oil = minf(
						sim.oil + sim.params.cone_oil * float(members), sim.params.oil_max
					)
				if sim.params.kill_oil > 0.0:
					sim.oil = minf(
						sim.oil + sim.params.kill_oil * float(members), sim.params.oil_max
					)
				if type == EnemyTypes.BROOD:
					_split(sim, x, y, members)
				elif type == EnemyTypes.HOWLER:
					sim.ev_howls += 1
					howl(sim, x, y)
				elif bag > 0.0:
					sim.embers.spill(x, y, bag * EnemyTypes.GLEAN_PAYS)
		index -= 1


func _split(sim: NightSim, x: float, y: float, members: int) -> void:
	for piece: int in EnemyTypes.BROOD_SPLIT:
		var angle: float = sim.rng.range_float(0.0, TAU)
		var child: int = sim.spawn_enemy(
			EnemyTypes.MITE, x + cos(angle) * 14.0, y + sin(angle) * 14.0
		)
		if child >= 0:
			sim.e_stun[child] = 0.12
			if members > 1:
				sim.pack(child, members)


## A shade is a shadow on the ground until the flare or the flame itself falls on it.
func _unveil(sim: NightSim, index: int, lit: int, x: float, y: float, distance: float) -> int:
	if lit == 1 and distance > sim.light * EnemyTypes.SHADE_SEEN:
		var along: float = cos(atan2(y, x) - sim.aim_angle)
		lit = 1 if sim.flaring and sim.cone(along) > 0.3 else 0
	if lit == 1:
		sim.e_hit[index] = maxf(sim.e_hit[index], 0.0)
	elif sim.e_hit[index] <= 0.0:
		sim.e_hit[index] = UNSEEN
	return lit


## A snuffer runs to the closest post that still burns and puts it out. Without one it goes
## for the flame like everybody else.
func _hunt(sim: NightSim, index: int, advance: float) -> void:
	var at: Vector2 = Vector2(sim.e_x[index], sim.e_y[index])
	var goal: Vector2 = Vector2.ZERO
	if sim.e_wet[index] != SPENT:
		var prey: int = -1
		var nearest: float = INF
		for post: int in sim.towers.count:
			var away: float = at.distance_squared_to(sim.towers.position(post))
			if sim.towers.snuffed[post] <= 0.0 and away < nearest:
				nearest = away
				prey = post
		if prey >= 0:
			goal = sim.towers.position(prey)
			if nearest <= EnemyTypes.SNUFF_REACH * EnemyTypes.SNUFF_REACH:
				sim.towers.snuff(prey)
				sim.e_wet[index] = SPENT
	var way: Vector2 = (goal - at).normalized()
	sim.e_turn[index] = (-at).angle_to(way)
	at += way * advance
	sim.e_x[index] = at.x
	sim.e_y[index] = at.y
	sim.e_dist[index] = at.length()


## A gloom that reached the edge stays there and eats the light, until the flare burns it.
func _settle(sim: NightSim, index: int, x: float, y: float, distance: float, burn: float) -> void:
	var angle: float = atan2(y, x)
	if distance > sim.light * sim.base_at(angle) * NightSim.GLOOM_EDGE:
		sim.e_wet[index] = 0
		return
	sim.e_wet[index] = 1
	_settled[int(fposmod(angle, TAU) / TAU * float(NightSim.SECTORS) + 0.5) % NightSim.SECTORS] += 1
	if sim.flaring:
		var heat: float = sim.cone(cos(angle - sim.aim_angle))
		if heat > 0.05:
			sim.damage(index, burn * heat)


## Turns the settled glooms counted during the last round of looks into dark wedges.
func _darken(sim: NightSim) -> void:
	sim.wedge.fill(0.0)
	sim.glooms_at_edge = 0
	for middle: int in NightSim.SECTORS:
		var eating: int = _settled[middle]
		if eating == 0:
			continue
		_settled[middle] = 0
		sim.glooms_at_edge += eating
		for off: int in range(-5, 6):
			var share: float = minf((1.0 - absf(float(off)) / 6.0) * 1.25, 1.0)
			sim.wedge[posmod(middle + off, NightSim.SECTORS)] += (
				EnemyTypes.GLOOM_WEDGE * share * float(eating)
			)
