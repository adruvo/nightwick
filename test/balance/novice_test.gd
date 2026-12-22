extends GdUnitTestSuite
## A clumsy newcomer must see the first dawn in a bearable number of nights and win something
## every few nights on the way. More seeds: tools\balance.cmd novice 24.

const SEEDS: int = 8
const MAX_NIGHTS: int = 40
const LEAST_NIGHTS: int = 7
const MOST_NIGHTS: int = 14
const USUAL: PackedInt32Array = [8, 12]
## Nights in a row that may be lost before a morning or a new node comes.
const DROUGHT: int = 3


func test_a_novice_sees_the_first_dawn_in_time() -> void:
	SkillTree.has(SkillTree.ROOT)
	var runs: Array[JourneyRun] = []
	runs.resize(SEEDS)
	var play: Callable = func(index: int) -> void:
		runs[index] = JourneyRun.play_with(NovicePlayer.new(), index + 1, MAX_NIGHTS, 1)
	var group: int = WorkerThreadPool.add_group_task(play, SEEDS, JourneyRun.LANES, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var nights: PackedInt32Array = PackedInt32Array()
	for run: JourneyRun in runs:
		var note: String = run.report()
		print(note)
		assert_bool(run.reached(0)).override_failure_message(note).is_true()
		assert_int(run.nights[0]).override_failure_message(note).is_between(
			LEAST_NIGHTS, MOST_NIGHTS
		)
		assert_int(run.drought).override_failure_message(note).is_less_equal(DROUGHT)
		nights.append(run.nights[0])
	nights.sort()
	print("novice nights: %s" % nights)
	assert_int(nights[SEEDS / 2]).is_between(USUAL[0], USUAL[1])
