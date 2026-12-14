extends GdUnitTestSuite
## The question the whole game stands on: do posts that follow the horde beat a static ring?
## More seeds: tools\balance.cmd duel 6.

## The duel wins are small numbers, and another system rounds a little differently and plays
## other nights, so one seed would be luck.
const DUEL_SEEDS: int = 3
const MAX_NIGHTS: int = 60


## Same tree, same nights, same hands on the lantern: the only difference is whether the
## posts follow the horde, one by one or all together. It must pay twice over, with every
## oath and in every place.
##
## A build machine with two cores needs minutes for five places, hence the timeout.
func test_posts_that_follow_the_horde_beat_a_static_ring(_timeout: int = 1800000) -> void:
	var duels: Array[StyleDuel] = []
	duels.resize(SkillTree.OATHS.size() * DUEL_SEEDS)
	var play: Callable = func(index: int) -> void:
		duels[index] = _duel(SkillTree.OATHS[index / DUEL_SEEDS], 1 + index % DUEL_SEEDS)
	var group: int = WorkerThreadPool.add_group_task(play, duels.size(), JourneyRun.LANES, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var total: StyleDuel = StyleDuel.new()
	total.oath = "every oath"
	for at: int in SkillTree.OATHS.size():
		var sum: StyleDuel = StyleDuel.new()
		sum.oath = SkillTree.OATHS[at]
		for index: int in DUEL_SEEDS:
			sum.take(duels[at * DUEL_SEEDS + index])
		print(sum.report())
		_moving_pays(sum, Places.NONE)
		total.take(sum)
	print(total.report())
	for place: int in Places.COUNT:
		assert_int(total.nights[place]).override_failure_message(total.report()).is_greater(0)
		_moving_pays(total, place)


func _moving_pays(duel: StyleDuel, place: int) -> void:
	var note: String = "place %d: %s" % [place, duel.report()]
	var still: int = duel.won(BotPlayer.Style.STATIC, place)
	for style: BotPlayer.Style in [BotPlayer.Style.MOVING, BotPlayer.Style.MARCHING]:
		assert_float(float(duel.won(style, place))).override_failure_message(note).is_greater(
			float(still) * 2.0
		)


static func _duel(oath: String, run_seed: int) -> StyleDuel:
	var duel: StyleDuel = StyleDuel.new()
	duel.oath = oath
	duel.play(run_seed, MAX_NIGHTS)
	return duel
