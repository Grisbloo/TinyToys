extends Control
class_name RadarLabDisplay

enum DisplayType {
	PPI,
	B_SCOPE,
	SIGNAL_SCOPE
}

@export_group("Appearance")
@export var background_color: Color = Color("#0B141E")
@export var grid_color: Color = Color("#294557")
@export var accent_color: Color = Color("#6FB9DD")
@export var text_color: Color = Color("#8FA9BD")

@export_group("Contacts")
@export var contact_color: Color = Color("#43C65B")
@export var truth_color: Color = Color(1.0, 0.8, 0.3, 0.45)
@export var contact_radius: float = 3.0

var sensor: RadarSensor
var show_ground_truth: bool = false
var sweep_color: Color = Color("#43C65B")
var architecture_name: String = "Mechanical"
var platform_name: String = "Ground Station"

var display_type: int = DisplayType.PPI
var observation_mode_name: String = "Search (SRC)"

func _ready() -> void:
	resized.connect(queue_redraw)
	queue_redraw()


func set_display_type(value: int) -> void:
	display_type = value
	queue_redraw()


func set_sensor(value: RadarSensor) -> void:
	sensor = value


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	draw_rect(
		Rect2(Vector2.ZERO, size),
		background_color
	)

	if not is_instance_valid(sensor):
		return

	match display_type:
		DisplayType.PPI:
			draw_ppi()

		DisplayType.B_SCOPE:
			draw_b_scope()

		DisplayType.SIGNAL_SCOPE:
			draw_signal_scope()
		
	draw_configuration_information()
	draw_data_source_label()


# ==========================================
# PPI DISPLAY
# ==========================================

func draw_ppi() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.42

	for i in range(1, 5):
		draw_arc(
			center,
			radius * float(i) / 4.0,
			0.0,
			TAU,
			128,
			grid_color,
			1.0,
			true
		)

	draw_line(
		center - Vector2(radius, 0),
		center + Vector2(radius, 0),
		grid_color
	)

	draw_line(
		center - Vector2(0, radius),
		center + Vector2(0, radius),
		grid_color
	)

	draw_circle(center, 3.0, accent_color)
	draw_ppi_labels(center, radius)
	var scale: float = radius / sensor.max_range

	if sensor.is_sector_limited():
		for side in [-1.0, 1.0]:
			var edge: float = sensor.array_boresight_deg + side * sensor.electronic_limit_deg
			draw_line(center, center + RadarSensor.to_point(edge, radius), accent_color, 1.0, true)

	# Beam: the direction the antenna is actually looking
	draw_line(center, center + RadarSensor.to_point(sensor.beam_azimuth, radius), sweep_color, 2.0, true)

	if show_ground_truth:
		for truth in get_truth():
			draw_arc(center + RadarSensor.to_point(truth.azimuth, truth.range) * scale,
				6.0, 0.0, TAU, 16, truth_color, 1.0)

	for plot in sensor.plots:
		var color := fade(plot)
		if is_nan(plot.range):
			# No range measurement: all we know is a bearing
			draw_dashed_line(center, center + RadarSensor.to_point(plot.azimuth, radius), color, 1.0, 5.0)
		else:
			draw_circle(center + RadarSensor.to_point(plot.azimuth, plot.range) * scale, contact_radius, color)

	for track in sensor.tracks:
		if track.confirmed:
			var point: Vector2 = sensor.predict(track)
			if point.length() <= sensor.max_range:
				draw_track(center + point * scale, track)


# ==========================================
# B-SCOPE DISPLAY
# ==========================================

func draw_b_scope() -> void:
	var plot := Rect2(
		Vector2(30, 15),
		size - Vector2(60, 40)
	)

	if plot.size.x <= 0 or plot.size.y <= 0:
		return

	draw_rect(plot, grid_color, false, 1.0)

	# Vertical grid lines
	for i in range(1, 8):
		var x: float = (
			plot.position.x +
			plot.size.x * float(i) / 8.0
		)

		draw_line(
			Vector2(x, plot.position.y),
			Vector2(x, plot.end.y),
			grid_color
		)

	# Horizontal grid lines
	for i in range(1, 5):
		var y: float = (
			plot.position.y +
			plot.size.y * float(i) / 5.0
		)

		draw_line(
			Vector2(plot.position.x, y),
			Vector2(plot.end.x, y),
			grid_color
		)

	draw_b_scope_labels(plot)

	var beam_x: float = b_point(plot, sensor.beam_azimuth, 0.0).x
	draw_line(Vector2(beam_x, plot.position.y), Vector2(beam_x, plot.end.y), sweep_color, 2.0, true)

	if show_ground_truth:
		for truth in get_truth():
			if truth.range <= sensor.max_range:
				draw_arc(b_point(plot, truth.azimuth, truth.range), 6.0, 0.0, TAU, 16, truth_color, 1.0)

	for item in sensor.plots:
		if is_nan(item.range):
			var x: float = b_point(plot, item.azimuth, 0.0).x
			draw_dashed_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), fade(item), 1.0, 5.0)
		elif item.range <= sensor.max_range:
			draw_circle(b_point(plot, item.azimuth, item.range), contact_radius, fade(item))

	for track in sensor.tracks:
		if track.confirmed:
			var point: Vector2 = sensor.predict(track)
			if point.length() <= sensor.max_range:
				draw_track(b_point(plot, rad_to_deg(atan2(point.x, -point.y)), point.length()), track)


func b_point(plot: Rect2, azimuth: float, distance: float) -> Vector2:
	return Vector2(
		plot.position.x + (wrapf(azimuth, -180.0, 180.0) + 180.0) / 360.0 * plot.size.x,
		plot.end.y - distance / sensor.max_range * plot.size.y
	)


# ==========================================
# SIGNAL SCOPE
# ==========================================

func draw_signal_scope() -> void:
	var plot := Rect2(
		Vector2(30, 15),
		size - Vector2(60, 40)
	)

	if plot.size.x <= 0 or plot.size.y <= 0:
		return

	draw_rect(plot, grid_color, false, 1.0)

	for i in range(1, 10):
		var x: float = (
			plot.position.x +
			plot.size.x * float(i) / 10.0
		)

		draw_line(
			Vector2(x, plot.position.y),
			Vector2(x, plot.end.y),
			grid_color
		)

	for i in range(1, 4):
		var y: float = (
			plot.position.y +
			plot.size.y * float(i) / 4.0
		)

		draw_line(
			Vector2(plot.position.x, y),
			Vector2(plot.end.x, y),
			grid_color
		)

	# A-scope: received power against range along the current beam
	var profile := sensor.range_profile(200)
	var points := PackedVector2Array()
	for i in profile.size():
		var level: float = clampf((profile[i] + 10.0) / 60.0, 0.0, 1.0) # -10..50 dB
		points.append(Vector2(
			plot.position.x + plot.size.x * (i + 0.5) / profile.size(),
			plot.end.y - level * plot.size.y))
	draw_polyline(points, sweep_color, 1.5, true)


func set_display_configuration(
	platform: String,
	architecture: String
) -> void:

	platform_name = platform
	architecture_name = architecture

	sweep_color = get_architecture_color()

	queue_redraw()


func draw_b_scope_labels(plot: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font

	# Azimuth markings
	for i in range(5):
		var fraction: float = float(i) / 4.0
		var degrees: float = -180.0 + fraction * 360.0
		var x: float = plot.position.x + fraction * plot.size.x

		draw_string(
			font,
			Vector2(x - 15, plot.end.y + 15),
			"%.0f°" % degrees,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			text_color
		)

	draw_string(
		font,
		Vector2(plot.get_center().x - 25, plot.end.y + 32),
		"Azimuth",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		text_color
	)

	draw_string(
		font,
		Vector2(plot.position.x, plot.position.y - 3),
		"Range",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		text_color
	)
	
func draw_ppi_labels(center: Vector2, radius: float) -> void:
	var font: Font = ThemeDB.fallback_font

	var directions := {
		"N": Vector2(0, -1),
		"E": Vector2(1, 0),
		"S": Vector2(0, 1),
		"W": Vector2(-1, 0)
	}

	for direction in directions:
		var label_position: Vector2 = (
			center
			+ directions[direction] * (radius + 12.0)
			+ Vector2(-4, 4)
		)

		draw_string(
			font,
			label_position,
			direction,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			text_color
		)
func get_architecture_color() -> Color:
	match architecture_name:
		"Mechanical":
			return Color("#E05252")

		"PESA":
			return Color("#43C65B")

		"AESA":
			return Color("#589EE0")

	return accent_color
func draw_configuration_information() -> void:
	var font: Font = ThemeDB.fallback_font

	draw_string(
		font,
		Vector2(12, 20),
		platform_name,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		text_color
	)

	draw_string(
		font,
		Vector2(12, 38),
		architecture_name,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		get_architecture_color()
	)
	
	draw_string(
		font,
		Vector2(12, 56),
		observation_mode_name,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		text_color
	)
func set_observation_mode(mode: String) -> void:
	observation_mode_name = mode
	queue_redraw()


func get_truth() -> Array:
	var result: Array = []
	for object in sensor.observation_objects.get_children():
		if object is RadarLabObject:
			result.append(sensor.geometry_to(object.global_position))
	return result


func fade(plot: Dictionary) -> Color:
	var color := contact_color
	color.a = clampf(1.0 - (sensor.time - plot.time) / RadarSensor.PLOT_LIFETIME, 0.1, 1.0)
	return color


func draw_track(point: Vector2, track: Dictionary) -> void:
	var color := contact_color
	if sensor.stt_track_id != -1 and track.id != sensor.stt_track_id:
		color.a = 0.25
	draw_rect(Rect2(point - Vector2(5, 5), Vector2(10, 10)), color, false, 1.5)
	if track.id == sensor.stt_track_id:
		draw_arc(point, 10.0, 0.0, TAU, 32, color, 1.5, true)
	draw_string(ThemeDB.fallback_font, point + Vector2(9, -5), "T%02d" % track.id,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)


func draw_data_source_label() -> void:
	var source: String = "SIMULATED DETECTIONS"

	if display_type == DisplayType.SIGNAL_SCOPE:
		source = "A-SCOPE: RECEIVED POWER / RANGE (-10 to 50 dB)"
		if not sensor.can_measure_range():
			source = "CW: NO RANGE MEASUREMENT (profile shown for reference)"
	elif not sensor.can_measure_range():
		source = "CW: BEARING AND DOPPLER ONLY"
	if show_ground_truth and display_type != DisplayType.SIGNAL_SCOPE:
		source += "  |  amber = true position"

	draw_string(ThemeDB.fallback_font, Vector2(12, size.y - 12), source,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, text_color)


func inspect_next_contact() -> void:
	if is_instance_valid(sensor):
		sensor.select_next_track()
