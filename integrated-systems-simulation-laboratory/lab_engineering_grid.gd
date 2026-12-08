
extends Node3D
class_name LabEngineeringGrid

@export_group("Grid Settings")
@export var grid_extent: float = 50.0
@export var grid_spacing: float = 2.0
@export var major_line_every: int = 5
@export var axis_length: float = 50.0

@export_group("Visibility")
@export var show_grid: bool = true
@export var show_axes: bool = true
@export var show_labels: bool = true

@export_group("Colors")
@export var minor_grid_color: Color = Color("#223747")
@export var major_grid_color: Color = Color("#38566C")

@export var x_axis_color: Color = Color("#E36B83")
@export var y_axis_color: Color = Color("#42C99B")
@export var z_axis_color: Color = Color("#6FB9DD")

var grid_mesh: ImmediateMesh
var mesh_instance: MeshInstance3D


func _ready() -> void:
	rebuild_grid()


# ==========================================
# GRID GENERATION
# ==========================================

func rebuild_grid() -> void:

	for child in get_children():
		remove_child(child)
		child.queue_free()

	if grid_spacing <= 0.0 or grid_extent <= 0.0:
		return

	grid_mesh = ImmediateMesh.new()
	mesh_instance = MeshInstance3D.new()

	mesh_instance.mesh = grid_mesh
	mesh_instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	add_child(mesh_instance)

	var material := StandardMaterial3D.new()

	material.shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)

	material.vertex_color_use_as_albedo = true

	grid_mesh.surface_begin(
		Mesh.PRIMITIVE_LINES,
		material
	)

	if show_grid:
		generate_grid()

	if show_axes:
		generate_axes()

	grid_mesh.surface_end()

	if show_labels:
		generate_labels()


# ==========================================
# DRAW GRID
# ==========================================

func generate_grid() -> void:

	var line_count: int = int(
		floor(grid_extent / grid_spacing)
	)

	for i in range(-line_count, line_count + 1):

		var offset: float = float(i) * grid_spacing

		var color: Color = minor_grid_color

		if i % maxi(1, major_line_every) == 0:
			color = major_grid_color

		# Lines parallel to Z.
		add_line(
			Vector3(offset, 0.0, -grid_extent),
			Vector3(offset, 0.0, grid_extent),
			color
		)

		# Lines parallel to X.
		add_line(
			Vector3(-grid_extent, 0.0, offset),
			Vector3(grid_extent, 0.0, offset),
			color
		)


# ==========================================
# COORDINATE AXES
# ==========================================

func generate_axes() -> void:

	add_line(
		Vector3(-axis_length, 0.01, 0.0),
		Vector3(axis_length, 0.01, 0.0),
		x_axis_color
	)

	add_line(
		Vector3.ZERO,
		Vector3(0.0, axis_length, 0.0),
		y_axis_color
	)

	add_line(
		Vector3(0.0, 0.01, -axis_length),
		Vector3(0.0, 0.01, axis_length),
		z_axis_color
	)


func add_line(
	start: Vector3,
	end: Vector3,
	color: Color
) -> void:

	grid_mesh.surface_set_color(color)
	grid_mesh.surface_add_vertex(start)

	grid_mesh.surface_set_color(color)
	grid_mesh.surface_add_vertex(end)


# ==========================================
# WORLD LABELS
# ==========================================

func generate_labels() -> void:

	var label_spacing: float = (
		grid_spacing * maxi(1, major_line_every)
	)

	var count: int = int(
		floor(grid_extent / label_spacing)
	)

	for i in range(-count, count + 1):

		if i == 0:
			continue

		var value: float = float(i) * label_spacing

		create_label(
			"%.0f" % value,
			Vector3(value, 0.15, 0.0),
			x_axis_color
		)

		create_label(
			"%.0f" % value,
			Vector3(0.0, 0.15, value),
			z_axis_color
		)

	create_label(
		"X",
		Vector3(axis_length + 2.0, 0.0, 0.0),
		x_axis_color
	)

	create_label(
		"Y",
		Vector3(0.0, axis_length + 2.0, 0.0),
		y_axis_color
	)

	create_label(
		"Z",
		Vector3(0.0, 0.0, axis_length + 2.0),
		z_axis_color
	)

	create_label(
		"0",
		Vector3(0.0, 0.25, 0.0),
		Color.WHITE
	)


func create_label(
	label_text: String,
	label_position: Vector3,
	label_color: Color
) -> void:

	var label := Label3D.new()

	label.text = label_text
	label.position = label_position
	label.modulate = label_color

	label.font_size = 32
	label.pixel_size = 0.004
	label.outline_size = 2

	label.billboard = (
		BaseMaterial3D.BILLBOARD_ENABLED
	)

	add_child(label)

func set_grid_enabled(state: bool) -> void:
	show_grid = state
	rebuild_grid()


func set_axes_enabled(state: bool) -> void:
	show_axes = state
	rebuild_grid()
