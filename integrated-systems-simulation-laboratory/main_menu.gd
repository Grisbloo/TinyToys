
extends Control

@export_group("Scenes")
@export var cwis_scene: PackedScene
@export var laboratory_scene: PackedScene


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	%CwisButton.pressed.connect(_on_cwis_pressed)
	%LabButton.pressed.connect(_on_lab_pressed)
	%ExitButton.pressed.connect(_on_exit_pressed)


func _on_cwis_pressed() -> void:
	open_scene(cwis_scene)


func _on_lab_pressed() -> void:
	open_scene(laboratory_scene)


func open_scene(scene: PackedScene) -> void:
	if scene == null:
		push_error("MainMenu: Scene not assigned.")
		return

	var result: Error = (
		get_tree().change_scene_to_packed(scene)
	)

	if result != OK:
		push_error("MainMenu: Unable to load scene.")


func _on_exit_pressed() -> void:
	get_tree().quit()
