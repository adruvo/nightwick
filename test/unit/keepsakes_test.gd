extends GdUnitTestSuite
## What a night leaves behind: when, what, how long it stays and what an old save makes of it.


func _at(place: int, nights: int = 40) -> Progress:
	var progress: Progress = Progress.new()
	for before: int in place:
		progress.place_dawn[before] = 1
	progress.place = place
	progress.nights = nights
	progress.run_seed = 7
	return progress


func _night(survived: bool, held: float, final_night: bool = false) -> NightResult:
	var result: NightResult = NightResult.new()
	result.survived = survived
	result.held = held
	result.final_night = final_night
	result.seconds = 80.0 * held
	return result


func test_every_kind_has_words_a_sign_and_does_what_it_says() -> void:
	for id: String in Keepsakes.ids():
		assert_bool(PictureSheet.has(Keepsakes.icon(id))).override_failure_message(id).is_true()
		for key: String in [Keepsakes.name_key(id), Keepsakes.desc_key(id)]:
			assert_str(tr(key)).is_not_equal(key)
		assert_int(Keepsakes.most(id)).is_greater(0)
		for effect: String in Keepsakes.effects(id):
			var value: float = Keepsakes.effects(id)[effect]
			var known: bool = NightParams.new().apply(effect, value)
			assert_bool(known).override_failure_message(effect).is_true()
		var cards: KeepsakeCards = auto_free(KeepsakeCards.new(Progress.new()))
		assert_str(cards.gain(id)).override_failure_message(id).is_not_empty()
	assert_bool(Keepsakes.has("nothing")).is_false()
	assert_int(Keepsakes.most("nothing")).is_equal(0)


func test_won_and_lost_nights_leave_something_from_the_mill_on() -> void:
	for survived: bool in [true, false]:
		var early: Progress = _at(Places.BRIDGE)
		early.apply_result(_night(survived, 0.6))
		assert_int(Keepsakes.offer(early).size()).is_equal(0)
		for place: int in range(Keepsakes.FROM, Places.COUNT):
			var progress: Progress = _at(place)
			progress.apply_result(_night(survived, 0.6))
			var offered: PackedStringArray = Keepsakes.offer(progress)
			assert_int(offered.size()).is_equal(2)
			assert_str(offered[0]).is_not_equal(offered[1])
			assert_bool(offered == Keepsakes.offer(progress)).is_true()


func test_a_night_left_at_once_leaves_nothing() -> void:
	var progress: Progress = _at(Places.ICE)
	progress.apply_result(_night(false, 0.05))
	assert_bool(progress.find_owed).is_false()


func test_one_is_taken_and_works_until_the_dawn() -> void:
	var progress: Progress = _at(Places.MILL)
	var before: NightParams = progress.build_params(Progress.PLAIN_NIGHT)
	progress.keepsakes = {"flint": 1, "pane": 2}
	var after: NightParams = progress.build_params(Progress.PLAIN_NIGHT)
	assert_float(after.damage_mult).is_equal_approx(before.damage_mult * 1.06, 0.001)
	assert_float(after.light_radius).is_equal_approx(before.light_radius + 16.0, 0.001)
	progress.apply_result(_night(true, 1.0))
	var offered: PackedStringArray = Keepsakes.offer(progress)
	assert_bool(Keepsakes.take(progress, "nothing")).is_false()
	var had: int = Keepsakes.count(progress, offered[1])
	assert_bool(Keepsakes.take(progress, offered[1])).is_true()
	assert_int(Keepsakes.count(progress, offered[1])).is_equal(had + 1)
	assert_bool(Keepsakes.take(progress, offered[0])).is_false()
	progress.apply_result(_night(true, 1.0, true))
	assert_bool(progress.dawn_reached).is_true()
	assert_int(progress.keepsakes.size()).is_equal(0)
	assert_bool(progress.find_owed).is_false()


func test_what_changes_play_is_offered_first() -> void:
	var ruled: int = 0
	for id: String in Keepsakes.ids():
		ruled += 0 if Keepsakes.is_small(id) else 1
	assert_int(ruled).is_equal(8)
	for nights: int in 30:
		var progress: Progress = _at(Places.ICE, nights)
		progress.owned["pulse"] = true
		progress.find_owed = true
		for id: String in Keepsakes.offer(progress):
			assert_bool(Keepsakes.is_small(id)).override_failure_message(id).is_false()


func test_the_valve_waits_for_the_backdraft() -> void:
	for nights: int in 40:
		var progress: Progress = _at(Places.ICE, nights)
		progress.find_owed = true
		assert_bool(Keepsakes.offer(progress).has("valve")).is_false()


func test_an_old_save_keeps_its_small_things_and_they_work() -> void:
	var old: Dictionary = _at(Places.WOOD).to_dict()
	old["keepsakes"] = {"flint": 3, "pane": 1, "match": 1, "salt": 2}
	var progress: Progress = Progress.from_dict(old)
	assert_int(progress.keepsakes.size()).is_equal(4)
	assert_int(Keepsakes.count(progress, "flint")).is_equal(3)
	var params: NightParams = progress.build_params(Progress.PLAIN_NIGHT)
	assert_float(params.damage_mult).is_equal_approx(1.06 * 1.06 * 1.06, 0.001)
	assert_int(params.relights).is_equal(1)
	assert_str(Keepsakes.tonight(progress)).is_empty()
	progress.keepsakes["rim"] = 1
	assert_str(Keepsakes.tonight(progress)).is_equal("rim")


func test_nothing_is_offered_more_often_than_it_can_be_taken() -> void:
	var progress: Progress = _at(Places.WOOD)
	for id: String in Keepsakes.ids():
		progress.keepsakes[id] = Keepsakes.most(id)
	progress.keepsakes["salt"] = 1
	progress.apply_result(_night(false, 0.5))
	assert_array(Array(Keepsakes.offer(progress))).contains_exactly(["salt"])
	assert_bool(Keepsakes.take(progress, "salt")).is_true()
	progress.keepsakes["salt"] = Keepsakes.most("salt")
	progress.apply_result(_night(false, 0.5))
	assert_bool(progress.find_owed).is_false()


func test_places_with_a_dawn_do_not_know_them() -> void:
	var progress: Progress = _at(Places.HILL)
	progress.keepsakes = {"flint": 3}
	progress.place = Places.STONES
	assert_float(progress.build_params(Progress.DEEP_NIGHT).damage_mult).is_equal(1.0)
	progress.apply_result(_night(true, 1.0))
	assert_bool(progress.find_owed).is_false()
	# What waits at the place of the road does not burn in a night somewhere behind.
	assert_int(Keepsakes.count(progress, "flint")).is_equal(3)


func test_the_bot_takes_what_helps_the_posts() -> void:
	var progress: Progress = _at(Places.ICE)
	assert_str(BotPlayer.new().take_find(progress)).is_empty()
	progress.find_owed = true
	var offered: PackedStringArray = Keepsakes.offer(progress)
	var taken: String = BotPlayer.new().take_find(progress)
	assert_bool(offered.has(taken)).is_true()
	assert_int(Keepsakes.count(progress, taken)).is_equal(1)
	assert_int(BotPlayer.FINDS.size()).is_equal(Keepsakes.TABLE.size())


func test_the_save_keeps_them_and_an_old_one_starts_without() -> void:
	var progress: Progress = _at(Places.MILL)
	progress.keepsakes = {"wick": 2}
	progress.find_owed = true
	var text: String = JSON.stringify(progress.to_dict())
	var data: Dictionary = JSON.parse_string(text)
	var back: Progress = Progress.from_dict(data)
	assert_int(Keepsakes.count(back, "wick")).is_equal(2)
	assert_bool(Keepsakes.offer(back) == Keepsakes.offer(progress)).is_true()
	data["keepsakes"] = {"wick": 99, "nothing": 2, "salt": "many", "pane": -4}
	back = Progress.from_dict(data)
	assert_int(Keepsakes.count(back, "wick")).is_equal(Keepsakes.most("wick"))
	assert_int(back.keepsakes.size()).is_equal(1)
	data.erase("keepsakes")
	data.erase("find_owed")
	back = Progress.from_dict(data)
	assert_int(back.keepsakes.size()).is_equal(0)
	assert_bool(back.find_owed).is_false()


func test_the_numbers_of_the_tree_know_what_is_kept() -> void:
	var progress: Progress = _at(Places.MILL)
	var before: String = NodeChange.overview(progress, SkillTree.ROOT)[0].after
	progress.keepsakes = {"pane": 3}
	assert_str(NodeChange.overview(progress, SkillTree.ROOT)[0].after).is_not_equal(before)
	assert_str(NodeChange.name_of("radius_add")).is_equal("CHANGE_LIGHT")
	assert_str(NodeChange.name_of("second_wind")).is_empty()
