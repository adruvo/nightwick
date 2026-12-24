class_name NightFeedback
extends RefCounted
## Sounds, shake, floating words and toasts for what happened in a step of the night.

## Nightmares thrown off the bridge together before the bar tells it.
const LEAST_FALLEN: int = 10
## Sound of a post per TowerTypes id.
const SHOTS: Array[StringName] = [
	&"shot", &"bell", &"shot", &"shot", &"lens", &"horn", &"torch", &"wire"
]
## What a boss sounds like when it attacks.
const ATTACKS: Dictionary[int, StringName] = {
	EnemyTypes.MOTH: &"moth",
	EnemyTypes.STAG: &"moth",
	EnemyTypes.WEAVER: &"weave",
	EnemyTypes.NIGHT: &"breath",
	EnemyTypes.STONE: &"surge",
	EnemyTypes.SHIP: &"hull",
}

## What it sounds like when it can be hurt at last.
const BARES: Dictionary[int, StringName] = {
	EnemyTypes.NIGHT: &"choke",
	EnemyTypes.STONE: &"slam",
	EnemyTypes.SHIP: &"hull",
}

## Under this share of the flame it is heard beating, faster the less is left.
const LOW_FLAME: float = 0.34
const BEAT_SLOW: float = 1.5
const BEAT_FAST: float = 0.75

var _view: NightView
var _hud: NightHud
var _shake: ScreenShake
var _lit_posts: int = 0
var _threads: int = 0
var _moon_told: bool = false
var _high_tide: bool = false
var _cold: bool = false
var _collect_pop: float = 0.0
var _collect_timer: float = 0.0
## Nightmares that fell into the gorge lately, told as one running count.
var _fallen: int = 0
var _fallen_at: float = -INF
var _beat_in: float = 0.0


func _init(view: NightView, hud: NightHud, shake: ScreenShake) -> void:
	_view = view
	_hud = hud
	_shake = shake
	_view.night_broke.connect(_on_night_broke)


func reset() -> void:
	_lit_posts = 0
	_collect_pop = 0.0
	_fallen = 0
	_fallen_at = -INF
	_cold = false
	_beat_in = 0.0


## The embers of the last moments as one number over the lantern.
func count_embers(delta: float) -> void:
	_collect_timer += delta
	if _collect_timer >= 0.6 and _collect_pop >= 1.0:
		_view.pop_text("+%d" % int(_collect_pop), Vector2(0.0, -132.0), Palette.ACCENT_BRIGHT)
		_collect_pop = 0.0
		_collect_timer = 0.0


## Sounds and toasts for what happened in the last sim step. Only a fallen boss moves the picture.
func react(sim: NightSim, progress: Progress, was_flaring: bool) -> void:
	var kills: int = sim.ev_kills.size() / 3
	if kills > 0:
		for index: int in range(2, sim.ev_kills.size(), 3):
			var type: int = int(sim.ev_kills[index])
			Audio.play_sfx_limited(NightSounds.KILLS[type], 0.05, 0.18)
			if EnemyTypes.IS_BOSS[type] == 1:
				_shake.nudge(0.8)
	if not sim.towers.ev_shots.is_empty():
		var first: int = sim.towers.ev_shots[0]
		var sound: StringName = SHOTS[sim.towers.type[first]]
		Audio.play_sfx_limited(sound, 0.07 if sound == &"shot" else 0.5, 0.15)
	if not sim.towers.ev_blasts.is_empty():
		Audio.play_sfx_limited(&"blast", 0.08, 0.1)
	if sim.ev_bite > 0.0:
		Audio.play_sfx_limited(&"bite", 0.08, 0.1)
	if sim.embers.ev_collected > 0.0:
		_collect_pop += sim.embers.ev_collected
		Audio.play_ember()
	if sim.ev_pulse:
		Audio.play_sfx(&"pulse")
	if sim.flaring and not was_flaring:
		Audio.play_sfx_limited(&"flare", 0.3)
	if sim.ev_surge:
		Audio.play_sfx(&"surge")
	if sim.ev_front and sim.time > 1.0:
		Audio.play_sfx(&"turn")
	if beats(sim):
		Audio.play_sfx(&"gutter", 0.04)
	_react_to_place(sim, progress)
	_watch_posts(sim)
	var fresh: int = progress.meet_types(sim.ev_new_types)
	for type: int in range(1, EnemyTypes.COUNT):
		if fresh & (1 << type) != 0:
			var who: String = _view.tr(EnemyTypes.NAME_KEYS[type])
			Events.toast_requested.emit(_view.tr("TOAST_NEW_ENEMY").format({"name": who}))


## True in the steps in which a flame that is nearly out is heard.
func beats(sim: NightSim) -> bool:
	var share: float = sim.flame / sim.params.flame_max
	if share > LOW_FLAME or share <= 0.0:
		_beat_in = 0.0
		return false
	_beat_in -= sim.dt
	if _beat_in > 0.0:
		return false
	_beat_in = lerpf(BEAT_FAST, BEAT_SLOW, share / LOW_FLAME)
	return true


## The moon that comes and the tide that swells: told once when they begin.
func _react_to_twist(sim: NightSim) -> void:
	if sim.twists.eclipse_warning and not _moon_told:
		_hud.note(_view.tr("NIGHT_ECLIPSE"))
	_moon_told = sim.twists.eclipse_warning
	if sim.params.tides:
		var high: bool = SpawnDirector.is_high_tide(sim.time)
		if high and not _high_tide:
			_hud.note(_view.tr("NIGHT_TIDE"))
		_high_tide = high


## Marches, kindled stones, the gorge and the moth.
func _react_to_place(sim: NightSim, progress: Progress) -> void:
	if sim.towers.ev_marched:
		Audio.play_sfx(&"march")
		progress.set_towers(sim.towers.layout())
	if not sim.terrain.ev_kindled.is_empty():
		Audio.play_sfx(&"kindle")
	if sim.ev_flashover or sim.embers.ev_burst or sim.finds.ev_burst:
		Audio.play_sfx_limited(&"blast", 0.2)
	if not sim.finds.ev_landed.is_empty():
		Audio.play_sfx_limited(&"turn", 0.2)
	if sim.ev_rush:
		Audio.play_sfx(&"rush")
		_hud.note(_view.tr("NIGHT_RUSH"))
	_react_to_twist(sim)
	if sim.ev_howls > 0:
		Audio.play_sfx_limited(&"howl", 0.3)
	if sim.ev_fallen > 0:
		if sim.time - _fallen_at > NightNotes.SECONDS:
			_fallen = 0
		_fallen += sim.ev_fallen
		_fallen_at = sim.time
		# One or two slip off all night long: only a throw worth telling covers the horizon.
		if _fallen >= LEAST_FALLEN:
			_hud.note(_view.tr("NIGHT_FALLEN").format({"n": _fallen}), false, "fallen")
	if sim.ev_rekindled:
		Audio.play_sfx(&"kindle")
		_hud.note(_view.tr("NIGHT_REKINDLED"), true)
	if sim.boss == null:
		return
	if sim.ash_is_cold() and not _cold:
		_hud.note(_view.tr("NIGHT_COLD"))
	_cold = sim.ash_is_cold()
	if sim.boss.ev_dive:
		Audio.play_sfx(ATTACKS[sim.boss.kind()])
	if sim.boss is WeaverBoss:
		var weaver: WeaverBoss = sim.boss
		if weaver.holding < _threads:
			Audio.play_sfx_limited(&"tear", 0.05)
		_threads = weaver.holding
	elif sim.boss is StoneBoss:
		var stone: StoneBoss = sim.boss
		if stone.ev_heave:
			Audio.play_sfx(&"heave", 0.06)
		if stone.ev_slam:
			Audio.play_sfx(&"slam")
	elif sim.boss is ShipBoss:
		var ship: ShipBoss = sim.boss
		if ship.ev_lantern:
			Audio.play_sfx(&"lantern", 0.0)
	if sim.boss.ev_bare:
		var bare: StringName = BARES.get(sim.boss.kind(), &"kill_gloom")
		Audio.play_sfx(bare)
		_hud.note(_view.tr(_bare_key(sim.boss)), true)


## The Night Itself bursts: the loudest moment of the game, then the morning. The picture swung
## already when it fell, once is enough.
func _on_night_broke(_at: Vector2) -> void:
	Audio.play_sfx(&"blast")
	Audio.play_sfx(&"choke")


static func _bare_key(boss: NightBoss) -> String:
	if boss is StagBoss:
		var stag: StagBoss = boss
		return "NIGHT_STAG_FULL" if stag.pinned else "NIGHT_STAG_STOLE"
	if boss is WeaverBoss:
		return "NIGHT_WEAVER_FELL"
	if boss is VastBoss:
		return "NIGHT_NIGHT_CHOKED"
	if boss is StoneBoss:
		return "NIGHT_STONE_OPEN"
	if boss is ShipBoss:
		return "NIGHT_SHIP_AGROUND"
	return "NIGHT_MOTH_BARE"


## A post that loses the light says so once.
func _watch_posts(sim: NightSim) -> void:
	var towers: NightTowers = sim.towers
	var lit: int = 0
	for index: int in towers.count:
		lit += towers.active[index]
	if lit < _lit_posts:
		Audio.play_sfx_limited(&"dark", 0.6)
		for index: int in towers.count:
			if towers.active[index] == 0:
				_view.spawn_fx(NightEffects.PUFF, towers.position(index), 70.0)
	_lit_posts = lit
