extends GdUnitTestSuite
## StoneBoss and ShipBoss: what brings them down, and that nothing else does.

var _idle: NightInput = NightInput.new()


func _sim(place: int, boss: int) -> NightSim:
	var params: NightParams = NightParams.new()
	params.place = place
	params.boss = boss
	params.final_night = true
	params.horde_mult = 0.0
	params.light_radius = 220.0
	params.flame_max = 1000.0
	params.oil_max = 100000.0
	params.seed_value = 4
	var sim: NightSim = NightSim.new(params)
	while not sim.boss.is_awake():
		sim.step(_idle)
	return sim


func _at_boss(sim: NightSim, flare: bool) -> NightInput:
	var input: NightInput = NightInput.new()
	input.cursor = sim.boss.position()
	input.cursor_active = true
	input.flare = flare
	return input


func _until(sim: NightSim, moment: Callable, flare: bool = false, seconds: float = 40.0) -> bool:
	for tick: int in int(60.0 * seconds):
		var there: bool = moment.call()
		if there:
			return true
		sim.step(_at_boss(sim, flare))
	return false


func test_the_stone_walks_and_bites_when_no_light_holds_it() -> void:
	var sim: NightSim = _sim(Places.STONES, EnemyTypes.STONE)
	assert_bool(sim.boss is StoneBoss).is_true()
	var stone: StoneBoss = sim.boss
	assert_float(stone.form()).is_less(0.1)
	stone.hurt(100.0)
	assert_float(stone.hp).is_equal(stone.hp_max)
	assert_bool(_until(sim, func() -> bool: return stone.mood == NightBoss.Mood.DIVE)).is_true()
	assert_bool(stone.wants_flare()).is_true()
	var flame: float = sim.flame
	assert_bool(_until(sim, func() -> bool: return stone.ev_slam)).is_true()
	assert_float(sim.flame).is_equal_approx(flame - EnemyTypes.BITE[EnemyTypes.STONE], 0.01)
	assert_int(stone.gait).is_equal(StoneBoss.Gait.SINK)
	assert_int(stone.rounds).is_equal(0)


func test_a_flare_holds_the_stone_and_splits_it() -> void:
	var sim: NightSim = _sim(Places.STONES, EnemyTypes.STONE)
	var stone: StoneBoss = sim.boss
	assert_bool(_until(sim, func() -> bool: return stone.wants_flare())).is_true()
	assert_bool(_until(sim, func() -> bool: return stone.is_held(), true)).is_true()
	var away: float = stone.position().length()
	for tick: int in 30:
		sim.step(_at_boss(sim, true))
	assert_float(stone.position().length()).is_equal(away)
	assert_float(stone.shroud).is_less(1.0)
	var open: Callable = func() -> bool: return stone.mood == NightBoss.Mood.BARE
	assert_bool(_until(sim, open, true)).is_true()
	assert_float(stone.lamp()).is_greater(0.0)
	sim.step(_idle)
	assert_int(sim.terrain.lamps).is_greater_equal(1)
	stone.hurt(1.0)
	assert_float(stone.hp).is_less(stone.hp_max)
	# Not hurt enough it closes and comes out of the earth in another gap.
	var side: float = stone.angle
	var again: Callable = func() -> bool:
		return stone.mood == NightBoss.Mood.CIRCLE and stone.gait == StoneBoss.Gait.RISE
	assert_bool(_until(sim, again)).is_true()
	assert_float(absf(angle_difference(stone.angle, side))).is_greater(0.5)
	assert_float(stone.shroud).is_equal(1.0)


func test_the_stone_throws_a_shadow_that_walks_with_it() -> void:
	var sim: NightSim = _sim(Places.STONES, EnemyTypes.STONE)
	var stone: StoneBoss = sim.boss
	var free: float = sim.terrain.block[int(fposmod(stone.angle, TAU) / TAU * NightSim.SECTORS)]
	var near: Callable = func() -> bool: return stone.position().length() < 150.0
	assert_bool(_until(sim, near)).is_true()
	var behind: Vector2 = stone.position().normalized() * 195.0
	assert_bool(sim.is_point_lit(behind.x, behind.y)).is_false()
	assert_bool(_until(sim, func() -> bool: return stone.gait == StoneBoss.Gait.SINK)).is_true()
	sim.step(_idle)
	var sector: int = int(fposmod(stone.angle, TAU) / TAU * NightSim.SECTORS)
	assert_float(sim.terrain.block[sector]).is_equal(free)


func test_the_ring_closes_when_the_stone_breaks() -> void:
	var sim: NightSim = _sim(Places.STONES, EnemyTypes.STONE)
	var stone: StoneBoss = sim.boss
	for round_left: int in 12:
		if stone.is_closing():
			break
		var open: Callable = func() -> bool: return stone.mood == NightBoss.Mood.BARE
		assert_bool(_until(sim, open, true, 90.0)).is_true()
		stone.hurt(10000.0)
		sim.step(_idle)
	assert_bool(stone.is_closing()).is_true()
	assert_int(stone.rounds).is_equal(3)
	for angle: int in 40:
		var at: Vector2 = Vector2.RIGHT.rotated(float(angle)) * 160.0
		sim.spawn_enemy(EnemyTypes.HULK, at.x, at.y)
	assert_bool(sim.over).is_false()
	sim.flame = 0.5
	var kindled: int = 0
	for tick: int in 60 * 6:
		sim.step(_idle)
		kindled += sim.terrain.ev_kindled.size()
		if sim.over:
			break
	assert_int(kindled).is_equal(Places.STONES_AT.size())
	assert_bool(sim.survived).is_true()
	assert_int(sim.alive[EnemyTypes.HULK]).is_equal(0)


func test_the_beam_lights_the_ship_and_it_runs_aground() -> void:
	var sim: NightSim = _sim(Places.LIGHTHOUSE, EnemyTypes.SHIP)
	assert_bool(sim.boss is ShipBoss).is_true()
	var ship: ShipBoss = sim.boss
	assert_bool(ship.wants_beam()).is_true()
	assert_int(ship.burning()).is_equal(0)
	ship.hurt(100.0)
	assert_float(ship.hp).is_equal(ship.hp_max)
	assert_bool(_until(sim, func() -> bool: return ship.ev_lantern)).is_true()
	assert_bool(ship.in_beam).is_true()
	assert_int(ship.burning()).is_equal(1)
	var ground: Callable = func() -> bool: return ship.mood == NightBoss.Mood.BARE
	assert_bool(_until(sim, ground)).is_true()
	assert_int(ship.bites).is_equal(0)
	assert_bool(ship.wants_beam()).is_false()
	for tick: int in 90:
		sim.step(_idle)
	assert_float(ship.position().length()).is_less(sim.light)
	assert_int(sim.e_lit[sim.e_type.find(EnemyTypes.SHIP)]).is_equal(1)
	ship.hurt(10.0)
	assert_float(ship.hp).is_less(ship.hp_max)


func test_a_ship_nobody_lights_runs_through_the_flame() -> void:
	var sim: NightSim = _sim(Places.LIGHTHOUSE, EnemyTypes.SHIP)
	var ship: ShipBoss = sim.boss
	var away: NightInput = NightInput.new()
	away.cursor_active = true
	var warned: bool = false
	for tick: int in 60 * 40:
		away.cursor = -ship.position()
		if ship.mood == NightBoss.Mood.DIVE:
			away.cursor = ship.position().orthogonal()
		warned = warned or ship.is_diving_soon()
		sim.step(away)
		if ship.bites > 0 and ship.mood == NightBoss.Mood.CIRCLE:
			break
	assert_bool(warned).is_true()
	assert_int(ship.bites).is_equal(1)
	assert_int(ship.rounds).is_equal(0)
	assert_float(ship.position().length()).is_greater(0.0)
	assert_float(absf(ship.way())).is_less_equal(1.0)


func test_lanterns_go_out_again_without_the_beam() -> void:
	var sim: NightSim = _sim(Places.LIGHTHOUSE, EnemyTypes.SHIP)
	var ship: ShipBoss = sim.boss
	assert_bool(_until(sim, func() -> bool: return ship.burning() == 2)).is_true()
	var away: NightInput = NightInput.new()
	away.cursor_active = true
	for tick: int in 60 * 3:
		away.cursor = -ship.position()
		sim.step(away)
	assert_int(ship.burning()).is_less(2)


func test_the_bots_know_what_to_do() -> void:
	for place: int in [Places.STONES, Places.LIGHTHOUSE]:
		var sim: NightSim = _sim(place, Places.BOSS[place])
		var bot: BotPlayer = BotPlayer.new()
		for tick: int in 60 * 60:
			sim.step(bot.decide(sim))
			if sim.boss.rounds > 0:
				break
		assert_int(sim.boss.rounds).is_greater(0)


## The horde grows without an end while the dawn waits for a boss. Somebody who can hold for ever
## must not gather for ever.
func test_who_only_waits_past_the_end_of_the_night_gathers_nothing() -> void:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.boss = EnemyTypes.STONE
	var sim: NightSim = NightSim.new(params)
	sim.step(NightInput.new())
	for late: float in [NightSim.COLD_AFTER - 5.0, NightSim.COLD_AFTER + 5.0]:
		sim.time = params.duration + late
		var before: float = sim.embers.dropped
		var hulk: int = sim.spawn_enemy(EnemyTypes.HULK, 300.0, 0.0)
		sim.damage(hulk, 100000.0)
		sim.horde.reap(sim)
		assert_bool(sim.ash_is_cold()).is_equal(late > NightSim.COLD_AFTER)
		assert_bool(sim.embers.dropped > before).is_equal(late < NightSim.COLD_AFTER)
