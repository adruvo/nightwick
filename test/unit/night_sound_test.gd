extends GdUnitTestSuite
## NightSounds, SfxSynth and NightMix. Nobody listens to a test run, so the samples are
## measured instead: nothing clips, nothing is silent, loops join, loud things are louder.


func _at(stream: AudioStreamWAV, frame: int) -> float:
	return float(stream.data.decode_s16(frame * 2)) / 32767.0


func test_every_sound_is_registered_and_never_clips() -> void:
	var made: Dictionary[StringName, AudioStreamWAV] = {}
	NightSounds.register_all(
		func(sound: StringName, stream: AudioStreamWAV) -> void: made[sound] = stream
	)
	assert_int(made.size()).is_equal(NightSounds.NAMES.size())
	for sound: StringName in NightSounds.NAMES:
		var stream: AudioStreamWAV = made[sound]
		var peak: float = SfxSynth.peak(stream)
		var note: String = "%s peak %.3f loudness %.3f" % [sound, peak, SfxSynth.loudness(stream)]
		assert_float(peak).override_failure_message(note).is_between(0.05, 0.75)
		assert_float(SfxSynth.loudness(stream)).override_failure_message(note).is_between(
			0.006, 0.3
		)
		# It starts and ends in silence, so it cannot click.
		var last: int = stream.data.size() / 2 - 1
		assert_float(absf(_at(stream, 0))).override_failure_message(note).is_less(0.05)
		assert_float(absf(_at(stream, last))).override_failure_message(note).is_less(0.03)


func test_every_kind_of_nightmare_dies_with_its_own_sound() -> void:
	assert_int(NightSounds.KILLS.size()).is_equal(EnemyTypes.COUNT)
	var seen: Array[PackedByteArray] = []
	for sound: StringName in NightSounds.KILLS:
		assert_bool(NightSounds.NAMES.has(sound)).is_true()
		var data: PackedByteArray = NightSounds.make(sound).data
		assert_bool(seen.has(data)).is_false()
		seen.append(data)


func test_the_far_places_have_sounds_of_their_own() -> void:
	var seen: Array[PackedByteArray] = []
	var far: Array[StringName] = [
		&"torch",
		&"wire",
		&"rush",
		&"weave",
		&"tear",
		&"breath",
		&"choke",
		&"heave",
		&"slam",
		&"hull",
		&"lantern"
	]
	for sound: StringName in far:
		assert_bool(NightSounds.NAMES.has(sound)).is_true()
		var data: PackedByteArray = FarSounds.make(sound).data
		assert_bool(seen.has(data)).is_false()
		seen.append(data)
	# The wire burns four times a second, the Night chokes a few times in a whole game.
	var wire: float = SfxSynth.loudness(FarSounds.make(&"wire"))
	assert_float(wire).is_less(SfxSynth.loudness(FarSounds.make(&"choke")))


func test_a_flame_that_is_nearly_out_beats_faster_the_less_is_left() -> void:
	assert_int(_beats(1.0)).is_equal(0)
	var low: int = _beats(0.3)
	assert_int(low).is_between(5, 9)
	assert_int(_beats(0.02)).is_greater(low)


## How often a flame of this share is heard in ten seconds.
func _beats(share: float) -> int:
	var sim: NightSim = NightSim.new(NightParams.new())
	sim.flame = sim.params.flame_max * share
	var view: NightView = auto_free(NightView.new())
	var hud: NightHud = auto_free(NightHud.new())
	var feedback: NightFeedback = NightFeedback.new(view, hud, null)
	var count: int = 0
	for step: int in roundi(10.0 / sim.dt):
		count += 1 if feedback.beats(sim) else 0
	return count


func test_frequent_sounds_are_quieter_than_rare_ones() -> void:
	var ember: float = SfxSynth.peak(NightSounds.make(&"ember"))
	var shot: float = SfxSynth.peak(NightSounds.make(&"shot"))
	var mite: float = SfxSynth.peak(NightSounds.make(&"kill_mite"))
	var hulk: float = SfxSynth.peak(NightSounds.make(&"kill_hulk"))
	var bite: float = SfxSynth.peak(NightSounds.make(&"bite"))
	assert_float(ember).is_less(mite)
	assert_float(shot).is_less(mite)
	assert_float(mite).is_less(bite)
	assert_float(mite * 2.0).is_less(hulk)


func test_loops_join_without_a_click_and_leave_headroom_together() -> void:
	var loops: Array[AudioStreamWAV] = NightSounds.loops()
	assert_int(loops.size()).is_equal(NightMix.LAYERS)
	assert_bool(NightSounds.loops()[0] == loops[0]).is_true()
	var together: float = 0.0
	for stream: AudioStreamWAV in loops:
		var frames: int = stream.data.size() / 2
		assert_int(stream.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
		assert_int(stream.loop_end).is_equal(frames - 1)
		assert_int(frames).is_equal(int(NightSounds.LOOP_SECONDS * SfxSynth.LOOP_RATE))
		# The step over the seam is no bigger than ordinary steps inside the loop.
		var biggest: float = 0.0
		for frame: int in range(1, frames):
			biggest = maxf(biggest, absf(_at(stream, frame) - _at(stream, frame - 1)))
		assert_float(absf(_at(stream, 0) - _at(stream, frames - 1))).is_less_equal(biggest)
		assert_float(SfxSynth.loudness(stream)).is_between(0.01, 0.25)
		together += SfxSynth.loudness(stream)
	assert_float(together).is_less(0.45)


func test_synth_parts() -> void:
	var tone: AudioStreamWAV = SfxSynth.tone(440.0, 220.0, 0.1, 0.5)
	var air: AudioStreamWAV = SfxSynth.noise(0.2, 400.0, 4000.0, 0.5)
	assert_float(SfxSynth.peak(air)).is_equal_approx(0.5, 0.01)
	var both: AudioStreamWAV = SfxSynth.mix([tone, air, tone, tone], 0.6)
	assert_int(both.data.size()).is_equal(air.data.size())
	assert_float(SfxSynth.peak(both)).is_equal_approx(0.6, 0.01)
	assert_float(SfxSynth.peak(SfxSynth.mix([tone], 5.0))).is_less(1.0)
	assert_int(SfxSynth.chord([220.0, 330.0], 0.2, 0.4, 0.05).data.size()).is_greater(1000)
	var drone: AudioStreamWAV = SfxSynth.drone(1.0, [110.0], 0.3)
	assert_bool(SfxSynth.drone(1.0, [110.0], 0.3).data == drone.data).is_true()


func test_ember_chain_climbs_and_falls_back() -> void:
	var mix: NightMix = NightMix.new()
	var last: float = 0.0
	for ember: int in NightMix.SCALE.size():
		var pitch: float = mix.ember_pitch()
		assert_float(pitch).is_greater(last)
		last = pitch
		mix.step(0.1)
	assert_float(mix.ember_pitch()).is_equal(last)
	assert_float(last).is_less_equal(4.1)
	mix.step(NightMix.CHAIN_GAP + 0.01)
	assert_int(mix.chain).is_equal(0)
	assert_float(mix.ember_pitch()).is_equal(1.0)


func test_the_mix_follows_the_horde_and_the_flare() -> void:
	var mix: NightMix = NightMix.new()
	assert_float(mix.volume_db(NightMix.Layer.HORDE)).is_equal(NightMix.SILENT)
	for frame: int in 600:
		mix.follow(1.0 / 60.0, 300, 1.0, false)
	var calm_fire: float = mix.volume_db(NightMix.Layer.FIRE)
	assert_float(mix.volume_db(NightMix.Layer.HORDE)).is_greater(-1.0)
	assert_float(mix.horde_pitch()).is_greater(1.3)
	for frame: int in 120:
		mix.follow(1.0 / 60.0, 300, 1.0, true)
	assert_float(mix.volume_db(NightMix.Layer.FIRE)).is_greater(calm_fire + 2.0)
	for frame: int in 900:
		mix.rest(1.0 / 60.0)
	assert_float(mix.volume_db(NightMix.Layer.HORDE)).is_less(-30.0)
	assert_float(NightMix.horde_level(0)).is_equal(0.0)
	assert_float(NightMix.horde_level(30)).is_between(0.2, 0.5)
	assert_float(NightMix.horde_level(100000)).is_equal(1.0)
	for layer: int in NightMix.LAYERS:
		assert_float(mix.volume_db(layer)).is_less_equal(0.0)
