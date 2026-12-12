class_name NightResult
extends RefCounted
## How a night ended. Produced by NightSim, applied by Progress.

var survived: bool = false
var final_night: bool = false
var depth: int = 0
var seconds: float = 0.0
var kills: int = 0
var embers: int = 0
var peak_enemies: int = 0
var kills_by_type: PackedInt32Array = PackedInt32Array()
