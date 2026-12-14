extends GdUnitTestSuite
## NightShots, NightFires and the nightmares of the far places, with the nodes that change
## what posts, flare and flame do.

var _idle: NightInput = NightInput.new()


func _sim(effects: Dictionary[String, float] = {}) -> NightSim:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.light_radius = 240.0
	params.flame_max = 1000.0
	params.oil_max = 1000.0
	params.oil_regen = 0.0
	params.pulse_unlocked = true
	params.tower_slots = 6
	params.tower_unlocked.fill(true)
	for key: String in effects:
		assert_bool(params.apply(key, effects[key])).is_true()
	return NightSim.new(params)


func _flare(at: Vector2) -> NightInput:
	var input: NightInput = NightInput.new()
	input.cursor = at
	input.cursor_active = true
	input.flare = true
	return input


func _run(sim: NightSim, seconds: float, input: NightInput = null) -> void:
	for tick: int in int(seconds * 60.0):
		sim.step(input if input != null else _idle)


func _until_shot(sim: NightSim) -> void:
	for tick: int in 900:
		sim.step(_idle)
		if sim.towers.shots_fired > 0:
			return
	fail("the post never fired")


func test_posts_share_the_shooting_half() -> void:
	var towers: NightTowers = NightTowers.new()
	assert_bool(towers is NightShots).is_true()
	var sim: NightSim = _sim()
	for type: int in TowerTypes.COUNT:
		assert_float(NightShots.reach_of(sim, type)).is_equal(TowerTypes.RANGE[type])


func test_a_shade_is_seen_by_the_flare_and_close_to_the_flame() -> void:
	var sim: NightSim = _sim()
	var shade: int = sim.spawn_enemy(EnemyTypes.SHADE, 200.0, 0.0)
	_run(sim, 0.2)
	assert_bool(sim.is_lit(shade)).is_false()
	assert_float(sim.e_hit[shade]).is_less(0.0)
	_run(sim, 0.2, _flare(Vector2(200.0, 0.0)))
	assert_bool(sim.is_lit(shade)).is_true()
	assert_float(sim.e_hit[shade]).is_greater_equal(0.0)
	_run(sim, 0.2)
	assert_bool(sim.is_lit(shade)).is_false()
	var close: int = sim.spawn_enemy(EnemyTypes.SHADE, 0.0, 70.0)
	_run(sim, 0.1)
	assert_bool(sim.is_lit(close)).is_true()


func test_a_snuffer_puts_a_post_out_until_it_moves() -> void:
	var sim: NightSim = _sim()
	assert_int(sim.towers.place(sim, TowerTypes.BELL, Vector2(0.0, 160.0))).is_equal(0)
	sim.spawn_enemy(EnemyTypes.SNUFFER, 0.0, 200.0)
	for tick: int in 240:
		sim.step(_idle)
		if sim.towers.snuffed[0] > 0.0:
			break
	assert_float(sim.towers.snuffed[0]).is_greater(0.0)
	assert_int(sim.e_wet[0]).is_equal(NightHorde.SPENT)
	sim.step(_idle)
	assert_int(sim.towers.active[0]).is_equal(0)
	assert_bool(sim.towers.move(sim, 0, Vector2(0.0, -160.0))).is_true()
	sim.step(_idle)
	assert_int(sim.towers.active[0]).is_equal(1)
	# It has nothing left to put out and goes for the flame.
	var before: float = sim.e_dist[0]
	_run(sim, 0.5)
	assert_float(sim.e_dist[0]).is_less(before)


func test_a_gleaner_swallows_embers_and_pays_them_back() -> void:
	var sim: NightSim = _sim()
	var gleaner: int = sim.spawn_enemy(EnemyTypes.GLEANER, 190.0, 0.0)
	for piece: int in 4:
		sim.embers.drop(175.0, float(piece) * 6.0, 5.0)
	_run(sim, 0.6)
	assert_float(sim.e_bag[gleaner]).is_equal_approx(20.0, 0.5)
	var bank: float = sim.embers.bank
	sim.damage(gleaner, 100000.0)
	_run(sim, 8.0)
	var own: float = EnemyTypes.EMBERS[EnemyTypes.GLEANER] * sim.params.ember_scale()
	assert_float(sim.embers.bank - bank).is_greater(own + 20.0)


func test_the_lens_takes_the_toughest_and_gathers_the_flare() -> void:
	var sim: NightSim = _sim()
	assert_int(sim.towers.place(sim, TowerTypes.LENS, Vector2(160.0, 0.0))).is_equal(0)
	var mite: int = sim.spawn_enemy(EnemyTypes.MITE, 190.0, 0.0)
	var hulk: int = sim.spawn_enemy(EnemyTypes.HULK, 210.0, 0.0)
	sim.e_speed[mite] = 0.0
	sim.e_speed[hulk] = 0.0
	var hp: float = sim.e_hp[hulk]
	_until_shot(sim)
	assert_float(sim.e_hp[hulk]).is_less(hp)
	assert_float(sim.e_hp[mite]).is_equal_approx(EnemyTypes.HP[EnemyTypes.MITE], 1.0)
	var plain: int = _lens_shots(false)
	var flared: int = _lens_shots(true)
	assert_int(flared).is_greater(plain * 2)


func _lens_shots(with_flare: bool) -> int:
	var sim: NightSim = _sim()
	sim.towers.place(sim, TowerTypes.LENS, Vector2(160.0, 0.0))
	var hulk: int = sim.spawn_enemy(EnemyTypes.HULK, 210.0, 0.0)
	sim.e_speed[hulk] = 0.0
	sim.e_hp[hulk] = 1000000.0
	_run(sim, 12.0, _flare(Vector2(200.0, 0.0)) if with_flare else _idle)
	return sim.towers.shots_fired


func test_a_clear_lens_goes_through_everything() -> void:
	var sim: NightSim = _sim({"lens_line": 1.0})
	sim.towers.place(sim, TowerTypes.LENS, Vector2(150.0, 0.0))
	var mite: int = sim.spawn_enemy(EnemyTypes.HULK, 185.0, 0.0)
	var hulk: int = sim.spawn_enemy(EnemyTypes.HULK, 210.0, 0.0)
	for enemy: int in [mite, hulk]:
		sim.e_speed[enemy] = 0.0
		sim.e_hp[enemy] = 5000.0
	_until_shot(sim)
	assert_float(sim.e_hp[mite]).is_less(5000.0)
	assert_float(sim.e_hp[hulk]).is_less(5000.0)


func test_the_horn_throws_back_and_its_long_note_slows() -> void:
	var sim: NightSim = _sim({"horn_slow": 3.0})
	assert_int(sim.towers.place(sim, TowerTypes.HORN, Vector2(160.0, 0.0))).is_equal(0)
	var hulk: int = sim.spawn_enemy(EnemyTypes.HULK, 150.0, 0.0)
	sim.e_hp[hulk] = 5000.0
	_until_shot(sim)
	var before: float = sim.e_dist[hulk]
	_run(sim, 0.4)
	assert_float(sim.e_dist[hulk]).is_greater(before + 10.0)
	assert_float(sim.e_slow[hulk]).is_greater(1.0)


func test_a_walking_post_leaves_fire_and_strikes_harder() -> void:
	var sim: NightSim = _sim({"wake": 4.0, "strike": 0.6})
	sim.towers.place(sim, TowerTypes.SPARK, Vector2(160.0, 0.0))
	assert_int(sim.fires.count).is_equal(0)
	assert_bool(sim.towers.move(sim, 0, Vector2(-160.0, 0.0))).is_true()
	assert_int(sim.fires.count).is_equal(1)
	assert_float(sim.towers.keen[0]).is_equal(NightTowers.KEEN_SECONDS)
	var mite: int = sim.spawn_enemy(EnemyTypes.HULK, 160.0, 0.0)
	sim.e_speed[mite] = 0.0
	var hp: float = sim.e_hp[mite]
	_run(sim, 1.0)
	assert_float(sim.e_hp[mite]).is_less(hp)
	_run(sim, NightFires.WAKE_SECONDS)
	assert_int(sim.fires.count).is_equal(0)


func test_only_so_many_fires_burn_at_once() -> void:
	var fires: NightFires = NightFires.new()
	for index: int in NightFires.MOST + 5:
		fires.add(float(index), 0.0, 1.0 + float(index), 1.0)
	assert_int(fires.count).is_equal(NightFires.MOST)
	for index: int in fires.count:
		assert_float(fires.left[index]).is_greater(5.0)


func test_cinders_burn_where_a_shell_fell() -> void:
	var sim: NightSim = _sim({"cinder": 5.0})
	sim.towers.place(sim, TowerTypes.MORTAR, Vector2(0.0, 160.0))
	var hulk: int = sim.spawn_enemy(EnemyTypes.HULK, 0.0, 230.0)
	sim.e_hp[hulk] = 5000.0
	for tick: int in 600:
		sim.step(_idle)
		if sim.fires.count > 0:
			break
	assert_int(sim.fires.count).is_greater(0)


func test_heavy_light_slows_what_the_flare_touches() -> void:
	var sim: NightSim = _sim({"flare_hold": 1.0})
	var hulk: int = sim.spawn_enemy(EnemyTypes.HULK, 200.0, 0.0)
	_run(sim, 0.3, _flare(Vector2(200.0, 0.0)))
	assert_float(sim.e_slow[hulk]).is_greater(0.0)


func test_afterlight_widens_the_light_for_a_while() -> void:
	var sim: NightSim = _sim({"pulse_glow": 3.0})
	var pulse: NightInput = NightInput.new()
	pulse.pulse = true
	sim.step(pulse)
	_run(sim, 1.5)
	assert_float(sim.light).is_greater(sim.params.light_radius * 1.15)
	_run(sim, 4.0)
	assert_float(sim.light).is_equal_approx(sim.params.light_radius, 4.0)


func test_embers_bring_oil() -> void:
	var sim: NightSim = _sim({"ember_oil": 0.35, "auto_collect": 1.0})
	sim.oil = 100.0
	for piece: int in 5:
		sim.embers.drop(60.0, float(piece) * 5.0, 1.0)
	_run(sim, 6.0)
	assert_float(sim.oil).is_equal_approx(101.75, 0.1)


func test_the_flame_comes_back_once() -> void:
	var sim: NightSim = _sim({"second_wind": 0.5})
	var hulk: int = sim.spawn_enemy(EnemyTypes.HULK, 150.0, 0.0)
	sim.flame = 0.0
	sim.step(_idle)
	assert_bool(sim.over).is_false()
	assert_bool(sim.ev_rekindled).is_true()
	assert_float(sim.flame).is_equal_approx(sim.params.flame_max * 0.5, 1.0)
	assert_float(sim.e_stun[hulk]).is_greater(0.0)
	sim.flame = 0.0
	sim.step(_idle)
	assert_bool(sim.over).is_true()
	assert_bool(sim.survived).is_false()


func test_a_deep_night_has_no_morning_and_gets_deeper() -> void:
	var params: NightParams = NightParams.new()
	params.endless = true
	params.horde_mult = 0.0
	params.duration = 10.0
	params.depth = 5
	var sim: NightSim = NightSim.new(params)
	_run(sim, NightSim.DEEPER_SECONDS * 2.0 + 1.0)
	assert_bool(sim.over).is_false()
	assert_int(sim.params.depth).is_equal(7)
	sim.flame = 0.0
	sim.step(_idle)
	var result: NightResult = sim.result()
	assert_bool(result.endless).is_true()
	assert_float(result.seconds).is_greater(40.0)
