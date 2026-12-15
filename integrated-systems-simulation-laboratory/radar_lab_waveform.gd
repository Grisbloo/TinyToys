extends Control
class_name RadarLabWaveform

enum WaveformType {
	CONTINUOUS_WAVE,
	PULSE,
	PULSE_DOPPLER
}

var waveform_type: int = WaveformType.CONTINUOUS_WAVE

@export_group("Signal Parameters")
@export var amplitude: float = 1.0
@export var frequency: float = 3.0
@export var phase_degrees: float = 0.0
@export var time_window: float = 1.0

@export var envelope_color: Color = Color("#E59A45")
@export var show_envelope: bool = true

@export_group("Animation")
@export var animation_enabled: bool = false
@export var playback_speed: float = 0.25

var signal_time: float = 0.0
var frozen: bool = false

@export_group("Appearance")
@export var signal_color: Color = Color("#6FB9DD")
@export var grid_color: Color = Color("#294557")
@export var axis_color: Color = Color("#8FA9BD")

@export var sample_count: int = 600

const VERTICAL_RANGE: float = 1.5


func _ready() -> void:
	resized.connect(queue_redraw)
	queue_redraw()

func _process(delta: float) -> void:
	if not animation_enabled or frozen:
		return

	if not is_visible_in_tree():
		return

	signal_time += delta * playback_speed
	queue_redraw()

func _draw() -> void:
	var plot := Rect2(
		Vector2(45, 15),
		size - Vector2(60, 45)
	)

	if plot.size.x <= 0 or plot.size.y <= 0:
		return

	draw_grid(plot)
	draw_waveform(plot)
	if show_envelope:
		draw_envelope(plot)

func set_envelope_visible(enabled: bool) -> void:
	show_envelope = enabled
	queue_redraw()

func draw_grid(plot: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font

	# Time grid
	for i in range(11):
		var ratio: float = float(i) / 10.0
		var x: float = plot.position.x + ratio * plot.size.x

		draw_line(
			Vector2(x, plot.position.y),
			Vector2(x, plot.end.y),
			grid_color
		)

		if i % 2 == 0:
			draw_string(
				font,
				Vector2(x - 10, plot.end.y + 17),
				"%.2f" % (signal_time + ratio * time_window),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				12,
				axis_color
			)

	# Amplitude grid
	for i in range(7):
		var value: float = -1.5 + float(i) * 0.5
		var y: float = amplitude_to_y(value, plot)

		draw_line(
			Vector2(plot.position.x, y),
			Vector2(plot.end.x, y),
			grid_color
		)

		draw_string(
			font,
			Vector2(5, y + 4),
			"%.1f" % value,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			axis_color
		)

	# Zero axis
	var center_y: float = amplitude_to_y(0.0, plot)

	draw_line(
		Vector2(plot.position.x, center_y),
		Vector2(plot.end.x, center_y),
		axis_color
	)


func draw_waveform(plot: Rect2) -> void:
	var points := PackedVector2Array()
	var phase: float = deg_to_rad(phase_degrees)
	var count: int = maxi(sample_count, 2)

	for i in range(count):
		var ratio: float = float(i) / float(count - 1)
		var t: float = signal_time + ratio * time_window

		var value: float = evaluate_waveform(t, phase)

		var x: float = plot.position.x + ratio * plot.size.x
		var y: float = amplitude_to_y(value, plot)

		points.append(Vector2(x, y))

	draw_polyline(points, signal_color, 2.0, true)


func amplitude_to_y(value: float, plot: Rect2) -> float:
	return plot.get_center().y - (
		value / VERTICAL_RANGE
	) * plot.size.y * 0.5


func set_amplitude(value: float) -> void:
	amplitude = value
	queue_redraw()


func set_frequency(value: float) -> void:
	frequency = value
	queue_redraw()


func set_phase(value: float) -> void:
	phase_degrees = value
	queue_redraw()

func set_waveform_type(value: int) -> void:
	waveform_type = value
	queue_redraw()

func evaluate_waveform(t: float, phase: float) -> float:
	var carrier: float = amplitude * sin(
		TAU * frequency * t + phase
	)

	match waveform_type:
		WaveformType.CONTINUOUS_WAVE:
			return carrier

		WaveformType.PULSE, WaveformType.PULSE_DOPPLER:
			# Fixed, normalized educational pulse pattern.
			var illustration_position: float = fposmod(
				t / time_window * 3.0, 1.0
			)

			if illustration_position < 0.4:
				return carrier

			return 0.0

	return 0.0
func set_animation_enabled(enabled: bool) -> void:
	animation_enabled = enabled
	queue_redraw()


func toggle_freeze() -> void:
	frozen = not frozen
	queue_redraw()


func reset_animation() -> void:
	signal_time = 0.0
	frozen = false
	queue_redraw()

func draw_envelope(plot: Rect2) -> void:
	var points := PackedVector2Array()
	var count: int = maxi(sample_count, 2)

	for i in range(count):
		var ratio: float = float(i) / float(count - 1)
		var t: float = signal_time + ratio * time_window

		var value: float = amplitude

		if waveform_type != WaveformType.CONTINUOUS_WAVE:
			var illustration_position: float = fposmod(
				t / time_window * 3.0, 1.0
			)

			if illustration_position >= 0.4:
				value = 0.0

		var x: float = plot.position.x + ratio * plot.size.x
		var y: float = amplitude_to_y(value, plot)

		points.append(Vector2(x, y))

	draw_polyline(points, envelope_color, 1.5, true)
