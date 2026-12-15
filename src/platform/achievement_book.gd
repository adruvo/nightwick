class_name AchievementBook
extends RefCounted
## The achievements on this device. Every unlock is kept in the local backend, so the list
## works offline and without a store. The platform gets the same unlocks, unless GameConfig
## forbids it (Valve's test app). The rules of what is earned are in Achievements.

## What Achievements.Tally needs and the save does not keep.
const STAT_NIGHTS_WON: String = "stat_nights_won"
const STAT_TWISTS_WON: String = "stat_twists_won"

var _backend: PlatformBackend
var _local: NullBackend


## backend is the platform of the game, local the backend on this device. They may be the
## same object.
func _init(backend: PlatformBackend, local: NullBackend) -> void:
	_backend = backend
	_local = local


func tally() -> Achievements.Tally:
	var counted: Achievements.Tally = Achievements.Tally.new()
	counted.nights_won = _local.get_stat_int(STAT_NIGHTS_WON)
	counted.twists_won = _local.get_stat_int(STAT_TWISTS_WON)
	return counted


## Takes in the night that was just played (null for none, to catch up with an old save) and
## returns the achievements that were unlocked by it, in the order of Achievements.IDS.
func record(progress: Progress, result: NightResult) -> PackedStringArray:
	var counted: Achievements.Tally = tally()
	if result != null:
		Achievements.count(counted, result)
		_local.set_stat_int(STAT_NIGHTS_WON, counted.nights_won)
		_local.set_stat_int(STAT_TWISTS_WON, counted.twists_won)
	var earned: PackedStringArray = Achievements.earned(progress, counted, result)
	var fresh: PackedStringArray = PackedStringArray()
	for id: String in earned:
		if not _local.is_achievement_unlocked(id):
			_local.unlock_achievement(id)
			fresh.append(id)
	_local.store_stats()
	if _backend != _local and GameConfig.may_write_to_platform(_backend.backend_name()):
		for id: String in earned:
			_backend.unlock_achievement(id)
		_backend.store_stats()
	return fresh


func is_unlocked(id: String) -> bool:
	return _local.is_achievement_unlocked(id)


func unlocked_count() -> int:
	var total: int = 0
	for id: String in Achievements.IDS:
		total += 1 if is_unlocked(id) else 0
	return total
