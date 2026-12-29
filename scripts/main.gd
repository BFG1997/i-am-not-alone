extends Node
## Director of "КВАРТИРА 404": owns game state, story phases, timers, endings and test modes.

enum State { TITLE, INTRO, PLAY, PHONE, CUTSCENE, MIRROR, CHASE, PAUSE, ENDING }

const SETTINGS_PATH := "user://settings.cfg"

const SMS_HALL := [
	{"time": "02:14", "text": "ты уже дома?"},
	{"time": "02:14", "text": "закрой дверь на цепочку. пожалуйста."},
	{"time": "02:15", "text": "я не одна. она уже в квартире."},
	{"time": "02:15", "text": "разогрей ужин. потом выпей таблетку из аптечки в ванной."},
	{"time": "02:16", "text": "и не смотри в зеркало. что бы ты ни увидел(а)."},
	{"time": "02:16", "text": "прости."},
]

const SMS_KITCHEN := [
	{"time": "02:31", "text": "это не я тебе писала."},
	{"time": "02:31", "text": "я не в квартире. я уже три недели как не в квартире."},
	{"time": "02:32", "text": "она в ванной. она везде."},
	{"time": "02:32", "text": "БЕГИ К ДВЕРИ. НЕ ОБОРАЧИВАЙСЯ."},
]

const NOTE_TABLE_TEXT := "Теперь таблетка.\nАптечка в ванной.\nИ пожалуйста,\nНЕ СМОТРИ В ЗЕРКАЛО.\n— Л."

const INTRO_LINES := [
	"# 29 ДЕКАБРЯ 1998 ГОДА",
	"02:17",
	"",
	"Ты возвращаешься после ночной смены.",
	"Дверь в квартиру открыта. Кто-то уже дома.",
]

const COMMENTS := {
	"tv": "Телевизор. По всем каналам — только шум.",
	"fridge": "Холодильник гудит. Внутри — банка маринада и полбатона.",
	"photo": "Мы с Леной. Ей здесь семнадцать, мне — двадцать два.",
	"poster_idol": "Плакат с Микой. Лена фанатела от неё в школе.",
	"poster_coffee": "«Кофе — это ритуал». Реклама из старого журнала.",
	"calendar": "Декабрь 1998-го. Двадцать третье число обведено. Больше ничего.",
	"window": "Дождь. Двор пустой. В окне напротив — ни одного огня.",
	"poster": "«ПРОПАЛА БЕЗ ВЕСТИ». Лена. Три недели назад.",
	"phone_kitchen": "Гудка нет. Телефон молчит.",
	"phone_hall": "Телефон. Экран погас.",
	"front_door": "Дверь закрыта на цепочку. Так спокойнее.",
}

const ENDING_INDEX := {"bad": 1, "good": 2, "marked": 3}

var world: GameWorld
var player: Player
var ui: GameUI
var state: State = State.TITLE
var prev_state: State = State.PLAY

# Story phase:
# 0 door open → 1 SMS unread → 2 need microwave → 3 meal ready → 4 need to eat
# 5 need pill → 6 mirror confrontation → 7 kitchen phone ringing → 8 chase → 9 finished
var phase := 0
var marked := false

var _heating := false
var _microwave_t := 0.0
var _knock_done := false
var _tv_on_done := false
var _cabinet_open := false
var _microwave_cd := 0.0

# Mirror confrontation
var _mirror_delay := 0.0
var _mirror_elapsed := 0.0
var _mirror_stare := 0.0
var _mirror_look_time := 0.0
var _mirror_away := 0.0
var _ghost_base := Vector3.ZERO
var _ghost_dir := Vector3(0, 0, 1)

# Chase
var _chase_time := 0.0
var _ghost_pending := false
var _ghost_delay := 0.0
var _chase_warn_t := 0.0
var _hb_timer := 0.0
var _play_time := 0.0

# Shake / flashes
var _shaking := false
var _shake_time := 0.0
var _shake_amp := 0.0

var _unlocked: Array = []
var _last_ending := ""
var _smoke := false
var _tour := false
var _busy := false

# Smoke-test helpers
var _smoke_ok := true
var _smoke_log: Array = []


func _enter_tree() -> void:
	_register_inputs()


func _register_inputs() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"interact": [KEY_E],
	}
	for action in keys.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for kc in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = kc
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)
	# Make the standard menu actions respond to WASD/E as well.
	var extra := {
		"ui_up": [KEY_W],
		"ui_down": [KEY_S],
		"ui_left": [KEY_A],
		"ui_right": [KEY_D],
		"ui_accept": [KEY_E, KEY_SPACE, KEY_ENTER],
	}
	for action in extra.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for kc in extra[action]:
			var ev2 := InputEventKey.new()
			ev2.physical_keycode = kc
			if not InputMap.action_has_event(action, ev2):
				InputMap.action_add_event(action, ev2)


func _load_config() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	if err == OK:
		ui.settings["volume"] = float(cfg.get_value("settings", "volume", 0.85))
		ui.settings["sensitivity"] = float(cfg.get_value("settings", "sensitivity", 1.0))
		ui.settings["vhs"] = float(cfg.get_value("settings", "vhs", 1.0))
		ui.settings["fullscreen"] = bool(cfg.get_value("settings", "fullscreen", false))
		var arr = cfg.get_value("progress", "endings", [])
		if arr is Array:
			_unlocked = []
			for e in arr:
				_unlocked.append(str(e))
	ui.set_settings(ui.settings)


func _save_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "volume", float(ui.settings["volume"]))
	cfg.set_value("settings", "sensitivity", float(ui.settings["sensitivity"]))
	cfg.set_value("settings", "vhs", float(ui.settings["vhs"]))
	cfg.set_value("settings", "fullscreen", bool(ui.settings["fullscreen"]))
	cfg.set_value("progress", "endings", _unlocked)
	cfg.save(SETTINGS_PATH)


func _apply_settings() -> void:
	Sound.set_master_volume(float(ui.settings["volume"]))
	player.mouse_sensitivity = Player.MOUSE_BASE * float(ui.settings["sensitivity"])
	ui.set_vhs_strength(float(ui.settings["vhs"]))
	var want_full := bool(ui.settings["fullscreen"])
	if DisplayServer.get_name() != "headless":
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if want_full != is_full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if want_full else DisplayServer.WINDOW_MODE_WINDOWED)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--smoke-test":
			_smoke = true
		elif a == "--tour":
			_tour = true
		elif a.begins_with("--tour-dir="):
			_tour_dir = a.substr("--tour-dir=".length())

	Sound.stop_all(0.0)
	_ensure_scene()
	_load_config()
	_apply_settings()
	_connect_ui()
	ui.set_settings(ui.settings)
	world.set_player(player)
	player.prompt_changed.connect(_on_prompt_changed)
	player.camera.current = true

	# Ambience bed.
	Sound.loop_start("amb_rain_loop", -9.0, "Ambience", 0.0)
	Sound.loop_start("amb_drone_loop", -13.0, "Music", 0.0)
	Sound.loop_start("fridge_hum_loop", -22.0, "Ambience", 0.0)
	Sound.loop_start("hum_bathroom_loop", -26.0, "Ambience", 0.0)
	Sound.loop_start("clock_tick_loop", -17.0, "Ambience", 0.0)

	_to_title_now()
	_apply_display_mode()

	if _smoke:
		Engine.time_scale = 4.0
		_run_smoke.call_deferred()
	elif _tour:
		_run_tour.call_deferred()


var _tour_dir := ""


func _ensure_scene() -> void:
	world = GameWorld.new()
	world.name = "Apartment"
	add_child(world)
	player = Player.new()
	player.name = "Player"
	add_child(player)
	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)


func _apply_display_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if bool(ui.settings["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _connect_ui() -> void:
	ui.start_game.connect(_on_start_game)
	ui.resume.connect(_on_resume)
	ui.restart.connect(_on_restart)
	ui.to_menu.connect(_on_to_menu)
	ui.quit_game.connect(_on_quit)
	ui.settings_changed.connect(_on_settings_changed)
	ui.settings_closed.connect(_on_settings_closed)
	world.interact_requested.connect(_on_interact)


func _on_settings_changed() -> void:
	_apply_settings()
	_save_config()


func _on_settings_closed() -> void:
	_save_config()


func _on_quit() -> void:
	_save_config()
	get_tree().quit()


# ======================================================================= title / new run
func _set_title_pose() -> void:
	player.teleport(Vector3(-3.86, 0.02, 0.42), 0.0, 0.0)
	player.look_at_point(Vector3(-6.15, 1.30, 0.02))
	player.camera.fov = Player.BASE_FOV


func _to_title_now() -> void:
	state = State.TITLE
	_heating = false
	_mirror_delay = 0.0
	_shaking = false
	if player.camera != null:
		player.camera.h_offset = 0.0
		player.camera.v_offset = 0.0
	world.reset_for_new_game()
	world.set_hotspot("phone_kitchen", "Телефон", true)
	world.set_hotspot("phone_hall", "Телефон", false)
	_set_title_pose()
	player.set_active(false)
	ui.show_title()
	ui.set_terror(0.0)
	ui.clear_subtitle()
	if not _smoke:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_start_game() -> void:
	if state != State.TITLE:
		return
	state = State.INTRO
	Sound.play("ui_select", -8.0, 1.0)
	if not _smoke:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await ui.fade_to(1.0, 0.45)
	ui.show_intro_card(INTRO_LINES)
	await ui.intro_finished
	await get_tree().create_timer(0.35).timeout
	_begin_run()
	Sound.play("door_creak", -16.0, 0.8)
	await ui.fade_to(0.0, 1.0)


func _begin_run() -> void:
	_play_time = 0.0
	phase = 0
	marked = false
	_heating = false
	_microwave_t = 0.0
	_knock_done = false
	_tv_on_done = false
	_cabinet_open = false
	_mirror_delay = 0.0
	_mirror_elapsed = 0.0
	_mirror_stare = 0.0
	_mirror_look_time = 0.0
	_mirror_away = 0.0
	_chase_time = 0.0
	_ghost_pending = false
	_chase_warn_t = 0.0
	_shaking = false
	player.camera.h_offset = 0.0
	player.camera.v_offset = 0.0
	Sound.loop_stop("chase_music_loop", 0.15)
	Sound.loop_stop("heartbeat_loop", 0.15)
	Sound.loop_stop("tv_static_loop", 0.15)
	Sound.loop_stop("phone_ring_loop", 0.1)
	Sound.loop_stop("microwave_hum_loop", 0.1)
	Sound.loop_stop("mirror_whisper_loop", 0.15)
	world.reset_for_new_game()
	ui.reset_transient()
	ui.set_terror(0.0)
	ui.set_blackout(false, 0.0)
	ui.set_objective("Закрой дверь на цепочку")
	ui.set_osd_play("PLAY", true)
	player.teleport(world.get_player_start(), 0.0, 0.0)
	player.look_at_point(Vector3(-5.66, 1.34, 0.02))
	ui.show_hud()
	state = State.PLAY
	player.set_active(true)
	if not _smoke:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.refresh_focus()


func _on_prompt_changed(text: String) -> void:
	ui.set_prompt(text)


func _on_resume() -> void:
	if state != State.PAUSE:
		return
	ui.hide_pause()
	state = prev_state
	player.set_active(true)
	if not _smoke:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.refresh_focus()


func _pause_game() -> void:
	if state != State.PLAY and state != State.MIRROR and state != State.CHASE:
		return
	prev_state = state
	state = State.PAUSE
	player.set_active(false)
	ui.show_pause()
	if not _smoke:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if state == State.PLAY or state == State.MIRROR or state == State.CHASE:
			if not ui.is_modal_open():
				get_viewport().set_input_as_handled()
				_pause_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _smoke or _tour:
			return
		if state == State.PLAY or state == State.MIRROR or state == State.CHASE:
			if not ui.is_modal_open():
				_pause_game()


func _on_restart() -> void:
	_restart_game()


func _restart_game() -> void:
	ui.hide_pause()
	ui.ending_root.visible = false
	ui.reset_transient()
	ui.set_terror(0.0)
	_apply_settings()
	await ui.fade_to(1.0, 0.22)
	Sound.play("tape_stop", -14.0, 1.1)
	_begin_run()
	await get_tree().create_timer(0.15).timeout
	await ui.fade_to(0.0, 0.75)


func _on_to_menu() -> void:
	ui.hide_pause()
	ui.ending_root.visible = false
	ui.reset_transient()
	await ui.fade_to(1.0, 0.22)
	Sound.loop_stop("chase_music_loop", 0.15)
	Sound.loop_stop("heartbeat_loop", 0.15)
	Sound.loop_stop("tv_static_loop", 0.15)
	Sound.loop_stop("phone_ring_loop", 0.1)
	Sound.loop_stop("mirror_whisper_loop", 0.15)
	_to_title_now()


# ======================================================================= interactions
func _on_interact(id: String) -> void:
	if state == State.CHASE:
		if id == "front_door":
			_escape_sequence()
		return
	if state != State.PLAY:
		return
	match id:
		"front_door":
			if phase == 0:
				_close_front_door()
			else:
				_comment(id)
		"phone_hall":
			if phase == 1:
				_read_hall_phone()
			else:
				_comment(id)
		"microwave":
			_use_microwave()
		"table":
			_use_table()
		"bathroom_door":
			_toggle_bath_door()
		"mirror_cabinet":
			_use_mirror_cabinet()
		"pill":
			_use_pill()
		"phone_kitchen":
			if phase == 7:
				_answer_kitchen_phone()
			else:
				_comment(id)
		_:
			_comment(id)


func _comment(id: String) -> void:
	var text: String = COMMENTS.get(id, "Ничего особенного.")
	if id == "table":
		if phase < 4:
			text = "Стол как стол. Есть пока нечего."
		elif phase == 5:
			text = "На столе записка: «Теперь таблетка. Аптечка в ванной. И пожалуйста, не смотри в зеркало»."
		else:
			text = "Записка всё ещё здесь."
	elif id == "microwave":
		if phase == 2:
			text = "Ужин уже греется."
		elif phase >= 4:
			text = "Внутри пусто. Только запах еды."
	ui.show_subtitle(text, 3.2)


# ----------------------------------------------------------------------- front door
func _close_front_door() -> void:
	if _busy:
		return
	_busy = true
	state = State.CUTSCENE
	player.set_active(false)
	world.set_hotspot("front_door", "Входная дверь", false)
	Sound.play("door_creak", -8.0, 0.95)
	world.animate_front_door(false, 0.9)
	await get_tree().create_timer(0.7).timeout
	Sound.play("door_close", -4.0, 1.0)
	world.front_blocker.set_deferred("disabled", true)
	await get_tree().create_timer(0.35).timeout
	Sound.play("lock_click", -6.0, 1.0)
	await get_tree().create_timer(0.45).timeout
	Sound.play("chain_rattle", -5.0, 1.0)
	await get_tree().create_timer(1.05).timeout
	phase = 1
	world.set_hotspot("front_door", "Входная дверь", true)
	world.set_hotspot("phone_hall", "Прочитать сообщения", true)
	ui.set_objective("Прочитай сообщения")
	Sound.play("sms_beep", -8.0, 1.0)
	ui.show_subtitle("Сообщение. От Лены.", 3.0)
	_busy = false
	if state == State.CUTSCENE:
		state = State.PLAY
		player.set_active(true)
		player.refresh_focus()


# ----------------------------------------------------------------------- hall phone
func _read_hall_phone() -> void:
	state = State.PHONE
	player.set_active(false)
	world.set_hotspot("phone_hall", "Телефон", false)
	ui.show_phone(SMS_HALL, "sms")
	await ui.phone_closed
	_after_hall_messages()


func _after_hall_messages() -> void:
	if state != State.PHONE:
		return
	phase = 2
	world.set_hotspot("phone_hall", "Телефон", true)
	state = State.PLAY
	player.set_active(true)
	ui.set_objective("Разогрей ужин в микроволновке")
	ui.show_subtitle("Три недели от Лены не было вестей. И вот — это.", 4.4)


# ----------------------------------------------------------------------- microwave
func _use_microwave() -> void:
	match phase:
		2:
			_start_microwave()
		3:
			_take_meal()
		_:
			_comment("microwave")


func _start_microwave() -> void:
	_heating = true
	_microwave_t = 0.0
	_knock_done = false
	_tv_on_done = false
	_microwave_cd = 0.0
	world.set_microwave_time("0:05")
	Sound.loop_start("microwave_hum_loop", -9.0, "SFX", 0.15)
	world.set_hotspot("microwave", "Греется…", false)
	ui.set_objective("Разогрей ужин в микроволновке")
	ui.show_subtitle("Пять секунд. На табло — 0:05.", 2.4)


func _update_microwave(delta: float) -> void:
	if not _heating:
		return
	_microwave_t += delta
	_microwave_cd -= delta
	if _microwave_cd <= 0.0:
		_microwave_cd = 0.1
		var remain: int = maxi(0, int(ceil(5.0 - _microwave_t)))
		world.set_microwave_time("0:%02d" % remain)
	if not _knock_done and _microwave_t >= 1.2:
		_knock_done = true
		Sound.play_at("knock_3", Vector3(-3.55, 1.4, 1.5), 6.0, 0.95, 4.5)
		world.kick_flicker(["bath"], 0.9, 0.5)
		_knock_subtitle()
	if not _tv_on_done and _microwave_t >= 2.3:
		_tv_on_done = true
		Sound.play_at("tv_on", Vector3(1.35, 0.95, 2.5), 3.0, 1.0, 3.5)
		Sound.loop_start("tv_static_loop", -15.0, "SFX", 0.25)
		world.set_tv(1.0, 1.0, 0.22)
		_tv_subtitle()
	if _microwave_t >= 5.0:
		_finish_microwave()


func _knock_subtitle() -> void:
	await get_tree().create_timer(0.9).timeout
	if _heating and state == State.PLAY:
		ui.show_subtitle("Стук из ванной. Три удара.", 2.6)


func _tv_subtitle() -> void:
	await get_tree().create_timer(0.7).timeout
	if _heating and state == State.PLAY:
		ui.show_subtitle("Телевизор включился сам.", 2.8)


func _finish_microwave() -> void:
	_heating = false
	Sound.loop_stop("microwave_hum_loop", 0.12)
	Sound.play("microwave_ding", -3.0, 1.0)
	world.set_microwave_time("0:00")
	phase = 3
	world.set_hotspot("microwave", "Достать ужин", true)
	ui.set_objective("Достань ужин из микроволновки")
	ui.show_subtitle("Дзынь.", 1.6)


func _take_meal() -> void:
	phase = 4
	world.show_plate()
	world.set_hotspot("microwave", "Микроволновка", true)
	world.set_hotspot("table", "Поужинать", true)
	ui.set_objective("Поужинай за столом")
	ui.show_subtitle("Рис с омлетом. Ещё тёплый — как будто его только что достали из духовки.", 4.2)


# ----------------------------------------------------------------------- table
func _use_table() -> void:
	if phase == 4:
		_eat_scene()
	elif phase == 5:
		_read_table_note()
	else:
		_comment("table")


func _eat_scene() -> void:
	if _busy:
		return
	_busy = true
	state = State.CUTSCENE
	player.set_active(false)
	world.show_eaten()
	Sound.play("whoosh", -16.0, 0.7)
	await ui.fade_to(1.0, 0.5)
	Sound.play("eat", -5.0, 1.0)
	await get_tree().create_timer(0.75).timeout
	Sound.play("eat", -7.0, 1.06)
	ui.show_subtitle("Приятного аппетита.", 2.0)
	await get_tree().create_timer(1.3).timeout
	Sound.play("eat", -8.0, 0.95)
	await get_tree().create_timer(1.15).timeout
	world.show_note_table()
	Sound.play("whoosh", -12.0, 0.6)
	ui.show_subtitle("На столе — записка. Ты не помнишь, как она здесь оказалась.", 2.6)
	await get_tree().create_timer(0.35).timeout
	phase = 5
	world.set_hotspot("table", "Прочитать записку", true)
	ui.set_objective("Прими таблетку в ванной")
	await ui.fade_to(0.0, 0.8)
	_busy = false
	if state == State.CUTSCENE:
		state = State.PLAY
		player.set_active(true)
		player.refresh_focus()


func _read_table_note() -> void:
	state = State.CUTSCENE
	player.set_active(false)
	ui.show_note("ЗАПИСКА", NOTE_TABLE_TEXT)
	await ui.note_closed
	if state == State.CUTSCENE:
		state = State.PLAY
		player.set_active(true)
		player.refresh_focus()


# ----------------------------------------------------------------------- bathroom
func _toggle_bath_door() -> void:
	var opening: bool = not world.bath_door_open
	world.animate_bath_door(opening, 0.7)
	world.set_hotspot("bathroom_door", "Закрыть дверь в ванную" if opening else "Открыть дверь в ванную", true)
	if opening:
		Sound.play("whisper_1", -22.0, 0.9)


func _use_mirror_cabinet() -> void:
	if phase == 5 and not _cabinet_open:
		_cabinet_open = true
		Sound.play("cabinet_open", -5.0, 1.0)
		world.animate_mirror_door(true, 0.55)
		world.set_hotspot("mirror_cabinet", "Закрыть шкафчик", false)
		world.set_hotspot("pill", "Принять таблетку", true)
		ui.show_subtitle("Аптечка. Бинты, йод... и пузырёк без названия.", 3.2)
	else:
		if phase < 5:
			ui.show_subtitle("Зеркальный шкафчик. Открывать почему-то не хочется.", 2.8)
		elif phase >= 6:
			ui.show_subtitle("В зеркале — трещина. Или это отражение такое.", 2.8)


func _use_pill() -> void:
	if phase != 5 or not _cabinet_open:
		return
	_cabinet_open = false
	world.set_hotspot("pill", "Принять таблетку", false)
	world.set_hotspot("mirror_cabinet", "Зеркальный шкафчик", false)
	_pill_sequence()


func _pill_sequence() -> void:
	state = State.CUTSCENE
	player.set_active(false)
	Sound.play("pills_rattle", -3.0, 1.0)
	world.pill_bottle.visible = false
	ui.show_subtitle("Горькая. Как будто чужая.", 2.4)
	await get_tree().create_timer(0.6).timeout
	Sound.play("cabinet_open", -14.0, 0.82)
	world.animate_mirror_door(false, 0.35)
	await get_tree().create_timer(0.55).timeout
	_start_mirror_sequence()


# ----------------------------------------------------------------------- mirror
func _start_mirror_sequence() -> void:
	phase = 6
	state = State.MIRROR
	_mirror_delay = 0.4
	_mirror_elapsed = 0.0
	_mirror_stare = 0.0
	_mirror_look_time = 0.0
	_mirror_away = 0.0
	var mc := world.get_mirror_center()
	var pp := player.global_position
	var d := Vector3(pp.x - mc.x, 0.0, pp.z - mc.z)
	if d.length() < 0.25:
		d = Vector3(0.0, 0.0, 1.0)
	d = d.normalized()
	_ghost_dir = d
	var gp := Vector3(pp.x, 0.0, pp.z) + d * 1.3
	gp.x = clampf(gp.x, -4.85, -3.3)
	gp.z = clampf(gp.z, 1.95, 3.15)
	gp.y = 0.0
	_ghost_base = gp
	world.apparition.global_position = gp
	world.apparition.face_point(pp)
	world.apparition.set_mode(Apparition.Mode.IDLE)
	Sound.loop_start("mirror_whisper_loop", -6.0, "Voice", 0.3)
	world.kick_flicker(["bath"], 4.5, 0.7)
	world.set_light_flicker("bath", 0.62)
	world.set_mirror_ghost(0.2)
	ui.set_objective("")
	ui.show_subtitle("В зеркале кто-то стоит позади тебя.", 2.8)
	player.set_active(true)


func _update_mirror_phase(delta: float) -> void:
	_mirror_elapsed += delta
	if _mirror_delay > 0.0:
		_mirror_delay -= delta
		return
	var mc := world.get_mirror_center()
	var looking: bool = player.is_looking_towards(mc, 0.80)
	if looking:
		_mirror_stare += delta
		_mirror_look_time += delta
	else:
		_mirror_stare = 0.0
		_mirror_away += delta
	var f := clampf(_mirror_stare / 2.2, 0.0, 1.0)
	var pp := player.global_position
	var gp := _ghost_base - _ghost_dir * (0.5 * f)
	gp.y = 0.0
	world.apparition.global_position = gp
	var to_p := Vector3(pp.x - gp.x, 0.0, pp.z - gp.z)
	if to_p.length() > 0.3:
		world.apparition.face_point(pp)
	world.set_mirror_ghost(0.2 + 0.55 * f)
	if _mirror_stare > 0.5:
		ui.set_warning("ОТВЕРНИСЬ!")
		ui.set_terror(0.22 + 0.55 * f)
	else:
		ui.set_warning("")
		ui.set_terror(0.12)
	if _mirror_stare >= 2.2:
		_do_jumpscare("bad")
		return
	if _mirror_away >= 0.85 or _mirror_elapsed >= 4.6:
		_mirror_survived()


func _mirror_survived() -> void:
	marked = _mirror_look_time > 0.75
	ui.set_warning("")
	ui.set_terror(0.0)
	world.apparition.set_mode(Apparition.Mode.HIDDEN)
	world.set_mirror_ghost(0.0)
	Sound.loop_stop("mirror_whisper_loop", 0.35)
	Sound.play("light_burst", -4.0, 1.0)
	Sound.play("mirror_crack", -5.0, 1.0)
	Sound.play("whoosh", -11.0, 0.7)
	world.kick_flicker(["bath"], 1.6, 0.9)
	world.set_light_flicker("bath", 0.13)
	ui.blackout_rect.color.a = 0.85
	ui.set_blackout(false, 0.7)
	phase = 7
	state = State.PLAY
	world.set_hotspot("mirror_cabinet", "Зеркальный шкафчик", true)
	Sound.loop_start("phone_ring_loop", -2.0, "SFX", 0.1, 1.0)
	world.set_hotspot("phone_kitchen", "Ответить на звонок", true)
	ui.set_objective("Ответь на звонок на кухне")
	ui.show_subtitle("Звонок. На кухне.", 3.2)
	player.set_active(true)
	player.refresh_focus()


func _do_jumpscare(kind: String) -> void:
	if state == State.ENDING or state == State.CUTSCENE:
		return
	state = State.CUTSCENE
	ui.set_warning("")
	player.set_active(false)
	Sound.loop_stop("mirror_whisper_loop", 0.05)
	Sound.loop_stop("chase_music_loop", 0.1)
	Sound.loop_stop("heartbeat_loop", 0.1)
	Sound.loop_stop("phone_ring_loop", 0.05)
	Sound.play("jumpscare", 0.0, 1.0)
	Sound.play("sting_low", -3.0, 1.0)
	var pp := player.global_position
	var fwd := player.forward_horizontal()
	if fwd.length() < 0.1:
		fwd = Vector3(0.0, 0.0, -1.0)
	var gp := Vector3(pp.x + fwd.x * 0.58, 0.0, pp.z + fwd.z * 0.58)
	world.apparition.global_position = gp
	world.apparition.face_point(pp)
	world.apparition.set_mode(Apparition.Mode.LUNGE)
	ui.set_terror(1.0)
	player.camera.fov = 86.0
	_shaking = true
	_shake_time = 1.05
	_shake_amp = 0.075
	await get_tree().create_timer(1.1).timeout
	_shaking = false
	_shake_time = 0.0
	if player.camera != null:
		player.camera.h_offset = 0.0
		player.camera.v_offset = 0.0
		player.camera.fov = Player.BASE_FOV
	world.apparition.set_mode(Apparition.Mode.HIDDEN)
	ui.set_terror(0.0)
	_show_ending(kind)


func _show_ending(kind: String) -> void:
	if state == State.ENDING:
		return
	state = State.ENDING
	_last_ending = kind
	_heating = false
	_chase_time = 0.0
	_ghost_pending = false
	ui.set_warning("")
	ui.clear_subtitle()
	ui.set_terror(0.0)
	ui.hide_pause()
	player.set_active(false)
	Sound.loop_stop("chase_music_loop", 0.25)
	Sound.loop_stop("heartbeat_loop", 0.25)
	Sound.loop_stop("tv_static_loop", 0.3)
	Sound.loop_stop("mirror_whisper_loop", 0.2)
	Sound.loop_stop("phone_ring_loop", 0.05)
	Sound.loop_stop("microwave_hum_loop", 0.1)
	world.set_tv(0.0, 0.0, 0.0)
	world.apparition.set_mode(Apparition.Mode.HIDDEN)
	if not _smoke:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var idx: int = ENDING_INDEX.get(kind, 2)
	var is_new: bool = not _unlocked.has(kind)
	if is_new:
		_unlocked.append(kind)
		_save_config()
	ui.show_ending(kind, {"time": _play_time, "ending": idx, "unlocked": _unlocked.size(), "total": 3, "new": is_new})


# ----------------------------------------------------------------------- kitchen phone + chase
func _answer_kitchen_phone() -> void:
	if phase != 7:
		return
	state = State.PHONE
	player.set_active(false)
	world.set_hotspot("phone_kitchen", "Телефон", false)
	Sound.loop_stop("phone_ring_loop", 0.08)
	Sound.play("phone_answer", -3.0, 1.0)
	await get_tree().create_timer(0.55).timeout
	if state != State.PHONE:
		return
	ui.show_phone(SMS_KITCHEN, "call")
	await ui.phone_closed
	if state != State.PHONE:
		return
	_start_chase()


func _start_chase() -> void:
	phase = 8
	state = State.CHASE
	_chase_time = 0.0
	_ghost_pending = true
	_ghost_delay = 0.35
	_chase_warn_t = 2.4
	_hb_timer = 0.0
	world.disable_all_hotspots()
	world.set_hotspot("front_door", "Открыть дверь и бежать!", true)
	# Lights die, the TV screams static, the corridor bulb flickers.
	world.set_all_apartment_lights(false)
	world.set_light("hall", true)
	world.kick_flicker(["hall"], 6.0, 0.85)
	world.set_light_flicker("bath", 0.6)
	world.set_tv(1.0, 0.0, 0.9)
	world.lights["tv"]["base"] = [2.9]
	world.tv_light.omni_range = 9.5
	Sound.loop_set_volume("tv_static_loop", -5.0, 0.25)
	Sound.loop_start("chase_music_loop", -4.0, "Music", 0.3)
	Sound.loop_start("heartbeat_loop", -10.0, "Music", 0.25, 1.0)
	Sound.play("sting_low", -2.0, 1.0)
	Sound.play("whoosh", -8.0, 0.65)
	world.apparition.set_mode(Apparition.Mode.HIDDEN)
	ui.set_objective("Беги к входной двери!   (Shift — бежать)")
	ui.set_warning("БЕГИ!")
	ui.set_terror(0.72)
	player.set_active(true)
	player.refresh_focus()


func _update_chase(delta: float) -> void:
	_chase_time += delta
	if _chase_warn_t > 0.0:
		_chase_warn_t -= delta
		if _chase_warn_t <= 0.0:
			ui.set_warning("")
	if _ghost_pending:
		_ghost_delay -= delta
		if _ghost_delay <= 0.0:
			_ghost_pending = false
			world.apparition.global_position = Vector3(2.6, 0.0, 2.35)
			world.apparition.face_point(player.global_position)
			world.apparition.set_mode(Apparition.Mode.CHASE)
			Sound.play("ghost_breath", -3.0, 0.9)
		return
	var g := world.apparition
	var gp := g.global_position
	var pp := player.global_position
	var to := Vector3(pp.x - gp.x, 0.0, pp.z - gp.z)
	var dist := to.length()
	if dist > 0.001:
		var dirv := to / dist
		var spd := 2.15 + minf(0.45, _chase_time * 0.18)
		gp += dirv * spd * delta
		gp.y = 0.0
		g.global_position = gp
		if dist > 0.3:
			g.face_point(pp)
	_hb_timer -= delta
	if _hb_timer <= 0.0:
		_hb_timer = 0.25
		var pitch := clampf(1.0 + (6.0 - dist) * 0.09, 0.95, 1.75)
		Sound.loop_set_pitch("heartbeat_loop", pitch)
		Sound.loop_set_volume("heartbeat_loop", clampf(-13.0 + (6.0 - dist) * 1.9, -16.0, -2.0), 0.22)
	if dist < 1.02:
		_do_jumpscare("bad")


func _escape_sequence() -> void:
	if state != State.CHASE:
		return
	state = State.CUTSCENE
	player.set_active(false)
	ui.set_warning("")
	ui.set_objective("")
	world.set_hotspot("front_door", "Дверь", false)
	Sound.play("door_creak", -3.0, 1.12)
	Sound.loop_stop("chase_music_loop", 0.3)
	Sound.loop_stop("heartbeat_loop", 0.2)
	world.animate_front_door(true, 0.38)
	await get_tree().create_timer(0.5).timeout
	Sound.play("door_close", -1.0, 0.9)
	Sound.play("sting_low", -9.0, 0.8)
	await ui.fade_to(1.0, 0.3)
	await get_tree().create_timer(0.55).timeout
	_show_ending("marked" if marked else "good")


# ======================================================================= per-frame
func _process(delta: float) -> void:
	_update_shake(delta)
	match state:
		State.PLAY:
			_play_time += delta
			if _heating:
				_update_microwave(delta)
		State.MIRROR:
			_play_time += delta
			_update_mirror_phase(delta)
		State.CHASE:
			_play_time += delta
			_update_chase(delta)


func _update_shake(delta: float) -> void:
	if not _shaking:
		return
	_shake_time -= delta
	if _shake_time <= 0.0:
		_shaking = false
		if player.camera != null:
			player.camera.h_offset = 0.0
			player.camera.v_offset = 0.0
		return
	var amp := _shake_amp * clampf(_shake_time / 1.0, 0.3, 1.0)
	player.camera.h_offset = randf_range(-amp, amp)
	player.camera.v_offset = randf_range(-amp, amp)


# ======================================================================= screenshot tour
func _tour_wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _tour_pose(pos: Vector3, target: Vector3) -> void:
	player.teleport(pos, 0.0, 0.0)
	player.look_at_point(target)
	player.velocity = Vector3.ZERO


func _shot(dir: String, shot_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		print("[tour] no image for ", shot_name)
		return
	var path: String = dir.path_join(shot_name + ".png")
	var err := img.save_png(path)
	print("[tour] ", shot_name, " -> ", path, " err=", err)


func _run_tour() -> void:
	var dir := _tour_dir
	if dir == "":
		dir = ProjectSettings.globalize_path("user://tour")
	DirAccess.make_dir_recursive_absolute(dir)
	print("[tour] output: ", dir)
	Engine.time_scale = 1.0
	if not bool(ui.settings["fullscreen"]):
		await _tour_wait(1.4)
		await _shot(dir, "01_title")

	# --- in-game views
	ui.title_root.visible = false
	_begin_run()
	await _tour_wait(1.2)
	await _shot(dir, "02_hall_start")

	# hall SMS overlay
	ui.show_phone(SMS_HALL, "sms")
	await _tour_wait(0.5)
	ui._phone_advance()
	await _tour_wait(0.5)
	await _shot(dir, "03_phone")
	ui._phone_advance()
	await _tour_wait(0.4)
	_after_hall_messages()
	await _tour_wait(0.3)

	# pause menu + settings
	_pause_game()
	await _tour_wait(0.4)
	await _shot(dir, "04_pause")
	ui.show_settings(false, null)
	await _tour_wait(0.4)
	await _shot(dir, "05_settings")
	ui._close_settings()
	ui.hide_pause()
	_on_resume()
	await _tour_wait(0.3)

	# microwave + TV
	_start_microwave()
	_tour_pose(Vector3(2.55, 0.02, -0.75), Vector3(1.75, 1.05, -2.65))
	await _tour_wait(3.0)
	await _shot(dir, "06_kitchen_tv")
	await _wait_until(func() -> bool: return phase == 3, 8000.0, "tour microwave")
	_take_meal()
	await _tour_wait(0.4)
	_tour_pose(Vector3(-0.25, 0.02, 2.25), Vector3(0.72, 0.55, 1.28))
	await _tour_wait(0.5)
	await _shot(dir, "07_table_meal")
	_tour_pose(Vector3(-0.15, 0.02, 1.15), Vector3(0.74, 0.6, 1.26))
	await _tour_wait(0.3)
	# make the note visible for the close-up (it normally appears after dinner)
	world.note_table.visible = true
	await _tour_wait(0.2)
	await _shot(dir, "08_table_note")
	world.note_table.visible = false

	# living room wide shot
	_tour_pose(Vector3(2.9, 0.02, -0.9), Vector3(-0.6, 1.0, 1.7))
	await _tour_wait(0.5)
	await _shot(dir, "09_living")

	# bathroom & mirror
	phase = 5
	_cabinet_open = false
	world.bath_door_open = true
	world.bath_door_pivot.rotation.y = deg_to_rad(-86.0)
	world.set_hotspot("mirror_cabinet", "Зеркальный шкафчик", true)
	world.set_hotspot("pill", "Принять таблетку", false)
	_tour_pose(Vector3(-4.05, 0.02, 2.75), Vector3(-3.38, 1.55, 1.55))
	await _tour_wait(0.6)
	await _shot(dir, "10_bathroom")
	_cabinet_open = true
	world.animate_mirror_door(true, 0.01)
	world.set_hotspot("pill", "Принять таблетку", true)
	_tour_pose(Vector3(-3.36, 0.02, 2.45), Vector3(-3.36, 1.72, 1.6))
	await _tour_wait(0.5)
	await _shot(dir, "11_cabinet_open")
	_cabinet_open = false
	world.animate_mirror_door(false, 0.01)
	world.set_hotspot("pill", "Принять таблетку", false)
	world.set_hotspot("mirror_cabinet", "Зеркальный шкафчик", false)
	_start_mirror_sequence()
	_tour_pose(Vector3(-3.40, 0.02, 2.20), Vector3(-3.36, 1.62, 1.63))
	await _tour_wait(0.62)
	await _shot(dir, "12_mirror_ghost")
	# look away so the sequence ends
	_tour_pose(Vector3(-3.2, 0.02, 2.5), Vector3(0.5, 1.2, -0.8))
	await _tour_wait(1.4)
	# kitchen phone ringing
	_tour_pose(Vector3(3.72, 0.02, -1.25), Vector3(4.03, 1.02, -2.6))
	await _tour_wait(0.6)
	await _shot(dir, "13_kitchen_phone")

	# chase
	_start_chase()
	_tour_pose(Vector3(-4.55, 0.02, 0.3), Vector3(-2.0, 1.2, 0.45))
	await _tour_wait(0.5)
	world.apparition.global_position = Vector3(-0.9, 0.0, 0.62)
	world.apparition.face_point(Vector3(-3.2, 0.45, 0.45))
	await _tour_wait(0.18)
	await _shot(dir, "14_chase")
	ui.set_warning("")
	# escape
	_tour_pose(Vector3(-4.95, 0.02, 0.1), Vector3(-5.66, 1.3, 0.0))
	await _tour_wait(0.1)
	_escape_sequence()
	await _wait_until(func() -> bool: return state == State.ENDING, 12000.0, "tour escape")
	await _tour_wait(1.4)
	await _shot(dir, "15_ending_good")

	# other endings
	ui.show_ending("marked", {"time": 512.0, "ending": 3, "unlocked": 2, "total": 3, "new": true})
	await _tour_wait(1.3)
	await _shot(dir, "16_ending_marked")
	ui.show_ending("bad", {"time": 431.0, "ending": 1, "unlocked": 1, "total": 3, "new": true})
	await _tour_wait(1.3)
	await _shot(dir, "17_ending_bad")

	# note overlay (hide the ending screen so the shot matches real gameplay)
	ui.ending_root.visible = false
	ui.show_hud()
	ui.clear_subtitle()
	ui.set_terror(0.0)
	ui.show_note("ЗАПИСКА", NOTE_TABLE_TEXT)
	await _tour_wait(0.5)
	await _shot(dir, "18_note")
	ui._close_note()

	print("[tour] done")
	await _tour_wait(0.4)
	get_tree().quit(0)


# ======================================================================= smoke test
func _smoke_check(cond: bool, label: String) -> void:
	if cond:
		print("  [ok]   ", label)
	else:
		_smoke_ok = false
		print("  [FAIL] ", label)


func _wait_until(cond: Callable, timeout: float, label: String) -> bool:
	var start := Time.get_ticks_msec()
	var limit := int(timeout * 1000.0)
	while not bool(cond.call()):
		await get_tree().process_frame
		if Time.get_ticks_msec() - start > limit:
			_smoke_check(false, "timeout waiting for: " + label)
			return false
	return true


func _fd_closed() -> bool:
	return absf(world.front_door_pivot.rotation.y) < 0.05 and world.front_blocker.disabled


func _smoke_finish() -> void:
	print("[smoke] RESULT: ", "PASS" if _smoke_ok else "FAIL")
	Sound.stop_all(0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if _smoke_ok else 1)


## Inject a real input action so the whole Viewport -> _input/_unhandled_input path is exercised.
func _press_action(action: String) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	await get_tree().process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _smoke_skip_phone() -> void:
	await _tour_wait(0.25)
	# First E reveals the remaining messages, second E closes the overlay.
	await _press_action("interact")
	await _press_action("interact")


func _run_smoke() -> void:
	print("[smoke] start")
	_smoke_check(state == State.TITLE, "boot in TITLE")
	await get_tree().process_frame
	await get_tree().process_frame

	# ---------------- run 1: full flow to the mirror, then fail it
	_on_start_game()
	if not await _wait_until(func() -> bool: return state == State.PLAY, 40.0, "intro -> PLAY"):
		_smoke_finish()
		return
	_smoke_check(phase == 0 and world.front_door_pivot.rotation.y > 0.5, "front door open at start")
	_smoke_check(ui.objective_label.text.contains("цепочку"), "objective: close door")
	await _tour_wait(0.2)
	# Real input path: crosshair ray finds the hotspot, E goes through player -> Interactable.interact.
	_smoke_check(ui.prompt_panel.visible and ui.prompt_label.text.contains("Закрыть дверь"), "crosshair prompt on front door")
	await _press_action("interact")
	await _wait_until(func() -> bool: return state == State.PLAY and phase == 1, 20.0, "close door")
	_smoke_check(_fd_closed(), "front door closed + blocker disabled")
	_smoke_check(world.hotspots["phone_hall"].enabled, "hall phone hotspot enabled")
	var hall_phone: Interactable = world.hotspots["phone_hall"]
	player.look_at_point(hall_phone.global_position)
	await _tour_wait(0.2)
	_smoke_check(ui.prompt_panel.visible and ui.prompt_label.text.contains("Прочитать сообщения"), "crosshair prompt on hall phone")
	await _press_action("interact")
	await _wait_until(func() -> bool: return ui.phone_open, 8.0, "hall phone overlay")
	await _smoke_skip_phone()
	await _wait_until(func() -> bool: return state == State.PLAY and phase == 2, 8.0, "after hall SMS")
	_smoke_check(ui.objective_label.text.contains("микроволнов"), "objective: microwave")
	_on_interact("microwave")
	_smoke_check(_heating, "microwave heating")
	await _wait_until(func() -> bool: return phase == 3, 25.0, "microwave done")
	_smoke_check(float(world.tv_mat.get_shader_parameter("power")) > 0.9, "TV switched on during heating")
	_smoke_check(float(world.tv_mat.get_shader_parameter("figure")) > 0.9, "TV shows the figure")
	_on_interact("microwave")
	_smoke_check(phase == 4 and world.meal_plate.visible, "plate served on the table")
	_on_interact("table")
	await _wait_until(func() -> bool: return state == State.PLAY and phase == 5, 30.0, "eat scene")
	_smoke_check(world.note_table.visible, "note appeared on the table")
	_smoke_check(ui.objective_label.text.contains("таблетку"), "objective: pill")
	_on_interact("table")
	await _wait_until(func() -> bool: return ui.note_open, 5.0, "note overlay")
	_smoke_check(ui.note_body.text.contains("НЕ СМОТРИ"), "note text loaded")
	ui._close_note()
	await _tour_wait(0.2)
	_smoke_check(state == State.PLAY, "back to PLAY after note")
	_on_interact("bathroom_door")
	await _tour_wait(0.9)
	_smoke_check(world.bath_door_open, "bathroom door opened")
	player.teleport(Vector3(-4.2, 0.02, 2.35))
	await _tour_wait(0.25)
	_on_interact("mirror_cabinet")
	await _tour_wait(0.3)
	_smoke_check(world.hotspots["pill"].enabled, "pill hotspot enabled after cabinet opens")
	await _tour_wait(0.6)
	_on_interact("pill")
	if not await _wait_until(func() -> bool: return state == State.MIRROR, 15.0, "mirror phase"):
		_smoke_finish()
		return
	_smoke_check(world.apparition.visible, "apparition visible behind the player")
	player.teleport(Vector3(-3.36, 0.02, 2.3))
	player.look_at_point(world.get_mirror_center())
	var t0 := Time.get_ticks_msec()
	var warned := false
	while state == State.MIRROR and Time.get_ticks_msec() - t0 < 20_000:
		await get_tree().process_frame
		if ui.warning_label.visible:
			warned = true
	_smoke_check(warned, "warning shown while staring at the mirror")
	await _wait_until(func() -> bool: return state == State.ENDING, 10.0, "mirror jumpscare -> ending")
	await _tour_wait(0.4)
	_smoke_check(_last_ending == "bad", "staring at the mirror gives bad ending (got '%s')" % _last_ending)
	_smoke_check(_unlocked.has("bad"), "bad ending added to unlocks")
	_smoke_check(world.apparition.mode == Apparition.Mode.HIDDEN, "apparition hidden after jumpscare")

	# ---------------- run 2: phone -> chase -> escape (not marked) -> good
	_on_restart()
	if not await _wait_until(func() -> bool: return state == State.PLAY and phase == 0, 25.0, "restart -> PLAY"):
		_smoke_finish()
		return
	_smoke_check(world.front_door_pivot.rotation.y > 0.5, "door reopened after restart")
	_smoke_check(not world.meal_plate.visible and not world.note_table.visible, "meal state reset")
	_smoke_check(float(world.tv_mat.get_shader_parameter("power")) < 0.05, "TV off after restart")
	_smoke_check(world.pill_bottle.visible and world.lights["living"]["on"], "pill + lights restored")
	await _tour_wait(0.6)
	phase = 7
	marked = false
	Sound.loop_start("phone_ring_loop", -2.0, "SFX", 0.0)
	world.set_hotspot("phone_kitchen", "Ответить на звонок", true)
	player.teleport(Vector3(3.9, 0.02, -1.5))
	await _tour_wait(0.2)
	_on_interact("phone_kitchen")
	await _wait_until(func() -> bool: return ui.phone_open, 12.0, "kitchen call overlay")
	await _smoke_skip_phone()
	await _wait_until(func() -> bool: return state == State.CHASE, 10.0, "chase started")
	_smoke_check(not world.lights["living"]["on"], "apartment lights off in chase")
	_smoke_check(ui.osd_visible or ui.osd_root.visible, "OSD present")
	player.teleport(Vector3(-5.15, 0.02, 0.05))
	player.look_at_point(Vector3(-5.66, 1.3, 0.0))
	await _tour_wait(0.12)
	_on_interact("front_door")
	await _wait_until(func() -> bool: return state == State.ENDING, 25.0, "escape -> ending")
	await _tour_wait(0.5)
	_smoke_check(_last_ending == "good", "escape without staring gives good ending (got '%s')" % _last_ending)

	# ---------------- run 3: marked escape
	_on_restart()
	if not await _wait_until(func() -> bool: return state == State.PLAY and phase == 0, 25.0, "restart 2 -> PLAY"):
		_smoke_finish()
		return
	await _tour_wait(0.6)
	player.teleport(Vector3(3.9, 0.02, -1.5))
	marked = true
	_start_chase()
	await _tour_wait(0.8)
	player.teleport(Vector3(-5.15, 0.02, 0.05))
	player.look_at_point(Vector3(-5.66, 1.3, 0.0))
	await _tour_wait(0.12)
	_on_interact("front_door")
	await _wait_until(func() -> bool: return state == State.ENDING, 25.0, "marked escape -> ending")
	await _tour_wait(0.5)
	_smoke_check(_last_ending == "marked", "escape after staring gives marked ending (got '%s')" % _last_ending)

	# ---------------- run 4: chase catch
	_on_restart()
	if not await _wait_until(func() -> bool: return state == State.PLAY and phase == 0, 25.0, "restart 3 -> PLAY"):
		_smoke_finish()
		return
	await _tour_wait(0.6)
	player.teleport(Vector3(3.9, 0.02, -1.5))
	_start_chase()
	await _wait_until(func() -> bool: return state == State.ENDING, 35.0, "chase catch -> ending")
	await _tour_wait(0.5)
	_smoke_check(_last_ending == "bad", "standing still in the chase gets caught (got '%s')" % _last_ending)
	_smoke_check(_unlocked.size() == 3, "all three endings collected in the test (got %d)" % _unlocked.size())
	_smoke_finish()
