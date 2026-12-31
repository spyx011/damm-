extends CharacterBody3D
## Boat for Godot 4. Attach to an empty CharacterBody3D.
## W/S = throttle, A/D = steer (arrow keys work too)

@export var water: Node3D          # drag your water node here
@export var max_speed := 20.0
@export var acceleration := 6.0
@export var drag := 3.0
@export var turn_speed := 1.2
@export var float_offset := 0.3    # raise or lower the hull in the water

var speed := 0.0
var visual: Node3D

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING

	visual = Node3D.new()
	add_child(visual)
	# placeholder boat: swap these boxes for your model
	_box(Vector3(2, 0.8, 4), Vector3.ZERO, Color(0.5, 0.25, 0.1))
	_box(Vector3(1.2, 0.8, 1.2), Vector3(0, 0.8, 0.8), Color.WHITE)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2, 0.8, 4)
	shape.shape = box
	add_child(shape)

	var cam := Camera3D.new()
	cam.position = Vector3(0, 4.5, 10)
	cam.rotation_degrees.x = -18
	cam.far = 4000.0
	add_child(cam)
	cam.make_current()

func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	visual.add_child(mi)

func _key(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0

func _physics_process(delta: float) -> void:
	var throttle := _key(KEY_W, KEY_UP) - _key(KEY_S, KEY_DOWN)
	var steer := _key(KEY_A, KEY_LEFT) - _key(KEY_D, KEY_RIGHT)

	if throttle != 0.0:
		speed = move_toward(speed, throttle * max_speed, acceleration * delta)
	else:
		speed = move_toward(speed, 0.0, drag * delta)

	# boats only turn well when moving
	var grip := clampf(speed / 6.0, -1.0, 1.0)
	rotation.y += steer * turn_speed * grip * delta

	velocity = -global_transform.basis.z * speed
	velocity.y = 0.0
	move_and_slide()
	if get_slide_collision_count() > 0:
		speed = move_toward(speed, 0.0, 20.0 * delta)  # hit the shore

	var lean := steer * grip * 0.15
	var pitch := speed / max_speed * 0.08
	if water:
		var pos := global_position
		var forward := -global_transform.basis.z
		var right := global_transform.basis.x
		global_position.y = water.get_height(pos) + float_offset
		# tilt with the waves: compare front/back and left/right heights
		pitch += atan((water.get_height(pos + forward * 2.0) - water.get_height(pos - forward * 2.0)) / 4.0)
		lean += atan((water.get_height(pos + right) - water.get_height(pos - right)) / 2.0)

	visual.rotation.x = lerp(visual.rotation.x, pitch, 6.0 * delta)
	visual.rotation.z = lerp(visual.rotation.z, lean, 6.0 * delta)
