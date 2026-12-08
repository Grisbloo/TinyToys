
extends Node
class_name LabAdvancedSettings

@export_group("References")
@export var benchmark_controller: BenchmarkController
@export var benchmark_dropdown: OptionButton
@export var advanced_content: VBoxContainer

var generated_controls: Array[Control] = []
var selected_experiment: Node
var settings_locked: bool = false

# Properties allowed to appear in the advanced settings GUI.
const ALLOWED_SETTINGS = [
	"test_duration",
	"sample_interval",
	"warmup_duration",
	"warmup",
	"prediction_horizon",
	"measurement_noise",
	"random_seed",
	"history_size",
	"seed_count",
	"first_seed",
	"phase_duration",
	"status_interval",
	"clear_noise",
	"mild_noise",
	"heavy_noise",
	"degraded_noise",
	"unreliable_noise",
	"degraded_dropout",
	"unreliable_dropout",
	"alpha",
	"beta",
	"old_degrade",
	"old_recover",
	"old_confirm",
	"new_degrade",
	"new_recover",
	"new_dropout_degrade",
	"new_dropout_recover",
	"new_confirm_degrade",
	"new_confirm_recover"
]


func _ready() -> void:
	benchmark_dropdown.item_selected.connect(
		_on_benchmark_selected
	)

	call_deferred("rebuild_settings")


func _process(_delta: float) -> void:
	var locked: bool = is_instance_valid(
		benchmark_controller.active_experiment
	)

	if locked == settings_locked:
		return

	settings_locked = locked

	for control in generated_controls:
		if control is SpinBox:
			control.editable = not settings_locked


func _on_benchmark_selected(_index: int) -> void:
	rebuild_settings()


# ==========================================
# GENERATE SETTINGS
# ==========================================

func rebuild_settings() -> void:
	generated_controls.clear()

	for child in advanced_content.get_children():
		advanced_content.remove_child(child)
		child.queue_free()

	selected_experiment = (
		benchmark_controller.get_selected_experiment()
	)

	if not is_instance_valid(selected_experiment):
		add_information("No experiment selected.")
		return

	for property in selected_experiment.get_property_list():
		var property_name: String = str(property["name"])

		if property_name not in ALLOWED_SETTINGS:
			continue

		var value: Variant = selected_experiment.get(
			property_name
		)

		if value is float or value is int:
			create_numeric_setting(property_name, value)

	if generated_controls.is_empty():
		add_information("No configurable settings available.")


func add_information(message: String) -> void:
	var label := Label.new()

	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	advanced_content.add_child(label)


# ==========================================
# NUMERIC CONTROLS
# ==========================================

func create_numeric_setting(
	property_name: String,
	value: Variant
) -> void:

	var row := VBoxContainer.new()

	var label := Label.new()
	label.text = property_name.capitalize()

	var spinbox := SpinBox.new()

	spinbox.min_value = 0.0
	spinbox.max_value = 100000000.0
	spinbox.custom_minimum_size.y = 30
	spinbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var integer_value: bool = value is int

	if integer_value:
		spinbox.step = 1.0
	else:
		spinbox.step = 0.001

	configure_range(spinbox, property_name)

	spinbox.set_value_no_signal(float(value))
	spinbox.editable = not settings_locked

	var experiment := selected_experiment

	spinbox.value_changed.connect(
		func(new_value: float):
			if settings_locked:
				return

			if not is_instance_valid(experiment):
				return

			if integer_value:
				experiment.set(
					property_name,
					int(new_value)
				)
			else:
				experiment.set(
					property_name,
					new_value
				)
	)

	row.add_child(label)
	row.add_child(spinbox)

	advanced_content.add_child(row)
	generated_controls.append(spinbox)


# ==========================================
# PARAMETER LIMITS
# ==========================================

func configure_range(
	spinbox: SpinBox,
	property_name: String
) -> void:

	match property_name:
		"test_duration":
			spinbox.min_value = 1.0
			spinbox.max_value = 600.0
			spinbox.step = 1.0
			spinbox.suffix = "s"

		"phase_duration":
			spinbox.min_value = 1.0
			spinbox.max_value = 120.0
			spinbox.step = 1.0
			spinbox.suffix = "s"

		"sample_interval":
			spinbox.min_value = 0.05
			spinbox.max_value = 2.0
			spinbox.step = 0.05
			spinbox.suffix = "s"

		"prediction_horizon":
			spinbox.min_value = 0.05
			spinbox.max_value = 5.0
			spinbox.step = 0.05
			spinbox.suffix = "s"

		"warmup", "warmup_duration", "status_interval":
			spinbox.max_value = 120.0
			spinbox.step = 0.5
			spinbox.suffix = "s"

		"seed_count":
			spinbox.min_value = 1
			spinbox.max_value = 100

		"history_size":
			spinbox.min_value = 1
			spinbox.max_value = 100

		"alpha":
			spinbox.min_value = 0.01
			spinbox.max_value = 1.0
			spinbox.step = 0.01

		"beta":
			spinbox.max_value = 1.0
			spinbox.step = 0.01

		_:
			if property_name.contains("dropout"):
				spinbox.max_value = 1.0
				spinbox.step = 0.01

			elif property_name.contains("noise"):
				spinbox.max_value = 2.0
				spinbox.step = 0.01

			elif property_name.contains("confirm"):
				spinbox.min_value = 1
				spinbox.max_value = 20
				spinbox.step = 1
