
extends SceneTree

func _initialize() -> void:
	call_deferred("_test_audio")


func _test_audio() -> void:
	var player := AudioStreamPlayer.new()
	root.add_child(player)

	player.stream = load(
		"res://assets/audio/bgm/true ending.wav"
	) as AudioStream

	if player.stream == null:
		print("[TEST] Failed to load WAV.")
		quit()
		return

	player.volume_db = 0.0
	player.play()

	print("[TEST] Playing: ", player.playing)
	print("[TEST] Stream: ", player.stream)

	await create_timer(3.0).timeout

	print("[TEST] After 3 seconds: ", player.playing)
	print("[TEST] Position: ", player.get_playback_position())

	quit()

