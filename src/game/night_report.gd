class_name NightReport
extends RefCounted
## Tells the platform what happened in a night: stats and achievements. Nothing is sent
## while the app id is the test app of Valve, but the achievements are kept on the device.


## Returns the achievements the night unlocked.
static func send(result: NightResult, progress: Progress) -> PackedStringArray:
	if result.endless:
		# The board decides itself what may leave this device.
		var run: String = DeepBoard.run_id(progress.run_seed, progress.nights)
		Platform.deep.submit(result.place, result.seconds, run, progress.nights)
	var fresh: PackedStringArray = Platform.achievements.record(progress, result)
	if GameConfig.may_write_to_platform(Platform.backend.backend_name()):
		Platform.backend.add_stat_int(GameConfig.STAT_KILLS, result.kills)
		Platform.backend.add_stat_int(GameConfig.STAT_NIGHTS, 1)
		Platform.backend.store_stats()
	return fresh
