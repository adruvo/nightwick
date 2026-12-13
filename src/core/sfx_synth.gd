class_name SfxSynth
extends RefCounted
## Procedural sounds with zero asset files: tones, filtered noise, chords, loops, and a mixer
## that sets the peak of the result, so nothing made here can clip.

const MIX_RATE: int = 44100
## Loops need no treble, so they run at half the rate and take half the time to build.
const LOOP_RATE: int = 22050
const LOOP_FADE: float = 0.5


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


## Noise through a low-pass that glides from one cutoff to another. Whooshes, cracks, wind.
static func noise(
	duration: float, cutoff_from: float, cutoff_to: float, volume: float = 0.4, seed_value: int = 7
) -> AudioStreamWAV:
	var frames: int = maxi(int(duration * float(MIX_RATE)), 1)
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(frames)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var low: float = 0.0
	var lower: float = 0.0
	# A rising sweep swells, a falling one hits first and dies away.
	var rising: bool = cutoff_to > cutoff_from
	for frame: int in frames:
		var progress: float = float(frame) / float(frames)
		var cutoff: float = cutoff_from * pow(cutoff_to / cutoff_from, progress)
		var pass_share: float = 1.0 - exp(-TAU * cutoff / float(MIX_RATE))
		low += (rng.randf_range(-1.0, 1.0) - low) * pass_share
		lower += (low - lower) * pass_share
		var envelope: float = pow(1.0 - progress, 2.0)
		if rising:
			envelope = sin(PI * pow(progress, 0.6)) * (1.0 - progress * 0.5)
		values[frame] = lower * envelope * minf(float(frame) / 60.0, 1.0)
	return _normalized(values, volume, MIX_RATE, false)


## Plays several sounds at once as one sound whose loudest sample is exactly peak_level.
static func mix(parts: Array[AudioStreamWAV], peak_level: float) -> AudioStreamWAV:
	var frames: int = 1
	for part: AudioStreamWAV in parts:
		frames = maxi(frames, part.data.size() / 2)
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(frames)
	for part: AudioStreamWAV in parts:
		var data: PackedByteArray = part.data
		for frame: int in data.size() / 2:
			values[frame] += float(data.decode_s16(frame * 2)) / 32767.0
	return _normalized(values, peak_level, MIX_RATE, false)


## A seamless loop of slow beating partials and soft wind. For the night ambience.
## Every partial and wobble completes whole cycles in the loop, so it has no click.
static func drone(seconds: float, freqs: PackedFloat32Array, volume: float = 0.2) -> AudioStreamWAV:
	var frames: int = maxi(int(seconds * float(LOOP_RATE)), 1)
	var values: PackedFloat32Array = _wind_bed(frames, 0.02, 11)
	var share: float = 1.0 / float(maxi(freqs.size(), 1))
	for index: int in freqs.size():
		var pitch: float = TAU * roundf(freqs[index] * seconds) / float(frames)
		var sway: float = TAU * float(index + 1) / float(frames)
		for frame: int in frames:
			var at: float = float(frame)
			values[frame] += (sin(pitch * at) * (0.6 + 0.4 * sin(sway * at + float(index))) * share)
	return _normalized(values, volume, LOOP_RATE, true)


## A burning wick: a low bed of air with crackles that snap at random moments.
static func fire_loop(seconds: float, volume: float = 0.4) -> AudioStreamWAV:
	var frames: int = maxi(int(seconds * float(LOOP_RATE)), 1)
	var values: PackedFloat32Array = _wind_bed(frames, 0.06, 41)
	for frame: int in frames:
		values[frame] *= 0.8 + 0.2 * sin(TAU * 5.0 * float(frame) / float(frames))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	for snap: int in int(seconds * 13.0):
		var start: int = rng.randi_range(0, frames - 1)
		var length: int = rng.randi_range(30, 260)
		var loud: float = pow(rng.randf(), 3.0) * 0.9 + 0.08
		var last: float = 0.0
		for frame: int in length:
			var fade: float = pow(1.0 - float(frame) / float(length), 3.0)
			var raw: float = rng.randf_range(-1.0, 1.0)
			# The difference of noise is bright, like wood splitting.
			values[(start + frame) % frames] += (raw - last) * 0.6 * fade * loud
			last = raw
	return _normalized(values, volume, LOOP_RATE, true)


## The voice of a horde: beating low growls under a dry whisper.
static func horde_loop(seconds: float, volume: float = 0.4) -> AudioStreamWAV:
	var frames: int = maxi(int(seconds * float(LOOP_RATE)), 1)
	var values: PackedFloat32Array = _wind_bed(frames, 0.3, 51)
	for frame: int in frames:
		var turn: float = TAU * float(frame) / float(frames)
		# Whispers come in waves that never line up.
		values[frame] *= 0.22 * (0.5 + 0.3 * sin(turn * 7.0) + 0.2 * sin(turn * 11.0 + 1.0))
	for voice: Vector2 in [Vector2(49.0, 0.5), Vector2(51.5, 0.45), Vector2(73.5, 0.3)]:
		var pitch: float = TAU * roundf(voice.x * seconds) / float(frames)
		for frame: int in frames:
			var wave: float = sin(pitch * float(frame))
			# Squashing the sine adds the odd partials of a growl.
			values[frame] += wave * (1.6 - 0.6 * wave * wave) * voice.y * 0.6
	return _normalized(values, volume, LOOP_RATE, true)


## Loudest sample of a stream, 0 to 1.
static func peak(stream: AudioStreamWAV) -> float:
	var top: int = 0
	var data: PackedByteArray = stream.data
	for frame: int in data.size() / 2:
		top = maxi(top, absi(data.decode_s16(frame * 2)))
	return float(top) / 32767.0


## Root mean square of a stream: how loud it feels.
static func loudness(stream: AudioStreamWAV) -> float:
	var sum: float = 0.0
	var data: PackedByteArray = stream.data
	var frames: int = maxi(data.size() / 2, 1)
	for frame: int in data.size() / 2:
		var value: float = float(data.decode_s16(frame * 2)) / 32767.0
		sum += value * value
	return sqrt(sum / float(frames))


## Low-passed noise that loops: the end is blended into what came before the start.
static func _wind_bed(frames: int, pass_share: float, seed_value: int) -> PackedFloat32Array:
	var fade: int = mini(int(LOOP_FADE * float(LOOP_RATE)), frames)
	var raw: PackedFloat32Array = PackedFloat32Array()
	raw.resize(frames + fade)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var low: float = 0.0
	for frame: int in frames + fade:
		low += (rng.randf_range(-1.0, 1.0) - low) * pass_share
		raw[frame] = low
	for frame: int in fade:
		var share: float = float(frame) / float(fade)
		raw[frames + frame] = raw[frames + frame] * (1.0 - share) + raw[frame] * share
	var values: PackedFloat32Array = raw.slice(fade, frames + fade)
	return values


## Scales the samples so the loudest one is peak_level, and packs them as 16 bit.
static func _normalized(
	values: PackedFloat32Array, peak_level: float, rate: int, looped: bool
) -> AudioStreamWAV:
	var top: float = 0.0001
	for value: float in values:
		top = maxf(top, absf(value))
	var gain: float = clampf(peak_level, 0.0, 0.98) / top * 32767.0
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(values.size() * 2)
	for frame: int in values.size():
		bytes.encode_s16(frame * 2, int(values[frame] * gain))
	return _stream(bytes, rate, looped)


static func _stream(bytes: PackedByteArray, rate: int, looped: bool) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		# The last frame that is played. One more reads past the buffer and crashes Android.
		stream.loop_end = bytes.size() / 2 - 1
	return stream
