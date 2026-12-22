extends GdUnitTestSuite
## NightSim: lantern, nightmares, the end of a night.

var _idle: NightInput = NightInput.new()


func _params(seed_value: int = 5) -> NightParams:
	var params: NightParams = NightParams.new()
	params.seed_value = seed_value
	return params


## A sim where nothing spawns by itself.
func _quiet() -> NightSim:
	var params: NightParams = _params()
	params.horde_mult = 0.0
	return NightSim.new(params)


func _run(sim: NightSim, ticks: int, input: NightInput = null) -> void:
	for tick: int in ticks:
		sim.step(input if input != null else _idle)


func test_same_seed_gives_the_same_night() -> void:
	var a: NightSim = NightSim.new(_params(9))
	var b: NightSim = NightSim.new(_params(9))
	a.towers.place(a, TowerTypes.SPARK, Vector2(110.0, 0.0))
	b.towers.place(b, TowerTypes.SPARK, Vector2(110.0, 0.0))
	a.flame = 1000.0
	b.flame = 1000.0
	_run(a, 2600)
	_run(b, 2600)
	assert_int(a.e_count).is_equal(b.e_count)
	assert_int(a.kills).is_equal(b.kills)
	assert_float(a.flame).is_equal(b.flame)
	assert_float(a.embers.bank).is_equal(b.embers.bank)
	assert_int(a.rng.get_state()).is_equal(b.rng.get_state())
	assert_int(a.kills).is_greater(0)


func test_different_seeds_differ() -> void:
	var a: NightSim = NightSim.new(_params(1))
	var b: NightSim = NightSim.new(_params(2))
	_run(a, 600)
	_run(b, 600)
	assert_bool(a.e_x.slice(0, a.e_count) == b.e_x.slice(0, b.e_count)).is_false()


func test_nightmare_walks_to_the_lantern_and_bites() -> void:
	var sim: NightSim = _quiet()
	sim.spawn_enemy(EnemyTypes.MITE, 100.0, 0.0)
	var before: float = sim.e_dist[0]
	_run(sim, 10)
	assert_float(sim.e_dist[0]).is_less(before)
	_run(sim, 200)
	assert_int(sim.e_count).is_equal(0)
	assert_float(sim.flame).is_equal(sim.params.flame_max - EnemyTypes.BITE[EnemyTypes.MITE])
	assert_int(sim.kills).is_equal(0)
	assert_float(sim.embers.dropped).is_equal(0.0)


func test_night_is_lost_when_the_flame_dies() -> void:
	var sim: NightSim = _quiet()
	sim.flame = 1.0
	sim.spawn_enemy(EnemyTypes.HULK, 30.0, 0.0)
	_run(sim, 60)
	assert_bool(sim.over).is_true()
	assert_bool(sim.survived).is_false()
	assert_float(sim.flame).is_equal(0.0)
	var ticks: int = sim.ticks
	_run(sim, 5)
	assert_int(sim.ticks).is_equal(ticks)
	assert_bool(sim.result().survived).is_false()
	assert_int(sim.result().culprit).is_equal(EnemyTypes.HULK)


func test_the_culprit_took_most_of_the_flame_and_not_most_of_the_bites() -> void:
	var sim: NightSim = _quiet()
	sim.flame = 1000.0
	assert_int(sim.result().culprit).is_equal(EnemyTypes.NONE)
	for index: int in 3:
		sim.spawn_enemy(EnemyTypes.MITE, 30.0, 4.0 * float(index))
	sim.spawn_enemy(EnemyTypes.HULK, -30.0, 0.0)
	_run(sim, 60)
	assert_float(sim.horde.bitten[EnemyTypes.MITE]).is_greater(0.0)
	assert_int(sim.result().culprit).is_equal(EnemyTypes.HULK)


func test_night_is_survived_when_time_runs_out() -> void:
	var params: NightParams = _params()
	params.horde_mult = 0.0
	params.duration = 1.0
	var sim: NightSim = NightSim.new(params)
	sim.embers.drop(300.0, 0.0, 10.0)
	_run(sim, 70)
	assert_bool(sim.over).is_true()
	assert_bool(sim.survived).is_true()
	assert_float(sim.progress()).is_equal(1.0)
	var result: NightResult = sim.result()
	assert_int(result.embers).is_equal(13)
	assert_float(result.seconds).is_equal(1.0)


func test_flare_is_a_cone_towards_the_pointer_and_burns_oil() -> void:
	var sim: NightSim = _quiet()
	var input: NightInput = NightInput.new()
	input.flare = true
	input.cursor_active = true
	input.cursor = Vector2(0.0, 300.0)
	_run(sim, 60, input)
	assert_bool(sim.flaring).is_true()
	assert_float(sim.flare_at(PI * 0.5)).is_equal_approx(1.0, 0.001)
	assert_float(sim.flare_at(-PI * 0.5)).is_equal(0.0)
	assert_float(sim.light_towards(0.0, 1.0)).is_greater(sim.params.light_radius * 1.4)
	assert_float(sim.light_towards(0.0, -1.0)).is_equal_approx(sim.params.light_radius, 1.0)
	assert_bool(sim.is_point_lit(0.0, 220.0)).is_true()
	assert_bool(sim.is_point_lit(0.0, -220.0)).is_false()
	assert_float(sim.oil).is_less(sim.params.oil_max - 20.0)
	_run(sim, 600, input)
	assert_bool(sim.flaring).is_false()
	assert_float(sim.flare_at(PI * 0.5)).is_equal(0.0)
	assert_float(sim.oil).is_less(NightSim.FLARE_MIN_OIL + 1.0)
	_run(sim, 600)
	assert_float(sim.oil).is_greater(50.0)
	assert_float(sim.light_towards(0.0, 1.0)).is_equal_approx(sim.params.light_radius, 1.0)


func test_wind_bends_the_light_from_the_first_tick() -> void:
	var params: NightParams = _params()
	params.horde_mult = 0.0
	params.wind_power = 0.3
	params.wind_angle = 0.0
	var sim: NightSim = NightSim.new(params)
	var radius: float = params.light_radius
	assert_float(sim.light_towards(1.0, 0.0)).is_equal_approx(radius * 1.3, 0.5)
	assert_float(sim.light_towards(-1.0, 0.0)).is_equal_approx(radius * 0.7, 0.5)
	assert_float(sim.light_towards(0.0, 1.0)).is_equal_approx(radius, 0.5)
	_run(sim, 120)
	assert_float(sim.light_towards(-1.0, 0.0)).is_equal_approx(radius * 0.7, 0.5)
	sim.spawn_enemy(EnemyTypes.HULK, 200.0, 0.0)
	sim.spawn_enemy(EnemyTypes.HULK, -200.0, 0.0)
	sim.step(_idle)
	assert_bool(sim.is_lit(0)).is_true()
	assert_bool(sim.is_lit(1)).is_false()


func test_wind_and_length_grow_with_the_depth() -> void:
	assert_float(NightParams.wind_at(0)).is_equal(0.0)
	assert_float(NightParams.wind_at(1)).is_equal(NightParams.WIND_FIRST)
	assert_float(NightParams.wind_at(50)).is_equal(NightParams.WIND_MAX)
	assert_float(NightParams.seconds_at(0)).is_equal(NightParams.FIRST_NIGHT_SECONDS)
	assert_float(NightParams.seconds_at(2)).is_greater(NightParams.seconds_at(1))
	assert_float(NightParams.seconds_at(50)).is_equal(NightParams.NIGHT_SECONDS)


func test_a_lost_night_pays_for_holding_on() -> void:
	var sim: NightSim = _quiet()
	sim.time = sim.params.duration * 0.5
	sim.flame = 1.0
	sim.spawn_enemy(EnemyTypes.HULK, 10.0, 0.0)
	sim.step(_idle)
	var result: NightResult = sim.result()
	assert_bool(result.survived).is_false()
	assert_float(result.held).is_equal_approx(0.5, 0.01)
	assert_int(result.hold_embers).is_equal(floori(NightParams.HOLD_EMBERS * 0.5))
	assert_int(result.embers).is_equal(result.hold_embers)
	# Even the shortest first night buys the first node.
	assert_int(floori(NightParams.HOLD_EMBERS * 0.5)).is_greater_equal(SkillTree.cost("ember_1"))


func test_pulse_needs_the_node_and_has_a_cooldown() -> void:
	var sim: NightSim = _quiet()
	var input: NightInput = NightInput.new()
	input.pulse = true
	sim.step(input)
	assert_bool(sim.ev_pulse).is_false()
	sim.params.pulse_unlocked = true
	sim.spawn_enemy(EnemyTypes.HULK, 80.0, 0.0)
	var hp: float = sim.e_hp[0]
	sim.step(input)
	assert_bool(sim.ev_pulse).is_true()
	assert_float(sim.e_hp[0]).is_equal(hp - sim.params.pulse_damage)
	assert_bool(sim.pulse_ready()).is_false()
	sim.step(input)
	assert_bool(sim.ev_pulse).is_false()
	_run(sim, 50)
	assert_float(sim.e_dist[0]).is_greater(150.0)
	_run(sim, int(sim.params.pulse_cooldown * 60.0) + 2)
	assert_bool(sim.pulse_ready()).is_true()


func test_gloom_carves_a_dark_wedge_on_its_side_only() -> void:
	var sim: NightSim = _quiet()
	var radius: float = sim.params.light_radius
	sim.spawn_enemy(EnemyTypes.GLOOM, 200.0, 0.0)
	_run(sim, 600)
	assert_int(sim.glooms_at_edge).is_equal(1)
	var bitten: float = radius * (1.0 - EnemyTypes.GLOOM_WEDGE)
	assert_float(sim.light_towards(1.0, 0.0)).is_equal_approx(bitten, 2.0)
	assert_float(sim.light_towards(-1.0, 0.0)).is_equal_approx(radius, 1.0)
	assert_float(sim.light_towards(0.0, 1.0)).is_equal_approx(radius, 1.0)
	# It hides in its own dark and leaves the flame alone.
	assert_bool(sim.is_lit(0)).is_false()
	assert_float(sim.flame).is_equal(sim.params.flame_max)
	for index: int in 12:
		sim.spawn_enemy(EnemyTypes.GLOOM, 180.0 + float(index), 0.0)
	_run(sim, 900)
	var darkest: float = radius * (1.0 - EnemyTypes.GLOOM_WEDGE_MAX)
	assert_float(sim.light_towards(1.0, 0.0)).is_equal_approx(darkest, 2.0)


func test_an_aimed_flare_burns_a_gloom_and_brings_the_light_back() -> void:
	var away: NightInput = NightInput.new()
	away.flare = true
	away.cursor_active = true
	away.cursor = Vector2(-200.0, 0.0)
	var aimed: NightInput = NightInput.new()
	aimed.flare = true
	aimed.cursor_active = true
	aimed.cursor = Vector2(200.0, 0.0)
	var kills: Array[int] = []
	for input: NightInput in [away, aimed]:
		var sim: NightSim = _quiet()
		sim.spawn_enemy(EnemyTypes.GLOOM, 148.0, 0.0)
		_run(sim, 60)
		assert_int(sim.glooms_at_edge).is_equal(1)
		_run(sim, 150, input)
		kills.append(sim.kills)
	assert_array(kills).is_equal([0, 1])


func test_killed_brood_splits_and_drops_embers() -> void:
	var sim: NightSim = _quiet()
	sim.spawn_enemy(EnemyTypes.BROOD, 120.0, 0.0)
	sim.damage(0, 1000.0)
	assert_float(sim.e_hit[0]).is_equal(1.0)
	sim.step(_idle)
	assert_int(sim.kills).is_equal(1)
	assert_int(sim.kills_by_type[EnemyTypes.BROOD]).is_equal(1)
	assert_int(sim.e_count).is_equal(EnemyTypes.BROOD_SPLIT)
	assert_int(sim.e_type[0]).is_equal(EnemyTypes.MITE)
	assert_int(sim.ev_kills.size()).is_equal(3)
	assert_float(sim.ev_kills[2]).is_equal(float(EnemyTypes.BROOD))
	assert_float(sim.embers.dropped).is_equal(EnemyTypes.EMBERS[EnemyTypes.BROOD])
	sim.step(_idle)
	assert_int(sim.ev_kills.size()).is_equal(0)


func test_depth_makes_nightmares_tougher_and_richer() -> void:
	var params: NightParams = _params()
	params.depth = 5
	params.horde_mult = 0.0
	var sim: NightSim = NightSim.new(params)
	sim.spawn_enemy(EnemyTypes.MITE, 300.0, 0.0)
	assert_float(sim.e_hp[0]).is_equal_approx(EnemyTypes.HP[0] * params.hp_scale(), 0.001)
	assert_float(params.hp_scale()).is_greater(1.5)
	assert_float(params.ember_scale()).is_greater(1.2)
	assert_float(params.density()).is_equal(0.0)


func test_spawn_limits_and_new_type_events() -> void:
	var sim: NightSim = _quiet()
	assert_int(sim.spawn_enemy(99, 0.0, 300.0)).is_equal(-1)
	assert_int(sim.spawn_enemy(-1, 0.0, 300.0)).is_equal(-1)
	for index: int in 700:
		sim.spawn_at_angle(EnemyTypes.SKITTER, float(index))
	assert_int(sim.e_count).is_equal(700)
	assert_int(sim.ev_new_types).is_equal(1 << EnemyTypes.SKITTER)
	assert_float(sim.e_dist[699]).is_greater_equal(sim.spawn_radius)
	sim.step(_idle)
	assert_int(sim.ev_new_types).is_equal(0)
	assert_int(sim.peak_enemies).is_equal(700)
	sim.e_count = NightSim.MAX_ENEMIES
	assert_int(sim.spawn_enemy(EnemyTypes.MITE, 0.0, 300.0)).is_equal(-1)
	sim.e_count = 700


func test_counting_helpers() -> void:
	var sim: NightSim = _quiet()
	sim.spawn_enemy(EnemyTypes.MITE, 100.0, 0.0)
	sim.spawn_enemy(EnemyTypes.MITE, 500.0, 0.0)
	assert_int(sim.lit_count()).is_equal(1)
	assert_int(sim.count_within(600.0)).is_equal(2)
	assert_bool(sim.is_lit(0)).is_true()
	assert_bool(sim.is_lit(1)).is_false()


func test_bell_slow_and_flame_regen() -> void:
	var sim: NightSim = _quiet()
	sim.params.flame_regen = 1.0
	sim.flame = 5.0
	sim.spawn_enemy(EnemyTypes.MITE, 400.0, 0.0)
	sim.spawn_enemy(EnemyTypes.MITE, -400.0, 0.0)
	sim.e_speed[0] = 50.0
	sim.e_speed[1] = 50.0
	sim.e_slow[0] = 10.0
	_run(sim, 60)
	assert_float(400.0 - sim.e_dist[0]).is_equal_approx(25.0, 0.5)
	assert_float(400.0 - sim.e_dist[1]).is_equal_approx(50.0, 0.5)
	assert_float(sim.flame).is_equal_approx(6.0, 0.01)


func test_night_input_defaults() -> void:
	var input: NightInput = NightInput.new()
	assert_bool(input.flare or input.pulse or input.cursor_active).is_false()
	assert_vector(input.cursor).is_equal(Vector2.ZERO)
