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
