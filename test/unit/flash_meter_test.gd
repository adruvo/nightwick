extends GdUnitTestSuite
## FlashMeter counts flashes, FlashGuard keeps its promise about how fast things change.


func _grid(value: float) -> PackedFloat32Array:
	var grid: PackedFloat32Array = PackedFloat32Array()
	grid.resize(4)
	grid.fill(0.05)
	grid[0] = value
	return grid


func test_a_steady_or_slow_picture_does_not_flash() -> void:
	var meter: FlashMeter = FlashMeter.new(60)
	for frame: int in 240:
		meter.add(_grid(0.3 + 0.25 * sin(float(frame) / 60.0 * TAU)))
	assert_float(meter.worst_share).is_equal(0.0)
	assert_float(meter.fastest_cell).is_between(1.0, 2.0)
	assert_int(meter.frames).is_equal(240)


func test_five_flashes_a_second_are_caught() -> void:
	var meter: FlashMeter = FlashMeter.new(60)
	for frame: int in 120:
		meter.add(_grid(0.6 if (frame / 6) % 2 == 0 else 0.1))
	assert_float(meter.worst_share).is_equal_approx(0.25, 0.001)
	assert_str(meter.report()).contains("25.0 %")


func test_small_swings_and_bright_ones_do_not_count() -> void:
	var small: FlashMeter = FlashMeter.new(60)
	var bright: FlashMeter = FlashMeter.new(60)
	for frame: int in 120:
		var up: bool = (frame / 3) % 2 == 0
		small.add(_grid(0.3 if up else 0.22))
		bright.add(_grid(1.0 if up else 0.85))
	assert_float(small.worst_share).is_equal(0.0)
	assert_float(bright.worst_share).is_equal(0.0)


func test_grid_of_a_picture_is_relative_luminance() -> void:
	var picture: Image = Image.create_empty(8, 4, false, Image.FORMAT_RGB8)
	picture.fill_rect(Rect2i(0, 0, 4, 4), Color.WHITE)
	var grid: PackedFloat32Array = FlashMeter.grid_of(picture, 2, 1)
	assert_float(grid[0]).is_equal_approx(1.0, 0.001)
	assert_float(grid[1]).is_equal(0.0)


func test_the_guard_turns_on_with_the_setting_and_costs_nothing_without() -> void:
	var was: bool = Juice.no_flash
	var guard: FlashGuard = auto_free(FlashGuard.new())
	Juice.no_flash = false
	add_child(guard)
	assert_bool(guard.is_active()).is_false()
	assert_int(guard.get_child_count()).is_equal(0)
	guard.set_active(true)
	assert_bool(guard.is_active()).is_true()
	await get_tree().process_frame
	guard.set_active(false)
	assert_bool(guard.is_active()).is_false()
	remove_child(guard)
	Juice.no_flash = was


func test_only_a_few_screens_a_second_may_change_fast() -> void:
	FlashGuard.allowance(10.0)
	assert_float(FlashGuard.allowance(0.1)).is_equal_approx(FlashGuard.RATE * 0.1, 0.0001)
	var fast: float = 0.0
	for tick: int in 60:
		# Someone hammers the menu key.
		FlashGuard.screen_changes()
		fast += 1.0 if FlashGuard.allowance(1.0 / 60.0) > FlashGuard.RATE / 30.0 else 0.0
	assert_float(fast).is_greater(0.0)
	# Two screens at once and one more every SCREEN_WAIT: never a fourth flash in a second.
	assert_float(FlashGuard.SCREENS + 1.0 / FlashGuard.SCREEN_WAIT).is_less(6.0)
	FlashGuard.allowance(10.0)
