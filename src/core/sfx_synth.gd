class_name SfxSynth
extends RefCounted
## Tiny procedural sounds so the template has audio feedback with zero asset files.
## Replace the entries in Audio with real streams per game.

const MIX_RATE: int = 44100


## One enveloped tone that can glide from freq_start to freq_end. 16 bit mono.
static func tone(
	freq_start: float,
	freq_end: float,
	duration: float,
	volume: float = 0.4,
	noise_mix: float = 0.0,
	seed_value: int = 7
) -> AudioStreamWAV:
	var frames: int = maxi(int(duration * float(MIX_RATE)), 1)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(frames * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var phase: float = 0.0
	var attack: float = minf(0.004 * float(MIX_RATE), float(frames) * 0.2)
	for frame: int in frames:
		var progress: float = float(frame) / float(frames)
		var freq: float = lerpf(freq_start, freq_end, progress)
		phase += TAU * freq / float(MIX_RATE)
		var envelope: float = minf(float(frame) / maxf(attack, 1.0), 1.0) * pow(1.0 - progress, 2.2)
		var value: float = sin(phase) * (1.0 - noise_mix) + rng.randf_range(-1.0, 1.0) * noise_mix
		var sample: int = int(clampf(value * envelope * volume, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(frame * 2, sample)
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream


static func hover() -> AudioStreamWAV:
	return tone(880.0, 990.0, 0.035, 0.16)


static func click() -> AudioStreamWAV:
	return tone(660.0, 440.0, 0.07, 0.32)


static func confirm() -> AudioStreamWAV:
	return tone(520.0, 1040.0, 0.14, 0.3)


static func back() -> AudioStreamWAV:
	return tone(440.0, 260.0, 0.11, 0.3)


static func pickup() -> AudioStreamWAV:
	return tone(780.0, 1560.0, 0.16, 0.34)


static func error() -> AudioStreamWAV:
	return tone(180.0, 120.0, 0.18, 0.34, 0.25)


## Several sine partials played together with one decay. For bells and jingles.
## step_seconds above 0 plays the partials one after another (an arpeggio).
static func chord(
	freqs: PackedFloat32Array, duration: float, volume: float = 0.3, step_seconds: float = 0.0
) -> AudioStreamWAV:
	var frames: int = maxi(int(duration * float(MIX_RATE)), 1)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(frames * 2)
	var count: int = maxi(freqs.size(), 1)
	for frame: int in frames:
		var seconds: float = float(frame) / float(MIX_RATE)
		var value: float = 0.0
		for index: int in freqs.size():
			var local: float = seconds - step_seconds * float(index)
			if local < 0.0:
				continue
			var span: float = maxf(duration - step_seconds * float(index), 0.001)
			var envelope: float = minf(local / 0.005, 1.0) * pow(maxf(1.0 - local / span, 0.0), 2.0)
			value += sin(TAU * freqs[index] * local) * envelope
		var sample: int = int(clampf(value / float(count) * volume * 1.6, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(frame * 2, sample)
	return _stream(bytes, MIX_RATE, false)


## A seamless loop of slow beating partials and soft wind. For the night ambience.
## Every partial and wobble completes whole cycles in the loop, so it has no click.
static func drone(seconds: float, freqs: PackedFloat32Array, volume: float = 0.2) -> AudioStreamWAV:
	var rate: int = MIX_RATE / 2
	var frames: int = maxi(int(seconds * float(rate)), 1)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(frames * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var wind: float = 0.0
	var count: int = maxi(freqs.size(), 1)
	for frame: int in frames:
		var turn: float = float(frame) / float(frames)
		var value: float = 0.0
		for index: int in freqs.size():
			var cycles: float = roundf(freqs[index] * seconds)
			var wobble: float = 0.6 + 0.4 * sin(TAU * turn * float(index + 1) + float(index))
			value += sin(TAU * cycles * turn) * wobble
		wind += (rng.randf_range(-1.0, 1.0) - wind) * 0.02
		var gust: float = 0.5 + 0.5 * sin(TAU * turn * 2.0)
		var mixed: float = value / float(count) + wind * 1.4 * gust
		bytes.encode_s16(frame * 2, int(clampf(mixed * volume, -1.0, 1.0) * 32767.0))
	return _stream(bytes, rate, true)


static func _stream(bytes: PackedByteArray, rate: int, looped: bool) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = bytes.size() / 2
	return stream
