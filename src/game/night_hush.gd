class_name NightHush
extends RefCounted
## The quiet around a climax: while a boss falls and when the night ends in its dawn, no advice,
## no news and no toasts. Toasts that come meanwhile are kept and told afterwards.

## Seconds of quiet after a boss falls, while its fall is seen.
const BOSS_FALLS: float = 4.0

## Seconds of quiet left. INF until it is released.
var left: float = 0.0
## Toasts that came while it was quiet, translated.
var kept: PackedStringArray = PackedStringArray()

## Where toasts go while it is not quiet: the bar of the HUD.
var _bar: Callable


func _init(bar: Callable) -> void:
	_bar = bar


func is_quiet() -> bool:
	return left > 0.0


## Quiet for at least so many seconds.
func begin(seconds: float) -> void:
	left = maxf(left, seconds)


func tick(delta: float) -> void:
	left = maxf(left - delta, 0.0)


## Ends the quiet and gives what was kept, emptied.
func release() -> PackedStringArray:
	left = 0.0
	var told: PackedStringArray = kept
	kept = PackedStringArray()
	return told


## Where toasts go during a night (Toast.lane): into the bar, or kept while it is quiet.
func tell(text: String) -> void:
	if is_quiet():
		kept.append(TranslationServer.translate(text))
	else:
		_bar.call(text)


## What was kept during the quiet, as one toast on a calm screen.
func tell_kept() -> void:
	var told: PackedStringArray = release()
	if not told.is_empty():
		Events.toast_requested.emit("\n".join(told))
