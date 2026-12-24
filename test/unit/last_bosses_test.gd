extends GdUnitTestSuite
## WeaverBoss and VastBoss: what brings them down, and that nothing else does.

var _idle: NightInput = NightInput.new()


func _sim(place: int, boss: int) -> NightSim:
	var params: NightParams = NightParams.new()
	params.place = place
	params.boss = boss
	params.final_night = true
	params.horde_mult = 0.0
	params.light_radius = 230.0
	params.flame_max = 1000.0
	params.oil_max = 100000.0
	params.pulse_unlocked = true
	params.tower_slots = 6
	params.tower_unlocked.fill(true)
	params.seed_value = 4
	var sim: NightSim = NightSim.new(params)
	for angle: float in [0.4, 2.0, 3.6, 5.2]:
		sim.towers.place(sim, TowerTypes.BELL, Vector2.RIGHT.rotated(angle) * 150.0)
	while not sim.boss.is_awake():
		sim.step(_idle)
	return sim


func _until(sim: NightSim, mood: NightBoss.Mood) -> void:
	for tick: int in 60 * 40:
		if sim.boss.mood == mood:
			return
		sim.step(_idle)
	fail("the boss never came to that")


func test_the_weaver_ties_posts_and_they_fall_silent() -> void:
	var sim: NightSim = _sim(Places.WOOD, EnemyTypes.WEAVER)
	assert_bool(sim.boss is WeaverBoss).is_true()
	assert_int(sim.boss.kind()).is_equal(EnemyTypes.WEAVER)
	sim.boss.hurt(100.0)
	assert_float(sim.boss.hp).is_equal(sim.boss.hp_max)
	_until(sim, NightBoss.Mood.DIVE)
	var weaver: WeaverBoss = sim.boss
	assert_int(weaver.holding).is_equal(WeaverBoss.THREADS)
	sim.step(_idle)
	for index: int in sim.towers.count:
		assert_bool(sim.towers.is_awake(sim, index)).is_false()
		assert_int(sim.towers.active[index]).is_equal(0)


func test_posts_that_walk_tear_the_threads_and_it_falls() -> void:
	var sim: NightSim = _sim(Places.WOOD, EnemyTypes.WEAVER)
	_until(sim, NightBoss.Mood.DIVE)
	for index: int in sim.towers.count:
		assert_int(sim.boss.mood).is_equal(NightBoss.Mood.DIVE)
		var at: Vector2 = sim.towers.position(index).rotated(0.4)
		assert_bool(sim.towers.move(sim, index, at)).is_true()
		sim.step(_idle)
	assert_int(sim.boss.mood).is_equal(NightBoss.Mood.BARE)
	assert_int(sim.boss.bites).is_equal(0)
	sim.boss.hurt(50.0)
	assert_float(sim.boss.hp).is_less(sim.boss.hp_max)


func test_the_weaver_bites_when_the_threads_hold() -> void:
	var sim: NightSim = _sim(Places.WOOD, EnemyTypes.WEAVER)
	var flame: float = sim.flame
	_until(sim, NightBoss.Mood.DIVE)
	_until(sim, NightBoss.Mood.CIRCLE)
	assert_int(sim.boss.bites).is_equal(1)
	assert_float(sim.flame).is_less(flame)
	for index: int in sim.towers.count:
		assert_int(sim.towers.tied[index]).is_equal(0)


func test_a_march_tears_every_thread_at_once() -> void:
	var sim: NightSim = _sim(Places.WOOD, EnemyTypes.WEAVER)
	_until(sim, NightBoss.Mood.DIVE)
	sim.towers.march_wait = 0.0
	var order: NightInput = NightInput.new()
	order.march = true
	order.cursor_active = true
	order.cursor = sim.boss.position()
	sim.step(order)
	sim.step(_idle)
	assert_int(sim.boss.mood).is_equal(NightBoss.Mood.BARE)


func test_the_night_breathes_the_light_in_and_chokes_on_a_late_backdraft() -> void:
	var sim: NightSim = _sim(Places.HILL, EnemyTypes.NIGHT)
	assert_bool(sim.boss is VastBoss).is_true()
	assert_int(sim.boss.kind()).is_equal(EnemyTypes.NIGHT)
	_until(sim, NightBoss.Mood.DIVE)
	var before: float = sim.light
	while not sim.boss.wants_pulse():
		sim.step(_idle)
	assert_float(sim.light).is_less(before * 0.85)
	assert_bool(sim.boss.saves_pulse()).is_true()
	sim.boss.hurt(50.0)
	assert_float(sim.boss.hp).is_equal(sim.boss.hp_max)
	_pulse(sim)
	assert_int(sim.boss.mood).is_equal(NightBoss.Mood.BARE)
	assert_float(sim.boss.stolen).is_equal(0.0)
	sim.boss.hurt(50.0)
	assert_float(sim.boss.hp).is_less(sim.boss.hp_max)


func test_a_backdraft_that_comes_too_early_is_wasted() -> void:
	var sim: NightSim = _sim(Places.HILL, EnemyTypes.NIGHT)
	var flame: float = sim.flame
	_until(sim, NightBoss.Mood.DIVE)
	_pulse(sim)
	assert_int(sim.boss.mood).is_equal(NightBoss.Mood.DIVE)
	_until(sim, NightBoss.Mood.CIRCLE)
	assert_int(sim.boss.bites).is_equal(1)
	assert_float(sim.flame).is_less(flame)
	sim.step(_idle)
	assert_float(sim.boss.stolen).is_equal(VastBoss.KEPT)


func _pulse(sim: NightSim) -> void:
	sim.pulse_wait = 0.0
	var input: NightInput = NightInput.new()
	input.pulse = true
	sim.step(input)
	sim.step(_idle)


func test_the_bot_saves_its_backdraft_for_the_night() -> void:
	var sim: NightSim = _sim(Places.HILL, EnemyTypes.NIGHT)
	var bot: BotPlayer = BotPlayer.new()
	bot.place_towers(sim)
	for tick: int in 60 * 40:
		sim.step(bot.decide(sim))
		if sim.boss.mood == NightBoss.Mood.BARE:
			return
	fail("the bot never made the night choke")


func test_every_new_moment_has_a_hint_beside_it() -> void:
	var hints: NightHints = NightHints.new()
	var progress: Progress = Progress.new()
	var weaver: NightSim = _sim(Places.WOOD, EnemyTypes.WEAVER)
	_expect(hints, weaver, progress, &"TUTORIAL_WEAVER")
	_until(weaver, NightBoss.Mood.DIVE)
	_expect(hints, weaver, progress, &"TUTORIAL_WEAVER_TIED")
	var night: NightSim = _sim(Places.HILL, EnemyTypes.NIGHT)
	_expect(hints, night, progress, &"TUTORIAL_NIGHT")
	_until(night, NightBoss.Mood.DIVE)
	_expect(hints, night, progress, &"TUTORIAL_NIGHT_WAIT")
	while not night.boss.wants_pulse():
		night.step(_idle)
	_expect(hints, night, progress, &"TUTORIAL_NIGHT_NOW")
	# This one is about the button, so it stands at the lantern and not at the boss.
	assert_vector(Vector2(hints.target(night).x, hints.target(night).y)).is_equal(Vector2.ZERO)
	_pulse(night)
	_expect(hints, night, progress, &"TUTORIAL_BOSS_BARE")


func _expect(hints: NightHints, sim: NightSim, progress: Progress, key: StringName) -> void:
	var text: String = hints.pick(sim, progress, false, false)
	assert_str(String(hints.shown)).is_equal(String(key))
	assert_str(text).is_not_empty()
	assert_bool(text.begins_with("TUTORIAL")).is_false()


func test_the_last_two_bosses_leave_the_flare_to_the_horde() -> void:
	# The moth and the stag are fought with the flare, so a player saves oil for them.
	assert_bool(NightBoss.new().saves_flare()).is_true()
	assert_bool(StagBoss.new().saves_flare()).is_true()
	assert_bool(WeaverBoss.new().saves_flare()).is_false()
	assert_bool(VastBoss.new().saves_flare()).is_false()


func test_a_wounded_boss_bleeds_embers_and_they_burn_it_with_the_oath_of_ash() -> void:
	var left: PackedFloat32Array = PackedFloat32Array()
	for ash: float in [0.0, 0.44]:
		var sim: NightSim = _sim(Places.HILL, EnemyTypes.NIGHT)
		sim.params.ember_burn = ash
		while not sim.boss.wants_pulse():
			sim.step(_idle)
		_pulse(sim)
		assert_int(sim.boss.mood).is_equal(NightBoss.Mood.BARE)
		var before: int = sim.embers.count
		sim.boss.hurt(sim.boss.hp_max * 0.1)
		sim.step(_idle)
		assert_int(sim.embers.count).is_greater_equal(before + 8)
		left.append(sim.boss.hp / sim.boss.hp_max)
	assert_float(left[1]).is_less(left[0] - 0.02)


func test_embers_burn_hotter_in_the_deepest_nights() -> void:
	assert_float(NightEmbers.hot(NightEmbers.HOT_DEPTH)).is_equal(1.0)
	assert_float(NightEmbers.hot(NightEmbers.HOT_DEPTH + 5)).is_greater(2.0)
	# Before the wood nothing of the late heat is felt, on the last hill all of it.
	assert_float(NightEmbers.hot(NightEmbers.HOT_LATE)).is_equal_approx(2.8, 0.001)
	assert_float(NightEmbers.hot(NightEmbers.HOT_LATE + 4)).is_greater(6.5)
	assert_float(NightEmbers.hot(60, true)).is_equal_approx(3.7, 0.001)


func test_the_burning_cone_burns_a_bare_boss_it_points_at() -> void:
	var sim: NightSim = _sim(Places.HILL, EnemyTypes.NIGHT)
	sim.params.cone_burn = 2.0
	while not sim.boss.wants_pulse():
		sim.step(_idle)
	_pulse(sim)
	var input: NightInput = NightInput.new()
	input.flare = true
	input.cursor_active = true
	var before: float = sim.boss.hp
	input.cursor = -sim.boss.position()
	_run(sim, input, 0.4)
	assert_float(sim.boss.hp).is_equal(before)
	input.cursor = sim.boss.position()
	_run(sim, input, 0.4)
	assert_float(sim.boss.hp).is_less(before)


func _run(sim: NightSim, input: NightInput, seconds: float) -> void:
	for tick: int in int(seconds / sim.dt):
		sim.oil = sim.params.oil_max
		sim.step(input)
