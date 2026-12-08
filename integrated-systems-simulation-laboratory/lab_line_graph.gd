
extends Control
class_name LabLineGraph

@export_group("Graph Settings")
@export var graph_title: String = "Live Graph"
@export var y_axis_label: String = "Value"
@export var max_samples: int = 150
@export var y_maximum: float = 2.0
@export var auto_scale: bool = true
@export var show_legend: bool = true

@export_group("Appearance")
@export var background_color: Color = Color("#101923")
@export var grid_color: Color = Color("#293B4B")
@export var text_color: Color = Color("#E5EDF7")

@export var seconds_per_sample: float = 0.2
var total_samples: int = 0

var series: Dictionary = {}
var thresholds: Dictionary = {}

func add_threshold(
	threshold_name: String,
	value: float,
	color: Color
) -> void:

	thresholds[threshold_name] = {
		"value": value,
		"color": color
	}

	queue_redraw()


func clear_thresholds() -> void:
	thresholds.clear()
	queue_redraw()

func draw_thresholds(
	graph_rect: Rect2,
	maximum: float
) -> void:

	var font: Font = ThemeDB.fallback_font

	for threshold_name in thresholds:

		var data: Dictionary = thresholds[threshold_name]
		var value: float = float(data["value"])
		var color: Color = data["color"]

		if value < 0.0 or value > maximum:
			continue

		var y: float = (
			graph_rect.end.y
			- value / maximum * graph_rect.size.y
		)

		draw_dashed_line(
			Vector2(graph_rect.position.x, y),
			Vector2(graph_rect.end.x, y),
			color,
			1.5,
			6.0
		)

		draw_string(
			font,
			Vector2(
				graph_rect.end.x - 190,
				y - 5
			),
			"%s: %.2f" % [threshold_name, value],
			HORIZONTAL_ALIGNMENT_RIGHT,
			185,
			11,
			color
		)

const LEFT_MARGIN: float = 50.0
const RIGHT_MARGIN: float = 20.0
const TOP_MARGIN: float = 60.0
const BOTTOM_MARGIN: float = 42.0


func _ready() -> void:
	custom_minimum_size = Vector2(300, 180)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	queue_redraw()


# ==========================================
# GRAPH DATA
# ==========================================

func add_series(
	series_name: String,
	series_color: Color
) -> void:

	series[series_name] = {
		"color": series_color,
		"values": []
	}

	queue_redraw()


func add_sample(
	series_name: String,
	value: float
) -> void:

	if not series.has(series_name):
		return

	if not is_finite(value):
		return

	var values: Array = series[series_name]["values"]

	values.append(value)

	while values.size() > maxi(2, max_samples):
		values.pop_front()

	queue_redraw()


func clear_graph() -> void:

	for series_name in series:
		series[series_name]["values"].clear()

	queue_redraw()
	total_samples = 0


# ==========================================
# GRAPH SCALING
# ==========================================

func get_y_maximum() -> float:

	var maximum: float = maxf(y_maximum, 0.001)

	if not auto_scale:
		return maximum

	for series_name in series:
		for value in series[series_name]["values"]:
			maximum = maxf(maximum, float(value) * 1.1)

	return maximum


# ==========================================
# RENDERING
# ==========================================

func _draw() -> void:

	var font: Font = ThemeDB.fallback_font

	draw_rect(
		Rect2(Vector2.ZERO, size),
		background_color
	)

	draw_string(
		font,
		Vector2(12, 22),
		graph_title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		16,
		text_color
	)

	var graph_rect := Rect2(
		Vector2(LEFT_MARGIN, TOP_MARGIN),
		Vector2(
			size.x - LEFT_MARGIN - RIGHT_MARGIN,
			size.y - TOP_MARGIN - BOTTOM_MARGIN
		)
	)

	if graph_rect.size.x <= 0 or graph_rect.size.y <= 0:
		return

	var maximum: float = get_y_maximum()

	draw_grid(graph_rect, maximum)
	draw_thresholds(graph_rect, maximum)
	draw_series(graph_rect, maximum)
	draw_legend()


func draw_grid(
	graph_rect: Rect2,
	maximum: float
) -> void:

	var font: Font = ThemeDB.fallback_font

	# Horizontal grid lines.
	for i in range(5):

		var fraction: float = float(i) / 4.0

		var y: float = (
			graph_rect.end.y
			- fraction * graph_rect.size.y
		)

		draw_line(
			Vector2(graph_rect.position.x, y),
			Vector2(graph_rect.end.x, y),
			grid_color,
			1.0
		)

		draw_string(
			font,
			Vector2(4, y + 4),
			"%.2f" % (fraction * maximum),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			text_color
		)

	# Vertical grid lines and elapsed sample time.

	var latest_time: float = (
		maxi(0, total_samples - 1)
		* seconds_per_sample
	)

	var earliest_time: float = maxf(
		0.0,
		latest_time
		- (maxi(2, max_samples) - 1)
		* seconds_per_sample
	)

	for i in range(6):

		var fraction: float = float(i) / 5.0

		var x: float = (
			graph_rect.position.x
			+ fraction * graph_rect.size.x
		)

		var time: float = lerpf(
			earliest_time,
			latest_time,
			fraction
		)

		draw_line(
			Vector2(x, graph_rect.position.y),
			Vector2(x, graph_rect.end.y),
			grid_color,
			1.0
		)

		draw_string(
			font,
			Vector2(x - 12, graph_rect.end.y + 14),
			"%.1fs" % time,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			10,
			text_color
		)


func draw_series(
	graph_rect: Rect2,
	maximum: float
) -> void:

	for series_name in series:

		var data: Dictionary = series[series_name]
		var values: Array = data["values"]
		var color: Color = data["color"]

		if values.size() < 2:
			continue

		var points := PackedVector2Array()

		for i in range(values.size()):

			var fraction: float = (
				float(i) / float(values.size() - 1)
			)

			var normalized: float = clampf(
				float(values[i]) / maximum,
				0.0,
				1.0
			)

			var x: float = (
				graph_rect.position.x
				+ fraction * graph_rect.size.x
			)

			var y: float = (
				graph_rect.end.y
				- normalized * graph_rect.size.y
			)

			points.append(Vector2(x, y))

		draw_polyline(points, color, 2.0, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
		
func draw_legend() -> void:

	if not show_legend:
		return

	var font: Font = ThemeDB.fallback_font
	var x: float = LEFT_MARGIN
	var y: float = 43.0

	for series_name in series:

		var data: Dictionary = series[series_name]
		var color: Color = data["color"]

		draw_rect(
			Rect2(x, y - 9, 10, 10),
			color
		)

		draw_string(
			font,
			Vector2(x + 15, y),
			series_name,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			text_color
		)

		var text_width: float = font.get_string_size(
			series_name,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11
		).x

		x += text_width + 30.0
		
func advance_sample_clock() -> void:
	total_samples += 1
