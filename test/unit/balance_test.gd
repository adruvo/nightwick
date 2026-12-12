extends GdUnitTestSuite
## Headless balance run: the bot plays whole campaigns on many seeds and the pacing must
## stay inside sane bounds. Bounds are wide on purpose: they catch a broken economy, not taste.

const SEEDS: int = 8
const MAX_NIGHTS: int = 60


func _campaign(run_seed: int) -> Dictionary:
	var bot: BotPlayer = BotPlayer.new()
	var progress: Progress = Progress.new()
	progress.run_seed = run_seed
	var first: NightResult = null
	var first_buy_seconds: float = -1.0
	var first_survived: int = -1
	var peak: int = 0
	while not progress.dawn_reached and progress.nights < MAX_NIGHTS:
		var result: NightResult = bot.play_night(progress)
		if first == null:
			first = result
		if result.survived and first_survived < 0:
			first_survived = progress.nights
		peak = maxi(peak, result.peak_enemies)
		var bought: PackedStringArray = bot.shop(progress, false)
		if bought.size() > 0 and first_buy_seconds < 0.0:
			first_buy_seconds = progress.play_seconds
	return {
		"progress": progress,
		"first": first,
		"first_buy_seconds": first_buy_seconds,
		"first_survived": first_survived,
		"peak": peak,
	}


func test_campaigns_reach_the_dawn_inside_the_slice_length() -> void:
	var minutes_sum: float = 0.0
	for run_seed: int in range(1, SEEDS + 1):
		var run: Dictionary = _campaign(run_seed)
		var progress: Progress = run["progress"]
		var first: NightResult = run["first"]
		var first_buy: float = run["first_buy_seconds"]
		var first_survived: int = run["first_survived"]
		var peak: int = run["peak"]
		var minutes: float = progress.play_seconds / 60.0
		minutes_sum += minutes
		var note: String = (
			"seed %d: %d nights, %.1f min, first win night %d, peak %d, night 1 %.0f s %d embers"
			% [
				run_seed,
				progress.nights,
				minutes,
				first_survived,
				peak,
				first.seconds,
				first.embers
			]
		)
		print(note)
		assert_bool(progress.dawn_reached).override_failure_message(note).is_true()
		assert_float(minutes).override_failure_message(note).is_between(15.0, 45.0)
		assert_int(progress.nights).override_failure_message(note).is_between(12, 40)
		# The first night is a short loss that still pays for a first node.
		assert_bool(first.survived).override_failure_message(note).is_false()
		assert_float(first.seconds).override_failure_message(note).is_between(15.0, 80.0)
		assert_int(first.embers).override_failure_message(note).is_greater_equal(
			SkillTree.cost("ember_1")
		)
		assert_float(first_buy).override_failure_message(note).is_between(1.0, 300.0)
		assert_int(first_survived).override_failure_message(note).is_between(3, 20)
		assert_int(peak).override_failure_message(note).is_between(150, NightSim.MAX_ENEMIES - 1)
		assert_int(progress.total_embers).override_failure_message(note).is_between(10000, 200000)
	assert_float(minutes_sum / float(SEEDS)).is_between(20.0, 38.0)


func test_campaign_is_deterministic() -> void:
	var a: Progress = _campaign(4)["progress"]
	var b: Progress = _campaign(4)["progress"]
	assert_str(JSON.stringify(a.to_dict())).is_equal(JSON.stringify(b.to_dict()))


func test_a_naked_lantern_cannot_win_the_last_night() -> void:
	var progress: Progress = Progress.new()
	progress.owned[SkillTree.DAWN] = true
	var result: NightResult = BotPlayer.new().play_night(progress)
	assert_bool(result.survived).is_false()
	assert_bool(progress.dawn_reached).is_false()
