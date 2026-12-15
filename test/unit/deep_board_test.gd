extends GdUnitTestSuite
## DeepBoard: the local list of the longest deep nights, and what may leave the device.


func _runs() -> NullBackend:
	var runs: NullBackend = NullBackend.new("")
	runs.initialize()
	return runs


func test_every_run_is_ranked_in_its_place() -> void:
	var runs: NullBackend = _runs()
	var board: DeepBoard = DeepBoard.new(runs, runs)
	board.submit(Places.STONES, 95.4, DeepBoard.run_id(7, 20), 20)
	board.submit(Places.STONES, 140.0, DeepBoard.run_id(7, 24), 24)
	board.submit(Places.STONES, 110.0, DeepBoard.run_id(7, 26), 26)
	board.submit(Places.FEN, 300.0, DeepBoard.run_id(7, 28), 28)
	var top: Array[LeaderboardEntry] = board.top(Places.STONES)
	assert_int(top.size()).is_equal(3)
	assert_int(top[0].score).is_equal(140)
	assert_str(top[0].player_name).is_equal("24")
	assert_int(board.rank(Places.STONES, DeepBoard.run_id(7, 26))).is_equal(2)
	assert_int(board.rank(Places.STONES, DeepBoard.run_id(7, 99))).is_equal(0)
	assert_int(board.top(Places.STONES, 2).size()).is_equal(2)
	assert_int(board.top(Places.BRIDGE).size()).is_equal(0)


func test_a_night_without_a_second_is_not_listed() -> void:
	var runs: NullBackend = _runs()
	var board: DeepBoard = DeepBoard.new(runs, runs)
	board.submit(Places.STONES, 0.4, "a", 1)
	assert_int(board.top(Places.STONES).size()).is_equal(0)


func test_the_list_survives_a_restart() -> void:
	var path: String = create_temp_dir("deep_board").path_join("platform.json")
	var first: NullBackend = NullBackend.new(path)
	first.initialize()
	DeepBoard.new(first, first).submit(Places.ICE, 77.0, DeepBoard.run_id(1, 60), 60)
	var second: NullBackend = NullBackend.new(path)
	second.initialize()
	var top: Array[LeaderboardEntry] = DeepBoard.new(second, second).top(Places.ICE)
	assert_int(top.size()).is_equal(1)
	assert_int(top[0].score).is_equal(77)


## While the game borrows app id 480 the list stays on the device.
func test_nothing_is_sent_to_the_shared_steam_test_app() -> void:
	var steam: FakeSteam = FakeSteam.new()
	var backend: SteamBackend = SteamBackend.new(steam, GameConfig.STEAM_TEST_APP_ID)
	backend.initialize()
	for step: int in 6:
		backend.tick()
	steam.calls.clear()
	var board: DeepBoard = DeepBoard.new(backend, _runs())
	board.submit(Places.STONES, 120.0, DeepBoard.run_id(1, 30), 30)
	for step: int in 6:
		backend.tick()
	assert_int(board.top(Places.STONES).size()).is_equal(1)
	if not GameConfig.may_write_to_platform("steam"):
		assert_array(Array(steam.calls)).is_empty()


func test_the_board_of_everyone_falls_back_to_the_device_on_the_test_app() -> void:
	var steam: FakeSteam = FakeSteam.new()
	var backend: SteamBackend = SteamBackend.new(steam, GameConfig.STEAM_TEST_APP_ID)
	backend.initialize()
	var board: DeepBoard = DeepBoard.new(backend, _runs())
	var answers: Array[bool] = []
	board.global_received.connect(
		func(place: int, entries: Array[LeaderboardEntry], available: bool) -> void:
			assert_int(place).is_equal(Places.FEN)
			assert_int(entries.size()).is_equal(0)
			answers.append(available)
	)
	board.fetch_global(Places.FEN)
	assert_bool(board.has_global()).is_false()
	assert_array(answers).is_equal([false])
	var alone: NullBackend = _runs()
	assert_bool(DeepBoard.new(alone, alone).has_global()).is_false()


func test_the_board_of_everyone_answers_for_its_place() -> void:
	var everyone: NullBackend = _runs()
	everyone.submit_score(DeepBoard.board(Places.MILL), 200)
	var board: DeepBoard = DeepBoard.new(everyone, _runs())
	assert_bool(board.has_global()).is_true()
	var got: Array[int] = []
	board.global_received.connect(
		func(place: int, entries: Array[LeaderboardEntry], available: bool) -> void:
			assert_bool(available).is_true()
			got.append(place)
			got.append(entries.size())
			got.append(entries[0].score if entries.size() > 0 else 0)
	)
	board.fetch_global(Places.MILL)
	assert_array(got).is_equal([Places.MILL, 1, 200])
	everyone.fetch_top(DeepBoard.board(Places.MILL))
	assert_int(got.size()).is_equal(3)
