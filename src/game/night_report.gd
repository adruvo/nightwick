class_name NightReport
extends RefCounted
## Tells the platform what happened in a night: stats and achievements. Nothing is sent
## while the app id is the test app of Valve.


static func send(result: NightResult) -> void:
	if not GameConfig.may_write_to_platform(Platform.backend.backend_name()):
		return
	Platform.backend.add_stat_int(GameConfig.STAT_KILLS, result.kills)
	Platform.backend.add_stat_int(GameConfig.STAT_NIGHTS, 1)
	if result.survived:
		Platform.backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_NIGHT)
		if result.final_night:
			Platform.backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_DAWN)
	Platform.backend.store_stats()
