extends Node
class_name LabSensorHealthComparison

@export_group("Execution")
@export var enabled: bool = true
@export var run_on_start: bool = false

@export_group("Experiment")
@export_range(1, 100, 1) var seed_count: int = 20
@export var first_seed: int = 20261111
@export var sample_interval: float = 0.2
@export var phase_duration: float = 20.0
@export var warmup_duration: float = 3.0

@export_group("Original Monitor")
@export var old_degrade: float = 0.6
@export var old_recover: float = 0.2
@export var old_dropout_degrade: float = 0.08
@export var old_dropout_recover: float = 0.04
@export var old_confirm: int = 5

@export_group("Candidate Monitor")
@export var new_degrade: float = 0.85
@export var new_recover: float = 0.25
@export var new_dropout_degrade: float = 0.16
@export var new_dropout_recover: float = 0.05
@export var new_confirm_degrade: int = 5
@export var new_confirm_recover: int = 3

const PHASES = ["CLEAR", "MILD", "UNRELIABLE", "RECOVERY"]
const NOISE = [0.0, 0.1, 0.5, 0.0]
const DROPOUT = [0.0, 0.05, 0.20, 0.0]
const MONITORS = ["ORIGINAL", "CANDIDATE"]

var running: bool = false
var elapsed: float = 0.0
var completed_seeds: int = 0
var csv_path: String = ""
var csv_file: FileAccess
var summary: Dictionary = {}
var recovery: Dictionary = {}
var settings: Dictionary = {}


# Independent scalar sensor residuals; no motion model or live sensor.
# Thresholds are supplied by the experiment configuration.
class HealthMonitor:
	var degraded: bool = false
	var pending: int = 0
	var switches: int = 0

	func update(quality: float, missing: float, config: Dictionary) -> bool:
		var desired: bool = degraded
		if quality > float(config["high"]) or missing > float(config["drop_high"]):
			desired = true
		elif quality < float(config["low"]) and missing < float(config["drop_low"]):
			desired = false
		if desired == degraded:
			pending = 0
			return false
		pending += 1
		var required: int = int(config["confirm_high"] if desired else config["confirm_low"])
		if pending < required:
			return false
		degraded = desired
		pending = 0
		switches += 1
		return true


func _ready() -> void:
	set_process(false)
	if enabled and run_on_start:
		call_deferred("start_experiment")


func make_config(high: float, low: float, drop_high: float, drop_low: float, confirm_high: int, confirm_low: int) -> Dictionary:
	return {"high": high, "low": low, "drop_high": drop_high, "drop_low": drop_low, "confirm_high": confirm_high, "confirm_low": confirm_low}


func valid_config(c: Dictionary) -> bool:
	return (float(c["low"]) >= 0.0 and float(c["high"]) > float(c["low"])
		and float(c["drop_low"]) >= 0.0 and float(c["drop_high"]) > float(c["drop_low"])
		and float(c["drop_high"]) <= 1.0 and int(c["confirm_high"]) > 0 and int(c["confirm_low"]) > 0)


func start_experiment() -> void:
	if running:
		return
	if seed_count < 1 or sample_interval <= 0.0 or phase_duration <= 0.0 or sample_interval > phase_duration or warmup_duration < 0.0 or warmup_duration >= phase_duration or 4.0 * phase_duration / sample_interval > 100000.0:
		push_error("Health comparison: Invalid experiment settings.")
		return
	var old_config := make_config(old_degrade, old_recover, old_dropout_degrade, old_dropout_recover, old_confirm, old_confirm)
	var new_config := make_config(new_degrade, new_recover, new_dropout_degrade, new_dropout_recover, new_confirm_degrade, new_confirm_recover)
	if not valid_config(old_config) or not valid_config(new_config):
		push_error("Health comparison: Invalid monitor thresholds.")
		return
	settings = {"seeds": seed_count, "first_seed": first_seed, "dt": sample_interval, "phase": phase_duration, "warmup": warmup_duration, "ORIGINAL": old_config, "CANDIDATE": new_config}
	elapsed = 0.0
	completed_seeds = 0
	summary.clear()
	recovery.clear()
	for name in MONITORS:
		var bins: Array[Dictionary] = []
		for phase in PHASES:
			bins.append({"n": 0, "tp": 0, "tn": 0, "fp": 0, "fn": 0, "switches": 0})
		summary[name] = bins
		recovery[name] = {"eligible": 0, "success": 0, "delay_sum": 0.0, "reversals": 0}
	csv_path = "user://lab_sensor_health_%s.csv" % str(Time.get_unix_time_from_system())
	csv_file = FileAccess.open(csv_path, FileAccess.WRITE)
	if csv_file == null:
		push_error("Health comparison: Cannot open CSV.")
		return
	csv_file.store_csv_line(PackedStringArray(["seed", "time", "phase", "noise_sd", "drop_probability", "received", "residual_energy_ema", "dropout_ema", "expected_degraded", "monitor", "reported_degraded", "switched", "scored", "high", "low", "drop_high", "drop_low", "confirm_high", "confirm_low", "sample_interval", "phase_duration", "warmup_duration"]))
	running = true
	set_process(true)
	print("========== LAB SENSOR HEALTH COMPARISON ==========")


func _process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	process_seed(int(settings["first_seed"]) + completed_seeds)
	completed_seeds += 1
	if completed_seeds >= int(settings["seeds"]):
		finish_benchmark()


func process_seed(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var monitors: Dictionary = {"ORIGINAL": HealthMonitor.new(), "CANDIDATE": HealthMonitor.new()}
	var recovery_start: Dictionary = {}
	var recovered: Dictionary = {}
	var reversal: Dictionary = {}
	var quality: float = 0.0
	var missing: float = 0.0
	var dt: float = float(settings["dt"])
	var phase_length: float = float(settings["phase"])
	var steps: int = int(ceil(4.0 * phase_length / dt))
	for i in range(steps):
		var t: float = float(i) * dt
		var phase: int = mini(3, int(floor(t / phase_length)))
		var noise: float = float(NOISE[phase])
		var drop: float = float(DROPOUT[phase])
		var received: bool = rng.randf() >= drop
		if received:
			# Synthetic scalar calibration residual, not a tracking innovation.
			var residual: float = rng.randfn(0.0, noise)
			quality = lerpf(quality, residual * residual, 0.12)
		missing = lerpf(missing, 0.0 if received else 1.0, 0.12)
		# Define only the heavy-noise phase as degraded for classification scoring.
		var expected: bool = phase == 2
		var scored: bool = t >= float(settings["warmup"])
		for name in MONITORS:
			var monitor: HealthMonitor = monitors[name]
			var config: Dictionary = settings[name]
			if phase == 3 and not recovery_start.has(name):
				recovery_start[name] = monitor.degraded
				recovered[name] = false
				reversal[name] = false
				if monitor.degraded:
					recovery[name]["eligible"] += 1
			var changed: bool = monitor.update(quality, missing, config)
			var bin: Dictionary = summary[name][phase]
			if changed:
				bin["switches"] += 1
			if scored:
				bin["n"] += 1
				if expected:
					bin["tp" if monitor.degraded else "fn"] += 1
				else:
					bin["fp" if monitor.degraded else "tn"] += 1
			if phase == 3 and bool(recovery_start[name]):
				if not bool(recovered[name]) and not monitor.degraded:
					recovered[name] = true
					recovery[name]["success"] += 1
					recovery[name]["delay_sum"] += t - 3.0 * phase_length
				elif bool(recovered[name]) and monitor.degraded:
					reversal[name] = true
			csv_file.store_csv_line(PackedStringArray([str(seed_value), str(t), PHASES[phase], str(noise), str(drop), str(received), str(quality), str(missing), str(expected), name, str(monitor.degraded), str(changed), str(scored), str(config["high"]), str(config["low"]), str(config["drop_high"]), str(config["drop_low"]), str(config["confirm_high"]), str(config["confirm_low"]), str(dt), str(phase_length), str(settings["warmup"])]))
	for name in MONITORS:
		if bool(reversal.get(name, false)):
			recovery[name]["reversals"] += 1


func finish_benchmark(cancelled: bool = false) -> void:
	if not running:
		return
	running = false
	set_process(false)
	if csv_file != null:
		csv_file.flush()
		csv_file.close()
		csv_file = null
	print("\n========== SENSOR HEALTH RESULTS ==========")
	print("Cancelled: ", cancelled, " | Completed seeds: ", completed_seeds)
	for name in MONITORS:
		print("\n--- ", name, " ---")
		var total_switches: int = 0
		for phase in range(4):
			var bin: Dictionary = summary[name][phase]
			total_switches += int(bin["switches"])
			var n: int = int(bin["n"])
			if n > 0:
				print(PHASES[phase], " | Accuracy: ", snappedf(100.0 * (float(bin["tp"]) + float(bin["tn"])) / float(n), 0.1), "% | False alarms: ", bin["fp"], " | Misses: ", bin["fn"], " | Switches: ", bin["switches"])
		var r: Dictionary = recovery[name]
		print("Total switches: ", total_switches)
		print("Recoveries among initially degraded trials: ", r["success"], "/", r["eligible"])
		if int(r["success"]) > 0:
			print("Mean recovery delay: ", snappedf(float(r["delay_sum"]) / float(r["success"]), 0.001), " s")
		print("Post-recovery reversals: ", r["reversals"])
	print("CSV: ", ProjectSettings.globalize_path(csv_path))


func is_running() -> bool:
	return running


func get_progress() -> float:
	return clampf(float(completed_seeds) / float(maxi(1, int(settings.get("seeds", seed_count)))), 0.0, 1.0)


func get_phase_name() -> String:
	if not running:
		return "Idle"
	return "Seed %d/%d" % [completed_seeds + 1, int(settings["seeds"])]


func stop_experiment() -> void:
	finish_benchmark(true)


func _exit_tree() -> void:
	if running:
		finish_benchmark(true)
