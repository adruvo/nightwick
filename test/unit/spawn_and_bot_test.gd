extends GdUnitTestSuite
## SpawnDirector and BotPlayer.

var _idle: NightInput = NightInput.new()


func _sim(depth: int = 0, final_night: bool = false) -> NightSim:
	var params: NightParams = NightParams.new()
	params.seed_value = 3
	params.depth = depth
	params.final_night = final_night
	params.flame_max = 1000000.0
	if final_night:
		params.duration = Places.LAST_SECONDS[0]
	return NightSim.new(params, 1.0 / 30.0)


func test_rate_ramps_through_the_night_and_with_density() -> void:
	var params: NightParams = NightParams.new()
	assert_float(SpawnDirector.rate_at(params, 0.0)).is_greater(0.0)
	var early: float = SpawnDirector.rate_at(params, 5.0)
	var late: float = SpawnDirector.rate_at(params, 85.0)
	assert_float(early).is_greater(0.0)
	assert_float(late).is_greater(early * 2.0)
	var deep: NightParams = NightParams.new()
	deep.depth = 4
	assert_float(SpawnDirector.rate_at(deep, 85.0)).is_greater(late * 2.0)
	params.horde_mult = 2.0
	assert_float(SpawnDirector.rate_at(params, 85.0)).is_equal_approx(late * 2.0, 0.001)


func test_every_night_has_something_to_do_within_two_seconds() -> void:
	for place: int in Places.COUNT:
		for depth: int in [Places.BASE_DEPTH[place], Places.LAST_DEPTH[place]]:
			var params: NightParams = NightParams.new()
			params.seed_value = 3
			params.depth = depth
			params.place = place
			params.final_night = depth == Places.LAST_DEPTH[place]
			var sim: NightSim = NightSim.new(params, 1.0 / 30.0)
			while sim.time < 2.0:
				sim.step(_idle)
			assert_int(sim.lit_count()).is_greater(0)
			# But nobody is bitten before the first post can stand.
			assert_float(sim.flame).is_equal(sim.params.flame_max)


func test_what_is_ahead_of_a_night_comes_as_a_stream_and_not_as_one_blow() -> void:
	var sim: NightSim = _sim()
	sim.step(_idle)
	var near: int = 0
	for index: int in sim.e_count:
		near += 1 if sim.e_dist[index] < sim.light + 60.0 else 0
		assert_float(sim.e_dist[index]).is_greater(sim.light)
	assert_int(sim.e_count).is_between(3, 8)
	assert_int(near).is_equal(0)
	# Later nights open with a full stream that touches the light.
	var later: NightSim = _sim(3)
	later.step(_idle)
	assert_int(later.e_count).is_greater(sim.e_count * 2)
	assert_int(later.count_within(later.light + 60.0)).is_between(1, 8)


func test_types_arrive_with_depth_and_time() -> void:
	assert_bool(SpawnDirector.is_available(EnemyTypes.MITE, 0, 0.0)).is_true()
	assert_bool(SpawnDirector.is_available(EnemyTypes.SKITTER, 0, 5.0)).is_false()
	assert_bool(SpawnDirector.is_available(EnemyTypes.SKITTER, 0, 30.0)).is_true()
	assert_bool(SpawnDirector.is_available(EnemyTypes.GLOOM, 1, 80.0)).is_false()
	assert_bool(SpawnDirector.is_available(EnemyTypes.GLOOM, 2, 80.0)).is_true()


func test_first_night_meets_mites_then_skitters_and_surges() -> void:
	var sim: NightSim = _sim()
	var seen: int = 0
	var surges: int = 0
	for tick: int in 30 * 60:
		sim.step(_idle)
		seen |= sim.ev_new_types
		if sim.ev_surge:
			surges += 1
	assert_int(seen).is_equal((1 << EnemyTypes.MITE) | (1 << EnemyTypes.SKITTER))
	assert_int(surges).is_greater_equal(2)
	assert_int(sim.director.surges).is_equal(surges)
	assert_bool(sim.director.last_wave_done).is_false()


func test_the_horde_masses_on_one_side_and_announces_the_next() -> void:
	var sim: NightSim = _sim()
	var director: SpawnDirector = sim.director
	sim.step(_idle)
	assert_bool(sim.ev_front).is_true()
	assert_int(director.fronts).is_equal(1)
	var first: float = director.front_angle
	var from_front: int = 0
	var spawned: int = 0
	var known: int = 0
	var warned_at: float = -1.0
	while director.fronts == 1:
		sim.step(_idle)
		if sim.ev_front:
			warned_at = sim.time
			assert_float(sim.ev_front_angle).is_equal(director.next_front_angle)
		for index: int in range(known, sim.e_count):
			spawned += 1
			var angle: float = atan2(sim.e_y[index], sim.e_x[index])
			if absf(angle_difference(angle, first)) <= SpawnDirector.FRONT_ARC + 0.05:
				from_front += 1
		known = sim.e_count
	assert_int(spawned).is_greater(10)
	assert_float(float(from_front) / float(spawned)).is_greater(0.8)
	# The eyes open in time to walk a post over, and the new side is really another side.
	assert_float(sim.time - warned_at).is_equal_approx(SpawnDirector.FRONT_WARN, 0.1)
	assert_float(absf(angle_difference(first, director.front_angle))).is_greater(1.2)
	assert_bool(director.front_warning).is_false()


func test_only_deep_nights_have_a_flank() -> void:
	assert_float(_sim(0).director.flank_share(_sim(0))).is_equal(0.0)
	var deep: NightSim = _sim(SpawnDirector.FLANK_DEPTH)
	assert_float(deep.director.flank_share(deep)).is_greater(0.0)
	var turn: float = absf(angle_difference(deep.director.front_angle, deep.director.flank_angle()))
	assert_float(turn).is_greater(1.2)


func test_deep_night_brings_every_type() -> void:
	var sim: NightSim = _sim(4)
	var seen: int = 0
	while not sim.over:
		sim.step(_idle)
		seen |= sim.ev_new_types
	for type: int in EnemyTypes.COMMON:
		assert_bool(seen & (1 << type) != 0).is_equal(EnemyTypes.MIN_DEPTH[type] <= 4)
	for pick: int in 200:
		var type: int = sim.director.pick_type(sim)
		assert_bool(SpawnDirector.is_available(type, 4, sim.time)).is_true()


func test_last_night_ends_with_one_great_wave() -> void:
	var sim: NightSim = _sim(Places.LAST_DEPTH[0], true)
	var jump: int = 0
	while not sim.over:
		var before: int = sim.e_count
		var done: bool = sim.director.last_wave_done
		sim.step(_idle)
		if sim.director.last_wave_done and not done:
			jump = sim.e_count - before
	assert_bool(sim.director.last_wave_done).is_true()
	assert_int(jump).is_greater(20)
	assert_bool(sim.result().final_night).is_true()


func test_bot_fills_slots_with_unlocked_types_inside_the_light() -> void:
	var sim: NightSim = _sim()
	sim.params.tower_slots = 5
	sim.params.tower_unlocked = [true, true, false, true, false, false]
	var bot: BotPlayer = BotPlayer.new()
	assert_int(bot.place_towers(sim)).is_equal(5)
	assert_int(bot.place_towers(sim)).is_equal(0)
	for index: int in sim.towers.count:
		assert_float(sim.towers.position(index).length()).is_less(sim.light)
		assert_int(sim.towers.type[index]).is_not_equal(TowerTypes.BEAM)
	var locked: NightParams = NightParams.new()
	for slot: int in 6:
		assert_int(bot.pick_type(locked, slot)).is_equal(TowerTypes.SPARK)


func test_bot_flares_in_a_crowd_pulses_and_sweeps_embers() -> void:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.pulse_unlocked = true
	var sim: NightSim = NightSim.new(params)
	var bot: BotPlayer = BotPlayer.new()
	var calm: NightInput = bot.decide(sim)
	assert_bool(calm.flare or calm.pulse or calm.cursor_active).is_false()
	for index: int in 8:
		sim.spawn_enemy(EnemyTypes.HULK, 50.0 + float(index), 20.0)
	sim.embers.drop(300.0, 40.0, 1.0)
	# The bot looks at the crowd a few times a second, like a person.
	var busy: NightInput
	for tick: int in 6:
		busy = bot.decide(sim)
	assert_bool(busy.flare).is_true()
	assert_bool(busy.pulse).is_true()
	assert_bool(busy.cursor_active).is_true()
	# The pointer aims the flare first; it sweeps embers again when the flare is out.
	assert_float(busy.cursor.length()).is_equal_approx(sim.light, 0.5)
	sim.oil = 0.0
	var dry: NightInput = bot.decide(sim)
	assert_bool(dry.flare).is_false()
	assert_vector(dry.cursor).is_equal(Vector2(300.0, 40.0))


func test_bot_points_the_flare_at_a_light_eater() -> void:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	var sim: NightSim = NightSim.new(params)
	for index: int in 8:
		sim.spawn_enemy(EnemyTypes.HULK, 50.0 + float(index), 20.0)
	sim.spawn_enemy(EnemyTypes.GLOOM, -140.0, 0.0)
	sim.step(_idle)
	var input: NightInput = BotPlayer.new().decide(sim)
	assert_bool(input.flare).is_true()
	assert_float(input.cursor.x).is_less(-100.0)


func test_moving_bot_follows_the_horde_and_the_static_one_stays() -> void:
	for style: int in [BotPlayer.Style.MOVING, BotPlayer.Style.STATIC]:
		var params: NightParams = NightParams.new()
		params.horde_mult = 0.0
		var sim: NightSim = NightSim.new(params)
		var bot: BotPlayer = BotPlayer.new()
		bot.style = style as BotPlayer.Style
		assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(-110.0, 0.0))).is_equal(0)
		for index: int in 4:
			sim.spawn_enemy(EnemyTypes.HULK, 200.0, float(index) * 5.0)
		assert_float(absf(bot.threat_angle(sim))).is_less(0.5)
		for tick: int in 120:
			sim.step(bot.decide(sim))
		var moved: bool = style == BotPlayer.Style.MOVING
		assert_bool(bot.moves > 0).is_equal(moved)
		assert_bool(sim.towers.position(0).x > 50.0).is_equal(moved)


func test_bot_shops_cheapest_first_and_keeps_to_one_oath() -> void:
	var bot: BotPlayer = BotPlayer.new()
	bot.oath = "ash"
	var progress: Progress = Progress.new()
	assert_str(bot.choose_purchase(progress, true)).is_empty()
	progress.embers = 30
	var bought: PackedStringArray = bot.shop(progress, true)
	assert_array(Array(bought)).is_equal(["ember_1", "pulse"])
	progress.embers = 10000000
	bot.shop(progress, false)
	assert_bool(progress.has_node("deep_flame")).is_false()
	assert_bool(progress.has_node("slot_5")).is_true()
	assert_array(progress.oaths()).contains_exactly([bot.oath])
	assert_str(bot.choose_purchase(progress, false)).is_empty()


func test_marching_bot_gives_one_order_for_all_posts() -> void:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.light_radius = 230.0
	params.tower_slots = 4
	var sim: NightSim = NightSim.new(params)
	var bot: BotPlayer = BotPlayer.new()
	assert_int(bot.style).is_equal(BotPlayer.Style.MARCHING)
	for angle: float in [2.6, 3.1, 3.7, 4.3]:
		sim.towers.place(sim, TowerTypes.SPARK, Vector2.RIGHT.rotated(angle) * 140.0)
	for index: int in 12:
		sim.spawn_enemy(EnemyTypes.HULK, 260.0, float(index) * 6.0 - 30.0)
	for tick: int in 90:
		sim.step(bot.decide(sim))
	assert_int(bot.marches).is_greater(0)
	assert_float(sim.towers.position(0).x).is_greater(40.0)


func test_bot_plays_a_night_and_progress_takes_it() -> void:
	var bot: BotPlayer = BotPlayer.new()
	var progress: Progress = Progress.new()
	var result: NightResult = bot.play_night(progress)
	assert_int(progress.nights).is_equal(1)
	assert_int(progress.embers).is_equal(result.embers)
	assert_int(progress.towers.size()).is_equal(1)
	assert_int(result.kills).is_greater(0)
	assert_int(result.peak_enemies).is_greater(0)
	assert_int(result.kills_by_type.size()).is_equal(EnemyTypes.COUNT)
