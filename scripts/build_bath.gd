class_name BuildBath
extends RefCounted
## Bathroom: vanity + mirrored medicine cabinet, toilet, washing machine, bathtub with curtain.

const SHADERS := "res://shaders/"
const MIRROR_Z := 1.63
const MIRROR_CENTER_X := -3.36
const CABINET_HINGE_X := -3.66


static func build(w) -> void:
	_vanity_and_cabinet(w)
	_toilet(w)
	_washer(w)
	_bathtub(w)
	_decor(w)
	_light(w)
	_hotspots(w)


static func _vanity_and_cabinet(w) -> void:
	var white = w._mat_color(Color(0.78, 0.80, 0.78), 0.35)
	var white_dark = w._mat_color(Color(0.62, 0.65, 0.63), 0.45)
	var steel = w._mat_color(Color(0.60, 0.63, 0.66), 0.24, 0.9)
	var dark = w._mat_color(Color(0.05, 0.06, 0.07), 0.5)
	var ceramic = w._mat_color(Color(0.84, 0.86, 0.84), 0.18)
	var tile = w._mat_tri("tile_wall.png", 0.95, 0.3, "tile_wall_n.png", Color(0.92, 0.96, 0.95))
	var cx := -3.36

	# --- vanity cabinet (below the mirror, east segment of the north wall)
	w._box("VanityBody", Vector3(cx, 0.45, 1.65), Vector3(0.60, 0.70, 0.48), white, true)
	w._box("VanityToeKick", Vector3(cx, 0.06, 1.60), Vector3(0.56, 0.12, 0.40), dark, false)
	w._box("VanityDoorL", Vector3(cx - 0.15, 0.47, 1.895), Vector3(0.28, 0.6, 0.02), white, false)
	w._box("VanityDoorR", Vector3(cx + 0.15, 0.47, 1.895), Vector3(0.28, 0.6, 0.02), white, false)
	w._box("VanityHandleL", Vector3(cx - 0.04, 0.6, 1.915), Vector3(0.02, 0.1, 0.022), steel, false)
	w._box("VanityHandleR", Vector3(cx + 0.04, 0.6, 1.915), Vector3(0.02, 0.1, 0.022), steel, false)
	# counter + basin
	w._box("VanityCounter", Vector3(cx, 0.825, 1.67), Vector3(0.64, 0.05, 0.52), ceramic, true)
	w._box("BasinInner", Vector3(cx, 0.853, 1.70), Vector3(0.38, 0.012, 0.28), w._mat_color(Color(0.36, 0.42, 0.42), 0.15, 0.2), false)
	w._box("BasinRimFront", Vector3(cx, 0.856, 1.845), Vector3(0.44, 0.014, 0.03), ceramic, false)
	w._box("BasinRimBack", Vector3(cx, 0.856, 1.555), Vector3(0.44, 0.014, 0.03), ceramic, false)
	for sx in [-0.205, 0.205]:
		w._box("BasinRimSide", Vector3(cx + sx, 0.856, 1.70), Vector3(0.03, 0.014, 0.30), ceramic, false)
	w._cyl("BasinDrain", Vector3(cx, 0.862, 1.70), 0.025, 0.025, 0.008, steel, false, Vector3.ZERO, 12)
	# faucet
	w._cyl("BathFaucetRiser", Vector3(cx, 0.95, 1.50), 0.02, 0.024, 0.20, steel, false, Vector3.ZERO, 14)
	w._cyl("BathFaucetSpout", Vector3(cx, 1.05, 1.585), 0.017, 0.017, 0.20, steel, false, Vector3(PI * 0.5, 0.0, 0.0), 12)
	w._cyl("BathFaucetTip", Vector3(cx, 1.035, 1.685), 0.016, 0.019, 0.045, steel, false, Vector3.ZERO, 12)
	for sx in [-0.11, 0.11]:
		w._cyl("BathFaucetTap", Vector3(cx + sx, 0.90, 1.50), 0.03, 0.026, 0.09, steel, false, Vector3.ZERO, 14)
		w._box("BathFaucetLever", Vector3(cx + sx, 0.965, 1.535), Vector3(0.022, 0.016, 0.09), steel, false, Vector3(0.2, 0.0, 0.0))
	# backsplash tiles
	w._box("BathBacksplash", Vector3(cx, 1.12, 1.418), Vector3(0.66, 0.56, 0.014), tile, false)
	# accessories on the counter
	w._cyl("SoapDispenser", Vector3(cx - 0.22, 0.91, 1.62), 0.028, 0.032, 0.12, w._mat_color(Color(0.36, 0.50, 0.44), 0.3), false, Vector3.ZERO, 14)
	w._cyl("SoapPump", Vector3(cx - 0.22, 0.985, 1.62), 0.009, 0.009, 0.05, steel, false, Vector3.ZERO, 8)
	w._box("SoapPumpHead", Vector3(cx - 0.205, 1.008, 1.62), Vector3(0.055, 0.012, 0.018), steel, false)
	w._cyl("ToothCup", Vector3(cx + 0.21, 0.89, 1.56), 0.035, 0.03, 0.08, w._mat_color(Color(0.70, 0.76, 0.80), 0.3), false, Vector3.ZERO, 14)
	for k in 2:
		w._cyl("Toothbrush", Vector3(cx + 0.195 + k * 0.03, 0.97, 1.56 + k * 0.01), 0.007, 0.007, 0.17, w._mat_color([Color(0.22, 0.5, 0.62), Color(0.75, 0.3, 0.32)][k], 0.4), false, Vector3(0.0, 0.0, 0.12 * (k * 2 - 1)), 6)

	# --- medicine cabinet: body (hollow look), shelf, items — render layer 2
	w._box("MedCabBody", Vector3(cx, 1.83, 1.497), Vector3(0.6, 0.72, 0.17), white_dark, false, Vector3.ZERO, 2)
	w._box("MedCabCavity", Vector3(cx, 1.83, 1.50), Vector3(0.54, 0.66, 0.15), w._mat_color(Color(0.30, 0.33, 0.33), 0.7), false, Vector3.ZERO, 2)
	w._box("MedCabShelf", Vector3(cx, 1.86, 1.50), Vector3(0.54, 0.018, 0.15), w._mat_color(Color(0.56, 0.60, 0.59), 0.4), false, Vector3.ZERO, 2)
	# left half: bandages / boxes; right half: the pill bottle
	w._box("MedBoxA", Vector3(cx - 0.19, 1.905, 1.49), Vector3(0.12, 0.07, 0.05), w._mat_color(Color(0.74, 0.30, 0.26), 0.6), false, Vector3.ZERO, 2)
	w._box("MedBoxB", Vector3(cx - 0.19, 1.905, 1.49), Vector3(0.121, 0.022, 0.052), w._mat_color(Color(0.86, 0.84, 0.78), 0.6), false, Vector3.ZERO, 2)
	w._cyl("MedBottleA", Vector3(cx - 0.04, 1.905, 1.48), 0.022, 0.026, 0.085, w._mat_color(Color(0.42, 0.22, 0.12), 0.3), false, Vector3.ZERO, 12)
	_set_layers(w.get_child(w.get_child_count() - 1), 2)
	w._cyl("MedBottleB", Vector3(cx + 0.12, 1.735, 1.50), 0.03, 0.034, 0.11, w._mat_color(Color(0.30, 0.48, 0.62), 0.3), false, Vector3.ZERO, 12)
	_set_layers(w.get_child(w.get_child_count() - 1), 2)
	# pill bottle (owned by the director; hidden until the cabinet opens)
	var pb := Node3D.new()
	pb.name = "PillBottle"
	pb.position = Vector3(cx - 0.07, 1.932, 1.535)
	w.add_child(pb)
	w.pill_bottle = pb
	var glass = w._mat_color(Color(0.70, 0.42, 0.16), 0.2, 0.05)
	glass.emission_enabled = true
	glass.emission = Color(0.5, 0.28, 0.08)
	glass.emission_energy_multiplier = 0.25
	w._cyl("PillBody", Vector3(0.0, 0.0, 0.0), 0.03, 0.03, 0.085, glass, false, Vector3.ZERO, 16, pb)
	w._cyl("PillLabel", Vector3(0.0, -0.002, 0.0), 0.0308, 0.0308, 0.05, w._mat_color(Color(0.86, 0.84, 0.76), 0.8), false, Vector3.ZERO, 16, pb)
	w._cyl("PillCap", Vector3(0.0, 0.052, 0.0), 0.032, 0.032, 0.022, w._mat_color(Color(0.84, 0.83, 0.78), 0.5), false, Vector3.ZERO, 16, pb)
	# little glow so the bottle reads in the dim cabinet
	var glint: OmniLight3D = w._make_omni(Vector3(cx - 0.07, 1.98, 1.56), Color(1.0, 0.72, 0.40), 0.35, 0.9, false)
	glint.name = "PillGlint"
	# _make_omni parents the light to the world; move it under the bottle so it hides with it.
	glint.get_parent().remove_child(glint)
	pb.add_child(glint)
	glint.position = Vector3(0.0, 0.05, 0.03)
	_set_layers(w.pill_bottle, 2)

	# --- mirrored door on a hinge pivot (render layer 2)
	var dp := Node3D.new()
	dp.name = "MirrorDoorPivot"
	dp.position = Vector3(CABINET_HINGE_X, 0.0, MIRROR_Z - 0.015)
	w.add_child(dp)
	w.mirror_door_pivot = dp
	var dw := 0.60
	var dy0 := 1.47
	var dh := 0.72
	var frame = w._mat_color(Color(0.74, 0.77, 0.76), 0.4)
	w._box("MirrorDoorBack", Vector3(dw * 0.5, dy0 + dh * 0.5, -0.004), Vector3(dw, dh, 0.03), frame, false, Vector3.ZERO, 2, dp)
	for i in 4:
		var top := i == 0
		var bottom := i == 1
		var left := i == 2
		var right := i == 3
		if top or bottom:
			w._box("MirrorDoorEdge", Vector3(dw * 0.5, dy0 + (0.022 if top else dh - 0.022), 0.014), Vector3(dw, 0.044, 0.02), frame, false, Vector3.ZERO, 2, dp)
		else:
			w._box("MirrorDoorEdge", Vector3(0.022 if left else dw - 0.022, dy0 + dh * 0.5, 0.014), Vector3(0.044, dh, 0.02), frame, false, Vector3.ZERO, 2, dp)
	w.mirror_mat = ShaderMaterial.new()
	w.mirror_mat.shader = load(SHADERS + "mirror.gdshader")
	w.mirror_mat.set_shader_parameter("ghost", 0.0)
	w.mirror_mat.set_shader_parameter("dirt", 0.55)
	w._quad("MirrorGlass", Vector3(dw * 0.5, dy0 + dh * 0.5, 0.015), Vector2(dw - 0.08, dh - 0.08), w.mirror_mat, Vector3.ZERO, dp, 2, false)
	# handle on the free edge of the door
	w._cyl("MirrorDoorKnob", Vector3(dw - 0.045, dy0 + 0.2, 0.036), 0.012, 0.016, 0.04, steel, false, Vector3(PI * 0.5, 0.0, 0.0), 12, dp)
	w._sphere("MirrorDoorKnobCap", Vector3(dw - 0.045, dy0 + 0.2, 0.06), 0.02, steel, Vector3.ONE, dp)
	# Everything on the door (including the knobs) is layer 2, hidden from the mirror camera.
	_set_layers(dp, 2)

	# Faint carved hint in the mirror glass that only appears during the scare (Label3D).
	w.mirror_message = w._label("MirrorMessage", Vector3(0.0, 0.0, 0.0), "НЕ СМОТРИ", w.FONT_UI, 96, Color(0.85, 0.13, 0.10), 0.0016, Vector3.ZERO, dp)
	w.mirror_message.visible = false
	w.mirror_message.shaded = false
	w.mirror_message.position = Vector3(dw * 0.5, dy0 + dh * 0.5, 0.024)
	w.mirror_message.modulate = Color(0.80, 0.10, 0.08, 0.82)


static func _set_layers(node: Node, layers: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layers
	for c in node.get_children():
		_set_layers(c, layers)


static func _toilet(w) -> void:
	var ceramic = w._mat_color(Color(0.82, 0.84, 0.82), 0.18)
	var seat = w._mat_color(Color(0.74, 0.76, 0.74), 0.35)
	var steel = w._mat_color(Color(0.60, 0.63, 0.66), 0.24, 0.9)
	var tz := 2.52
	# tank
	w._box("ToiletTank", Vector3(-5.46, 0.72, tz), Vector3(0.20, 0.42, 0.44), ceramic, false)
	w._box("ToiletTankLid", Vector3(-5.46, 0.94, tz), Vector3(0.23, 0.04, 0.47), ceramic, false)
	w._cyl("ToiletFlushBtn", Vector3(-5.46, 0.965, tz + 0.12), 0.03, 0.03, 0.012, steel, false, Vector3.ZERO, 14)
	# pedestal + bowl
	w._cyl("ToiletPedestal", Vector3(-5.24, 0.2, tz), 0.15, 0.19, 0.4, ceramic, false, Vector3.ZERO, 16)
	w._sphere("ToiletBowl", Vector3(-5.16, 0.36, tz), 0.5, ceramic, Vector3(0.62, 0.46, 0.62))
	w._cyl("ToiletSeat", Vector3(-5.14, 0.455, tz), 0.215, 0.215, 0.035, seat, false, Vector3.ZERO, 22)
	# raised lid leaning on the tank
	w._cyl("ToiletLid", Vector3(-5.37, 0.66, tz), 0.21, 0.21, 0.03, seat, false, Vector3(0.0, 0.0, 1.42), 22)
	w._box("ToiletHinge", Vector3(-5.34, 0.48, tz), Vector3(0.06, 0.05, 0.2), seat, false)
	# toilet paper roll holder on the tank side
	w._box("TPHolder", Vector3(-5.58, 0.62, tz - 0.34), Vector3(0.03, 0.08, 0.04), steel, false)
	w._cyl("TPRoll", Vector3(-5.50, 0.62, tz - 0.34), 0.055, 0.055, 0.10, w._mat_color(Color(0.86, 0.85, 0.80), 0.9), false, Vector3(PI * 0.5, 0.0, 0.0), 18)
	w._collider(Vector3(-5.25, 0.45, tz), Vector3(0.62, 0.9, 0.56))


static func _washer(w) -> void:
	var body = w._mat_color(Color(0.78, 0.80, 0.79), 0.35, 0.1)
	var panel = w._mat_color(Color(0.62, 0.65, 0.65), 0.4)
	var dark = w._mat_color(Color(0.05, 0.06, 0.07), 0.3)
	var steel = w._mat_color(Color(0.58, 0.61, 0.64), 0.25, 0.9)
	var wz := 3.22
	var wx := -5.27
	var h := 0.86
	w._box("WasherBody", Vector3(wx, h * 0.5 + 0.02, wz), Vector3(0.60, h, 0.60), body, true)
	w._box("WasherTop", Vector3(wx, h + 0.03, wz), Vector3(0.62, 0.03, 0.62), panel, false)
	# control panel strip on the front (+X side)
	w._box("WasherPanel", Vector3(wx + 0.305, 0.79, wz), Vector3(0.012, 0.12, 0.58), panel, false)
	w._cyl("WasherKnob", Vector3(wx + 0.325, 0.79, wz - 0.17), 0.036, 0.04, 0.035, dark, false, Vector3(0.0, 0.0, PI * 0.5), 16)
	w._box("WasherDispenser", Vector3(wx + 0.314, 0.79, wz + 0.15), Vector3(0.008, 0.07, 0.2), w._mat_color(Color(0.2, 0.22, 0.23), 0.5), false)
	var led_mat = w._mat_glow(Color(0.2, 0.8, 0.35), Color(0.25, 1.0, 0.4), 2.4, 0.3)
	w._box("WasherLED", Vector3(wx + 0.33, 0.79, wz + 0.03), Vector3(0.008, 0.018, 0.05), led_mat, false)
	# porthole door
	w._cyl("WasherDoorRim", Vector3(wx + 0.31, 0.40, wz), 0.225, 0.225, 0.035, steel, false, Vector3(0.0, 0.0, PI * 0.5), 26)
	w._cyl("WasherDoorGlass", Vector3(wx + 0.33, 0.40, wz), 0.185, 0.185, 0.02, dark, false, Vector3(0.0, 0.0, PI * 0.5), 26)
	# laundry basket on top of the machine
	w._box("Basket", Vector3(wx, h + 0.17, wz), Vector3(0.44, 0.24, 0.44), w._mat_color(Color(0.62, 0.56, 0.44), 0.9), false, Vector3(0.0, 0.1, 0.0))
	w._sphere("BasketClothesA", Vector3(wx - 0.05, h + 0.32, wz + 0.02), 0.5, w._mat_tri("fabric_cream.png", 2.6, 0.96, "fabric_cream_n.png", Color(0.72, 0.70, 0.66)), Vector3(0.35, 0.16, 0.32))
	w._sphere("BasketClothesB", Vector3(wx + 0.08, h + 0.31, wz - 0.05), 0.5, w._mat_tri("fabric_plaid.png", 2.6, 0.96, "fabric_plaid_n.png", Color(0.72, 0.70, 0.66)), Vector3(0.28, 0.15, 0.3))
	# shelf above the machine with detergent bottles
	var wood = w._mat_color(Color(0.42, 0.34, 0.26), 0.7)
	w._box("BathShelf", Vector3(-5.46, 1.62, wz), Vector3(0.24, 0.035, 0.68), wood, false)
	w._box("BathShelfBracketA", Vector3(-5.54, 1.56, wz - 0.24), Vector3(0.12, 0.08, 0.03), wood, false)
	w._box("BathShelfBracketB", Vector3(-5.54, 1.56, wz + 0.24), Vector3(0.12, 0.08, 0.03), wood, false)
	w._box("DetergentA", Vector3(-5.46, 1.74, wz - 0.18), Vector3(0.11, 0.2, 0.16), w._mat_color(Color(0.24, 0.44, 0.66), 0.35), false)
	w._cyl("DetergentACap", Vector3(-5.46, 1.855, wz - 0.18), 0.035, 0.035, 0.035, w._mat_color(Color(0.82, 0.42, 0.16), 0.4), false, Vector3.ZERO, 12)
	w._cyl("DetergentB", Vector3(-5.46, 1.72, wz + 0.08), 0.055, 0.06, 0.16, w._mat_color(Color(0.78, 0.80, 0.74), 0.4), false, Vector3.ZERO, 14)
	w._cyl("DetergentBCap", Vector3(-5.46, 1.815, wz + 0.08), 0.03, 0.03, 0.03, w._mat_color(Color(0.72, 0.22, 0.20), 0.4), false, Vector3.ZERO, 12)


static func _bathtub(w) -> void:
	var enamel = w._mat_color(Color(0.82, 0.85, 0.84), 0.2)
	var steel = w._mat_color(Color(0.60, 0.63, 0.66), 0.24, 0.9)
	var water = w._mat_color(Color(0.035, 0.065, 0.075), 0.05, 0.55)
	var cx := -4.035
	var cz := 3.615
	var length := 1.83
	var width := 0.69
	# outer shell up to the rim
	w._box("TubShell", Vector3(cx, 0.26, cz), Vector3(length, 0.52, width), enamel, false)
	w._box("TubToe", Vector3(cx, 0.03, cz), Vector3(length - 0.2, 0.06, width - 0.14), w._mat_color(Color(0.12, 0.13, 0.14), 0.6), false)
	# water surface just below the rim
	w._quad("TubWater", Vector3(cx, 0.532, cz + 0.01), Vector2(length - 0.18, width - 0.16), water, Vector3(-PI * 0.5, 0.0, 0.0), null, 1, true)
	# rim strips
	w._box("TubRimN", Vector3(cx, 0.545, cz - width * 0.5 + 0.04), Vector3(length, 0.05, 0.08), enamel, false)
	w._box("TubRimS", Vector3(cx, 0.545, cz + width * 0.5 - 0.04), Vector3(length, 0.05, 0.08), enamel, false)
	w._box("TubRimW", Vector3(cx - length * 0.5 + 0.04, 0.545, cz), Vector3(0.08, 0.05, width), enamel, false)
	w._box("TubRimE", Vector3(cx + length * 0.5 - 0.04, 0.545, cz), Vector3(0.08, 0.05, width), enamel, false)
	w._collider(Vector3(cx, 0.29, cz), Vector3(length, 0.58, width))
	# faucet on the west end
	w._cyl("TubFaucetRiser", Vector3(cx - length * 0.5 + 0.1, 0.68, cz), 0.022, 0.026, 0.26, steel, false, Vector3.ZERO, 14)
	w._cyl("TubFaucetSpout", Vector3(cx - length * 0.5 + 0.19, 0.80, cz), 0.02, 0.02, 0.2, steel, false, Vector3(0.0, 0.0, PI * 0.5), 12)
	w._cyl("TubFaucetTip", Vector3(cx - length * 0.5 + 0.28, 0.765, cz), 0.018, 0.022, 0.07, steel, false, Vector3.ZERO, 12)
	for k in 2:
		w._cyl("TubTap", Vector3(cx - length * 0.5 + 0.10, 0.60, cz - 0.10 + k * 0.20), 0.032, 0.028, 0.075, steel, false, Vector3(PI * 0.5, 0.0, 0.0), 14)
	# shampoo bottles on the east rim
	w._cyl("ShampooA", Vector3(cx + length * 0.5 - 0.16, 0.64, cz - 0.24), 0.032, 0.038, 0.15, w._mat_color(Color(0.74, 0.42, 0.50), 0.3), false, Vector3.ZERO, 14)
	w._cyl("ShampooACap", Vector3(cx + length * 0.5 - 0.16, 0.725, cz - 0.24), 0.02, 0.02, 0.025, w._mat_color(Color(0.84, 0.83, 0.78), 0.5), false, Vector3.ZERO, 12)
	w._cyl("ShampooB", Vector3(cx + length * 0.5 - 0.24, 0.625, cz - 0.27), 0.03, 0.036, 0.12, w._mat_color(Color(0.36, 0.60, 0.66), 0.3), false, Vector3.ZERO, 14)
	# shower rod + curtain (gathered mostly to the right, partly drawn)
	w._cyl("ShowerRod", Vector3(cx, 2.02, 3.255), 0.014, 0.014, length, w._mat_color(Color(0.55, 0.58, 0.6), 0.3, 0.85), false, Vector3(0.0, 0.0, PI * 0.5), 10)
	var curtain = w._mat_tri("fabric_cream.png", 1.6, 0.96, "fabric_cream_n.png", Color(0.72, 0.80, 0.80))
	var curtain_root := Node3D.new()
	curtain_root.name = "ShowerCurtain"
	w.add_child(curtain_root)
	var n := 13
	for i in n:
		var f := float(i) / float(n - 1)
		# folds: dense on the right, a thin drawn panel on the left
		var x: float
		if i < 3:
			x = cx - length * 0.5 + 0.08 + i * 0.055
		else:
			x = cx + 0.36 + (i - 3) * 0.062
		var z := 3.255 + sin(i * 1.9) * 0.035
		var cur = curtain_root
		if i >= 3:
			w._box("CurtainFold", Vector3(x, 1.31, z), Vector3(0.07, 1.4, 0.03), curtain, false, Vector3(0.0, 0.0, 0.0), 1, cur)
			cur = curtain_root
		else:
			w._box("CurtainPanelFold", Vector3(x, 1.31, z), Vector3(0.055, 1.4, 0.022), curtain, false, Vector3(0.0, 0.0, 0.0), 1, curtain_root)
	# curtain rings
	for i in n:
		var f2 := float(i) / float(n - 1)
		var x2: float
		if i < 3:
			x2 = cx - length * 0.5 + 0.08 + i * 0.055
		else:
			x2 = cx + 0.36 + (i - 3) * 0.062
		w._sphere("CurtainRing", Vector3(x2, 2.01, 3.255), 0.022, w._mat_color(Color(0.80, 0.80, 0.76), 0.4, 0.6), Vector3(1.0, 1.2, 0.5), curtain_root)


static func _decor(w) -> void:
	var steel = w._mat_color(Color(0.60, 0.63, 0.66), 0.24, 0.9)
	var bath_mat = w._mat_uv("fabric_cream.png", 0.97, Color(0.50, 0.62, 0.60))
	# bath mat
	w._plane("BathMat", Vector3(-4.05, 0.012, 2.62), Vector2(0.86, 0.52), bath_mat, Vector3(-PI * 0.5, 0.0, 0.0))
	w._plane("BathMatBorder", Vector3(-4.05, 0.010, 2.62), Vector2(0.96, 0.62), w._mat_color(Color(0.20, 0.30, 0.30), 0.97), Vector3(-PI * 0.5, 0.0, 0.0))
	# towel bar + towels on the east wall
	w._cyl("TowelBar", Vector3(-3.06, 1.50, 2.30), 0.014, 0.014, 0.62, steel, false, Vector3(PI * 0.5, 0.0, 0.0), 10)
	w._box("TowelCream", Vector3(-3.085, 1.22, 2.18), Vector3(0.045, 0.62, 0.28), w._mat_tri("fabric_cream.png", 2.2, 0.96, "fabric_cream_n.png", Color(0.82, 0.80, 0.74)), false, Vector3(0.0, 0.0, 0.02))
	w._box("TowelRust", Vector3(-3.075, 1.26, 2.44), Vector3(0.04, 0.56, 0.22), w._mat_tri("fabric_rust.png", 2.2, 0.96, "fabric_rust_n.png", Color(0.78, 0.68, 0.62)), false, Vector3(0.0, 0.0, -0.015))
	# trash bin by the toilet
	w._cyl("BathBin", Vector3(-5.34, 0.15, 2.06), 0.115, 0.095, 0.30, w._mat_color(Color(0.36, 0.38, 0.38), 0.5, 0.3), false, Vector3.ZERO, 16)
	# waste bin near the washer (small)
	w._cyl("BathBinB", Vector3(-4.96, 0.11, 3.72), 0.10, 0.085, 0.22, w._mat_color(Color(0.24, 0.32, 0.30), 0.6), false, Vector3.ZERO, 14)
	# floor drain
	w._cyl("FloorDrain", Vector3(-4.55, 0.006, 3.02), 0.06, 0.06, 0.01, steel, false, Vector3.ZERO, 16)
	# light switch inside by the door + vent grille
	w._box("BathSwitch", Vector3(-3.03, 1.25, 1.62), Vector3(0.014, 0.12, 0.08), w._mat_color(Color(0.80, 0.82, 0.80), 0.5), false)
	w._box("BathVent", Vector3(-4.3, 2.575, 2.3), Vector3(0.36, 0.02, 0.36), w._mat_color(Color(0.58, 0.60, 0.58), 0.5), false)


static func _light(w) -> void:
	var steel = w._mat_color(Color(0.55, 0.58, 0.6), 0.3, 0.85)
	# ceiling fixture — cold fluorescent-ish
	w._cyl("BathLampBase", Vector3(-4.3, 2.56, 2.7), 0.26, 0.26, 0.05, steel, false, Vector3.ZERO, 24)
	var glow = w._mat_glow(Color(0.86, 0.95, 1.0), Color(0.72, 0.90, 1.0), 4.2, 0.4)
	w._cyl("BathLampDiffuser", Vector3(-4.3, 2.52, 2.7), 0.22, 0.24, 0.045, glow, false, Vector3.ZERO, 24)
	var bath_light: OmniLight3D = w._make_omni(Vector3(-4.3, 2.36, 2.7), Color(0.80, 0.92, 1.0), 1.9, 5.6, true)
	w._register_light("bath", [bath_light], [glow], [4.2], [1.9], true, 0.13)

	# small warm cosmetic light over the mirror (hidden from the mirror itself is not needed)
	var strip = w._mat_glow(Color(1.0, 0.92, 0.80), Color(1.0, 0.80, 0.56), 2.6, 0.4)
	w._box("MirrorLight", Vector3(-3.36, 2.265, 1.70), Vector3(0.42, 0.035, 0.07), strip, false, Vector3.ZERO, 2)
	var mirror_light: SpotLight3D = w._make_spot(Vector3(-3.36, 2.23, 1.78), Vector3(-90.0, 0.0, 0.0), Color(1.0, 0.84, 0.64), 1.15, 2.4, 62.0, false)
	w._register_light("mirror_light", [mirror_light], [strip], [2.6], [1.15], true, 0.06)


static func _hotspots(w) -> void:
	w._add_hotspot("mirror_cabinet", Vector3(-3.36, 1.83, 1.60), Vector3(0.70, 0.82, 0.2), "Зеркальный шкафчик")
	w._add_hotspot("pill", Vector3(-3.43, 1.95, 1.52), Vector3(0.2, 0.2, 0.2), "Принять таблетку", false)
