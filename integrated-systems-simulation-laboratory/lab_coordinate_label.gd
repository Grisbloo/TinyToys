extends Label3D

@export var enabled: bool = true

@onready var observed_object: Node3D = get_parent() as Node3D


func _process(_delta: float) -> void:
	visible = enabled

	if not enabled:
		return

	if not is_instance_valid(observed_object):
		return

	var p: Vector3 = observed_object.global_position

	text = "X: %.1f\nY: %.1f\nZ: %.1f" % [
		p.x,
		p.y,
		p.z
	]
