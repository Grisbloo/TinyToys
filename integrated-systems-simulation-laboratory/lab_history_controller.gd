
extends Node

@export_group("References")
@export var history_plot: LabHistoryPlot
@export var freeze_button: CheckButton
@export var clear_button: Button
@export var error_graph: LabLineGraph
@export var noise_control: SpinBox
@export var smoothing_control: SpinBox

@export_group("Synthetic Demonstration")
@export var sample_interval: float = 0.2
@export var measurement_noise: float = 0.5
@export var path_radius: float = 15.0
@export var smoothing: float = 0.5

var elapsed: float = 0.0
var sample_timer: float = 0.0

var smoothed_point: Vector2
var initialized: bool = false

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 42

	history_plot.add_series(
		"Reference",
		Color("#43C65B")
	)

	history_plot.add_series(
		"Observation",
		Color("#E59A45")
	)

	history_plot.add_series(
		"Smoothed",
		Color("#589EE0")
	)

	freeze_button.toggled.connect(
		history_plot.set_frozen
	)

	clear_button.pressed.connect(
		history_plot.clear_history
	)
	
	if is_instance_valid(error_graph):

		error_graph.graph_title = (
			"Synthetic Estimation Error"
		)

		error_graph.y_axis_label = "Error (world units)"
		error_graph.seconds_per_sample = sample_interval

		error_graph.add_series(
			"Raw",
			Color("#E59A45")
		)

		error_graph.add_series(
			"Smoothed",
			Color("#589EE0")
		)
	noise_control.set_value_no_signal(measurement_noise)
	smoothing_control.set_value_no_signal(smoothing)

	noise_control.value_changed.connect(
	_on_noise_changed
	)

	smoothing_control.value_changed.connect(
	_on_smoothing_changed
	)

func _process(delta: float) -> void:
	elapsed += delta
	sample_timer += delta

	if sample_interval <= 0.0:
		return

	while sample_timer >= sample_interval:
		sample_timer -= sample_interval

		record_sample(elapsed - sample_timer)


func record_sample(time: float) -> void:
	var reference := Vector2(
		sin(time * 0.3) * path_radius,
		cos(time * 0.3) * path_radius
	)

	var observation := reference + Vector2(
		rng.randfn(0.0, measurement_noise),
		rng.randfn(0.0, measurement_noise)
	)

	if not initialized:
		smoothed_point = observation
		initialized = true
	else:
		smoothed_point = smoothed_point.lerp(
			observation,
			clampf(smoothing, 0.0, 1.0)
		)

	history_plot.add_point("Reference", reference)
	history_plot.add_point("Observation", observation)
	history_plot.add_point("Smoothed", smoothed_point)
	
	if is_instance_valid(error_graph):

		var raw_error: float = (
			reference.distance_to(observation)
		)

		var smoothed_error: float = (
			reference.distance_to(smoothed_point)
		)

		error_graph.add_sample(
			"Raw",
			raw_error
		)

		error_graph.add_sample(
			"Smoothed",
			smoothed_error
		)

		error_graph.advance_sample_clock()
func _on_noise_changed(value: float) -> void:
	measurement_noise = value


func _on_smoothing_changed(value: float) -> void:
	smoothing = value
