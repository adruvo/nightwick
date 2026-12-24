class_name JourneyRun
extends RefCounted
## A bot that plays the journey from the first night to the last dawn. The balance test and
## tools/balance.gd compare builds with it.

## How many journeys are worth playing at once. They share the script data, so more threads only
## wait for each other: 4 finish as many per second as 8, and 16 only half of that.
const LANES: int = 4

var run_seed: int = 1
var oath: String = ""
var progress: Progress = Progress.new()
## Per place: nights played and minutes until its dawn, -1 when it was not reached.
var nights: PackedInt32Array = PackedInt32Array()
var minutes: PackedFloat32Array = PackedFloat32Array()
var last_tries: PackedInt32Array = PackedInt32Array()
## Per place: minutes in which the dawn waited for a boss, not counted in minutes.
var overtime: PackedFloat32Array = PackedFloat32Array()
## The longest wait for one, in seconds.
var longest_wait: float = 0.0
var peak: int = 0
## How many nights left something behind that was taken.
var finds: int = 0
## Nights from Keepsakes.FROM on, and how many of them brought no light, no find and no dawn.
var late_nights: int = 0
var empty_nights: int = 0
## Most nights in a row that brought neither a morning nor a node nor something to keep.
var drought: int = 0
var first: NightResult
var first_survived: int = -1
## One line per night, for tuning.
var log: PackedStringArray = PackedStringArray()
var first_survived_seconds: float = 0.0


static func play(
	seed_value: int,
	with_oath: String,
	max_nights: int,
	places: int = Places.COUNT,
	style: BotPlayer.Style = BotPlayer.Style.MARCHING,
	pack_from: int = 0
) -> JourneyRun:
	var bot: BotPlayer = BotPlayer.new()
	bot.oath = with_oath
	bot.style = style
	return play_with(bot, seed_value, max_nights, places, pack_from)


static func play_with(
	bot: BotPlayer, seed_value: int, max_nights: int, places: int, pack_from: int = 0
) -> JourneyRun:
	var run: JourneyRun = JourneyRun.new()
	run.run_seed = seed_value
	run.oath = bot.oath
	run.progress.run_seed = seed_value
	run.progress.pack_from = pack_from
	for place: int in places:
		if not run._play_place(bot, place, max_nights):
			break
	return run


func reached(place: int) -> bool:
	return place < minutes.size() and minutes[place] >= 0.0


func report() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for place: int in minutes.size():
		parts.append(
			(
				"%s %.1f min %d nights %d last tries"
				% [Places.IDS[place], minutes[place], nights[place], last_tries[place]]
			)
		)
	var waits: PackedStringArray = PackedStringArray()
	for part: float in overtime:
		waits.append("%.1f" % part)
	return (
		(
			"%s seed %d: %s | win night %d at %.0f s, peak %d, night 1 %d embers, all %d embers %d lit"
			% [
				oath,
				run_seed,
				", ".join(parts),
				first_survived,
				first_survived_seconds,
				peak,
				first.embers,
				progress.total_embers,
				progress.owned_count(),
			]
		)
		+ ", waits %s longest %.0f s" % [" ".join(waits), longest_wait]
	)


func _play_place(bot: BotPlayer, place: int, max_nights: int) -> bool:
	progress.travel(place, true)
	var from_seconds: float = progress.play_seconds
	var from_nights: int = progress.nights
	last_tries.append(0)
	overtime.append(0.0)
	var empty: int = 0
	while not progress.dawn_reached and progress.nights - from_nights < max_nights:
		var result: NightResult = bot.play_night(progress)
		last_tries[place] += 1 if result.final_night else 0
		if first == null:
			first = result
		if result.survived and first_survived < 0:
			first_survived = progress.nights
			first_survived_seconds = progress.play_seconds
		peak = maxi(peak, result.peak_enemies)
		overtime[place] += result.overtime / 60.0
		longest_wait = maxf(longest_wait, result.overtime)
		var bought: PackedStringArray = bot.shop(progress, true)
		var find: String = bot.take_find(progress)
		if not find.is_empty():
			finds += 1
			bought.append("find:" + find)
		empty = 0 if result.survived or not bought.is_empty() else empty + 1
		drought = maxi(drought, empty)
		if place >= Keepsakes.FROM:
			late_nights += 1
			empty_nights += 1 if bought.is_empty() and not progress.dawn_reached else 0
		(
			log
			. append(
				(
					"%3d %s depth %d %s%s held %3d%% +%d embers, peak %d: %s"
					% [
						progress.nights,
						Places.IDS[place],
						result.depth,
						result.modifier,
						" LAST" if result.final_night else "",
						int(result.held * 100.0),
						result.embers,
						result.peak_enemies,
						" ".join(bought),
					]
				)
			)
		)
	nights.append(progress.nights - from_nights)
	var spent: float = (progress.play_seconds - from_seconds) / 60.0
	minutes.append(spent if progress.dawn_reached else -1.0)
	return progress.dawn_reached
