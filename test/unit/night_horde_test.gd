extends GdUnitTestSuite
## NightHorde: how nightmares walk and how often they look around, and StyleDuel that
## compares hands.


func _sim() -> NightSim:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	return NightSim.new(params)


func test_every_nightmare_walks_every_tick() -> void:
	var sim: NightSim = _sim()
	for index: int in 9:
		sim.spawn_enemy(EnemyTypes.MITE, 400.0, float(index) * 20.0)
	var before: PackedFloat32Array = sim.e_dist.slice(0, 9)
	sim.step(NightInput.new())
	for index: int in 9:
		assert_float(sim.e_dist[index]).is_less(before[index])
		var away: float = Vector2(sim.e_x[index], sim.e_y[index]).length()
		assert_float(sim.e_dist[index]).is_equal_approx(away, 0.01)


func test_everybody_notices_the_light_within_a_few_ticks() -> void:
	var sim: NightSim = _sim()
	for index: int in 9:
		var at: Vector2 = Vector2.RIGHT.rotated(float(index) * 0.6) * (sim.light + 30.0)
		sim.spawn_enemy(EnemyTypes.SKITTER, at.x, at.y)
	assert_int(sim.lit_count()).is_equal(0)
	var dark: int = 0
	for tick: int in 60:
		sim.step(NightInput.new())
		for index: int in sim.e_count:
			var lit: bool = sim.is_point_lit(sim.e_x[index], sim.e_y[index])
			if lit and not sim.is_lit(index):
				dark += 1
	# Late by at most one round of looks.
	assert_int(dark).is_less_equal(9 * NightHorde.LOOK_EVERY)
	assert_int(sim.lit_count()).is_equal(9)


func test_duel_keeps_every_place_and_style_apart() -> void:
	var duel: StyleDuel = StyleDuel.new()
	duel.nights[Places.FEN] = 4
	duel.wins[StyleDuel.slot(Places.FEN, BotPlayer.Style.MOVING)] = 3
	var other: StyleDuel = StyleDuel.new()
	other.wins[StyleDuel.slot(Places.STONES, BotPlayer.Style.MOVING)] = 2
	duel.take(other)
	assert_int(duel.won(BotPlayer.Style.MOVING, Places.FEN)).is_equal(3)
	assert_int(duel.won(BotPlayer.Style.MOVING)).is_equal(5)
	assert_int(duel.won(BotPlayer.Style.STATIC)).is_equal(0)
	assert_str(duel.report()).contains("fen, 4 nights")


## A phone moves fewer bodies, but the horde is the same: as many are counted, as much light
## is bitten off and as many embers fall.
func test_packs_keep_the_horde_as_strong() -> void:
	var kills: PackedInt32Array = []
	var dropped: PackedFloat32Array = []
	var bitten: PackedFloat32Array = []
	for size: int in [1, 3]:
		var params: NightParams = NightParams.new()
		params.flame_max = 1000.0
		var sim: NightSim = NightSim.new(params)
		for group: int in 3 / size:
			var dies: int = sim.spawn_enemy(EnemyTypes.BROOD, 100.0, 0.0)
			var bites: int = sim.spawn_enemy(EnemyTypes.HULK, 27.0, 0.0)
			if size > 1:
				sim.pack(dies, size)
				sim.pack(bites, size)
			sim.e_hp[dies] = 0.0
			sim.any_fell = true
		var before: float = sim.flame
		for tick: int in 30:
			sim.step(NightInput.new())
		kills.append(sim.kills)
		bitten.append(before - sim.flame)
		dropped.append(float(sim.embers.count))
	assert_int(kills[1]).is_equal(kills[0])
	assert_float(bitten[1]).is_equal_approx(bitten[0], 0.001)
	assert_float(bitten[0]).is_greater(0.0)
	assert_float(dropped[1]).is_equal(dropped[0])


func test_the_stream_comes_in_packs_only_where_it_is_asked_for() -> void:
	var params: NightParams = NightParams.new()
	assert_int(SpawnDirector.pack_size(params, EnemyTypes.MITE, 5000)).is_equal(1)
	params.pack_from = NightParams.PHONE_PACK_FROM
	assert_int(SpawnDirector.pack_size(params, EnemyTypes.MITE, params.pack_from - 1)).is_equal(1)
	assert_int(SpawnDirector.pack_size(params, EnemyTypes.MITE, params.pack_from)).is_equal(2)
	assert_int(SpawnDirector.pack_size(params, EnemyTypes.HULK, params.pack_from * 2)).is_equal(3)
	assert_int(SpawnDirector.pack_size(params, EnemyTypes.GLOOM, params.pack_from * 2)).is_equal(1)


func test_a_crowded_night_holds_fewer_bodies_with_packs() -> void:
	var peaks: PackedInt32Array = []
	for pack_from: int in [0, 50]:
		var progress: Progress = Progress.new()
		progress.depth = 5
		progress.pack_from = pack_from
		var params: NightParams = progress.build_params()
		params.flame_max = 100000.0
		params.horde_mult = 6.0
		var sim: NightSim = NightSim.new(params)
		while sim.time < 60.0:
			sim.step(NightInput.new())
		peaks.append(sim.peak_enemies)
	assert_int(peaks[1]).is_between(50, peaks[0] * 3 / 4)
