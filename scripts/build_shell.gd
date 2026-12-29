class_name BuildShell
extends RefCounted
## Floors, ceilings, wall shells, wainscoting, trim, front door, bathroom door, corridor.


static func build(w) -> void:
	var floor_wood = w._mat_tri("floor_wood.png", 0.8, 0.5, "floor_wood_n.png")
	var tile_floor = w._mat_tri("tile_floor.png", 0.9, 0.38, "tile_floor_n.png")
	var ceiling = w._mat_tri("ceiling.png", 0.52, 0.95)
	var wall_liv = w._mat_tri("wall_living.png", 0.64, 0.9)
	var wall_hall = w._mat_tri("wall_hall.png", 0.7, 0.9)
	var bath_upper = w._mat_color(Color("#68766f"), 0.92)
	var tile_wall = w._mat_tri("tile_wall.png", 0.95, 0.3, "tile_wall_n.png")
	var wood_panel = w._mat_tri("wood_panel.png", 0.82, 0.62)
	var concrete = w._mat_tri("concrete.png", 0.5, 0.92, "concrete_n.png")
	var trim = w._mat_color(Color(0.115, 0.08, 0.06), 0.55)
	var door_metal = w._mat_color(Color(0.15, 0.21, 0.20), 0.5, 0.35)
	var door_metal_dark = w._mat_color(Color(0.10, 0.15, 0.145), 0.52, 0.35)
	var door_wood = w._mat_tri("wood_table.png", 1.15, 0.58, "wood_table_n.png", Color(1.05, 0.95, 0.86))
	var brass = w._mat_color(Color(0.62, 0.48, 0.24), 0.32, 0.85)
	var steel = w._mat_color(Color(0.55, 0.58, 0.60), 0.28, 0.9)
	var frosted = w._mat_color(Color(0.55, 0.64, 0.61), 0.35, 0.0)
	frosted.emission_enabled = true
	frosted.emission = Color(0.35, 0.45, 0.42)
	frosted.emission_energy_multiplier = 0.12

	# ---------------- floors & ceilings
	w._box("HallFloor", Vector3(-4.0, -0.05, 0.0), Vector3(3.52, 0.1, 2.82), floor_wood)
	w._box("LivingFloor", Vector3(1.23, -0.05, 0.0), Vector3(7.26, 0.1, 6.12), floor_wood)
	w._box("BathFloor", Vector3(-4.3, -0.05, 2.705), Vector3(2.92, 0.1, 2.75), tile_floor)
	w._box("CorridorFloor", Vector3(-6.55, -0.05, 0.0), Vector3(1.9, 0.1, 2.76), concrete)
	w._box("HallCeiling", Vector3(-4.0, 2.75, 0.0), Vector3(3.52, 0.1, 2.82), ceiling, false)
	w._box("LivingCeiling", Vector3(1.23, 2.85, 0.0), Vector3(7.26, 0.1, 6.12), ceiling, false)
	w._box("BathCeiling", Vector3(-4.3, 2.65, 2.705), Vector3(2.92, 0.1, 2.75), wall_hall, false)
	w._box("BathCeilingSkin", Vector3(-4.3, 2.594, 2.705), Vector3(2.62, 0.02, 2.62), ceiling, false)
	w._box("CorridorCeiling", Vector3(-6.55, 2.75, 0.0), Vector3(1.9, 0.1, 2.76), concrete, false)

	# ---------------- hall walls
	# west wall with front-door opening z[-0.48, 0.48], h 2.04
	w._box("HallWestN", Vector3(-5.68, 1.35, -0.905), Vector3(0.16, 2.7, 0.85), wall_hall)
	w._box("HallWestS", Vector3(-5.68, 1.35, 0.905), Vector3(0.16, 2.7, 0.85), wall_hall)
	w._box("HallWestTop", Vector3(-5.68, 2.37, 0.0), Vector3(0.16, 0.66, 0.96), wall_hall)
	w._box("HallNorth", Vector3(-4.08, 1.35, -1.33), Vector3(3.36, 2.7, 0.16), wall_hall)
	# south wall = bathroom north wall. Visual layer 2 so it never blocks the mirror camera.
	w._box("HallSouthW", Vector3(-5.22, 1.35, 1.33), Vector3(1.08, 2.7, 0.16), wall_hall, true, Vector3.ZERO, 2)
	w._box("HallSouthE", Vector3(-3.06, 1.35, 1.33), Vector3(1.32, 2.7, 0.16), wall_hall, true, Vector3.ZERO, 2)
	w._box("HallSouthTop", Vector3(-4.2, 2.37, 1.33), Vector3(0.96, 0.66, 0.16), wall_hall, true, Vector3.ZERO, 2)

	# ---------------- shared wall hall/living, arch z[-0.15, 1.05], h 2.15
	w._box("SharedWallN", Vector3(-2.32, 1.4, -1.565), Vector3(0.16, 2.8, 2.83), wall_liv)
	w._box("SharedWallS", Vector3(-2.32, 1.4, 2.015), Vector3(0.16, 2.8, 1.93), wall_liv)
	w._box("SharedWallTop", Vector3(-2.32, 2.475, 0.45), Vector3(0.16, 0.65, 1.2), wall_liv)

	# ---------------- living walls
	w._box("LivingNorth", Vector3(1.19, 1.4, -2.98), Vector3(7.18, 2.8, 0.16), wall_liv)
	w._box("LivingSouth", Vector3(1.19, 1.4, 2.98), Vector3(7.18, 2.8, 0.16), wall_liv)
	# east wall with window opening z[1.35, 2.65], y[1.05, 2.25]
	w._box("LivingEastN", Vector3(4.78, 1.4, -0.855), Vector3(0.16, 2.8, 4.41), wall_liv)
	w._box("LivingEastS", Vector3(4.78, 1.4, 2.855), Vector3(0.16, 2.8, 0.41), wall_liv)
	w._box("LivingEastBelow", Vector3(4.78, 0.525, 2.0), Vector3(0.16, 1.05, 1.3), wall_liv)
	w._box("LivingEastAbove", Vector3(4.78, 2.525, 2.0), Vector3(0.16, 0.55, 1.3), wall_liv)

	# ---------------- bathroom walls (plaster above tiles)
	w._box("BathWest", Vector3(-5.68, 1.3, 2.705), Vector3(0.16, 2.6, 2.75), bath_upper)
	w._box("BathEast", Vector3(-2.92, 1.3, 2.705), Vector3(0.16, 2.6, 2.75), bath_upper)
	w._box("BathSouth", Vector3(-4.3, 1.3, 4.08), Vector3(2.92, 2.6, 0.16), bath_upper)

	# tile wainscot in bathroom (1.55 m high)
	w._box("BathTileW", Vector3(-5.5875, 0.775, 2.705), Vector3(0.025, 1.55, 2.59), tile_wall, false)
	w._box("BathTileE", Vector3(-3.0125, 0.775, 2.705), Vector3(0.025, 1.55, 2.59), tile_wall, false)
	w._box("BathTileS", Vector3(-4.3, 0.775, 3.9875), Vector3(2.59, 1.55, 0.025), tile_wall, false)
	w._box("BathTileNW", Vector3(-5.14, 0.775, 1.4225), Vector3(0.90, 1.55, 0.025), tile_wall, false, Vector3.ZERO, 2)
	w._box("BathTileNE", Vector3(-3.36, 0.775, 1.4225), Vector3(0.70, 1.55, 0.025), tile_wall, false, Vector3.ZERO, 2)

	# ---------------- hall wainscot + chair rail
	w._box("HallWainscotN", Vector3(-4.0, 0.5, -1.235), Vector3(3.16, 1.0, 0.03), wood_panel, false)
	w._box("HallWainscotSW", Vector3(-5.14, 0.5, 1.235), Vector3(0.88, 1.0, 0.03), wood_panel, false, Vector3.ZERO, 2)
	w._box("HallWainscotSE", Vector3(-3.06, 0.5, 1.235), Vector3(1.28, 1.0, 0.03), wood_panel, false, Vector3.ZERO, 2)
	w._box("HallWainscotW", Vector3(-2.415, 0.5, -0.70), Vector3(0.03, 1.0, 1.06), wood_panel, false, Vector3.ZERO, 2)
	w._box("HallRailN", Vector3(-4.0, 1.015, -1.228), Vector3(3.16, 0.045, 0.055), trim, false)
	w._box("HallRailSW", Vector3(-5.14, 1.015, 1.228), Vector3(0.88, 0.045, 0.055), trim, false, Vector3.ZERO, 2)
	w._box("HallRailSE", Vector3(-3.06, 1.015, 1.228), Vector3(1.28, 0.045, 0.055), trim, false, Vector3.ZERO, 2)
	w._box("HallRailW", Vector3(-2.422, 1.015, -0.70), Vector3(0.055, 0.045, 1.06), trim, false, Vector3.ZERO, 2)

	# ---------------- trim: arch, front door, bathroom door
	# arch (hall <-> living)
	w._box("ArchJambN", Vector3(-2.32, 1.085, -0.18), Vector3(0.22, 2.19, 0.07), trim, false)
	w._box("ArchJambS", Vector3(-2.32, 1.085, 1.08), Vector3(0.22, 2.19, 0.07), trim, false)
	w._box("ArchHead", Vector3(-2.32, 2.165, 0.45), Vector3(0.22, 0.07, 1.32), trim, false)
	# front door frame
	w._box("FrontJambN", Vector3(-5.585, 1.03, -0.505), Vector3(0.07, 2.1, 0.07), trim, false)
	w._box("FrontJambS", Vector3(-5.585, 1.03, 0.505), Vector3(0.07, 2.1, 0.07), trim, false)
	w._box("FrontHead", Vector3(-5.585, 2.075, 0.0), Vector3(0.07, 0.07, 1.08), trim, false)
	# bathroom door frame (on layer-2 wall)
	w._box("BathJambW", Vector3(-4.705, 1.03, 1.26), Vector3(0.07, 2.1, 0.22), trim, false, Vector3.ZERO, 2)
	w._box("BathJambE", Vector3(-3.695, 1.03, 1.26), Vector3(0.07, 2.1, 0.22), trim, false, Vector3.ZERO, 2)
	w._box("BathHead", Vector3(-4.2, 2.075, 1.26), Vector3(1.08, 0.07, 0.22), trim, false, Vector3.ZERO, 2)

	# ---------------- corridor outside the apartment (seen while front door is open)
	w._box("CorridorWest", Vector3(-7.5, 1.35, 0.0), Vector3(0.16, 2.7, 2.92), concrete)
	w._box("CorridorNorth", Vector3(-6.58, 1.35, -1.38), Vector3(1.96, 2.7, 0.16), concrete)
	w._box("CorridorSouth", Vector3(-6.58, 1.35, 1.38), Vector3(1.96, 2.7, 0.16), concrete)
	# neighbour's door
	w._box("NeighbourDoor", Vector3(-7.40, 1.04, 0.1), Vector3(0.05, 2.06, 0.92), door_metal_dark, false)
	w._box("NeighbourDoorFrameT", Vector3(-7.385, 2.09, 0.1), Vector3(0.07, 0.07, 1.06), trim, false)
	w._box("NeighbourDoorFrameL", Vector3(-7.385, 1.03, -0.41), Vector3(0.07, 2.1, 0.07), trim, false)
	w._box("NeighbourDoorFrameR", Vector3(-7.385, 1.03, 0.61), Vector3(0.07, 2.1, 0.07), trim, false)
	w._box("NeighbourDoorPlate", Vector3(-7.365, 1.72, 0.1), Vector3(0.02, 0.16, 0.34), brass, false)
	w._label("NeighbourNumber", Vector3(-7.348, 1.72, 0.1), "405", w.FONT_PIXEL, 28, Color(0.12, 0.10, 0.08), 0.0022, Vector3(0.0, PI * 0.5, 0.0))
	# pipes + fuse box for some corridor texture
	w._box("CorridorPipe", Vector3(-7.38, 0.25, -1.2), Vector3(0.06, 0.06, 2.4), steel, false)
	w._box("CorridorFuse", Vector3(-6.2, 1.55, 1.285), Vector3(0.36, 0.48, 0.10), w._mat_color(Color(0.24, 0.26, 0.25), 0.6, 0.3), false)
	w._box("CorridorFuseDoor", Vector3(-6.2, 1.55, 1.225), Vector3(0.30, 0.42, 0.02), w._mat_color(Color(0.30, 0.32, 0.30), 0.55, 0.35), false)

	# corridor bulkhead lamp
	w._box("CorridorLampBase", Vector3(-6.55, 2.60, 0.0), Vector3(0.34, 0.08, 0.26), w._mat_color(Color(0.16, 0.14, 0.11), 0.5, 0.5), false)
	var lamp_mat = w._mat_glow(Color(1.0, 0.82, 0.55), Color(1.0, 0.62, 0.28), 6.0, 0.4)
	w._sphere("CorridorBulb", Vector3(-6.55, 2.51, 0.0), 0.105, lamp_mat, Vector3(1.0, 0.72, 1.0))
	var corridor_light: OmniLight3D = w._make_omni(Vector3(-6.55, 2.36, 0.0), Color(1.0, 0.68, 0.36), 1.15, 4.6, true)
	w._register_light("corridor", [corridor_light], [lamp_mat], [6.0], [1.15], true, 0.45)

	# ---------------- front door
	var fp := Node3D.new()
	fp.name = "FrontDoorPivot"
	fp.position = Vector3(-5.67, 0.0, -0.47)
	w.add_child(fp)
	w.front_door_pivot = fp
	var fbody := AnimatableBody3D.new()
	fbody.name = "FrontDoorBody"
	fbody.sync_to_physics = false
	fbody.collision_layer = 1
	fbody.collision_mask = 0
	fp.add_child(fbody)
	var fshape := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(0.06, 2.02, 0.94)
	fshape.shape = fbox
	fshape.position = Vector3(0.0, 1.01, 0.47)
	fbody.add_child(fshape)
	w._box("FrontDoorSlab", Vector3(0.0, 1.01, 0.47), Vector3(0.06, 2.02, 0.94), door_metal, false, Vector3.ZERO, 1, fbody)
	# recessed panels on the inside (+X) and outside (-X)
	for sx in [0.034, -0.034]:
		w._box("FrontPanelUpper", Vector3(sx, 1.46, 0.47), Vector3(0.012, 0.62, 0.70), door_metal_dark, false, Vector3.ZERO, 1, fbody)
		w._box("FrontPanelLower", Vector3(sx, 0.55, 0.47), Vector3(0.012, 0.62, 0.70), door_metal_dark, false, Vector3.ZERO, 1, fbody)
	w._box("FrontHandlePlate", Vector3(0.044, 1.00, 0.82), Vector3(0.018, 0.22, 0.055), brass, false, Vector3.ZERO, 1, fbody)
	w._box("FrontHandleLever", Vector3(0.068, 1.02, 0.79), Vector3(0.028, 0.03, 0.132), brass, false, Vector3.ZERO, 1, fbody)
	w._cyl("FrontDeadbolt", Vector3(0.052, 1.27, 0.82), 0.036, 0.036, 0.024, brass, false, Vector3(0.0, 0.0, PI * 0.5), 14, fbody)
	w._cyl("FrontPeephole", Vector3(0.05, 1.60, 0.47), 0.022, 0.022, 0.02, brass, false, Vector3(0.0, 0.0, PI * 0.5), 12, fbody)
	w._box("FrontLockBox", Vector3(0.037, 1.36, 0.82), Vector3(0.014, 0.09, 0.07), w._mat_color(Color(0.28, 0.26, 0.22), 0.4, 0.6), false, Vector3.ZERO, 1, fbody)
	# door chain plate (visual)
	w._box("FrontChainPlate", Vector3(0.04, 1.52, 0.18), Vector3(0.014, 0.05, 0.08), steel, false, Vector3.ZERO, 1, fbody)

	# invisible blocker in the open doorway
	var blocker := StaticBody3D.new()
	blocker.name = "FrontDoorBlocker"
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	w.add_child(blocker)
	var bshape := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(0.12, 2.04, 1.04)
	bshape.shape = bbox
	bshape.position = Vector3(-5.76, 1.02, 0.0)
	blocker.add_child(bshape)
	w.front_blocker = bshape

	# ---------------- bathroom door (hinge west, swings into the bathroom)
	var bp := Node3D.new()
	bp.name = "BathDoorPivot"
	bp.position = Vector3(-4.68, 0.0, 1.33)
	w.add_child(bp)
	w.bath_door_pivot = bp
	var bbody := AnimatableBody3D.new()
	bbody.name = "BathDoorBody"
	bbody.sync_to_physics = false
	bbody.collision_layer = 1
	bbody.collision_mask = 0
	bp.add_child(bbody)
	var cshape := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(0.94, 2.02, 0.055)
	cshape.shape = cbox
	cshape.position = Vector3(0.47, 1.01, 0.0)
	bbody.add_child(cshape)
	w._box("BathDoorSlab", Vector3(0.47, 1.01, 0.0), Vector3(0.94, 2.02, 0.055), door_wood, false, Vector3.ZERO, 1, bbody)
	for sz in [0.032, -0.032]:
		w._box("BathDoorUpperPanel", Vector3(0.47, 1.52, sz), Vector3(0.58, 0.46, 0.012), frosted, false, Vector3.ZERO, 1, bbody)
		w._box("BathDoorLowerPanel", Vector3(0.47, 0.58, sz), Vector3(0.62, 0.66, 0.012), door_metal_dark, false, Vector3.ZERO, 1, bbody)
		w._box("BathHandlePlate", Vector3(0.86, 1.0, sz * 1.15), Vector3(0.05, 0.18, 0.014), steel, false, Vector3.ZERO, 1, bbody)
		w._box("BathHandleLever", Vector3(0.82, 1.02, sz * 1.75), Vector3(0.11, 0.026, 0.028), steel, false, Vector3.ZERO, 1, bbody)
		w._cyl("BathLock", Vector3(0.86, 1.22, sz * 1.25), 0.024, 0.024, 0.018, steel, false, Vector3(PI * 0.5, 0.0, 0.0), 12, bbody)
