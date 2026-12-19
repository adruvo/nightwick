class_name StorePage
extends RefCounted
## The store page of the full game, opened from the end of the demo and from the gate on the
## map. Only once the game has its own Steam app id: on Valve's test app 480 the page would be
## Spacewar, so the caller tells the player it comes later instead.

enum Answer { SOON, PLATFORM, BROWSER }

const STEAM_URL: String = "https://store.steampowered.com/app/%d"


static func is_ready(app_id: int = GameConfig.STEAM_APP_ID) -> bool:
	return app_id > 0 and app_id != GameConfig.STEAM_TEST_APP_ID


## The address for a browser: GameConfig.STORE_URL when it is set, the Steam page otherwise.
static func url(app_id: int = GameConfig.STEAM_APP_ID) -> String:
	if not GameConfig.STORE_URL.is_empty():
		return GameConfig.STORE_URL
	return STEAM_URL % app_id


## Opens the page in the platform (the Steam overlay) or in the browser. opener takes the
## address, OS.shell_open when it is not given.
static func open(
	backend: PlatformBackend, app_id: int = GameConfig.STEAM_APP_ID, opener: Callable = Callable()
) -> Answer:
	if not is_ready(app_id):
		return Answer.SOON
	if backend != null and backend.open_store_page(app_id):
		return Answer.PLATFORM
	if opener.is_valid():
		opener.call(url(app_id))
	else:
		OS.shell_open(url(app_id))
	return Answer.BROWSER
