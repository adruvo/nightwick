extends GdUnitTestSuite
## NightEmbers: drifting, sweeping, auto-collect, fading.

var _idle: NightInput = NightInput.new()


func _sim() -> NightSim:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	return NightSim.new(params)


func _run(sim: NightSim, ticks: int, input: NightInput = null) -> void:
	for tick: int in ticks:
		sim.step(input if input != null else _idle)


func test_ember_in_the_light_drifts_to_the_lantern() -> void:
	var sim: NightSim = _sim()
	sim.embers.drop(60.0, 0.0, 2.0)
	_run(sim, 30)
	assert_float(sim.embers.x[0]).is_less(60.0)
	assert_float(sim.embers.bank).is_equal(0.0)
	_run(sim, 200)
	assert_int(sim.embers.count).is_equal(0)
	assert_float(sim.embers.bank).is_equal(2.0)


func test_ember_in_the_dark_fades() -> void:
	var sim: NightSim = _sim()
	sim.embers.drop(400.0, 0.0, 2.0)
	_run(sim, int(NightEmbers.LIFETIME * 60.0) + 5)
	assert_int(sim.embers.count).is_equal(0)
	assert_int(sim.embers.expired).is_equal(1)
	assert_float(sim.embers.bank).is_equal(0.0)
	assert_float(sim.embers.dropped).is_equal(2.0)


func test_pointer_sweeps_embers_to_the_lantern() -> void:
	var sim: NightSim = _sim()
	sim.embers.drop(400.0, 0.0, 3.0)
	sim.embers.drop(-400.0, 0.0, 3.0)
	var input: NightInput = NightInput.new()
	input.cursor_active = true
	input.cursor = Vector2(410.0, 10.0)
	sim.step(input)
	assert_int(sim.embers.ev_lifted).is_equal(1)
	var collected: float = 0.0
	for tick: int in 90:
		sim.step(_idle)
		collected += sim.embers.ev_collected
	assert_float(collected).is_equal(3.0)
	assert_float(sim.embers.bank).is_equal(3.0)
	assert_int(sim.embers.count).is_equal(1)


func test_auto_collect_lifts_every_ember() -> void:
	var sim: NightSim = _sim()
	sim.params.auto_collect = true
	sim.embers.drop(500.0, 0.0, 1.5)
	_run(sim, 120)
	assert_float(sim.embers.bank).is_equal(1.5)


func test_too_many_embers_are_banked_not_lost() -> void:
	var sim: NightSim = _sim()
	for index: int in NightEmbers.MAX_EMBERS + 10:
		sim.embers.drop(300.0, float(index), 1.0)
	assert_int(sim.embers.count).is_equal(NightEmbers.MAX_EMBERS)
	assert_float(sim.embers.bank).is_equal(10.0)
	sim.embers.bank_all()
	assert_int(sim.embers.count).is_equal(0)
	assert_float(sim.embers.bank).is_equal(float(NightEmbers.MAX_EMBERS + 10))


func test_embers_ask_less_of_brittleness_than_the_posts() -> void:
	var sim: NightSim = _sim()
	# The march and a far node together: a slowed nightmare takes 3.4 times a hit of a post.
	sim.params.brittle = 2.4
	var post: int = sim.spawn_enemy(EnemyTypes.HULK, 200.0, 0.0)
	var ember: int = sim.spawn_enemy(EnemyTypes.HULK, -200.0, 0.0)
	sim.e_slow[post] = 1.0
	sim.e_slow[ember] = 1.0
	var full: float = sim.e_hp[post]
	sim.damage(post, 10.0)
	sim.grid.build(sim)
	sim.grid.damage_near(sim, -200.0, 0.0, 10.0, 10.0, 1, NightEmbers.BRITTLE_MOST)
	assert_float(full - sim.e_hp[post]).is_equal_approx(34.0, 0.01)
	assert_float(full - sim.e_hp[ember]).is_equal_approx(14.0, 0.01)
