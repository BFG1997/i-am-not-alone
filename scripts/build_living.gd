class_name BuildLiving
extends RefCounted
## Living room / studio: kotatsu table, TV, bed, desk, bookshelf, window, posters, dust.

const SHADERS := "res://shaders/"


static func build(w) -> void:
	_floor_rug(w)
	_table(w)
	_tv(w)
	_bed(w)
	_window(w)
	_desk(w)
	_bookshelf(w)
	_posters(w)
	_boxes(w)
	_lights(w)
	_dust(w)
	_hotspots(w)


static func _floor_rug(w) -> void:
	w._plane("Rug", Vector3(0.55, 0.012, 1.32), Vector2(3.3, 2.45), w._mat_uv("rug.png", 0.98), Vector3(-PI * 0.5, 0.0, 0.0))


static func _table(w) -> void:
	var wood = w._mat_tri("wood_table.png", 1.05, 0.5, "wood_table_n.png", Color(0.92, 0.82, 0.72))
	var wood_edge = w._mat_tri("wood_table.png", 1.05, 0.55, "wood_table_n.png", Color(0.70, 0.60, 0.52))
	var rust = w._mat_tri("fabric_rust.png", 2.6, 0.95, "fabric_rust_n.png")
	var plaid = w._mat_tri("fabric_plaid.png", 2.6, 0.95, "fabric_plaid_n.png")
	var cream = w._mat_tri("fabric_cream.png", 2.6, 0.95, "fabric_cream_n.png")
	var tx := 0.55
	var tz := 1.26
	# Low table.
	w._box("TableTop", Vector3(tx, 0.365, tz), Vector3(1.18, 0.05, 0.80), wood, true)
	w._box("TableApron", Vector3(tx, 0.325, tz), Vector3(1.02, 0.05, 0.64), wood_edge, false)
	for lx in [-0.50, 0.50]:
		for lz in [-0.32, 0.32]:
			w._box("TableLeg", Vector3(tx + lx, 0.17, tz + lz), Vector3(0.055, 0.34, 0.055), wood_edge, false)
	# Cushions around the table.
	w._box("ZabutonW", Vector3(tx - 0.82, 0.035, tz), Vector3(0.52, 0.07, 0.52), rust, false, Vector3(0.0, 0.12, 0.0))
	w._box("ZabutonE", Vector3(tx + 0.84, 0.035, tz + 0.05), Vector3(0.52, 0.07, 0.52), plaid, false, Vector3(0.0, -0.08, 0.0))
	w._box("ZabutonS", Vector3(tx + 0.04, 0.035, tz + 0.78), Vector3(0.54, 0.07, 0.52), cream, false, Vector3(0.0, 0.05, 0.0))
	w._box("ZabutonN", Vector3(tx - 0.06, 0.035, tz - 0.76), Vector3(0.54, 0.07, 0.52), plaid, false, Vector3(0.0, -0.15, 0.0))
	# Things on the table.
	w._cyl("TableCup", Vector3(tx - 0.34, 0.435, tz - 0.14), 0.04, 0.034, 0.09, w._mat_color(Color(0.80, 0.78, 0.70), 0.3), false, Vector3.ZERO, 16)
	w._cyl("TableTea", Vector3(tx - 0.34, 0.466, tz - 0.14), 0.036, 0.036, 0.004, w._mat_color(Color(0.35, 0.24, 0.10), 0.2), false, Vector3.ZERO, 14)
	w._box("TableRemote", Vector3(tx + 0.33, 0.398, tz + 0.16), Vector3(0.05, 0.02, 0.17), w._mat_color(Color(0.06, 0.06, 0.065), 0.5), false, Vector3(0.0, 0.5, 0.0))
	for i in 4:
		w._box("RemoteBtn", Vector3(tx + 0.33, 0.409, tz + 0.16), Vector3(0.03, 0.004, 0.018), w._mat_color(Color(0.24, 0.24, 0.25), 0.5), false, Vector3(0.0, 0.5, 0.0 + i * 0.0))
	w._box("TableTissueBox", Vector3(tx - 0.38, 0.435, tz + 0.20), Vector3(0.22, 0.09, 0.11), w._mat_color(Color(0.62, 0.66, 0.62), 0.85), false, Vector3(0.0, -0.25, 0.0))
	w._box("TableTissue", Vector3(tx - 0.38, 0.495, tz + 0.20), Vector3(0.07, 0.05, 0.02), w._mat_color(Color(0.88, 0.88, 0.84), 0.95), false, Vector3(0.0, -0.25, 0.0))
	w._cyl("TableSalt", Vector3(tx + 0.42, 0.42, tz - 0.18), 0.022, 0.026, 0.06, w._mat_color(Color(0.86, 0.84, 0.78), 0.3), false, Vector3.ZERO, 12)
	# A pair of chopsticks resting on a small holder.
	w._box("ChopstickRest", Vector3(tx + 0.10, 0.40, tz + 0.22), Vector3(0.08, 0.02, 0.03), w._mat_color(Color(0.72, 0.68, 0.58), 0.4), false)
	for k in 2:
		w._cyl("Chopstick", Vector3(tx + 0.10, 0.415 + k * 0.008, tz + 0.205 + k * 0.03), 0.005, 0.007, 0.24, wood_edge, false, Vector3(0.0, 0.0, PI * 0.5), 6)

	# Meal: hidden until the microwave is done.
	var plate := Node3D.new()
	plate.name = "MealPlate"
	plate.position = Vector3(tx + 0.16, 0.392, tz + 0.02)
	w.add_child(plate)
	w.meal_plate = plate
	w._cyl("PlateDish", Vector3(0.0, 0.008, 0.0), 0.145, 0.105, 0.018, w._mat_color(Color(0.84, 0.83, 0.78), 0.22), false, Vector3.ZERO, 26, plate)
	w._cyl("PlateRim", Vector3(0.0, 0.012, 0.0), 0.13, 0.12, 0.006, w._mat_color(Color(0.62, 0.64, 0.70), 0.2), false, Vector3.ZERO, 26, plate)
	var food := Node3D.new()
	food.name = "MealFood"
	plate.add_child(food)
	w.meal_food = food
	w._sphere("OmeletteRice", Vector3(0.0, 0.045, 0.0), 0.085, w._mat_color(Color(0.93, 0.74, 0.30), 0.55), Vector3(1.15, 0.62, 0.82), food)
	var ketchup = w._mat_color(Color(0.62, 0.10, 0.07), 0.25)
	w._box("KetchupA", Vector3(0.0, 0.094, -0.012), Vector3(0.11, 0.008, 0.016), ketchup, false, Vector3(0.0, 0.35, 0.0), 1, food)
	w._box("KetchupB", Vector3(0.0, 0.095, 0.012), Vector3(0.11, 0.008, 0.016), ketchup, false, Vector3(0.0, -0.35, 0.0), 1, food)
	w._sphere("Parsley", Vector3(0.06, 0.07, 0.05), 0.02, w._mat_color(Color(0.18, 0.36, 0.14), 0.8), Vector3(1.2, 0.5, 1.0), food)
	# A can of soda next to the plate.
	var can = w._mat_color(Color(0.72, 0.16, 0.12), 0.3, 0.6)
	w._cyl("SodaCan", Vector3(tx + 0.44, 0.455, tz + 0.08), 0.031, 0.031, 0.115, can, false, Vector3.ZERO, 16)
	w._cyl("SodaCanTop", Vector3(tx + 0.44, 0.515, tz + 0.08), 0.027, 0.027, 0.006, w._mat_color(Color(0.7, 0.7, 0.72), 0.25, 0.9), false, Vector3.ZERO, 16)
	var spoon := Node3D.new()
	spoon.name = "MealSpoon"
	spoon.position = Vector3(0.19, 0.02, 0.09)
	spoon.rotation.y = 0.6
	plate.add_child(spoon)
	w.meal_spoon = spoon
	w._box("SpoonHandle", Vector3(0.0, 0.0, 0.0), Vector3(0.014, 0.006, 0.15), w._mat_color(Color(0.68, 0.68, 0.70), 0.22, 0.9), false, Vector3.ZERO, 1, spoon)
	w._sphere("SpoonBowl", Vector3(0.0, 0.0, -0.085), 0.028, w._mat_color(Color(0.68, 0.68, 0.70), 0.22, 0.9), Vector3(1.0, 0.25, 1.35), spoon)
	plate.visible = false

	# Note that appears on the table after dinner.
	var note := Node3D.new()
	note.name = "NoteTable"
	note.position = Vector3(tx - 0.14, 0.415, tz + 0.02)
	note.rotation.y = 0.28
	w.add_child(note)
	w.note_table = note
	w._quad("NoteTablePaper", Vector3.ZERO, Vector2(0.30, 0.40), w._mat_uv("note_table.png", 0.95, Color(0.92, 0.90, 0.84), false, 0.0, true), Vector3(-PI * 0.5, 0.0, 0.0), note, 1, true)
	note.visible = false


static func _tv(w) -> void:
	var dark = w._mat_color(Color(0.075, 0.07, 0.068), 0.55)
	var darker = w._mat_color(Color(0.035, 0.034, 0.036), 0.5)
	var wood = w._mat_tri("wood_table.png", 1.1, 0.55, "wood_table_n.png", Color(0.72, 0.64, 0.56))
	var steel = w._mat_color(Color(0.55, 0.57, 0.6), 0.28, 0.9)
	var tx := 1.35
	var tz := 2.68
	# Stand.
	w._box("TVStandTop", Vector3(tx, 0.49, tz), Vector3(1.55, 0.05, 0.44), wood, true)
	w._box("TVStandShelf", Vector3(tx, 0.22, tz + 0.02), Vector3(1.42, 0.035, 0.38), wood, false)
	for sx in [-0.72, 0.72]:
		for sz in [-0.17, 0.17]:
			w._box("TVStandLeg", Vector3(tx + sx, 0.26, tz + sz), Vector3(0.055, 0.46, 0.055), wood, false)
	# VHS deck on the shelf.
	w._box("VHSDeck", Vector3(tx - 0.32, 0.275, tz + 0.02), Vector3(0.42, 0.09, 0.32), darker, false)
	w._box("VHSDeckSlot", Vector3(tx - 0.32, 0.295, tz - 0.142), Vector3(0.2, 0.025, 0.008), w._mat_color(Color(0.015, 0.015, 0.018), 0.3), false)
	var deck_led = w._mat_glow(Color(0.8, 0.2, 0.15), Color(1.0, 0.22, 0.12), 2.2, 0.4)
	w._box("VHSDeckLED", Vector3(tx - 0.15, 0.28, tz - 0.143), Vector3(0.022, 0.012, 0.006), deck_led, false)
	for k in 3:
		w._box("VHSTapeSpine", Vector3(tx + 0.25 + k * 0.045, 0.335, tz + 0.02), Vector3(0.035, 0.19, 0.11), w._mat_color([Color(0.12, 0.12, 0.14), Color(0.2, 0.16, 0.12), Color(0.1, 0.13, 0.12)][k], 0.7), false, Vector3(0.0, 0.0, 0.05 * (k - 1)))
	# Cassette label lying on the stand top.
	w._quad("VHSLabel", Vector3(tx + 0.58, 0.518, tz - 0.02), Vector2(0.20, 0.11), w._mat_uv("vhs_label.png", 0.85, Color(0.9, 0.9, 0.88)), Vector3(-PI * 0.5, 0.0, 0.25), null, 1, true)

	# CRT television.
	w._box("TVBody", Vector3(tx, 0.87, tz + 0.02), Vector3(0.88, 0.68, 0.46), dark, true)
	w._box("TVBack", Vector3(tx, 0.87, tz + 0.3), Vector3(0.66, 0.52, 0.18), darker, false)
	w._box("TVBezelTop", Vector3(tx - 0.05, 1.185, tz - 0.215), Vector3(0.76, 0.035, 0.03), darker, false)
	w._box("TVBezelBottom", Vector3(tx - 0.05, 0.565, tz - 0.215), Vector3(0.76, 0.045, 0.03), darker, false)
	w._box("TVBezelL", Vector3(tx - 0.425, 0.875, tz - 0.215), Vector3(0.035, 0.6, 0.03), darker, false)
	w._box("TVBezelR", Vector3(tx + 0.295, 0.875, tz - 0.215), Vector3(0.035, 0.6, 0.03), darker, false)
	w._box("TVPanel", Vector3(tx + 0.365, 0.86, tz - 0.213), Vector3(0.1, 0.56, 0.012), w._mat_color(Color(0.10, 0.095, 0.09), 0.5), false)
	for k in 2:
		w._cyl("TVKnob", Vector3(tx + 0.365, 1.03 - k * 0.085, tz - 0.205), 0.02, 0.022, 0.02, steel, false, Vector3(PI * 0.5, 0.0, 0.0), 12)
	for k in 5:
		w._box("TVSpeakerSlot", Vector3(tx + 0.365, 0.88 - k * 0.028, tz - 0.205), Vector3(0.065, 0.011, 0.006), darker, false)
	var standby = w._mat_glow(Color(0.7, 0.12, 0.1), Color(1.0, 0.15, 0.1), 2.6, 0.4)
	w._sphere("TVStandbyLED", Vector3(tx + 0.40, 0.70, tz - 0.208), 0.008, standby, Vector3.ONE, null, false)
	# Screen.
	w.tv_mat = ShaderMaterial.new()
	w.tv_mat.shader = load(SHADERS + "tv.gdshader")
	w.tv_mat.set_shader_parameter("power", 0.0)
	w.tv_mat.set_shader_parameter("figure", 0.0)
	w.tv_mat.set_shader_parameter("glitch", 0.0)
	w._quad("TVScreen", Vector3(tx - 0.05, 0.875, tz - 0.2), Vector2(0.68, 0.52), w.tv_mat, Vector3(0.0, PI, 0.0), null, 1, true)
	# Rabbit-ear antenna.
	w._cyl("TVAntennaA", Vector3(tx - 0.12, 1.40, tz + 0.12), 0.006, 0.006, 0.52, steel, false, Vector3(0.25, 0.0, 0.42), 6)
	w._cyl("TVAntennaB", Vector3(tx + 0.1, 1.38, tz + 0.12), 0.006, 0.006, 0.5, steel, false, Vector3(0.25, 0.0, -0.5), 6)
	w._sphere("TVAntennaBase", Vector3(tx - 0.01, 1.215, tz + 0.12), 0.04, dark, Vector3(1.4, 0.5, 1.0))
	# A photo on top of the TV (family snapshot).
	w._quad("TVTopPhoto", Vector3(tx + 0.34, 1.29, tz - 0.06), Vector2(0.15, 0.19), w._mat_uv("photo_frame.png", 0.9, Color(0.95, 0.93, 0.88), false, 0.0, true), Vector3(-0.12, 0.25, 0.0), null, 1, true)


static func _bed(w) -> void:
	var wood = w._mat_tri("wood_table.png", 1.15, 0.55, "wood_table_n.png", Color(0.80, 0.70, 0.62))
	var cream = w._mat_tri("fabric_cream.png", 2.2, 0.95, "fabric_cream_n.png")
	var plaid = w._mat_tri("fabric_plaid.png", 2.4, 0.95, "fabric_plaid_n.png")
	var rust = w._mat_tri("fabric_rust.png", 2.6, 0.95, "fabric_rust_n.png")
	var bx := 4.20
	var bz := -0.50
	# Frame + legs.
	w._box("BedFrame", Vector3(bx, 0.22, bz), Vector3(0.96, 0.16, 2.10), wood, false)
	for lz in [-1.0, 0.0, 1.0]:
		w._box("BedLeg", Vector3(bx - 0.43, 0.07, bz + lz), Vector3(0.06, 0.14, 0.06), wood, false)
	w._box("BedHeadboard", Vector3(bx, 0.52, bz - 1.07), Vector3(0.98, 0.86, 0.06), wood, true)
	# Mattress, pillow, duvet.
	w._box("BedMattress", Vector3(bx, 0.38, bz), Vector3(0.9, 0.18, 2.0), cream, true)
	w._box("BedPillow", Vector3(bx - 0.02, 0.51, bz - 0.76), Vector3(0.62, 0.11, 0.36), cream, false, Vector3(0.0, 0.05, 0.02))
	w._box("BedDuvet", Vector3(bx, 0.50, bz + 0.22), Vector3(0.94, 0.12, 1.42), plaid, false, Vector3.ZERO)
	w._box("BedDuvetFold", Vector3(bx, 0.565, bz - 0.36), Vector3(0.94, 0.035, 0.22), plaid, false)
	w._box("BedThrow", Vector3(bx, 0.575, bz + 0.72), Vector3(0.97, 0.035, 0.42), rust, false)
	# Slippers on the floor by the bed.
	for k in 2:
		w._box("Slipper", Vector3(3.62, 0.025, 0.05 + k * 0.13), Vector3(0.24, 0.045, 0.10), w._mat_color(Color(0.50, 0.36, 0.30), 0.95), false, Vector3(0.0, 0.2 - k * 0.25, 0.0))
		w._box("SlipperStrap", Vector3(3.68, 0.06, 0.05 + k * 0.13), Vector3(0.08, 0.035, 0.105), w._mat_color(Color(0.42, 0.30, 0.26), 0.95), false, Vector3(0.0, 0.2 - k * 0.25, 0.0))
	# A small bedside stool with a clock.
	w._cyl("BedStoolTop", Vector3(4.30, 0.42, 0.82), 0.17, 0.17, 0.035, wood, true, Vector3.ZERO, 18)
	w._cyl("BedStoolLeg", Vector3(4.30, 0.2, 0.82), 0.035, 0.05, 0.42, wood, false, Vector3.ZERO, 10)
	w._box("BedClock", Vector3(4.30, 0.475, 0.78), Vector3(0.13, 0.07, 0.07), w._mat_color(Color(0.08, 0.08, 0.085), 0.5), false, Vector3(0.0, 0.3, 0.0))
	w.clock_label = w._label("BedClockFace", Vector3(4.30, 0.477, 0.742), "02:17", w.FONT_PIXEL, 14, Color(0.85, 0.2, 0.14), 0.0011, Vector3(-PI * 0.5, 0.3, 0.0))


static func _window(w) -> void:
	var trim = w._mat_color(Color(0.16, 0.12, 0.09), 0.6)
	var sill = w._mat_color(Color(0.34, 0.30, 0.25), 0.55)
	var curtain = w._mat_tri("fabric_cream.png", 2.0, 0.96, "fabric_cream_n.png", Color(0.72, 0.72, 0.70))
	var steel = w._mat_color(Color(0.42, 0.44, 0.46), 0.3, 0.8)
	w.window_mat = ShaderMaterial.new()
	w.window_mat.shader = load(SHADERS + "window_night.gdshader")
	w.window_mat.set_shader_parameter("flash", 0.0)
	w.window_mat.set_shader_parameter("rain_amount", 1.0)
	# Glass plane just inside the wall opening, facing the room (-X).
	w._quad("WindowGlass", Vector3(4.79, 1.65, 2.0), Vector2(1.3, 1.2), w.window_mat, Vector3(0.0, -PI * 0.5, 0.0), null, 1, false)
	# Deep reveal + frame.
	w._box("WindowFrameT", Vector3(4.735, 2.27, 2.0), Vector3(0.14, 0.055, 1.38), trim, false)
	w._box("WindowFrameB", Vector3(4.70, 1.04, 2.0), Vector3(0.22, 0.05, 1.44), trim, false)
	w._box("WindowSill", Vector3(4.64, 1.02, 2.0), Vector3(0.26, 0.045, 1.50), sill, false)
	w._box("WindowFrameL", Vector3(4.74, 1.65, 1.335), Vector3(0.13, 1.2, 0.055), trim, false)
	w._box("WindowFrameR", Vector3(4.74, 1.65, 2.665), Vector3(0.13, 1.2, 0.055), trim, false)
	w._box("WindowMullionV", Vector3(4.755, 1.65, 2.0), Vector3(0.05, 1.2, 0.035), trim, false)
	w._box("WindowMullionH", Vector3(4.755, 1.72, 2.0), Vector3(0.05, 0.035, 1.3), trim, false)
	# Curtain rod + curtains gathered at both sides.
	w._cyl("CurtainRod", Vector3(4.63, 2.42, 2.0), 0.016, 0.016, 2.05, steel, false, Vector3(PI * 0.5, 0.0, 0.0), 10)
	w._sphere("CurtainRodFinialA", Vector3(4.63, 2.42, 0.97), 0.032, steel)
	w._sphere("CurtainRodFinialB", Vector3(4.63, 2.42, 3.03), 0.032, steel)
	for i in 5:
		w._box("CurtainL", Vector3(4.635 + 0.012 * (i % 2), 1.82, 1.14 + i * 0.075), Vector3(0.045, 1.22, 0.085), curtain, false, Vector3(0.0, 0.0, 0.03 * (i % 2)))
		w._box("CurtainR", Vector3(4.635 + 0.012 * (i % 2), 1.82, 2.86 - i * 0.075), Vector3(0.045, 1.22, 0.085), curtain, false, Vector3(0.0, 0.0, 0.03 * (i % 2)))
	# A small plant pot on the sill.
	w._cyl("SillPot", Vector3(4.62, 1.09, 1.52), 0.055, 0.042, 0.10, w._mat_color(Color(0.50, 0.30, 0.2), 0.9), false, Vector3.ZERO, 14)
	w._sphere("SillPlantA", Vector3(4.62, 1.19, 1.52), 0.07, w._mat_color(Color(0.16, 0.28, 0.15), 0.85), Vector3(0.9, 1.0, 0.9))
	w._sphere("SillPlantB", Vector3(4.60, 1.24, 1.56), 0.05, w._mat_color(Color(0.20, 0.34, 0.17), 0.85), Vector3(1.0, 1.0, 0.8))


static func _desk(w) -> void:
	var wood = w._mat_tri("wood_table.png", 1.1, 0.52, "wood_table_n.png", Color(0.80, 0.70, 0.60))
	var plastic = w._mat_color(Color(0.64, 0.61, 0.52), 0.5)
	var plastic_dark = w._mat_color(Color(0.16, 0.16, 0.17), 0.5)
	var steel = w._mat_color(Color(0.55, 0.58, 0.6), 0.28, 0.9)
	var dx := -1.95
	var dz := 2.15
	# Desk top and legs.
	w._box("DeskTop", Vector3(dx, 0.74, dz), Vector3(0.58, 0.045, 1.15), wood, true)
	for lx in [-0.24, 0.24]:
		for lz in [-0.52, 0.52]:
			w._box("DeskLeg", Vector3(dx + lx, 0.36, dz + lz), Vector3(0.05, 0.72, 0.05), wood, false)
	w._box("DeskDrawer", Vector3(dx + 0.02, 0.63, dz - 0.30), Vector3(0.46, 0.14, 0.44), wood, false)
	w._box("DeskDrawerHandle", Vector3(dx + 0.26, 0.63, dz - 0.30), Vector3(0.02, 0.025, 0.14), steel, false)
	# CRT monitor facing +X.
	w._box("MonitorBody", Vector3(dx - 0.10, 0.99, dz + 0.26), Vector3(0.34, 0.32, 0.38), plastic, false)
	w._box("MonitorBack", Vector3(dx - 0.30, 0.99, dz + 0.26), Vector3(0.12, 0.24, 0.28), plastic, false)
	w._box("MonitorStand", Vector3(dx - 0.10, 0.80, dz + 0.26), Vector3(0.24, 0.04, 0.26), plastic, false)
	w._box("MonitorNeck", Vector3(dx - 0.10, 0.835, dz + 0.26), Vector3(0.16, 0.04, 0.18), plastic, false)
	var screen_mat = w._mat_glow(Color(0.08, 0.14, 0.12), Color(0.25, 0.55, 0.42), 0.9, 0.2)
	w._quad("MonitorScreen", Vector3(dx + 0.073, 1.0, dz + 0.26), Vector2(0.27, 0.21), screen_mat, Vector3(0.0, PI * 0.5, 0.0), null, 1, false)
	# A tiny prompt line on the CRT.
	var crt_text = w._label("CRTText", Vector3(dx + 0.076, 0.97, dz + 0.335), "> C:\\>_", w.FONT_PIXEL, 10, Color(0.55, 0.95, 0.72), 0.001, Vector3(0.0, PI * 0.5, 0.0))
	crt_text.shaded = false
	# Keyboard + mouse.
	w._box("Keyboard", Vector3(dx + 0.13, 0.771, dz + 0.20), Vector3(0.15, 0.02, 0.38), plastic, false, Vector3(0.0, 0.04, 0.0))
	for r in 4:
		w._box("KeyRow", Vector3(dx + 0.13, 0.783, dz + 0.09 + r * 0.07), Vector3(0.12, 0.006, 0.045), plastic_dark, false, Vector3(0.0, 0.04, 0.0))
	w._box("MousePad", Vector3(dx + 0.12, 0.766, dz - 0.09), Vector3(0.22, 0.006, 0.20), w._mat_color(Color(0.10, 0.12, 0.18), 0.9), false)
	w._sphere("Mouse", Vector3(dx + 0.12, 0.78, dz - 0.09), 0.04, plastic, Vector3(1.0, 0.45, 1.35))
	# Desk lamp.
	w._cyl("DeskLampBase", Vector3(dx - 0.14, 0.77, dz - 0.20), 0.075, 0.085, 0.025, plastic_dark, false, Vector3.ZERO, 16)
	w._cyl("DeskLampArm", Vector3(dx - 0.12, 0.94, dz - 0.20), 0.012, 0.012, 0.34, steel, false, Vector3(0.0, 0.0, 0.25), 8)
	var lamp_shade_mat = w._mat_glow(Color(0.92, 0.82, 0.62), Color(1.0, 0.68, 0.36), 2.6, 0.7)
	w._cyl("DeskLampShade", Vector3(dx - 0.02, 1.09, dz - 0.17), 0.055, 0.14, 0.15, lamp_shade_mat, false, Vector3(0.0, 0.0, -0.45), 18)
	var desk_light: OmniLight3D = w._make_omni(Vector3(dx + 0.14, 1.02, dz - 0.14), Color(1.0, 0.72, 0.42), 1.15, 3.0, false)
	w._register_light("desk_lamp", [desk_light], [lamp_shade_mat], [2.6], [1.15], true, 0.07)
	# Family photo leaning against the wall.
	w._box("PhotoFrameBack", Vector3(dx - 0.235, 0.90, dz - 0.42), Vector3(0.025, 0.27, 0.22), wood, false, Vector3(0.0, 0.0, -0.16))
	w._quad("PhotoFrame", Vector3(dx - 0.212, 0.905, dz - 0.42), Vector2(0.215, 0.255), w._mat_uv("photo_frame.png", 0.9, Color(0.95, 0.93, 0.88)), Vector3(-0.16, PI * 0.5, 0.0), null, 1, true)
	# Cassettes / VHS tapes and a mug.
	for k in 3:
		w._box("DeskTape", Vector3(dx - 0.16, 0.775 + k * 0.03, dz + 0.48), Vector3(0.19, 0.028, 0.11), w._mat_color([Color(0.10, 0.10, 0.12), Color(0.18, 0.14, 0.11), Color(0.08, 0.12, 0.11)][k], 0.7), false, Vector3(0.0, 0.12 * (k - 1), 0.0))
	w._box("DeskTapeLabel", Vector3(dx - 0.16, 0.827, dz + 0.50), Vector3(0.16, 0.004, 0.07), w._mat_color(Color(0.78, 0.74, 0.62), 0.9), false, Vector3(0.0, -0.1, 0.0))
	w._cyl("DeskMug", Vector3(dx + 0.16, 0.80, dz + 0.52), 0.042, 0.038, 0.095, w._mat_color(Color(0.2, 0.28, 0.38), 0.3), false, Vector3.ZERO, 16)
	w._cyl("DeskMugCoffee", Vector3(dx + 0.16, 0.835, dz + 0.52), 0.035, 0.035, 0.004, w._mat_color(Color(0.13, 0.08, 0.05), 0.2), false, Vector3.ZERO, 14)
	# Stool.
	w._cyl("DeskStoolSeat", Vector3(-1.24, 0.46, dz + 0.08), 0.19, 0.17, 0.045, wood, true, Vector3.ZERO, 18)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		w._cyl("DeskStoolLeg", Vector3(-1.24 + cos(a) * 0.13, 0.23, dz + 0.08 + sin(a) * 0.13), 0.02, 0.025, 0.46, wood, false, Vector3(sin(a) * 0.16, 0.0, -cos(a) * 0.16), 8)
	# Waste bin with crumpled paper.
	w._cyl("DeskBin", Vector3(-1.42, 0.16, dz + 0.72), 0.13, 0.105, 0.32, w._mat_color(Color(0.22, 0.24, 0.25), 0.6, 0.3), false, Vector3.ZERO, 14)
	w._sphere("DeskBinPaperA", Vector3(-1.42, 0.30, dz + 0.70), 0.055, w._mat_color(Color(0.82, 0.80, 0.74), 0.95), Vector3(1.0, 0.7, 1.1))
	w._sphere("DeskBinPaperB", Vector3(-1.38, 0.31, dz + 0.75), 0.045, w._mat_color(Color(0.76, 0.74, 0.68), 0.95), Vector3(0.9, 0.8, 1.0))


static func _bookshelf(w) -> void:
	var wood = w._mat_tri("wood_table.png", 1.2, 0.58, "wood_table_n.png", Color(0.62, 0.52, 0.44))
	var bx := -2.05
	var bz := -1.35
	var width := 1.6
	var depth := 0.32
	var height := 1.95
	# Sides, top, bottom, back.
	w._box("ShelfSideN", Vector3(bx, height * 0.5, bz - width * 0.5), Vector3(depth, height, 0.035), wood, true)
	w._box("ShelfSideS", Vector3(bx, height * 0.5, bz + width * 0.5), Vector3(depth, height, 0.035), wood, true)
	w._box("ShelfTop", Vector3(bx, height, bz), Vector3(depth, 0.04, width), wood, true)
	w._box("ShelfBottom", Vector3(bx, 0.04, bz), Vector3(depth, 0.05, width), wood, false)
	w._box("ShelfBack", Vector3(bx - depth * 0.5 + 0.008, height * 0.5, bz), Vector3(0.016, height, width), w._mat_color(Color(0.30, 0.24, 0.18), 0.8), false)
	for i in 4:
		w._box("ShelfBoard", Vector3(bx, 0.40 + i * 0.385, bz), Vector3(depth - 0.01, 0.03, width - 0.04), wood, false)
	# Books: deterministic rows.
	var palette := [Color(0.42, 0.16, 0.13), Color(0.15, 0.22, 0.32), Color(0.50, 0.42, 0.26), Color(0.22, 0.32, 0.22), Color(0.58, 0.55, 0.48), Color(0.30, 0.18, 0.28), Color(0.12, 0.12, 0.13), Color(0.62, 0.36, 0.16), Color(0.20, 0.36, 0.40)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 404_404
	for shelf in 5:
		var base_y := 0.065 + shelf * 0.385
		var z := bz - width * 0.5 + 0.06
		var z_end := bz + width * 0.5 - 0.06
		while z < z_end:
			var roll := rng.randf()
			if roll < 0.14:
				z += rng.randf_range(0.05, 0.22)
				continue
			if roll < 0.24:
				# A horizontal stack of two or three books.
				var stack_n := rng.randi_range(2, 3)
				var wbook := rng.randf_range(0.16, 0.2)
				var dbook := rng.randf_range(0.13, 0.19)
				for s in stack_n:
					var col: Color = palette[rng.randi() % palette.size()]
					w._box("BookFlat", Vector3(bx + 0.04, base_y + 0.017 + s * 0.033, z + wbook * 0.5), Vector3(dbook, 0.03, wbook), w._mat_color(col, 0.85), false, Vector3(0.0, rng.randf_range(-0.04, 0.04), 0.0))
				z += wbook + 0.02
				continue
			var thick := rng.randf_range(0.022, 0.05)
			var tall := rng.randf_range(0.20, 0.30)
			var col2: Color = palette[rng.randi() % palette.size()]
			var lean := 0.0
			if rng.randf() < 0.08 and z < z_end - 0.15:
				lean = rng.randf_range(0.12, 0.24)
			w._box("Book", Vector3(bx + 0.05, base_y + tall * 0.5, z + thick * 0.5), Vector3(0.19, tall, thick), w._mat_color(col2, 0.85), false, Vector3(lean, 0.0, 0.0))
			z += thick + 0.004
	# A few objects tucked between the books: a plant on top, a photo, a box.
	w._box("ShelfBox", Vector3(bx + 0.03, 1.63, bz - 0.48), Vector3(0.2, 0.16, 0.26), w._mat_color(Color(0.46, 0.38, 0.28), 0.9), false)
	w._cyl("ShelfPot", Vector3(bx + 0.02, 2.03, bz - 0.42), 0.075, 0.058, 0.13, w._mat_color(Color(0.50, 0.30, 0.2), 0.9), false, Vector3.ZERO, 14)
	w._sphere("ShelfPlantA", Vector3(bx + 0.02, 2.17, bz - 0.42), 0.11, w._mat_color(Color(0.16, 0.28, 0.15), 0.85), Vector3(1.0, 0.85, 1.0))
	w._sphere("ShelfPlantB", Vector3(bx + 0.04, 2.25, bz - 0.48), 0.075, w._mat_color(Color(0.20, 0.34, 0.17), 0.85), Vector3(1.0, 0.85, 0.9))
	w._sphere("ShelfPlantC", Vector3(bx - 0.02, 2.24, bz - 0.36), 0.07, w._mat_color(Color(0.15, 0.26, 0.14), 0.85), Vector3(0.9, 0.9, 1.0))


static func _posters(w) -> void:
	# Idol poster above the bed (east wall, north of the window).
	w._quad("PosterIdol", Vector3(4.693, 1.66, 0.55), Vector2(0.56, 0.78), w._mat_uv("poster_idol.png", 0.93), Vector3(0.0, -PI * 0.5, 0.0))
	# Coffee poster on the north wall above the fridge.
	w._quad("PosterCoffee", Vector3(-1.62, 2.26, -2.895), Vector2(0.44, 0.60), w._mat_uv("poster_coffee.png", 0.93))
	# Wall calendar on the shared wall, north of the arch.
	w._quad("Calendar", Vector3(-2.238, 1.72, -0.38), Vector2(0.34, 0.46), w._mat_uv("calendar.png", 0.94), Vector3(0.0, PI * 0.5, 0.0))
	# A strip of washi tape decals / small photos on the fridge side wall.
	for i in 3:
		w._quad("TapedPhoto", Vector3(4.694, 1.05 + i * 0.02, -0.75 - i * 0.24), Vector2(0.16, 0.2), w._mat_uv("photo_frame.png", 0.9, Color(0.88, 0.86, 0.8), false, 0.0, true), Vector3(0.0, -PI * 0.5, 0.04 * (i - 1)))


static func _boxes(w) -> void:
	var card = w._mat_color(Color(0.46, 0.36, 0.25), 0.95)
	var card_dark = w._mat_color(Color(0.36, 0.28, 0.19), 0.95)
	var tape = w._mat_color(Color(0.66, 0.58, 0.42), 0.6)
	# Stacked moving boxes in the corner past the bed.
	w._box("MovingBoxA", Vector3(4.40, 0.19, 1.02), Vector3(0.46, 0.38, 0.42), card, true, Vector3(0.0, 0.12, 0.0))
	w._box("MovingBoxATape", Vector3(4.40, 0.383, 1.02), Vector3(0.47, 0.008, 0.07), tape, false, Vector3(0.0, 0.12, 0.0))
	w._box("MovingBoxB", Vector3(4.38, 0.52, 1.04), Vector3(0.36, 0.28, 0.34), card_dark, false, Vector3(0.0, -0.2, 0.0))
	w._box("MovingBoxBTape", Vector3(4.38, 0.662, 1.04), Vector3(0.37, 0.008, 0.06), tape, false, Vector3(0.0, -0.2, 0.0))
	w._box("MovingBoxLabel", Vector3(4.17, 0.22, 0.97), Vector3(0.006, 0.12, 0.17), w._mat_color(Color(0.80, 0.77, 0.68), 0.9), false, Vector3(0.0, 0.12, 0.0))
	# A folded laundry basket / crate near the wall south of the bed.
	w._box("Crate", Vector3(3.98, 0.15, 0.95), Vector3(0.34, 0.3, 0.26), w._mat_color(Color(0.20, 0.30, 0.34), 0.7), false, Vector3(0.0, 0.3, 0.0))
	# Cans on the floor near the TV stand.
	w._cyl("FloorCanA", Vector3(2.25, 0.035, 2.48), 0.032, 0.032, 0.12, w._mat_color(Color(0.72, 0.62, 0.18), 0.3, 0.6), false, Vector3(0.0, 0.0, PI * 0.5), 14)
	w._cyl("FloorCanB", Vector3(2.42, 0.035, 2.55), 0.032, 0.032, 0.12, w._mat_color(Color(0.24, 0.42, 0.30), 0.3, 0.6), false, Vector3(0.3, 0.0, PI * 0.5), 14)
	# Power strip + cables by the TV.
	w._box("PowerStrip", Vector3(2.08, 0.03, 2.78), Vector3(0.32, 0.035, 0.06), w._mat_color(Color(0.78, 0.76, 0.7), 0.5), false, Vector3(0.0, 0.1, 0.0))
	w._box("CableRun", Vector3(1.75, 0.015, 2.74), Vector3(0.7, 0.016, 0.025), w._mat_color(Color(0.06, 0.06, 0.06), 0.6), false, Vector3(0.0, 0.06, 0.0))
	# Laundry pile: a soft heap near the bookshelf.
	w._sphere("LaundryPileA", Vector3(-1.55, 0.12, -0.72), 0.28, w._mat_tri("fabric_cream.png", 2.4, 0.96, "fabric_cream_n.png", Color(0.74, 0.72, 0.68)), Vector3(1.0, 0.45, 0.85))
	w._sphere("LaundryPileB", Vector3(-1.42, 0.09, -0.52), 0.2, w._mat_tri("fabric_plaid.png", 2.4, 0.96, "fabric_plaid_n.png", Color(0.75, 0.72, 0.68)), Vector3(1.0, 0.42, 0.9))


static func _lights(w) -> void:
	var dark = w._mat_color(Color(0.08, 0.07, 0.06), 0.6)
	# Pendant ceiling lamp over the table.
	var lx := 0.62
	var lz := 0.42
	w._cyl("LivingLampCord", Vector3(lx, 2.58, lz), 0.012, 0.012, 0.42, dark, false, Vector3.ZERO, 8)
	var shade_mat = w._mat_glow(Color(0.88, 0.80, 0.66), Color(1.0, 0.72, 0.46), 0.95, 0.8)
	var bulb_mat = w._mat_glow(Color(1.0, 0.92, 0.78), Color(1.0, 0.78, 0.5), 5.5, 0.4)
	w._cyl("LivingLampShade", Vector3(lx, 2.32, lz), 0.10, 0.34, 0.22, shade_mat, false, Vector3.ZERO, 22)
	w._sphere("LivingLampBulb", Vector3(lx, 2.24, lz), 0.06, bulb_mat, Vector3(1.0, 0.9, 1.0))
	var living_light: OmniLight3D = w._make_omni(Vector3(lx, 2.12, lz), Color(1.0, 0.82, 0.62), 1.85, 8.8, true)
	w._register_light("living", [living_light], [shade_mat, bulb_mat], [0.95, 5.5], [1.85], true, 0.05)

	# Cool night light from the window.
	var win_light: OmniLight3D = w._make_omni(Vector3(4.25, 1.75, 2.0), Color(0.40, 0.54, 0.86), 1.05, 4.4, false)
	w._register_light("window_glow", [win_light], [], [], [1.05], true, 0.04)

	# TV glow, driven by set_tv().
	var tv_light: OmniLight3D = w._make_omni(Vector3(1.35, 1.05, 2.05), Color(0.52, 0.70, 1.0), 1.9, 5.8, false)
	w._register_light("tv", [tv_light], [], [], [1.9], false, 0.3)
	w.tv_light = tv_light

	# Kitchen ambient fill (keeps the work zone readable when the living light is off).
	var fill: OmniLight3D = w._make_omni(Vector3(1.9, 2.3, -1.2), Color(1.0, 0.80, 0.60), 0.7, 5.0, false)
	w._register_light("kitchen_fill", [fill], [], [], [0.7], true, 0.0)


static func _dust(w) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 0.93, 0.82, 0.5)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.018, 0.018)
	quad.material = mat
	var p := CPUParticles3D.new()
	p.name = "DustMotes"
	p.position = Vector3(1.0, 1.45, 0.8)
	p.amount = 90
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.mesh = quad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.1, 1.15, 2.5)
	p.direction = Vector3(0.15, 1.0, 0.05)
	p.spread = 70.0
	p.gravity = Vector3(0.0, 0.004, 0.0)
	p.initial_velocity_min = 0.015
	p.initial_velocity_max = 0.06
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	p.color = Color(1.0, 0.92, 0.8, 0.42)
	w.add_child(p)


static func _hotspots(w) -> void:
	w._add_hotspot("table", Vector3(0.55, 0.46, 1.26), Vector3(1.2, 0.56, 0.84), "Стол")
	w._add_hotspot("tv", Vector3(1.32, 0.89, 2.42), Vector3(0.95, 0.74, 0.18), "Телевизор")
	w._add_hotspot("photo", Vector3(-1.82, 0.94, 1.73), Vector3(0.2, 0.34, 0.32), "Фотография")
	w._add_hotspot("poster_idol", Vector3(4.62, 1.66, 0.55), Vector3(0.16, 0.9, 0.68), "Плакат")
	w._add_hotspot("poster_coffee", Vector3(-1.62, 2.24, -2.83), Vector3(0.52, 0.68, 0.14), "Плакат")
	w._add_hotspot("calendar", Vector3(-2.17, 1.72, -0.38), Vector3(0.14, 0.52, 0.42), "Календарь")
	w._add_hotspot("window", Vector3(4.55, 1.66, 2.0), Vector3(0.32, 1.3, 1.42), "Окно")
