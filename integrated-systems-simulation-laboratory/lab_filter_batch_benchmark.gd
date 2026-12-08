
extends Node
class_name LabFilterBatchBenchmark

@export_group("Execution")
@export var enabled: bool = true
@export var run_on_start: bool = false

@export_group("Batch Settings")
@export_range(1, 100, 1) var seed_count: int = 20
@export var first_seed: int = 20261111

@export var alpha_values: Array[float] = [
	0.1, 0.25, 0.5, 0.75, 1.0
]

@export_group("Synthetic Dataset")
@export var measurement_noise: float = 0.5
@export var sample_interval: float = 0.2

@export_group("Experiment")
@export var warmup_duration: float = 3.0
@export var test_duration: float = 60.0

var running: bool = false
var elapsed: float = 0.0
var completed_seeds: int = 0

var configurations: Array[Dictionary] = []
var aggregates: Array[Dictionary] = []

var csv_path: String = ""
var csv_file: FileAccess


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:
	set_process(false)

	if enabled and run_on_start:
		call_deferred("start_experiment")


func start_experiment() -> void:
	if running:
		return

	if (
		seed_count < 1
		or sample_interval <= 0.0
		or measurement_noise < 0.0
		or warmup_duration < 0.0
		or test_duration <= warmup_duration + sample_interval
		or alpha_values.is_empty()
	):
		push_error("Lab batch: Invalid experiment settings.")
		return

	for alpha in alpha_values:
		if alpha <= 0.0 or alpha > 1.0:
			push_error("Lab batch: Invalid smoothing coefficient.")
			return

	elapsed = 0.0
	completed_seeds = 0

	configurations.clear()
	aggregates.clear()

	configurations.append({
		"name": "RAW",
		"alpha": 1.0
	})

	for alpha in alpha_values:
		configurations.append({
			"name": "ALPHA_" + str(alpha),
			"alpha": alpha
		})

	for config in configurations:
		aggregates.append({
			"name": config["name"],
			"mean_sum": 0.0,
			"rmse_sum": 0.0,
			"max_sum": 0.0,
			"bias_sum": 0.0,
			"wins": 0,
			"count": 0
		})

	csv_path = "user://lab_filter_batch_%s.csv" % [
		str(Time.get_unix_time_from_system())
	]

	csv_file = FileAccess.open(
		csv_path,
		FileAccess.WRITE
	)

	if csv_file == null:
		push_error("Lab batch: Cannot create CSV.")
		return

	csv_file.store_csv_line(PackedStringArray([
		"seed",
		"filter",
		"alpha",
		"noise",
		"sample_interval",
		"warmup_duration",
		"test_duration",
		"mean_error",
		"rmse",
		"max_error",
		"signed_bias",
		"sample_count"
	]))

	running = true
	set_process(true)

	print("")
	print("========== LAB FILTER BATCH START ==========")
	print("Seeds: ", seed_count)
	print("First seed: ", first_seed)
	print("Noise: ", measurement_noise)
	print("Sample interval: ", sample_interval)
	print("============================================")


# ==========================================
# SYNTHETIC DATASET
# ==========================================

func ground_truth(time: float) -> float:
	return (
		10.0
		+ 2.0 * sin(time * 0.5)
		+ 0.5 * sin(time * 1.2)
	)


func generate_measurements(
	seed_value: int
) -> Array[float]:

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var measurements: Array[float] = []

	var steps: int = int(
		floor(test_duration / sample_interval)
	)

	for i in range(steps):
		var time: float = (
			float(i + 1) * sample_interval
		)

		var measured: float = (
			ground_truth(time)
			+ rng.randfn(0.0, measurement_noise)
		)

		measurements.append(measured)

	return measurements


# ==========================================
# FILTER EVALUATION
# ==========================================

func evaluate_filter(
	measurements: Array[float],
	alpha: float
) -> Dictionary:

	var estimate: float = 0.0
	var initialized: bool = false

	var count: int = 0
	var total_error: float = 0.0
	var total_squared_error: float = 0.0
	var maximum_error: float = 0.0
	var total_signed_error: float = 0.0

	for i in range(measurements.size()):

		var time: float = (
			float(i + 1) * sample_interval
		)

		var measurement: float = measurements[i]

		if not initialized:
			estimate = measurement
			initialized = true
		else:
			estimate = (
				alpha * measurement
				+ (1.0 - alpha) * estimate
			)

		if time < warmup_duration:
			continue

		var actual: float = ground_truth(time)

		var signed_error: float = actual - estimate
		var error: float = absf(signed_error)

		count += 1
		total_error += error
		total_squared_error += error * error
		maximum_error = maxf(maximum_error, error)
		total_signed_error += signed_error

	if count == 0:
		return {}

	return {
		"mean": total_error / float(count),
		"rmse": sqrt(
			total_squared_error / float(count)
		),
		"max": maximum_error,
		"bias": total_signed_error / float(count),
		"count": count
	}


# ==========================================
# BATCH EXECUTION
# ==========================================

func _process(delta: float) -> void:
	if not running:
		return

	elapsed += delta

	if completed_seeds >= seed_count:
		finish_benchmark()
		return

	process_seed(first_seed + completed_seeds)

	completed_seeds += 1

	print(
		"Batch progress: ",
		completed_seeds,
		"/",
		seed_count
	)

	if completed_seeds >= seed_count:
		finish_benchmark()


func process_seed(seed_value: int) -> void:

	# Generate once and reuse for all configurations.
	var measurements := generate_measurements(seed_value)

	var baseline_mean: float = 0.0

	for j in range(configurations.size()):

		var config: Dictionary = configurations[j]

		var result := evaluate_filter(
			measurements,
			float(config["alpha"])
		)

		if result.is_empty():
			continue

		var aggregate: Dictionary = aggregates[j]

		aggregate["mean_sum"] += result["mean"]
		aggregate["rmse_sum"] += result["rmse"]
		aggregate["max_sum"] += result["max"]
		aggregate["bias_sum"] += result["bias"]
		aggregate["count"] += 1

		if j == 0:
			baseline_mean = result["mean"]

		elif float(result["mean"]) < baseline_mean:
			aggregate["wins"] += 1

		csv_file.store_csv_line(PackedStringArray([
			str(seed_value),
			str(config["name"]),
			str(config["alpha"]),
			str(measurement_noise),
			str(sample_interval),
			str(warmup_duration),
			str(test_duration),
			str(result["mean"]),
			str(result["rmse"]),
			str(result["max"]),
			str(result["bias"]),
			str(result["count"])
		]))


# ==========================================
# RESULTS
# ==========================================

func finish_benchmark(cancelled: bool = false) -> void:
	if not running:
		return

	running = false
	set_process(false)

	if csv_file != null:
		csv_file.flush()
		csv_file.close()
		csv_file = null

	print("")
	print("========== LAB BATCH RESULTS ==========")
	print("Cancelled: ", cancelled)
	print("Completed seeds: ", completed_seeds)
	print("Execution time: ", elapsed, " s")

	for aggregate in aggregates:

		var n: float = float(aggregate["count"])

		if n <= 0.0:
			continue

		print("")
		print("--- ", aggregate["name"], " ---")

		print(
			"Average mean error: ",
			snappedf(aggregate["mean_sum"] / n, 0.001)
		)

		print(
			"Average RMSE: ",
			snappedf(aggregate["rmse_sum"] / n, 0.001)
		)

		print(
			"Average maximum error: ",
			snappedf(aggregate["max_sum"] / n, 0.001)
		)

		print(
			"Average signed bias: ",
			snappedf(aggregate["bias_sum"] / n, 0.001)
		)

		if aggregate["name"] != "RAW":
			print(
				"Seeds beating RAW: ",
				aggregate["wins"],
				"/",
				int(n)
			)

	print("")
	print("CSV: ", ProjectSettings.globalize_path(csv_path))
	print("=======================================")


# ==========================================
# BENCHMARK CONTROLLER INTERFACE
# ==========================================

func is_running() -> bool:
	return running


func get_progress() -> float:
	if seed_count <= 0:
		return 0.0

	return clampf(
		float(completed_seeds) / float(seed_count),
		0.0,
		1.0
	)


func get_phase_name() -> String:
	if not running:
		return "Idle"

	return "Seed %d/%d" % [
		mini(completed_seeds + 1, seed_count),
		seed_count
	]


func stop_experiment() -> void:
	if running:
		finish_benchmark(true)


func _exit_tree() -> void:
	if running:
		finish_benchmark(true)
