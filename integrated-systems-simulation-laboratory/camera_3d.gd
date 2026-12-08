
extends Camera3D

@export_group("Movement")
@export var movement_speed: float = 10.0
@export var sprint_multiplier: float = 3.0

@export_group("Mouse")
@export var mouse_sensitivity: float = 0.002
@export var maximum_pitch: float = 89.0

var cursor_released: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	update_mouse_mode()

	if cursor_released:
		return

	update_movement(delta)


# ==========================================
# CURSOR CONTROL
# ==========================================
var cursor_unlocked: bool = false

func update_mouse_mode() -> void:
	var should_release: bool = (
		Input.is_key_pressed(KEY_ALT)
		or cursor_unlocked
	)

	cursor_released = should_release

	if cursor_released:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				cursor_unlocked = not cursor_unlocked
				update_mouse_mode()
				get_viewport().set_input_as_handled()


# ==========================================
# CAMERA ROTATION
# ==========================================

func _unhandled_input(event: InputEvent) -> void:
	if cursor_released or Input.is_key_pressed(KEY_ALT):
		return

	if event is InputEventMouseMotion:
		rotation.y -= event.relative.x * mouse_sensitivity
		rotation.x -= event.relative.y * mouse_sensitivity

		rotation.x = clampf(
			rotation.x,
			deg_to_rad(-maximum_pitch),
			deg_to_rad(maximum_pitch)
		)


# ==========================================
# CAMERA MOVEMENT
# ==========================================

func update_movement(delta: float) -> void:
	var direction := Vector3.ZERO

	if Input.is_physical_key_pressed(KEY_W):
		direction -= global_transform.basis.z

	if Input.is_physical_key_pressed(KEY_S):
		direction += global_transform.basis.z

	if Input.is_physical_key_pressed(KEY_A):
		direction -= global_transform.basis.x

	if Input.is_physical_key_pressed(KEY_D):
		direction += global_transform.basis.x

	if Input.is_physical_key_pressed(KEY_E):
		direction += Vector3.UP

	if Input.is_physical_key_pressed(KEY_Q):
		direction += Vector3.DOWN

	var speed: float = movement_speed

	if Input.is_key_pressed(KEY_SHIFT):
		speed *= sprint_multiplier

	if direction.length_squared() > 0.0:
		global_position += (
			direction.normalized() * speed * delta
		)
