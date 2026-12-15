class_name NightTwists
extends RefCounted
## What two of the late twists do during a night, see NightModifiers: the moon of the eclipse
## that covers the flame on time, and the hunger of the flame. And the deep night, which
## gets one depth deeper every NightSim.DEEPER_SECONDS.

## The moon covers the flame for ECLIPSE_SECONDS of every ECLIPSE_EVERY, the first time after
## ECLIPSE_FIRST, and the dark gives a sign ECLIPSE_WARN seconds ahead.
const ECLIPSE_FIRST: float = 12.0
const ECLIPSE_EVERY: float = 18.0
const ECLIPSE_SECONDS: float = 5.0
const ECLIPSE_WARN: float = 2.5

## The moon covers the flame now, and it will soon.
var eclipsed: bool = false
var eclipse_warning: bool = false
## The moon started to cover the flame in the last step.
var ev_eclipse: bool = false

var _deeper_in: float = NightSim.DEEPER_SECONDS


func step(sim: NightSim) -> void:
	if sim.params.eclipse > 0.0:
		_watch_moon(sim.time)
	if sim.params.hunger > 0.0:
		# The hunger takes the flame down to its last bite, never further.
		sim.flame = maxf(sim.flame - sim.params.hunger * sim.dt, minf(sim.flame, 1.0))
	if sim.params.endless:
		_deeper_in -= sim.dt
		if _deeper_in <= 0.0:
			_deeper_in = NightSim.DEEPER_SECONDS
			sim.params.depth += 1


## Seconds since the moon last started to cover the flame, below 0 before the first time.
static func eclipse_phase(time: float) -> float:
	if time < ECLIPSE_FIRST:
		return time - ECLIPSE_FIRST
	return fposmod(time - ECLIPSE_FIRST, ECLIPSE_EVERY)


func _watch_moon(time: float) -> void:
	var phase: float = eclipse_phase(time)
	var now: bool = phase >= 0.0 and phase < ECLIPSE_SECONDS
	ev_eclipse = now and not eclipsed
	eclipsed = now
	var until: float = -phase if phase < 0.0 else ECLIPSE_EVERY - phase
	eclipse_warning = not now and until <= ECLIPSE_WARN
