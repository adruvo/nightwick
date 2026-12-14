extends GdUnitTestSuite
## The data tables: SkillTree, EnemyTypes, TowerTypes, NightParams, GameConfig.


func test_skill_tree_is_a_connected_tree_with_sane_costs() -> void:
	assert_int(SkillTree.count()).is_greater_equal(50)
	var seen: Dictionary[String, bool] = {}
	for id: String in SkillTree.ids():
		assert_bool(seen.has(id)).override_failure_message("twice: " + id).is_false()
		seen[id] = true
		if id == SkillTree.ROOT:
			assert_int(SkillTree.cost(id)).is_equal(0)
			continue
		assert_int(SkillTree.cost(id)).is_greater(0)
		assert_int(SkillTree.requires(id).size()).is_greater(0)
		for needed: String in SkillTree.requires(id):
			# A node only needs nodes listed before it, so the graph has no loop.
			var note: String = id + " needs " + needed
			assert_bool(seen.has(needed)).override_failure_message(note).is_true()
			if not SkillTree.full_only(id):
				assert_bool(SkillTree.full_only(needed)).is_false()
		assert_str(SkillTree.icon(id)).is_not_empty()
	assert_bool(SkillTree.has("nope")).is_false()


func test_the_far_nodes_are_part_of_the_tree() -> void:
	assert_int(SkillFarNodes.NODES.size()).is_greater(0)
	for node: Dictionary in SkillFarNodes.NODES:
		var id: String = node["id"]
		assert_bool(SkillTree.has(id)).override_failure_message(id).is_true()


func test_skill_tree_nodes_do_not_overlap() -> void:
	var ids: PackedStringArray = SkillTree.ids()
	for a: int in ids.size():
		for b: int in range(a + 1, ids.size()):
			var gap: float = SkillTree.position(ids[a]).distance_to(SkillTree.position(ids[b]))
			assert_float(gap).override_failure_message(ids[a] + " on " + ids[b]).is_greater(0.8)


func test_every_effect_is_known_to_night_params() -> void:
	for id: String in SkillTree.ids():
		var effects: Dictionary = SkillTree.effects(id)
		for key: String in effects:
			var params: NightParams = NightParams.new()
			var value: float = effects[key]
			var note: String = id + ": " + key
			assert_bool(params.apply(key, value)).override_failure_message(note).is_true()
	assert_bool(NightParams.new().apply("no_such_effect", 1.0)).is_false()


func test_night_params_effects() -> void:
	var params: NightParams = NightParams.new()
	params.apply("radius_add", 30.0)
	params.apply("flame_add", 6.0)
	params.apply("flame_regen_add", 0.1)
	params.apply("oil_add", 50.0)
	params.apply("flare_drain_mult", 0.5)
	params.apply("flare_power_add", 0.1)
	params.apply("pulse_unlock", 1.0)
	params.apply("pulse_cooldown_mult", 0.5)
	params.apply("pulse_damage_add", 3.0)
	params.apply("pulse_push_add", 20.0)
	params.apply("slots_add", 2.0)
	params.apply("unlock_tower", float(TowerTypes.BEAM))
	params.apply("damage_mult", 2.0)
	params.apply("rate_mult", 2.0)
	params.apply("range_mult", 2.0)
	params.apply("collect_mult", 2.0)
	params.apply("draft_mult", 2.0)
	params.apply("auto_collect", 1.0)
	params.apply("ember_mult", 2.0)
	params.apply("horde_mult", 2.0)
	assert_float(params.light_radius).is_equal(NightParams.BASE_RADIUS + 30.0)
	assert_float(params.flame_max).is_equal(16.0)
	assert_float(params.flame_regen).is_equal_approx(0.1, 0.0001)
	assert_float(params.oil_max).is_equal(150.0)
	assert_float(params.flare_drain).is_equal(15.0)
	assert_float(params.flare_power).is_equal_approx(0.4, 0.0001)
	assert_bool(params.pulse_unlocked).is_true()
	assert_float(params.pulse_cooldown).is_equal(5.5)
	assert_float(params.pulse_damage).is_equal(5.0)
	assert_float(params.pulse_push).is_equal(150.0)
	assert_int(params.tower_slots).is_equal(3)
	assert_bool(params.tower_unlocked[TowerTypes.BEAM]).is_true()
	assert_bool(params.tower_unlocked[TowerTypes.MORTAR]).is_false()
	assert_float(params.damage_mult * params.rate_mult * params.range_mult).is_equal(8.0)
	assert_float(params.collect_radius).is_equal(110.0)
	assert_float(params.ember_draft).is_equal(44.0)
	assert_bool(params.auto_collect).is_true()
	assert_float(params.ember_mult).is_equal(2.0)
	assert_float(params.horde_mult).is_equal(2.0)


func test_bigger_flame_draws_a_bigger_horde() -> void:
	var small: NightParams = NightParams.new()
	var big: NightParams = NightParams.new()
	big.apply("radius_add", 120.0)
	assert_float(small.light_lure()).is_equal(1.0)
	assert_float(big.light_lure()).is_greater(1.3)
	assert_float(big.density()).is_greater(small.density())
	big.depth = 4
	assert_float(big.hp_scale()).is_greater(small.hp_scale())
	assert_float(big.ember_scale()).is_greater(small.ember_scale())


func test_enemy_and_tower_tables_have_one_row_per_type() -> void:
	assert_int(EnemyTypes.HP.size()).is_equal(EnemyTypes.COUNT)
	assert_int(EnemyTypes.SPEED.size()).is_equal(EnemyTypes.COUNT)
	assert_int(EnemyTypes.BITE.size()).is_equal(EnemyTypes.COUNT)
	assert_int(EnemyTypes.EMBERS.size()).is_equal(EnemyTypes.COUNT)
	assert_int(EnemyTypes.RADIUS.size()).is_equal(EnemyTypes.COUNT)
	assert_int(EnemyTypes.MIN_DEPTH.size()).is_equal(EnemyTypes.COUNT)
	assert_int(EnemyTypes.MIN_TIME.size()).is_equal(EnemyTypes.COUNT)
	assert_int(EnemyTypes.WEIGHT.size()).is_equal(EnemyTypes.COUNT)
	assert_int(EnemyTypes.NAME_KEYS.size()).is_equal(EnemyTypes.COUNT)
	assert_int(TowerTypes.DAMAGE.size()).is_equal(TowerTypes.COUNT)
	assert_int(TowerTypes.INTERVAL.size()).is_equal(TowerTypes.COUNT)
	assert_int(TowerTypes.RANGE.size()).is_equal(TowerTypes.COUNT)
	assert_int(TowerTypes.NAME_KEYS.size()).is_equal(TowerTypes.COUNT)
	assert_int(TowerTypes.DESC_KEYS.size()).is_equal(TowerTypes.COUNT)
	for type: int in EnemyTypes.COUNT:
		assert_float(EnemyTypes.HP[type]).is_greater(0.0)
		# The bosses move on their own, see NightBoss.
		if EnemyTypes.IS_BOSS[type] == 0:
			assert_float(EnemyTypes.SPEED[type]).is_greater(0.0)
	assert_int(EnemyTypes.MIN_DEPTH[EnemyTypes.MITE]).is_equal(0)
	assert_float(EnemyTypes.MIN_TIME[EnemyTypes.MITE]).is_equal(0.0)


func test_every_data_text_key_is_translated() -> void:
	var keys: Array[String] = []
	for id: String in SkillTree.ids():
		keys.append(SkillTree.name_key(id))
		keys.append(SkillTree.desc_key(id))
		if not SkillTree.oath(id).is_empty():
			keys.append("OATH_" + SkillTree.oath(id).to_upper())
	keys.append_array(Array(Places.NAME_KEYS))
	keys.append_array(Array(Places.RULE_KEYS))
	keys.append_array(Array(Places.DAWN_KEYS))
	keys.append_array(Array(EndScreen.TITLE_KEYS))
	for key: String in EnemyTypes.NAME_KEYS:
		keys.append(key)
	for key: String in TowerTypes.NAME_KEYS:
		keys.append(key)
	for key: String in TowerTypes.DESC_KEYS:
		keys.append(key)
	for locale: String in ["en", "sk"]:
		var translation: Translation = TranslationServer.get_translation_object(locale)
		for key: String in keys:
			var text: String = translation.get_message(key)
			assert_str(text).override_failure_message(locale + " misses " + key).is_not_empty()


func test_game_config_names() -> void:
	assert_str(GameConfig.GAME_ID).is_equal("nightwick")
	assert_str(GameConfig.ACHIEVEMENT_FIRST_DAWN).is_not_empty()
	assert_str(GameConfig.ACHIEVEMENT_FIRST_NIGHT).is_not_empty()
	assert_str(GameConfig.STAT_KILLS).is_not_equal(GameConfig.STAT_NIGHTS)


func test_nothing_is_written_to_the_shared_steam_test_app() -> void:
	var test_app: int = GameConfig.STEAM_TEST_APP_ID
	assert_bool(GameConfig.may_write_to_platform("steam", test_app)).is_false()
	assert_bool(GameConfig.may_write_to_platform("steam", 1234560)).is_true()
	assert_bool(GameConfig.may_write_to_platform("null", test_app)).is_true()
	var ours: bool = GameConfig.STEAM_APP_ID != test_app
	assert_bool(GameConfig.may_write_to_platform("steam")).is_equal(ours)


func test_the_tree_has_three_oaths_and_enough_nodes_that_change_behaviour() -> void:
	# Effects that only make a number bigger. Everything else changes how a night is played.
	var plain: PackedStringArray = [
		"radius_add",
		"flame_add",
		"flame_regen_add",
		"oil_add",
		"oil_regen_mult",
		"flare_drain_mult",
		"flare_power_add",
		"pulse_cooldown_mult",
		"pulse_damage_add",
		"pulse_push_add",
		"slots_add",
		"damage_mult",
		"rate_mult",
		"range_mult",
		"collect_mult",
		"draft_mult",
		"ember_mult",
		"horde_mult",
	]
	var new_rules: int = 0
	for oath: String in SkillTree.OATHS:
		assert_bool(SkillTree.has("oath_" + oath)).is_true()
	for id: String in SkillTree.ids():
		var changes: bool = false
		var effects: Dictionary = SkillTree.effects(id)
		for key: String in effects:
			changes = changes or not plain.has(key)
		new_rules += 1 if changes else 0
	assert_int(new_rules).is_greater_equal(12)
