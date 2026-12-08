
extends Node
class_name ApplicationControls

@export_group("Application Controls")
@export var open_results_button: Button
@export var exit_button: Button
@export var exit_confirmation: ConfirmationDialog

@export_group("Benchmark Information")
@export var benchmark_dropdown: OptionButton
@export var description_label: Label

const DESCRIPTIONS: Dictionary = {
	0: "Compares current-position estimation accuracy using live synthetic observations. Reports mean error, RMSE and maximum error.",

	1: "Compares persistence and historical-average forecasts using a reproducible scalar time-series dataset.",

	2: "Evaluates multiple smoothing coefficients across identical seeded synthetic datasets.",

	3: "Evaluates sensor quality and measurement availability across changing noise and dropout conditions.",

	4: "Compares two sensor-health classification monitors using identical synthetic sensor-quality data.",

	5: "Demonstrates live sensor behavior through clear, mild interference, heavy interference and recovery phases."
}


func _ready() -> void:

	open_results_button.pressed.connect(
		_on_open_results_pressed
	)

	exit_button.pressed.connect(
		_on_exit_pressed
	)

	exit_confirmation.confirmed.connect(
		_on_exit_confirmed
	)

	benchmark_dropdown.item_selected.connect(
		_on_benchmark_selected
	)

	update_description()


# ==========================================
# EXPERIMENT DESCRIPTIONS
# ==========================================

func _on_benchmark_selected(_index: int) -> void:
	update_description()


func update_description() -> void:

	var selected_id: int = (
		benchmark_dropdown.get_selected_id()
	)

	description_label.text = str(
		DESCRIPTIONS.get(
			selected_id,
			"No description available."
		)
	)


# ==========================================
# RESULTS DIRECTORY
# ==========================================

func _on_open_results_pressed() -> void:

	var results_path: String = (
		ProjectSettings.globalize_path("user://")
	)

	var result: Error = OS.shell_open(results_path)

	if result != OK:
		push_error(
			"Unable to open results directory: "
			+ results_path
		)


# ==========================================
# APPLICATION EXIT
# ==========================================

func _on_exit_pressed() -> void:
	exit_confirmation.popup_centered()


func _on_exit_confirmed() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().quit()
