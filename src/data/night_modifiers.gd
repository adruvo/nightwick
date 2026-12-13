class_name NightModifiers
extends RefCounted
## Twists for repeated nights. Before a night that was tried before the player picks one of
## two. Each changes how the night is played, not only its numbers, and pays for it.

const TEMPEST: String = "tempest"
const LOW_WICK: String = "low_wick"
const SKITTERS: String = "skitters"
const GLOOM_TIDE: String = "gloom_tide"
const TWO_FRONTS: String = "two_fronts"
const ROOTED: String = "rooted"
const IDS: PackedStringArray = [TEMPEST, LOW_WICK, SKITTERS, GLOOM_TIDE, TWO_FRONTS, ROOTED]
## Share of embers added for playing the twist.
const REWARD: Dictionary[String, float] = {
	TEMPEST: 0.35,
	LOW_WICK: 0.3,
	SKITTERS: 0.25,
	GLOOM_TIDE: 0.3,
	TWO_FRONTS: 0.45,
	ROOTED: 0.35,
}
const ICONS: Dictionary[String, String] = {
	TEMPEST: "wind",
	LOW_WICK: "oil",
	SKITTERS: "rate",
	GLOOM_TIDE: "gloom",
	TWO_FRONTS: "fronts",
	ROOTED: "rooted",
}


static func has(id: String) -> bool:
	return IDS.has(id)


static func reward(id: String) -> float:
	return REWARD.get(id, 0.0)


static func icon(id: String) -> String:
	return ICONS.get(id, "")


static func name_key(id: String) -> String:
	return "MOD_%s" % id.to_upper()


static func desc_key(id: String) -> String:
	return "MOD_%s_DESC" % id.to_upper()


## Two different twists for a night, the same two for the same seed. The one that was
## played last is not offered again at once, and no place that asks the posts to move forbids
## it.
static func offer(seed_value: int, last: String, place: int = Places.NONE) -> PackedStringArray:
	var left: PackedStringArray = PackedStringArray()
	for id: String in IDS:
		if id == ROOTED and place >= Places.BRIDGE:
			continue
		if id != last:
			left.append(id)
	var rng: SimRng = SimRng.new(seed_value)
	var first: int = rng.pick_index(left.size())
	var picked: PackedStringArray = [left[first]]
	left.remove_at(first)
	picked.append(left[rng.pick_index(left.size())])
	return picked


## Puts the twist into the rules of the night. Unknown ids change nothing.
static func apply(params: NightParams, id: String) -> bool:
	match id:
		TEMPEST:
			params.wind_power = minf(maxf(params.wind_power, 0.16) * 1.35, 0.42)
			params.wind_turn = 0.16
			params.flare_drain *= 0.5
		LOW_WICK:
			params.light_radius *= 0.84
			params.oil_regen *= 2.0
		SKITTERS:
			params.skitter_mult = 4.0
			params.enemy_hp_mult *= 0.85
		GLOOM_TIDE:
			params.gloom_mult = 3.0
			params.horde_mult *= 0.8
			params.gloom_always = true
			params.gloom_burn_mult = 2.0
		TWO_FRONTS:
			params.flank_share = 0.45
			params.horde_mult *= 0.75
		ROOTED:
			params.rooted = true
			params.rate_mult *= 1.6
		_:
			return false
	params.modifier = id
	params.ember_mult *= 1.0 + reward(id)
	return true
