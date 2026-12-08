
extends Node
class_name LabGuidedDemo

@export_group("References")
@export var start_button: Button
@export var stop_button: Button
@export var explanation_label: Label

@export var noise_control: SpinBox
@export var smoothing_control: SpinBox

@export_group("Timing")
@export var phase_duration: float = 10.0

var running: bool = false
var elapsed: float = 0.0
var current_phase: int = -1

var original_noise: float = 0.0
var original_smoothing: float = 0.5

const PHASES = [
	{
		"noise": 0.0,
		"smoothing": 1.0,
		"text": "Phase 1: Perfect observations. Without noise, measurements match the reference path."
	},
	{
		"noise": 1.0,
		"smoothing": 1.0,
		"text": "Phase 2: Measurement uncertainty. Notice how the observations scatter around the reference."
	},
	{
		"noise": 1.0,
		"smoothing": 0.5,
		"text": "Phase 3: Smoothing. Recent measurements are blended with previous values."
	},
	{
		"noise": 1.0,
		"smoothing": 0.1,
		"text": "Phase 4: Heavy smoothing. The path becomes smoother, but can lag behind the moving reference."
	},
	{
		"noise": 0.0,
		"smoothing": 1.0,
		"text": "Phase 5: Recovery. Measurement uncertainty is removed. Compare the error history."
	}
]


func _ready() -> void:

	start_button.pressed.connect(start_demo)
	stop_button.pressed.connect(stop_demo)

	stop_button.disabled = true

	explanation_label.text = (
		"Run the guided demonstration to explore "
		+ "measurement noise and smoothing."
	)


func start_demo() -> void:

	if running:
		return

	original_noise = noise_control.value
	original_smoothing = smoothing_control.value

	elapsed = 0.0
	current_phase = -1
	running = true

	start_button.disabled = true
	stop_button.disabled = false

	noise_control.editable = false
	smoothing_control.editable = false

	change_phase(0)


func _process(delta: float) -> void:

	if not running:
		return

	elapsed += delta

	var phase: int = int(
		elapsed / maxf(phase_duration, 0.1)
	)

	if phase >= PHASES.size():
		stop_demo(true)
		return

	if phase != current_phase:
		change_phase(phase)


func change_phase(index: int) -> void:

	current_phase = index

	var data: Dictionary = PHASES[index]

	noise_control.value = float(data["noise"])
	smoothing_control.value = float(data["smoothing"])

	explanation_label.text = str(data["text"])


func stop_demo(completed: bool = false) -> void:

	if not running:
		return

	running = false

	noise_control.value = original_noise
	smoothing_control.value = original_smoothing

	noise_control.editable = true
	smoothing_control.editable = true

	start_button.disabled = false
	stop_button.disabled = true

	explanation_label.text = (
		"Demonstration complete. Review the error graph."
		if completed
		else "Demonstration stopped. Settings restored."
	)
