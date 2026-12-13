extends GdUnitTestSuite
## Headless balance run: the bot plays whole campaigns on many seeds and the pacing must
## stay inside sane bounds. Bounds are wide on purpose: they catch a broken economy, not taste.

const SEEDS: int = 8
const MAX_NIGHTS: int = 60


func _campaign(run_seed: int, style: BotPlayer.Style = BotPlayer.Style.MOVING) -> Dictionary:
	var bot: BotPlayer = BotPlayer.new()
	bot.style = style
	var progress: Progress = Progress.new()
	progress.run_seed = run_seed
	var first: NightResult = null
	var first_buy_seconds: float = -1.0
	var first_survived: int = -1
	var first_survived_seconds: float = 0.0
	var peak: int = 0
	while not progress.dawn_reached and progress.nights < MAX_NIGHTS:
		var result: NightResult = bot.play_night(progress)
		if first == null:
			first = result
		if result.survived and first_survived < 0:
			first_survived = progress.nights
			first_survived_seconds = progress.play_seconds
		peak = maxi(peak, result.peak_enemies)
		var bought: PackedStringArray = bot.shop(progress, false)
		if bought.size() > 0 and first_buy_seconds < 0.0:
			first_buy_seconds = progress.play_seconds
	return {
		"progress": progress,
		"first": first,
		"first_buy_seconds": first_buy_seconds,
		"first_survived": first_survived,
		"first_survived_seconds": first_survived_seconds,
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
		var first_survived_seconds: float = run["first_survived_seconds"]
		var peak: int = run["peak"]
		var minutes: float = progress.play_seconds / 60.0
		minutes_sum += minutes
		var note: String = (
			"seed %d: %d nights, %.1f min, first win night %d at %.0f s, peak %d, night 1 %.0f s %d embers"
			% [
				run_seed,
				progress.nights,
				minutes,
				first_survived,
				first_survived_seconds,
				peak,
				first.seconds,
				first.embers
			]
		)
		print(note)
		assert_bool(progress.dawn_reached).override_failure_message(note).is_true()
		assert_float(minutes).override_failure_message(note).is_between(15.0, 45.0)
		assert_int(progress.nights).override_failure_message(note).is_between(14, 45)
		# The first night is a short loss that still pays for a first node.
		assert_bool(first.survived).override_failure_message(note).is_false()
		assert_float(first.seconds).override_failure_message(note).is_between(15.0, 80.0)
		assert_int(first.embers).override_failure_message(note).is_greater_equal(
			SkillTree.cost("ember_1")
		)
		assert_float(first_buy).override_failure_message(note).is_between(1.0, 300.0)
		# The first morning comes after about three minutes of play, not after ten losses.
		assert_int(first_survived).override_failure_message(note).is_between(2, 6)
		assert_float(first_survived_seconds).override_failure_message(note).is_between(60.0, 260.0)
		assert_int(peak).override_failure_message(note).is_between(150, NightSim.MAX_ENEMIES - 1)
		assert_int(progress.total_embers).override_failure_message(note).is_between(10000, 200000)
	assert_float(minutes_sum / float(SEEDS)).is_between(20.0, 38.0)


## Same tree, same nights, same hands on the lantern: the only difference is whether the
## posts follow the horde. The static ring stands as close to the flame as it may, which is
## its best spot (further out it does worse).
func test_moving_posts_clearly_beats_a_static_ring() -> void:
	var moving_wins: int = 0
	var static_wins: int = 0
	var moving_held: float = 0.0
	var static_held: float = 0.0
	var played: int = 0
	for run_seed: int in range(1, 5):
		var progress: Progress = Progress.new()
		progress.run_seed = run_seed
		var mover: BotPlayer = BotPlayer.new()
		while not progress.dawn_reached and progress.nights < MAX_NIGHTS:
			var copy: Progress = Progress.from_dict(progress.to_dict())
			var ring: BotPlayer = BotPlayer.new()
			ring.style = BotPlayer.Style.STATIC
			var still: NightResult = ring.play_night(copy)
			var moved: NightResult = mover.play_night(progress)
			played += 1
			static_wins += 1 if still.survived else 0
			moving_wins += 1 if moved.survived else 0
			static_held += still.held
			moving_held += moved.held
			mover.shop(progress, false)
	var note: String = (
		"same %d nights: moving survives %d (held %.0f%%), static ring %d (held %.0f%%)"
		% [
			played,
			moving_wins,
			moving_held / float(played) * 100.0,
			static_wins,
			static_held / float(played) * 100.0
		]
	)
	print(note)
	assert_int(moving_wins).override_failure_message(note).is_greater_equal(static_wins * 2)
	assert_float(moving_held).override_failure_message(note).is_greater(static_held * 1.15)


func test_a_static_ring_campaign_falls_behind() -> void:
	for run_seed: int in [1, 2, 3]:
		var mover: Progress = _campaign(run_seed)["progress"]
		var ring: Progress = _campaign(run_seed, BotPlayer.Style.STATIC)["progress"]
		var note: String = (
			"seed %d: moving %d nights, static %d nights (dawn %s)"
			% [run_seed, mover.nights, ring.nights, ring.dawn_reached]
		)
		print(note)
		assert_int(ring.nights).override_failure_message(note).is_greater(mover.nights * 5 / 4)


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
