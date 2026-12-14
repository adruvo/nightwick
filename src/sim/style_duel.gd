class_name StyleDuel
extends RefCounted
## The same nights played with different hands: posts that stay, posts moved one by one and
## posts that march together. Shows what placement is worth and what it costs in inputs, for
## every place of the journey on its own.

const STYLES: Array[BotPlayer.Style] = [
	BotPlayer.Style.STATIC, BotPlayer.Style.MOVING, BotPlayer.Style.MARCHING
]

## Oath of the tree everybody plays with, "" for the cheapest.
var oath: String = ""
## A saved progress to start from instead of an empty one.
var from_dict: Dictionary = {}
## Per place: nights played.
var nights: PackedInt32Array = PackedInt32Array()
## Per place and style, see slot(): nights won, share of the night held, orders given.
var wins: PackedInt32Array = PackedInt32Array()
var held: PackedFloat32Array = PackedFloat32Array()
var orders: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	nights.resize(Places.COUNT)
	for list: int in Places.COUNT * STYLES.size():
		wins.append(0)
		held.append(0.0)
		orders.append(0)


static func slot(place: int, style: BotPlayer.Style) -> int:
	return place * STYLES.size() + style


## Follows one campaign, every night from a place on is played by all three. The campaign itself
## goes on with the posts that march. max_nights counts per place.
func play(run_seed: int, max_nights: int, from: int = 0, to: int = Places.COUNT) -> void:
	var progress: Progress = Progress.from_dict(from_dict)
	if from_dict.is_empty():
		progress.run_seed = run_seed
	var shopper: BotPlayer = BotPlayer.new()
	shopper.oath = oath
	var here: int = 0
	while here < max_nights:
		if progress.dawn_reached:
			if progress.place + 1 >= to:
				break
			progress.travel(progress.place + 1, true)
			here = 0
		here += 1
		var before: Dictionary = progress.to_dict()
		var place: int = progress.place
		if place < from:
			shopper.play_night(progress)
			shopper.shop(progress, true)
			continue
		nights[place] += 1
		for style: BotPlayer.Style in STYLES:
			var copy: Progress = Progress.from_dict(before)
			var bot: BotPlayer = BotPlayer.new()
			bot.style = style
			bot.oath = oath
			var result: NightResult = bot.play_night(copy)
			var at: int = slot(place, style)
			wins[at] += 1 if result.survived else 0
			held[at] += result.held
			orders[at] += bot.moves + bot.marches
			if style == BotPlayer.Style.MARCHING:
				progress = copy
		shopper.shop(progress, true)


## Adds the nights of another duel.
func take(other: StyleDuel) -> void:
	for place: int in Places.COUNT:
		nights[place] += other.nights[place]
	for at: int in wins.size():
		wins[at] += other.wins[at]
		held[at] += other.held[at]
		orders[at] += other.orders[at]


## Nights won with one style in a place, in all of them for Places.NONE.
func won(style: BotPlayer.Style, place: int = Places.NONE) -> int:
	if place != Places.NONE:
		return wins[slot(place, style)]
	var total: int = 0
	for index: int in Places.COUNT:
		total += wins[slot(index, style)]
	return total


func report() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for place: int in Places.COUNT:
		if nights[place] == 0:
			continue
		var parts: PackedStringArray = PackedStringArray()
		for style: BotPlayer.Style in STYLES:
			var at: int = slot(place, style)
			var count: float = float(nights[place])
			(
				parts
				. append(
					(
						"%s won %d, held %.0f%%, %.1f orders"
						% [
							str(BotPlayer.Style.find_key(style)).to_lower(),
							wins[at],
							held[at] / count * 100.0,
							float(orders[at]) / count,
						]
					)
				)
			)
		lines.append(
			"%s %s, %d nights: %s" % [oath, Places.IDS[place], nights[place], "; ".join(parts)]
		)
	return "\n".join(lines)
