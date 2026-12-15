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

@export_group("Display Animation")
@export var sweep_color: Color = Color("#43C65B")
@export var animation_enabled: bool = true
@export var decorative_rotation_speed: float = 30.0

@export_group("Demonstration Contacts")
@export var contact_color: Color = Color("#43C65B")
@export var contact_radius: float = 3.0
var inspected_contact_index: int = 0
var contact_inspection_enabled: bool = false
var scene_contacts: Array[Vector2] = []
var scene_visualization_enabled: bool = false

var demonstration_contacts: Array[Vector2] = []

var display_animation_time: float = 0.0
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


func _draw() -> void:
	draw_rect(
		Rect2(Vector2.ZERO, size),
		background_color
	)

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
	draw_decorative_sweep(center, radius)
	draw_ppi_labels(center, radius)
	
	var contacts: Array[Vector2] = demonstration_contacts

	if scene_visualization_enabled:
		contacts = scene_contacts

	for i in range(contacts.size()):
		var contact: Vector2 = contacts[i]

		var point: Vector2 = center + (
			contact - Vector2(0.5, 0.5)
		) * radius * 2.0

		if point.distance_to(center) <= radius:
			draw_demonstration_symbol(point, i)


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

	draw_b_scope_animation(plot)
	draw_b_scope_labels(plot)

	if scene_visualization_enabled:
		draw_scene_preview(plot)
	else:
		for i in range(demonstration_contacts.size()):
			var contact: Vector2 = demonstration_contacts[i]
			var point: Vector2 = plot.position + contact * plot.size

			draw_demonstration_symbol(point, i)
			
func draw_scene_preview(plot: Rect2) -> void:
	for i in range(scene_contacts.size()):
		var contact: Vector2 = scene_contacts[i]

		# Recover centered Cartesian coordinates
		var offset: Vector2 = (
			contact - Vector2(0.5, 0.5)
		) * 2.0

		# Convert Cartesian coordinates to polar coordinates
		var distance: float = offset.length()
		var azimuth: float = atan2(offset.x, -offset.y)

		# Skip objects outside the display extent
		if distance > 1.0:
			continue

		# Normalize coordinates for rectangular plotting
		var normalized_x: float = (azimuth + PI) / TAU
		var normalized_y: float = 1.0 - distance

		var point := Vector2(
			plot.position.x + normalized_x * plot.size.x,
			plot.position.y + normalized_y * plot.size.y
		)

		draw_demonstration_symbol(point, i)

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

	var baseline: float = plot.get_center().y

	draw_line(
		Vector2(plot.position.x, baseline),
		Vector2(plot.end.x, baseline),
		accent_color,
		1.5
	)
	draw_demonstration_signal(plot)
	
func set_display_animation_time(value: float) -> void:
	display_animation_time = value

	if animation_enabled:
		queue_redraw()


func set_display_configuration(
	platform: String,
	architecture: String
) -> void:

	platform_name = platform
	architecture_name = architecture

	sweep_color = get_architecture_color()

	queue_redraw()


func draw_decorative_sweep(
	center: Vector2,
	radius: float
) -> void:

	var angle: float = (
		-deg_to_rad(decorative_rotation_speed)
		* display_animation_time
		- PI / 2.0
	)

	var direction := Vector2(
		cos(angle),
		sin(angle)
	)

	draw_line(
		center,
		center + direction * radius,
		sweep_color,
		2.0,
		true
	)

	# Fading decorative trail
	for i in range(1, 25):
		var trail_angle: float = angle + float(i) * 0.025

		var trail_direction := Vector2(
			cos(trail_angle),
			sin(trail_angle)
		)

		var trail_color := sweep_color
		trail_color.a = 0.2 * (1.0 - float(i) / 25.0)

		draw_line(
			center,
			center + trail_direction * radius,
			trail_color,
			2.0,
			true
		)

func draw_b_scope_animation(plot: Rect2) -> void:
	var progress: float = (
		sin(display_animation_time) + 1.0
	) * 0.5

	var x: float = (
		plot.position.x + progress * plot.size.x
	)

	draw_line(
		Vector2(x, plot.position.y),
		Vector2(x, plot.end.y),
		sweep_color,
		2.0,
		true
	)
	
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

	contact_inspection_enabled = (
		mode == "Single Target Track (STT)"
	)

	queue_redraw()
	
func set_demonstration_contacts(
	contacts: Array[Vector2]
) -> void:
	demonstration_contacts.assign(contacts)
	queue_redraw()


func clear_demonstration_contacts() -> void:
	demonstration_contacts.clear()
	queue_redraw()
	
func draw_demonstration_symbol(
	point: Vector2,
	index: int
) -> void:
	var font: Font = ThemeDB.fallback_font

	match observation_mode_name:

		"Search (SRC)":
			draw_circle(
				point,
				contact_radius,
				contact_color
			)

		"Track While Scan (TWS)":
			draw_rect(
				Rect2(
					point - Vector2(5, 5),
					Vector2(10, 10)
				),
				contact_color,
				false,
				1.5
			)

			draw_string(
				font,
				point + Vector2(9, -5),
				"%02d" % (index + 1),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				12,
				contact_color
			)

		"Single Target Track (STT)":
			var color: Color = contact_color
			if index != inspected_contact_index:
				color.a = 0.25

			draw_circle(
				point,
				contact_radius,
				color
			)

			if index == inspected_contact_index:
				draw_arc(
					point,
					9.0,
					0.0,
					TAU,
					32,
					contact_color,
					1.5,
					true
				)
func draw_demonstration_signal(plot: Rect2) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var sample_count: int = 300

	for i in range(sample_count):
		var t: float = float(i) / float(sample_count - 1)

		# Independent synthetic waveform
		var amplitude: float = sin(t * TAU * 5.0) * 0.25
		amplitude += sin(t * TAU * 17.0) * 0.05

		var x: float = plot.position.x + t * plot.size.x
		var y: float = plot.get_center().y - amplitude * plot.size.y

		points.append(Vector2(x, y))

	draw_polyline(points, sweep_color, 1.5, true)
func draw_data_source_label() -> void:
	var source: String = "DEMONSTRATION DATA"

	if scene_visualization_enabled:
		match display_type:
			DisplayType.PPI:
				source = "GROUND TRUTH - PLAN POSITION"

			DisplayType.B_SCOPE:
				source = "GROUND TRUTH - AZIMUTH / DISTANCE"

			DisplayType.SIGNAL_SCOPE:
				source = "SYNTHETIC SIGNAL"

	draw_string(
		ThemeDB.fallback_font,
		Vector2(12, size.y - 12),
		source,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		text_color
	)
func inspect_next_contact() -> void:
	var contacts: Array[Vector2] = get_active_contacts()

	if contacts.is_empty():
		return

	inspected_contact_index = (
		(inspected_contact_index + 1)
		% contacts.size()
	)

	queue_redraw()


func get_visible_contact_count() -> int:
	return get_active_contacts().size()
func set_scene_contacts(contacts: Array[Vector2]) -> void:
	scene_contacts.assign(contacts)
	scene_visualization_enabled = true

	if scene_contacts.is_empty():
		inspected_contact_index = 0
	else:
		inspected_contact_index = clampi(
			inspected_contact_index,
			0,
			scene_contacts.size() - 1
		)

	queue_redraw()


func clear_scene_contacts() -> void:
	scene_contacts.clear()
	queue_redraw()

func get_active_contacts() -> Array[Vector2]:
	if scene_visualization_enabled:
		return scene_contacts

	return demonstration_contacts
