class_name NightSounds
extends RefCounted
## Every game sound, generated in code. register_all() gives them to the Audio autoload.

const NAMES: Array[StringName] = [
	&"shot",
	&"kill",
	&"ember",
	&"bite",
	&"pulse",
	&"flare",
	&"blast",
	&"bell",
	&"surge",
	&"place",
	&"buy",
	&"night_won",
	&"night_lost",
	&"dawn",
]

static var _music: AudioStreamWAV


static func make(sound: StringName) -> AudioStreamWAV:
	match sound:
		&"shot":
			return SfxSynth.tone(1500.0, 620.0, 0.05, 0.1, 0.1)
		&"kill":
			return SfxSynth.tone(280.0, 80.0, 0.1, 0.2, 0.4, 3)
		&"ember":
			return SfxSynth.tone(980.0, 1480.0, 0.08, 0.13)
		&"bite":
			return SfxSynth.tone(130.0, 45.0, 0.24, 0.5, 0.3, 5)
		&"pulse":
			return SfxSynth.tone(110.0, 32.0, 0.55, 0.6, 0.25, 9)
		&"flare":
			return SfxSynth.tone(180.0, 460.0, 0.4, 0.2, 0.6, 13)
		&"blast":
			return SfxSynth.tone(170.0, 38.0, 0.32, 0.5, 0.5, 17)
		&"bell":
			return SfxSynth.chord([587.0, 880.0, 1174.0, 1760.0], 0.7, 0.16)
		&"surge":
			return SfxSynth.chord([73.0, 110.0, 146.0], 1.3, 0.5)
		&"place":
			return SfxSynth.tone(260.0, 520.0, 0.12, 0.3, 0.05)
		&"buy":
			return SfxSynth.chord([523.0, 659.0, 784.0, 1046.0], 0.6, 0.3, 0.06)
		&"night_won":
			return SfxSynth.chord([392.0, 523.0, 659.0, 784.0, 1046.0], 1.4, 0.34, 0.12)
		&"night_lost":
			return SfxSynth.chord([330.0, 262.0, 196.0, 147.0], 1.3, 0.34, 0.16)
		&"dawn":
			return SfxSynth.chord([196.0, 294.0, 392.0, 494.0, 587.0, 784.0], 4.0, 0.42, 0.35)
	return SfxSynth.click()


## The night ambience loop. Built once, it takes a moment.
static func music() -> AudioStreamWAV:
	if _music == null:
		_music = SfxSynth.drone(12.0, [55.0, 82.5, 110.0, 164.9, 220.3], 0.34)
	return _music


static func register_all(register: Callable) -> void:
	for sound: StringName in NAMES:
		register.call(sound, make(sound))
