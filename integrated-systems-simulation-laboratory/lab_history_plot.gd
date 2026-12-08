
extends Control
class_name LabHistoryPlot

@export_group("Plot Settings")
@export var max_points: int = 300
@export var plot_extent: float = 25.0
@export var grid_divisions: int = 10
@export var frozen: bool = false

@export_group("Appearance")
@export var background_color: Color = Color("#0B141E")
@export var grid_color: Color = Color("#293B4B")
@export var axis_color: Color = Color("#526B80")
@export var text_color: Color = Color("#8FA6BB")

var series: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	queue_redraw()


# ==========================================
# SERIES MANAGEMENT
# ==========================================

func add_series(
	series_name: String,
	series_color: Color
) -> void:

	series[series_name] = {
		"color": series_color,
		"points": []
	}

	queue_redraw()


func add_point(
	series_name: String,
	point: Vector2
) -> void:

	if frozen:
		return

	if not series.has(series_name):
		return

	if not point.is_finite():
		return

	var points: Array = series[series_name]["points"]

	points.append(point)

	while points.size() > maxi(2, max_points):
		points.pop_front()

	queue_redraw()


func clear_history() -> void:
	for series_name in series:
		series[series_name]["points"].clear()

	queue_redraw()


func set_frozen(state: bool) -> void:
	frozen = state


# ==========================================
# COORDINATE TRANSFORMATION
# ==========================================

func get_plot_rect() -> Rect2:
	var available: Vector2 = size - Vector2(50, 44)

	var side_length: float = maxf(
		0.0,
		minf(available.x, available.y)
	)

	var origin := Vector2(
		(size.x - side_length) / 2.0,
		(size.y - side_length) / 2.0
	)

	return Rect2(
		origin,
		Vector2(side_length, side_length)
	)


func world_to_plot(
	point: Vector2,
	plot_rect: Rect2
) -> Vector2:

	var extent: float = maxf(plot_extent, 0.01)

	var normalized := Vector2(
		point.x / extent,
		-point.y / extent
	)

	return (
		plot_rect.get_center()
		+ normalized * plot_rect.size / 2.0
	)


# ==========================================
# RENDERING
# ==========================================

func _draw() -> void:
	draw_rect(
		Rect2(Vector2.ZERO, size),
		background_color
	)

	var plot_rect: Rect2 = get_plot_rect()

	if plot_rect.size.x <= 0.0:
		return

	draw_grid(plot_rect)
	draw_history(plot_rect)


func draw_grid(plot_rect: Rect2) -> void:

	var font: Font = ThemeDB.fallback_font
	var divisions: int = maxi(2, grid_divisions)

	for i in range(divisions + 1):

		var fraction: float = (
			float(i) / float(divisions)
		)

		var x: float = (
			plot_rect.position.x
			+ fraction * plot_rect.size.x
		)

		var y: float = (
			plot_rect.position.y
			+ fraction * plot_rect.size.y
		)

		draw_line(
			Vector2(x, plot_rect.position.y),
			Vector2(x, plot_rect.end.y),
			grid_color
		)

		draw_line(
			Vector2(plot_rect.position.x, y),
			Vector2(plot_rect.end.x, y),
			grid_color
		)

	var center: Vector2 = plot_rect.get_center()

	draw_line(
		Vector2(center.x, plot_rect.position.y),
		Vector2(center.x, plot_rect.end.y),
		axis_color,
		1.5
	)

	draw_line(
		Vector2(plot_rect.position.x, center.y),
		Vector2(plot_rect.end.x, center.y),
		axis_color,
		1.5
	)

	draw_string(
		font,
		Vector2(plot_rect.end.x + 5, center.y),
		"X",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		text_color
	)

	draw_string(
		font,
		Vector2(center.x + 5, plot_rect.position.y - 5),
		"Z",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		text_color
	)

	draw_string(
		font,
		plot_rect.end + Vector2(-65, 18),
		"%.0f units" % plot_extent,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		text_color
	)


func draw_history(plot_rect: Rect2) -> void:

	for series_name in series:

		var data: Dictionary = series[series_name]
		var points: Array = data["points"]
		var color: Color = data["color"]

		if points.is_empty():
			continue

		for i in range(points.size()):

			var point: Vector2 = world_to_plot(
				points[i],
				plot_rect
			)

			if not plot_rect.has_point(point):
				continue

			var age: float = (
				float(i + 1) / float(points.size())
			)

			var faded_color := Color(
				color.r,
				color.g,
				color.b,
				pow(age, 2.5)
			)

			draw_circle(
				point,
				2.0,
				faded_color
			)

		var latest: Vector2 = world_to_plot(
			points.back(),
			plot_rect
		)

		if plot_rect.has_point(latest):
			draw_circle(latest, 5.0, color)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
