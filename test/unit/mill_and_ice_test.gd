extends GdUnitTestSuite
## The fourth and the fifth place: the shadow of the sails and the ice that gives way.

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


func _run(sim: NightSim, seconds: float, input: NightInput = null) -> void:
	for tick: int in int(seconds * 60.0):
		sim.step(input if input != null else _idle)


func test_both_arms_of_the_mill_throw_a_shadow() -> void:
	var sim: NightSim = _sim(Places.MILL)
	var arm: float = sim.terrain.sail_angle
	for turn: float in [0.0, PI]:
		assert_float(sim.base_at(arm + turn)).is_less(0.6)
	for turn: float in [PI * 0.5, -PI * 0.5]:
		assert_float(sim.base_at(arm + turn)).is_equal_approx(1.0, 0.01)
	# A post at the edge of the light sleeps when the shadow reaches it.
	var at: Vector2 = Vector2.RIGHT.rotated(arm + 1.2) * 190.0
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, at)).is_equal(0)
	var slept: bool = false
	for tick: int in 60 * 20:
		sim.step(_idle)
		slept = slept or sim.towers.active[0] == 0
	assert_bool(slept).is_true()


func test_the_sails_turn_and_a_backdraft_throws_them_around() -> void:
	var sim: NightSim = _sim(Places.MILL)
	var start: float = sim.terrain.sail_angle
	_run(sim, 4.0)
	var gone: float = angle_difference(start, sim.terrain.sail_angle)
	assert_float(gone).is_equal_approx(4.0 * Places.SAIL_SPEED, 0.02)
	var heading: float = sim.terrain.sail_heading()
	var push: NightInput = NightInput.new()
	push.pulse = true
	sim.step(push)
	assert_float(sim.terrain.sail_heading()).is_equal(-heading)
	var turned: float = sim.terrain.sail_angle
	_run(sim, 6.0)
	assert_float(angle_difference(turned, sim.terrain.sail_angle)).is_less(0.0)


func test_the_horde_walks_in_the_shadow_of_a_sail() -> void:
	var params: NightParams = NightParams.new()
	params.place = Places.MILL
	params.flame_max = 100000.0
	var sim: NightSim = NightSim.new(params)
	for second: int in 50:
		_run(sim, 1.0)
		# Twice the angle: both arms look the same.
		var off: float = angle_difference(
			sim.director.front_angle * 2.0, sim.terrain.sail_angle * 2.0
		)
		assert_float(absf(off)).is_less(0.01)


func test_ice_cracks_and_a_post_sinks_until_it_walks() -> void:
	var sim: NightSim = _sim(Places.ICE)
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(160.0, 0.0))).is_equal(0)
	_run(sim, Places.ICE_CRACKS)
	assert_float(sim.towers.sunk(sim, 0)).is_between(0.5, 0.7)
	assert_int(sim.towers.active[0]).is_equal(1)
	_run(sim, Places.ICE_SINKS - Places.ICE_CRACKS + 1.0)
	assert_int(sim.towers.active[0]).is_equal(0)
	# A nudge is not enough, the ice there is cracked too.
	assert_bool(sim.towers.move(sim, 0, Vector2(160.0, 12.0))).is_true()
	_run(sim, 0.2)
	assert_int(sim.towers.active[0]).is_equal(0)
	assert_bool(sim.towers.move(sim, 0, Vector2(110.0, 115.0))).is_true()
	_run(sim, 0.2)
	assert_int(sim.towers.active[0]).is_equal(1)
	assert_float(sim.towers.sunk(sim, 0)).is_less(0.1)


func test_posts_do_not_sink_anywhere_else() -> void:
	var sim: NightSim = _sim(Places.STONES)
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(160.0, -30.0))).is_equal(0)
	_run(sim, Places.ICE_SINKS + 2.0)
	assert_float(sim.towers.sunk(sim, 0)).is_equal(0.0)
