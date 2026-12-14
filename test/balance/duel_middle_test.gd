extends "res://test/balance/duel_suite.gd"
## The duel of the three ways to handle the posts, for the mill and the ice.


## A build machine with two cores needs minutes for this, hence the timeout.
func test_posts_that_follow_the_horde_beat_a_static_ring(_timeout: int = 1800000) -> void:
	duel(Places.MILL, Places.LIGHTHOUSE)
