extends Control
class_name ReflectivityGraph

@export var background_color: Color = Color("#0B141E")
@export var reflection_color: Color = Color("#E8AB54")
@export var absorption_color: Color = Color("#E05252")
@export var transmission_color: Color = Color("#6FB9DD")
@export var text_color: Color = Color("#8FA9BD")

var reflection: float = 0.4
var absorption: float = 0.3
var transmission: float = 0.3


func _ready() -> void:
	resized.connect(queue_redraw)
	queue_redraw()


func set_energy_distribution(
	reflected: float,
	absorbed: float
) -> void:
	reflection = clampf(reflected, 0.0, 1.0)
	absorption = clampf(absorbed, 0.0, 1.0 - reflection)
	transmission = 1.0 - reflection - absorption

	queue_redraw()


func _draw() -> void:
	draw_rect(
		Rect2(Vector2.ZERO, size),
		background_color
	)

	var font: Font = ThemeDB.fallback_font

	draw_string(
		font,
		Vector2(16, 22),
		"Illustrative Energy Distribution",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		15,
		text_color
	)

	draw_energy_bar(
		"Reflection",
		reflection,
		reflection_color,
		45.0
	)

	draw_energy_bar(
		"Absorption",
		absorption,
		absorption_color,
		85.0
	)

	draw_energy_bar(
		"Transmission",
		transmission,
		transmission_color,
		125.0
	)


func draw_energy_bar(
	label: String,
	value: float,
	color: Color,
	y: float
) -> void:
	var font: Font = ThemeDB.fallback_font
	var bar_width: float = maxf(size.x - 32.0, 0.0)

	draw_string(
		font,
		Vector2(16, y),
		"%s: %.1f%%" % [label, value * 100.0],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		text_color
	)

	var bar := Rect2(
		16.0,
		y + 7.0,
		bar_width,
		12.0
	)

	draw_rect(bar, Color("#294557"))

	bar.size.x *= value

	draw_rect(bar, color)
