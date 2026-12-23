extends GdUnitTestSuite
## The wisp and the howler, the eleventh and twelfth kind of the horde.

var _idle: NightInput = NightInput.new()


func _sim() -> NightSim:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.light_radius = 220.0
	params.duration = 600.0
	return NightSim.new(params, 1.0 / 30.0)


func _run(sim: NightSim, seconds: float, input: NightInput = _idle) -> void:
	for tick: int in int(seconds / sim.dt):
		sim.step(input)


func test_twelve_kinds_come_in_the_stream() -> void:
	assert_int(EnemyTypes.COMMON.size()).is_equal(12)
	for type: int in [EnemyTypes.WISP, EnemyTypes.HOWLER]:
		assert_int(EnemyTypes.IS_BOSS[type]).is_equal(0)
		assert_bool(EnemyTypes.COMMON.has(type)).is_true()
		assert_int(EnemyTypes.MIN_DEPTH[type]).is_between(1, 22)
		assert_float(EnemyTypes.WEIGHT[type]).is_greater(0.0)
	assert_int(NightSounds.KILLS.size()).is_equal(EnemyTypes.COUNT)


func test_the_late_kinds_stay_rare_in_deep_places() -> void:
	var shallow: NightParams = NightParams.new()
	shallow.depth = 17
	var deep: NightParams = NightParams.new()
	deep.depth = 27
	for type: int in EnemyTypes.STAY_RARE:
		assert_float(SpawnDirector.weight_of(type, deep)).is_equal(EnemyTypes.WEIGHT[type])
	# The late places have a crowd of their own, the way back takes from all of them.
	var ice: NightParams = NightParams.new()
	ice.place = Places.ICE
	var plain: float = SpawnDirector.weight_of(EnemyTypes.HULK, NightParams.new())
	assert_float(SpawnDirector.weight_of(EnemyTypes.HULK, ice)).is_greater(plain * 1.2)
	ice.candle = "ash"
	assert_float(SpawnDirector.weight_of(EnemyTypes.HULK, ice)).is_equal_approx(plain, 0.0001)
	var shell: float = SpawnDirector.weight_of(EnemyTypes.SHELL, deep)
	assert_float(shell).is_greater(SpawnDirector.weight_of(EnemyTypes.SHELL, shallow) - 0.001)
	assert_float(shell).is_greater(EnemyTypes.WEIGHT[EnemyTypes.SHELL])


func test_a_wisp_rushes_into_the_flare_and_drinks_its_oil() -> void:
	var calm: NightSim = _sim()
	var lured: NightSim = _sim()
	var flare: NightInput = NightInput.new()
	flare.flare = true
	flare.cursor = Vector2(100.0, 0.0)
	flare.cursor_active = true
	var aside: NightInput = NightInput.new()
	aside.flare = true
	aside.cursor = Vector2(-100.0, 0.0)
	aside.cursor_active = true
	calm.spawn_enemy(EnemyTypes.WISP, 200.0, 0.0)
	lured.spawn_enemy(EnemyTypes.WISP, 200.0, 0.0)
	_run(calm, 1.0, aside)
	_run(lured, 1.0, flare)
	assert_float(calm.e_dist[0]).is_greater(lured.e_dist[0] + 20.0)
	assert_float(lured.oil).is_less(calm.oil - EnemyTypes.WISP_DRINK * 0.5)


func test_a_falling_howler_drives_its_neighbours_mad() -> void:
	var sim: NightSim = _sim()
	var howler: int = sim.spawn_enemy(EnemyTypes.HOWLER, 300.0, 0.0)
	var near: int = sim.spawn_enemy(EnemyTypes.MITE, 300.0, 60.0)
	sim.spawn_enemy(EnemyTypes.MITE, -300.0, 0.0)
	sim.e_stun[near] = 2.0
	sim.damage(howler, 1000.0)
	sim.step(_idle)
	assert_int(sim.ev_howls).is_equal(1)
	assert_int(sim.e_count).is_equal(2)
	var mad: int = 0 if sim.e_y[0] > 30.0 else 1
	var calm: int = 1 - mad
	assert_float(sim.e_slow[mad]).is_less(0.0)
	assert_float(sim.e_stun[mad]).is_equal(0.0)
	assert_float(sim.e_slow[calm]).is_equal(0.0)
	var mad_from: float = sim.e_dist[mad]
	var calm_from: float = sim.e_dist[calm]
	sim.e_speed[mad] = 50.0
	sim.e_speed[calm] = 50.0
	_run(sim, 1.0)
	var mad_walked: float = mad_from - sim.e_dist[mad]
	var calm_walked: float = calm_from - sim.e_dist[calm]
	assert_float(mad_walked).is_greater(calm_walked * 1.3)
	_run(sim, EnemyTypes.HOWL_SECONDS)
	assert_float(sim.e_slow[mad]).is_equal(0.0)


func test_a_slowed_nightmare_does_not_hear_the_howl() -> void:
	var sim: NightSim = _sim()
	var howler: int = sim.spawn_enemy(EnemyTypes.HOWLER, 300.0, 0.0)
	var held: int = sim.spawn_enemy(EnemyTypes.MITE, 300.0, 40.0)
	sim.e_slow[held] = 1.0
	sim.damage(howler, 1000.0)
	sim.step(_idle)
	assert_float(sim.e_slow[0]).is_greater(0.0)
