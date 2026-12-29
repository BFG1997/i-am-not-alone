class_name GameWorld
extends WorldBase
## Game-specific wrapper around WorldBase: reset-to-start state, prop helpers and door tween ownership.
## Everything geometric lives in the static builders (build_*.gd); this class only adds run state.

var _door_tweens: Dictionary = {}
var _default_flicker: Dictionary = {}


# ------------------------------------------------------------------ door tween ownership
## Door animations may overlap (reset while a door is mid-swing, pause/restart, test tours).
## Kill the previous tween per door so the latest call always wins.
func _replace_door_tween(key: String) -> void:
	var old: Tween = _door_tweens.get(key)
	if old != null and old.is_valid():
		old.kill()
	_door_tweens.erase(key)


func _kill_all_door_tweens() -> void:
	for key in _door_tweens.keys():
		var tw: Tween = _door_tweens[key]
		if tw != null and tw.is_valid():
			tw.kill()
	_door_tweens.clear()


func animate_front_door(open: bool, duration: float) -> Tween:
	_replace_door_tween("front")
	var tw := super.animate_front_door(open, duration)
	_door_tweens["front"] = tw
	return tw


func animate_bath_door(open: bool, duration: float) -> Tween:
	_replace_door_tween("bath")
	var tw := super.animate_bath_door(open, duration)
	_door_tweens["bath"] = tw
	return tw


func animate_mirror_door(open: bool, duration: float) -> Tween:
	_replace_door_tween("mirror")
	var tw := super.animate_mirror_door(open, duration)
	_door_tweens["mirror"] = tw
	return tw


# ------------------------------------------------------------------ run state
## Put the whole apartment back to the "just walked in" state.
## Called on boot, on returning to the title and at the start of every run.
func reset_for_new_game() -> void:
	_kill_all_door_tweens()

	# Doors.
	if front_door_pivot != null:
		front_door_pivot.rotation.y = deg_to_rad(78.0)
	if front_blocker != null:
		front_blocker.set_deferred("disabled", false)
	if bath_door_pivot != null:
		bath_door_pivot.rotation.y = 0.0
	bath_door_open = false
	if mirror_door_pivot != null:
		mirror_door_pivot.rotation.y = 0.0
	mirror_door_open = false

	# Props.
	if pill_bottle != null:
		pill_bottle.visible = true
	reset_meal()
	if mirror_message != null:
		mirror_message.visible = false
	if microwave_label != null:
		microwave_label.text = "0:00"
	if clock_label != null:
		clock_label.text = "02:17"
	set_mirror_ghost(0.0)
	mirror_allowed = true
	if apparition != null:
		apparition.set_mode(Apparition.Mode.HIDDEN)

	# TV + lights.
	set_tv(0.0, 0.0, 0.0)
	if tv_light != null:
		tv_light.omni_range = 5.8
	if lights.has("tv"):
		lights["tv"]["base"] = [1.9]
	if _default_flicker.is_empty():
		for key in lights.keys():
			_default_flicker[key] = float(lights[key]["flicker"])
	for key in lights.keys():
		var e: Dictionary = lights[key]
		e["flicker"] = float(_default_flicker.get(key, 0.0))
		e["kick"] = 0.0
		e["kick_amp"] = 0.0
		e["on"] = key != "tv"

	# Interaction hotspots: defaults from the builders, minus the ones gated by story.
	for id in hotspots.keys():
		var hs: Interactable = hotspots[id]
		hs.enabled = true
		hs.set_prompt("Осмотреть")
	set_hotspot("front_door", "Закрыть дверь", true)
	set_hotspot("bathroom_door", "Открыть дверь в ванную", true)
	set_hotspot("phone_hall", "Телефон", false)
	set_hotspot("poster", "Объявление", true)
	set_hotspot("fridge", "Холодильник", true)
	set_hotspot("microwave", "Микроволновка", true)
	set_hotspot("table", "Стол", true)
	set_hotspot("tv", "Телевизор", true)
	set_hotspot("photo", "Фотография", true)
	set_hotspot("poster_idol", "Плакат", true)
	set_hotspot("poster_coffee", "Плакат", true)
	set_hotspot("calendar", "Календарь", true)
	set_hotspot("window", "Окно", true)
	set_hotspot("phone_kitchen", "Телефон", true)
	set_hotspot("mirror_cabinet", "Зеркальный шкафчик", true)
	set_hotspot("pill", "Принять таблетку", false)


# ------------------------------------------------------------------ meal props
func show_plate() -> void:
	if meal_plate != null:
		meal_plate.visible = true
	if meal_food != null:
		meal_food.visible = true
	if meal_spoon != null:
		meal_spoon.visible = false


func show_note_table() -> void:
	if note_table != null:
		note_table.visible = true
