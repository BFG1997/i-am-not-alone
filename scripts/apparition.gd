class_name Apparition
extends Node3D
## A procedurally built long-haired figure. Faces local -Z, so look_at() aims it at the player.

enum Mode { HIDDEN, IDLE, CHASE, LUNGE }

var mode: Mode = Mode.HIDDEN
var model: Node3D
var head_pivot: Node3D
var arm_l: Node3D
var arm_r: Node3D
var hair_strands: Array[Node3D] = []
var _t := 0.0
var _seed := 0.0
var _arm_l_angle := 0.08
var _arm_r_angle := 0.08
var _lean := 0.0
var _jitter := 0.0

var _hair_mat: StandardMaterial3D
var _skin_mat: StandardMaterial3D
var _dress_mat: StandardMaterial3D
var _void_mat: StandardMaterial3D


func _ready() -> void:
	_seed = randf() * 10.0
	_build_materials()
	_build_body()
	visible = false
	set_process(false)


func _build_materials() -> void:
	_hair_mat = StandardMaterial3D.new()
	_hair_mat.albedo_color = Color(0.018, 0.017, 0.022)
	_hair_mat.roughness = 0.28
	_hair_mat.metallic_specular = 0.65
	_hair_mat.rim_enabled = true
	_hair_mat.rim = 0.35
	_hair_mat.rim_tint = 0.4

	_skin_mat = StandardMaterial3D.new()
	_skin_mat.albedo_color = Color(0.69, 0.70, 0.65)
	_skin_mat.roughness = 0.78
	_skin_mat.metallic_specular = 0.25
	_skin_mat.rim_enabled = true
	_skin_mat.rim = 0.22

	_dress_mat = StandardMaterial3D.new()
	_dress_mat.albedo_color = Color(0.022, 0.023, 0.03)
	_dress_mat.roughness = 0.92

	_void_mat = StandardMaterial3D.new()
	_void_mat.albedo_color = Color(0.004, 0.004, 0.006)
	_void_mat.roughness = 1.0
	_void_mat.metallic_specular = 0.0


func _mesh(mesh: PrimitiveMesh, mat: Material, parent: Node3D, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _build_body() -> void:
	model = Node3D.new()
	model.name = "Model"
	model.scale = Vector3(1.06, 1.06, 1.06)
	add_child(model)

	# Long hanging robe / dress.
	var robe := CylinderMesh.new()
	robe.top_radius = 0.12
	robe.bottom_radius = 0.36
	robe.height = 1.38
	robe.radial_segments = 10
	robe.rings = 3
	_mesh(robe, _dress_mat, model, Vector3(0.0, 0.69, 0.02))
	# Ragged bottom hem.
	var hem := CylinderMesh.new()
	hem.top_radius = 0.36
	hem.bottom_radius = 0.44
	hem.height = 0.22
	hem.radial_segments = 10
	hem.rings = 1
	_mesh(hem, _dress_mat, model, Vector3(0.0, 0.11, 0.02))
	# Hunched shoulders.
	var shoulders := SphereMesh.new()
	shoulders.radius = 0.2
	shoulders.height = 0.28
	shoulders.radial_segments = 12
	shoulders.rings = 6
	_mesh(shoulders, _dress_mat, model, Vector3(0.0, 1.3, 0.0)).scale = Vector3(1.18, 0.55, 0.72)
	# Neck.
	var neck := CylinderMesh.new()
	neck.top_radius = 0.043
	neck.bottom_radius = 0.055
	neck.height = 0.16
	neck.radial_segments = 8
	_mesh(neck, _skin_mat, model, Vector3(0.0, 1.39, -0.01))

	# Head (slightly lowered, tilted).
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 1.58, -0.01)
	head_pivot.rotation = Vector3(-0.08, 0.0, 0.12)
	model.add_child(head_pivot)
	var skull := SphereMesh.new()
	skull.radius = 0.132
	skull.height = 0.275
	skull.radial_segments = 16
	skull.rings = 8
	_mesh(skull, _skin_mat, head_pivot).scale = Vector3(0.96, 1.05, 0.98)
	# Hollow eyes.
	var eye := SphereMesh.new()
	eye.radius = 0.025
	eye.height = 0.05
	eye.radial_segments = 10
	eye.rings = 5
	for sx in [-1.0, 1.0]:
		var e := _mesh(eye, _void_mat, head_pivot, Vector3(0.045 * sx, 0.02, -0.117))
		e.scale = Vector3(1.25, 0.85, 0.5)
		# deep brow shadow above the eye
		var brow := BoxMesh.new()
		brow.size = Vector3(0.058, 0.012, 0.012)
		_mesh(brow, _void_mat, head_pivot, Vector3(0.045 * sx, 0.044, -0.122), Vector3(0.0, 0.0, 0.25 * sx))
	# Open mouth.
	var mouth := SphereMesh.new()
	mouth.radius = 0.031
	mouth.height = 0.066
	mouth.radial_segments = 10
	mouth.rings = 5
	var m := _mesh(mouth, _void_mat, head_pivot, Vector3(0.0, -0.068, -0.116))
	m.scale = Vector3(0.86, 1.35, 0.36)

	# Hair cap and crown.
	var cap := SphereMesh.new()
	cap.radius = 0.15
	cap.height = 0.22
	cap.radial_segments = 14
	cap.rings = 7
	_mesh(cap, _hair_mat, head_pivot, Vector3(0.0, 0.075, 0.018)).scale = Vector3(1.03, 0.95, 1.05)
	# Hair strands: a curtain around the face, several crossing it.
	var rng := RandomNumberGenerator.new()
	rng.seed = 404404
	var strand_mesh := CylinderMesh.new()
	strand_mesh.top_radius = 0.014
	strand_mesh.bottom_radius = 0.004
	strand_mesh.height = 1.0
	strand_mesh.radial_segments = 5
	strand_mesh.rings = 2
	var hair_root := Node3D.new()
	hair_root.position = Vector3(0.0, 1.72, 0.0)
	head_pivot.add_child(hair_root)
	# Side curtains.
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var a: float = TAU * (i / 9.0) + rng.randf() * 0.4
			var rad := 0.132 + rng.randf_range(-0.01, 0.02)
			var x := cos(a) * rad * side
			var z := -0.06 + sin(a) * 0.06 * side
			if z < -0.14:
				z = -0.14
			var length := rng.randf_range(0.78, 1.18)
			var strand := Node3D.new()
			strand.position = Vector3(x, 0.0, z + 0.04)
			hair_root.add_child(strand)
			var mi := _mesh(strand_mesh, _hair_mat, strand, Vector3(0.0, -length * 0.5, 0.0))
			mi.scale = Vector3(rng.randf_range(0.75, 1.25), length, rng.randf_range(0.75, 1.25))
			strand.rotation.z = rng.randf_range(-0.08, 0.08) + side * 0.03
			strand.rotation.x = rng.randf_range(-0.04, 0.08)
			hair_strands.append(strand)
	# Front fringe, leaving gaps so the pale face/eyes peek through.
	var xs := [-0.105, -0.086, -0.062, -0.024, 0.013, 0.048, 0.078, 0.102, 0.118]
	for i in xs.size():
		var x: float = xs[i] + rng.randf_range(-0.008, 0.008)
		var length := rng.randf_range(0.62, 0.95)
		var strand := Node3D.new()
		strand.position = Vector3(x, 0.05, -0.128 + absf(x) * 0.25)
		hair_root.add_child(strand)
		var mi := _mesh(strand_mesh, _hair_mat, strand, Vector3(0.0, -length * 0.5, 0.0))
		mi.scale = Vector3(rng.randf_range(0.7, 1.15), length, 0.8)
		strand.rotation.z = rng.randf_range(-0.045, 0.045) - x * 0.3
		strand.rotation.x = rng.randf_range(-0.02, 0.05)
		hair_strands.append(strand)
	# Top strands falling over the crown.
	for i in 7:
		var x := rng.randf_range(-0.11, 0.11)
		var length := rng.randf_range(0.32, 0.55)
		var strand := Node3D.new()
		strand.position = Vector3(x, 0.12, -0.075 - rng.randf() * 0.035)
		hair_root.add_child(strand)
		var mi := _mesh(strand_mesh, _hair_mat, strand, Vector3(0.0, -length * 0.5, 0.0))
		mi.scale = Vector3(1.1, length, 0.9)
		strand.rotation.z = rng.randf_range(-0.22, 0.22)
		strand.rotation.x = 0.32
		hair_strands.append(strand)

	# Arms: pivots at the shoulders so they can reach forward in chase mode.
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.225 * side, 1.28, 0.0)
		model.add_child(pivot)
		var sleeve := CylinderMesh.new()
		sleeve.top_radius = 0.052
		sleeve.bottom_radius = 0.038
		sleeve.height = 0.6
		sleeve.radial_segments = 8
		_mesh(sleeve, _dress_mat, pivot, Vector3(0.02 * side, -0.3, 0.0), Vector3(0.0, 0.0, -0.06 * side))
		var forearm := CylinderMesh.new()
		forearm.top_radius = 0.03
		forearm.bottom_radius = 0.026
		forearm.height = 0.42
		forearm.radial_segments = 8
		_mesh(forearm, _skin_mat, pivot, Vector3(0.04 * side, -0.8, 0.0), Vector3(0.0, 0.0, -0.08 * side))
		# Long pale fingers.
		for f in 4:
			var finger := CylinderMesh.new()
			finger.top_radius = 0.0085
			finger.bottom_radius = 0.0035
			finger.height = 0.19
			finger.radial_segments = 5
			var fx := (f - 1.5) * 0.017
			var f_mi := _mesh(finger, _skin_mat, pivot, Vector3(0.052 * side + fx, -1.09, 0.0), Vector3(0.06 * (f - 1.5), 0.0, -0.08 * side))
			f_mi.rotation.z += -0.08 * side
		if side < 0.0:
			arm_l = pivot
		else:
			arm_r = pivot
		pivot.rotation.x = 0.08


## Yaw-only turn toward a target point. The origin sits at the feet, so a raw look_at()
## at chest height would tilt the whole figure backwards; keep the target at foot level.
func face_point(target: Vector3) -> void:
	var t := Vector3(target.x, global_position.y, target.z)
	if global_position.distance_squared_to(t) < 0.0004:
		return
	look_at(t, Vector3.UP)


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	if new_mode == Mode.HIDDEN:
		visible = false
		set_process(false)
		return
	visible = true
	set_process(true)
	_arm_l_angle = 0.08
	_arm_r_angle = 0.08
	_lean = 0.0
	_jitter = 0.0
	if new_mode == Mode.CHASE or new_mode == Mode.LUNGE:
		_arm_l_angle = 1.25
		_arm_r_angle = 1.18
		_lean = -0.16
		_jitter = 1.0
	elif new_mode == Mode.IDLE:
		_jitter = 0.2


func _process(delta: float) -> void:
	if mode == Mode.HIDDEN:
		return
	_t += delta
	var t := _t + _seed
	# Reach / sway.
	var target_arm_l := 0.08
	var target_arm_r := 0.08
	if mode == Mode.CHASE or mode == Mode.LUNGE:
		target_arm_l = 1.32 + sin(t * 9.0) * 0.08
		target_arm_r = 1.22 + sin(t * 9.0 + 1.4) * 0.08
	_arm_l_angle = lerpf(_arm_l_angle, target_arm_l, clampf(delta * 5.0, 0.0, 1.0))
	_arm_r_angle = lerpf(_arm_r_angle, target_arm_r, clampf(delta * 5.0, 0.0, 1.0))
	arm_l.rotation.x = _arm_l_angle
	arm_r.rotation.x = _arm_r_angle
	arm_l.rotation.z = 0.0
	arm_r.rotation.z = 0.0

	if mode == Mode.IDLE:
		model.position = Vector3(sin(t * 0.7) * 0.012, sin(t * 1.1) * 0.012, 0.0)
		model.rotation.z = sin(t * 0.55) * 0.035
		model.rotation.x = 0.02
		head_pivot.rotation = Vector3(-0.10 + sin(t * 0.9) * 0.03, sin(t * 0.45) * 0.10, 0.15 + sin(t * 0.8) * 0.06)
		head_pivot.position.y = 1.58 + sin(t * 1.2) * 0.006
	elif mode == Mode.CHASE or mode == Mode.LUNGE:
		var speed := 11.0 if mode == Mode.CHASE else 22.0
		var amp := 0.05 if mode == Mode.CHASE else 0.1
		model.position = Vector3(sin(t * 17.0) * 0.018, 0.04 + absf(sin(t * speed * 0.5)) * amp, 0.0)
		model.rotation.z = sin(t * speed * 0.5) * 0.05
		model.rotation.x = _lean + sin(t * 6.0) * 0.015
		head_pivot.rotation = Vector3(-0.06, sin(t * 8.0) * 0.08 + sin(t * 23.0) * 0.025, 0.2 + sin(t * 15.0) * 0.12)
		head_pivot.position.y = 1.58 + sin(t * speed) * 0.012

	var sway := 0.025 + sin(t * 1.7) * 0.015
	for i in hair_strands.size():
		var s := hair_strands[i]
		var base_z: float = s.get_meta("base_rot_z", 0.0) if s.has_meta("base_rot_z") else 0.0
		if not s.has_meta("base_rot_z"):
			base_z = s.rotation.z
			s.set_meta("base_rot_z", base_z)
		s.rotation.z = base_z + sin(t * (1.2 + (i % 5) * 0.17) + i * 0.7) * sway
