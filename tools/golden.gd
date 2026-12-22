extends SceneTree
## Golden runs: plays fixed nights and writes a fingerprint of the whole night after every tick.
## Two builds with the same rules write the same files, so a faster loop can be proved to change
## nothing, down to the last bit and the order of the horde.
##
## Run: tools\golden.cmd DIR             write the fingerprints into DIR
##      tools\golden.cmd DIR OTHER       write them and compare with those in OTHER
##      tools\golden.cmd DIR OTHER quick only the thick nights, no journeys
## Fingerprints are only good on one machine: other systems round the last bit differently.

const THICK_TICKS: int = 600
const THICK_COUNT: int = 3000
const SPARSE_COUNT: int = 400
const DEEP_SECONDS: float = 200.0
const MAX_NIGHTS: int = 60
## What the nodes do together, per build, set by the name of the field.
const BUILDS: Dictionary[String, Dictionary] = {
	"bench":
	{
		"lens_line": true,
		"wake": 4.0,
		"cinder": 5.0,
		"ember_burn": 0.44,
		"torch_burn": 2.0,
		"wire_ends": 2,
		"wire_hold": true,
		"mortar_twin": true,
	},
	"flame":
	{
		"cone_burn": 9.0,
		"cone_oil": 1.0,
		"afterglow": 1.2,
		"flashover": 12.0,
		"flare_hold": true,
		"flare_power": 0.8,
		"horn_slow": 1.5,
		"pulse_glow": 3.0,
		"torch_wide": 1.3,
		"kill_oil": 0.2,
		"horde_mult": 2.0,
	},
	"march":
	{
		"march_haste": 1.0,
		"spark_jumps": 3,
		"brittle": 0.8,
		"own_light": 0.5,
		"stomp": true,
		"strike": 0.5,
		"wake": 6.0,
		"warm_wide": 1.4,
		"range_mult": 1.3,
		"pack_from": 700,
		"horde_mult": 2.0,
	},
	"ash":
	{
		"ember_burn": 0.6,
		"ember_trap": 1.2,
		"ember_heal": 0.1,
		"ember_burst": 40,
		"ember_oil": 0.2,
		"auto_collect": true,
		"brittle": 0.8,
		"pulse_sweep": true,
		"gloom_always": true,
		"gloom_mult": 4.0,
		"horde_mult": 2.0,
	},
}

var _names: PackedStringArray = PackedStringArray()
var _jobs: Array[Callable] = []
var _prints: Array[PackedInt32Array] = []


func _init() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	if words.is_empty():
		push_error("Golden needs a folder to write to")
		quit(1)
		return
	SkillTree.has(SkillTree.ROOT)
	for place: int in Places.COUNT:
		for build: String in BUILDS:
			_add("thick_%s_%s" % [Places.IDS[place], build], _thick.bind(place, build, false))
			_add("sparse_%s_%s" % [Places.IDS[place], build], _sparse.bind(place, build))
		_add("bench_%s" % Places.IDS[place], _bench.bind(place, false))
		_add("stacked_%s" % Places.IDS[place], _bench.bind(place, true))
		if Places.BOSS[place] != EnemyTypes.NONE:
			_add("boss_%s" % Places.IDS[place], _thick.bind(place, "bench", true))
	if not words.has("quick"):
		for oath: String in SkillTree.OATHS:
			for style: BotPlayer.Style in [BotPlayer.Style.MARCHING, BotPlayer.Style.MOVING]:
				_add("journey_%s_%d" % [oath, style], _journey.bind(oath, style))
	_prints.resize(_jobs.size())
	var play: Callable = func(index: int) -> void: _prints[index] = _jobs[index].call()
	var group: int = WorkerThreadPool.add_group_task(play, _jobs.size(), JourneyRun.LANES, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	quit(_write(words[0], words[1] if words.size() > 1 else ""))


func _add(run_name: String, job: Callable) -> void:
	_names.append(run_name)
	_jobs.append(job)


func _write(folder: String, other: String) -> int:
	DirAccess.make_dir_recursive_absolute(folder)
	var ticks: int = 0
	var broken: int = 0
	for index: int in _jobs.size():
		var path: String = folder.path_join(_names[index] + ".bin")
		var bytes: PackedByteArray = _prints[index].to_byte_array()
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(bytes)
		file.close()
		ticks += _prints[index].size()
		if other.is_empty():
			continue
		var golden: PackedInt32Array = (
			FileAccess.get_file_as_bytes(other.path_join(_names[index] + ".bin")).to_int32_array()
		)
		if golden == _prints[index]:
			continue
		broken += 1
		var tick: int = 0
		while tick < mini(golden.size(), _prints[index].size()):
			if golden[tick] != _prints[index][tick]:
				break
			tick += 1
		print(
			(
				"GOLDEN %s differs from tick %d (%d and %d ticks)"
				% [_names[index], tick, golden.size(), _prints[index].size()]
			)
		)
	print("GOLDEN %d runs, %d ticks, %d differ" % [_jobs.size(), ticks, broken])
	return 0 if broken == 0 else 1


## A night with the horde kept at full size, like the bench, and all posts at work.
func _thick(place: int, build: String, with_boss: bool) -> PackedInt32Array:
	var params: NightParams = _params(place, build)
	params.horde_mult = 0.0
	params.boss = Places.BOSS[place] if with_boss else EnemyTypes.NONE
	var sim: NightSim = NightSim.new(params)
	if with_boss:
		sim.time = NightBoss.WAKE_AT
	return _play(sim, THICK_COUNT, THICK_TICKS)


## The very night of tools/bench.gd. stacked puts the wire on the spot of another post, where a
## march can leave it too: then it has no direction.
func _bench(place: int, stacked: bool) -> PackedInt32Array:
	var params: NightParams = _params(place, "bench")
	params.seed_value = 42
	params.horde_mult = 0.0
	params.wind_power = 0.0
	params.wind_turn = 0.0
	var sim: NightSim = NightSim.new(params)
	var bot: BotPlayer = BotPlayer.new()
	var rng: SimRng = SimRng.new(42)
	var prints: PackedInt32Array = PackedInt32Array()
	bot.place_towers(sim)
	for tick: int in THICK_TICKS + 60:
		while sim.e_count < THICK_COUNT:
			var type: int = sim.director.pick_type(sim)
			var angle: float = rng.range_float(0.0, TAU)
			var far: float = rng.range_float(200.0, NightSim.SPAWN_RADIUS)
			sim.spawn_enemy(type, cos(angle) * far, sin(angle) * far)
		if stacked and tick % 60 == 0:
			var wire: int = sim.towers.type.find(TowerTypes.WIRE)
			sim.towers.x[wire] = sim.towers.x[0]
			sim.towers.y[wire] = sim.towers.y[0]
		sim.step(bot.decide(sim))
		prints.append(fingerprint(sim, bot))
	return prints


## The stream of a real late night, with the boss of the place on the way back.
func _sparse(place: int, build: String) -> PackedInt32Array:
	var params: NightParams = _params(place, build)
	params.boss = WayBack.BOSS[place]
	params.final_night = true
	params.duration = 60.0
	return _play(NightSim.new(params), 0, THICK_TICKS * 4)


func _params(place: int, build: String) -> NightParams:
	var params: NightParams = NightParams.new()
	params.seed_value = 42 + place
	params.depth = 24
	params.place = place
	params.duration = 100000.0
	params.flame_max = 1000000000.0
	params.light_radius = 300.0
	params.wind_power = 0.2
	params.wind_turn = 0.05
	params.tower_slots = 8
	params.pulse_unlocked = true
	for type: int in params.tower_unlocked.size():
		params.tower_unlocked[type] = true
	for key: String in BUILDS[build]:
		params.set(key, BUILDS[build][key])
	return params


func _play(sim: NightSim, count: int, ticks: int) -> PackedInt32Array:
	var prints: PackedInt32Array = PackedInt32Array()
	var bot: BotPlayer = BotPlayer.new()
	var rng: SimRng = SimRng.new(42)
	bot.place_towers(sim)
	# The bot has no torch and no wire: both stand here too.
	var last: int = sim.towers.count - 1
	sim.towers.type[last] = TowerTypes.TORCH
	sim.towers.type[last - 1] = TowerTypes.WIRE
	for tick: int in ticks:
		while sim.e_count < count:
			var angle: float = rng.range_float(0.0, TAU)
			var far: float = rng.range_float(120.0, NightSim.SPAWN_RADIUS)
			var type: int = sim.director.pick_type(sim)
			sim.spawn_enemy(type, cos(angle) * far, sin(angle) * far)
		var order: NightInput = bot.decide(sim)
		# Thick nights hold the flare for a while, or the bot never lets go of it.
		order.flare = order.flare and tick % 240 < 170
		sim.step(order)
		prints.append(fingerprint(sim, bot))
		if sim.over:
			break
	return prints


## The whole road with one oath, then a candle and a deep night in every place.
func _journey(oath: String, style: BotPlayer.Style) -> PackedInt32Array:
	var prints: PackedInt32Array = PackedInt32Array()
	var progress: Progress = Progress.new()
	progress.run_seed = 7
	var bot: BotPlayer = BotPlayer.new()
	bot.oath = oath
	bot.style = style
	for place: int in Places.COUNT:
		progress.travel(place, true)
		var played: int = 0
		while not progress.dawn_reached and played < MAX_NIGHTS:
			_night(progress, bot, bot.choose_night(progress), prints)
			bot.shop(progress, true)
			played += 1
	for place: int in Places.COUNT:
		progress.travel(place, true)
		_night(progress, bot, WayBack.CHOICE + oath, prints)
		_night(progress, bot, Progress.DEEP_NIGHT, prints)
	return prints


func _night(progress: Progress, bot: BotPlayer, choice: String, into: PackedInt32Array) -> void:
	var tick: float = 1.0 / 60.0 if progress.nights % 4 == 0 else 1.0 / 30.0
	var sim: NightSim = NightSim.new(progress.build_params(choice), tick)
	sim.step(NightInput.new())
	bot.place_towers(sim)
	while not sim.over and sim.time < DEEP_SECONDS:
		sim.step(bot.decide(sim))
		into.append(fingerprint(sim, bot))
	progress.set_towers(sim.towers.layout())
	progress.apply_result(sim.result())


## One number for everything a night is at this moment.
static func fingerprint(sim: NightSim, bot: BotPlayer) -> int:
	var all: int = sim.e_count
	var parts: Array = [
		all,
		sim.rng.get_state(),
		sim.e_type.slice(0, all),
		sim.e_x.slice(0, all),
		sim.e_y.slice(0, all),
		sim.e_hp.slice(0, all),
		sim.e_speed.slice(0, all),
		sim.e_dist.slice(0, all),
		sim.e_slow.slice(0, all),
		sim.e_stun.slice(0, all),
		sim.e_lit.slice(0, all),
		sim.e_hit.slice(0, all),
		sim.e_wet.slice(0, all),
		sim.e_pack.slice(0, all),
		sim.e_look.slice(0, all),
		sim.e_turn.slice(0, all),
		sim.e_bag.slice(0, all),
		bot.input.cursor,
		bot.input.flare,
		bot.input.march,
		bot.input.pulse,
		bot.moves,
	]
	_take(parts, sim, ["ticks", "time", "over", "survived", "flame", "relights", "oil", "flaring"])
	_take(parts, sim, ["light", "shape", "shape_max", "shape_min", "wedge", "aim_angle", "mirror"])
	_take(parts, sim, ["wind_angle", "wind_power", "beam_feed", "pulse_wait", "kills", "alive"])
	_take(parts, sim, ["peak_enemies", "kills_by_type", "glooms_at_edge", "ev_kills", "ev_bite"])
	_take(parts, sim, ["ev_pulse", "ev_flashover", "ev_rush", "ev_fallen", "ev_rekindled"])
	_take(parts, sim, ["ev_howls", "ev_surge", "ev_surge_angle", "ev_front", "ev_front_angle"])
	_take(parts, sim, ["ev_new_types", "_seen_types", "_base", "_after", "_glow_left"])
	_take(parts, sim.horde, ["_settled", "_whispers", "_rush"])
	_take(parts, sim.director, ["_stream", "_surge_in", "_surge_left", "_front_in", "_waiting"])
	_take(parts, sim.director, ["front_angle", "next_front_angle", "fronts", "surges"])
	_take(parts, sim.terrain, ["shade", "smoke", "heat", "shine", "sail_angle", "beam_angle"])
	_take(parts, sim.terrain, ["walked", "ev_kindled", "_draught_side", "_sail_way"])
	parts.append(sim.terrain.lamp_at.slice(0, sim.terrain.lamps))
	var posts: Array[String] = ["type", "x", "y", "aim_x", "aim_y", "since_shot", "rush", "keen"]
	posts.append_array(["cooldown", "active", "fresh", "snuffed", "stood", "tied", "warm"])
	_take_part(parts, sim.towers, posts, sim.towers.count)
	_take(parts, sim.towers, ["ev_shots", "ev_blasts", "ev_jumps", "march_wait", "shots_fired"])
	_take(parts, sim.towers, ["ev_marched"])
	_take_part(
		parts,
		sim.towers,
		["shell_x", "shell_y", "shell_from_x", "shell_time"],
		sim.towers.shell_count
	)
	_take_part(parts, sim.fires, ["x", "y", "left", "power"], sim.fires.count)
	_take_part(parts, sim.embers, ["x", "y", "value", "age", "flight"], sim.embers.count)
	_take(parts, sim.embers, ["bank", "dropped", "expired", "ev_collected", "ev_lifted"])
	_take(parts, sim.embers, ["ev_burst", "arrived"])
	if sim.boss != null:
		_take(parts, sim.boss, ["mood", "hp", "shroud", "angle", "rounds", "bites", "stolen"])
		_take(parts, sim.boss, ["_left", "_dive_in", "_call_in", "_turn", "_distance", "_floor"])
	return hash(var_to_bytes(parts))


static func _take(parts: Array, from: RefCounted, fields: Array) -> void:
	for field: String in fields:
		parts.append(from.get(field))


static func _take_part(parts: Array, from: RefCounted, fields: Array, count: int) -> void:
	for field: String in fields:
		var whole: Variant = from.get(field)
		if whole is PackedFloat32Array:
			var numbers: PackedFloat32Array = whole
			parts.append(numbers.slice(0, count))
		elif whole is PackedInt32Array:
			var kinds: PackedInt32Array = whole
			parts.append(kinds.slice(0, count))
		elif whole is PackedByteArray:
			var marks: PackedByteArray = whole
			parts.append(marks.slice(0, count))
