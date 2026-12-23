class_name FarSounds
extends RefCounted
## Sounds of the last three places, the torch and the wire, and of the two oldest bosses.
## NightSounds asks here for every name it does not know.


static func make(sound: StringName) -> AudioStreamWAV:
	var parts: Array[AudioStreamWAV] = []
	var level: float = 0.4
	match sound:
		&"kill_shell":
			# A heavy plate falls on stone and rings out.
			level = 0.44
			parts = [
				SfxSynth.chord([311.0, 466.0, 742.0, 1109.0], 0.7, 0.6),
				SfxSynth.noise(0.06, 3800.0, 900.0, 0.9, 81),
				SfxSynth.tone(120.0, 55.0, 0.25, 0.9, 0.1, 82),
			]
		&"kill_whisper":
			# The whisper breaks off in the middle of a word.
			level = 0.24
			parts = [
				SfxSynth.noise(0.11, 2600.0, 5200.0, 0.8, 83),
				SfxSynth.tone(880.0, 1240.0, 0.07, 0.35, 0.2, 84),
			]
		&"kill_stone":
			# It breaks from the head to the foot, and the ring hums after it.
			level = 0.6
			parts = [
				SfxSynth.noise(0.9, 2600.0, 120.0, 1.0, 106),
				SfxSynth.tone(84.0, 30.0, 1.4, 1.0, 0.08, 107),
				SfxSynth.chord([147.0, 220.0, 294.0, 440.0], 2.4, 0.6, 0.16),
			]
		&"kill_ship":
			# Her bell, once for everybody aboard, over timber that gives way.
			level = 0.56
			parts = [
				SfxSynth.chord([392.0, 784.0, 1178.0, 1646.0], 2.8, 0.7, 0.0),
				SfxSynth.noise(1.2, 900.0, 140.0, 0.7, 108),
				SfxSynth.chord([196.0, 247.0, 294.0, 392.0], 3.2, 0.6, 0.35),
			]
		&"heave":
			# Stone over gravel, one step.
			level = 0.3
			parts = [
				SfxSynth.noise(0.62, 620.0, 180.0, 1.0, 109),
				SfxSynth.tone(58.0, 41.0, 0.5, 0.9, 0.12, 110),
			]
		&"slam":
			# A great weight comes down.
			level = 0.56
			parts = [
				SfxSynth.tone(96.0, 27.0, 0.9, 1.0, 0.1, 111),
				SfxSynth.noise(0.5, 2200.0, 140.0, 0.8, 112),
			]
		&"hull":
			# Old timber groans, and water rushes along it.
			level = 0.46
			parts = [
				SfxSynth.tone(104.0, 71.0, 1.3, 0.8, 0.22, 113),
				SfxSynth.tone(157.0, 118.0, 1.1, 0.4, 0.3, 114),
				SfxSynth.noise(1.4, 380.0, 1500.0, 0.6, 115),
			]
		&"lantern":
			# A wick takes, behind glass.
			level = 0.3
			parts = [
				SfxSynth.chord([587.0, 880.0, 1175.0], 0.9, 0.6, 0.05),
				SfxSynth.noise(0.12, 900.0, 3400.0, 0.4, 116),
			]
		&"kill_weaver":
			# Every string of the web snaps from the deepest to the highest, then it lands.
			level = 0.6
			parts = [
				SfxSynth.chord([110.0, 165.0, 247.0, 370.0, 554.0, 831.0], 1.7, 0.7, 0.07),
				SfxSynth.tone(90.0, 28.0, 1.3, 1.0, 0.05, 85),
				SfxSynth.noise(1.0, 1500.0, 90.0, 0.7, 86),
			]
		&"kill_night":
			# All the light it has drunk comes back, over a floor that gives way.
			level = 0.66
			parts = [
				SfxSynth.tone(60.0, 24.0, 2.6, 1.0, 0.05, 87),
				SfxSynth.noise(2.4, 160.0, 6800.0, 0.6, 88),
				SfxSynth.chord([196.0, 294.0, 392.0, 587.0, 784.0, 1175.0], 2.8, 0.8, 0.12),
			]
		&"torch":
			# Pitch spits.
			level = 0.12
			parts = [
				SfxSynth.noise(0.22, 700.0, 2600.0, 0.8, 89),
				SfxSynth.tone(95.0, 130.0, 0.2, 0.4, 0.1, 90),
			]
		&"wire":
			# Something touches a hot wire: a short sizzle on one thin note.
			level = 0.17
			parts = [
				SfxSynth.noise(0.16, 6800.0, 3000.0, 0.8, 91),
				SfxSynth.tone(1180.0, 1120.0, 0.18, 0.4, 0.02, 92),
			]
		&"rush":
			# Six voices breathe in together and run.
			level = 0.5
			parts = [
				SfxSynth.noise(0.9, 500.0, 5600.0, 1.0, 93),
				SfxSynth.tone(440.0, 830.0, 0.8, 0.3, 0.1, 94),
				SfxSynth.tone(466.0, 880.0, 0.8, 0.3, 0.1, 95),
			]
		&"weave":
			# Threads shoot out and are drawn tight.
			level = 0.46
			parts = [
				SfxSynth.noise(0.2, 900.0, 6400.0, 0.7, 96),
				SfxSynth.tone(180.0, 720.0, 0.6, 0.5, 0.15, 97),
				SfxSynth.chord([233.0, 247.0, 349.0], 0.9, 0.5, 0.09),
			]
		&"tear":
			# One string snaps.
			level = 0.34
			parts = [
				SfxSynth.tone(990.0, 330.0, 0.2, 0.7, 0.05, 98),
				SfxSynth.noise(0.04, 6000.0, 2400.0, 0.8, 99),
			]
		&"breath":
			# It draws the air out of the night, longer than a breath should be.
			level = 0.5
			parts = [
				SfxSynth.noise(2.5, 140.0, 1900.0, 1.0, 100),
				SfxSynth.tone(52.0, 104.0, 2.5, 0.7, 0.05, 101),
			]
		&"choke":
			# The breath breaks and the light bursts out.
			level = 0.62
			parts = [
				SfxSynth.noise(0.5, 5200.0, 300.0, 1.0, 102),
				SfxSynth.tone(220.0, 44.0, 0.9, 0.9, 0.2, 103),
				SfxSynth.chord([392.0, 587.0, 880.0], 1.2, 0.6, 0.06),
			]
		&"rest":
			# The flame is put out by hand: a small breath, and a warm note that stays.
			level = 0.36
			parts = [
				SfxSynth.noise(0.4, 2400.0, 500.0, 0.6, 104),
				SfxSynth.chord([196.0, 294.0, 494.0, 587.0], 3.4, 0.7, 0.3),
			]
		&"gutter":
			# The flame is nearly gone: it beats twice like a heart and gasps for air.
			level = 0.3
			parts = [
				SfxSynth.chord([98.0, 73.0], 0.5, 1.0, 0.17),
				SfxSynth.noise(0.34, 300.0, 1500.0, 0.35, 105),
			]
		_:
			return SfxSynth.click()
	return SfxSynth.mix(parts, level)
