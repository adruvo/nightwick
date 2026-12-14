class_name NightResult
extends RefCounted
## How a night ended. Produced by NightSim, applied by Progress.

var survived: bool = false
var final_night: bool = false
var depth: int = 0
var seconds: float = 0.0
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
