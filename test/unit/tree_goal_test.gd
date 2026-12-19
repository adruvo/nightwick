extends GdUnitTestSuite
## What the tree says about itself: the goal, the way to it, the numbers of a node, and a
## picture where no line runs through a light it does not belong to.

const NEAR: float = 0.45


func test_the_goal_is_a_node_that_plays_differently_and_is_not_paid_yet() -> void:
	var progress: Progress = Progress.new()
	var goal: String = TreeGoal.next(progress, true)
	assert_str(goal).is_not_empty()
	assert_bool(TreeGoal.changes_behaviour(goal)).is_true()
	assert_int(TreeGoal.way_cost(progress, goal)).is_greater(progress.embers)
	assert_bool(progress.is_in_sight(goal)).is_true()


func test_the_goal_is_empty_when_everything_burns_or_is_paid() -> void:
	var progress: Progress = Progress.new()
	progress.embers = 100000000
	assert_str(TreeGoal.next(progress, true)).is_empty()


func test_the_goal_never_points_at_what_the_demo_holds_back() -> void:
	var progress: Progress = Progress.new()
	for step: int in 40:
		var goal: String = TreeGoal.next(progress, false)
		if goal.is_empty():
			break
		for id: String in TreeGoal.way(progress, goal):
			assert_bool(SkillTree.full_only(id)).is_false()
		progress.embers = TreeGoal.way_cost(progress, goal)
		for id: String in SkillTree.ids():
			progress.buy(id, false)


func test_the_way_holds_every_unlit_node_up_to_the_goal() -> void:
	var progress: Progress = Progress.new()
	var way: PackedStringArray = TreeGoal.way(progress, "flame_2")
	assert_bool(way.has("flame_2")).is_true()
	for id: String in SkillTree.requires("flame_2"):
		assert_bool(way.has(id) or progress.has_node(id)).is_true()
	assert_int(TreeGoal.way_cost(progress, SkillTree.ROOT)).is_equal(0)


func test_within_reach_is_what_can_be_bought_now() -> void:
	var progress: Progress = Progress.new()
	assert_int(TreeGoal.within_reach(progress, true).size()).is_equal(0)
	progress.embers = 60
	var open: PackedStringArray = TreeGoal.within_reach(progress, true)
	assert_int(open.size()).is_greater(0)
	for id: String in open:
		assert_int(SkillTree.cost(id)).is_less_equal(60)


func test_a_number_is_told_before_and_after() -> void:
	var progress: Progress = Progress.new()
	for id: String in SkillTree.ids():
		for change: NodeChange in NodeChange.of(progress, id):
			assert_str(tr(change.name_key)).is_not_equal(change.name_key)
			assert_str(change.after).override_failure_message(id).is_not_equal(change.before)


func test_the_overview_lights_what_a_node_changes_and_keeps_the_rest() -> void:
	var progress: Progress = Progress.new()
	var damage: String = ""
	for id: String in SkillTree.ids():
		if SkillTree.effects(id).has("damage_mult") and not progress.has_node(id):
			damage = id
			break
	assert_str(damage).is_not_empty()
	var numbers: Array[NodeChange] = NodeChange.overview(progress, damage)
	assert_int(numbers.size()).is_equal(NodeChange.OVERVIEW.size())
	for index: int in numbers.size():
		var number: NodeChange = numbers[index]
		assert_str(tr(number.name_key)).is_not_equal(number.name_key)
		var effect: String = NodeChange.OVERVIEW[index][0]
		var touched: bool = SkillTree.effects(damage).has(effect)
		assert_bool(number.touched).is_equal(touched)
		if touched:
			assert_str(number.after).is_not_equal(number.before)
		else:
			assert_str(number.after).is_equal(number.before)
	progress.owned[damage] = true
	for number: NodeChange in NodeChange.overview(progress, damage):
		assert_str(number.after).is_equal(number.before)


func test_no_line_of_the_tree_crosses_another_or_runs_through_a_foreign_light() -> void:
	var lines: Array[PackedStringArray] = []
	for id: String in SkillTree.ids():
		for from: String in SkillTree.requires(id):
			lines.append(PackedStringArray([from, id]))
	for index: int in lines.size():
		var one: PackedStringArray = lines[index]
		var a: Vector2 = SkillTree.position(one[0])
		var b: Vector2 = SkillTree.position(one[1])
		for id: String in SkillTree.ids():
			if one.has(id):
				continue
			var at: Vector2 = SkillTree.position(id)
			var off: float = at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b))
			assert_float(off).override_failure_message("%s at %s" % [one, id]).is_greater(NEAR)
		for other: PackedStringArray in lines.slice(index + 1):
			if one.has(other[0]) or one.has(other[1]):
				continue
			var c: Vector2 = SkillTree.position(other[0])
			var d: Vector2 = SkillTree.position(other[1])
			var cut: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
			assert_bool(cut == null).override_failure_message("%s %s" % [one, other]).is_true()
