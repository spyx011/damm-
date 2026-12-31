@tool
extends Node3D
## Huge animated ocean for Godot 4. Attach to an empty Node3D.

@export var size := 2000.0          # width of the water in meters
@export var follow_camera := true   # makes the ocean feel endless

@export var wave_height := 1.0
@export var wave_speed := 1.0

const SPACING := 4.0                # distance between wave vertices

const SHADER := """
shader_type spatial;

uniform vec3 deep_color : source_color = vec3(0.01, 0.12, 0.22);
uniform vec3 shallow_color : source_color = vec3(0.05, 0.42, 0.52);
uniform float wave_height = 1.0;
uniform float wave_speed = 1.0;
uniform float wave_time = 0.0;

varying vec3 world_pos;

// returns height (x) and slope in x/z (y, z)
vec3 wave(vec2 p, vec2 dir, float len, float amp) {
	vec2 d = normalize(dir);
	float k = TAU / len;
	float phase = k * dot(d, p) - sqrt(9.8 * k) * wave_time * wave_speed;
	return vec3(amp * sin(phase), d * amp * k * cos(phase));
}

vec3 big_waves(vec2 p) {
	return wave(p, vec2(1.0, 0.3), 60.0, 0.7)
		+ wave(p, vec2(0.6, 1.0), 33.0, 0.35)
		+ wave(p, vec2(-0.4, 0.8), 19.0, 0.18);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += big_waves(world_pos.xz).x * wave_height;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 w = big_waves(p) * wave_height;
	// small ripples, faded out far away to stop flickering
	float fade = 1.0 - smoothstep(40.0, 250.0, length(VERTEX));
	w += (wave(p, vec2(1.0, -0.7), 7.0, 0.06)
		+ wave(p, vec2(-0.8, -0.5), 4.0, 0.035)
		+ wave(p, vec2(0.2, 1.0), 2.3, 0.02)) * fade;

	vec3 n = normalize(vec3(-w.y, 1.0, -w.z));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep_color, shallow_color, fresnel);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
"""

var water: MeshInstance3D
var time := 0.0

func _ready() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	mesh.subdivide_width = int(size / SPACING) - 1
	mesh.subdivide_depth = int(size / SPACING) - 1

	var shader := Shader.new()
	shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mesh.material = mat

	water = MeshInstance3D.new()
	water.mesh = mesh
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

# same waves as the shader, so things can float on them
func get_height(pos: Vector3) -> float:
	var p := Vector2(pos.x, pos.z)
	var h := _wave(p, Vector2(1.0, 0.3), 60.0, 0.7) \
		+ _wave(p, Vector2(0.6, 1.0), 33.0, 0.35) \
		+ _wave(p, Vector2(-0.4, 0.8), 19.0, 0.18)
	return global_position.y + h * wave_height

func _wave(p: Vector2, dir: Vector2, length: float, amp: float) -> float:
	var k := TAU / length
	return amp * sin(k * dir.normalized().dot(p) - sqrt(9.8 * k) * time * wave_speed)

func _process(delta: float) -> void:
	time += delta
	var mat := water.mesh.surface_get_material(0) as ShaderMaterial
	mat.set_shader_parameter("wave_time", time)
	mat.set_shader_parameter("wave_height", wave_height)
	mat.set_shader_parameter("wave_speed", wave_speed)
	if Engine.is_editor_hint() or not follow_camera:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		# snap to the vertex grid so the waves don't jitter
		water.global_position.x = snappedf(cam.global_position.x, SPACING)
		water.global_position.z = snappedf(cam.global_position.z, SPACING)
