extends GdUnitTestSuite
## StagBoss: nothing hurts it until there is light inside.


func _sim() -> NightSim:
	var params: NightParams = NightParams.new()
	params.place = Places.ICE
	params.boss = EnemyTypes.STAG
	params.final_night = true
	params.horde_mult = 0.0
	params.light_radius = 230.0
	params.flame_max = 1000.0
	params.oil_max = 100000.0
	params.seed_value = 4
	var sim: NightSim = NightSim.new(params)
	while not sim.boss.is_awake():
		sim.step(NightInput.new())
	return sim


func _flare(at: Vector2) -> NightInput:
	var input: NightInput = NightInput.new()
	input.cursor = at
	input.cursor_active = true
	input.flare = true
	return input


func test_the_stag_comes_to_the_ice() -> void:
	var sim: NightSim = _sim()
	assert_bool(sim.boss is StagBoss).is_true()
	assert_int(sim.boss.kind()).is_equal(EnemyTypes.STAG)
	assert_int(sim.alive[EnemyTypes.STAG]).is_equal(1)


func test_light_does_nothing_while_it_prowls() -> void:
	var sim: NightSim = _sim()
	for tick: int in 120:
		assert_bool(sim.boss.wants_flare()).is_false()
		sim.step(_flare(sim.boss.position()))
	assert_float(sim.boss.shroud).is_equal(1.0)
	sim.boss.hurt(100.0)
	assert_float(sim.boss.hp).is_equal(sim.boss.hp_max)


func test_a_flare_into_the_charge_fills_it_and_it_stands_dazzled() -> void:
	var sim: NightSim = _sim()
	while not sim.boss.wants_flare():
		sim.step(NightInput.new())
	for tick: int in 180:
		sim.step(_flare(sim.boss.position()))
		if sim.boss.mood == NightBoss.Mood.BARE:
			break
	var stag: StagBoss = sim.boss
	assert_int(stag.mood).is_equal(NightBoss.Mood.BARE)
	assert_bool(stag.pinned).is_true()
	assert_float(stag.stolen).is_equal(0.0)
	assert_int(stag.bites).is_equal(0)
	var stands: float = stag.angle
	stag.hurt(50.0)
	assert_float(stag.hp).is_less(stag.hp_max)
	sim.step(NightInput.new())
	assert_float(stag.angle).is_equal(stands)


func test_without_the_flare_it_carries_light_away_and_gives_it_back() -> void:
	var sim: NightSim = _sim()
	var flame: float = sim.flame
	while sim.boss.stolen <= 0.0:
		sim.step(NightInput.new())
	assert_float(sim.flame).is_less(flame)
	var stag: StagBoss = sim.boss
	assert_bool(stag.pinned).is_false()
	for tick: int in 120:
		sim.step(NightInput.new())
	assert_float(sim.light).is_less(sim.params.light_radius * (1.02 - StagBoss.STOLEN))
	# The thief has light inside, so it can be hit while it runs.
	stag.hurt(50.0)
	assert_float(stag.hp).is_less(stag.hp_max)
	for tick: int in int(StagBoss.CARRY_SECONDS * 60.0) + 120:
		sim.step(NightInput.new())
	assert_float(stag.stolen).is_equal(0.0)
	assert_float(sim.light).is_greater(sim.params.light_radius * 0.97)
