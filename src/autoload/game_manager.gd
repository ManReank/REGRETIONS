
extends Node

signal day_started(day: int)
signal day_ended(day: int)
signal game_finished

const TOTAL_DAYS: int = 7

var current_day: int = 1
var is_game_finished: bool = false
var ending_result: String = ""
var player_controls_enabled: bool = true


func start_new_game() -> void:
	current_day = 1
	is_game_finished = false
	ending_result = ""
	player_controls_enabled = true

	# Reset interpretasi dan kandidat interaksi dari sesi sebelumnya.
	InterpretationManager.reset_interpretations()
	InteractionManager.reset()

	print("[GameManager] Starting new game. Day: ", current_day)

	day_started.emit(current_day)


func end_day() -> void:
	if is_game_finished:
		return

	day_ended.emit(current_day)

	if current_day >= TOTAL_DAYS:
		is_game_finished = true
		game_finished.emit()
		return

	current_day += 1
	day_started.emit(current_day)


func resolve_ending() -> String:
	var scores: Dictionary = InterpretationManager.get_scores()

	var denial_score: int = int(scores.get("denial", 0))
	var self_blame_score: int = int(scores.get("self_blame", 0))
	var acceptance_score: int = int(scores.get("acceptance", 0))

	var highest_score: int = maxi(
		denial_score,
		maxi(self_blame_score, acceptance_score)
	)

	# Prioritas jika skor seri tetap mengikuti aturan sebelumnya:
	# denial > self_blame > acceptance.
	if denial_score == highest_score:
		ending_result = "denial"
	elif self_blame_score == highest_score:
		ending_result = "self_blame"
	else:
		ending_result = "acceptance"

	print(
		"[GameManager] Ending resolved: ",
		ending_result,
		" | Scores: ",
		scores
	)

	return ending_result
