
extends Control
class_name LabBarGraph

@export_group("Graph Settings")
@export var graph_title: String = "Benchmark Comparison"
@export var value_label: String = "RMSE"
@export var higher_is_better: bool = false
@export var fixed_maximum: float = 0.0
@export var value_suffix: String = ""

@export_group("Appearance")
@export var background_color: Color = Color("#101923")
@export var grid_color: Color = Color("#293B4B")
@export var text_color: Color = Color("#E5EDF7")
@export var secondary_color: Color = Color("#8FA6BB")

var bars: Array[Dictionary] = []


func _ready() -> void:
	custom_minimum_size = Vector2(200, 180)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	queue_redraw()


# ==========================================
# DATA MANAGEMENT
# ==========================================

func add_bar(
	bar_name: String,
	value: float,
	bar_color: Color
) -> void:

	if not is_finite(value) or value < 0.0:
		return

	bars.append({
		"name": bar_name,
		"value": value,
		"color": bar_color
	})

	queue_redraw()


func clear_graph() -> void:
	bars.clear()
	queue_redraw()


# ==========================================
# GRAPH SCALING
# ==========================================

func get_maximum() -> float:

	if fixed_maximum > 0.0:
		return fixed_maximum

	var maximum: float = 0.001

	for bar in bars:
		maximum = maxf(
			maximum,
			float(bar["value"])
		)

	return maximum * 1.2


# ==========================================
# GRAPH RENDERING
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

	if bars.is_empty():

		draw_string(
			font,
			Vector2(12, 50),
			"Awaiting benchmark results",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			secondary_color
		)

		return

	var graph_rect := Rect2(
		Vector2(48, 42),
		Vector2(
			size.x - 64,
			size.y - 92
		)
	)

	if graph_rect.size.x <= 0.0:
		return

	if graph_rect.size.y <= 0.0:
		return

	var maximum: float = get_maximum()

	draw_grid(graph_rect, maximum)
	draw_bars(graph_rect, maximum)
	draw_footer()


# ==========================================
# GRID AND AXIS LABELS
# ==========================================

func draw_grid(
	graph_rect: Rect2,
	maximum: float
) -> void:

	var font: Font = ThemeDB.fallback_font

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

		var axis_text: String

		if value_suffix == "%":
			axis_text = "%.0f%%" % (
				maximum * fraction
			)
		else:
			axis_text = "%.2f" % (
				maximum * fraction
			)

		draw_string(
			font,
			Vector2(4, y + 4),
			axis_text,
			HORIZONTAL_ALIGNMENT_RIGHT,
			36,
			10,
			secondary_color
		)


# ==========================================
# DRAW BARS
# ==========================================

func draw_bars(
	graph_rect: Rect2,
	maximum: float
) -> void:

	var font: Font = ThemeDB.fallback_font

	var slot_width: float = (
		graph_rect.size.x / float(bars.size())
	)

	var bar_width: float = slot_width * 0.65

	for i in range(bars.size()):

		var bar: Dictionary = bars[i]

		var value: float = float(bar["value"])
		var bar_name: String = str(bar["name"])
		var color: Color = bar["color"]

		var normalized: float = clampf(
			value / maximum,
			0.0,
			1.0
		)

		var height: float = (
			normalized * graph_rect.size.y
		)

		var x: float = (
			graph_rect.position.x
			+ float(i) * slot_width
			+ (slot_width - bar_width) / 2.0
		)

		var y: float = graph_rect.end.y - height

		draw_rect(
			Rect2(x, y, bar_width, height),
			color
		)

		var display_value: String

		if value_suffix == "%":
			display_value = "%.1f%%" % value
		else:
			display_value = "%.3f%s" % [
				value,
				value_suffix
			]

		draw_string(
			font,
			Vector2(
				x - (slot_width - bar_width) / 2.0,
				y - 5
			),
			display_value,
			HORIZONTAL_ALIGNMENT_CENTER,
			slot_width,
			11,
			text_color
		)

		draw_string(
			font,
			Vector2(
				graph_rect.position.x
				+ float(i) * slot_width,
				graph_rect.end.y + 17
			),
			bar_name,
			HORIZONTAL_ALIGNMENT_CENTER,
			slot_width,
			10,
			text_color
		)


# ==========================================
# FOOTER
# ==========================================

func draw_footer() -> void:

	var font: Font = ThemeDB.fallback_font

	var direction: String = (
		"Higher is better" if higher_is_better
		else "Lower is better"
	)

	draw_string(
		font,
		Vector2(12, size.y - 8),
		value_label + " | " + direction,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		secondary_color
	)


func _notification(what: int) -> void:

	if what == NOTIFICATION_RESIZED:
		queue_redraw()
