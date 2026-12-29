class_name BuildHall
extends RefCounted
## Entry hall: shoe rack, coats, console with the mobile phone, missing poster, pendant lamp.


static func build(w) -> void:
	var wood_table = w._mat_tri("wood_table.png", 1.15, 0.58, "wood_table_n.png")
	var wood_cab = w._mat_tri("wood_cabinet.png", 1.1, 0.62)
	var fabric_rust = w._mat_tri("fabric_rust.png", 2.4, 0.95, "fabric_rust_n.png")
	var fabric_plaid = w._mat_tri("fabric_plaid.png", 2.2, 0.95, "fabric_plaid_n.png")
	var brass = w._mat_color(Color(0.62, 0.48, 0.24), 0.32, 0.85)
	var steel = w._mat_color(Color(0.55, 0.58, 0.60), 0.28, 0.9)
	var dark = w._mat_color(Color(0.07, 0.065, 0.06), 0.8)
	var mat_brown = w._mat_tri("fabric_rust.png", 3.0, 0.9, "fabric_rust_n.png", Color(0.62, 0.52, 0.42))

	# ---------------- doormat
	w._box("Doormat", Vector3(-5.12, 0.015, 0.0), Vector3(1.08, 0.03, 0.66), w._mat_color(Color(0.17, 0.13, 0.10), 0.98), false)
	w._box("DoormatTrim", Vector3(-5.12, 0.017, 0.0), Vector3(0.94, 0.028, 0.52), w._mat_color(Color(0.23, 0.18, 0.13), 0.98), false)

	# ---------------- shoe rack (north wall, west side)
	var rx := -4.62
	var rz := -1.09
	w._box("ShoeRackSideW", Vector3(rx - 0.48, 0.46, rz), Vector3(0.04, 0.92, 0.28), wood_cab, true)
	w._box("ShoeRackSideE", Vector3(rx + 0.48, 0.46, rz), Vector3(0.04, 0.92, 0.28), wood_cab, true)
	w._box("ShoeRackBack", Vector3(rx, 0.46, rz - 0.13), Vector3(0.96, 0.9, 0.02), wood_cab, false)
	for sy in [0.08, 0.36, 0.64, 0.92]:
		w._box("ShoeRackShelf", Vector3(rx, sy, rz), Vector3(1.0, 0.035, 0.28), wood_cab, true)
	# shoes on shelves
	var shoe_black = w._mat_color(Color(0.055, 0.05, 0.05), 0.75)
	var shoe_brown = w._mat_color(Color(0.24, 0.15, 0.09), 0.8)
	var shoe_grey = w._mat_color(Color(0.22, 0.23, 0.23), 0.85)
	var shoe_tan = w._mat_color(Color(0.44, 0.34, 0.22), 0.82)
	_shoe(w, Vector3(rx - 0.20, 0.378, rz + 0.01), 0.05, shoe_brown)
	_shoe(w, Vector3(rx - 0.08, 0.378, rz + 0.03), -0.06, shoe_brown)
	_shoe(w, Vector3(rx + 0.20, 0.378, rz + 0.01), 0.08, shoe_black)
	_shoe(w, Vector3(rx + 0.32, 0.378, rz + 0.02), -0.04, shoe_black)
	_shoe(w, Vector3(rx - 0.22, 0.658, rz + 0.01), 0.04, shoe_grey)
	_shoe(w, Vector3(rx - 0.09, 0.658, rz + 0.02), -0.03, shoe_grey)
	_shoe(w, Vector3(rx + 0.24, 0.658, rz + 0.01), -0.07, shoe_tan)
	_shoe(w, Vector3(rx + 0.36, 0.658, rz + 0.02), 0.06, shoe_tan)
	# key bowl + post on top
	w._cyl("KeyBowl", Vector3(rx - 0.28, 0.965, rz), 0.105, 0.075, 0.06, w._mat_color(Color(0.17, 0.22, 0.24), 0.35), false, Vector3.ZERO, 18)
	w._box("KeyA", Vector3(rx - 0.30, 0.995, rz + 0.01), Vector3(0.012, 0.008, 0.075), brass, false, Vector3(0.0, 0.5, 0.0))
	w._box("KeyB", Vector3(rx - 0.25, 0.995, rz - 0.01), Vector3(0.012, 0.008, 0.065), steel, false, Vector3(0.0, -0.4, 0.0))
	w._cyl("KeyRing", Vector3(rx - 0.29, 1.0, rz - 0.02), 0.022, 0.022, 0.006, steel, false, Vector3.ZERO, 12)
	w._box("MailA", Vector3(rx + 0.14, 0.945, rz + 0.01), Vector3(0.24, 0.01, 0.16), w._mat_color(Color(0.78, 0.76, 0.68), 0.9), false, Vector3(0.0, 0.18, 0.0))
	w._box("MailB", Vector3(rx + 0.16, 0.957, rz + 0.0), Vector3(0.22, 0.008, 0.15), w._mat_color(Color(0.70, 0.66, 0.58), 0.9), false, Vector3(0.0, -0.12, 0.0))
	w._box("MailC", Vector3(rx + 0.30, 0.946, rz - 0.01), Vector3(0.13, 0.006, 0.09), w._mat_color(Color(0.72, 0.45, 0.30), 0.9), false, Vector3(0.0, 0.35, 0.0))

	# ---------------- coat hooks and coats (north wall, east of shoe rack)
	w._box("CoatRail", Vector3(-3.72, 1.70, -1.225), Vector3(0.92, 0.09, 0.035), wood_table, false)
	for i in 4:
		var hx := -4.08 + i * 0.24
		w._cyl("CoatHook", Vector3(hx, 1.66, -1.185), 0.016, 0.016, 0.07, brass, false, Vector3(PI * 0.5, 0.0, 0.0), 10)
	_coat(w, -4.02, fabric_rust, 0.86)
	_coat(w, -3.60, fabric_plaid, 0.78)
	# tote bag on the last hook
	w._box("ToteBag", Vector3(-3.38, 1.25, -1.10), Vector3(0.28, 0.34, 0.13), w._mat_color(Color(0.52, 0.44, 0.32), 0.95), false, Vector3(0.0, 0.0, 0.06))
	w._cyl("ToteStrapA", Vector3(-3.45, 1.53, -1.16), 0.012, 0.012, 0.32, w._mat_color(Color(0.40, 0.33, 0.24), 0.95), false, Vector3(0.0, 0.0, 0.18), 8)
	w._cyl("ToteStrapB", Vector3(-3.31, 1.53, -1.16), 0.012, 0.012, 0.32, w._mat_color(Color(0.40, 0.33, 0.24), 0.95), false, Vector3(0.0, 0.0, -0.18), 8)

	# ---------------- umbrella near the door
	var um := Node3D.new()
	um.name = "Umbrella"
	um.position = Vector3(-5.36, 0.0, -1.02)
	um.rotation = Vector3(0.22, 0.3, 0.14)
	w.add_child(um)
	w._cyl("UmbrellaShaft", Vector3(0.0, 0.56, 0.0), 0.012, 0.012, 0.95, dark, false, Vector3.ZERO, 8, um)
	w._cyl("UmbrellaCanopy", Vector3(0.0, 0.30, 0.0), 0.062, 0.028, 0.48, w._mat_color(Color(0.10, 0.13, 0.19), 0.8), false, Vector3.ZERO, 10, um)
	w._sphere("UmbrellaTip", Vector3(0.0, 0.045, 0.0), 0.018, steel, Vector3(0.8, 2.0, 0.8), um)
	w._cyl("UmbrellaHandle", Vector3(0.0, 1.07, 0.0), 0.02, 0.024, 0.20, wood_table, false, Vector3(0.0, 0.0, 0.2), 10, um)
	w._sphere("UmbrellaHandleEnd", Vector3(-0.045, 1.155, 0.0), 0.032, wood_table, Vector3(1.0, 1.0, 1.0), um)

	# ---------------- console table with mobile phone (south wall, east of bathroom door)
	var cx := -3.12
	var cz := 1.06
	w._box("ConsoleTop", Vector3(cx, 0.80, cz), Vector3(1.06, 0.045, 0.33), wood_table, true)
	w._box("ConsoleShelf", Vector3(cx, 0.28, cz), Vector3(0.96, 0.03, 0.27), wood_table, false)
	for lx in [-0.47, 0.47]:
		for lz in [-0.11, 0.11]:
			w._box("ConsoleLeg", Vector3(cx + lx, 0.39, cz + lz), Vector3(0.05, 0.78, 0.05), wood_table, false)
	# doily
	w._box("ConsoleDoily", Vector3(cx + 0.02, 0.824, cz - 0.04), Vector3(0.46, 0.004, 0.25), w._mat_color(Color(0.76, 0.72, 0.62), 0.98), false)
	# potted plant
	w._cyl("HallPot", Vector3(cx - 0.40, 0.885, cz), 0.065, 0.052, 0.12, w._mat_color(Color(0.48, 0.26, 0.17), 0.9), false, Vector3.ZERO, 14)
	w._sphere("HallLeaves1", Vector3(cx - 0.40, 1.03, cz), 0.13, w._mat_color(Color(0.16, 0.27, 0.15), 0.85), Vector3(1.0, 0.75, 0.9))
	w._sphere("HallLeaves2", Vector3(cx - 0.47, 1.00, cz + 0.02), 0.085, w._mat_color(Color(0.20, 0.32, 0.17), 0.85), Vector3(0.9, 0.8, 1.1))
	w._sphere("HallLeaves3", Vector3(cx - 0.33, 1.01, cz - 0.02), 0.08, w._mat_color(Color(0.14, 0.25, 0.14), 0.85), Vector3(1.1, 0.8, 0.9))
	# keys dish + letters
	w._cyl("HallDish", Vector3(cx - 0.16, 0.832, cz + 0.04), 0.065, 0.055, 0.018, w._mat_color(Color(0.55, 0.50, 0.40), 0.4), false, Vector3.ZERO, 16)
	w._box("HallLetter", Vector3(cx + 0.38, 0.83, cz + 0.02), Vector3(0.18, 0.012, 0.12), w._mat_color(Color(0.80, 0.77, 0.69), 0.9), false, Vector3(0.0, 0.25, 0.0))

	# mobile phone
	var ph := Node3D.new()
	ph.name = "MobilePhone"
	ph.position = Vector3(cx + 0.02, 0.842, cz - 0.04)
	ph.rotation.y = 0.22
	w.add_child(ph)
	var phone_body = w._mat_color(Color(0.10, 0.12, 0.15), 0.45, 0.25)
	w._box("PhoneBody", Vector3.ZERO, Vector3(0.075, 0.022, 0.155), phone_body, false, Vector3.ZERO, 1, ph)
	w.mobile_screen_mat = w._mat_glow(Color(0.45, 0.62, 0.42), Color(0.48, 0.75, 0.45), 1.4, 0.3)
	w._box("PhoneScreen", Vector3(0.0, 0.012, -0.035), Vector3(0.052, 0.004, 0.044), w.mobile_screen_mat, false, Vector3.ZERO, 1, ph)
	var key_mat = w._mat_color(Color(0.32, 0.34, 0.34), 0.55)
	for row in 4:
		for col in 3:
			w._box("PhoneKey", Vector3(-0.02 + col * 0.02, 0.0125, 0.012 + row * 0.019), Vector3(0.013, 0.004, 0.012), key_mat, false, Vector3.ZERO, 1, ph)
	w._cyl("PhoneStub", Vector3(0.03, 0.02, -0.075), 0.006, 0.006, 0.035, dark, false, Vector3(0.4, 0.0, 0.3), 6, ph)

	# ---------------- missing person poster on the shared wall (hall side)
	w._plane("MissingPoster", Vector3(-2.404, 1.70, -0.70), Vector2(0.58, 0.82), w._mat_uv("poster_missing.png", 0.95), Vector3(0.0, -PI * 0.5, 0.0))
	# light switch by the arch
	w._box("HallSwitch", Vector3(-2.405, 1.26, 1.15), Vector3(0.014, 0.13, 0.085), w._mat_color(Color(0.76, 0.73, 0.65), 0.55), false)
	w._box("HallSwitchRocker", Vector3(-2.396, 1.26, 1.15), Vector3(0.008, 0.055, 0.045), w._mat_color(Color(0.86, 0.83, 0.74), 0.5), false)
	# smoke detector
	w._cyl("SmokeDetector", Vector3(-4.75, 2.665, 0.42), 0.07, 0.07, 0.032, w._mat_color(Color(0.78, 0.77, 0.72), 0.6), false, Vector3.ZERO, 16)

	# ---------------- pendant lamp + hall light
	w._cyl("HallLampCord", Vector3(-4.0, 2.58, 0.0), 0.012, 0.012, 0.25, dark, false, Vector3.ZERO, 8)
	var shade_mat = w._mat_glow(Color(0.86, 0.74, 0.55), Color(1.0, 0.66, 0.36), 0.75, 0.8)
	var bulb_mat = w._mat_glow(Color(1.0, 0.9, 0.72), Color(1.0, 0.74, 0.42), 5.5, 0.4)
	w._cyl("HallLampShade", Vector3(-4.0, 2.43, 0.0), 0.085, 0.25, 0.18, shade_mat, false, Vector3.ZERO, 20)
	w._sphere("HallBulb", Vector3(-4.0, 2.345, 0.0), 0.055, bulb_mat, Vector3(1.0, 0.9, 1.0))
	var hall_light: OmniLight3D = w._make_omni(Vector3(-4.0, 2.24, 0.0), Color(1.0, 0.77, 0.52), 1.55, 5.8, true)
	w._register_light("hall", [hall_light], [shade_mat, bulb_mat], [0.75, 5.5], [1.55], true, 0.10)

	# ---------------- hotspots
	w._add_hotspot("front_door", Vector3(-5.34, 1.12, 0.0), Vector3(0.44, 1.85, 1.12), "Закрыть дверь")
	w._add_hotspot("bathroom_door", Vector3(-4.2, 1.10, 1.25), Vector3(0.94, 1.80, 0.44), "Открыть дверь в ванную")
	w._add_hotspot("phone_hall", Vector3(-3.10, 0.93, 1.02), Vector3(0.34, 0.28, 0.36), "Телефон")
	w._add_hotspot("poster", Vector3(-2.30, 1.70, -0.70), Vector3(0.22, 0.90, 0.64), "Объявление")


static func _shoe(w, pos: Vector3, rot_y: float, mat: Material) -> void:
	var root := Node3D.new()
	root.name = "Shoe"
	root.position = pos
	root.rotation.y = rot_y
	w.add_child(root)
	w._sphere("ShoeBody", Vector3(0.0, 0.05, 0.02), 0.5, mat, Vector3(0.10, 0.085, 0.25), root)
	w._box("ShoeSole", Vector3(0.0, 0.012, 0.02), Vector3(0.105, 0.024, 0.27), w._mat_color(Color(0.09, 0.085, 0.08), 0.9), false, Vector3.ZERO, 1, root)
	w._sphere("ShoeHeel", Vector3(0.0, 0.055, -0.075), 0.5, mat, Vector3(0.098, 0.10, 0.13), root)


static func _coat(w, x: float, mat: Material, length: float) -> void:
	var z := -1.10
	var top := 1.60
	w._box("CoatShoulders", Vector3(x, top, z), Vector3(0.44, 0.13, 0.17), mat, false)
	w._box("CoatBody", Vector3(x, top - length * 0.5, z), Vector3(0.37, length, 0.14), mat, false)
	w._box("CoatSleeveL", Vector3(x - 0.215, top - length * 0.42, z + 0.01), Vector3(0.10, length * 0.8, 0.12), mat, false, Vector3(0.0, 0.0, -0.05))
	w._box("CoatSleeveR", Vector3(x + 0.215, top - length * 0.42, z + 0.01), Vector3(0.10, length * 0.8, 0.12), mat, false, Vector3(0.0, 0.0, 0.05))
	w._box("CoatCollar", Vector3(x, top + 0.03, z - 0.01), Vector3(0.20, 0.10, 0.12), mat, false, Vector3(0.0, 0.0, 0.0))
