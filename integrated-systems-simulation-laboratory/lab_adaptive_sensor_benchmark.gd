extends Node
class_name LabAdaptiveSensorBenchmark

@export_group("Execution")
@export var enabled: bool = true
@export var run_on_start: bool = false

@export_group("Batch Settings")
@export_range(1, 100, 1) var seed_count: int = 20
@export var first_seed: int = 20261111
@export var sample_interval: float = 0.2
@export var phase_duration: float = 20.0
@export var warmup: float = 3.0

@export_group("Sensor Conditions")
@export var clear_noise: float = 0.0
@export var degraded_noise: float = 0.1
@export var unreliable_noise: float = 0.5
@export var degraded_dropout: float = 0.05
@export var unreliable_dropout: float = 0.2

var running: bool = false
var elapsed: float = 0.0
var completed_seeds: int = 0
var csv_path: String = ""
var csv_file: FileAccess
var stats: Array[Dictionary] = []
var run_settings: Dictionary = {}
const PHASES = ["CLEAR", "DEGRADED", "UNRELIABLE", "RECOVERY"]

func _ready() -> void:
	set_process(false)
	if enabled and run_on_start:
		call_deferred("start_experiment")

func start_experiment() -> void:
	if running:
		return
	if seed_count < 1 or sample_interval <= 0.0 or phase_duration <= sample_interval or warmup < 0.0 or warmup >= phase_duration:
		push_error("Invalid sensor benchmark timing.")
		return
	if minf(clear_noise, minf(degraded_noise, unreliable_noise)) < 0.0 or degraded_dropout < 0.0 or degraded_dropout > 1.0 or unreliable_dropout < 0.0 or unreliable_dropout > 1.0:
		push_error("Invalid sensor conditions.")
		return
	if phase_duration * 4.0 / sample_interval > 100000.0:
		push_error("Too many samples per seed.")
		return
	run_settings = {"seeds": seed_count, "first_seed": first_seed, "dt": sample_interval, "phase_duration": phase_duration, "warmup": warmup, "noise": [clear_noise, degraded_noise, unreliable_noise, clear_noise], "dropout": [0.0, degraded_dropout, unreliable_dropout, 0.0]}
	elapsed = 0.0
	completed_seeds = 0
	stats.clear()
	for phase in PHASES:
		stats.append({"name": phase, "count": 0, "received": 0, "sum_abs": 0.0, "sum_squared": 0.0, "max_error": 0.0})
	csv_path = "user://lab_sensor_quality_%s.csv" % str(Time.get_unix_time_from_system())
	csv_file = FileAccess.open(csv_path, FileAccess.WRITE)
	if csv_file == null:
		push_error("Unable to open sensor benchmark CSV.")
		return
	csv_file.store_csv_line(PackedStringArray(["seed", "time", "phase", "noise_sigma", "dropout_probability", "received", "reference", "measurement", "absolute_error", "dropout_ema", "sample_interval", "phase_duration", "warmup", "scored"]))
	running = true
	set_process(true)

func _process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	process_seed(int(run_settings["first_seed"]) + completed_seeds)
	completed_seeds += 1
	if completed_seeds >= int(run_settings["seeds"]):
		finish_benchmark()

func process_seed(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var dt: float = run_settings["dt"]
	var length: float = run_settings["phase_duration"]
	var steps: int = int(ceil(4.0 * length / dt))
	var dropout_ema: float = 0.0
	for i in range(steps):
		var t: float = i * dt
		if t >= 4.0 * length:
			break
		var phase: int = mini(3, int(floor(t / length)))
		var noise: float = run_settings["noise"][phase]
		var dropout: float = run_settings["dropout"][phase]
		# Independent scalar calibration reference (e.g. temperature).
		var reference: float = 20.0 + 2.0 * sin(t * 0.1)
		var received: bool = rng.randf() >= dropout
		var measurement: float = reference + rng.randfn(0.0, noise)
		var error: float = absf(reference - measurement)
		dropout_ema = lerpf(dropout_ema, 0.0 if received else 1.0, 0.12)
		var scored: bool = t >= float(run_settings["warmup"])
		if scored:
			var s: Dictionary = stats[phase]
			s["count"] += 1
			if received:
				s["received"] += 1
				s["sum_abs"] += error
				s["sum_squared"] += error * error
				s["max_error"] = maxf(s["max_error"], error)
		csv_file.store_csv_line(PackedStringArray([str(seed_value), str(t), PHASES[phase], str(noise), str(dropout), str(received), str(reference), str(measurement) if received else "", str(error) if received else "", str(dropout_ema), str(dt), str(length), str(run_settings["warmup"]), str(scored)]))

func finish_benchmark(cancelled: bool = false) -> void:
	if not running:
		return
	running = false
	set_process(false)
	if csv_file != null:
		csv_file.flush()
		csv_file.close()
		csv_file = null
	print("========== SCALAR SENSOR QUALITY RESULTS ==========")
	print("Cancelled: ", cancelled, " | Completed seeds: ", completed_seeds)
	for s in stats:
		var count: int = s["count"]
		var received: int = s["received"]
		if count == 0:
			continue
		print(s["name"], " | Availability: ", snappedf(100.0 * received / count, 0.01), "%")
		if received > 0:
			print("Mean absolute error: ", s["sum_abs"] / received, " | RMSE: ", sqrt(s["sum_squared"] / received), " | Maximum: ", s["max_error"])
	print("CSV: ", ProjectSettings.globalize_path(csv_path))

func is_running() -> bool:
	return running

func get_progress() -> float:
	return clampf(float(completed_seeds) / maxf(1.0, float(run_settings.get("seeds", seed_count))), 0.0, 1.0)

func get_phase_name() -> String:
	if not running:
		return "Idle"
	return "Seed %d/%d (four conditions)" % [completed_seeds + 1, int(run_settings["seeds"])]

func stop_experiment() -> void:
	finish_benchmark(true)

func _exit_tree() -> void:
	stop_experiment()
