class_name TreeGoal
extends RefCounted
## What the ember tree is worth saving for: the next node that changes how a night is played,
## not only a number. The player sees it all the time, with how far the purse is.

## Effects that only make a number bigger.
const PLAIN: PackedStringArray = [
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


static func changes_behaviour(id: String) -> bool:
	for key: String in SkillTree.effects(id):
		if not PLAIN.has(key):
			return true
	return false


## Embers for a node and everything that has to burn before it, 0 when it is lit.
static func way_cost(progress: Progress, id: String) -> int:
	var total: int = 0
	for step: String in way(progress, id):
		total += SkillTree.cost(step)
	return total


## The unlit nodes up to and with this one.
static func way(progress: Progress, id: String) -> PackedStringArray:
	var steps: PackedStringArray = PackedStringArray()
	var open: PackedStringArray = [id]
	while not open.is_empty():
		var here: String = open[-1]
		open.remove_at(open.size() - 1)
		if progress.has_node(here) or steps.has(here):
			continue
		steps.append(here)
		open.append_array(SkillTree.requires(here))
	return steps


## Nodes the player could light right now.
static func within_reach(progress: Progress, full_game: bool) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for id: String in SkillTree.ids():
		if progress.check_buy(id, full_game) == Progress.BuyCheck.OK:
			found.append(id)
	return found


## The next big goal: the cheapest way to a node that plays differently and that the purse does
## not reach yet. When only numbers are left it is the cheapest of those, "" when the tree burns.
static func next(progress: Progress, full_game: bool) -> String:
	var best: String = ""
	var best_cost: int = 0
	for big: bool in [true, false]:
		for id: String in SkillTree.ids():
			if big and not changes_behaviour(id):
				continue
			if not _may_burn(progress, id, full_game) or not progress.is_in_sight(id):
				continue
			var cost: int = way_cost(progress, id)
			if cost <= progress.embers:
				continue
			if best.is_empty() or cost < best_cost:
				best = id
				best_cost = cost
		if not best.is_empty():
			return best
	return best


## False for what another oath, the demo or a missing dawn holds back.
static func _may_burn(progress: Progress, id: String, full_game: bool) -> bool:
	for step: String in way(progress, id):
		var check: Progress.BuyCheck = progress.check_buy(step, full_game)
		if SkillTree.full_only(step) and not full_game:
			return false
		if progress.dawn_count() < SkillTree.dawns(step):
			return false
		if check == Progress.BuyCheck.OTHER_OATH:
			return false
		var oath: String = SkillTree.oath(step)
		if not oath.is_empty() and OathBook.is_barred(progress, oath):
			return false
	return not progress.has_node(id)
