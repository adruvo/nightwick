class_name GameConfig
extends RefCounted
## The one place for ids a forked game must change. See docs/new-game.md.

## Used for file names and logs. Lower snake case.
const GAME_ID: String = "nightwick"

## Steam app id of the full game. 480 is Valve's public test app (Spacewar).
const STEAM_APP_ID: int = 480

## While STEAM_APP_ID is still Valve's test app, the game must not write its stats,
## achievements or scores: they would land on the player's real Spacewar record.
const STEAM_TEST_APP_ID: int = 480

## Steam DLC app ids by the id used in game code.
const DLC_APP_IDS: Dictionary[String, int] = {
	"supporter_pack": 0,
}

## Mobile: the single non-consumable product that unlocks the full game.
const FULL_UNLOCK_PRODUCT: String = "full_game_unlock"

## Store items sold through the IapBackend. Value is the Steam Inventory item definition id.
## Every item has fixed, known content. No paid random rewards.
const STORE_ITEMS: Dictionary[String, int] = {
	"cosmetic_pack_1": 100,
}

## Leaderboard names exactly as created in Steamworks.
const LEADERBOARD_DAILY: String = "daily_seed"
## Longest deep night in seconds, one board per place: deep_stones, deep_fen and so on.
const LEADERBOARD_DEEP: String = "deep_%s"

## Achievement and stat api names exactly as created in Steamworks.
const ACHIEVEMENT_FIRST_NIGHT: String = "ACH_FIRST_NIGHT"
const ACHIEVEMENT_FIRST_DAWN: String = "ACH_FIRST_DAWN"
const STAT_KILLS: String = "stat_kills"
const STAT_NIGHTS: String = "stat_nights"

## Store page the demo end screen opens. Empty until the real app id exists.
const STORE_URL: String = ""

const SUPPORTED_LOCALES: PackedStringArray = ["en", "sk"]


## False for a Steam backend that still runs on the shared test app.
static func may_write_to_platform(backend_name: String, app_id: int = STEAM_APP_ID) -> bool:
	return backend_name != "steam" or app_id != STEAM_TEST_APP_ID
