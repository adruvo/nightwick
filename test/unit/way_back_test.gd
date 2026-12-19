extends GdUnitTestSuite
## The second road: who waits where, what a candle is worth and how oaths are changed.


func _finished(oath: String = "flame") -> Progress:
	var progress: Progress = Progress.new()
	for place: int in Places.COUNT:
		progress.place_dawn[place] = 1
	progress.dawn_reached = true
	progress.embers = 10000000
	for id: String in SkillTree.ids():
		var of: String = SkillTree.oath(id)
		if of.is_empty() or of == oath:
			progress.buy(id, true)
	return progress


func _night(progress: Progress, oath: String, survived: bool) -> void:
	var params: NightParams = progress.build_params(WayBack.CHOICE + oath)
	var result: NightResult = NightResult.new()
	result.place = progress.place
	result.candle = params.candle
	result.survived = survived
	result.seconds = 90.0
	progress.apply_result(result)


func test_every_place_gets_a_boss_that_never_stood_there() -> void:
	assert_int(WayBack.BOSS.size()).is_equal(Places.COUNT)
	assert_int(WayBack.HORDE.size()).is_equal(Places.COUNT)
	assert_int(WayBack.ALL).is_equal(Places.COUNT * SkillTree.OATHS.size())
	for place: int in Places.COUNT:
		assert_int(WayBack.BOSS[place]).is_not_equal(Places.BOSS[place])


func test_every_oath_meets_another_twist_in_a_place() -> void:
	for place: int in Places.COUNT:
		var seen: PackedStringArray = PackedStringArray()
		for oath: String in SkillTree.OATHS:
			var id: String = WayBack.twist(place, oath)
			assert_bool(seen.has(id)).is_false()
			assert_str(tr(NightModifiers.name_key(id))).is_not_equal(NightModifiers.name_key(id))
			seen.append(id)
			# This road is about posts that walk, and the weaver falls to nothing else.
			assert_str(id).is_not_equal(NightModifiers.ROOTED)
	assert_str(WayBack.twist(Places.FEN, "nothing")).is_empty()
	assert_str(WayBack.twist(-1, "flame")).is_empty()


func test_the_twists_of_the_way_back_argue_with_the_oath() -> void:
	var against: Dictionary[String, int] = {}
	for place: int in Places.COUNT:
		for oath: String in SkillTree.OATHS:
			if NightModifiers.argues(WayBack.twist(place, oath)) == oath:
				against[oath] = against.get(oath, 0) + 1
	for oath: String in SkillTree.OATHS:
		assert_int(against.get(oath, 0)).override_failure_message(oath).is_greater_equal(4)
	# The ash lit nearly every candle at the first try: every place now argues with it.
	assert_int(against.get("ash", 0)).is_equal(Places.COUNT)


func test_the_way_back_opens_after_the_last_dawn_for_the_sworn_oath() -> void:
	var progress: Progress = _finished("march")
	assert_array(Array(WayBack.offers(progress))).contains_exactly(["march"])
	progress.place_dawn[Places.HILL] = 0
	assert_int(WayBack.offers(progress).size()).is_equal(0)
	assert_str(progress.build_params(WayBack.CHOICE + "march").candle).is_empty()


func test_a_candle_night_has_its_own_rules() -> void:
	var progress: Progress = _finished()
	progress.travel(Places.FEN, true)
	var params: NightParams = progress.build_params(WayBack.CHOICE + "flame")
	assert_str(params.candle).is_equal("flame")
	assert_int(params.boss).is_equal(EnemyTypes.STAG)
	assert_str(params.modifier).is_equal(NightModifiers.LOW_WICK)
	assert_int(params.depth).is_equal(WayBack.FIRST_DEPTH)
	assert_float(params.duration).is_equal(WayBack.SECONDS)
	# Not sworn, so not offered.
	assert_str(progress.build_params(WayBack.CHOICE + "ash").candle).is_empty()


func test_the_way_back_is_deeper_while_the_ash_burns() -> void:
	var flame: Progress = _finished("flame")
	var ash: Progress = _finished("ash")
	assert_int(WayBack.depth(ash)).is_equal(WayBack.depth(flame) + WayBack.DEEPER_WITH_ASH)
	ash.travel(Places.FEN, true)
	var params: NightParams = ash.build_params(WayBack.CHOICE + "ash")
	assert_int(params.depth).is_equal(WayBack.FIRST_DEPTH + WayBack.DEEPER_WITH_ASH)


func test_the_march_beside_the_ash_is_deeper_still() -> void:
	var flame_ash: Progress = _finished("flame")
	var march_ash: Progress = _finished("march")
	for progress: Progress in [flame_ash, march_ash]:
		progress.place_candles.fill(1 << SkillTree.OATHS.find("ash"))
		OathBook.swear(progress, "ash", true)
		assert_int(progress.oaths().size()).is_equal(2)
	assert_int(WayBack.depth(march_ash)).is_equal(
		WayBack.depth(flame_ash) + WayBack.DEEPER_MARCH_AND_ASH
	)


func test_a_lost_candle_night_leaves_the_next_one_easier_and_the_road_as_it_was() -> void:
	var progress: Progress = _finished()
	var depth: int = progress.depth
	var full: NightParams = progress.build_params(WayBack.CHOICE + "flame")
	_night(progress, "flame", false)
	var again: NightParams = progress.build_params(WayBack.CHOICE + "flame")
	assert_int(WayBack.candles(progress)).is_equal(0)
	assert_float(again.horde_mult).is_less(full.horde_mult)
	assert_float(again.boss_wounds).is_greater(full.boss_wounds)
	assert_int(progress.depth).is_equal(depth)


func test_a_survived_night_lights_one_candle_once_and_it_is_saved() -> void:
	var progress: Progress = _finished()
	_night(progress, "flame", true)
	assert_bool(WayBack.has_candle(progress, Places.STONES, "flame")).is_true()
	assert_bool(WayBack.has_candle(progress, Places.STONES, "ash")).is_false()
	assert_int(WayBack.offers(progress).size()).is_equal(0)
	var loaded: Progress = Progress.from_dict(progress.to_dict())
	assert_int(WayBack.candles(loaded)).is_equal(1)
	assert_int(WayBack.candles_at(loaded, Places.STONES)).is_equal(1)


func test_a_save_without_candles_starts_the_way_back_dark() -> void:
	var data: Dictionary = _finished().to_dict()
	var places: Dictionary = data["places"]
	for key: Variant in places:
		var record: Dictionary = places[key]
		record.erase("candles")
		record.erase("dusk")
	var loaded: Progress = Progress.from_dict(data)
	assert_int(WayBack.candles(loaded)).is_equal(0)
	assert_bool(loaded.is_finished()).is_true()


func test_candles_let_more_oaths_burn_at_once() -> void:
	var progress: Progress = _finished()
	assert_bool(OathBook.is_barred(progress, "ash")).is_true()
	assert_int(progress.check_buy("oath_ash", true)).is_equal(Progress.BuyCheck.OTHER_OATH)
	progress.place_candles.fill(1)
	assert_int(WayBack.candles(progress)).is_equal(WayBack.SECOND_OATH)
	assert_int(WayBack.oaths_allowed(progress)).is_equal(2)
	assert_bool(OathBook.is_barred(progress, "ash")).is_false()
	assert_bool(progress.buy("oath_ash", true)).is_true()
	assert_array(Array(progress.oaths())).contains_exactly_in_any_order(["flame", "ash"])
	assert_bool(OathBook.is_barred(progress, "march")).is_true()
	assert_int(WayBack.depth(progress)).is_greater(WayBack.FIRST_DEPTH + WayBack.DEEPER_WITH_TWO)
	progress.place_candles.fill(7)
	assert_int(WayBack.oaths_allowed(progress)).is_equal(3)
	assert_bool(OathBook.is_barred(progress, "march")).is_false()


func test_an_oath_is_changed_in_one_go_for_the_full_price() -> void:
	var progress: Progress = _finished("flame")
	progress.embers = 0
	assert_str(OathBook.gives_way(progress)).is_equal("flame")
	var lit: int = OathBook.swear(progress, "ash", true)
	assert_array(Array(progress.oaths())).contains_exactly(["ash"])
	assert_int(lit).is_greater(0)
	for id: String in SkillTree.ids():
		if progress.has_node(id):
			assert_str(SkillTree.oath(id)).is_not_equal("flame")


func test_the_oath_that_has_its_candle_here_gives_way() -> void:
	var progress: Progress = _finished("flame")
	progress.place_candles.fill(1)
	OathBook.swear(progress, "ash", true)
	assert_str(OathBook.gives_way(progress)).is_equal("flame")
	progress.place_candles.fill(4)
	assert_str(OathBook.gives_way(progress)).is_equal("ash")
