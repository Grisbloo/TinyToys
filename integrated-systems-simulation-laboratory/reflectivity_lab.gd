extends Node3D
class_name ReflectivityLab

enum SpecimenType {
	SPHERE,
	FLAT_PLATE,
	CUBE,
	CYLINDER
}

@onready var specimen_assembly: Node3D = $SpecimenAssembly
@onready var interaction_visual: ReflectivityInteractionVisual = \
	$InteractionVisual
@onready var incident_wave_visual: Node3D = $IncidentWaveVisual
@onready var specimens: Array[MeshInstance3D] = [
	$SpecimenAssembly/Sphere,
	$SpecimenAssembly/FlatPlate,
	$SpecimenAssembly/Cube,
	$SpecimenAssembly/Cylinder
]

var current_specimen: int = SpecimenType.SPHERE


func _ready() -> void:
	set_specimen(current_specimen)


func set_specimen(value: int) -> void:
	if value < 0 or value >= specimens.size():
		return

	current_specimen = value

	for i in range(specimens.size()):
		specimens[i].visible = i == current_specimen


func set_specimen_rotation(value: Vector3) -> void:
	specimen_assembly.rotation_degrees = value


func reset_specimen_rotation() -> void:
	specimen_assembly.rotation_degrees = Vector3.ZERO

func set_interaction(value: int) -> void:
	interaction_visual.set_interaction(value)
	
func set_illustrative_frequency(value: float) -> void:
	incident_wave_visual.set_illustrative_frequency(value)
