extends GdUnitTestSuite
## NightTowers: where towers may stand and what each kind does.

var _idle: NightInput = NightInput.new()


func _sim(slots: int = 4) -> NightSim:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.tower_slots = slots
	params.tower_unlocked = [true, true, true, true]
	return NightSim.new(params)


func _run(sim: NightSim, ticks: int) -> void:
	for tick: int in ticks:
		sim.step(_idle)


func test_placement_rules() -> void:
	var sim: NightSim = _sim(2)
	var towers: NightTowers = sim.towers
	assert_bool(towers.can_place(sim, TowerTypes.SPARK, Vector2(10.0, 0.0))).is_false()
	assert_bool(towers.can_place(sim, TowerTypes.SPARK, Vector2(400.0, 0.0))).is_false()
	assert_bool(towers.can_place(sim, 9, Vector2(80.0, 0.0))).is_false()
	assert_int(towers.place(sim, TowerTypes.SPARK, Vector2(80.0, 0.0))).is_equal(0)
	assert_int(towers.place(sim, TowerTypes.SPARK, Vector2(90.0, 0.0))).is_equal(-1)
	assert_int(towers.place(sim, TowerTypes.BEAM, Vector2(-80.0, 0.0))).is_equal(1)
	assert_int(towers.slots_free(sim)).is_equal(0)
	assert_int(towers.place(sim, TowerTypes.SPARK, Vector2(0.0, 80.0))).is_equal(-1)
	sim.params.tower_unlocked[TowerTypes.MORTAR] = false
	sim.params.tower_slots = 3
	assert_bool(towers.can_place(sim, TowerTypes.MORTAR, Vector2(0.0, 80.0))).is_false()


func test_move_remove_find_and_layout() -> void:
	var sim: NightSim = _sim()
	var towers: NightTowers = sim.towers
	towers.place(sim, TowerTypes.SPARK, Vector2(80.0, 0.0))
	towers.place(sim, TowerTypes.BELL, Vector2(-80.0, 0.0))
	assert_int(towers.at(Vector2(84.0, 3.0))).is_equal(0)
	assert_int(towers.at(Vector2(0.0, 120.0))).is_equal(-1)
	assert_bool(towers.move(sim, 0, Vector2(-70.0, 0.0))).is_false()
	assert_bool(towers.move(sim, 0, Vector2(84.0, 0.0))).is_true()
	assert_bool(towers.move(sim, 5, Vector2(0.0, 80.0))).is_false()
	assert_vector(towers.position(0)).is_equal(Vector2(84.0, 0.0))
	var layout: Array[Vector3] = towers.layout()
	assert_int(layout.size()).is_equal(2)
	assert_vector(layout[1]).is_equal(Vector3(-80.0, 0.0, float(TowerTypes.BELL)))
	assert_bool(towers.remove(0)).is_true()
	assert_bool(towers.remove(7)).is_false()
	assert_int(towers.count).is_equal(1)
	assert_int(towers.type[0]).is_equal(TowerTypes.BELL)


func test_spark_hits_the_nightmare_closest_to_the_lantern() -> void:
	var sim: NightSim = _sim()
	sim.towers.place(sim, TowerTypes.SPARK, Vector2(80.0, 0.0))
	sim.spawn_enemy(EnemyTypes.HULK, 150.0, 0.0)
	sim.spawn_enemy(EnemyTypes.HULK, 110.0, 0.0)
	sim.e_speed[0] = 0.0
	sim.e_speed[1] = 0.0
	var far_hp: float = sim.e_hp[0]
	var near_hp: float = sim.e_hp[1]
	_run(sim, 40)
	assert_float(sim.e_hp[0]).is_equal(far_hp)
	assert_float(sim.e_hp[1]).is_equal(near_hp - TowerTypes.DAMAGE[TowerTypes.SPARK])
	assert_int(sim.towers.shots_fired).is_equal(1)
	assert_float(sim.towers.aim_x[0]).is_equal(110.0)


func test_tower_ignores_what_stands_in_the_dark() -> void:
	var sim: NightSim = _sim()
	sim.towers.place(sim, TowerTypes.SPARK, Vector2(150.0, 0.0))
	sim.spawn_enemy(EnemyTypes.HULK, 240.0, 0.0)
	sim.e_speed[0] = 0.0
	_run(sim, 120)
	assert_int(sim.towers.shots_fired).is_equal(0)


func test_tower_sleeps_when_the_light_leaves_it() -> void:
	var sim: NightSim = _sim()
	sim.towers.place(sim, TowerTypes.SPARK, Vector2(150.0, 0.0))
	sim.spawn_enemy(EnemyTypes.HULK, 120.0, 0.0)
	sim.e_speed[0] = 0.0
	sim.params.light_radius = 100.0
	_run(sim, 120)
	assert_int(sim.towers.active[0]).is_equal(0)
	assert_int(sim.towers.shots_fired).is_less_equal(1)
	var shots: int = sim.towers.shots_fired
	_run(sim, 120)
	assert_int(sim.towers.shots_fired).is_equal(shots)


func test_bell_slows_everything_near() -> void:
	var sim: NightSim = _sim()
	sim.towers.place(sim, TowerTypes.BELL, Vector2(80.0, 0.0))
	sim.spawn_enemy(EnemyTypes.HULK, 150.0, 0.0)
	sim.spawn_enemy(EnemyTypes.HULK, -150.0, 0.0)
	_run(sim, 40)
	assert_float(sim.e_slow[0]).is_greater(0.0)
	assert_float(sim.e_slow[1]).is_equal(0.0)


func test_beam_burns_a_whole_line() -> void:
	var sim: NightSim = _sim()
	sim.towers.place(sim, TowerTypes.BEAM, Vector2(60.0, 0.0))
	for x: float in [100.0, 130.0, 160.0]:
		var index: int = sim.spawn_enemy(EnemyTypes.HULK, x, 0.0)
		sim.e_speed[index] = 0.0
	var off_line: int = sim.spawn_enemy(EnemyTypes.HULK, 110.0, 80.0)
	sim.e_speed[off_line] = 0.0
	var hp: float = sim.e_hp[0]
	_run(sim, 45)
	for index: int in 3:
		assert_float(sim.e_hp[index]).is_less(hp)
	assert_float(sim.e_hp[off_line]).is_equal(hp)


func test_mortar_lobs_a_shell_that_blasts_an_area() -> void:
	var sim: NightSim = _sim()
	sim.towers.place(sim, TowerTypes.MORTAR, Vector2(60.0, 0.0))
	var a: int = sim.spawn_enemy(EnemyTypes.HULK, 150.0, 0.0)
	var b: int = sim.spawn_enemy(EnemyTypes.HULK, 150.0, 30.0)
	sim.e_speed[a] = 0.0
	sim.e_speed[b] = 0.0
	var hp: float = sim.e_hp[a]
	_run(sim, 35)
	assert_int(sim.towers.shell_count).is_equal(1)
	assert_float(sim.e_hp[a]).is_equal(hp)
	var blasts: int = 0
	for tick: int in 60:
		sim.step(_idle)
		blasts += sim.towers.ev_blasts.size() / 2
	assert_int(blasts).is_equal(1)
	assert_float(sim.e_hp[a]).is_equal(hp - TowerTypes.DAMAGE[TowerTypes.MORTAR])
	assert_float(sim.e_hp[b]).is_equal(hp - TowerTypes.DAMAGE[TowerTypes.MORTAR])


func test_flare_and_tree_make_towers_faster_and_stronger() -> void:
	var slow: NightSim = _sim()
	var fast: NightSim = _sim()
	fast.params.rate_mult = 2.0
	fast.params.damage_mult = 2.0
	fast.params.range_mult = 1.5
	for sim: NightSim in [slow, fast]:
		sim.towers.place(sim, TowerTypes.SPARK, Vector2(80.0, 0.0))
		var index: int = sim.spawn_enemy(EnemyTypes.HULK, 120.0, 0.0)
		sim.e_speed[index] = 0.0
		sim.e_hp[index] = 100000.0
		_run(sim, 300)
	assert_int(fast.towers.shots_fired).is_greater(slow.towers.shots_fired + 5)
	assert_float(fast.e_hp[0]).is_less(slow.e_hp[0])
	assert_float(fast.towers.reach(fast, 0)).is_equal(TowerTypes.RANGE[TowerTypes.SPARK] * 1.5)
	var flared: NightSim = _sim()
	flared.towers.place(flared, TowerTypes.SPARK, Vector2(80.0, 0.0))
	var target: int = flared.spawn_enemy(EnemyTypes.HULK, 120.0, 0.0)
	flared.e_speed[target] = 0.0
	flared.e_hp[target] = 100000.0
	var input: NightInput = NightInput.new()
	input.flare = true
	for tick: int in 180:
		flared.step(input)
	var calm: NightSim = _sim()
	calm.towers.place(calm, TowerTypes.SPARK, Vector2(80.0, 0.0))
	target = calm.spawn_enemy(EnemyTypes.HULK, 120.0, 0.0)
	calm.e_speed[target] = 0.0
	calm.e_hp[target] = 100000.0
	_run(calm, 180)
	assert_int(flared.towers.shots_fired).is_greater(calm.towers.shots_fired)
