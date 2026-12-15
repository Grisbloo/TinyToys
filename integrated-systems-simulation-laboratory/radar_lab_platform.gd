extends Node3D
class_name RadarLabPlatform

enum PlatformType {
	GROUND_STATION,
	AIRBORNE
}

@export var ground_station: Node3D
@export var airborne_platform: Node3D
@export var airborne_height: float = 10.0

var current_platform: PlatformType = PlatformType.GROUND_STATION


func _ready() -> void:
	set_platform(PlatformType.GROUND_STATION)


func set_platform(platform: int) -> void:
	match platform:
		PlatformType.GROUND_STATION:
			current_platform = PlatformType.GROUND_STATION
			ground_station.visible = true
			airborne_platform.visible = false

		PlatformType.AIRBORNE:
			current_platform = PlatformType.AIRBORNE
			ground_station.visible = false
			airborne_platform.visible = true

			airborne_platform.position.y = airborne_height

func get_active_platform() -> Node3D:
	match current_platform:
		PlatformType.GROUND_STATION:
			return ground_station

		PlatformType.AIRBORNE:
			return airborne_platform

	return null
