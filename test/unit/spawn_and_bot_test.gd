extends GdUnitTestSuite
## SpawnDirector, BotPlayer and NightSounds.

var _idle: NightInput = NightInput.new()


func _sim(depth: int = 0, final_night: bool = false) -> NightSim:
	var params: NightParams = NightParams.new()
	params.seed_value = 3
	params.depth = depth
	params.final_night = final_night
	params.flame_max = 1000000.0
	if final_night:
		params.duration = NightParams.LAST_NIGHT_SECONDS
	return NightSim.new(params, 1.0 / 30.0)


func test_rate_ramps_through_the_night_and_with_density() -> void:
	var params: NightParams = NightParams.new()
	assert_float(SpawnDirector.rate_at(params, 0.0)).is_equal(0.0)
	var early: float = SpawnDirector.rate_at(params, 5.0)
	var late: float = SpawnDirector.rate_at(params, 85.0)
	assert_float(early).is_greater(0.0)
	assert_float(late).is_greater(early * 3.0)
	params.horde_mult = 2.0
	assert_float(SpawnDirector.rate_at(params, 85.0)).is_equal_approx(late * 2.0, 0.001)


func test_types_arrive_with_depth_and_time() -> void:
	assert_bool(SpawnDirector.is_available(EnemyTypes.MITE, 0, 0.0)).is_true()
	assert_bool(SpawnDirector.is_available(EnemyTypes.SKITTER, 0, 5.0)).is_false()
	assert_bool(SpawnDirector.is_available(EnemyTypes.SKITTER, 0, 30.0)).is_true()
	assert_bool(SpawnDirector.is_available(EnemyTypes.GLOOM, 2, 80.0)).is_false()
	assert_bool(SpawnDirector.is_available(EnemyTypes.GLOOM, 3, 80.0)).is_true()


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


func test_deep_night_brings_every_type() -> void:
	var sim: NightSim = _sim(4)
	var seen: int = 0
	while not sim.over:
		sim.step(_idle)
		seen |= sim.ev_new_types
	assert_int(seen).is_equal((1 << EnemyTypes.COUNT) - 1)
	for pick: int in 200:
		var type: int = sim.director.pick_type(sim)
		assert_bool(SpawnDirector.is_available(type, 4, sim.time)).is_true()


func test_last_night_ends_with_one_great_wave() -> void:
	var sim: NightSim = _sim(Progress.LAST_NIGHT_DEPTH, true)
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
	sim.params.tower_unlocked = [true, true, false, true]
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
	var busy: NightInput = bot.decide(sim)
	assert_bool(busy.flare).is_true()
	assert_bool(busy.pulse).is_true()
	assert_bool(busy.cursor_active).is_true()
	assert_vector(busy.cursor).is_equal(Vector2(300.0, 40.0))
	sim.oil = 0.0
	assert_bool(bot.decide(sim).flare).is_false()


func test_bot_shops_cheapest_first_and_waits_with_the_dawn() -> void:
	var bot: BotPlayer = BotPlayer.new()
	var progress: Progress = Progress.new()
	assert_str(bot.choose_purchase(progress, true)).is_empty()
	progress.embers = 30
	var bought: PackedStringArray = bot.shop(progress, true)
	assert_array(Array(bought)).is_equal(["ember_1", "pulse"])
	progress.embers = 10000000
	bot.shop(progress, false)
	assert_bool(progress.has_node(SkillTree.DAWN)).is_false()
	assert_bool(progress.has_node("deep_flame")).is_false()
	assert_bool(progress.has_node("slot_5")).is_true()
	progress.depth = bot.dawn_depth
	assert_str(bot.choose_purchase(progress, false)).is_equal(SkillTree.DAWN)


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


func test_night_sounds_are_made_and_registered() -> void:
	var registered: Array[StringName] = []
	NightSounds.register_all(
		func(sound: StringName, stream: AudioStream) -> void:
			if stream != null:
				registered.append(sound)
	)
	assert_array(registered).is_equal(NightSounds.NAMES)
	for sound: StringName in NightSounds.NAMES:
		assert_int(NightSounds.make(sound).data.size()).is_greater(200)
	var music: AudioStreamWAV = NightSounds.music()
	assert_int(music.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
	assert_int(music.data.size()).is_greater(20000)
	var chord: AudioStreamWAV = SfxSynth.chord([220.0, 330.0], 0.2, 0.4, 0.05)
	assert_int(chord.data.size()).is_greater(1000)
	var again: AudioStreamWAV = SfxSynth.drone(1.0, [110.0], 0.3)
	assert_bool(SfxSynth.drone(1.0, [110.0], 0.3).data == again.data).is_true()
