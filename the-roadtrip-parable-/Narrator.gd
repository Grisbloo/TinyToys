extends Node

var offroad_count: int = 0

@onready var voice_player: AudioStreamPlayer = $VoicePlayer

var offroad_lines: Array[AudioStream] = [
	#preload("res://audio/offroad_01.ogg"),
	#preload("res://audio/offroad_02.ogg"),
	#preload("res://audio/offroad_03.ogg"),
	#preload("res://audio/offroad_04.ogg"),
	#preload("res://audio/offroad_05.ogg"),
	null, # Deliberate silence
	#preload("res://audio/offroad_07.ogg"),
	#preload("res://audio/offroad_08.ogg")
]

func player_left_road() -> void:
	offroad_count += 1

	var index = offroad_count - 1

	if index >= offroad_lines.size():
		return

	if offroad_count == 3:
		add_barriers()

	var line = offroad_lines[index]

	if line != null:
		voice_player.stream = line
		voice_player.play()


func add_barriers() -> void:
	get_tree().call_group("road_barriers", "show")
