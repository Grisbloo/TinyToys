extends Control
class_name RadarLabFrequencyComparison

@export var reference_frequency: float = 3.0
@export var comparison_frequency: float = 3.5

@export var reference_color: Color = Color("#6FB9DD")
@export var comparison_color: Color = Color("#E59A45")
@export var grid_color: Color = Color("#294557")

@export var time_window: float = 1.0

var animation_time: float = 0.0


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var plot := Rect2(
		Vector2(20, 15),
		size - Vector2(40, 35)
	)

	if plot.size.x <= 0 or plot.size.y <= 0:
		return

	draw_rect(
		Rect2(Vector2.ZERO, size),
		Color("#0B141E")
	)

	for i in range(11):
		var x: float = plot.position.x + (
			plot.size.x * float(i) / 10.0
		)

		draw_line(
			Vector2(x, plot.position.y),
			Vector2(x, plot.end.y),
			grid_color
		)

	for i in range(5):
		var y: float = plot.position.y + (
			plot.size.y * float(i) / 4.0
		)

		draw_line(
			Vector2(plot.position.x, y),
			Vector2(plot.end.x, y),
			grid_color
		)

	draw_comparison_wave(
		plot,
		reference_frequency,
		reference_color
	)

	draw_comparison_wave(
		plot,
		comparison_frequency,
		comparison_color
	)
	
	draw_legend()


func draw_comparison_wave(
	plot: Rect2,
	frequency: float,
	color: Color
) -> void:

	var points := PackedVector2Array()

	for i in range(600):
		var ratio: float = float(i) / 599.0
		var t: float = animation_time + ratio * time_window

		var value: float = sin(TAU * frequency * t)

		points.append(Vector2(
			plot.position.x + ratio * plot.size.x,
			plot.get_center().y - value * plot.size.y * 0.4
		))

	draw_polyline(points, color, 2.0, true)


func set_comparison_frequency(value: float) -> void:
	comparison_frequency = value
	queue_redraw()


func set_reference_frequency(value: float) -> void:
	reference_frequency = value
	queue_redraw()


func set_animation_time(value: float) -> void:
	animation_time = value
	queue_redraw()

func draw_legend() -> void:
	var font: Font = ThemeDB.fallback_font

	draw_string(
		font,
		Vector2(20, size.y - 5),
		"Reference: %.2f Hz" % reference_frequency,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		reference_color
	)

	draw_string(
		font,
		Vector2(size.x * 0.5, size.y - 5),
		"Comparison: %.2f Hz" % comparison_frequency,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		comparison_color
	)
