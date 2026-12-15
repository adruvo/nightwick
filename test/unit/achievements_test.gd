extends GdUnitTestSuite
## Achievements and AchievementBook: what is earned, that it is kept on the device and that
## nothing reaches Valve's test app.


func _local() -> NullBackend:
	var local: NullBackend = NullBackend.new("")
	local.initialize()
	return local


func _won(modifier: String = "", final_night: bool = false) -> NightResult:
	var result: NightResult = NightResult.new()
	result.survived = true
	result.modifier = modifier
	result.final_night = final_night
	return result


func test_thirty_achievements_with_texts() -> void:
	assert_int(Achievements.IDS.size()).is_equal(30)
	assert_int(Achievements.DAWNS.size()).is_equal(Places.COUNT)
	var seen: Dictionary[String, bool] = {}
	for id: String in Achievements.IDS:
		assert_bool(seen.has(id)).is_false()
		seen[id] = true
		assert_bool(Achievements.has(id)).is_true()
		assert_bool(id.begins_with("ACH_")).is_true()
		for locale: String in ["en", "sk"]:
			var texts: Translation = TranslationServer.get_translation_object(locale)
			assert_str(texts.get_message(Achievements.name_key(id))).is_not_empty()
			assert_str(texts.get_message(Achievements.desc_key(id))).is_not_empty()
	assert_bool(Achievements.has("ACH_NOTHING")).is_false()


func test_a_fresh_game_has_earned_nothing() -> void:
	var earned: PackedStringArray = Achievements.earned(
		Progress.new(), Achievements.Tally.new(), null
	)
	assert_int(earned.size()).is_equal(0)


func test_the_road_and_the_tree_are_read_from_the_save() -> void:
	var progress: Progress = Progress.new()
	progress.total_kills = Achievements.KILLS_SOME
	progress.deep_nights = 1
	progress.place_deep[Places.FEN] = Achievements.LONG_DARK_SECONDS
	progress.embers = 100000000
	progress.place_dawn.fill(1)
	for id: String in SkillTree.ids():
		var oath: String = SkillTree.oath(id)
		if oath.is_empty() or oath == "march":
			progress.buy(id, true)
	for place: int in range(Places.BRIDGE, Places.COUNT):
		progress.place_dawn[place] = 0
	var earned: PackedStringArray = Achievements.earned(progress, Achievements.Tally.new(), null)
	for id: String in [
		Achievements.FIRST_NIGHT,
		Achievements.FIRST_DAWN,
		Achievements.MOTH,
		Achievements.KILLS_10K,
		Achievements.DEEP_NIGHT,
		Achievements.DEEP_LAMP,
		Achievements.LONG_DARK,
		Achievements.OATH_MARCH,
		Achievements.HALF_TREE,
	]:
		assert_bool(earned.has(id)).override_failure_message(id).is_true()
	for id: String in [
		Achievements.BRIDGE,
		Achievements.OATH_FLAME,
		Achievements.WHOLE_TREE,
		Achievements.KILLS_100K,
		Achievements.ALL_LAMPS,
		Achievements.NO_HELP,
	]:
		assert_bool(earned.has(id)).override_failure_message(id).is_false()


func test_a_last_night_won_at_the_first_try_counts_from_the_mill_on() -> void:
	var progress: Progress = Progress.new()
	progress.place_dawn[Places.FEN] = 1
	assert_bool(Achievements.won_unhelped(progress)).is_false()
	progress.place_dawn[Places.MILL] = 1
	progress.place_lost[Places.MILL] = 1
	assert_bool(Achievements.won_unhelped(progress)).is_false()
	progress.place_lost[Places.MILL] = 0
	assert_bool(Achievements.won_unhelped(progress)).is_true()


func test_every_twist_must_be_survived_once() -> void:
	var tally: Achievements.Tally = Achievements.Tally.new()
	for id: String in NightModifiers.IDS:
		var progress: Progress = Progress.new()
		var before: PackedStringArray = Achievements.earned(progress, tally, null)
		assert_bool(before.has(Achievements.ALL_TWISTS)).is_false()
		var lost: NightResult = _won(id)
		lost.survived = false
		Achievements.count(tally, lost)
		Achievements.count(tally, _won(id))
	assert_int(tally.nights_won).is_equal(NightModifiers.IDS.size())
	var earned: PackedStringArray = Achievements.earned(Progress.new(), tally, null)
	assert_bool(earned.has(Achievements.ALL_TWISTS)).is_true()
	assert_bool(earned.has(Achievements.FIRST_TWIST)).is_true()
	assert_int(Achievements.twist_bit("nothing")).is_equal(0)


func test_a_night_earns_the_horde_and_the_whole_flame() -> void:
	var result: NightResult = _won()
	result.peak_enemies = Achievements.HORDE_AT_ONCE
	result.depth = Achievements.WHOLE_FLAME_DEPTH
	result.whole_flame = true
	var earned: PackedStringArray = Achievements.earned(
		Progress.new(), Achievements.Tally.new(), result
	)
	assert_bool(earned.has(Achievements.GREAT_HORDE)).is_true()
	assert_bool(earned.has(Achievements.WHOLE_FLAME)).is_true()
	result.survived = false
	earned = Achievements.earned(Progress.new(), Achievements.Tally.new(), result)
	assert_bool(earned.has(Achievements.GREAT_HORDE)).is_false()


func test_the_whole_flame_is_told_by_the_night() -> void:
	var params: NightParams = NightParams.new()
	params.horde_mult = 0.0
	params.duration = 1.0
	var sim: NightSim = NightSim.new(params, 1.0 / 30.0)
	for tick: int in 40:
		sim.step(NightInput.new())
	assert_bool(sim.result().whole_flame).is_true()
	var bitten: NightSim = NightSim.new(params, 1.0 / 30.0)
	bitten.flame -= 1.0
	assert_bool(bitten.result().whole_flame).is_false()


func test_the_book_unlocks_once_and_keeps_counting_on_the_device() -> void:
	var local: NullBackend = _local()
	var book: AchievementBook = AchievementBook.new(local, local)
	var progress: Progress = Progress.new()
	var fresh: PackedStringArray = book.record(progress, _won(NightModifiers.TEMPEST))
	assert_array(Array(fresh)).is_equal([Achievements.FIRST_NIGHT, Achievements.FIRST_TWIST])
	assert_int(book.record(progress, _won()).size()).is_equal(0)
	assert_bool(book.is_unlocked(Achievements.FIRST_NIGHT)).is_true()
	assert_int(book.unlocked_count()).is_equal(2)
	assert_int(book.tally().nights_won).is_equal(2)
	progress.place_dawn[Places.STONES] = 1
	assert_array(Array(book.record(progress, null))).is_equal([Achievements.FIRST_DAWN])
	assert_int(book.tally().nights_won).is_equal(2)


func test_the_book_writes_nothing_to_the_shared_steam_test_app() -> void:
	var steam: FakeSteam = FakeSteam.new()
	var backend: SteamBackend = SteamBackend.new(steam, GameConfig.STEAM_TEST_APP_ID)
	backend.initialize()
	for step: int in 6:
		backend.tick()
	steam.calls.clear()
	var local: NullBackend = _local()
	var book: AchievementBook = AchievementBook.new(backend, local)
	assert_int(book.record(Progress.new(), _won()).size()).is_equal(1)
	assert_bool(local.is_achievement_unlocked(Achievements.FIRST_NIGHT)).is_true()
	if not GameConfig.may_write_to_platform("steam"):
		assert_array(Array(steam.calls)).is_empty()


func test_the_book_tells_a_platform_that_may_hear_it() -> void:
	var platform: NullBackend = _local()
	var book: AchievementBook = AchievementBook.new(platform, _local())
	book.record(Progress.new(), _won())
	assert_bool(platform.is_achievement_unlocked(Achievements.FIRST_NIGHT)).is_true()
