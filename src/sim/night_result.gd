class_name NightResult
extends RefCounted
## How a night ended. Produced by NightSim, applied by Progress.

var survived: bool = false
var final_night: bool = false
var depth: int = 0
var seconds: float = 0.0
## Seconds past its end in which the dawn waited for the boss. Nobody is paid for them.
var overtime: float = 0.0
var kills: int = 0
var embers: int = 0
## Part of embers paid for holding on in a lost night.
var hold_embers: int = 0
## Share of the night the flame was held, 0 to 1.
var held: float = 0.0
var peak_enemies: int = 0
var kills_by_type: PackedInt32Array = PackedInt32Array()
var place: int = Places.NONE
var modifier: String = ""
## A deep night: no morning, the seconds are the score.
var endless: bool = false
var boss_rounds: int = 0
## The oath whose candle was at stake, see WayBack.
var candle: String = ""
## The kind that took most of the flame, EnemyTypes.NONE when nothing bit it.
var culprit: int = EnemyTypes.NONE
## The flame ended the night as strong as it began and never had to come back.
var whole_flame: bool = false


## The result of a night as it stands now.
static func of(sim: NightSim) -> NightResult:
	var params: NightParams = sim.params
	var outcome: NightResult = NightResult.new()
	outcome.survived = sim.survived
	outcome.final_night = params.final_night
	outcome.depth = params.depth
	outcome.seconds = sim.time if params.endless else minf(sim.time, params.duration)
	outcome.endless = params.endless
	outcome.overtime = 0.0 if params.endless else maxf(sim.time - params.duration, 0.0)
	outcome.candle = params.candle
	outcome.kills = sim.kills
	outcome.held = sim.progress()
	var bonus: float = NightSim.SURVIVE_BONUS if sim.survived else 1.0
	outcome.embers = floori(sim.embers.bank * bonus + 0.5)
	if not sim.survived:
		# A lost night still pays for every second the flame was held.
		var whole: float = maxf(NightParams.HOLD_EMBERS * params.ember_scale(), params.hold_least)
		outcome.hold_embers = floori(whole * outcome.held)
		outcome.embers += outcome.hold_embers
	outcome.peak_enemies = sim.peak_enemies
	outcome.place = params.place
	outcome.modifier = params.modifier
	outcome.boss_rounds = sim.boss.rounds if sim.boss != null else 0
	outcome.kills_by_type = sim.kills_by_type.duplicate()
	outcome.culprit = _worst(sim.horde.bitten)
	outcome.whole_flame = sim.flame >= params.flame_max - 0.001 and sim.relights == params.relights
	return outcome


static func _worst(bitten: PackedFloat32Array) -> int:
	var worst: int = EnemyTypes.NONE
	var most: float = 0.0
	for kind: int in bitten.size():
		if bitten[kind] > most:
			most = bitten[kind]
			worst = kind
	return worst
