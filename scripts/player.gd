class_name Player
extends CharacterBody3D
## First-person controller: slow, grounded, no weapons — just tired footsteps.

signal prompt_changed(text: String)

const EYE_HEIGHT := 1.58
const BASE_FOV := 71.0
const RUN_FOV := 76.0
const INTERACT_RANGE := 2.65
const WALK_SPEED := 2.35
const RUN_SPEED := 4.15
const ACCEL := 15.0
const MOUSE_BASE := 0.0022

var active := false
var camera: Camera3D
var mouse_sensitivity := MOUSE_BASE
var yaw := 0.0
var pitch := 0.0

var _bob_time := 0.0
var _bob_strength := 0.0
var _step_accum := 0.0
var _focus: Interactable = null
var _last_prompt := ""
var _fov_target := BASE_FOV


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.2
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.68
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.84, 0.0)
	add_child(shape)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	camera.fov = BASE_FOV
	camera.near = 0.055
	camera.far = 70.0
	camera.current = false
	add_child(camera)


func set_active(value: bool) -> void:
	active = value
	if not active:
		velocity = Vector3.ZERO
		_focus = null
		_set_prompt("")


func teleport(pos: Vector3, new_yaw: float = 0.0, new_pitch: float = 0.0) -> void:
	global_position = pos
	yaw = new_yaw
	pitch = new_pitch
	rotation.y = yaw
	if camera != null:
		camera.rotation.x = pitch
		camera.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	velocity = Vector3.ZERO
	_bob_time = 0.0
	_bob_strength = 0.0
	_step_accum = 0.0


## Point the view at a world-space target (used for intro poses and tests).
func look_at_point(target: Vector3) -> void:
	var eye := global_position + Vector3(0.0, EYE_HEIGHT, 0.0)
	var dir := target - eye
	if dir.length_squared() < 0.0001:
		return
	dir = dir.normalized()
	yaw = atan2(-dir.x, -dir.z)
	pitch = clampf(asin(clampf(dir.y, -1.0, 1.0)), -1.45, 1.45)
	rotation.y = yaw
	if camera != null:
		camera.rotation.x = pitch


func forward_horizontal() -> Vector3:
	var v := -global_transform.basis.z
	v.y = 0.0
	return v.normalized()


func is_looking_towards(world_point: Vector3, min_dot: float = 0.8) -> bool:
	if camera == null:
		return false
	var to := world_point - camera.global_position
	if to.length_squared() < 0.0001:
		return false
	var fwd := -camera.global_transform.basis.z
	return fwd.dot(to.normalized()) >= min_dot


func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * mouse_sensitivity
		pitch = clampf(pitch - mm.relative.y * mouse_sensitivity, -1.42, 1.42)
		rotation.y = yaw
		camera.rotation.x = pitch


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		if _focus != null and is_instance_valid(_focus) and _focus.enabled:
			get_viewport().set_input_as_handled()
			Sound.play("ui_select", -16.0, randf_range(0.94, 1.05))
			_focus.interact()


func _physics_process(delta: float) -> void:
	# Gravity always applies so teleports / collisions settle.
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = -0.2

	if not active:
		velocity.x = move_toward(velocity.x, 0.0, ACCEL * 2.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, ACCEL * 2.0 * delta)
		move_and_slide()
		_update_bob(delta, 0.0)
		_update_focus()
		return

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Vector3(input.x, 0.0, input.y)
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	dir = dir.rotated(Vector3.UP, rotation.y)

	var running := Input.is_action_pressed("sprint") and input.y < 0.35 and input.length() > 0.1
	var speed := RUN_SPEED if running else WALK_SPEED
	if input.length() < 0.05:
		speed = 0.0
		velocity.x = move_toward(velocity.x, 0.0, ACCEL * 1.7 * delta)
		velocity.z = move_toward(velocity.z, 0.0, ACCEL * 1.7 * delta)
	else:
		velocity.x = move_toward(velocity.x, dir.x * speed, ACCEL * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, ACCEL * delta)

	move_and_slide()

	var planar_speed := Vector2(velocity.x, velocity.z).length()
	_update_bob(delta, planar_speed, running)
	_update_footsteps(delta, planar_speed)
	_update_focus()


func _update_bob(delta: float, speed: float, running: bool = false) -> void:
	var moving := speed > 0.35 and is_on_floor()
	_bob_strength = move_toward(_bob_strength, 1.0 if moving else 0.0, delta * 4.5)
	if moving:
		_bob_time += delta * (7.0 if not running else 9.2)
		_fov_target = RUN_FOV if running else BASE_FOV
	else:
		_fov_target = BASE_FOV
	if camera != null:
		camera.fov = lerpf(camera.fov, _fov_target, clampf(delta * 6.0, 0.0, 1.0))
		var amp := _bob_strength * (0.026 if not running else 0.038)
		camera.position.y = EYE_HEIGHT + sin(_bob_time * 2.0) * amp
		camera.position.x = cos(_bob_time) * amp * 0.55
		camera.rotation.z = cos(_bob_time) * amp * 0.22


func _update_footsteps(delta: float, speed: float) -> void:
	if speed < 0.45 or not is_on_floor():
		return
	_step_accum += speed * delta
	var stride := 1.72 if speed > 3.0 else 1.45
	if _step_accum >= stride:
		_step_accum = 0.0
		var on_tile := global_position.x < -2.95 and global_position.z > 1.35
		if on_tile:
			Sound.play("step_tile_%d" % randi_range(1, 3), -12.0 + randf_range(-1.5, 1.5), randf_range(0.94, 1.07))
		else:
			Sound.play("step_wood_%d" % randi_range(1, 5), -11.0 + randf_range(-2.0, 1.5), randf_range(0.92, 1.06))


func _update_focus() -> void:
	if not active or camera == null or not is_inside_tree():
		_set_prompt("")
		return
	var space := get_world_3d().direct_space_state
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * INTERACT_RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to, Interactable.LAYER)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	var found: Interactable = null
	if not hit.is_empty():
		var collider = hit.get("collider")
		if collider is Interactable and (collider as Interactable).enabled:
			found = collider as Interactable
	_focus = found
	_set_prompt("" if found == null else found.get_prompt())


func _set_prompt(text: String) -> void:
	if text != _last_prompt:
		_last_prompt = text
		prompt_changed.emit(text)


func get_focus_id() -> String:
	return "" if _focus == null else _focus.id


## Used by automated tests to force re-evaluation after a teleport.
func refresh_focus() -> void:
	_update_focus()
