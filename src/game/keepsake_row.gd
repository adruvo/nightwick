class_name KeepsakeRow
extends Control
## The things kept until the dawn, side by side: the sign of each and a spark for every time it
## was taken.

const SIDE: float = 46.0
const GAP: float = 14.0
const SPARK: float = 3.4

var progress: Progress


func _init(of: Progress) -> void:
	name = "Kept"
	progress = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh()


## The size and the picture follow what is kept now.
func refresh() -> void:
	var kinds: int = progress.keepsakes.size()
	custom_minimum_size = Vector2(maxf(kinds * (SIDE + GAP) - GAP, 0.0), SIDE + 14.0)
	visible = kinds > 0 and not progress.dawn_reached
	queue_redraw()


func _draw() -> void:
	var pen: Pen = Pen.new(self)
	var at: Vector2 = Vector2(SIDE, SIDE) * 0.5
	for id: String in progress.keepsakes:
		PictureSheet.draw(pen, Keepsakes.icon(id), at, SIDE, Color.WHITE)
		var times: int = Keepsakes.count(progress, id)
		for step: int in times:
			var aside: float = (float(step) - float(times - 1) * 0.5) * SPARK * 3.4
			pen.draw_circle(Vector2(at.x + aside, SIDE + 7.0), SPARK, Palette.ACCENT_BRIGHT)
		at.x += SIDE + GAP
	pen.flush()
