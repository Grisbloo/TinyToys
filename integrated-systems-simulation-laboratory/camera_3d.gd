
extends Camera3D

@export_group("Movement")
@export var movement_speed: float = 10.0
@export var sprint_multiplier: float = 3.0

@export_group("Mouse")
@export var mouse_sensitivity: float = 0.002
@export var maximum_pitch: float = 89.0

@export_group("Camera State")
@export var free_movement_enabled: bool = true

var cursor_released: bool = false
var cursor_unlocked: bool = false


func _ready() -> void:
	update_mouse_mode()


func _process(delta: float) -> void:
	update_mouse_mode()

	if not free_movement_enabled:
		return

	if cursor_released:
		return

	update_movement(delta)


# ==========================================
# CURSOR CONTROL
# ==========================================

func update_mouse_mode() -> void:

	var should_release: bool = (
		not free_movement_enabled
		or Input.is_key_pressed(KEY_ALT)
		or cursor_unlocked
	)

	cursor_released = should_release

	var desired_mode := (
		Input.MOUSE_MODE_VISIBLE
		if cursor_released
		else Input.MOUSE_MODE_CAPTURED
	)

	if Input.mouse_mode != desired_mode:
		Input.mouse_mode = desired_mode


# ==========================================
# INPUT AND CAMERA ROTATION
# ==========================================

func _input(event: InputEvent) -> void:

	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:

				cursor_unlocked = not cursor_unlocked
				update_mouse_mode()

				get_viewport().set_input_as_handled()
				return

	if not free_movement_enabled:
		return

	if cursor_released:
		return

	if Input.is_key_pressed(KEY_ALT):
		return

	if event is InputEventMouseMotion:

		rotation.y -= (
			event.relative.x * mouse_sensitivity
		)

		rotation.x -= (
			event.relative.y * mouse_sensitivity
		)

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


# ==========================================
# CAMERA PRESET INTEGRATION
# ==========================================

func set_free_movement_enabled(state: bool) -> void:

	free_movement_enabled = state

	if state:
		cursor_unlocked = false

	update_mouse_mode()

	print("Free camera movement: ", free_movement_enabled)
