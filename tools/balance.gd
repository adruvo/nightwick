extends SceneTree
## Balance table for one build: plays the whole journey on a few seeds without a window.
##
## Run: tools\balance.cmd flame 4 1 log      (oath, seeds, first seed, every night)
## With all instead of an oath every oath plays, a few journeys at once.
## With duel instead of an oath the same nights are played with three kinds of hands, for
## every oath named after it or for all of them.
## With novice a clumsy newcomer walks to the first dawn.
## With all add phone for the packs that phones get instead of single nightmares.
## With all add until=2 to stop after the second place.
## Add static or moving for the other two ways to handle the posts.

const MAX_NIGHTS: int = 60


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var oath: String = arguments[0] if arguments.size() > 0 else "flame"
	var seeds: int = arguments[1].to_int() if arguments.size() > 1 else 3
	var from: int = arguments[2].to_int() if arguments.size() > 2 else 1
	var style: BotPlayer.Style = BotPlayer.Style.MARCHING
	if arguments.has("static"):
		style = BotPlayer.Style.STATIC
	elif arguments.has("moving"):
		style = BotPlayer.Style.MOVING
	if oath == "novice":
		_novices(seeds, from, arguments.has("log"))
		quit()
		return
	if oath == "duel":
		_duels(arguments, seeds, from)
		quit()
		return
	if oath == "all":
		var places: int = Places.COUNT
		for word: String in arguments:
			if word.begins_with("until="):
				places = clampi(word.trim_prefix("until=").to_int(), 1, Places.COUNT)
		_journeys(seeds, from, NightParams.PHONE_PACK_FROM if arguments.has("phone") else 0, places)
		quit()
		return
	for run_seed: int in range(from, from + seeds):
		var journey: JourneyRun = JourneyRun.play(run_seed, oath, MAX_NIGHTS, Places.COUNT, style)
		if arguments.has("log"):
			print("\n".join(journey.log))
		print(journey.report())
	quit()


## Nights a clumsy newcomer needs for the first dawn.
func _novices(seeds: int, from: int, with_log: bool) -> void:
	SkillTree.has(SkillTree.ROOT)
	var runs: Array[JourneyRun] = []
	runs.resize(seeds)
	var play: Callable = func(index: int) -> void:
		runs[index] = JourneyRun.play_with(NovicePlayer.new(), from + index, MAX_NIGHTS, 1)
	_in_lanes(play, seeds)
	var nights: PackedInt32Array = PackedInt32Array()
	for run: JourneyRun in runs:
		if with_log:
			print("\n".join(run.log))
		print(run.report())
		nights.append(run.nights[0] if run.reached(0) else 999)
	nights.sort()
	print("novice nights to the first dawn: %s" % nights)


## The journey of every oath on every seed, with the average minutes per place.
func _journeys(seeds: int, from: int, pack_from: int, places: int) -> void:
	SkillTree.has(SkillTree.ROOT)
	var runs: Array[JourneyRun] = []
	runs.resize(SkillTree.OATHS.size() * seeds)
	var play: Callable = func(index: int) -> void:
		runs[index] = JourneyRun.play(
			from + index % seeds,
			SkillTree.OATHS[index / seeds],
			MAX_NIGHTS,
			places,
			BotPlayer.Style.MARCHING,
			pack_from
		)
	_in_lanes(play, runs.size())
	for at: int in SkillTree.OATHS.size():
		var minutes: PackedFloat32Array = PackedFloat32Array()
		minutes.resize(Places.COUNT)
		for index: int in seeds:
			var journey: JourneyRun = runs[at * seeds + index]
			print(journey.report())
			for place: int in places:
				minutes[place] += journey.minutes[place] / float(seeds)
		print("average %s: %s" % [SkillTree.OATHS[at], minutes])


## Every oath on every seed.
func _duels(arguments: PackedStringArray, seeds: int, from: int) -> void:
	# Fills the lookup table before the threads need it.
	SkillTree.has(SkillTree.ROOT)
	var oaths: PackedStringArray = PackedStringArray()
	for id: String in SkillTree.OATHS:
		if arguments.has(id):
			oaths.append(id)
	if oaths.is_empty():
		oaths = SkillTree.OATHS
	var duels: Array[StyleDuel] = []
	duels.resize(oaths.size() * seeds)
	var play: Callable = func(index: int) -> void:
		duels[index] = _duel(oaths[index / seeds], from + index % seeds)
	_in_lanes(play, duels.size())
	for at: int in oaths.size():
		var total: StyleDuel = StyleDuel.new()
		total.oath = oaths[at]
		for index: int in seeds:
			total.take(duels[at * seeds + index])
		print(total.report())


func _in_lanes(play: Callable, count: int) -> void:
	var group: int = WorkerThreadPool.add_group_task(play, count, JourneyRun.LANES, true)
	WorkerThreadPool.wait_for_group_task_completion(group)


func _duel(oath: String, run_seed: int) -> StyleDuel:
	var duel: StyleDuel = StyleDuel.new()
	duel.oath = oath
	duel.play(run_seed, MAX_NIGHTS)
	return duel
