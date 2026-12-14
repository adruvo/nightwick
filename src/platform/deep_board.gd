class_name DeepBoard
extends RefCounted
## The list of the longest deep nights, one board per place. Every run is kept in a local
## backend, so the list works offline and without a store. The platform gets the score too,
## unless GameConfig forbids it.

const SHOWN: int = 5

var _backend: PlatformBackend
var _runs: NullBackend
var _found: Array[LeaderboardEntry] = []


## backend is the platform of the game, runs the local one that keeps every run. They may be
## the same object.
func _init(backend: PlatformBackend, runs: NullBackend) -> void:
	_backend = backend
	_runs = runs
	_runs.leaderboard_received.connect(_on_received)


static func board(place: int) -> String:
	return GameConfig.LEADERBOARD_DEEP % Places.IDS[place]


## Takes in a deep night. run names the journey and the night, see run_id.
func submit(place: int, seconds: float, run: String, night: int) -> void:
	var score: int = int(seconds)
	if score <= 0:
		return
	_runs.add_local_score(board(place), run, str(night), score)
	_runs.store_stats()
	if _backend == _runs or not GameConfig.may_write_to_platform(_backend.backend_name()):
		return
	_backend.submit_score(board(place), score)


## The longest runs in a place, best first.
func top(place: int, count: int = SHOWN) -> Array[LeaderboardEntry]:
	_found = []
	_runs.fetch_top(board(place), count)
	return _found


## Rank of a run in its place from 1, 0 when it is not on the board.
func rank(place: int, run: String) -> int:
	for entry: LeaderboardEntry in top(place, NullBackend.MAX_ROWS_PER_BOARD):
		if entry.player_id == run:
			return entry.rank
	return 0


static func run_id(journey: int, night: int) -> String:
	return "%d_%d" % [journey, night]


func _on_received(_board: String, entries: Array[LeaderboardEntry], _success: bool) -> void:
	_found = entries
