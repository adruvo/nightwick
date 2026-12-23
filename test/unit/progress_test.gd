extends GdUnitTestSuite
## Progress: the ember tree, records and the save round trip.


func _result(survived: bool, embers: int, kills: int = 10, seconds: float = 40.0) -> NightResult:
	var result: NightResult = NightResult.new()
	result.survived = survived
	result.embers = embers
	result.kills = kills
	result.seconds = seconds
	return result


func test_fresh_progress_owns_only_the_wick() -> void:
	var progress: Progress = Progress.new()
	assert_bool(progress.is_fresh()).is_true()
	assert_int(progress.owned_count()).is_equal(1)
	assert_bool(progress.has_node(SkillTree.ROOT)).is_true()
	assert_int(progress.night_number()).is_equal(1)
	assert_int(progress.embers_to_next(true)).is_greater(0)
	assert_bool(progress.is_last_night()).is_false()


func test_buy_checks_every_reason() -> void:
	var progress: Progress = Progress.new()
	assert_int(progress.check_buy("nothing", true)).is_equal(Progress.BuyCheck.UNKNOWN)
	assert_int(progress.check_buy(SkillTree.ROOT, true)).is_equal(Progress.BuyCheck.OWNED)
	assert_int(progress.check_buy("flame_2", true)).is_equal(Progress.BuyCheck.LOCKED)
	assert_int(progress.check_buy("ember_1", true)).is_equal(Progress.BuyCheck.POOR)
	assert_bool(progress.buy("ember_1", true)).is_false()
	progress.embers = SkillTree.cost("ember_1") + 1
	assert_int(progress.embers_to_next(true)).is_equal(0)
	assert_bool(progress.buy("ember_1", true)).is_true()
	assert_int(progress.embers).is_equal(1)
	assert_bool(progress.is_fresh()).is_false()
	assert_bool(progress.is_reachable("nothing")).is_false()


func test_full_game_nodes_wait_in_the_demo() -> void:
	var progress: Progress = Progress.new()
	progress.embers = 1000000
	for id: String in SkillTree.ids():
		if not SkillTree.full_only(id):
			progress.buy(id, true)
	progress.dawn_reached = true
	var full_node: String = "deep_flame"
	assert_int(progress.check_buy(full_node, false)).is_equal(Progress.BuyCheck.FULL_GAME_ONLY)
	assert_int(progress.embers_to_next(false)).is_equal(-1)
	assert_bool(progress.buy(full_node, true)).is_true()


func test_build_params_applies_the_tree() -> void:
	var progress: Progress = Progress.new()
	progress.embers = 100000
	var base: NightParams = progress.build_params()
	for id: String in ["flame_1", "slot_2", "pulse", "bell"]:
		assert_bool(progress.buy(id, true)).is_true()
	progress.depth = 2
	var params: NightParams = progress.build_params()
	assert_float(params.light_radius).is_greater(base.light_radius)
	assert_int(params.tower_slots).is_equal(2)
	assert_bool(params.pulse_unlocked).is_true()
	assert_bool(params.tower_unlocked[TowerTypes.BELL]).is_true()
	assert_int(params.depth).is_equal(2)
	assert_bool(params.final_night).is_false()
	assert_float(params.duration).is_equal(NightParams.seconds_at(2))


func test_seed_changes_every_night_and_with_the_run() -> void:
	var progress: Progress = Progress.new()
	var first: int = progress.build_params().seed_value
	assert_int(progress.build_params().seed_value).is_equal(first)
	progress.nights = 1
	assert_int(progress.build_params().seed_value).is_not_equal(first)
	progress.nights = 0
	progress.run_seed = 77
	assert_int(progress.build_params().seed_value).is_not_equal(first)


func test_last_night_is_long_and_has_a_fixed_depth() -> void:
	var progress: Progress = Progress.new()
	progress.depth = Places.NIGHTS_TO_DAWN[0] - 1
	assert_bool(progress.is_last_night()).is_false()
	assert_int(progress.nights_to_dawn()).is_equal(1)
	progress.depth += 1
	assert_bool(progress.is_last_night()).is_true()
	var params: NightParams = progress.build_params()
	assert_bool(params.final_night).is_true()
	assert_int(params.depth).is_equal(Places.LAST_DEPTH[0])
	assert_float(params.duration).is_equal(Places.LAST_SECONDS[0])
	var result: NightResult = _result(true, 5)
	result.final_night = true
	result.depth = params.depth
	progress.apply_result(result)
	assert_bool(progress.dawn_reached).is_true()
	assert_bool(progress.is_last_night()).is_false()
	assert_int(progress.depth).is_equal(Places.NIGHTS_TO_DAWN[0] + 1)


func test_a_save_from_before_the_shorter_first_place_stands_before_its_dawn() -> void:
	# The stones took six nights until 0.12, now they take three.
	for depth: int in range(3, 7):
		var data: Dictionary = {}
		var old: Progress = Progress.new()
		old.depth = depth
		old.nights = 9
		old.embers = 40
		old.write_save(data)
		var progress: Progress = Progress.from_save(data)
		assert_int(progress.depth).is_equal(depth)
		assert_int(progress.embers).is_equal(40)
		assert_bool(progress.is_last_night()).is_true()
		assert_int(progress.nights_to_dawn()).is_equal(0)
		assert_bool(progress.build_params().final_night).is_true()


func test_apply_result_counts_and_reports_records() -> void:
	var progress: Progress = Progress.new()
	var records: PackedStringArray = progress.apply_result(_result(false, 20, 15, 30.0))
	assert_array(Array(records)).is_equal(["seconds", "kills", "embers"])
	assert_int(progress.nights).is_equal(1)
	assert_int(progress.depth).is_equal(0)
	assert_int(progress.embers).is_equal(20)
	records = progress.apply_result(_result(true, 10, 30, 20.0))
	assert_array(Array(records)).is_equal(["kills"])
	assert_int(progress.depth).is_equal(1)
	assert_int(progress.embers).is_equal(30)
	assert_int(progress.total_embers).is_equal(30)
	assert_int(progress.total_kills).is_equal(45)
	assert_float(progress.play_seconds).is_equal(50.0)
	assert_float(progress.best_seconds).is_equal(30.0)


func test_meet_types_returns_only_new_ones() -> void:
	var progress: Progress = Progress.new()
	assert_int(progress.meet_types(0b011)).is_equal(0b011)
	assert_int(progress.meet_types(0b110)).is_equal(0b100)
	assert_int(progress.seen_types).is_equal(0b111)


func test_save_round_trip_keeps_everything() -> void:
	var progress: Progress = Progress.new()
	progress.embers = 321
	progress.total_embers = 900
	progress.owned["pulse"] = true
	progress.owned["slot_2"] = true
	progress.nights = 7
	progress.depth = 2
	progress.best_seconds = 61.25
	progress.best_kills = 140
	progress.best_embers = 200
	progress.total_kills = 800
	progress.play_seconds = 400.5
	progress.dawn_reached = true
	progress.seen_types = 5
	progress.run_seed = 4242
	progress.set_towers([Vector3(80.5, -20.0, 0.0), Vector3(-60.0, 40.0, 2.0)])
	var save: Dictionary = SaveMigrations.defaults()
	progress.write_save(save)
	var text: String = JSON.stringify(save)
	var parsed: Dictionary = JSON.parse_string(text)
	var back: Progress = Progress.from_save(parsed)
	assert_str(JSON.stringify(back.to_dict())).is_equal(JSON.stringify(progress.to_dict()))
	assert_int(back.towers.size()).is_equal(2)
	assert_vector(back.towers[1]).is_equal(Vector3(-60.0, 40.0, 2.0))
	assert_int(back.run_seed).is_equal(4242)
	assert_bool(back.has_node("slot_2")).is_true()


func test_broken_save_data_gives_safe_values() -> void:
	var back: Progress = (
		Progress
		. from_dict(
			{
				"embers": -5,
				"nights": "many",
				"nodes": ["pulse", "no_such_node", 7],
				"place": "bridge",
				"places":
				{
					"stones":
					{
						"towers":
						[{"x": 1, "y": 2, "type": 99}, "junk", {"x": 50, "y": 60, "type": 1}],
						"dawn": "yes",
					},
					"fen": 4,
				},
				"best_seconds": -3.0,
			}
		)
	)
	assert_int(back.embers).is_equal(0)
	assert_int(back.nights).is_equal(0)
	assert_int(back.owned_count()).is_equal(2)
	assert_int(back.towers.size()).is_equal(1)
	assert_bool(back.dawn_reached).is_false()
	assert_float(back.best_seconds).is_equal(0.0)
	assert_int(back.run_seed).is_equal(1)
	# A place whose road is closed is not entered, whatever the file says.
	assert_int(back.place).is_equal(Places.STONES)
	assert_bool(Progress.from_save({"progress": []}).is_fresh()).is_true()
	assert_bool(Progress.from_save({}).is_fresh()).is_true()
	assert_int(Progress.from_dict({"nodes": 3, "towers": 4}).owned_count()).is_equal(1)


func test_embers_to_next_names_the_cheapest_reachable_node() -> void:
	var progress: Progress = Progress.new()
	assert_int(progress.embers_to_next(false)).is_equal(SkillTree.cost("ember_1"))
	progress.embers = 5
	assert_int(progress.embers_to_next(false)).is_equal(SkillTree.cost("ember_1") - 5)
	progress.embers = 100
	assert_int(progress.embers_to_next(false)).is_equal(0)
	for id: String in SkillTree.ids():
		progress.owned[id] = true
	assert_int(progress.embers_to_next(true)).is_equal(-1)


func test_every_night_has_its_own_wind_once_the_wind_rises() -> void:
	var progress: Progress = Progress.new()
	assert_float(progress.build_params().wind_power).is_equal(0.0)
	progress.depth = NightParams.WIND_DEPTH
	var angles: Array[float] = []
	for night: int in 6:
		progress.nights = night
		var params: NightParams = progress.build_params()
		assert_float(params.wind_power).is_greater(0.0)
		assert_float(params.wind_angle).is_equal(progress.build_params().wind_angle)
		assert_bool(angles.has(params.wind_angle)).is_false()
		angles.append(params.wind_angle)


func test_the_road_opens_dawn_by_dawn_and_the_demo_has_a_gate() -> void:
	var progress: Progress = Progress.new()
	assert_bool(progress.is_open(Places.STONES)).is_true()
	assert_bool(progress.travel(Places.FEN, true)).is_false()
	progress.set_towers([Vector3(90.0, 0.0, 0.0)])
	progress.depth = 4
	progress.dawn_reached = true
	assert_bool(progress.travel(Places.FEN, false)).is_true()
	assert_int(progress.depth).is_equal(0)
	assert_int(progress.towers.size()).is_equal(0)
	assert_int(progress.build_params().depth).is_equal(Places.BASE_DEPTH[Places.FEN])
	progress.dawn_reached = true
	assert_int(progress.dawn_count()).is_equal(2)
	assert_bool(progress.travel(Places.BRIDGE, false)).is_false()
	assert_bool(progress.travel(Places.BRIDGE, true)).is_true()
	assert_bool(progress.travel(Places.STONES, false)).is_true()
	assert_int(progress.depth).is_equal(4)
	assert_int(progress.towers.size()).is_equal(1)


func test_a_respec_gives_every_ember_back() -> void:
	var progress: Progress = Progress.new()
	progress.embers = 100000
	for id: String in ["pulse", "oil_1", "oath_flame", "flame_oil"]:
		assert_bool(progress.buy(id, true)).override_failure_message(id).is_true()
	assert_array(progress.oaths()).contains_exactly(["flame"])
	assert_array(Array(progress.lit_above("oath_flame"))).is_equal(["oath_flame", "flame_oil"])
	var spent: int = SkillTree.cost("oath_flame") + SkillTree.cost("flame_oil")
	var before: int = progress.embers
	assert_int(progress.unlight("oath_flame")).is_equal(spent)
	assert_int(progress.embers).is_equal(before + spent)
	assert_array(progress.oaths()).is_empty()
	assert_int(progress.unlight(SkillTree.ROOT)).is_equal(0)
	progress.unlight_all()
	assert_int(progress.embers).is_equal(100000)
	assert_int(progress.owned_count()).is_equal(1)


func test_only_one_oath_at_a_time() -> void:
	var progress: Progress = Progress.new()
	progress.embers = 10000000
	for id: String in SkillTree.ids():
		if SkillTree.oath(id).is_empty():
			progress.buy(id, true)
	assert_bool(progress.buy("oath_ash", true)).is_true()
	for other: String in ["oath_flame", "oath_march"]:
		assert_int(progress.check_buy(other, true)).is_equal(Progress.BuyCheck.OTHER_OATH)
	progress.unlight("oath_ash")
	assert_int(progress.check_buy("oath_march", true)).is_equal(Progress.BuyCheck.OK)
	assert_int(progress.check_buy("deep_flame", true)).is_equal(Progress.BuyCheck.NEEDS_DAWN)


func test_a_repeated_night_asks_for_a_twist() -> void:
	var progress: Progress = Progress.new()
	assert_bool(progress.needs_choice()).is_false()
	progress.nights = 4
	assert_bool(progress.needs_choice()).is_false()
	assert_int(progress.choices().size()).is_equal(0)
	progress.tries = 1
	# Nothing is asked before the first survived night.
	assert_bool(progress.needs_choice()).is_false()
	progress.depth = 1
	var offer: PackedStringArray = progress.choices()
	assert_int(offer.size()).is_equal(2)
	assert_bool(offer == progress.choices()).is_true()
	var params: NightParams = progress.build_params(offer[0])
	assert_str(params.modifier).is_equal(offer[0])
	var result: NightResult = _result(false, 5)
	result.modifier = offer[0]
	progress.apply_result(result)
	assert_bool(progress.choices().has(offer[0])).is_false()
	# After a second loss the night may be had without a twist.
	assert_int(progress.tries).is_equal(Progress.REST_TRIES)
	assert_bool(progress.may_rest()).is_true()
	assert_str(progress.build_params(Progress.PLAIN_NIGHT).modifier).is_empty()
	# With the last night open the twists stay a choice next to it.
	progress.depth = Places.NIGHTS_TO_DAWN[0]
	assert_bool(progress.may_rest()).is_false()
	assert_bool(progress.build_params(Progress.LAST_NIGHT).final_night).is_true()
	assert_bool(progress.build_params(progress.choices()[0]).final_night).is_false()


func test_the_tree_shows_one_step_further_until_the_first_dawn() -> void:
	var progress: Progress = Progress.new()
	var seen: int = 0
	for id: String in SkillTree.ids():
		seen += 1 if progress.is_in_sight(id) else 0
		if progress.is_reachable(id):
			assert_bool(progress.is_in_sight(id)).is_true()
	assert_int(seen).is_between(6, 20)
	assert_bool(progress.is_in_sight("deep_flame")).is_false()
	assert_bool(progress.is_in_sight("no_such_node")).is_false()
	progress.place_dawn[Places.STONES] = 1
	for id: String in SkillTree.ids():
		assert_bool(progress.is_in_sight(id)).is_true()


func test_a_lost_last_night_thins_the_next_horde() -> void:
	var progress: Progress = Progress.new()
	progress.place_dawn[Places.STONES] = 1
	progress.place = Places.FEN
	progress.depth = Places.NIGHTS_TO_DAWN[Places.FEN]
	var before: float = progress.build_params(Progress.LAST_NIGHT).horde_mult
	var result: NightResult = _result(false, 5)
	result.final_night = true
	for lost: int in 12:
		progress.apply_result(result)
	var after: float = progress.build_params(Progress.LAST_NIGHT).horde_mult
	var least: float = before * pow(Progress.THINNED, float(Progress.THINNED_MAX))
	assert_float(after).is_equal_approx(least, 0.001)


## The wick remembers, but only until the first dawn.
func test_before_the_first_dawn_lost_nights_bring_the_flame_back() -> void:
	var progress: Progress = Progress.new()
	assert_int(progress.build_params().relights).is_equal(0)
	assert_float(progress.build_params().hold_least).is_greater_equal(8.0)
	progress.apply_result(_result(false, 5))
	assert_int(progress.build_params().relights).is_equal(2)
	for lost: int in 6:
		progress.apply_result(_result(false, 0))
	assert_int(progress.build_params().relights).is_equal(Progress.RELIGHTS)
	var tries: int = progress.tries
	progress.apply_result(_result(true, 5))
	assert_int(progress.tries).is_equal(tries - 1)
	progress.dawn_reached = true
	assert_int(progress.build_params().relights).is_equal(0)
	assert_float(progress.build_params().hold_least).is_equal(0.0)
	progress.apply_result(_result(true, 5))
	assert_int(progress.tries).is_equal(0)


## Every time the flame comes back it throws the horde off, and then the count is spent.
func test_a_dead_flame_comes_back_as_often_as_it_may() -> void:
	var params: NightParams = NightParams.new()
	params.relights = 2
	params.second_wind = 0.5
	var sim: NightSim = NightSim.new(params, 1.0 / 30.0)
	for back: int in 2:
		sim.flame = 0.0
		sim.step(NightInput.new())
		assert_bool(sim.ev_rekindled).is_true()
		assert_float(sim.flame).is_equal_approx(params.flame_max * 0.5, 0.01)
	sim.flame = 0.0
	sim.step(NightInput.new())
	assert_bool(sim.over).is_true()
	assert_bool(sim.survived).is_false()


func test_a_deep_night_counts_only_against_deep_nights() -> void:
	var progress: Progress = Progress.new()
	assert_bool(progress.build_params(Progress.DEEP_NIGHT).endless).is_false()
	progress.dawn_reached = true
	progress.depth = 7
	var params: NightParams = progress.build_params(Progress.DEEP_NIGHT)
	assert_bool(params.endless).is_true()
	assert_bool(params.final_night).is_false()
	assert_int(params.depth).is_equal(Places.LAST_DEPTH[Places.STONES])
	var result: NightResult = _result(false, 60, 900, 130.0)
	result.endless = true
	assert_array(Array(progress.apply_result(result))).contains_exactly(["seconds"])
	assert_float(progress.place_deep[Places.STONES]).is_equal(130.0)
	assert_float(progress.best_seconds).is_equal(0.0)
	assert_int(progress.depth).is_equal(7)
	assert_int(progress.tries).is_equal(0)
	assert_int(progress.embers).is_equal(60)
	result.seconds = 90.0
	assert_array(Array(progress.apply_result(result))).is_empty()
	assert_float(progress.place_deep[Places.STONES]).is_equal(130.0)
	assert_int(progress.deep_nights).is_equal(2)
	var again: Progress = Progress.from_dict(progress.to_dict())
	assert_float(again.place_deep[Places.STONES]).is_equal(130.0)


func test_six_places_end_with_a_boss() -> void:
	assert_int(Places.BOSS.count(EnemyTypes.NONE)).is_equal(2)
	for place: int in Places.COUNT:
		var progress: Progress = Progress.new()
		progress.place = place
		progress.depth = Places.NIGHTS_TO_DAWN[place]
		assert_int(progress.build_params().boss).is_equal(Places.BOSS[place])


func test_deep_lamps_are_what_is_left_after_the_last_dawn() -> void:
	var progress: Progress = Progress.new()
	assert_bool(progress.is_finished()).is_false()
	progress.place_dawn[Places.COUNT - 1] = 1
	assert_bool(progress.is_finished()).is_true()
	assert_int(progress.deep_lamps()).is_equal(0)
	progress.place_deep[Places.FEN] = Progress.DEEP_LAMP_SECONDS
	progress.place_deep[Places.HILL] = Progress.DEEP_LAMP_SECONDS - 1.0
	assert_int(progress.deep_lamps()).is_equal(1)
	assert_bool(progress.has_deep_lamp(Places.FEN)).is_true()
	assert_str(Progress.clock(245.9)).is_equal("4:05")
	var back: Progress = Progress.from_dict(progress.to_dict())
	assert_bool(back.is_finished()).is_true()
	assert_int(back.deep_lamps()).is_equal(1)
