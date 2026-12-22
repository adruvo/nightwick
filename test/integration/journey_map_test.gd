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


func test_the_card_tells_who_comes_and_hides_who_was_never_met() -> void:
	assert_array(NightGuests.newcomers(Places.FEN)).is_equal([EnemyTypes.SHADE])
	assert_array(NightGuests.newcomers(Places.HILL)).is_empty()
	var told: PackedInt32Array = PackedInt32Array()
	for place: int in Places.COUNT:
		told.append_array(NightGuests.newcomers(place))
	for kind: int in EnemyTypes.COMMON:
		assert_int(told.count(kind)).override_failure_message(str(kind)).is_equal(1)
	var progress: Progress = Progress.new()
	progress.meet_types(1 << EnemyTypes.SHADE)
	progress.place_dawn[Places.STONES] = 1
	progress.place = Places.FEN
	var screen: JourneyScreen = auto_free(JourneyScreen.new())
	screen.progress = progress
	add_child(screen)
	await get_tree().process_frame
	screen.choose(Places.FEN)
	await get_tree().process_frame
	await get_tree().process_frame
	var words: PackedStringArray = PackedStringArray()
	for label: Node in screen.guests().find_children("*", "Label", true, false):
		words.append((label as Label).text)
	assert_array(words).contains(["ENEMY_SHADE", "NOTE_SHADE", "GUESTS_UNKNOWN"])
	assert_array(words).not_contains(["ENEMY_MOTH"])
	assert_int(screen.guests().shown()).is_greater_equal(1)


func test_the_tree_card_shows_the_node_and_the_next_night() -> void:
	var progress: Progress = Progress.new()
	progress.place = Places.FEN
	progress.depth = Places.NIGHTS_TO_DAWN[Places.FEN]
	var kinds: PackedInt32Array = NodePicture.tonight(progress)
	assert_int(kinds[0]).is_equal(EnemyTypes.MOTH)
	assert_array(kinds).contains([EnemyTypes.SHADE, EnemyTypes.MITE])
	assert_array(kinds).not_contains([EnemyTypes.HOWLER])
	var picture: NodePicture = auto_free(NodePicture.new())
	add_child(picture)
	picture.show_node(progress, "bell")
	for high: float in [40.0, 110.0, 400.0]:
		picture.size = Vector2(440.0, high)
		assert_bool(picture.faces() > 0).is_equal(high > 100.0)
		assert_bool(picture.picture_side() > 0.0).is_equal(high > 200.0)
		assert_float(picture.picture_side()).is_less(high)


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
