extends GdUnitTestSuite
## NightFinds: every keepsake asks the hands for something, and gives nothing without it.

var _idle: NightInput = NightInput.new()


func _sim(change: Callable) -> NightSim:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.light_radius = 260.0
	params.oil_max = 1000.0
	params.pulse_unlocked = true
	params.tower_slots = 4
	params.tower_unlocked.fill(true)
	change.call(params)
	return NightSim.new(params)


func _flare(sim: NightSim, at: Vector2) -> void:
	var input: NightInput = NightInput.new()
	input.cursor = at
	input.cursor_active = true
	input.flare = true
	sim.step(input)


func test_the_mirror_throws_the_flare_behind() -> void:
	var plain: NightSim = _sim(func(_params: NightParams) -> void: pass)
	var kept: NightSim = _sim(func(params: NightParams) -> void: params.apply("back_flare", 0.5))
	for tick: int in 40:
		_flare(plain, Vector2(200.0, 0.0))
		_flare(kept, Vector2(200.0, 0.0))
	assert_float(plain.flare_at(PI)).is_equal(0.0)
	assert_float(kept.flare_at(PI)).is_equal_approx(0.5, 0.01)
	assert_float(kept.light_towards(-1.0, 0.0)).is_greater(plain.light_towards(-1.0, 0.0) * 1.1)


func test_the_lamp_makes_posts_quick_at_the_rim_only() -> void:
	var sim: NightSim = _sim(func(params: NightParams) -> void: params.apply("rim_haste", 0.6))
	var rim: int = sim.towers.place(sim, TowerTypes.SPARK, Vector2(235.0, 0.0))
	var middle: int = sim.towers.place(sim, TowerTypes.SPARK, Vector2(-165.0, 0.0))
	assert_float(sim.finds.haste(sim, rim)).is_equal_approx(0.6, 0.001)
	assert_float(sim.finds.haste(sim, middle)).is_equal(0.0)
	var spots: PackedVector2Array = sim.towers.plan_march(sim, 0.0)
	assert_float(spots[0].length()).is_greater(sim.light * NightFinds.RIM_FROM)
	assert_float(NightFinds.stand(sim, 0.62)).is_equal(NightFinds.RIM_STAND)


func test_smoked_glass_lets_posts_stand_at_the_feet() -> void:
	var at: Vector2 = Vector2(70.0, 0.0)
	var plain: NightSim = _sim(func(_params: NightParams) -> void: pass)
	assert_int(plain.towers.place(plain, TowerTypes.SPARK, at)).is_equal(-1)
	var sim: NightSim = _sim(func(params: NightParams) -> void: params.apply("feet_haste", 0.6))
	var post: int = sim.towers.place(sim, TowerTypes.SPARK, at)
	assert_int(post).is_equal(0)
	assert_float(sim.finds.haste(sim, post)).is_equal_approx(0.6, 0.001)
	assert_float(NightFinds.stand(sim, 0.62)).is_less(NightFinds.FEET_TO)


## From the feet of the keeper no post reaches a boss that lies at the edge of the light, and nobody
## could ever bring it down there.
func test_posts_at_the_feet_go_out_to_a_bare_boss() -> void:
	var sim: NightSim = _sim(
		func(params: NightParams) -> void:
			params.apply("feet_haste", 0.6)
			params.boss = EnemyTypes.WEAVER
	)
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(70.0, 0.0))).is_equal(0)
	while not sim.boss.is_awake():
		sim.step(_idle)
	assert_float(sim.towers.plan_march(sim, 0.0)[0].length()).is_less(80.0)
	sim.boss.mood = NightBoss.Mood.BARE
	assert_float(sim.towers.plan_march(sim, 0.0)[0].length()).is_greater(120.0)


func test_the_glove_quickens_the_post_that_was_touched_last() -> void:
	var sim: NightSim = _sim(func(params: NightParams) -> void: params.apply("hand_haste", 1.2))
	var one: int = sim.towers.place(sim, TowerTypes.SPARK, Vector2(170.0, 0.0))
	var two: int = sim.towers.place(sim, TowerTypes.SPARK, Vector2(-170.0, 0.0))
	assert_float(sim.finds.haste(sim, one)).is_equal(0.0)
	assert_float(sim.finds.haste(sim, two)).is_equal_approx(1.2, 0.001)
	assert_bool(sim.towers.move(sim, one, Vector2(0.0, 170.0))).is_true()
	assert_float(sim.finds.haste(sim, one)).is_equal_approx(1.2, 0.001)
	assert_float(sim.finds.haste(sim, two)).is_equal(0.0)


func test_the_whistle_throws_them_back_where_a_post_lands() -> void:
	var sim: NightSim = _sim(func(params: NightParams) -> void: params.apply("land_stomp", 1.0))
	var post: int = sim.towers.place(sim, TowerTypes.BELL, Vector2(170.0, 0.0))
	var near: int = sim.spawn_enemy(EnemyTypes.HULK, -200.0, 30.0)
	var far: int = sim.spawn_enemy(EnemyTypes.HULK, 200.0, -300.0)
	sim.towers.move(sim, post, Vector2(-170.0, 0.0))
	assert_int(sim.finds.ev_landed.size()).is_equal(1)
	assert_float(sim.e_stun[near]).is_equal_approx(NightFinds.LAND_STUN, 0.001)
	assert_float(sim.e_stun[far]).is_equal(0.0)
	sim.step(_idle)
	assert_int(sim.finds.ev_landed.size()).is_equal(0)
	# It has to breathe before it can be blown again.
	sim.towers.move(sim, post, Vector2(-100.0, 140.0))
	assert_int(sim.finds.ev_landed.size()).is_equal(0)


func test_a_rested_flare_begins_with_a_burst() -> void:
	var sim: NightSim = _sim(func(params: NightParams) -> void: params.apply("rested_flare", 1.5))
	var ahead: int = sim.spawn_enemy(EnemyTypes.HULK, 200.0, 0.0)
	var behind: int = sim.spawn_enemy(EnemyTypes.HULK, -200.0, 0.0)
	_flare(sim, Vector2(200.0, 0.0))
	assert_bool(sim.finds.ev_burst).is_true()
	assert_float(sim.e_stun[ahead]).is_greater(1.0)
	assert_float(sim.e_stun[behind]).is_equal(0.0)
	sim.step(_idle)
	_flare(sim, Vector2(200.0, 0.0))
	assert_bool(sim.finds.ev_burst).is_false()
	for tick: int in int(60.0 * NightFinds.REST) + 2:
		sim.step(_idle)
	_flare(sim, Vector2(200.0, 0.0))
	assert_bool(sim.finds.ev_burst).is_true()


func test_the_valve_gives_the_breath_of_a_backdraft_to_the_posts() -> void:
	var sim: NightSim = _sim(func(params: NightParams) -> void: params.apply("pulse_haste", 0.8))
	var post: int = sim.towers.place(sim, TowerTypes.SPARK, Vector2(170.0, 0.0))
	assert_float(sim.finds.haste(sim, post)).is_equal(0.0)
	var blow: NightInput = NightInput.new()
	blow.pulse = true
	sim.step(blow)
	assert_float(sim.finds.haste(sim, post)).is_equal_approx(0.8, 0.001)
	for tick: int in int(60.0 * NightFinds.BREATH) + 2:
		sim.step(_idle)
	assert_float(sim.finds.haste(sim, post)).is_equal(0.0)


func test_the_eye_hurts_what_is_let_close() -> void:
	var sim: NightSim = _sim(func(params: NightParams) -> void: params.apply("close_damage", 0.6))
	var near: int = sim.spawn_enemy(EnemyTypes.HULK, 80.0, 0.0)
	var far: int = sim.spawn_enemy(EnemyTypes.HULK, 200.0, 0.0)
	var whole: float = sim.e_hp[near]
	sim.damage(near, 2.0)
	sim.damage(far, 2.0)
	assert_float(whole - sim.e_hp[near]).is_equal_approx(3.2, 0.001)
	assert_float(whole - sim.e_hp[far]).is_equal_approx(2.0, 0.001)
