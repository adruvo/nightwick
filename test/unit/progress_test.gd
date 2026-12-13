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
	assert_bool(progress.can_buy_anything(true)).is_false()
	assert_bool(progress.is_last_night()).is_false()


func test_buy_checks_every_reason() -> void:
	var progress: Progress = Progress.new()
	assert_int(progress.check_buy("nothing", true)).is_equal(Progress.BuyCheck.UNKNOWN)
	assert_int(progress.check_buy(SkillTree.ROOT, true)).is_equal(Progress.BuyCheck.OWNED)
	assert_int(progress.check_buy("flame_2", true)).is_equal(Progress.BuyCheck.LOCKED)
	assert_int(progress.check_buy("ember_1", true)).is_equal(Progress.BuyCheck.POOR)
	assert_bool(progress.buy("ember_1", true)).is_false()
	progress.embers = SkillTree.cost("ember_1") + 1
	assert_bool(progress.can_buy_anything(true)).is_true()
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
	assert_bool(progress.has_node(SkillTree.DAWN)).is_true()
	var full_node: String = "deep_flame"
	assert_int(progress.check_buy(full_node, false)).is_equal(Progress.BuyCheck.FULL_GAME_ONLY)
	assert_bool(progress.can_buy_anything(false)).is_false()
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
	progress.owned[SkillTree.DAWN] = true
	progress.depth = 9
	assert_bool(progress.is_last_night()).is_true()
	var params: NightParams = progress.build_params()
	assert_bool(params.final_night).is_true()
	assert_int(params.depth).is_equal(Progress.LAST_NIGHT_DEPTH)
	assert_float(params.duration).is_equal(NightParams.LAST_NIGHT_SECONDS)
	var result: NightResult = _result(true, 5)
	result.final_night = true
	result.depth = params.depth
	progress.apply_result(result)
	assert_bool(progress.dawn_reached).is_true()
	assert_bool(progress.is_last_night()).is_false()
	assert_int(progress.depth).is_equal(10)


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
				"towers": [{"x": 1, "y": 2, "type": 99}, "junk", {"x": 50, "y": 60, "type": 1}],
				"dawn_reached": "yes",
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
