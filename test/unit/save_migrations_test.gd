extends GdUnitTestSuite


func test_defaults_are_current_version() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_bool(SaveMigrations.can_migrate(data)).is_true()
	assert_bool(Progress.from_save(data).is_fresh()).is_true()


func test_version_of_handles_json_numbers_and_garbage() -> void:
	assert_int(SaveMigrations.version_of({"version": 2.0})).is_equal(2)
	assert_int(SaveMigrations.version_of({"version": 2})).is_equal(2)
	assert_int(SaveMigrations.version_of({"version": 2.5})).is_equal(0)
	assert_int(SaveMigrations.version_of({"version": "3"})).is_equal(0)
	assert_int(SaveMigrations.version_of({})).is_equal(0)


func test_current_version_is_kept_and_missing_keys_filled() -> void:
	var source: Dictionary = {"version": 1.0, "extra": "kept"}
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_str(str(data["extra"])).is_equal("kept")
	assert_bool(data.has("progress")).is_true()
	assert_bool(source.has("progress")).is_false()


func test_progress_survives_migration() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1, "progress": {"embers": 9}})
	assert_int(Progress.from_save(data).embers).is_equal(9)


func test_unknown_versions_are_rejected() -> void:
	assert_dict(SaveMigrations.migrate({"version": 99})).is_empty()
	assert_dict(SaveMigrations.migrate({"version": 0})).is_empty()
	assert_dict(SaveMigrations.migrate({"progress": {}})).is_empty()
	assert_bool(SaveMigrations.can_migrate({"version": 99})).is_false()


func test_wrong_value_types_do_not_crash() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1, "progress": "many"})
	assert_int(Progress.from_save(data).embers).is_equal(0)


func test_v1_becomes_the_first_place_and_pays_the_dawn_node_back() -> void:
	var old: Dictionary = {
		"version": 1.0,
		"progress":
		{
			"embers": 50.0,
			"total_embers": 20000.0,
			"nodes": ["wick", "pulse", "first_dawn"],
			"nights": 25.0,
			"depth": 8.0,
			"dawn_reached": true,
			"towers": [{"x": 80.0, "y": 0.0, "type": 0.0}],
		}
	}
	var data: Dictionary = SaveMigrations.migrate(old)
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	var progress: Progress = Progress.from_save(data)
	assert_int(progress.embers).is_equal(50 + SaveMigrations.V1_DAWN_COST)
	assert_int(progress.owned_count()).is_equal(2)
	assert_int(progress.place).is_equal(Places.STONES)
	assert_int(progress.depth).is_equal(8)
	assert_bool(progress.dawn_reached).is_true()
	assert_bool(progress.is_open(Places.FEN)).is_true()
	assert_int(progress.towers.size()).is_equal(1)
	# The source is not touched.
	var source: Dictionary = old["progress"]
	assert_bool(source.has("depth")).is_true()


func test_v1_before_the_dawn_keeps_its_nights() -> void:
	var old: Dictionary = {"version": 1, "progress": {"embers": 7, "depth": 3, "nights": 9}}
	var progress: Progress = Progress.from_save(SaveMigrations.migrate(old))
	assert_int(progress.embers).is_equal(7)
	assert_int(progress.depth).is_equal(3)
	assert_bool(progress.dawn_reached).is_false()
	assert_bool(progress.is_open(Places.FEN)).is_false()


func test_the_v2_fixture_loads() -> void:
	var text: String = FileAccess.get_file_as_string("res://test/fixtures/saves/v2.json")
	var parsed: Dictionary = JSON.parse_string(text)
	var progress: Progress = Progress.from_save(SaveMigrations.migrate(parsed))
	assert_int(progress.place).is_equal(Places.FEN)
	assert_int(progress.depth).is_equal(2)
	assert_int(progress.place_depth[Places.STONES]).is_equal(7)
	assert_int(progress.place_lost[Places.STONES]).is_equal(1)
	assert_str(progress.last_modifier).is_equal("tempest")
	assert_int(progress.towers.size()).is_equal(1)
	assert_int(progress.deep_nights).is_equal(0)
	assert_float(progress.place_deep[Places.STONES]).is_equal(0.0)


func test_the_v3_fixture_loads() -> void:
	var text: String = FileAccess.get_file_as_string("res://test/fixtures/saves/v3.json")
	var parsed: Dictionary = JSON.parse_string(text)
	var progress: Progress = Progress.from_save(SaveMigrations.migrate(parsed))
	assert_int(progress.place).is_equal(Places.MILL)
	assert_int(progress.dawn_count()).is_equal(3)
	assert_bool(progress.is_open(Places.ICE)).is_false()
	assert_int(progress.deep_nights).is_equal(2)
	assert_float(progress.place_deep[Places.STONES]).is_equal_approx(151.25, 0.001)
	assert_float(progress.towers[0].z).is_equal(float(TowerTypes.LENS))
