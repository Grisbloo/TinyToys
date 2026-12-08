extends Node
class_name ResultsDisplay

@export_group("References")
@export var benchmark_controller: BenchmarkController
@export var results_label: RichTextLabel

var previous_experiment: Node = null

const MAX_PREVIEW_ROWS: int = 5


func _ready() -> void:
	results_label.bbcode_enabled = true
	results_label.fit_content = true

	results_label.text = (
		"[i]Run an experiment to generate results.[/i]"
	)


func _process(_delta: float) -> void:
	var active: Node = (
		benchmark_controller.active_experiment
	)

	if is_instance_valid(active):
		if active != previous_experiment:
			previous_experiment = active

			results_label.text = (
				"[b]Experiment running...[/b]"
			)

	elif is_instance_valid(previous_experiment):
		display_results(previous_experiment)
		previous_experiment = null


# ==========================================
# RESULTS LOADING
# ==========================================

func display_results(experiment: Node) -> void:
	results_label.clear()

	results_label.append_text(
		"[b]Experiment Results[/b]\n\n"
	)

	results_label.append_text(
		benchmark_controller.last_status + "\n\n"
	)

	var path: String = find_csv_path(experiment)

	if path.is_empty():
		results_label.append_text(
			"No CSV results available for this experiment.\n"
		)

		results_label.append_text(
			"See the Godot console for diagnostic output."
		)

		return

	load_csv(path)


func find_csv_path(experiment: Node) -> String:
	for property in experiment.get_property_list():

		if str(property["name"]) == "csv_path":
			var path: String = str(
				experiment.get("csv_path")
			)

			if FileAccess.file_exists(path):
				return path

	return ""


# ==========================================
# CSV SUMMARY
# ==========================================

func load_csv(path: String) -> void:
	var file := FileAccess.open(
		path,
		FileAccess.READ
	)

	if file == null:
		results_label.append_text(
			"Unable to open results file."
		)
		return

	var headers: PackedStringArray = file.get_csv_line()

	var row_count: int = 0
	var preview: Array[PackedStringArray] = []

	var sums: Dictionary = {}
	var counts: Dictionary = {}

	var summary_columns = [
		"error",
		"mean_error",
		"rmse",
		"max_error",
		"signed_bias",
		"prediction_error",
		"baseline_error",
		"accuracy"
	]

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()

		if row.size() != headers.size():
			continue

		row_count += 1

		if preview.size() < MAX_PREVIEW_ROWS:
			preview.append(row)

		for column in range(headers.size()):
			var column_name: String = headers[column]

			if column_name not in summary_columns:
				continue

			if not row[column].is_valid_float():
				continue

			if not sums.has(column_name):
				sums[column_name] = 0.0
				counts[column_name] = 0

			sums[column_name] += float(row[column])
			counts[column_name] += 1

	file.close()

	results_label.append_text(
		"[b]Records:[/b] %d\n\n" % row_count
	)

	if not sums.is_empty():
		results_label.append_text(
			"[b]Column averages[/b]\n"
		)

		for column_name in sums:
			var count: int = counts[column_name]

			if count > 0:
				var mean: float = (
					sums[column_name] / float(count)
				)

				results_label.append_text(
					"%s: %.4f\n" % [
						str(column_name).capitalize(),
						mean
					]
				)

	results_label.append_text(
		"\n[b]Data preview[/b]\n"
	)

	for row in preview:
		results_label.append_text("\n")

		for i in range(headers.size()):
			results_label.append_text(
				"%s: %s\n" % [
					headers[i],
					row[i]
				]
			)

	results_label.append_text(
		"\n[b]Results file[/b]\n"
	)

	results_label.append_text(path)
