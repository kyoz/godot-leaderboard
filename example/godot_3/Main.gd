extends Node

# Change this to your leaderboard id (Play Console / App Store Connect)
const LEADERBOARD_ID: String = "your_leaderboard_id"


func _ready() -> void:
	Leaderboard.init()
	
	var _o1: int = Leaderboard.connect("on_authenticated", self, "_on_authenticated")
	var _o2: int = Leaderboard.connect("on_high_score_fetched", self, "_on_high_score_fetched")
	var _o3: int = Leaderboard.connect("on_leaderboard_event", self, "_on_leaderboard_event")
	var _o4: int = Leaderboard.connect("on_leaderboard_error", self, "_on_leaderboard_error")
	
	Leaderboard.signIn()


func _on_authenticated(is_authenticated: bool) -> void:
	print("Authenticated: ", is_authenticated)
	
	if is_authenticated:
		Leaderboard.fetchHighScore(LEADERBOARD_ID)


func _on_high_score_fetched(highscore: int) -> void:
	print("High score: ", highscore)


func _on_leaderboard_event(event_code: String) -> void:
	print("Leaderboard event: ", event_code)


func _on_leaderboard_error(error_code: String) -> void:
	print("Leaderboard failed with error: ", error_code)


func _on_Button_pressed() -> void:
	if Leaderboard.is_authenticated:
		Leaderboard.show(LEADERBOARD_ID)
	else:
		Leaderboard.signIn()
