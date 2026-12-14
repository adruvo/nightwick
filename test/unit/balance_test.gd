extends GdUnitTestSuite
## Headless balance run: bots with three different builds play the whole journey and must
## stay inside sane bounds and close to each other. Bounds are wide on purpose: they catch a
## broken economy, not taste. More seeds: tools\balance.cmd.

const SEEDS: PackedInt32Array = [1, 2, 3, 4]
## The duel wins are small numbers, and another system rounds a little differently and plays
## other nights, so one seed would be luck.
const DUEL_SEEDS: int = 3
const MAX_NIGHTS: int = 60
## Minutes of bot play a place may take, per seed.
const LEAST: PackedFloat32Array = [13.0, 4.0, 4.0, 4.0, 4.0]
const MOST: PackedFloat32Array = [30.0, 20.0, 26.0, 26.0, 26.0]
## No build may need more than this many times the minutes of another one.
const SPREAD: float = 1.5

static var _runs: Array[JourneyRun] = []


## Every build on every seed. The sim is plain data, so a few play at once.
func before() -> void:
	SkillTree.has(SkillTree.ROOT)
	_runs.clear()
	_runs.resize(SEEDS.size() * SkillTree.OATHS.size())
	var group: int = WorkerThreadPool.add_group_task(_play, _runs.size(), JourneyRun.LANES, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	for run: JourneyRun in _runs:
		print(run.report())


func after() -> void:
	_runs.clear()


static func _play(index: int) -> void:
	var run_seed: int = SEEDS[index % SEEDS.size()]
	_runs[index] = JourneyRun.play(run_seed, SkillTree.OATHS[index / SEEDS.size()], MAX_NIGHTS)


func test_every_build_sees_every_dawn_in_time() -> void:
	for run: JourneyRun in _runs:
		var note: String = run.report()
		for place: int in Places.COUNT:
			assert_bool(run.reached(place)).override_failure_message(note).is_true()
			assert_float(run.minutes[place]).override_failure_message(note).is_between(
				LEAST[place], MOST[place]
			)
		assert_int(run.peak).override_failure_message(note).is_between(
			300, NightSim.MAX_ENEMIES - 1
		)


func test_no_build_is_much_faster_than_another() -> void:
	for place: int in Places.COUNT:
		var average: PackedFloat32Array = [0.0, 0.0, 0.0]
		for index: int in _runs.size():
			average[index / SEEDS.size()] += _runs[index].minutes[place] / float(SEEDS.size())
		var sorted: PackedFloat32Array = average.duplicate()
		sorted.sort()
		var note: String = "%s: %s" % [Places.IDS[place], average]
		print(note)
		assert_float(sorted[2] / sorted[0]).override_failure_message(note).is_less_equal(SPREAD)


## The first night is a short loss that still pays for a first node, and the first morning
## comes after about three minutes of play, not after ten losses.
func test_the_first_minutes() -> void:
	for run: JourneyRun in _runs:
		var note: String = run.report()
		assert_bool(run.first.survived).override_failure_message(note).is_false()
		assert_float(run.first.seconds).override_failure_message(note).is_between(15.0, 80.0)
		assert_int(run.first.embers).override_failure_message(note).is_greater_equal(
			SkillTree.cost("ember_1")
		)
		assert_int(run.first_survived).override_failure_message(note).is_between(2, 6)
		assert_float(run.first_survived_seconds).override_failure_message(note).is_between(
			60.0, 260.0
		)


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


func test_a_night_is_deterministic() -> void:
	var dumps: PackedStringArray = PackedStringArray()
	for copy: int in 2:
		var run: JourneyRun = JourneyRun.play(4, "march", 6, 1)
		assert_bool(run.reached(0)).is_false()
		dumps.append(JSON.stringify(run.progress.to_dict()))
	assert_str(dumps[0]).is_equal(dumps[1])


func test_a_naked_lantern_cannot_win_the_last_night() -> void:
	for place: int in Places.COUNT:
		var progress: Progress = Progress.new()
		progress.place = place
		progress.depth = Places.NIGHTS_TO_DAWN[place]
		var result: NightResult = BotPlayer.new().play_night(progress)
		assert_bool(result.final_night).is_true()
		assert_bool(result.survived).is_false()
		assert_bool(progress.dawn_reached).is_false()
