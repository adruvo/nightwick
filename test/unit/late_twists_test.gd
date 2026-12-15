extends GdUnitTestSuite
## The six late twists of NightModifiers: each changes what the hands do in a night.

var _idle: NightInput = NightInput.new()


func _sim(twist: String, change: Callable = Callable()) -> NightSim:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.light_radius = 220.0
	params.duration = 600.0
	if not twist.is_empty():
		assert_bool(NightModifiers.apply(params, twist)).is_true()
	if change.is_valid():
		change.call(params)
	return NightSim.new(params, 1.0 / 30.0)


func _run(sim: NightSim, seconds: float, input: NightInput = _idle) -> void:
	for tick: int in int(seconds / sim.dt):
		sim.step(input)


func test_twelve_twists_and_each_argues_with_an_oath() -> void:
	assert_int(NightModifiers.IDS.size()).is_equal(12)
	var asked: Dictionary[String, int] = {}
	for id: String in NightModifiers.IDS:
		var oath: String = NightModifiers.argues(id)
		assert_bool(SkillTree.OATHS.has(oath)).is_true()
		asked[oath] = asked.get(oath, 0) + 1
	for oath: String in SkillTree.OATHS:
		assert_int(asked.get(oath, 0)).is_greater_equal(3)
	assert_str(NightModifiers.argues("nothing")).is_empty()


func test_every_late_twist_is_met_on_the_way_back() -> void:
	var met: Dictionary[String, bool] = {}
	for place: int in Places.COUNT:
		for oath: String in SkillTree.OATHS:
			met[WayBack.twist(place, oath)] = true
	for id: String in NightModifiers.IDS:
		if id != NightModifiers.ROOTED:
			assert_bool(met.has(id)).override_failure_message(id).is_true()


func test_still_air_leaves_embers_lying_until_the_pointer_lifts_them() -> void:
	var plain: NightSim = _sim("", func(params: NightParams) -> void: params.auto_collect = true)
	var still: NightSim = _sim(NightModifiers.STILL_AIR)
	still.params.auto_collect = true
	for sim: NightSim in [plain, still]:
		sim.embers.drop(100.0, 0.0, 1.0)
		_run(sim, 1.0)
	assert_float(plain.embers.bank).is_greater(0.0)
	assert_float(still.embers.bank).is_equal(0.0)
	assert_float(still.embers.x[0]).is_equal(100.0)
	var sweep: NightInput = NightInput.new()
	sweep.cursor = Vector2(100.0, 0.0)
	sweep.cursor_active = true
	_run(still, 1.0, sweep)
	assert_float(still.embers.bank).is_greater(0.0)


func test_still_air_lets_unswept_embers_fade() -> void:
	var still: NightSim = _sim(NightModifiers.STILL_AIR)
	still.embers.drop(100.0, 0.0, 1.0)
	_run(still, NightEmbers.LIFETIME + 0.5)
	assert_int(still.embers.expired).is_equal(1)
	assert_float(still.embers.bank).is_equal(0.0)


func test_a_dry_well_gives_oil_only_for_kills() -> void:
	var sim: NightSim = _sim(NightModifiers.DRY_WELL)
	sim.oil = 20.0
	_run(sim, 2.0)
	assert_float(sim.oil).is_equal(20.0)
	for index: int in 5:
		var who: int = sim.spawn_enemy(EnemyTypes.MITE, 300.0, float(index) * 20.0)
		sim.damage(who, 100.0)
	sim.step(_idle)
	assert_float(sim.oil).is_equal_approx(20.0 + 5.0 * NightModifiers.WELL_OIL, 0.01)


func test_a_restless_dark_turns_twice_as_often() -> void:
	var plain: NightSim = _sim("")
	var restless: NightSim = _sim(NightModifiers.RESTLESS)
	_run(plain, 60.0)
	_run(restless, 60.0)
	assert_int(restless.director.fronts).is_greater_equal(plain.director.fronts * 2 - 1)
	assert_int(restless.director.fronts).is_greater(plain.director.fronts + 1)


func test_the_eclipse_eats_the_light_on_time_and_is_seen_coming() -> void:
	var sim: NightSim = _sim(NightModifiers.ECLIPSE)
	var warned: bool = false
	while sim.time < NightTwists.ECLIPSE_FIRST - 0.1:
		sim.step(_idle)
		warned = warned or sim.twists.eclipse_warning
	assert_bool(warned).is_true()
	var full: float = sim.light
	_run(sim, 3.0)
	assert_bool(sim.twists.eclipsed).is_true()
	assert_float(sim.light).is_less(full * (1.0 - NightModifiers.ECLIPSE_DARK * 0.8))
	_run(sim, NightTwists.ECLIPSE_SECONDS)
	assert_bool(sim.twists.eclipsed).is_false()
	_run(sim, 2.0)
	assert_float(sim.light).is_greater(full * 0.9)
	var plain: NightSim = _sim("")
	_run(plain, NightTwists.ECLIPSE_FIRST + 2.0)
	assert_bool(plain.twists.eclipsed).is_false()


func test_a_post_at_the_edge_sleeps_while_the_moon_covers_the_flame() -> void:
	var slots: Callable = func(params: NightParams) -> void: params.tower_slots = 2
	var sim: NightSim = _sim(NightModifiers.ECLIPSE, slots)
	var edge: Vector2 = Vector2(sim.light * 0.92, 0.0)
	assert_int(sim.towers.place(sim, TowerTypes.SPARK, edge)).is_greater_equal(0)
	assert_bool(sim.is_point_lit(edge.x, edge.y)).is_true()
	_run(sim, NightTwists.ECLIPSE_FIRST + 2.0)
	assert_bool(sim.is_point_lit(edge.x, edge.y)).is_false()


func test_a_hungry_flame_eats_itself_but_embers_feed_it() -> void:
	var sim: NightSim = _sim(NightModifiers.HUNGRY)
	var full: float = sim.flame
	_run(sim, 20.0)
	assert_float(sim.flame).is_equal_approx(full - 20.0 * NightModifiers.HUNGER, 0.05)
	_run(sim, 200.0)
	assert_float(sim.flame).is_equal(1.0)
	assert_bool(sim.over).is_false()
	for index: int in 20:
		sim.embers.drop(10.0, 0.0, 1.0)
	sim.step(_idle)
	assert_float(sim.flame).is_greater(1.0 + 19.0 * NightModifiers.HUNGER_FEED * 0.9)


func test_the_tide_swells_and_ebbs_but_carries_no_more_than_a_plain_night() -> void:
	var params: NightParams = NightParams.new()
	NightModifiers.apply(params, NightModifiers.TIDES)
	var plain: NightParams = NightParams.new()
	plain.duration = params.duration
	var high: float = SpawnDirector.rate_at(params, 4.0)
	var low: float = SpawnDirector.rate_at(params, 13.0)
	assert_bool(SpawnDirector.is_high_tide(4.0)).is_true()
	assert_bool(SpawnDirector.is_high_tide(13.0)).is_false()
	assert_float(high).is_greater(low * 5.0)
	var tide_total: float = 0.0
	var plain_total: float = 0.0
	for tenth: int in int(params.duration * 10.0):
		var time: float = float(tenth) * 0.1
		tide_total += SpawnDirector.rate_at(params, time)
		plain_total += SpawnDirector.rate_at(plain, time)
	assert_float(tide_total).is_between(plain_total * 0.85, plain_total * 1.2)
	assert_float(SpawnDirector.tide_at(plain, 4.0)).is_equal(1.0)
