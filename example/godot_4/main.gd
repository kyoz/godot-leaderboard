extends Node

# Change this to your leaderboard id (Play Console / App Store Connect)
const LEADERBOARD_ID: String = "your_leaderboard_id"


func _ready() -> void:
	Leaderboard.init()
	
	Leaderboard.on_authenticated.connect(_on_authenticated)
	Leaderboard.on_high_score_fetched.connect(_on_high_score_fetched)
	Leaderboard.on_leaderboard_event.connect(_on_leaderboard_event)
	Leaderboard.on_leaderboard_error.connect(_on_leaderboard_error)
	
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


func _on_button_pressed() -> void:
	if Leaderboard.is_authenticated:
		Leaderboard.show(LEADERBOARD_ID)
	else:
		Leaderboard.signIn()
