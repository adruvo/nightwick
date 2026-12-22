extends GdUnitTestSuite
## The painted map: the keeper on the road, and a painted sign for everything that asks for one.


func test_the_keeper_walks_to_the_chosen_place_but_never_into_the_fog() -> void:
	var progress: Progress = Progress.new()
	progress.place_dawn[Places.STONES] = 1
	progress.place_dawn[Places.FEN] = 1
	progress.place = Places.STONES
	var screen: JourneyScreen = auto_free(JourneyScreen.new())
	screen.progress = progress
	add_child(screen)
	await get_tree().process_frame
	var map: JourneyMap = screen.map()
	screen.choose(Places.STONES)
	for tick: int in 200:
		map.step(0.1)
	var start: Vector2 = map.keeper_at()
	screen.choose(Places.BRIDGE)
	assert_bool(map.is_walking()).is_true()
	map.step(0.1)
	assert_float(map.keeper_at().distance_to(start)).is_between(1.0, 80.0)
	for tick: int in 200:
		map.step(0.1)
	assert_bool(map.is_walking()).is_false()
	assert_float(map.keeper_at().x).is_greater(start.x + 100.0)
	var there: Vector2 = map.keeper_at()
	screen.choose(Places.HILL)
	assert_bool(map.is_walking()).is_false()
	assert_vector(map.keeper_at()).is_equal(there)


func test_every_sign_the_game_asks_for_is_painted() -> void:
	for id: String in SkillTree.ids():
		assert_bool(PictureSheet.has(SkillTree.icon(id))).override_failure_message(id).is_true()
	for id: String in NightModifiers.IDS:
		(
			assert_bool(PictureSheet.has(NightModifiers.icon(id)))
			. override_failure_message(id)
			. is_true()
		)


## A screen faster than the rules shows a tick more than once: it is sent to the shader once.
func test_the_same_tick_of_a_night_is_sent_only_once() -> void:
	var sim: NightSim = NightSim.new(NightParams.new())
	var swarm: SwarmTexture = SwarmTexture.new()
	assert_bool(swarm.is_sent(sim, 3)).is_false()
	assert_bool(swarm.is_sent(sim, 3)).is_true()
	assert_bool(swarm.is_sent(sim, 4)).is_false()
	sim.step(NightInput.new())
	assert_bool(swarm.is_sent(sim, 4)).is_false()
	assert_bool(swarm.is_sent(NightSim.new(NightParams.new()), 4)).is_false()
