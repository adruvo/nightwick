class_name BotLanes
extends RefCounted
## Plays bot runs a few at a time, for the balance tests and the tools. The game itself plays every
## night on one thread and does not need this.


## Calls play with every index below count, JourneyRun.LANES of them at once, and waits for all.
static func run(play: Callable, count: int) -> void:
	warm_up()
	var group: int = WorkerThreadPool.add_group_task(play, count, JourneyRun.LANES, true)
	WorkerThreadPool.wait_for_group_task_completion(group)


## One lane goes through the snow first. Godot 4.7 looks up what an operator like "boss != null"
## needs when it runs for the first time and stores it in the code of the script. It marks the place
## as ready before the function is in it (gdscript_vm.cpp, OPCODE_OPERATOR), so a second thread
## in the same place at that moment calls nothing and the process dies without a message.
static func warm_up() -> void:
	SkillTree.has(SkillTree.ROOT)
	for place: int in Places.COUNT:
		var progress: Progress = Progress.new()
		for before: int in place:
			progress.place_dawn[before] = 1
		progress.travel(place, true)
		var bot: BotPlayer = BotPlayer.new()
		bot.oath = SkillTree.OATHS[place % SkillTree.OATHS.size()]
		bot.play_night(progress)
		bot.shop(progress, true)
		Progress.from_dict(progress.to_dict())
