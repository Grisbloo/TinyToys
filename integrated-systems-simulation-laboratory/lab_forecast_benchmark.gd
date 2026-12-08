
extends Node3D
class_name LabForecastBenchmark

@export_group("Execution")
@export var enabled: bool = false
@export var run_on_start: bool = false

@export_group("Experiment")
@export var prediction_horizon: float = 0.5
@export var sample_interval: float = 0.2
@export var test_duration: float = 60.0
@export var warmup_duration: float = 3.0

@export_group("Synthetic Dataset")
@export var measurement_noise: float = 0.1
@export var random_seed: int = 42
@export var history_size: int = 5

var rng := RandomNumberGenerator.new()

var running: bool = false
var elapsed: float = 0.0
var sample_timer: float = 0.0
var completed_predictions: int = 0

var history: Array[float] = []
var pending_predictions: Array[Dictionary] = []

var statistics: Dictionary = {}

var csv_file: FileAccess
var csv_path: String

const MODES = [
	"PERSISTENCE",
	"HISTORICAL_AVERAGE"
]


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	set_physics_process(false)

	if enabled and run_on_start:
		start_experiment()


func start_experiment() -> void:
	if running:
		return

	if (
		test_duration <= warmup_duration
		or sample_interval <= 0.0
		or prediction_horizon <= 0.0
		or warmup_duration < 0.0
		or history_size < 1
		or measurement_noise < 0.0
	):
		push_error("Forecast: Invalid experiment settings.")
		return

	elapsed = 0.0
	sample_timer = 0.0
	completed_predictions = 0

	history.clear()
	pending_predictions.clear()
	statistics.clear()

	rng.seed = random_seed

	for mode in MODES:
		statistics[mode] = {
			"count": 0,
			"sum": 0.0,
			"squared_sum": 0.0,
			"maximum": 0.0,
			"signed_sum": 0.0
		}

	csv_path = "user://lab_forecast_%s.csv" % [
		str(Time.get_unix_time_from_system())
	]

	csv_file = FileAccess.open(csv_path, FileAccess.WRITE)

	if csv_file == null:
		push_error("Forecast: Cannot create CSV.")
		return

	csv_file.store_line(
		"issued_at,due_at,horizon,mode,forecast,"
		+ "actual,error,signed_error,noise,seed"
	)

	running = true
	set_physics_process(true)

	print("")
	print("========== LAB FORECAST STARTED ==========")
	print("Duration: ", test_duration)
	print("Warm-up: ", warmup_duration)
	print("Forecast horizon: ", prediction_horizon)
	print("Measurement noise: ", measurement_noise)
	print("Random seed: ", random_seed)
	print("==========================================")


# ==========================================
# SYNTHETIC DATASET
# ==========================================

func synthetic_value(time: float) -> float:
	return (
		10.0
		+ 2.0 * sin(time * 0.5)
		+ 0.5 * sin(time * 1.2)
	)


func generate_measurement(time: float) -> float:
	return (
		synthetic_value(time)
		+ rng.randfn(0.0, measurement_noise)
	)


# ==========================================
# EXPERIMENT EXECUTION
# ==========================================

func _physics_process(delta: float) -> void:
	if not running:
		return

	elapsed += delta
	sample_timer += delta

	evaluate_predictions()

	while sample_timer >= sample_interval:
		sample_timer -= sample_interval

		var sample_time: float = elapsed - sample_timer

		if sample_time < test_duration:
			collect_sample(sample_time)

	if (
		elapsed >= test_duration + prediction_horizon
		and pending_predictions.is_empty()
	):
		finish_benchmark()


func collect_sample(time: float) -> void:
	var measurement: float = generate_measurement(time)

	history.append(measurement)

	while history.size() > history_size:
		history.pop_front()

	if time < warmup_duration:
		return

	if history.size() < history_size:
		return

	create_prediction(time, measurement)


# ==========================================
# FORECAST GENERATION
# ==========================================

func create_prediction(
	time: float,
	measurement: float
) -> void:

	var average: float = 0.0

	for value in history:
		average += value

	average /= float(history.size())

	pending_predictions.append({
		"issued_at": time,
		"due_at": time + prediction_horizon,
		"forecasts": {
			"PERSISTENCE": measurement,
			"HISTORICAL_AVERAGE": average
		}
	})


# ==========================================
# FORECAST EVALUATION
# ==========================================

func evaluate_predictions() -> void:
	for i in range(pending_predictions.size() - 1, -1, -1):

		var prediction: Dictionary = pending_predictions[i]

		if elapsed < float(prediction["due_at"]):
			continue

		var actual: float = synthetic_value(
			float(prediction["due_at"])
		)

		var forecasts: Dictionary = prediction["forecasts"]

		for mode in MODES:

			var forecast: float = float(forecasts[mode])
			var signed_error: float = actual - forecast
			var error: float = absf(signed_error)

			var data: Dictionary = statistics[mode]

			data["count"] += 1
			data["sum"] += error
			data["squared_sum"] += error * error
			data["maximum"] = maxf(data["maximum"], error)
			data["signed_sum"] += signed_error

			csv_file.store_line(
				"%.3f,%.3f,%.3f,%s,%.6f,%.6f,%.6f,%.6f,%.4f,%d"
				% [
					prediction["issued_at"],
					prediction["due_at"],
					prediction_horizon,
					mode,
					forecast,
					actual,
					error,
					signed_error,
					measurement_noise,
					random_seed
				]
			)

		completed_predictions += 1
		pending_predictions.remove_at(i)


# ==========================================
# RESULTS
# ==========================================

func finish_benchmark(cancelled: bool = false) -> void:
	if not running:
		return

	running = false
	set_physics_process(false)

	pending_predictions.clear()

	if csv_file != null:
		csv_file.flush()
		csv_file.close()
		csv_file = null

	print("")
	print("========== LAB FORECAST RESULTS ==========")
	print("Cancelled: ", cancelled)
	print("Completed forecast pairs: ", completed_predictions)
	print("Forecast horizon: ", prediction_horizon)
	print("Measurement noise: ", measurement_noise)
	print("Random seed: ", random_seed)

	for mode in MODES:
		var data: Dictionary = statistics[mode]
		var count: int = int(data["count"])

		if count == 0:
			print(mode, ": No completed forecasts.")
			continue

		var mean_error: float = data["sum"] / float(count)
		var rmse: float = sqrt(
			data["squared_sum"] / float(count)
		)

		var mean_signed_error: float = (
			data["signed_sum"] / float(count)
		)

		print("")
		print("--- ", mode, " ---")
		print("Samples: ", count)
		print("Mean error: ", snappedf(mean_error, 0.001))
		print("RMSE: ", snappedf(rmse, 0.001))
		print("Maximum error: ", snappedf(data["maximum"], 0.001))
		print("Mean signed error: ", snappedf(mean_signed_error, 0.001))

	if completed_predictions > 0:
		var baseline_mean: float = (
			statistics["PERSISTENCE"]["sum"]
			/ float(completed_predictions)
		)

		var average_mean: float = (
			statistics["HISTORICAL_AVERAGE"]["sum"]
			/ float(completed_predictions)
		)

		if baseline_mean > 0.00001:
			var improvement: float = (
				(baseline_mean - average_mean)
				/ baseline_mean
			) * 100.0

			print("")
			print("Mean error improvement: ",
				snappedf(improvement, 0.01), "%")

	print("")
	print("CSV: ", ProjectSettings.globalize_path(csv_path))
	print("==========================================")


# ==========================================
# BENCHMARK CONTROLLER INTERFACE
# ==========================================

func is_running() -> bool:
	return running


func get_progress() -> float:
	var duration: float = test_duration + prediction_horizon

	if duration <= 0.0:
		return 0.0

	return clampf(elapsed / duration, 0.0, 1.0)


func get_phase_name() -> String:
	if not running:
		return "Idle"

	if elapsed < warmup_duration:
		return "Warm-up"

	if elapsed >= test_duration:
		return "Evaluating remaining forecasts"

	return "Collecting forecasts"


func stop_experiment() -> void:
	if running:
		finish_benchmark(true)


func _exit_tree() -> void:
	if running:
		finish_benchmark(true)
