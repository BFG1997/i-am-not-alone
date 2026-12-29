class_name Interactable
extends Area3D
## Ray-pickable hotspot on interaction layer 8 (value 128). Does not block movement.

const LAYER := 128

var id := ""
var prompt_text := "Осмотреть"
var enabled := true
var handler := Callable()


func setup(new_id: String, size: Vector3, prompt: String, on_use: Callable) -> Interactable:
	id = new_id
	prompt_text = prompt
	# Callbacks are written as func(id: String); bind the id so interact() can call them plainly.
	handler = on_use.bind(new_id) if on_use.is_valid() else Callable()
	name = "Hotspot_" + new_id
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false
	monitorable = true
	input_ray_pickable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	return self


## Called by the player when E is pressed while this hotspot is in focus.
func interact() -> void:
	if not enabled:
		return
	if handler.is_valid():
		handler.call()


func get_prompt() -> String:
	return prompt_text


func set_prompt(text: String) -> void:
	if prompt_text != text:
		prompt_text = text
