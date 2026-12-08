
extends Node
class_name BenchmarkController

@export_group("Experiments")
@export var tracking_benchmark: Node
@export var radar_noise_experiment: RadarNoiseExperiment
@export var forecast_benchmark: Node
@export var filter_batch_benchmark: LabFilterBatchBenchmark
@export var sensor_health_comparison: LabSensorHealthComparison
@export var adaptive_sensor_benchmark: LabAdaptiveSensorBenchmark


@export_group("GUI References")
@export var benchmark_dropdown: OptionButton
@export var run_button: Button
@export var stop_button: Button
@export var status_label: Label
@export var progress_bar: ProgressBar
@export var noise_value: SpinBox

const TRACKING_ID: int = 0
const FORECAST_ID: int = 1
const FILTER_BATCH_ID: int = 2
const ADAPTIVE_SENSOR_ID: int = 3
const SENSOR_HEALTH_ID: int = 4
const RADAR_NOISE_ID: int = 5

var active_experiment: Node = null
var experiments: Dictionary = {}
var last_status: String = "Ready"
var last_progress: float = 0.0


func _ready() -> void:

	experiments = {
		TRACKING_ID: tracking_benchmark,
		FORECAST_ID: forecast_benchmark,
		FILTER_BATCH_ID: filter_batch_benchmark,
		SENSOR_HEALTH_ID: sensor_health_comparison,
		ADAPTIVE_SENSOR_ID: adaptive_sensor_benchmark,
		
		RADAR_NOISE_ID: radar_noise_experiment
	}

	run_button.pressed.connect(_on_run_pressed)
	stop_button.pressed.connect(_on_stop_pressed)

	benchmark_dropdown.item_selected.connect(
		_on_benchmark_selected
	)

	if is_instance_valid(progress_bar):
		progress_bar.min_value = 0.0
		progress_bar.max_value = 100.0
		progress_bar.value = 0.0

	update_interface()


func _process(_delta: float) -> void:
	update_interface()


# ==========================================
# BENCHMARK SELECTION
# ==========================================

func get_selected_experiment() -> Node:

	var selected_id: int = (
		benchmark_dropdown.get_selected_id()
	)

	return experiments.get(selected_id)


func _on_benchmark_selected(_index: int) -> void:
	last_status = "Ready"
	last_progress = 0.0

	update_interface()


# ==========================================
# EXECUTION
# ==========================================

func _on_run_pressed() -> void:

	if is_instance_valid(active_experiment):
		if active_experiment.call("is_running"):
			return

	var selected: Node = get_selected_experiment()

	if not is_instance_valid(selected):
		return

	selected.call("start_experiment")

	if bool(selected.call("is_running")):
		active_experiment = selected
		last_status = "Running"
		last_progress = 0.0
	else:
		last_status = "Failed to start"

	update_interface()


func _on_stop_pressed() -> void:

	if not is_instance_valid(active_experiment):
		return

	last_progress = float(
		active_experiment.call("get_progress")
	)

	active_experiment.call("stop_experiment")

	last_status = "Benchmark stopped"
	active_experiment = null

	update_interface()


# ==========================================
# INTERFACE UPDATES
# ==========================================

func update_interface() -> void:

	var running: bool = false

	if is_instance_valid(active_experiment):
		running = bool(
			active_experiment.call("is_running")
		)

	var supported: bool = is_instance_valid(
		get_selected_experiment()
	)

	run_button.disabled = running or not supported
	stop_button.disabled = not running
	benchmark_dropdown.disabled = running

	# Update progress and experiment status.
	if is_instance_valid(active_experiment):

		last_progress = float(
			active_experiment.call("get_progress")
		)

		if running:
			update_running_status()
		else:
			if last_progress >= 1.0:
				last_status = "Benchmark complete"
			else:
				last_status = "Benchmark stopped"

			active_experiment = null

	if is_instance_valid(noise_value):
		var uses_live_sensor: bool = (
			running
			and (
				active_experiment == tracking_benchmark
				or active_experiment == radar_noise_experiment
			)
		)

		noise_value.editable = not uses_live_sensor

		if uses_live_sensor:
			noise_value.get_line_edit().release_focus()

			var sensor: Node = active_experiment.get(
				"radar_sensor"
			)

			if is_instance_valid(sensor):
				noise_value.set_value_no_signal(
					float(sensor.get("measurement_error"))
				)

	# Update progress bar.
	if is_instance_valid(progress_bar):
		progress_bar.value = last_progress * 100.0

	# Update status label.
	if is_instance_valid(status_label):
		if not supported and not running:
			status_label.text = "Benchmark unavailable"
		else:
			status_label.text = last_status


# ==========================================
# LIVE BENCHMARK STATUS
# ==========================================

func update_running_status() -> void:

	var phase: String = str(
		active_experiment.call("get_phase_name")
	)

	var noise: float = 0.0
	var elapsed: float = 0.0

	if active_experiment == sensor_health_comparison:

		last_status = (
			"Running: %s | Variable noise | %.1fs" % [
				phase,
				sensor_health_comparison.elapsed
			]
		)

		return

	elif active_experiment == adaptive_sensor_benchmark:

		last_status = (
			"Running: %s | Variable noise | %.1fs" % [
				phase,
				adaptive_sensor_benchmark.elapsed
			]
		)

		return

	elif active_experiment == filter_batch_benchmark:

		noise = filter_batch_benchmark.measurement_noise
		elapsed = filter_batch_benchmark.elapsed

	elif active_experiment == forecast_benchmark:

		noise = forecast_benchmark.measurement_noise
		elapsed = forecast_benchmark.elapsed

	elif active_experiment == radar_noise_experiment:

		noise = float(
			radar_noise_experiment.radar_sensor.get(
				"measurement_error"
			)
		)

		elapsed = radar_noise_experiment.elapsed

	elif active_experiment == tracking_benchmark:

		var sensor: Node = tracking_benchmark.get(
			"radar_sensor"
		)

		if is_instance_valid(sensor):
			noise = float(sensor.get("measurement_error"))

		elapsed = float(
			tracking_benchmark.get("elapsed_time")
		)

	last_status = (
		"Running: %s | Noise: %.2f | %.1fs" % [
			phase,
			noise,
			elapsed
		]
	)
