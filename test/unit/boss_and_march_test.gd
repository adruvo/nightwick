extends GdUnitTestSuite
## NightBoss and the march of all posts, plus the nodes of the three oaths.

var _idle: NightInput = NightInput.new()


func _sim(effects: Dictionary[String, float] = {}, boss: int = EnemyTypes.NONE) -> NightSim:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.light_radius = 230.0
	params.oil_max = 100000.0
	params.flame_max = 100000.0
	params.tower_slots = 5
	params.tower_unlocked = [true, true, true, true, true, true]
	params.boss = boss
	for key: String in effects:
		assert_bool(params.apply(key, effects[key])).is_true()
	return NightSim.new(params)


func _aim(at: Vector2, flare: bool = true) -> NightInput:
	var input: NightInput = NightInput.new()
	input.cursor = at
	input.cursor_active = true
	input.flare = flare
	return input


func _raise(sim: NightSim, angles: Array[float]) -> void:
	for angle: float in angles:
		var at: Vector2 = Vector2.RIGHT.rotated(angle) * 140.0
		assert_int(sim.towers.place(sim, TowerTypes.SPARK, at)).is_greater_equal(0)


func test_the_moth_is_safe_until_the_flare_burns_its_shroud() -> void:
	var sim: NightSim = _sim({}, EnemyTypes.MOTH)
	_raise(sim, [0.0, 1.2, 2.4, 3.6, 4.8])
	assert_bool(sim.boss.is_awake()).is_false()
	while not sim.boss.is_awake():
		sim.step(_idle)
	assert_float(sim.time).is_greater_equal(NightBoss.WAKE_AT - 0.1)
	for tick: int in 240:
		sim.step(_idle)
	assert_float(sim.boss.hp).is_equal(sim.boss.hp_max)
	assert_float(sim.boss.shroud).is_equal(1.0)
	var bare: bool = false
	for tick: int in 400:
		sim.step(_aim(sim.boss.position()))
		bare = bare or sim.boss.ev_bare
		if bare:
			break
	assert_bool(bare).is_true()
	assert_int(sim.boss.mood).is_equal(NightBoss.Mood.BARE)
	assert_int(sim.boss.rounds).is_equal(1)
	sim.boss.hurt(sim.boss.hp_max)
	# One fall only costs a part of its health, so the fight has rounds.
	assert_float(sim.boss.hp / sim.boss.hp_max).is_equal_approx(1.0 - NightBoss.ROUND_SHARE, 0.001)
	sim.step(_idle)
	assert_int(sim.boss.mood).is_equal(NightBoss.Mood.CIRCLE)
	assert_float(sim.boss.shroud).is_equal(1.0)


func test_the_moth_dives_at_the_flame_and_warns_first() -> void:
	var sim: NightSim = _sim({}, EnemyTypes.MOTH)
	var warned: bool = false
	var dived: bool = false
	for tick: int in 60 * 45:
		sim.step(_idle)
		warned = warned or sim.boss.is_diving_soon()
		if sim.boss.ev_dive:
			dived = true
			assert_bool(warned).is_true()
		if sim.boss.bites > 0:
			break
	assert_bool(dived).is_true()
	assert_int(sim.boss.bites).is_equal(1)
	assert_float(sim.flame).is_less(sim.params.flame_max)


func test_the_dawn_waits_for_the_moth() -> void:
	var sim: NightSim = _sim({}, EnemyTypes.MOTH)
	sim.params.duration = 20.0
	for tick: int in 60 * 25:
		sim.step(_idle)
	assert_bool(sim.over).is_false()
	for round_number: int in 6:
		for tick: int in 900:
			sim.step(_aim(sim.boss.position()))
			if sim.boss.mood == NightBoss.Mood.BARE:
				break
		sim.boss.hurt(sim.boss.hp_max)
		sim.step(_idle)
		if sim.over:
			break
	assert_bool(sim.over and sim.survived).is_true()
	assert_int(sim.result().boss_rounds).is_greater_equal(3)


func test_a_lost_last_night_leaves_its_wounds() -> void:
	var sim: NightSim = _sim({}, EnemyTypes.MOTH)
	sim.params.boss_wounds = 0.24
	while not sim.boss.is_awake():
		sim.step(_idle)
	assert_float(sim.boss.hp / sim.boss.hp_max).is_equal_approx(0.76, 0.001)


func test_a_march_brings_the_posts_to_the_pointer_and_one_guards_the_rear() -> void:
	var sim: NightSim = _sim()
	_raise(sim, [2.6, 3.1, 3.7, 4.3])
	var plan: PackedVector2Array = sim.towers.plan_march(sim, 0.0).duplicate()
	var oil: float = sim.oil
	var order: NightInput = _aim(Vector2(200.0, 0.0), false)
	order.march = true
	sim.step(order)
	assert_bool(sim.towers.ev_marched).is_true()
	assert_float(sim.oil).is_less(oil)
	var front: int = 0
	for index: int in sim.towers.count:
		var at: Vector2 = sim.towers.position(index)
		assert_vector(at).is_equal_approx(plan[index], Vector2(0.1, 0.1))
		assert_bool(sim.is_point_lit(at.x, at.y)).is_true()
		front += 1 if at.x > 40.0 else 0
	assert_int(front).is_equal(3)
	assert_float(sim.towers.rush[0] + sim.towers.rush[1]).is_greater(0.0)
	# Not twice in a row, and not without oil.
	assert_bool(sim.towers.can_march(sim)).is_false()
	for tick: int in int(NightTowers.MARCH_WAIT * 60.0) + 5:
		sim.step(_idle)
	assert_bool(sim.towers.can_march(sim)).is_true()
	sim.oil = 0.0
	assert_bool(sim.towers.march(sim, PI)).is_false()


func test_drill_makes_the_march_free() -> void:
	var effects: Dictionary[String, float] = {}
	var raw: Dictionary = SkillTree.effects("drill")
	for key: String in raw:
		var value: float = raw[key]
		effects[key] = value
	var sim: NightSim = _sim(effects)
	assert_float(sim.params.march_oil).is_equal(0.0)


func _burns(effects: Dictionary[String, float]) -> NightSim:
	var sim: NightSim = _sim(effects)
	# Three silent posts in the beam feed it.
	_raise(sim, [-0.4, 0.0, 0.4])
	sim.towers.cooldown.fill(1000.0)
	for index: int in 10:
		sim.spawn_enemy(EnemyTypes.BROOD, 150.0, float(index) * 4.0 - 20.0)
		sim.e_speed[index] = 0.0
		sim.e_hp[index] = 8.0
	for tick: int in 120:
		sim.step(_aim(Vector2(200.0, 0.0)))
	return sim


func test_oath_of_the_flame_burns_and_feeds() -> void:
	assert_int(_burns({}).kills).is_equal(0)
	assert_int(_burns({"cone_burn": 6.5}).kills).is_greater(0)
	var sim: NightSim = _sim({"flashover": 14.0})
	for tick: int in 70:
		sim.step(_aim(Vector2(200.0, 0.0)))
	sim.step(_idle)
	assert_bool(sim.ev_flashover).is_true()
	var glow: NightSim = _sim({"afterglow": 2.5})
	for tick: int in 70:
		glow.step(_aim(Vector2(200.0, 0.0)))
	var before: float = glow.shape_at(0.0)
	for tick: int in 30:
		glow.step(_idle)
	var plain: NightSim = _sim()
	assert_float(glow.shape_at(0.0)).is_between(plain.shape_at(0.0) * 1.1, before + 0.001)


func test_oath_of_the_march_jumps_and_lights_its_posts() -> void:
	var sim: NightSim = _sim({"spark_jumps": 4.0})
	_raise(sim, [0.0])
	for index: int in 5:
		sim.spawn_enemy(EnemyTypes.HULK, 200.0, float(index) * 30.0 - 60.0)
	var jumped: int = 0
	for tick: int in 240:
		sim.step(_idle)
		jumped = maxi(jumped, sim.towers.ev_jumps.size() / 4)
	assert_int(jumped).is_greater_equal(3)
	for own: float in [0.0, 1.0]:
		var effects: Dictionary[String, float] = {"own_light": own}
		var dark: NightSim = _sim(effects)
		_raise(dark, [0.0])
		for sector: int in NightSim.SECTORS:
			dark.shape[sector] = 0.2
		dark.light = 60.0
		dark.towers.step(dark)
		assert_int(dark.towers.active[0]).is_equal(int(own))


func test_oath_of_ash_burns_with_embers() -> void:
	for effects: Dictionary[String, float] in [
		{"ember_burn": 2.0} as Dictionary[String, float],
		{"ember_trap": 1.0} as Dictionary[String, float]
	]:
		var sim: NightSim = _sim(effects)
		for index: int in 6:
			sim.spawn_enemy(EnemyTypes.BROOD, 160.0 - float(index) * 14.0, 0.0)
			sim.e_speed[index] = 0.0
		var full: float = sim.e_hp[0]
		for index: int in 12:
			sim.embers.drop(170.0 - float(index) * 8.0, 0.0, 1.0)
		for tick: int in 90:
			sim.step(_aim(Vector2(130.0, 0.0), false))
		var hurt: bool = sim.kills > 0
		for index: int in sim.e_count:
			hurt = hurt or sim.e_hp[index] < full
		assert_bool(hurt).is_true()


func test_posts_that_stand_together_warm_each_other() -> void:
	var sim: NightSim = _sim()
	_raise(sim, [0.0, 0.6, PI])
	sim.step(_idle)
	assert_int(sim.towers.warm[0]).is_equal(1)
	assert_int(sim.towers.warm[1]).is_equal(1)
	assert_int(sim.towers.warm[2]).is_equal(0)
	# Five posts in a ring around the flame get nothing from it.
	var ring: NightSim = _sim()
	_raise(ring, [0.0, 1.257, 2.513, 3.77, 5.027])
	ring.step(_idle)
	for index: int in 5:
		assert_int(ring.towers.warm[index]).is_equal(0)


func test_posts_in_the_cone_feed_the_burning_beam() -> void:
	var left: PackedFloat32Array = PackedFloat32Array()
	# In the beam, and the same posts on the far side.
	for side: float in [0.0, PI]:
		var effects: Dictionary[String, float] = {"cone_burn": 6.5}
		var sim: NightSim = _sim(effects)
		_raise(sim, [side - 0.4, side, side + 0.4])
		sim.towers.cooldown.fill(1000.0)
		var target: int = sim.spawn_enemy(EnemyTypes.HULK, 200.0, 0.0)
		sim.e_speed[target] = 0.0
		for tick: int in 60:
			sim.step(_aim(Vector2(200.0, 0.0)))
		left.append(EnemyTypes.HP[EnemyTypes.HULK] - sim.e_hp[target])
	assert_float(left[1]).is_greater(0.0)
	assert_float(left[0]).is_greater(left[1] * 3.0)


func test_a_post_that_walked_feeds_the_beam_more_than_one_that_stood() -> void:
	var burned: PackedFloat32Array = PackedFloat32Array()
	for night: int in 3:
		var effects: Dictionary[String, float] = {"cone_burn": 6.5}
		var sim: NightSim = _sim(effects)
		_raise(sim, [-0.4, 0.0, 0.4])
		sim.towers.cooldown.fill(1000.0)
		# Fresh posts, posts that stood long, and those of a night where none may walk.
		sim.towers.stood.fill(0.0 if night == 0 else 60.0)
		sim.params.rooted = night == 2
		var target: int = sim.spawn_enemy(EnemyTypes.HULK, 200.0, 0.0)
		sim.e_speed[target] = 0.0
		for tick: int in 60:
			sim.step(_aim(Vector2(200.0, 0.0)))
		burned.append(EnemyTypes.HP[EnemyTypes.HULK] - sim.e_hp[target])
	assert_float(burned[0]).is_greater(burned[1] * 1.5)
	assert_float(burned[2]).is_equal_approx(burned[0], 0.01)


func test_a_boss_stays_inside_the_window_of_the_hud() -> void:
	var sim: NightSim = _sim({"radius_add": 200.0}, EnemyTypes.MOTH)
	for tick: int in 60 * 60:
		sim.step(_idle)
		if sim.time > NightBoss.WAKE_AT + 12.0:
			assert_float(sim.boss.position().length()).is_less_equal(NightBoss.FARTHEST + 0.01)
