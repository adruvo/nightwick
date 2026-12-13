class_name StyleDuel
extends RefCounted
## The same nights played with different hands: posts that stay, posts moved one by one and
## posts that march together. Shows what placement is worth and what it costs in inputs.

const STYLES: Array[BotPlayer.Style] = [
	BotPlayer.Style.STATIC, BotPlayer.Style.MOVING, BotPlayer.Style.MARCHING
]

## Oath of the tree everybody plays with, "" for the cheapest.
var oath: String = ""
var nights: int = 0
## Per style: nights won, share of the night held, orders given.
var wins: PackedInt32Array = [0, 0, 0]
var held: PackedFloat32Array = [0.0, 0.0, 0.0]
var orders: PackedInt32Array = [0, 0, 0]


## Follows one campaign through the first places, every night is played by all three.
func play(run_seed: int, max_nights: int, places: int = 2) -> void:
	var progress: Progress = Progress.new()
	progress.run_seed = run_seed
	var shopper: BotPlayer = BotPlayer.new()
	shopper.oath = oath
	while progress.nights < max_nights:
		if progress.dawn_reached:
			if progress.place + 1 >= places:
				break
			progress.travel(progress.place + 1, true)
		var before: Dictionary = progress.to_dict()
		nights += 1
		for style: BotPlayer.Style in STYLES:
			var copy: Progress = Progress.from_dict(before)
			var bot: BotPlayer = BotPlayer.new()
			bot.style = style
			bot.oath = oath
			var result: NightResult = bot.play_night(copy)
			wins[style] += 1 if result.survived else 0
			held[style] += result.held
			orders[style] += bot.moves + bot.marches
			if style == BotPlayer.Style.MOVING:
				progress = copy
		shopper.shop(progress, true)


func report() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for style: BotPlayer.Style in STYLES:
		(
			parts
			. append(
				(
					"%s won %d, held %.0f%%, %.1f orders"
					% [
						str(BotPlayer.Style.find_key(style)).to_lower(),
						wins[style],
						held[style] / float(maxi(nights, 1)) * 100.0,
						float(orders[style]) / float(maxi(nights, 1)),
					]
				)
			)
		)
	return "%d nights: %s" % [nights, "; ".join(parts)]
