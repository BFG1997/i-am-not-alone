class_name WorldBase
extends Node3D
## Shared building blocks for the apartment: nodes, cached materials, lights, mirror rig.

signal interact_requested(id: String)

const T := 0.16
const HALL_MIN_X := -5.6
const HALL_MAX_X := -2.4
const HALL_MIN_Z := -1.25
const HALL_MAX_Z := 1.25
const HALL_H := 2.7
const BATH_MIN_X := -5.6
const BATH_MAX_X := -3.0
const BATH_MIN_Z := 1.41
const BATH_MAX_Z := 4.0
const BATH_H := 2.6
const LIV_MIN_X := -2.24
const LIV_MAX_X := 4.70
const LIV_MIN_Z := -2.90
const LIV_MAX_Z := 2.90
const LIV_H := 2.8
const MIRROR_Z := 1.63
const TEX := "res://assets/textures/"
const FONT_PIXEL := "res://assets/fonts/PressStart2P.ttf"
const FONT_HAND := "res://assets/fonts/Caveat.ttf"
const FONT_UI := "res://assets/fonts/Oswald.ttf"

var hotspots: Dictionary = {}
var lights: Dictionary = {}
var mat_cache: Dictionary = {}
var player: Player = null
var time := 0.0
var rng := RandomNumberGenerator.new()

# Nodes referenced by the director (main.gd).
var front_door_pivot: Node3D
var front_blocker: CollisionShape3D
var bath_door_pivot: Node3D
var mirror_door_pivot: Node3D
var mirror_message: Label3D
var pill_bottle: Node3D
var meal_plate: Node3D
var meal_food: Node3D
var meal_spoon: Node3D
var note_table: Node3D
var microwave_label: Label3D
var apparition: Apparition
var tv_mat: ShaderMaterial
var window_mat: ShaderMaterial
var mirror_mat: ShaderMaterial
var mirror_vp: SubViewport
var mirror_cam: Camera3D
var mobile_screen_mat: StandardMaterial3D
var clock_label: Label3D
var tv_light: OmniLight3D

var bath_door_open := false
var mirror_door_open := false
var mirror_allowed := true
var env: Environment

var _lightning := 0.0
var _lightning_timer := 6.0
var _tv_power := 0.0
var _tv_figure := 0.0
var _tv_glitch := 0.0
var _next_phase := 0.0


func _ready() -> void:
	rng.seed = 4041998
	_setup_environment()
	_build_apartment()
	_setup_mirror_rig()
	apparition = Apparition.new()
	apparition.name = "Apparition"
	add_child(apparition)
	apparition.set_mode(Apparition.Mode.HIDDEN)


func _process(delta: float) -> void:
	time += delta
	_update_lights(delta)
	_update_lightning(delta)
	_update_mirror(delta)


func set_player(p: Player) -> void:
	player = p


# ------------------------------------------------------------------ environment
func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.015, 0.024)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.38, 0.52)
	env.ambient_light_energy = 0.22
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.85
	env.glow_bloom = 0.06
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.12, 0.16)
	env.fog_light_energy = 0.35
	env.fog_density = 0.008
	env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.013
	env.volumetric_fog_albedo = Color(0.72, 0.78, 0.86)
	env.volumetric_fog_emission = Color(0.02, 0.024, 0.032)
	env.volumetric_fog_emission_energy = 0.25
	env.volumetric_fog_length = 26.0
	env.volumetric_fog_detail_spread = 2.2
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_ambient_inject = 0.15
	env.ssao_enabled = true
	env.ssao_radius = 1.1
	env.ssao_intensity = 2.0
	env.ssao_power = 1.4
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 0.94
	env.adjustment_brightness = 1.0
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)


# ------------------------------------------------------------------ materials
func _mat_color(color: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var key := "c:%s:%.2f:%.2f" % [color.to_html(true), rough, metal]
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	mat_cache[key] = m
	return m


## World-space triplanar textured material — ideal for boxes of any size.
func _mat_tri(tex_name: String, scale := 0.6, rough := 0.85, normal_name := "", tint := Color.WHITE, metal := 0.0) -> StandardMaterial3D:
	var key := "t:%s:%.2f:%.2f:%s:%s:%.2f" % [tex_name, scale, rough, normal_name, tint.to_html(true), metal]
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + tex_name)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.uv1_triplanar_sharpness = 2.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if normal_name != "":
		m.normal_enabled = true
		m.normal_texture = load(TEX + normal_name)
		m.normal_scale = 1.0
	mat_cache[key] = m
	return m


## Standard UV-mapped material for posters, notes, screens, rugs.
func _mat_uv(tex_name: String, rough := 0.92, tint := Color.WHITE, alpha := false, emission_energy := 0.0, double_sided := false) -> StandardMaterial3D:
	var key := "u:%s:%.2f:%s:%s:%.2f:%s" % [tex_name, rough, tint.to_html(true), str(alpha), emission_energy, str(double_sided)]
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load(TEX + tex_name)
	m.albedo_texture = tex
	m.albedo_color = tint
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = emission_energy
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_cache[key] = m
	return m


## Unique emissive material owned by a light entry (so it can flicker independently).
func _mat_glow(base: Color, emission: Color, energy: float, rough := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.roughness = rough
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	return m


# ------------------------------------------------------------------ mesh helpers
func _box(node_name: String, pos: Vector3, size: Vector3, mat: Material, collide := true, rot := Vector3.ZERO, layers := 1, parent: Node = null, shadow := true) -> Node3D:
	var root: Node3D
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		root = sb
	else:
		root = Node3D.new()
	root.name = node_name
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.layers = layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		root.add_child(cs)
	root.position = pos
	root.rotation = rot
	if parent != null:
		parent.add_child(root)
	else:
		add_child(root)
	return root


func _cyl(node_name: String, pos: Vector3, rt: float, rb: float, h: float, mat: Material, collide := false, rot := Vector3.ZERO, segments := 16, parent: Node = null, shadow := true) -> Node3D:
	var root: Node3D
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		root = sb
	else:
		root = Node3D.new()
	root.name = node_name
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = segments
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = maxf(rt, rb)
		sh.height = h
		cs.shape = sh
		root.add_child(cs)
	root.position = pos
	root.rotation = rot
	if parent != null:
		parent.add_child(root)
	else:
		add_child(root)
	return root


func _sphere(node_name: String, pos: Vector3, radius: float, mat: Material, scale := Vector3.ONE, parent: Node = null, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent != null:
		parent.add_child(mi)
	else:
		add_child(mi)
	return mi


## Flat quad in the XY plane facing +Z (texture upright when viewed from +Z).
func _quad(node_name: String, pos: Vector3, size: Vector2, mat: Material, rot := Vector3.ZERO, parent: Node = null, layers := 1, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.layers = layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent != null:
		parent.add_child(mi)
	else:
		add_child(mi)
	return mi


## Alias kept for readability at call sites that place posters and notes.
func _plane(node_name: String, pos: Vector3, size: Vector2, mat: Material, rot := Vector3.ZERO, parent: Node = null, shadow := false, layers := 1) -> MeshInstance3D:
	return _quad(node_name, pos, size, mat, rot, parent, layers, shadow)


## Invisible collision box (furniture that is drawn from several primitives).
func _collider(pos: Vector3, size: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = "Collider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	add_child(sb)
	return sb


func _label(node_name: String, pos: Vector3, text: String, font_path: String, font_size: int, color: Color, pixel_size: float, rot := Vector3.ZERO, parent: Node = null) -> Label3D:
	var l := Label3D.new()
	l.name = node_name
	l.text = text
	l.font = load(font_path)
	l.font_size = font_size
	l.pixel_size = pixel_size
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation = rot
	if parent != null:
		parent.add_child(l)
	else:
		add_child(l)
	return l


## GDScript pseudo-random helper so layout is deterministic yet varied.
func _rnd(a: float, b: float) -> float:
	return rng.randf_range(a, b)


# ------------------------------------------------------------------ hotspots
func _add_hotspot(id: String, center: Vector3, size: Vector3, prompt: String, enabled := true) -> Interactable:
	var hs := Interactable.new()
	hs.setup(id, size, prompt, _on_hotspot_used)
	hs.position = center
	hs.enabled = enabled
	add_child(hs)
	hotspots[id] = hs
	return hs


func _on_hotspot_used(id: String) -> void:
	interact_requested.emit(id)


func set_hotspot(id: String, prompt: String, enabled := true) -> void:
	if hotspots.has(id):
		var hs: Interactable = hotspots[id]
		hs.set_prompt(prompt)
		hs.enabled = enabled


func disable_all_hotspots() -> void:
	for id in hotspots.keys():
		(hotspots[id] as Interactable).enabled = false


# ------------------------------------------------------------------ lights
func _make_omni(pos: Vector3, color: Color, energy: float, light_range: float, shadows: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.1
	l.light_specular = 0.5
	l.shadow_enabled = shadows
	l.shadow_bias = 0.06
	l.shadow_normal_bias = 1.2
	add_child(l)
	return l


func _make_spot(pos: Vector3, rot_deg: Vector3, color: Color, energy: float, light_range: float, angle_deg: float, shadows: bool) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = pos
	l.rotation_degrees = rot_deg
	l.light_color = color
	l.light_energy = energy
	l.spot_range = light_range
	l.spot_angle = angle_deg
	l.spot_attenuation = 1.0
	l.spot_angle_attenuation = 1.3
	l.light_specular = 0.5
	l.shadow_enabled = shadows
	l.shadow_bias = 0.06
	add_child(l)
	return l


func _register_light(light_name: String, light_nodes: Array, mats: Array, mat_emissions: Array, base_energies: Array, start_on := true, flicker := 0.0) -> void:
	lights[light_name] = {
		"lights": light_nodes, "base": base_energies, "mats": mats, "mat_base": mat_emissions,
		"on": start_on, "flicker": flicker, "kick": 0.0, "kick_amp": 0.0,
		"phase": _next_phase, "speed": 19.0 + fmod(_next_phase * 3.7, 9.0),
	}
	_next_phase += 1.73


func _update_lights(delta: float) -> void:
	for key in lights.keys():
		var e: Dictionary = lights[key]
		if e["kick"] > 0.0:
			e["kick"] = maxf(0.0, e["kick"] - delta)
		var on: bool = e["on"]
		var fac := 0.0
		if on:
			var f: float = e["flicker"]
			if e["kick"] > 0.0:
				f = maxf(f, e["kick_amp"])
			var sp: float = e["speed"]
			var ph: float = e["phase"]
			var n := 0.5 + 0.5 * sin(time * sp + ph) * sin(time * sp * 2.31 + ph * 1.7)
			var dropout := 1.0 if sin(time * sp * 0.27 + ph * 2.2) > 0.955 else 0.4
			fac = clampf(1.0 - f * n * dropout * 1.35, 0.06, 1.0)
		var lnodes: Array = e["lights"]
		var bases: Array = e["base"]
		for i in lnodes.size():
			var l: Light3D = lnodes[i]
			l.visible = on
			if on:
				l.light_energy = float(bases[i]) * fac
		var emats: Array = e["mats"]
		var mbases: Array = e["mat_base"]
		for i in emats.size():
			var m: StandardMaterial3D = emats[i]
			m.emission_energy_multiplier = maxf(0.02, float(mbases[i]) * fac) if on else 0.02


func set_light(light_name: String, on: bool) -> void:
	if lights.has(light_name):
		lights[light_name]["on"] = on


func set_all_apartment_lights(on: bool) -> void:
	for key in lights.keys():
		if key in ["corridor", "tv", "window_glow"]:
			continue
		lights[key]["on"] = on


func kick_flicker(names: Array, duration: float, amp: float) -> void:
	for key in names:
		if lights.has(key):
			lights[key]["kick"] = duration
			lights[key]["kick_amp"] = amp


func set_light_flicker(light_name: String, flicker: float) -> void:
	if lights.has(light_name):
		lights[light_name]["flicker"] = flicker


# ------------------------------------------------------------------ TV / doors / props
func set_tv(power: float, figure := 0.0, glitch := 0.0) -> void:
	_tv_power = clampf(power, 0.0, 1.0)
	_tv_figure = clampf(figure, 0.0, 1.0)
	_tv_glitch = clampf(glitch, 0.0, 1.0)
	if tv_mat != null:
		tv_mat.set_shader_parameter("power", _tv_power)
		tv_mat.set_shader_parameter("figure", _tv_figure)
		tv_mat.set_shader_parameter("glitch", _tv_glitch)
	set_light("tv", _tv_power > 0.02)
	if lights.has("tv"):
		lights["tv"]["flicker"] = 0.25 + 0.35 * _tv_glitch


func animate_front_door(open: bool, duration: float) -> Tween:
	if front_door_pivot == null:
		return null
	var target := deg_to_rad(78.0) if open else 0.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(front_door_pivot, "rotation:y", target, duration)
	return tw


func animate_bath_door(open: bool, duration: float) -> Tween:
	if bath_door_pivot == null:
		return null
	bath_door_open = open
	var target := deg_to_rad(-86.0) if open else 0.0
	Sound.play("door_creak", -10.0, 1.25 if open else 1.05)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(bath_door_pivot, "rotation:y", target, duration)
	return tw


func animate_mirror_door(open: bool, duration: float) -> Tween:
	if mirror_door_pivot == null:
		return null
	mirror_door_open = open
	var target := deg_to_rad(-112.0) if open else 0.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(mirror_door_pivot, "rotation:y", target, duration)
	return tw


func set_mirror_ghost(amount: float) -> void:
	if mirror_mat != null:
		mirror_mat.set_shader_parameter("ghost", clampf(amount, 0.0, 1.0))


func set_world_node_visible(node: Node3D, v: bool) -> void:
	if node != null:
		node.visible = v


func set_microwave_time(text: String) -> void:
	if microwave_label != null:
		microwave_label.text = text


# ------------------------------------------------------------------ lightning + mirror
func _update_lightning(delta: float) -> void:
	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_lightning_timer = rng.randf_range(10.0, 22.0)
		_lightning = 1.0
	var pulse := 0.0
	if _lightning > 0.0:
		_lightning = maxf(0.0, _lightning - delta * 3.0)
		pulse = _lightning * (0.40 + 0.60 * absf(sin(time * 67.0))) * 0.85
	if window_mat != null:
		window_mat.set_shader_parameter("flash", pulse)


func _setup_mirror_rig() -> void:
	mirror_vp = SubViewport.new()
	mirror_vp.name = "MirrorViewport"
	mirror_vp.size = Vector2i(512, 560)
	mirror_vp.msaa_3d = Viewport.MSAA_2X
	mirror_vp.own_world_3d = false
	mirror_vp.transparent_bg = false
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror_vp.positional_shadow_atlas_size = 1024
	mirror_vp.gui_disable_input = true
	add_child(mirror_vp)
	mirror_cam = Camera3D.new()
	mirror_cam.name = "MirrorCamera"
	mirror_cam.cull_mask = 1
	mirror_cam.near = 0.06
	mirror_cam.far = 40.0
	mirror_cam.fov = 71.0
	mirror_cam.current = true
	mirror_vp.add_child(mirror_cam)
	mirror_vp.world_3d = get_viewport().find_world_3d()
	if mirror_mat != null:
		mirror_mat.set_shader_parameter("mirror_tex", mirror_vp.get_texture())


func _update_mirror(_delta: float) -> void:
	if mirror_vp == null or player == null or player.camera == null:
		return
	var mirror_center := get_mirror_center()
	var near := player.global_position.distance_to(mirror_center) < 5.8
	var should := mirror_allowed and bath_door_open and near
	var mode := SubViewport.UPDATE_ALWAYS if should else SubViewport.UPDATE_DISABLED
	if mirror_vp.render_target_update_mode != mode:
		mirror_vp.render_target_update_mode = mode
	if not should:
		return
	var cam := player.camera
	var c := cam.global_transform
	var origin := Vector3(c.origin.x, c.origin.y, 2.0 * MIRROR_Z - c.origin.z)
	var fwd := -c.basis.z
	var up := c.basis.y
	var fref := Vector3(fwd.x, fwd.y, -fwd.z)
	var uref := Vector3(up.x, up.y, -up.z)
	mirror_cam.global_transform = Transform3D(Basis.looking_at(fref, uref), origin)
	mirror_cam.fov = cam.fov


# ------------------------------------------------------------------ layout
func _build_apartment() -> void:
	BuildShell.build(self)
	BuildHall.build(self)
	BuildKitchen.build(self)
	BuildLiving.build(self)
	BuildBath.build(self)


func get_mirror_center() -> Vector3:
	return Vector3(-3.36, 1.62, MIRROR_Z)


func get_player_start() -> Vector3:
	return Vector3(-4.55, 0.02, 0.05)


func show_eaten() -> void:
	if meal_food != null:
		meal_food.visible = false
	if meal_spoon != null:
		meal_spoon.visible = true


func reset_meal() -> void:
	if meal_plate != null:
		meal_plate.visible = false
	if meal_food != null:
		meal_food.visible = true
	if meal_spoon != null:
		meal_spoon.visible = false
	if note_table != null:
		note_table.visible = false
