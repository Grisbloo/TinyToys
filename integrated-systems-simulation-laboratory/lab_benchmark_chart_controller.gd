
extends Node
class_name LabBenchmarkChartController

@export_group("References")
@export var benchmark_controller: BenchmarkController
@export var benchmark_chart: LabBarGraph
@export var results_summary: RichTextLabel

var previous_experiment: Node = null

const SERIES_COLORS = [
	Color("#E59A45"),
	Color("#A58BD9"),
	Color("#589EE0"),
	Color("#E36B83"),
	Color("#42C99B"),
	Color("#6FB9DD")
]


func _ready() -> void:
	results_summary.bbcode_enabled = true
	results_summary.text = (
		"[b]Results Summary[/b]\n\n"
		+ "Awaiting experiment results."
	)


func _process(_delta: float) -> void:

	var active: Node = benchmark_controller.active_experiment

	if is_instance_valid(active):

		if active != previous_experiment:
			previous_experiment = active
			benchmark_chart.clear_graph()

			results_summary.text = (
				"[b]Results Summary[/b]\n\n"
				+ "Experiment running..."
			)

	elif is_instance_valid(previous_experiment):

		load_experiment_results(previous_experiment)
		previous_experiment = null


func load_experiment_results(experiment: Node) -> void:

	var path: String = ""

	for property in experiment.get_property_list():

		if str(property["name"]) == "csv_path":
			path = str(experiment.get("csv_path"))
			break

	if path.is_empty() or not FileAccess.file_exists(path):

		results_summary.text = (
			"[b]Results Summary[/b]\n\n"
			+ benchmark_controller.last_status
			+ "\nNo CSV data available."
		)

		return

	load_csv(path)


func load_csv(path: String) -> void:

	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:
		return

	var headers: PackedStringArray = file.get_csv_line()
	# Reset chart configuration between experiments.
	benchmark_chart.graph_title = "Benchmark Comparison"
	benchmark_chart.value_label = "RMSE"
	benchmark_chart.higher_is_better = false
	benchmark_chart.fixed_maximum = 0.0
	benchmark_chart.value_suffix = ""
	
	if (
		headers.has("phase")
		and headers.has("measurement_noise")
		and headers.has("innovation_ema")
	):
		load_radar_noise_results(file, headers)
		file.close()
		return

	# Sensor health classification format.
	if (
		headers.has("monitor")
		and headers.has("expected_degraded")
		and headers.has("reported_degraded")
	):
		load_sensor_health_results(file, headers)
		file.close()
		return

	# Sensor quality format.
	if (
		headers.has("phase")
		and headers.has("received")
		and headers.has("absolute_error")
	):
		load_sensor_quality_results(file, headers)
		file.close()
		return

	var group_index: int = headers.find("mode")

	if group_index == -1:
		group_index = headers.find("filter")

	var rmse_index: int = headers.find("rmse")
	var error_index: int = headers.find("error")

	if group_index == -1:
		file.close()
		show_unsupported_results()
		return

	if rmse_index == -1 and error_index == -1:
		file.close()
		show_unsupported_results()
		return

	var groups: Dictionary = {}

	while not file.eof_reached():

		var row: PackedStringArray = file.get_csv_line()

		if row.size() != headers.size():
			continue

		var group_name: String = row[group_index]

		var index: int = (
			rmse_index if rmse_index >= 0 else error_index
		)

		if not row[index].is_valid_float():
			continue

		var value: float = float(row[index])

		if not is_finite(value) or value < 0.0:
			continue

		if not groups.has(group_name):
			groups[group_name] = {
				"sum": 0.0,
				"count": 0
			}

		if rmse_index >= 0:
			groups[group_name]["sum"] += value
		else:
			groups[group_name]["sum"] += value * value

		groups[group_name]["count"] += 1

	file.close()

	display_groups(groups, rmse_index >= 0)


func display_groups(
	groups: Dictionary,
	averaged_rmse: bool
) -> void:

	benchmark_chart.clear_graph()

	benchmark_chart.value_label = (
		"Mean per-trial RMSE" if averaged_rmse else "RMSE"
	)

	results_summary.clear()
	results_summary.append_text("[b]Results Summary[/b]\n\n")

	results_summary.append_text(
		benchmark_controller.last_status + "\n\n"
	)

	var color_index: int = 0

	for group_name in groups:

		var data: Dictionary = groups[group_name]

		var count: int = int(data["count"])

		if count <= 0:
			continue

		var value: float = float(data["sum"]) / float(count)

		if not averaged_rmse:
			value = sqrt(value)

		benchmark_chart.add_bar(
			shorten_name(str(group_name)),
			value,
			SERIES_COLORS[color_index % SERIES_COLORS.size()]
		)

		results_summary.append_text(
			"%s: %.4f\n" % [group_name, value]
		)

		color_index += 1


func shorten_name(value: String) -> String:

	match value:
		"PERFECT":
			return "Truth"
		"RAW_RADAR":
			return "RAW"
		"ALPHA":
			return "A"
		"ALPHA_BETA":
			return "AB"
		"ALPHA_BETA_GAMMA":
			return "ABG"
		"ADAPTIVE":
			return "ADP"
		"PERSISTENCE":
			return "PERS"
		"HISTORICAL_AVERAGE":
			return "AVG"

	return value


func show_unsupported_results() -> void:

	benchmark_chart.clear_graph()

	results_summary.text = (
		"[b]Results Summary[/b]\n\n"
		+ "Experiment finished.\n"
		+ "This CSV requires a different chart format."
	)


func load_sensor_quality_results(
	file: FileAccess,
	headers: PackedStringArray
) -> void:

	var phase_index: int = headers.find("phase")
	var received_index: int = headers.find("received")
	var error_index: int = headers.find("absolute_error")
	var scored_index: int = headers.find("scored")

	var phases: Dictionary = {}

	while not file.eof_reached():

		var row: PackedStringArray = file.get_csv_line()

		if row.size() != headers.size():
			continue

		# Ignore warm-up observations.
		if scored_index >= 0:
			if row[scored_index] != "true":
				continue

		var phase: String = row[phase_index]

		if not phases.has(phase):
			phases[phase] = {
				"total": 0,
				"received": 0,
				"dropped": 0,
				"error_count": 0,
				"error_sum": 0.0,
				"squared_error_sum": 0.0
			}

		var data: Dictionary = phases[phase]

		data["total"] += 1

		if row[received_index] == "true":

			data["received"] += 1

			if row[error_index].is_valid_float():

				var error: float = float(
					row[error_index]
				)

				if is_finite(error) and error >= 0.0:
					data["error_count"] += 1
					data["error_sum"] += error
					data["squared_error_sum"] += (
						error * error
					)

		else:
			data["dropped"] += 1

	# Configure chart.
	benchmark_chart.clear_graph()

	benchmark_chart.graph_title = (
		"Measurement Availability"
	)

	benchmark_chart.value_label = "Availability"
	benchmark_chart.higher_is_better = true
	benchmark_chart.fixed_maximum = 110.0
	benchmark_chart.value_suffix = "%"

	results_summary.clear()

	results_summary.append_text(
		"[b]Sensor Quality Results[/b]\n\n"
	)

	results_summary.append_text(
		benchmark_controller.last_status + "\n\n"
	)

	for phase in phases:

		var data: Dictionary = phases[phase]
		var total: int = int(data["total"])

		if total <= 0:
			continue

		var availability: float = (
			float(data["received"])
			/ float(total)
			* 100.0
		)

		var color: Color = get_phase_color(phase)

		benchmark_chart.add_bar(
			phase.capitalize(),
			availability,
			color
		)

		results_summary.append_text(
			"[color=#%s][b]%s[/b][/color]\n" % [
				color.to_html(false),
				phase.capitalize()
			]
		)

		results_summary.append_text(
			"Availability: %.2f%%\n" % availability
		)

		results_summary.append_text(
			"Received: %d / %d\n" % [
				data["received"],
				total
			]
		)

		results_summary.append_text(
			"Dropped: %d\n" % data["dropped"]
		)

		var count: int = int(data["error_count"])

		if count > 0:

			var mae: float = (
				float(data["error_sum"])
				/ float(count)
			)

			var rmse: float = sqrt(
				float(data["squared_error_sum"])
				/ float(count)
			)

			results_summary.append_text(
				"MAE: %.4f\n" % mae
			)

			results_summary.append_text(
				"RMSE: %.4f\n" % rmse
			)

		else:
			results_summary.append_text(
				"No valid measurements.\n"
			)

		results_summary.append_text("\n")

	if phases.is_empty():
		results_summary.append_text(
			"No scored observations available."
		)


func get_phase_color(phase: String) -> Color:

	match phase.to_upper():

		"CLEAR":
			return Color("#42C99B")

		"MILD", "DEGRADED", "MILD INTERFERENCE":
			return Color("#E59A45")

		"HEAVY", "UNRELIABLE", "HEAVY INTERFERENCE":
			return Color("#E36B83")

		"RECOVERY":
			return Color("#6FB9DD")

	return Color("#A58BD9")
	

func load_sensor_health_results(
	file: FileAccess,
	headers: PackedStringArray
) -> void:

	var monitor_index: int = headers.find("monitor")

	var expected_index: int = headers.find(
		"expected_degraded"
	)

	var reported_index: int = headers.find(
		"reported_degraded"
	)

	var switched_index: int = headers.find("switched")
	var scored_index: int = headers.find("scored")

	var monitors: Dictionary = {}

	while not file.eof_reached():

		var row: PackedStringArray = file.get_csv_line()

		if row.size() != headers.size():
			continue

		if scored_index >= 0:
			if row[scored_index] != "true":
				continue

		var monitor: String = row[monitor_index]

		if not monitors.has(monitor):
			monitors[monitor] = {
				"total": 0,
				"correct": 0,
				"true_positive": 0,
				"true_negative": 0,
				"false_positive": 0,
				"false_negative": 0,
				"switches": 0
			}

		var data: Dictionary = monitors[monitor]

		var expected: bool = (
			row[expected_index] == "true"
		)

		var reported: bool = (
			row[reported_index] == "true"
		)

		data["total"] += 1

		if expected == reported:
			data["correct"] += 1

		if expected and reported:
			data["true_positive"] += 1

		elif not expected and not reported:
			data["true_negative"] += 1

		elif not expected and reported:
			data["false_positive"] += 1

		else:
			data["false_negative"] += 1

		if switched_index >= 0:
			if row[switched_index] == "true":
				data["switches"] += 1

	# Configure chart.
	benchmark_chart.clear_graph()

	benchmark_chart.graph_title = (
		"Classification Accuracy"
	)

	benchmark_chart.value_label = "Accuracy"
	benchmark_chart.higher_is_better = true
	benchmark_chart.fixed_maximum = 110.0
	benchmark_chart.value_suffix = "%"

	results_summary.clear()

	results_summary.append_text(
		"[b]Sensor Health Comparison[/b]\n\n"
	)

	results_summary.append_text(
		benchmark_controller.last_status + "\n\n"
	)

	for monitor in monitors:

		var data: Dictionary = monitors[monitor]
		var total: int = int(data["total"])

		if total <= 0:
			continue

		var accuracy: float = (
			float(data["correct"])
			/ float(total)
			* 100.0
		)

		var color := Color("#A58BD9")

		if monitor.to_upper() == "CANDIDATE":
			color = Color("#42C99B")

		benchmark_chart.add_bar(
			monitor.capitalize(),
			accuracy,
			color
		)

		results_summary.append_text(
			"[color=#%s][b]%s[/b][/color]\n" % [
				color.to_html(false),
				monitor.capitalize()
			]
		)

		results_summary.append_text(
			"Accuracy: %.2f%%\n" % accuracy
		)

		results_summary.append_text(
			"Correct: %d / %d\n" % [
				data["correct"],
				total
			]
		)

		results_summary.append_text(
			"False alarms: %d\n"
			% data["false_positive"]
		)

		results_summary.append_text(
			"Missed detections: %d\n"
			% data["false_negative"]
		)

		results_summary.append_text(
			"State transitions: %d\n"
			% data["switches"]
		)

		var actual_negative: int = (
			data["true_negative"]
			+ data["false_positive"]
		)

		var actual_positive: int = (
			data["true_positive"]
			+ data["false_negative"]
		)

		if actual_negative > 0:

			var false_alarm_rate: float = (
				float(data["false_positive"])
				/ float(actual_negative)
				* 100.0
			)

			results_summary.append_text(
				"False alarm rate: %.2f%%\n"
				% false_alarm_rate
			)

		if actual_positive > 0:

			var missed_detection_rate: float = (
				float(data["false_negative"])
				/ float(actual_positive)
				* 100.0
			)

			results_summary.append_text(
				"Missed detection rate: %.2f%%\n"
				% missed_detection_rate
			)

		results_summary.append_text("\n")

	if monitors.is_empty():
		results_summary.append_text(
			"No scored classifications available."
		)


func load_radar_noise_results(
	file: FileAccess,
	headers: PackedStringArray
) -> void:

	var phase_index: int = headers.find("phase")
	var innovation_index: int = headers.find("innovation_ema")
	var noise_index: int = headers.find("measurement_noise")

	var phases: Dictionary = {}

	while not file.eof_reached():

		var row: PackedStringArray = file.get_csv_line()

		if row.size() != headers.size():
			continue

		if not row[innovation_index].is_valid_float():
			continue

		var phase: String = row[phase_index]
		var value: float = float(row[innovation_index])

		if not is_finite(value) or value < 0.0:
			continue

		if not phases.has(phase):
			phases[phase] = {
				"sum": 0.0,
				"maximum": 0.0,
				"count": 0,
				"noise": row[noise_index]
			}

		var data: Dictionary = phases[phase]

		data["sum"] += value
		data["count"] += 1
		data["maximum"] = maxf(
			float(data["maximum"]),
			value
		)

	benchmark_chart.clear_graph()

	benchmark_chart.graph_title = "Innovation by Phase"
	benchmark_chart.value_label = "Mean Innovation EMA"
	benchmark_chart.fixed_maximum = 0.0
	benchmark_chart.higher_is_better = false
	benchmark_chart.value_suffix = ""

	results_summary.clear()

	results_summary.append_text(
		"[b]Radar Noise Results[/b]\n\n"
	)

	results_summary.append_text(
		benchmark_controller.last_status + "\n\n"
	)

	for phase in phases:

		var data: Dictionary = phases[phase]
		var count: int = int(data["count"])

		if count <= 0:
			continue

		var mean: float = (
			float(data["sum"]) / float(count)
		)

		var color: Color = get_phase_color(phase)

		benchmark_chart.add_bar(
			shorten_phase_name(phase),
			mean,
			color
		)

		results_summary.append_text(
			"[color=#%s][b]%s[/b][/color]\n" % [
				color.to_html(false),
				phase.capitalize()
			]
		)

		results_summary.append_text(
			"Noise: %s\n" % data["noise"]
		)

		results_summary.append_text(
			"Mean innovation: %.4f\n" % mean
		)

		results_summary.append_text(
			"Peak innovation: %.4f\n" % data["maximum"]
		)

		results_summary.append_text(
			"Recorded samples: %d\n\n" % count
		)


func shorten_phase_name(phase: String) -> String:

	match phase.to_upper():

		"MILD INTERFERENCE":
			return "Mild"

		"HEAVY INTERFERENCE":
			return "Heavy"

		"RECOVERY":
			return "Recovery"

		"CLEAR":
			return "Clear"

	return phase.capitalize()
