extends SceneTree
## Balance table for one build: plays the whole journey on a few seeds without a window.
##
## Run: tools\balance.cmd flame 4 1 log      (oath, seeds, first seed, every night)
## With duel instead of an oath the same nights are played with three kinds of hands.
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
		var duel: StyleDuel = StyleDuel.new()
		for id: String in SkillTree.OATHS:
			duel.oath = id if arguments.has(id) else duel.oath
		for run_seed: int in range(from, from + seeds):
			duel.play(run_seed, MAX_NIGHTS)
		print(duel.report())
		quit()
		return
	for run_seed: int in range(from, from + seeds):
		var journey: JourneyRun = JourneyRun.play(run_seed, oath, MAX_NIGHTS, Places.COUNT, style)
		if arguments.has("log"):
			print("\n".join(journey.log))
		print(journey.report())
	quit()
