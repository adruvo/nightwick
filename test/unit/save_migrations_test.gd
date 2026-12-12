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
	assert_int(SaveMigrations.version_of(data)).is_equal(1)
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
