extends SceneTree
## Balance table for one build: plays the whole journey on a few seeds without a window.
##
## Run: tools\balance.cmd flame 4 1 log      (oath, seeds, first seed, every night)
## With all instead of an oath every oath plays, each journey in its own thread.
## With duel instead of an oath the same nights are played with three kinds of hands, for
## every oath named after it or for all of them.
## With all add phone for the packs that phones get instead of single nightmares.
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
	if oath == "duel":
		_duels(arguments, seeds, from)
		quit()
		return
	if oath == "all":
		_journeys(seeds, from, NightParams.PHONE_PACK_FROM if arguments.has("phone") else 0)
		quit()
		return
	for run_seed: int in range(from, from + seeds):
		var journey: JourneyRun = JourneyRun.play(run_seed, oath, MAX_NIGHTS, Places.COUNT, style)
		if arguments.has("log"):
			print("\n".join(journey.log))
		print(journey.report())
	quit()


## The journey of every oath on every seed, with the average minutes per place.
func _journeys(seeds: int, from: int, pack_from: int) -> void:
	SkillTree.has(SkillTree.ROOT)
	var threads: Array[Thread] = []
	for id: String in SkillTree.OATHS:
		for run_seed: int in range(from, from + seeds):
			var thread: Thread = Thread.new()
			var style: BotPlayer.Style = BotPlayer.Style.MARCHING
			thread.start(
				JourneyRun.play.bind(run_seed, id, MAX_NIGHTS, Places.COUNT, style, pack_from)
			)
			threads.append(thread)
	for at: int in SkillTree.OATHS.size():
		var minutes: PackedFloat32Array = PackedFloat32Array()
		minutes.resize(Places.COUNT)
		for index: int in seeds:
			var journey: JourneyRun = threads[at * seeds + index].wait_to_finish()
			print(journey.report())
			for place: int in Places.COUNT:
				minutes[place] += journey.minutes[place] / float(seeds)
		print("average %s: %s" % [SkillTree.OATHS[at], minutes])


## Every oath on every seed in its own thread.
func _duels(arguments: PackedStringArray, seeds: int, from: int) -> void:
	# Fills the lookup table before the threads need it.
	SkillTree.has(SkillTree.ROOT)
	var threads: Array[Thread] = []
	var oaths: PackedStringArray = PackedStringArray()
	for id: String in SkillTree.OATHS:
		if arguments.has(id):
			oaths.append(id)
	if oaths.is_empty():
		oaths = SkillTree.OATHS
	for id: String in oaths:
		for run_seed: int in range(from, from + seeds):
			var thread: Thread = Thread.new()
			thread.start(_duel.bind(id, run_seed))
			threads.append(thread)
	for at: int in oaths.size():
		var total: StyleDuel = StyleDuel.new()
		total.oath = oaths[at]
		for index: int in seeds:
			var duel: StyleDuel = threads[at * seeds + index].wait_to_finish()
			total.take(duel)
		print(total.report())


func _duel(oath: String, run_seed: int) -> StyleDuel:
	var duel: StyleDuel = StyleDuel.new()
	duel.oath = oath
	duel.play(run_seed, MAX_NIGHTS * 2)
	return duel
