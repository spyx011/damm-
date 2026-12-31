
extends Camera3D

@export var move_speed: float = 5.0
@export var mouse_sensitivity: float = 0.002

var pitch: float = 0.0

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)

		pitch -= event.relative.y * mouse_sensitivity
		pitch = clamp(pitch, deg_to_rad(-80), deg_to_rad(80))
		rotation.x = pitch

	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta):
	var direction = Vector3.ZERO

	if Input.is_key_pressed(KEY_UP):
		direction -= transform.basis.z
	if Input.is_key_pressed(KEY_DOWN):
		direction += transform.basis.z
	if Input.is_key_pressed(KEY_LEFT):
		direction -= transform.basis.x
	if Input.is_key_pressed(KEY_RIGHT):
		direction += transform.basis.x

	direction.y = 0
	direction = direction.normalized()

	global_position += direction * move_speed * delta
