class_name OathBook
extends RefCounted
## How oaths are sworn and changed. One may burn in the tree at a time, more of them after
## enough candles of the way back, see WayBack.


## True when this oath has to wait until another one is put out.
static func is_barred(progress: Progress, oath: String) -> bool:
	var sworn: PackedStringArray = progress.oaths()
	return not sworn.has(oath) and sworn.size() >= WayBack.oaths_allowed(progress)


## The oath that gives way when another one is sworn: one whose candle burns here already,
## else the first. "" while there is room for one more.
static func gives_way(progress: Progress) -> String:
	var sworn: PackedStringArray = progress.oaths()
	if sworn.size() < WayBack.oaths_allowed(progress):
		return ""
	for oath: String in sworn:
		if WayBack.has_candle(progress, progress.place, oath):
			return oath
	return sworn[0]


## Changes the oath in one go: the old branch goes out for a full refund, and the new one is
## lit as far as the embers carry. Returns the nodes that were lit.
static func swear(progress: Progress, oath: String, full_game: bool) -> int:
	if is_barred(progress, oath):
		progress.unlight("oath_" + gives_way(progress))
	var lit: int = 0
	for id: String in SkillTree.ids():
		if SkillTree.oath(id) == oath and progress.buy(id, full_game):
			lit += 1
	return lit
