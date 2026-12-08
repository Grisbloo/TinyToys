
extends CanvasLayer
class_name SimulatorUI

@export_group("References")
@export var simulation_manager: Node

@export_group("Navigation")
@export_file("*.tscn") var main_menu_path: String = (
	"res://main_menu.tscn"
)


func _ready() -> void:

	bind_section(%ScenarioHeader, %ScenarioContent)
	bind_section(%ObjectsHeader, %ObjectsContent)
	bind_section(%EnvironmentHeader, %EnvironmentContent)
	bind_section(%CameraHeader, %CameraContent)
	bind_section(%AudioHeader, %AudioContent)

	add_placeholder(%ScenarioContent)
	add_placeholder(%ObjectsContent)
	add_placeholder(%EnvironmentContent)
	add_placeholder(%CameraContent)
	add_placeholder(%AudioContent)

	%StartButton.pressed.connect(_on_start_pressed)
	%PauseButton.pressed.connect(_on_pause_pressed)
	%ResetButton.pressed.connect(_on_reset_pressed)

	%ReturnToMenuButton.pressed.connect(_on_menu_pressed)
	%ExitButton.pressed.connect(_on_exit_pressed)

	%ExitConfirmation.confirmed.connect(_on_exit_confirmed)


# ==========================================
# COLLAPSIBLE SECTIONS
# ==========================================

func bind_section(
	header: Button,
	content: VBoxContainer
) -> void:

	header.toggle_mode = true
	header.set_pressed_no_signal(false)

	var section_title: String = header.text

	content.visible = false
	header.text = "▶ " + section_title

	header.toggled.connect(
		func(expanded: bool):
			content.visible = expanded

			header.text = (
				"▼ " if expanded else "▶ "
			) + section_title
	)


func add_placeholder(content: VBoxContainer) -> void:

	if content.get_child_count() > 0:
		return

	var label := Label.new()

	label.text = "Under development"
	label.modulate = Color("#8FA6BB")

	content.add_child(label)


# ==========================================
# SIMULATION CONTROLS
# ==========================================

func _on_start_pressed() -> void:
	if is_instance_valid(simulation_manager):
		simulation_manager.call("start_simulation")


func _on_pause_pressed() -> void:
	if is_instance_valid(simulation_manager):
		simulation_manager.call("pause_simulation")


func _on_reset_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


# ==========================================
# LIVE STATUS
# ==========================================

func _process(_delta: float) -> void:

	if not is_instance_valid(simulation_manager):
		return

	var running: bool = bool(
		simulation_manager.get("running")
	)

	var elapsed: float = float(
		simulation_manager.get("elapsed")
	)

	var seconds: int = int(elapsed)
	var minutes: int = int(seconds / 60.0)

	%TimeLabel.text = "Elapsed: %02d:%02d" % [
		minutes,
		seconds % 60
	]

	%StatusLabel.text = (
		"Status: Running" if running
		else "Status: Standby / Paused"
	)

	%StartButton.disabled = running
	%PauseButton.disabled = not running

	if running:
		%StatusLabel.modulate = Color.LIGHT_GREEN
	else:
		%StatusLabel.modulate = Color.YELLOW


# ==========================================
# NAVIGATION
# ==========================================

func _on_menu_pressed() -> void:

	if not ResourceLoader.exists(main_menu_path):
		push_error("Main menu scene not found.")
		return

	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	get_tree().change_scene_to_file(main_menu_path)


func _on_exit_pressed() -> void:
	%ExitConfirmation.popup_centered()


func _on_exit_confirmed() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit()


# ==========================================
# KEYBOARD SHORTCUT
# ==========================================

func _unhandled_key_input(event: InputEvent) -> void:

	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_X:
				$Control.visible = not $Control.visible

				get_viewport().set_input_as_handled()
