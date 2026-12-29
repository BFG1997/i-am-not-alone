class_name BuildKitchen
extends RefCounted
## Kitchenette along the north wall of the living room: fridge, counter, sink, microwave, stove, phone.


static func build(w) -> void:
	var wood_cab = w._mat_tri("wood_cabinet.png", 1.15, 0.6)
	var wood_dark = w._mat_tri("wood_table.png", 1.2, 0.6, "wood_table_n.png")
	var tile = w._mat_tri("tile_wall.png", 0.95, 0.3, "tile_wall_n.png")
	var steel = w._mat_color(Color(0.58, 0.61, 0.63), 0.26, 0.9)
	var steel_dark = w._mat_color(Color(0.30, 0.32, 0.34), 0.35, 0.8)
	var enamel = w._mat_color(Color(0.68, 0.65, 0.54), 0.4, 0.1)
	var cream_fridge = w._mat_color(Color(0.72, 0.70, 0.62), 0.34, 0.12)
	var counter_top = w._mat_color(Color(0.62, 0.59, 0.51), 0.32, 0.05)
	var black_glass = w._mat_color(Color(0.012, 0.014, 0.018), 0.1, 0.55)
	var dark_plastic = w._mat_color(Color(0.07, 0.07, 0.075), 0.55)
	var ceramic = w._mat_color(Color(0.82, 0.80, 0.73), 0.22, 0.0)

	# ---------------- fridge
	w._box("Fridge", Vector3(-1.62, 0.91, -2.56), Vector3(0.70, 1.82, 0.66), cream_fridge, true)
	w._box("FridgeSeam", Vector3(-1.62, 1.23, -2.226), Vector3(0.69, 0.012, 0.008), dark_plastic, false)
	w._box("FridgeHandleTop", Vector3(-1.36, 1.43, -2.20), Vector3(0.03, 0.34, 0.045), steel, false)
	w._box("FridgeHandleBottom", Vector3(-1.36, 1.03, -2.20), Vector3(0.03, 0.30, 0.045), steel, false)
	w._box("FridgeTopVent", Vector3(-1.62, 1.78, -2.226), Vector3(0.5, 0.025, 0.006), w._mat_color(Color(0.5, 0.48, 0.42), 0.6), false)
	# notes & magnets on fridge door
	w._plane("FridgeNote", Vector3(-1.72, 1.43, -2.224), Vector2(0.31, 0.385), w._mat_uv("note_fridge.png", 0.95))
	w._plane("FridgePhoto", Vector3(-1.51, 1.05, -2.224), Vector2(0.19, 0.20), w._mat_uv("photo_frame.png", 0.92))
	var mag_cols := [Color(0.72, 0.18, 0.15), Color(0.82, 0.64, 0.18), Color(0.2, 0.4, 0.6), Color(0.27, 0.5, 0.32)]
	var mag_pos := [Vector3(-1.85, 1.605, -2.218), Vector3(-1.58, 1.61, -2.218), Vector3(-1.42, 1.13, -2.218), Vector3(-1.58, 0.97, -2.218)]
	for i in 4:
		w._box("FridgeMagnet", mag_pos[i], Vector3(0.035, 0.035, 0.018), w._mat_color(mag_cols[i], 0.5), false)
	w._add_hotspot("fridge", Vector3(-1.62, 1.05, -2.08), Vector3(0.76, 1.84, 0.26), "Холодильник")

	# ---------------- counter run
	w._box("KitchenKick", Vector3(1.615, 0.055, -2.66), Vector3(5.45, 0.10, 0.52), dark_plastic, false)
	w._box("KitchenBase", Vector3(1.615, 0.49, -2.60), Vector3(5.53, 0.76, 0.62), wood_cab, true)
	w._box("KitchenCounter", Vector3(1.615, 0.90, -2.585), Vector3(5.59, 0.06, 0.68), counter_top, true)
	w._box("KitchenBacksplash", Vector3(1.615, 1.29, -2.886), Vector3(5.55, 0.66, 0.026), tile, false)
	# front doors + handles
	for i in 6:
		var dx := -0.69 + i * 0.92
		w._box("CabDoor", Vector3(dx, 0.49, -2.278), Vector3(0.86, 0.66, 0.026), wood_cab, false)
		var hx := dx + (0.30 if i % 2 == 0 else -0.30)
		w._box("CabHandle", Vector3(hx, 0.74, -2.25), Vector3(0.16, 0.02, 0.03), steel, false)

	# ---------------- sink
	var sx := 0.0
	var sz := -2.60
	w._box("SinkRimBack", Vector3(sx, 0.941, sz - 0.20), Vector3(0.66, 0.022, 0.05), steel, false)
	w._box("SinkRimFront", Vector3(sx, 0.941, sz + 0.20), Vector3(0.66, 0.022, 0.05), steel, false)
	w._box("SinkRimL", Vector3(sx - 0.32, 0.941, sz), Vector3(0.05, 0.022, 0.44), steel, false)
	w._box("SinkRimR", Vector3(sx + 0.32, 0.941, sz), Vector3(0.05, 0.022, 0.44), steel, false)
	w._box("SinkBasin", Vector3(sx, 0.936, sz), Vector3(0.56, 0.012, 0.34), w._mat_color(Color(0.13, 0.15, 0.16), 0.18, 0.65), false)
	w._cyl("FaucetRiser", Vector3(sx, 1.055, -2.82), 0.018, 0.02, 0.25, steel, false, Vector3.ZERO, 12)
	w._cyl("FaucetSpout", Vector3(sx, 1.18, -2.71), 0.016, 0.016, 0.24, steel, false, Vector3(PI * 0.5, 0.0, 0.0), 12)
	w._cyl("FaucetTip", Vector3(sx, 1.155, -2.595), 0.014, 0.017, 0.06, steel, false, Vector3.ZERO, 12)
	w._cyl("FaucetHandle", Vector3(sx + 0.12, 0.965, -2.82), 0.03, 0.03, 0.03, steel, false, Vector3.ZERO, 12)

	# dish rack with plates
	w._box("DishTray", Vector3(0.85, 0.94, -2.66), Vector3(0.46, 0.02, 0.32), steel_dark, false)
	for i in 4:
		w._cyl("DishPlate", Vector3(0.69 + i * 0.075, 1.04, -2.66), 0.102, 0.102, 0.014, ceramic, false, Vector3(0.0, 0.0, PI * 0.5 + 0.12 * i), 20)
	w._cyl("DishBowlA", Vector3(0.98, 1.0, -2.74), 0.07, 0.045, 0.075, ceramic, false, Vector3.ZERO, 16)
	w._cyl("DishBowlB", Vector3(0.98, 0.98, -2.60), 0.065, 0.042, 0.07, ceramic, false, Vector3.ZERO, 16)
	# paper towel roll + dish soap
	w._cyl("PaperTowel", Vector3(-0.47, 1.045, -2.72), 0.055, 0.055, 0.235, w._mat_color(Color(0.84, 0.82, 0.76), 0.9), false, Vector3.ZERO, 16)
	w._cyl("PaperTowelRod", Vector3(-0.47, 1.075, -2.72), 0.018, 0.018, 0.29, wood_dark, false, Vector3.ZERO, 10)
	w._cyl("DishSoap", Vector3(-0.63, 1.035, -2.79), 0.025, 0.035, 0.21, w._mat_color(Color(0.25, 0.48, 0.30), 0.35), false, Vector3.ZERO, 12)
	w._cyl("DishSoapCap", Vector3(-0.63, 1.155, -2.79), 0.02, 0.02, 0.045, w._mat_color(Color(0.82, 0.8, 0.7), 0.5), false, Vector3.ZERO, 10)
	# mug, cutting board, utensil crock
	w._cyl("KitchenMug", Vector3(-0.82, 0.985, -2.54), 0.047, 0.042, 0.105, w._mat_color(Color(0.74, 0.66, 0.52), 0.3), false, Vector3.ZERO, 16)
	w._box("CuttingBoard", Vector3(1.36, 1.085, -2.853), Vector3(0.36, 0.28, 0.026), wood_dark, false, Vector3(-0.16, 0.0, 0.03))
	w._cyl("UtensilCrock", Vector3(2.28, 1.005, -2.82), 0.065, 0.055, 0.15, w._mat_color(Color(0.22, 0.25, 0.27), 0.4), false, Vector3.ZERO, 16)
	w._cyl("Spatula", Vector3(2.25, 1.185, -2.82), 0.012, 0.012, 0.22, wood_dark, false, Vector3(0.0, 0.0, 0.12), 8)
	w._cyl("Spoon", Vector3(2.32, 1.175, -2.83), 0.01, 0.01, 0.20, steel, false, Vector3(0.0, 0.0, -0.15), 8)

	# ---------------- microwave
	var mx := 1.86
	var my := 1.10
	w._box("Microwave", Vector3(mx, my, -2.64), Vector3(0.58, 0.34, 0.42), enamel, true)
	w._box("MicrowaveDoor", Vector3(mx - 0.085, my, -2.427), Vector3(0.37, 0.25, 0.012), black_glass, false)
	w._box("MicrowaveHandle", Vector3(mx + 0.135, my, -2.407), Vector3(0.024, 0.25, 0.038), steel, false)
	w._box("MicrowavePanel", Vector3(mx + 0.225, my, -2.426), Vector3(0.085, 0.25, 0.012), dark_plastic, false)
	w.microwave_label = w._label("MicrowaveDisplay", Vector3(mx + 0.225, my + 0.062, -2.414), "0:00", w.FONT_PIXEL, 12, Color(0.22, 0.62, 0.36), 0.0012)
	for i in 3:
		w._box("MicrowaveBtn", Vector3(mx + 0.21 + i * 0.022, my - 0.035 - i * 0.024, -2.416), Vector3(0.016, 0.014, 0.008), w._mat_color(Color(0.32, 0.32, 0.30), 0.5), false)
	w._add_hotspot("microwave", Vector3(mx, my, -2.23), Vector3(0.70, 0.48, 0.36), "Микроволновка")

	# ---------------- kettle + jar
	w._cyl("KettleBase", Vector3(2.56, 0.9425, -2.66), 0.105, 0.105, 0.025, dark_plastic, false, Vector3.ZERO, 18)
	w._cyl("KettleBody", Vector3(2.56, 1.06, -2.66), 0.078, 0.102, 0.21, steel, false, Vector3.ZERO, 18)
	w._cyl("KettleLid", Vector3(2.56, 1.172, -2.66), 0.072, 0.078, 0.025, dark_plastic, false, Vector3.ZERO, 16)
	w._sphere("KettleKnob", Vector3(2.56, 1.20, -2.66), 0.022, dark_plastic, Vector3(1.0, 0.8, 1.0))
	w._box("KettleHandle", Vector3(2.445, 1.095, -2.66), Vector3(0.035, 0.17, 0.035), dark_plastic, false, Vector3(0.0, 0.0, -0.12))
	w._cyl("KettleSpout", Vector3(2.665, 1.11, -2.66), 0.022, 0.035, 0.10, steel, false, Vector3(0.0, 0.0, -0.9), 12)
	w._cyl("SaltJar", Vector3(2.86, 1.01, -2.81), 0.04, 0.045, 0.15, w._mat_color(Color(0.76, 0.73, 0.63), 0.25), false, Vector3.ZERO, 14)
	w._cyl("SaltJarLid", Vector3(2.86, 1.092, -2.81), 0.042, 0.042, 0.025, wood_dark, false, Vector3.ZERO, 14)

	# ---------------- stove + range hood
	w._box("Cooktop", Vector3(3.28, 0.937, -2.60), Vector3(0.62, 0.014, 0.50), black_glass, false)
	for bx in [3.13, 3.43]:
		w._cyl("BurnerRing", Vector3(bx, 0.948, -2.60), 0.095, 0.095, 0.008, steel_dark, false, Vector3.ZERO, 20)
		w._cyl("BurnerCap", Vector3(bx, 0.954, -2.60), 0.04, 0.04, 0.01, w._mat_color(Color(0.05, 0.05, 0.055), 0.4, 0.6), false, Vector3.ZERO, 14)
	for k in 2:
		w._cyl("StoveKnob", Vector3(3.1 + k * 0.35, 0.875, -2.283), 0.028, 0.028, 0.022, dark_plastic, false, Vector3(PI * 0.5, 0.0, 0.0), 12)
	w._box("HoodBody", Vector3(3.28, 1.95, -2.66), Vector3(0.66, 0.14, 0.52), steel, false)
	w._box("HoodDuct", Vector3(3.28, 2.39, -2.72), Vector3(0.27, 0.68, 0.27), steel, false)
	w._box("HoodLip", Vector3(3.28, 1.875, -2.44), Vector3(0.66, 0.035, 0.07), steel_dark, false)
	for k in 3:
		w._box("HoodBtn", Vector3(3.12 + k * 0.06, 1.905, -2.397), Vector3(0.035, 0.02, 0.012), dark_plastic, false)
	var hood_panel_mat = w._mat_glow(Color(1.0, 0.85, 0.62), Color(1.0, 0.62, 0.30), 2.4, 0.4)
	w._box("HoodLamp", Vector3(3.44, 1.874, -2.60), Vector3(0.24, 0.012, 0.10), hood_panel_mat, false)
	var hood_spot: SpotLight3D = w._make_spot(Vector3(3.44, 1.86, -2.58), Vector3(-90.0, 0.0, 0.0), Color(1.0, 0.74, 0.46), 1.0, 2.8, 64.0, false)
	w._register_light("hood", [hood_spot], [hood_panel_mat], [2.4], [1.0], true, 0.06)

	# ---------------- upper cabinets
	w._box("UpperCabsLeft", Vector3(0.70, 1.975, -2.73), Vector3(3.70, 0.70, 0.34), wood_cab, false)
	for i in 4:
		var ux := -0.70 + i * 0.93
		w._box("UpperDoor", Vector3(ux, 1.975, -2.549), Vector3(0.89, 0.64, 0.024), wood_cab, false)
		var uhx := ux + (0.34 if i % 2 == 0 else -0.34)
		w._box("UpperHandle", Vector3(uhx, 1.715, -2.523), Vector3(0.14, 0.018, 0.028), steel, false)
	w._box("UpperCabsRight", Vector3(4.12, 1.975, -2.73), Vector3(0.52, 0.70, 0.34), wood_cab, false)
	w._box("UpperDoorRight", Vector3(4.12, 1.975, -2.549), Vector3(0.47, 0.64, 0.024), wood_cab, false)
	w._box("UpperHandleRight", Vector3(3.92, 1.715, -2.523), Vector3(0.14, 0.018, 0.028), steel, false)
	# under-cabinet light strip + task light
	var strip_mat = w._mat_glow(Color(1.0, 0.88, 0.68), Color(1.0, 0.68, 0.38), 3.4, 0.4)
	w._box("UnderCabStrip", Vector3(1.45, 1.615, -2.62), Vector3(2.0, 0.02, 0.07), strip_mat, false)
	var kitchen_spot: SpotLight3D = w._make_spot(Vector3(1.45, 1.575, -2.55), Vector3(-90.0, 0.0, 0.0), Color(1.0, 0.80, 0.56), 2.1, 4.4, 72.0, false)
	w._register_light("kitchen", [kitchen_spot], [strip_mat], [3.4], [2.1], true, 0.03)

	# ---------------- wall phone on the right end of the counter
	var px := 4.03
	var pz := -2.65
	var phone_plastic = w._mat_color(Color(0.14, 0.13, 0.12), 0.5, 0.15)
	w._box("LandlineBase", Vector3(px, 0.962, pz), Vector3(0.19, 0.065, 0.17), phone_plastic, false, Vector3(0.0, -0.08, 0.0))
	w._box("LandlineHandset", Vector3(px - 0.005, 1.01, pz - 0.01), Vector3(0.20, 0.042, 0.055), w._mat_color(Color(0.19, 0.18, 0.17), 0.45), false, Vector3(0.0, -0.08, 0.04))
	for r in 3:
		for c in 3:
			w._box("LandlineKey", Vector3(px - 0.045 + c * 0.035, 0.997, pz + 0.055 - r * 0.0 + r * 0.008), Vector3(0.022, 0.006, 0.018), w._mat_color(Color(0.55, 0.53, 0.47), 0.6), false, Vector3(0.0, -0.08, 0.0))
	w._box("LandlineLCD", Vector3(px + 0.055, 1.0, pz + 0.035), Vector3(0.055, 0.006, 0.028), w._mat_color(Color(0.32, 0.45, 0.32), 0.3), false)
	w._add_hotspot("phone_kitchen", Vector3(px, 1.02, -2.44), Vector3(0.34, 0.34, 0.36), "Телефон")
