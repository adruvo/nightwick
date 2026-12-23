class_name NightSounds
extends RefCounted
## Every game sound, generated in code. register_all() gives the short ones to the Audio
## autoload, loops() are the three layers NightMix balances during a night.

const NAMES: Array[StringName] = [
	&"shot",
	&"kill_mite",
	&"kill_skitter",
	&"kill_brood",
	&"kill_hulk",
	&"kill_gloom",
	&"kill_moth",
	&"kill_shade",
	&"kill_snuffer",
	&"kill_gleaner",
	&"kill_stag",
	&"kill_shell",
	&"kill_whisper",
	&"kill_weaver",
	&"kill_night",
	&"kill_wisp",
	&"kill_howler",
	&"kill_stone",
	&"kill_ship",
	&"heave",
	&"slam",
	&"hull",
	&"lantern",
	&"howl",
	&"torch",
	&"wire",
	&"rush",
	&"weave",
	&"tear",
	&"breath",
	&"choke",
	&"rest",
	&"gutter",
	&"moth",
	&"march",
	&"kindle",
	&"ember",
	&"bite",
	&"pulse",
	&"flare",
	&"blast",
	&"bell",
	&"lens",
	&"horn",
	&"surge",
	&"turn",
	&"dark",
	&"place",
	&"buy",
	&"night_won",
	&"night_lost",
	&"dawn",
]
## Kill sound per EnemyTypes id.
const KILLS: Array[StringName] = [
	&"kill_mite",
	&"kill_skitter",
	&"kill_brood",
	&"kill_hulk",
	&"kill_gloom",
	&"kill_moth",
	&"kill_shade",
	&"kill_snuffer",
	&"kill_gleaner",
	&"kill_stag",
	&"kill_shell",
	&"kill_whisper",
	&"kill_weaver",
	&"kill_night",
	&"kill_wisp",
	&"kill_howler",
	&"kill_stone",
	&"kill_ship",
]
const LOOP_SECONDS: float = 8.0

static var _loops: Array[AudioStreamWAV] = []


static func make(sound: StringName) -> AudioStreamWAV:
	match sound:
		&"shot":
			# A dry electric snap.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(2300.0, 480.0, 0.06, 0.3, 0.15, 3),
						SfxSynth.noise(0.05, 5200.0, 1600.0, 0.5, 5),
					],
					0.2
				)
			)
		&"lens":
			# Glass that sings and a hot hiss where the ray lands.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(1760.0, 1320.0, 0.34, 0.5, 0.0),
						SfxSynth.tone(2640.0, 1980.0, 0.3, 0.25, 0.0),
						SfxSynth.noise(0.3, 1800.0, 6200.0, 0.4, 61),
					],
					0.3
				)
			)
		&"horn":
			# A short low blow that pushes the air.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(98.0, 131.0, 0.55, 0.8, 0.25),
						SfxSynth.tone(196.0, 262.0, 0.5, 0.4, 0.2),
						SfxSynth.noise(0.5, 700.0, 180.0, 0.45, 62),
					],
					0.4
				)
			)
		&"kill_mite":
			# A small shell cracks.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.05, 3200.0, 900.0, 0.9, 21),
						SfxSynth.tone(520.0, 170.0, 0.09, 0.5, 0.1),
					],
					0.26
				)
			)
		&"kill_skitter":
			# A blade whips past and snaps.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(1500.0, 300.0, 0.12, 0.5, 0.1, 4),
						SfxSynth.noise(0.14, 6000.0, 700.0, 0.6, 22),
					],
					0.26
				)
			)
		&"kill_brood":
			# A wet burst with three drops after it.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.24, 900.0, 180.0, 1.0, 23),
						SfxSynth.tone(210.0, 60.0, 0.22, 0.7, 0.1, 5),
						SfxSynth.chord([620.0, 490.0, 390.0], 0.3, 0.6, 0.07),
					],
					0.4
				)
			)
		&"kill_hulk":
			# The ground takes the weight, then the bones settle.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(95.0, 30.0, 0.8, 1.0, 0.05, 6),
						SfxSynth.noise(0.6, 700.0, 70.0, 1.0, 24),
						SfxSynth.noise(0.06, 3000.0, 1200.0, 0.5, 25),
					],
					0.62
				)
			)
		&"kill_gloom":
			# Light rushes back in: a rising shimmer.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(240.0, 980.0, 0.7, 0.4, 0.0),
						SfxSynth.tone(242.0, 1470.0, 0.7, 0.25, 0.0),
						SfxSynth.noise(0.7, 400.0, 5200.0, 0.35, 26),
					],
					0.42
				)
			)
		&"kill_moth":
			# The great wings fold: a long fall and the dust that settles after it.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(320.0, 36.0, 1.6, 0.9, 0.05, 41),
						SfxSynth.noise(1.8, 2400.0, 120.0, 0.8, 42),
						SfxSynth.chord([392.0, 587.0, 784.0], 1.6, 0.5, 0.2),
					],
					0.6
				)
			)
		&"kill_shade":
			# A breath that was never there.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.4, 300.0, 3600.0, 0.6, 71),
						SfxSynth.tone(700.0, 350.0, 0.3, 0.3, 0.1, 72),
					],
					0.26
				)
			)
		&"kill_snuffer":
			# A wet finger on a wick.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.3, 5200.0, 1500.0, 0.8, 73),
						SfxSynth.tone(260.0, 120.0, 0.12, 0.6, 0.1),
					],
					0.28
				)
			)
		&"kill_gleaner":
			# A full belly tears and the embers ring out of it.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.3, 1100.0, 160.0, 0.9, 74),
						SfxSynth.chord([523.0, 659.0, 784.0, 1047.0], 0.5, 0.7, 0.05),
					],
					0.42
				)
			)
		&"kill_wisp":
			# A candle blown out close to the ear, and a thin ring after it.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.18, 6000.0, 2400.0, 0.5, 91),
						SfxSynth.tone(1400.0, 2100.0, 0.25, 0.35, 0.05, 92),
					],
					0.24
				)
			)
		&"kill_howler":
			# A howl cut short in the throat.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(420.0, 180.0, 0.45, 0.7, 0.05, 93),
						SfxSynth.noise(0.25, 1400.0, 300.0, 0.6, 94),
					],
					0.4
				)
			)
		&"howl":
			# A long rising call that the dark answers.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(260.0, 520.0, 0.9, 0.6, 0.3, 95),
						SfxSynth.tone(390.0, 700.0, 0.9, 0.3, 0.3, 96),
						SfxSynth.noise(0.6, 900.0, 300.0, 0.25, 97),
					],
					0.42
				)
			)
		&"kill_stag":
			# The ribs crack one after the other, then the ice answers from far below.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.12, 4200.0, 900.0, 0.9, 75),
						SfxSynth.tone(150.0, 40.0, 1.7, 0.9, 0.05, 76),
						SfxSynth.chord([294.0, 440.0, 659.0], 1.7, 0.5, 0.25),
					],
					0.6
				)
			)
		&"moth":
			# A dry beat of wings before it dives.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.5, 900.0, 260.0, 1.0, 43),
						SfxSynth.tone(150.0, 92.0, 0.5, 0.6, 0.1, 44),
					],
					0.5
				)
			)
		&"march":
			# Iron feet set down together.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(140.0, 70.0, 0.18, 1.0, 0.05, 45),
						SfxSynth.noise(0.12, 1800.0, 400.0, 0.6, 46),
						SfxSynth.chord([392.0, 523.0], 0.35, 0.4, 0.05),
					],
					0.45
				)
			)
		&"kindle":
			# Old stone takes fire: a low hum that opens up.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(110.0, 220.0, 0.9, 0.6, 0.0),
						SfxSynth.chord([330.0, 440.0, 660.0], 1.1, 0.5, 0.08),
					],
					0.42
				)
			)
		&"ember":
			# A glass tick: it must survive being played twenty times a second and pitched up.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.chord([660.0, 1320.0, 1986.0], 0.22, 0.5),
						SfxSynth.noise(0.015, 7000.0, 3000.0, 0.2, 27),
					],
					0.17
				)
			)
		&"bite":
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(150.0, 42.0, 0.3, 1.0, 0.1, 5),
						SfxSynth.noise(0.2, 2200.0, 250.0, 0.7, 28),
					],
					0.6
				)
			)
		&"pulse":
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(120.0, 28.0, 0.8, 1.0, 0.05, 9),
						SfxSynth.noise(0.75, 4200.0, 120.0, 0.9, 29),
					],
					0.68
				)
			)
		&"flare":
			# A breath, then the flame roars up.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.noise(0.65, 260.0, 3800.0, 1.0, 13),
						SfxSynth.tone(70.0, 150.0, 0.55, 0.6, 0.1, 14),
					],
					0.44
				)
			)
		&"blast":
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(130.0, 32.0, 0.45, 1.0, 0.1, 17),
						SfxSynth.noise(0.4, 2600.0, 160.0, 0.9, 30),
					],
					0.5
				)
			)
		&"bell":
			return SfxSynth.chord([293.0, 587.0, 880.0, 1174.0, 1763.0], 1.1, 0.2)
		&"surge":
			# The horde calls: a horn made of beating fifths.
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.chord([73.0, 74.2, 110.0, 146.0, 219.0], 1.6, 1.0),
						SfxSynth.noise(1.2, 300.0, 900.0, 0.4, 31),
					],
					0.52
				)
			)
		&"turn":
			# The eyes open somewhere else: two low notes, the second one wrong.
			return SfxSynth.chord([196.0, 138.6, 277.5], 1.0, 0.42, 0.14)
		&"dark":
			# A post loses the light.
			return SfxSynth.tone(420.0, 90.0, 0.35, 0.28, 0.12, 33)
		&"place":
			return (
				SfxSynth
				. mix(
					[
						SfxSynth.tone(170.0, 90.0, 0.12, 1.0, 0.1, 34),
						SfxSynth.chord([523.0, 784.0], 0.25, 0.5, 0.05),
					],
					0.42
				)
			)
		&"buy":
			return SfxSynth.chord([523.0, 659.0, 784.0, 1046.0], 0.6, 0.5, 0.06)
		&"night_won":
			return SfxSynth.chord([392.0, 523.0, 659.0, 784.0, 1046.0], 1.6, 0.55, 0.12)
		&"night_lost":
			return SfxSynth.chord([330.0, 262.0, 196.0, 147.0], 1.5, 0.55, 0.16)
		&"dawn":
			return SfxSynth.chord([196.0, 294.0, 392.0, 494.0, 587.0, 784.0], 4.0, 0.7, 0.35)
	return FarSounds.make(sound)


## The three loops of a night, in NightMix.Layer order. Built once.
static func loops() -> Array[AudioStreamWAV]:
	if _loops.is_empty():
		_loops = [
			SfxSynth.fire_loop(LOOP_SECONDS, 0.4),
			SfxSynth.drone(LOOP_SECONDS, [55.0, 82.5, 110.0, 164.75, 220.25], 0.3),
			SfxSynth.horde_loop(LOOP_SECONDS, 0.42),
		]
	return _loops


static func register_all(register: Callable) -> void:
	for sound: StringName in NAMES:
		register.call(sound, make(sound))
