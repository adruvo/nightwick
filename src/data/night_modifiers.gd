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
const STILL_AIR: String = "still_air"
const DRY_WELL: String = "dry_well"
const RESTLESS: String = "restless"
const ECLIPSE: String = "eclipse"
const HUNGRY: String = "hungry"
const TIDES: String = "tides"
const IDS: PackedStringArray = [
	TEMPEST,
	LOW_WICK,
	SKITTERS,
	GLOOM_TIDE,
	TWO_FRONTS,
	ROOTED,
	STILL_AIR,
	DRY_WELL,
	RESTLESS,
	ECLIPSE,
	HUNGRY,
	TIDES,
]
## The first of the six late twists in IDS, and the place from which they are offered.
const FIRST_LATE: int = 6
const LATE_FROM: int = Places.BRIDGE
## The oath each twist argues with most, see docs/gdd.md: flame, march or ash.
const ARGUES: Dictionary[String, String] = {
	TEMPEST: "flame",
	LOW_WICK: "flame",
	SKITTERS: "ash",
	GLOOM_TIDE: "flame",
	TWO_FRONTS: "march",
	ROOTED: "march",
	STILL_AIR: "ash",
	DRY_WELL: "flame",
	RESTLESS: "ash",
	ECLIPSE: "march",
	HUNGRY: "march",
	TIDES: "ash",
}
## Oil a kill gives back on a night of the dry well, per nightmare.
const WELL_OIL: float = 0.9
## The front of a restless night turns this often.
const RESTLESS_SECONDS: float = 11.0
## An eclipse takes this share of the light, see NightSim.eclipse_at.
const ECLIPSE_DARK: float = 0.32
## A hungry flame loses so many bites a second, and every ember that arrives gives this back.
const HUNGER: float = 0.1
const HUNGER_FEED: float = 0.05
## Share of embers added for playing the twist.
const REWARD: Dictionary[String, float] = {
	TEMPEST: 0.35,
	LOW_WICK: 0.3,
	SKITTERS: 0.25,
	GLOOM_TIDE: 0.3,
	TWO_FRONTS: 0.45,
	ROOTED: 0.35,
	STILL_AIR: 0.4,
	DRY_WELL: 0.4,
	RESTLESS: 0.35,
	ECLIPSE: 0.35,
	HUNGRY: 0.35,
	TIDES: 0.3,
}
const ICONS: Dictionary[String, String] = {
	TEMPEST: "wind",
	LOW_WICK: "oil",
	SKITTERS: "rate",
	GLOOM_TIDE: "gloom",
	TWO_FRONTS: "fronts",
	ROOTED: "rooted",
	STILL_AIR: "still",
	DRY_WELL: "well",
	RESTLESS: "restless",
	ECLIPSE: "eclipse",
	HUNGRY: "hungry",
	TIDES: "tides",
}


static func has(id: String) -> bool:
	return IDS.has(id)


static func reward(id: String) -> float:
	return REWARD.get(id, 0.0)


static func icon(id: String) -> String:
	return ICONS.get(id, "")


## The oath the twist asks most of, "" for an unknown id.
static func argues(id: String) -> String:
	return ARGUES.get(id, "")


static func name_key(id: String) -> String:
	return "MOD_%s" % id.to_upper()


static func desc_key(id: String) -> String:
	return "MOD_%s_DESC" % id.to_upper()


## Two different twists for a night, the same two for the same seed. The one that was
## played last is not offered again at once, no place that asks the posts to move forbids
## it, and the late six wait for the bridge.
static func offer(seed_value: int, last: String, place: int = Places.NONE) -> PackedStringArray:
	var left: PackedStringArray = PackedStringArray()
	for id: String in IDS:
		if id == ROOTED and place >= Places.BRIDGE:
			continue
		# The six late twists come with the deeper places, the first two teach the old six.
		if IDS.find(id) >= FIRST_LATE and place < LATE_FROM:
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
			if not _apply_late(params, id):
				return false
	params.modifier = id
	params.ember_mult *= 1.0 + reward(id)
	return true


## The six twists of the second half: embers that lie still, oil only from kills, a front
## that turns twice as often, a moon that eats the light, a flame that hungers, a horde that
## comes in tides.
static func _apply_late(params: NightParams, id: String) -> bool:
	match id:
		STILL_AIR:
			params.still_air = true
		DRY_WELL:
			params.oil_regen = 0.0
			params.kill_oil = WELL_OIL
		RESTLESS:
			params.front_seconds = RESTLESS_SECONDS
			params.horde_mult *= 0.9
		ECLIPSE:
			params.eclipse = ECLIPSE_DARK
		HUNGRY:
			params.hunger = HUNGER
			params.hunger_feed = HUNGER_FEED
		TIDES:
			params.tides = true
			params.horde_mult *= 0.9
		_:
			return false
	return true
