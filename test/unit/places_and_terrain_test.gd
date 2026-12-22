extends GdUnitTestSuite
## Places, Terrain, NightModifiers and the grid: what makes one night unlike another.

var _idle: NightInput = NightInput.new()


func _sim(place: int, change: Callable = Callable()) -> NightSim:
	var params: NightParams = NightParams.new()
	params.place = place
	params.horde_mult = 0.0
	params.light_radius = 220.0
	params.oil_max = 400.0
	params.tower_slots = 6
	params.tower_unlocked.fill(true)
	if change.is_valid():
		change.call(params)
	return NightSim.new(params)


func _flare(at: Vector2) -> NightInput:
	var input: NightInput = NightInput.new()
	input.cursor = at
	input.cursor_active = true
	input.flare = true
	return input


func test_place_tables_have_one_row_per_place() -> void:
	for table: Variant in [
		Places.IDS,
		Places.NAME_KEYS,
		Places.RULE_KEYS,
		Places.DAWN_KEYS,
		Places.BASE_DEPTH,
		Places.NIGHTS_TO_DAWN,
		Places.LAST_DEPTH,
		Places.HORDE,
		Places.FLANK,
		Places.BOSS,
		Places.SIGHT,
		Places.MAP_AT,
	]:
		assert_int(len(table)).is_equal(Places.COUNT)
	assert_bool(Places.is_valid(Places.NONE)).is_false()
	assert_bool(Places.is_valid(Places.COUNT)).is_false()
	assert_bool(Places.in_demo(Places.FEN)).is_true()
	assert_bool(Places.in_demo(Places.BRIDGE)).is_false()


func test_a_stone_throws_a_shadow_where_posts_sleep() -> void:
	var sim: NightSim = _sim(Places.STONES)
	for tick: int in 60:
		sim.step(_idle)
	var stone: Vector3 = Places.STONES_AT[0]
	var at: Vector2 = Vector2(stone.x, stone.y)
	var behind: Vector2 = at.normalized() * 205.0
	var open: Vector2 = Vector2.UP.rotated(PI) * 205.0
	assert_bool(sim.is_point_lit(behind.x, behind.y)).is_false()
	assert_bool(sim.is_point_lit(open.x, open.y)).is_true()
	assert_bool(sim.towers.can_place(sim, TowerTypes.SPARK, at)).is_false()


func test_a_flare_kindles_a_stone_and_it_goes_out_again() -> void:
	var sim: NightSim = _sim(Places.STONES)
	var stone: Vector3 = Places.STONES_AT[0]
	var at: Vector2 = Vector2(stone.x, stone.y)
	var behind: Vector2 = at + at.normalized() * 60.0
	var kindled: bool = false
	for tick: int in 80:
		sim.step(_flare(at))
		kindled = kindled or not sim.terrain.ev_kindled.is_empty()
	assert_bool(kindled).is_true()
	assert_int(sim.terrain.lamps).is_equal(1)
	assert_bool(sim.terrain.lamp_lit(behind.x, behind.y)).is_true()
	assert_bool(sim.is_point_lit(behind.x, behind.y)).is_true()
	for tick: int in int(Terrain.KINDLED_SECONDS * 60.0) + 30:
		sim.step(_idle)
	assert_int(sim.terrain.lamps).is_equal(0)
	assert_bool(sim.is_point_lit(behind.x, behind.y)).is_false()


func test_nightmares_walk_around_a_stone() -> void:
	var sim: NightSim = _sim(Places.STONES)
	var stone: Vector3 = Places.STONES_AT[0]
	var at: Vector2 = Vector2(stone.x, stone.y)
	var start: Vector2 = at.normalized() * 260.0
	sim.spawn_enemy(EnemyTypes.HULK, start.x, start.y)
	sim.e_hp[0] = 1000000.0
	var nearest: float = INF
	for tick: int in 900:
		sim.step(_idle)
		if sim.e_count == 0 or sim.e_dist[0] < 60.0:
			break
		nearest = minf(nearest, Vector2(sim.e_x[0], sim.e_y[0]).distance_to(at))
	assert_float(nearest).is_greater(stone.z * 0.8)
	assert_float(sim.e_dist[0] if sim.e_count > 0 else 0.0).is_less(80.0)


func test_water_stretches_the_light_and_slows_and_carries_no_post() -> void:
	var sim: NightSim = _sim(Places.FEN)
	var pool: Vector3 = Places.POOLS_AT[0]
	var at: Vector2 = Vector2(pool.x, pool.y)
	for tick: int in 60:
		sim.step(_idle)
	assert_float(sim.shape_at(at.angle())).is_greater(sim.shape_at(-1.2) * 1.15)
	assert_bool(sim.terrain.is_water(at.x, at.y)).is_true()
	assert_bool(sim.terrain.is_water(0.0, 0.0)).is_false()
	assert_bool(sim.terrain.can_stand(at)).is_false()
	var dry: Vector2 = Vector2.RIGHT.rotated(-1.2) * at.length()
	sim.spawn_enemy(EnemyTypes.HULK, at.x, at.y)
	sim.spawn_enemy(EnemyTypes.HULK, dry.x, dry.y)
	sim.e_speed[1] = sim.e_speed[0]
	for tick: int in 60:
		sim.step(_idle)
	var waded: float = at.length() - sim.e_dist[0]
	var walked: float = dry.length() - sim.e_dist[1]
	assert_float(waded).is_less(walked * 0.8)


func test_a_flare_at_water_is_thrown_back() -> void:
	var sim: NightSim = _sim(Places.FEN)
	var pool: Vector3 = Places.POOLS_AT[0]
	var at: Vector2 = Vector2(pool.x, pool.y)
	var before: float = sim.shape_at(at.angle() + PI) * sim.light
	for tick: int in 60:
		sim.step(_flare(at))
	assert_float(sim.mirror).is_equal(Terrain.MIRROR)
	assert_float(sim.shape_at(at.angle() + PI) * sim.light).is_greater(before * 1.2)
	for tick: int in 30:
		sim.step(_flare(Vector2.RIGHT.rotated(-1.2) * 200.0))
	assert_float(sim.mirror).is_equal(0.0)


func test_the_bridge_has_two_ends_and_planks_that_throw_off() -> void:
	var sim: NightSim = _sim(Places.BRIDGE)
	for tick: int in 10:
		sim.step(_idle)
	for angle: float in [0.4, 2.0, -1.4, -2.8]:
		var at: Vector2 = sim.terrain.spawn_point(angle, 500.0, 0.5, false)
		assert_float(absf(at.y)).is_less(Places.DECK_HALF)
		assert_float(absf(at.x)).is_equal(500.0)
		assert_bool(sim.terrain.snap(angle) in [Terrain.EAST, Terrain.WEST]).is_true()
	assert_bool(sim.terrain.can_stand(Vector2(0.0, 120.0))).is_false()
	assert_bool(sim.terrain.can_stand(Vector2(110.0, 20.0))).is_true()
	var plank: float = (Places.PLANKS_EAST.x + Places.PLANKS_EAST.y) * 0.5
	assert_bool(sim.terrain.on_planks(plank, 0.0)).is_true()
	assert_bool(sim.terrain.can_stand(Vector2(plank, 0.0))).is_false()
	sim.spawn_enemy(EnemyTypes.HULK, plank, 0.0)
	sim.spawn_enemy(EnemyTypes.HULK, 150.0, 0.0)
	sim.throw_back(500.0, 1.0)
	sim.step(_idle)
	assert_int(sim.e_count).is_equal(1)


func test_every_twist_changes_the_rules_and_pays() -> void:
	for id: String in NightModifiers.IDS:
		var plain: NightParams = NightParams.new()
		var params: NightParams = NightParams.new()
		assert_bool(NightModifiers.has(id)).is_true()
		assert_bool(NightModifiers.apply(params, id)).is_true()
		assert_str(params.modifier).is_equal(id)
		assert_float(params.ember_mult).is_equal_approx(1.0 + NightModifiers.reward(id), 0.001)
		assert_float(NightModifiers.reward(id)).is_between(0.2, 0.6)
		assert_str(NightModifiers.icon(id)).is_not_empty()
		assert_str(plain.modifier).is_empty()
		for locale: String in ["en", "sk"]:
			var texts: Translation = TranslationServer.get_translation_object(locale)
			assert_str(texts.get_message(NightModifiers.name_key(id))).is_not_empty()
			assert_str(texts.get_message(NightModifiers.desc_key(id))).is_not_empty()
	assert_bool(NightModifiers.apply(NightParams.new(), "nothing")).is_false()


func test_two_different_twists_are_offered_and_never_the_last_one() -> void:
	var seen: Dictionary[String, bool] = {}
	for seed_value: int in 60:
		var offer: PackedStringArray = NightModifiers.offer(seed_value, NightModifiers.ROOTED)
		assert_int(offer.size()).is_equal(2)
		assert_str(offer[0]).is_not_equal(offer[1])
		assert_bool(offer.has(NightModifiers.ROOTED)).is_false()
		assert_bool(offer == NightModifiers.offer(seed_value, NightModifiers.ROOTED)).is_true()
		for id: String in offer:
			seen[id] = true
	# Before the bridge only the first six are offered.
	assert_int(seen.size()).is_equal(NightModifiers.FIRST_LATE - 1)
	seen.clear()
	for seed_value: int in 120:
		for id: String in NightModifiers.offer(seed_value, "", Places.MILL):
			seen[id] = true
	assert_bool(seen.has(NightModifiers.ROOTED)).is_false()
	assert_int(seen.size()).is_equal(NightModifiers.IDS.size() - 1)


func test_rooted_posts_stay_where_they_are() -> void:
	var rooted: Callable = func(params: NightParams) -> void: params.rooted = true
	var sim: NightSim = _sim(Places.NONE, rooted)
	for x: float in [-150.0, 150.0]:
		assert_int(sim.towers.place(sim, TowerTypes.SPARK, Vector2(x, 0.0))).is_greater_equal(0)
	assert_bool(sim.towers.move(sim, 0, Vector2(0.0, 150.0))).is_false()
	assert_bool(sim.towers.can_march(sim)).is_false()
	assert_bool(sim.towers.march(sim, 0.0)).is_false()


func test_enemy_grid_finds_the_same_as_a_full_search() -> void:
	var sim: NightSim = _sim(Places.NONE)
	var rng: SimRng = SimRng.new(5)
	for index: int in 300:
		var at: Vector2 = Vector2(rng.range_float(-400.0, 400.0), rng.range_float(-400.0, 400.0))
		sim.spawn_enemy(EnemyTypes.HULK, at.x, at.y)
	var grid: EnemyGrid = EnemyGrid.new()
	sim.ticks = 1
	grid.build(sim)
	var found: int = 0
	for cell: int in EnemyGrid.SIDE * EnemyGrid.SIDE:
		var index: int = grid.first(cell)
		while index >= 0:
			assert_int(grid.cell_of(sim.e_x[index], sim.e_y[index])).is_equal(cell)
			found += 1
			index = grid.next(index)
	assert_int(found).is_equal(300)


## Nightmares come, fall and are searched for within one tick. The grid has to know all of it.
func test_enemy_grid_gathers_the_same_as_a_full_search_while_they_come_and_fall() -> void:
	var sim: NightSim = _sim(Places.NONE)
	var rng: SimRng = SimRng.new(9)
	sim.ticks = 1
	sim.grid.build(sim)
	for round_now: int in 60:
		for index: int in 8:
			var far: float = 1300.0 if index == 0 else 420.0
			sim.spawn_enemy(EnemyTypes.MITE, rng.range_float(-far, far), rng.range_float(-far, far))
		for index: int in 3:
			sim.e_hp[rng.range_int(0, sim.e_count - 1)] = 0.0
		sim._reap()
		var at: Vector2 = Vector2(rng.range_float(-400.0, 400.0), rng.range_float(-400.0, 400.0))
		var reach: float = rng.range_float(20.0, 320.0)
		var near: Dictionary[int, bool] = _found(
			sim, sim.grid.gather(sim, at.x, at.y, reach, reach * reach)
		)
		var way: Vector2 = Vector2.RIGHT.rotated(rng.range_float(0.0, TAU))
		var line: Dictionary[int, bool] = _found(
			sim, sim.grid.gather_line(sim, at, way, reach, 40.0)
		)
		for enemy: int in sim.e_count:
			var off: Vector2 = Vector2(sim.e_x[enemy], sim.e_y[enemy]) - at
			assert_bool(near.has(enemy)).is_equal(off.length_squared() <= reach * reach)
			var along: float = off.dot(way)
			if along >= 0.0 and along <= reach and absf(off.cross(way)) <= 40.0:
				assert_bool(line.has(enemy)).is_true()
		assert_int(sim.grid.gather_all(sim)).is_equal(sim.e_count)


## What the grid found, and nothing twice.
func _found(sim: NightSim, count: int) -> Dictionary[int, bool]:
	var all: Dictionary[int, bool] = {}
	for at: int in count:
		all[sim.grid.found[at]] = true
	assert_int(all.size()).is_equal(count)
	return all


func test_posts_see_less_far_in_the_mist() -> void:
	var open: NightSim = _sim(Places.NONE)
	var mist: NightSim = _sim(Places.FEN)
	assert_float(NightTowers.reach_of(mist, TowerTypes.BEAM)).is_equal_approx(
		NightTowers.reach_of(open, TowerTypes.BEAM) * Places.SIGHT[Places.FEN], 0.001
	)


func test_the_draught_of_the_gorge_darkens_the_empty_end() -> void:
	var sim: NightSim = _sim(Places.BRIDGE)
	for side: float in [1.0, -1.0]:
		var front: float = 0.0 if side > 0.0 else PI
		for tick: int in 300:
			# The horde presses one end.
			sim.spawn_enemy(EnemyTypes.MITE, side * sim.light * 1.4, 0.0)
			sim.flame = sim.params.flame_max
			sim.step(NightInput.new())
		assert_float(sim.shape_at(front)).is_greater(1.3)
		# A post of a ring stands further out than the light reaches at the empty end.
		assert_float(sim.shape_at(front + PI)).is_less(TowerTypes.GLARE)
		sim.e_count = 0
