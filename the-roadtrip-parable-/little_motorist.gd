extends VehicleBody3D

@onready var driver_camera: Camera3D = $DriverCamera
@onready var chase_camera: Camera3D = $CameraPivot/ChaseCamera

var using_driver_camera: bool = false

var engine_running: bool = false

@export var rolling_brake: float = 2.0
@export var stopping_brake: float = 8.0

signal engine_started
signal engine_stopped
@export var engine_power: float = 1200.0
@export var reverse_power: float = 600.0
@export var brake_power: float = 75.0
@export var max_speed: float = 18.0  # m/s, about 40 mph
@export var steering_angle: float = 0.45
@export var steering_speed: float = 4.0

func _ready() -> void:
	chase_camera.make_current()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("change_camera") and not event.is_echo():
		using_driver_camera = not using_driver_camera

		if using_driver_camera:
			driver_camera.make_current()
		else:
			chase_camera.make_current()
	
	if event.is_action_pressed("toggle_ignition") and not event.is_echo():
		engine_running = not engine_running

		if engine_running:
			print("ENGINE STARTED")
			engine_started.emit()
		else:
			print("ENGINE STOPPED")
			engine_stopped.emit()

func _physics_process(delta: float) -> void:
	# Engine controls
	var forward_speed: float = -global_transform.basis.z.dot(linear_velocity)

	if not engine_running:
		engine_force = 0.0
	elif Input.is_action_pressed("accelerate") and forward_speed < max_speed:
		engine_force = engine_power
	elif Input.is_action_pressed("reverse"):
		engine_force = -reverse_power
	else:
		engine_force = 0.0

# Steering
	var speed: float = linear_velocity.length()

	var steering_input: float = Input.get_axis(
		"steer_right",
	    "steer_left"
	)

	var current_steering_angle: float

	if speed < 8.0:
		# Tight steering for driveways and parking
		current_steering_angle = deg_to_rad(45.0)
	else:
		# Reduce steering as speed increases
		var speed_factor: float = clampf(
			(speed - 8.0) / 17.0,
			0.0,
			1.0
		)

		current_steering_angle = lerpf(
			deg_to_rad(45.0),
			deg_to_rad(15.0),
			speed_factor
		)

	# IMPORTANT: This must be OUTSIDE the if/else!
	steering = move_toward(
		steering,
		steering_input * current_steering_angle,
		steering_speed * delta
	)
	
	
	# Braking and natural deceleration
	var throttle_pressed: bool = Input.is_action_pressed("accelerate")
	var reverse_pressed: bool = Input.is_action_pressed("reverse")
	var brake_pressed: bool = Input.is_action_pressed("brake")

	if brake_pressed:
		# Player actively brakes
		brake = brake_power
		engine_force = 0.0

	elif not throttle_pressed and not reverse_pressed:
		# Gradually slow down when coasting
		if linear_velocity.length() > 1.0:
			brake = rolling_brake
		else:
			# Help the car settle when nearly stopped
			brake = stopping_brake

	else:
		# No braking while accelerating
		brake = 0.0
