@tool
extends Path3D

@export var road_width: float = 8.0
@export_range(2, 500) var segments: int = 60

func _ready() -> void:
	print("ROAD SCRIPT READY")
	generate_road()

func generate_road() -> void:
	print("GENERATING ROAD!")

	if not is_inside_tree():
		print("ERROR: Not inside scene tree")
		return

	if curve == null or curve.point_count < 2:
		print("ERROR: Need a Curve3D with at least 2 points")
		return

	var road_mesh: MeshInstance3D = get_node_or_null("RoadMesh")

	if road_mesh == null:
		print("ERROR: RoadMesh child not found")
		return

	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()

	var length: float = curve.get_baked_length()
	print("Curve length: ", length)

	for i in range(segments + 1):
		var distance: float = length * float(i) / float(segments)
		var center: Vector3 = curve.sample_baked(distance)

		var next_distance: float = minf(distance + 0.1, length)
		var previous_distance: float = maxf(distance - 0.1, 0.0)

		var tangent: Vector3 = (
			curve.sample_baked(next_distance)
			- curve.sample_baked(previous_distance)
		).normalized()

		var side: Vector3 = Vector3.UP.cross(tangent).normalized()

		vertices.append(center - side * road_width / 2.0)
		vertices.append(center + side * road_width / 2.0)

	for i in range(segments):
		var a: int = i * 2
		var b: int = a + 1
		var c: int = a + 2
		var d: int = a + 3

		indices.append_array([a, b, c, b, d, c])

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices

	var generated_mesh := ArrayMesh.new()
	generated_mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES,
		arrays
	)

	road_mesh.mesh = generated_mesh

	var material := StandardMaterial3D.new()
	material.albedo_color = Color.RED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	road_mesh.material_override = material

	print("SUCCESS: Road generated with ", vertices.size(), " vertices")
