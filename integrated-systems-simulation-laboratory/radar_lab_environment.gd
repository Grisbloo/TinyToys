extends Node3D
class_name RadarLabEnvironment

enum BackgroundType {
	CLEAR_SKY,
	LAND,
	OCEAN
}

enum ObservationGeometry {
	LEVEL,
	LOOK_UP,
	LOOK_DOWN
}

enum ObservationApplication {
	GENERAL,
	GMTI,
	MARITIME
}

var current_application: int = ObservationApplication.GENERAL

@onready var land_surface: MeshInstance3D = $LandSurface
@onready var ocean_surface: MeshInstance3D = $OceanSurface

var current_background: int = BackgroundType.CLEAR_SKY
var current_geometry: int = ObservationGeometry.LEVEL


func _ready() -> void:
	set_background(current_background)


func set_background(value: int) -> void:
	if not BackgroundType.values().has(value):
		return

	current_background = value

	land_surface.visible = value == BackgroundType.LAND
	ocean_surface.visible = value == BackgroundType.OCEAN


func set_observation_geometry(value: int) -> void:
	if not ObservationGeometry.values().has(value):
		return

	current_geometry = value


func get_environment_explanation() -> String:
	var explanation: String = ""

	match current_background:
		BackgroundType.CLEAR_SKY:
			explanation = (
				"Clear sky: an illustration of an "
				+ "unobstructed atmospheric background."
			)

		BackgroundType.LAND:
			explanation = (
				"Land: terrain, vegetation and structures "
				+ "can contribute unwanted radar echoes "
				+ "known as ground clutter."
			)

		BackgroundType.OCEAN:
			explanation = (
				"Ocean: waves and surface motion can "
				+ "contribute sea clutter."
			)

	match current_geometry:
		ObservationGeometry.LEVEL:
			explanation += "\n\nLevel observation."

		ObservationGeometry.LOOK_UP:
			explanation += "\n\nLook-up: observation above the horizon."

		ObservationGeometry.LOOK_DOWN:
			explanation += "\n\nLook-down: observation toward the surface."

	match current_application:
		ObservationApplication.GENERAL:
			explanation += (
				"\n\nGeneral Observation: "
				+ "General-purpose radar observation concepts."
			)

		ObservationApplication.GMTI:
			explanation += (
				"\n\nGround Moving Target Indication (GMTI): "
				+ "Distinguishes moving ground objects "
				+ "from surrounding background returns."
			)

		ObservationApplication.MARITIME:
			explanation += (
				"\n\nMaritime Observation: "
				+ "Observation of objects in marine environments "
				+ "where surface waves contribute sea clutter."
			)
	return explanation
func set_observation_application(value: int) -> void:
	if not ObservationApplication.values().has(value):
		return

	current_application = value
