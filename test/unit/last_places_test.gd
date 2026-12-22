extends GdUnitTestSuite
## The last three places: the beam that turns after the pointer, the smoke of the dead and
## the hill on which the lantern walks.

var _idle: NightInput = NightInput.new()


func _sim(place: int) -> NightSim:
	var params: NightParams = NightParams.new()
	params.place = place
	params.horde_mult = 0.0
	params.light_radius = 230.0
	params.flame_max = 1000.0
	params.oil_max = 400.0
	params.tower_slots = 6
	params.tower_unlocked.fill(true)
	params.pulse_unlocked = true
	return NightSim.new(params)


func _point(at: Vector2) -> NightInput:
	var input: NightInput = NightInput.new()
	input.cursor = at
	input.cursor_active = true
	return input


func _run(sim: NightSim, seconds: float, input: NightInput = null) -> void:
	for tick: int in int(seconds * 60.0):
		sim.step(input if input != null else _idle)


func test_the_beam_turns_after_the_pointer_but_not_at_once() -> void:
	var sim: NightSim = _sim(Places.LIGHTHOUSE)
	_run(sim, 4.0, _point(Vector2(200.0, 0.0)))
	assert_float(angle_difference(sim.terrain.beam_angle, 0.0)).is_equal_approx(0.0, 0.02)
	assert_float(sim.base_at(0.0)).is_equal_approx(Places.BEAM_INSIDE, 0.05)
	assert_float(sim.base_at(PI)).is_equal_approx(Places.BEAM_BESIDE, 0.05)
	var back: NightInput = _point(Vector2(-200.0, 1.0))
	_run(sim, 1.0, back)
	assert_float(absf(angle_difference(0.0, sim.terrain.beam_angle))).is_equal_approx(
		Places.BEAM_TURN, 0.05
	)
	_run(sim, 3.0, back)
	assert_float(sim.base_at(PI)).is_greater(1.2)


func test_a_post_outside_of_the_beam_sleeps_until_the_beam_comes() -> void:
	var sim: NightSim = _sim(Places.LIGHTHOUSE)
	var east: NightInput = _point(Vector2(200.0, 0.0))
	_run(sim, 4.0, east)
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(220.0, 0.0))).is_equal(0)
	_run(sim, 0.5, east)
	assert_int(sim.towers.active[0]).is_equal(1)
	_run(sim, 4.0, _point(Vector2(-200.0, 1.0)))
	assert_int(sim.towers.active[0]).is_equal(0)


func test_the_dead_leave_smoke_that_eats_the_light_on_their_side() -> void:
	var sim: NightSim = _sim(Places.WOOD)
	for body: int in 60:
		var mite: int = sim.spawn_enemy(EnemyTypes.MITE, 200.0, 0.0)
		sim.damage(mite, 1000.0)
		sim.step(_idle)
	var here: int = 0
	var there: int = NightSim.SECTORS / 2
	assert_float(sim.terrain.smoke[here]).is_greater(0.5)
	assert_float(sim.terrain.smoke[there]).is_equal(0.0)
	assert_float(sim.terrain.shade[here]).is_less(0.8)
	assert_float(sim.terrain.shade[there]).is_equal(1.0)
	var thick: float = sim.terrain.smoke[here]
	var blow: NightInput = NightInput.new()
	blow.pulse = true
	sim.step(blow)
	assert_float(sim.terrain.smoke[here]).is_less(thick * 0.6)
	_run(sim, 12.0)
	assert_float(sim.terrain.smoke[here]).is_equal(0.0)


func test_smoke_never_takes_all_the_light() -> void:
	var terrain: Terrain = Terrain.new(Places.WOOD)
	for body: int in 500:
		terrain.add_smoke(0.0, 100.0, 1.0)
	terrain.turn_light(_sim(Places.WOOD))
	for share: float in terrain.shade:
		assert_float(share).is_greater(0.5)
	# Nowhere else does anything smoke.
	var open: Terrain = Terrain.new(Places.STONES)
	open.add_smoke(100.0, 0.0, 1.0)
	assert_bool(open.smoke.is_empty()).is_true()


func test_the_lantern_walks_and_leaves_posts_and_embers_behind() -> void:
	var sim: NightSim = _sim(Places.HILL)
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(0.0, 150.0))).is_equal(0)
	_run(sim, 4.0)
	assert_float(sim.towers.x[0]).is_equal_approx(-4.0 * Places.WALK, 0.5)
	assert_float(sim.towers.y[0]).is_equal_approx(150.0, 0.01)
	assert_int(sim.towers.active[0]).is_equal(1)
	_run(sim, 40.0)
	assert_int(sim.towers.active[0]).is_equal(0)
	assert_float(sim.terrain.walked).is_equal_approx(44.0 * Places.WALK, 1.0)


func test_a_post_on_the_road_slips_around_the_lantern() -> void:
	var sim: NightSim = _sim(Places.HILL)
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(150.0, 4.0))).is_equal(0)
	var closest: float = INF
	var ticks: int = ceili(234.0 / (Places.WALK * sim.dt))
	for tick: int in ticks:
		sim.step(_idle)
		closest = minf(closest, sim.towers.position(0).length())
	assert_float(closest).is_greater_equal(Places.WALK_ROOM - 1.0)
	assert_float(sim.towers.x[0]).is_less(-60.0)


func test_a_torch_lights_the_ground_for_other_posts() -> void:
	var sim: NightSim = _sim(Places.STONES)
	assert_int(sim.towers.place(sim, TowerTypes.TORCH, Vector2(0.0, 205.0))).is_equal(0)
	_run(sim, 0.2)
	assert_int(sim.terrain.lamps).is_equal(1)
	var far: Vector2 = Vector2(0.0, 270.0)
	assert_bool(sim.is_point_lit(far.x, far.y)).is_true()
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, far)).is_equal(1)
	_run(sim, 0.2)
	assert_int(sim.towers.active[1]).is_equal(1)
	sim.towers.snuff(0)
	_run(sim, 0.2)
	assert_int(sim.terrain.lamps).is_equal(0)
	assert_int(sim.towers.active[1]).is_equal(0)


func test_a_wire_burns_what_crosses_it_and_nothing_else() -> void:
	var sim: NightSim = _sim(Places.STONES)
	sim.towers.place(sim, TowerTypes.BELL, Vector2(190.0, -60.0))
	sim.towers.place(sim, TowerTypes.WIRE, Vector2(190.0, 60.0))
	var crosses: int = sim.spawn_enemy(EnemyTypes.HULK, 190.0, 0.0)
	var beside: int = sim.spawn_enemy(EnemyTypes.HULK, -190.0, 0.0)
	for index: int in [crosses, beside]:
		sim.e_speed[index] = 0.0
	var hp: float = sim.e_hp[crosses]
	_run(sim, TowerTypes.SETUP_SECONDS + 1.0)
	assert_int(sim.towers.wire_end(sim, 1)).is_equal(0)
	assert_float(sim.e_hp[crosses]).is_less(hp)
	assert_float(sim.e_hp[beside]).is_equal(hp)


## A march without free ground can leave two posts on one spot. The wire between them had no
## direction and burned the whole horde.
func test_a_wire_on_the_spot_of_another_post_never_burns_the_whole_horde() -> void:
	var sim: NightSim = _sim(Places.STONES)
	sim.towers.place(sim, TowerTypes.BELL, Vector2(190.0, -60.0))
	sim.towers.place(sim, TowerTypes.WIRE, Vector2(190.0, 60.0))
	sim.towers.x[1] = sim.towers.x[0]
	sim.towers.y[1] = sim.towers.y[0]
	var hp: PackedFloat32Array = PackedFloat32Array()
	for step: int in 24:
		var way: Vector2 = Vector2.RIGHT.rotated(TAU * float(step) / 24.0) * 240.0
		sim.e_speed[sim.spawn_enemy(EnemyTypes.HULK, way.x, way.y)] = 0.0
		hp.append(sim.e_hp[step])
	_run(sim, TowerTypes.SETUP_SECONDS + 1.0)
	assert_int(sim.towers.wire_end(sim, 1)).is_equal(-1)
	for step: int in 24:
		assert_float(sim.e_hp[step]).is_equal(hp[step])
	# With a third post in reach the wire runs there.
	sim.towers.place(sim, TowerTypes.BELL, Vector2(190.0, 60.0))
	assert_int(sim.towers.wire_end(sim, 1)).is_equal(2)


func test_the_shield_stops_what_comes_from_ahead() -> void:
	var sim: NightSim = _sim(Places.STONES)
	var shell: int = sim.spawn_enemy(EnemyTypes.SHELL, 200.0, 0.0)
	assert_bool(NightShots.is_shielded(sim, shell, 100.0, 0.0)).is_true()
	assert_bool(NightShots.is_shielded(sim, shell, 200.0, 120.0)).is_false()
	assert_bool(NightShots.is_shielded(sim, shell, 260.0, 0.0)).is_false()
	sim.e_stun[shell] = 1.0
	assert_bool(NightShots.is_shielded(sim, shell, 100.0, 0.0)).is_false()


func test_whisperers_wait_for_each_other_and_then_run() -> void:
	var sim: NightSim = _sim(Places.STONES)
	var few: int = EnemyTypes.WHISPER_GROUP - 1
	for index: int in few:
		sim.spawn_enemy(EnemyTypes.WHISPER, 330.0, float(index) * 12.0)
	_run(sim, 6.0)
	for index: int in few:
		assert_int(sim.e_wet[index]).is_equal(NightHorde.WAITS)
		assert_float(sim.e_dist[index]).is_greater(sim.light)
	sim.spawn_enemy(EnemyTypes.WHISPER, 300.0, -20.0)
	var rushed: bool = false
	for tick: int in 240:
		sim.step(_idle)
		rushed = rushed or sim.ev_rush
	assert_bool(rushed).is_true()
	assert_int(sim.e_wet[0]).is_equal(NightHorde.RUNS)


func test_the_bot_knows_the_new_rules() -> void:
	var sim: NightSim = _sim(Places.LIGHTHOUSE)
	var bot: BotPlayer = BotPlayer.new()
	bot.place_towers(sim)
	sim.director.front_angle = PI
	var west: float = 1.0
	for tick: int in 60 * 4:
		sim.step(bot.decide(sim))
		west = minf(west, cos(sim.terrain.beam_angle))
	assert_float(west).is_less(-0.8)
