extends Button

@export_file("*.tscn") var main_menu_path: String = "res://main_menu.tscn"


func _ready() -> void:
	pressed.connect(_on_pressed)


func _on_pressed() -> void:
	if not ResourceLoader.exists(main_menu_path):
		push_error("Main menu not found: " + main_menu_path)
		return

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var result: Error = get_tree().change_scene_to_file(
		main_menu_path
	)

	if result != OK:
		push_error("Unable to return to main menu.")
