extends GdUnitTestSuite
## The lanes that bot runs share.


func test_every_run_is_played_once() -> void:
	var played: PackedInt32Array = PackedInt32Array()
	played.resize(9)
	var play: Callable = func(index: int) -> void: played[index] += index + 1
	BotLanes.run(play, played.size())
	assert_array(played).is_equal(PackedInt32Array([1, 2, 3, 4, 5, 6, 7, 8, 9]))
