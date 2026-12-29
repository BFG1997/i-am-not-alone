class_name GameUI
extends CanvasLayer
## All 2D presentation: VHS post-process + camcorder OSD, HUD, phone/note overlays,
## title, settings, pause, intro card and endings. Built entirely in code.

signal start_game
signal resume
signal restart
signal to_menu
signal quit_game
signal phone_closed
signal note_closed
signal settings_changed
signal intro_finished
signal settings_closed

const F_TITLE := "res://assets/fonts/Oswald.ttf"
const F_HAND := "res://assets/fonts/Caveat.ttf"
const F_PIXEL := "res://assets/fonts/PressStart2P.ttf"
const SH_VHS := "res://shaders/vhs.gdshader"
const SH_TITLE := "res://shaders/title_glitch.gdshader"

const C_CREAM := Color(0.93, 0.90, 0.83)
const C_DIM := Color(0.70, 0.69, 0.65)
const C_AMBER := Color(0.95, 0.74, 0.38)
const C_RED := Color(0.92, 0.24, 0.20)
const C_PHOSPHOR := Color(0.62, 0.93, 0.52)
const C_INK := Color(0.16, 0.12, 0.10)

var font_ui: Font
var font_bold: Font
var font_hand: Font
var font_pixel: Font

# Layers
var vhs_layer: CanvasLayer
var vhs_rect: ColorRect
var vhs_mat: ShaderMaterial
var osd_root: Control
var osd_play: Label
var osd_date: Label
var osd_time: Label
var osd_play_tri: Polygon2D
var osd_visible := true

# HUD
var hud: Control
var objective_root: Control
var objective_label: Label
var objective_cap: Label
var crosshair: ColorRect
var prompt_panel: PanelContainer
var prompt_label: Label
var subtitle_label: Label
var warning_label: Label
var blackout_rect: ColorRect
var fade_rect: ColorRect

# Overlays
var phone_root: Control
var phone_header_name: Label
var phone_header_status: Label
var phone_messages: VBoxContainer
var phone_scroll: ScrollContainer
var phone_hint: Label
var phone_open := false
var _phone_seq: Array = []
var _phone_shown := 0
var _phone_timer := 0.0
var _phone_mode := "sms"
var _phone_ready := false
var note_root: Control
var note_title: Label
var note_body: Label
var note_hint: Label
var note_open := false
var intro_root: Control
var intro_lines_box: VBoxContainer
var intro_open := false
var _intro_t := 0.0
var _intro_duration := 3.0
var _intro_line_times: Array = []

# Menus
var title_root: Control
var title_label: Label
var title_start_btn: Button
var ending_root: Control
var ending_bg: ColorRect
var ending_kicker: Label
var ending_title: Label
var ending_sub: Label
var ending_lines: VBoxContainer
var ending_stats: Label
var ending_restart_btn: Button
var pause_root: Control
var pause_continue_btn: Button
var settings_root: Control
var slider_volume: HSlider
var slider_sens: HSlider
var slider_vhs: HSlider
var check_fullscreen: CheckButton
var val_volume: Label
var val_sens: Label
var val_vhs: Label
var _settings_return_focus: Control
var _settings_from_title := true

var settings := {"volume": 0.85, "sensitivity": 1.0, "vhs": 1.0, "fullscreen": false}

var _t := 0.0
var _sub_tween: Tween
var _prompt_tween: Tween
var _warn_text := ""


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_fonts()
	_build_vhs_layer()
	_build_hud()
	_build_phone()
	_build_note()
	_build_intro()
	_build_title()
	_build_ending()
	_build_pause()
	_build_settings()
	# Pause/Esc is resolved inside the UI while menus are open, so the director
	# only ever has to listen to the signals.
	phone_root.visible = false
	note_root.visible = false
	intro_root.visible = false
	title_root.visible = false
	ending_root.visible = false
	pause_root.visible = false
	settings_root.visible = false
	hud.visible = false


# ======================================================================= fonts / helpers
func _load_fonts() -> void:
	font_ui = load(F_TITLE)
	font_hand = load(F_HAND)
	font_pixel = load(F_PIXEL)
	var bold := FontVariation.new()
	bold.base_font = font_ui
	bold.variation_embolden = 0.72
	font_bold = bold


func _lbl(text: String, font: Font, size: int, color: Color, outline := 0, outline_color := Color(0.0, 0.0, 0.0, 0.88)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _sb(bg: Color, border := Color(0, 0, 0, 0), border_w := 0, radius := 0, margin := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	if border_w > 0:
		s.set_border_width_all(border_w)
		s.border_color = border
	if radius > 0:
		s.set_corner_radius_all(radius)
	if margin > 0.0:
		s.set_content_margin_all(margin)
	return s


func _color_rect(color: Color, full := true) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if full:
		_full(r)
	return r


func _make_root(bg: Color) -> Control:
	var root := Control.new()
	_full(root)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	# Always child 0, even for fully transparent backgrounds (the ending screen recolours it).
	root.add_child(_color_rect(bg))
	return root


## Left-aligned menu button with amber highlight and focus sound.
func _make_button(text: String, size := 30, min_w := 330.0, min_h := 54.0) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(min_w, min_h)
	b.add_theme_font_override("font", font_ui)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", C_CREAM)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.78))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.93, 0.78))
	b.add_theme_color_override("font_pressed_color", C_AMBER)
	var normal := _sb(Color(0.0, 0.0, 0.0, 0.0), Color(0, 0, 0, 0), 0, 0)
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hl := _sb(Color(0.92, 0.74, 0.40, 0.15), C_AMBER, 0, 3)
	hl.border_width_left = 4
	hl.content_margin_left = 20
	hl.content_margin_right = 20
	hl.content_margin_top = 8
	hl.content_margin_bottom = 8
	var press := _sb(Color(0.92, 0.74, 0.40, 0.30), C_AMBER, 0, 3)
	press.border_width_left = 4
	press.content_margin_left = 20
	press.content_margin_right = 20
	press.content_margin_top = 8
	press.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hl)
	b.add_theme_stylebox_override("focus", hl)
	b.add_theme_stylebox_override("pressed", press)
	b.add_theme_stylebox_override("disabled", normal)
	b.focus_entered.connect(func() -> void:
		if b.is_visible_in_tree():
			Sound.play("ui_hover", -17.0, randf_range(0.96, 1.04)))
	b.mouse_entered.connect(func() -> void:
		if b.is_visible_in_tree() and not b.has_focus():
			b.grab_focus())
	b.pressed.connect(func() -> void:
		Sound.play("ui_select", -9.0, 0.98))
	return b


# ======================================================================= VHS + OSD
func _build_vhs_layer() -> void:
	vhs_layer = CanvasLayer.new()
	vhs_layer.name = "VhsLayer"
	vhs_layer.layer = 2
	add_child(vhs_layer)
	vhs_mat = ShaderMaterial.new()
	vhs_mat.shader = load(SH_VHS)
	vhs_mat.set_shader_parameter("strength", 1.0)
	vhs_mat.set_shader_parameter("terror", 0.0)
	vhs_mat.set_shader_parameter("desaturate", 0.30)
	vhs_rect = ColorRect.new()
	vhs_rect.name = "VhsRect"
	vhs_rect.color = Color.WHITE
	vhs_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vhs_rect.material = vhs_mat
	_full(vhs_rect)
	vhs_layer.add_child(vhs_rect)

	osd_root = Control.new()
	osd_root.name = "OSD"
	osd_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(osd_root)
	vhs_layer.add_child(osd_root)

	osd_play = _lbl("PLAY", font_pixel, 18, Color(0.95, 0.95, 0.92), 5)
	osd_play.position = Vector2(46, 32)
	osd_root.add_child(osd_play)
	osd_play_tri = Polygon2D.new()
	osd_play_tri.polygon = PackedVector2Array([Vector2(0, 0), Vector2(15, 8), Vector2(0, 16)])
	osd_play_tri.color = Color(0.95, 0.95, 0.92)
	osd_play_tri.position = Vector2(128, 37)
	osd_root.add_child(osd_play_tri)

	osd_date = _lbl("DEC. 29 1998", font_pixel, 16, Color(0.95, 0.95, 0.92), 5)
	osd_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	osd_date.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	osd_date.offset_left = -330
	osd_date.offset_right = -46
	osd_date.offset_top = 32
	osd_date.offset_bottom = 56
	osd_root.add_child(osd_date)
	osd_time = _lbl("02:17", font_pixel, 16, Color(0.95, 0.95, 0.92), 5)
	osd_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	osd_time.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	osd_time.offset_left = -330
	osd_time.offset_right = -46
	osd_time.offset_top = 58
	osd_time.offset_bottom = 82
	osd_root.add_child(osd_time)

	var bl := _lbl("КВАРТИРА 404", font_pixel, 12, Color(0.92, 0.90, 0.84, 0.72), 4)
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_left = 46
	bl.offset_top = -56
	bl.offset_bottom = -34
	bl.offset_right = 320
	osd_root.add_child(bl)
	var br := _lbl("T-120  SP", font_pixel, 12, Color(0.92, 0.90, 0.84, 0.62), 4)
	br.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.offset_left = -260
	br.offset_right = -46
	br.offset_top = -56
	br.offset_bottom = -34
	osd_root.add_child(br)


func set_osd_visible(v: bool) -> void:
	osd_visible = v
	osd_root.visible = v


func set_osd_play(text: String, triangle := true) -> void:
	osd_play.text = text
	osd_play_tri.visible = triangle


func set_osd_date(date_text: String) -> void:
	osd_date.text = date_text


func set_osd_time(time_text: String) -> void:
	osd_time.text = time_text


func set_vhs_strength(v: float) -> void:
	vhs_mat.set_shader_parameter("strength", v)


func set_terror(v: float) -> void:
	vhs_mat.set_shader_parameter("terror", clampf(v, 0.0, 1.0))


# ======================================================================= HUD
func _build_hud() -> void:
	hud = Control.new()
	hud.name = "HUD"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(hud)
	add_child(hud)

	# Objective (top-left, below the PLAY OSD).
	objective_root = VBoxContainer.new()
	objective_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_root.position = Vector2(46, 92)
	objective_root.custom_minimum_size = Vector2(560, 0)
	objective_root.add_theme_constant_override("separation", 2)
	hud.add_child(objective_root)
	objective_cap = _lbl("ЦЕЛЬ", font_pixel, 11, C_AMBER, 4)
	objective_root.add_child(objective_cap)
	objective_label = _lbl("", font_ui, 25, C_CREAM, 5)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size = Vector2(560, 0)
	objective_root.add_child(objective_label)
	objective_root.visible = false

	# Crosshair dot.
	crosshair = ColorRect.new()
	crosshair.color = Color(0.95, 0.93, 0.88, 0.55)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -2.5
	crosshair.offset_right = 2.5
	crosshair.offset_top = -2.5
	crosshair.offset_bottom = 2.5
	hud.add_child(crosshair)

	# Interaction prompt (bottom centre).
	prompt_panel = PanelContainer.new()
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.add_theme_stylebox_override("panel", _sb(Color(0.02, 0.025, 0.035, 0.62), Color(0.95, 0.74, 0.38, 0.55), 1, 4, 14.0))
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -50
	prompt_panel.offset_right = 50
	prompt_panel.offset_top = -168
	prompt_panel.offset_bottom = -116
	prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label = _lbl("", font_ui, 26, C_CREAM)
	prompt_panel.add_child(prompt_label)
	hud.add_child(prompt_panel)
	prompt_panel.visible = false

	# Blackout + fade sit above the 3D view but below subtitles.
	blackout_rect = _color_rect(Color(0.0, 0.0, 0.0, 0.0))
	add_child(blackout_rect)
	fade_rect = _color_rect(Color(0.0, 0.0, 0.0, 0.0))
	add_child(fade_rect)

	# Subtitles / inner monologue (above fade so it survives cutscene blacks).
	subtitle_label = _lbl("", font_ui, 29, Color(0.94, 0.92, 0.87), 7)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle_label.offset_left = 140
	subtitle_label.offset_right = -140
	subtitle_label.offset_top = -140
	subtitle_label.offset_bottom = -62
	subtitle_label.modulate.a = 0.0
	add_child(subtitle_label)

	# Red warning (mirror stare / chase).
	warning_label = _lbl("", font_bold, 56, C_RED, 8, Color(0.05, 0.0, 0.0, 0.9))
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warning_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	warning_label.offset_left = -600
	warning_label.offset_right = 600
	warning_label.offset_top = 128
	warning_label.offset_bottom = 206
	warning_label.visible = false
	add_child(warning_label)


func show_hud() -> void:
	title_root.visible = false
	ending_root.visible = false
	pause_root.visible = false
	hud.visible = true
	osd_root.visible = osd_visible
	crosshair.visible = true
	objective_root.visible = objective_label.text != ""


func hide_hud() -> void:
	hud.visible = false


func set_objective(text: String) -> void:
	objective_label.text = text
	objective_root.visible = text != "" and hud.visible
	if text != "":
		objective_root.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(objective_root, "modulate:a", 1.0, 0.35)
		objective_root.visible = hud.visible


func set_crosshair_visible(v: bool) -> void:
	crosshair.visible = v


func set_prompt(text: String) -> void:
	if text == "":
		prompt_panel.visible = false
		return
	if prompt_panel.visible and prompt_label.text == "[E]  " + text:
		return
	prompt_label.text = "[E]  " + text
	prompt_panel.visible = true
	prompt_panel.modulate.a = 1.0
	prompt_panel.reset_size()
	# Re-centre after the text changed the panel width.
	await get_tree().process_frame
	if is_instance_valid(prompt_panel):
		prompt_panel.offset_left = -prompt_panel.size.x * 0.5
		prompt_panel.offset_right = prompt_panel.size.x * 0.5


func show_subtitle(text: String, duration := 3.2) -> void:
	if _sub_tween != null and _sub_tween.is_valid():
		_sub_tween.kill()
	subtitle_label.text = text
	subtitle_label.modulate.a = 0.0
	_sub_tween = create_tween()
	_sub_tween.tween_property(subtitle_label, "modulate:a", 1.0, 0.22)
	_sub_tween.tween_interval(duration)
	_sub_tween.tween_property(subtitle_label, "modulate:a", 0.0, 0.55)


func clear_subtitle() -> void:
	if _sub_tween != null and _sub_tween.is_valid():
		_sub_tween.kill()
	subtitle_label.modulate.a = 0.0
	subtitle_label.text = ""


func set_warning(text: String) -> void:
	_warn_text = text
	warning_label.text = text
	warning_label.visible = text != ""
	if text == "":
		warning_label.modulate.a = 1.0


func set_blackout(active: bool, duration := 0.35) -> void:
	var target := 1.0 if active else 0.0
	if duration <= 0.0:
		blackout_rect.color.a = target
		return
	var tw := create_tween()
	tw.tween_property(blackout_rect, "color:a", target, duration)


func set_fade(alpha: float, duration := 0.5) -> void:
	if duration <= 0.0:
		fade_rect.color.a = alpha
		return
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", alpha, duration)


func fade_to(alpha: float, duration := 0.5) -> void:
	if duration <= 0.0:
		fade_rect.color.a = alpha
		return
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", alpha, duration)
	await tw.finished


func set_fade_color(c: Color) -> void:
	fade_rect.color = Color(c.r, c.g, c.b, fade_rect.color.a)


# ======================================================================= per-frame polish
func _process(delta: float) -> void:
	_t += delta
	if warning_label.visible:
		warning_label.modulate.a = 0.62 + 0.38 * absf(sin(_t * 7.5))
	if phone_open and not _phone_ready and _phone_mode == "sms":
		# Reveal messages one by one on a timer.
		_phone_timer -= delta
		if _phone_timer <= 0.0 and _phone_shown < _phone_seq.size():
			_append_phone_message(_phone_seq[_phone_shown], _phone_shown > 0)
			_phone_shown += 1
			_phone_timer = 0.72
			if _phone_shown >= _phone_seq.size():
				_phone_ready = true
				_show_phone_hint()
	if phone_open and phone_hint.visible:
		phone_hint.modulate.a = 0.55 + 0.45 * absf(sin(_t * 3.2))
	if prompt_panel.visible and prompt_label.text != "":
		prompt_panel.modulate.a = 0.9 + 0.1 * sin(_t * 4.0)
	if intro_open:
		_intro_t += delta
		for i in _intro_line_times.size():
			var node: Control = intro_lines_box.get_child(i)
			var a: float = clampf((_intro_t - float(_intro_line_times[i])) / 0.6, 0.0, 1.0)
			node.modulate.a = a
		if _intro_t >= _intro_duration:
			_finish_intro()


# ======================================================================= input routing for overlays/menus
func _input(event: InputEvent) -> void:
	if settings_root.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close_settings()
		return
	if note_open:
		if _is_confirm(event):
			get_viewport().set_input_as_handled()
			_close_note()
		return
	if phone_open:
		if _is_confirm(event):
			get_viewport().set_input_as_handled()
			_phone_advance()
		return
	if intro_open:
		if _is_confirm(event):
			get_viewport().set_input_as_handled()
			_finish_intro()
		return
	if pause_root.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			resume.emit()
		return


func _is_confirm(event: InputEvent) -> bool:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		return true
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		return true
	if event.is_echo():
		return false
	return event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")


# ======================================================================= phone overlay
func _build_phone() -> void:
	phone_root = _make_root(Color(0.008, 0.012, 0.02, 0.82))
	phone_root.name = "PhoneOverlay"
	add_child(phone_root)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone_root.add_child(center)

	var shell := PanelContainer.new()
	shell.custom_minimum_size = Vector2(600, 640)
	shell.add_theme_stylebox_override("panel", _sb(Color(0.055, 0.065, 0.075), Color(0.30, 0.34, 0.36), 2, 26, 22.0))
	center.add_child(shell)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	shell.add_child(vbox)

	# Earpiece grille + header row.
	var grille := HBoxContainer.new()
	grille.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(grille)
	var grille_sb := Panel.new()
	grille_sb.custom_minimum_size = Vector2(86, 8)
	var grille_style := StyleBoxFlat.new()
	grille_style.bg_color = Color(0.01, 0.012, 0.014)
	grille_style.set_corner_radius_all(4)
	grille_sb.add_theme_stylebox_override("panel", grille_style)
	grille.add_child(grille_sb)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	phone_header_name = _lbl("ЛЕНА", font_bold, 34, Color(0.86, 0.93, 0.88))
	header.add_child(phone_header_name)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(sp)
	phone_header_status = _lbl("СООБЩЕНИЕ", font_pixel, 11, Color(0.55, 0.70, 0.58))
	phone_header_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(phone_header_status)

	# LCD.
	var lcd := PanelContainer.new()
	lcd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lcd_sb := _sb(Color(0.055, 0.105, 0.065), Color(0.24, 0.30, 0.22), 2, 8, 16.0)
	lcd.add_theme_stylebox_override("panel", lcd_sb)
	vbox.add_child(lcd)
	phone_scroll = ScrollContainer.new()
	phone_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	phone_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	phone_scroll.custom_minimum_size = Vector2(0, 400)
	lcd.add_child(phone_scroll)
	phone_messages = VBoxContainer.new()
	phone_messages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phone_messages.add_theme_constant_override("separation", 12)
	phone_scroll.add_child(phone_messages)

	var footer := HBoxContainer.new()
	vbox.add_child(footer)
	phone_hint = _lbl("[E]  Закрыть", font_ui, 24, C_CREAM)
	phone_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(phone_hint)
	var keys := _lbl("1  2  3\n4  5  6\n7  8  9\n*  0  #", font_pixel, 10, Color(0.32, 0.36, 0.36))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_child(keys)

	phone_root.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and phone_open:
			_phone_advance())


func show_phone(sequence: Array, mode := "sms") -> void:
	_phone_seq = sequence
	_phone_mode = mode
	_phone_shown = 0
	_phone_ready = false
	_phone_timer = 0.35
	phone_open = true
	for c in phone_messages.get_children():
		c.queue_free()
	phone_hint.visible = false
	phone_header_name.text = "ЛЕНА"
	phone_header_status.text = "ЗВОНОК · ВХОДЯЩИЙ" if mode == "call" else "СООБЩЕНИЕ"
	phone_root.visible = true
	phone_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(phone_root, "modulate:a", 1.0, 0.2)
	set_crosshair_visible(false)
	Sound.play("sms_beep", -10.0, 1.0)
	if mode == "call":
		# Call transcript appears all at once, line by line, without beeps.
		_phone_ready = false
		_phone_timer = 0.4


func _append_phone_message(entry: Dictionary, beep: bool) -> void:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 2)
	var meta := _lbl(str(entry.get("time", "")), font_pixel, 10, Color(0.42, 0.62, 0.44))
	wrap.add_child(meta)
	var body := _lbl(str(entry.get("text", "")), font_ui, 26, C_PHOSPHOR)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(500, 0)
	wrap.add_child(body)
	phone_messages.add_child(wrap)
	if beep:
		Sound.play("sms_beep", -14.0, 1.08)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(phone_scroll):
		phone_scroll.scroll_vertical = int(phone_scroll.get_v_scroll_bar().max_value)


func _show_phone_hint() -> void:
	phone_hint.text = "[E]  Закрыть" if _phone_mode != "call" else "[E]  Положить трубку"
	phone_hint.visible = true


func _phone_advance() -> void:
	if not phone_open:
		return
	if not _phone_ready:
		# Skip the reveal: show everything that is left at once.
		Sound.play("sms_beep", -14.0, 1.0)
		while _phone_shown < _phone_seq.size():
			_append_phone_message(_phone_seq[_phone_shown], false)
			_phone_shown += 1
		_phone_ready = true
		_show_phone_hint()
		return
	_close_phone()


func _close_phone() -> void:
	if not phone_open:
		return
	phone_open = false
	phone_ready_reset()
	Sound.play("ui_select", -12.0, 0.92)
	var tw := create_tween()
	tw.tween_property(phone_root, "modulate:a", 0.0, 0.16)
	await tw.finished
	if not phone_open:
		phone_root.visible = false
	phone_closed.emit()


func phone_ready_reset() -> void:
	_phone_ready = false


# ======================================================================= note overlay
func _build_note() -> void:
	note_root = _make_root(Color(0.01, 0.012, 0.018, 0.78))
	note_root.name = "NoteOverlay"
	add_child(note_root)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note_root.add_child(center)
	var paper := PanelContainer.new()
	paper.custom_minimum_size = Vector2(620, 0)
	paper.add_theme_stylebox_override("panel", _sb(Color(0.855, 0.83, 0.75), Color(0.60, 0.55, 0.44), 2, 3, 36.0))
	paper.rotation_degrees = -1.6
	center.add_child(paper)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	paper.add_child(vbox)
	note_title = _lbl("", font_bold, 30, C_INK)
	vbox.add_child(note_title)
	var rule := ColorRect.new()
	rule.color = Color(0.22, 0.18, 0.14, 0.55)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(rule)
	note_body = _lbl("", font_hand, 44, C_INK)
	note_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_body.custom_minimum_size = Vector2(540, 0)
	note_body.add_theme_constant_override("line_spacing", 2)
	vbox.add_child(note_body)
	note_hint = _lbl("[E]  Убрать", font_ui, 22, Color(0.30, 0.25, 0.20))
	note_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vbox.add_child(note_hint)
	note_root.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and note_open:
			_close_note())


func show_note(title: String, text: String) -> void:
	note_title.text = title
	note_body.text = text
	note_open = true
	note_root.visible = true
	note_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(note_root, "modulate:a", 1.0, 0.18)
	Sound.play("ui_select", -14.0, 0.86)
	set_crosshair_visible(false)


func _close_note() -> void:
	if not note_open:
		return
	note_open = false
	note_root.visible = false
	Sound.play("ui_select", -15.0, 0.9)
	note_closed.emit()


# ======================================================================= intro card
func _build_intro() -> void:
	intro_root = _make_root(Color(0.0, 0.0, 0.0, 1.0))
	intro_root.name = "IntroCard"
	add_child(intro_root)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_root.add_child(center)
	intro_lines_box = VBoxContainer.new()
	intro_lines_box.alignment = BoxContainer.ALIGNMENT_CENTER
	intro_lines_box.add_theme_constant_override("separation", 16)
	center.add_child(intro_lines_box)


func show_intro_card(lines: Array, hold := 1.8) -> void:
	for c in intro_lines_box.get_children():
		intro_lines_box.remove_child(c)
		c.queue_free()
	_intro_line_times.clear()
	var t := 0.55
	for raw in lines:
		var line: String = str(raw)
		var lbl: Label
		if line == "":
			lbl = _lbl(" ", font_ui, 16, C_DIM)
		elif line.begins_with("# "):
			lbl = _lbl(line.substr(2), font_pixel, 15, C_AMBER, 4)
		else:
			lbl = _lbl(line, font_ui, 38, C_CREAM)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.modulate.a = 0.0
		intro_lines_box.add_child(lbl)
		_intro_line_times.append(t)
		t += 0.8
	_intro_duration = t + hold
	_intro_t = 0.0
	intro_open = true
	intro_root.visible = true
	intro_root.modulate.a = 1.0
	set_crosshair_visible(false)


func _finish_intro() -> void:
	if not intro_open:
		return
	intro_open = false
	intro_root.visible = false
	intro_finished.emit()


# ======================================================================= title screen
func _build_title() -> void:
	title_root = _make_root(Color(0.008, 0.010, 0.016, 0.30))
	title_root.name = "TitleScreen"
	add_child(title_root)

	# Soft dark gradient strip on the left so the lettering always reads.
	var grad := Gradient.new()
	grad.set_color(0, Color(0.008, 0.010, 0.016, 0.88))
	grad.set_color(1, Color(0.008, 0.010, 0.016, 0.0))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 64
	gtex.height = 4
	gtex.fill_from = Vector2(0.0, 0.0)
	gtex.fill_to = Vector2(1.0, 0.0)
	var strip := TextureRect.new()
	strip.texture = gtex
	strip.stretch_mode = TextureRect.STRETCH_SCALE
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	strip.offset_right = 860
	title_root.add_child(strip)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 86
	col.offset_right = -40
	col.offset_top = 66
	col.offset_bottom = -72
	col.add_theme_constant_override("separation", 4)
	title_root.add_child(col)

	var tag := _lbl("VHS  ·  29 ДЕКАБРЯ 1998  ·  02:17", font_pixel, 13, C_AMBER, 4)
	col.add_child(tag)

	title_label = _lbl("КВАРТИРА 404", font_bold, 102, Color.WHITE)
	title_label.add_theme_constant_override("line_spacing", -10)
	var tmat := ShaderMaterial.new()
	tmat.shader = load(SH_TITLE)
	tmat.set_shader_parameter("tint", Color(0.94, 0.91, 0.84, 1.0))
	tmat.set_shader_parameter("amount", 1.0)
	title_label.material = tmat
	col.add_child(title_label)

	var sub := _lbl("APARTMENT 404", font_pixel, 20, Color(0.90, 0.76, 0.50), 4)
	col.add_child(sub)

	var rule := ColorRect.new()
	rule.color = Color(0.95, 0.74, 0.38, 0.75)
	rule.custom_minimum_size = Vector2(430, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)

	var gap0 := Control.new()
	gap0.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap0)

	var tag1 := _lbl("Ты вернулся после ночной смены.", font_ui, 28, C_CREAM, 5)
	col.add_child(tag1)
	var tag2 := _lbl("Кажется, ты здесь не один.", font_hand, 36, Color(0.86, 0.80, 0.70), 5)
	col.add_child(tag2)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)

	var hint := _lbl("WASD — движение   ·   мышь — осмотр   ·   Shift — бег\nE — действие   ·   Esc — пауза", font_pixel, 11, Color(0.82, 0.82, 0.78, 0.72), 4)
	hint.add_theme_constant_override("line_spacing", 8)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)
	var gap1 := Control.new()
	gap1.custom_minimum_size = Vector2(0, 10)
	col.add_child(gap1)

	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	col.add_child(buttons)
	title_start_btn = _make_button("Начать", 32, 340.0, 54.0)
	title_start_btn.pressed.connect(func() -> void: start_game.emit())
	buttons.add_child(title_start_btn)
	var b_settings := _make_button("Настройки", 32, 340.0, 54.0)
	b_settings.pressed.connect(func() -> void: _open_settings(true, title_start_btn))
	buttons.add_child(b_settings)
	var b_quit := _make_button("Выход", 32, 340.0, 54.0)
	b_quit.pressed.connect(func() -> void: quit_game.emit())
	buttons.add_child(b_quit)

	# bottom-right build tag
	var ver := _lbl("v1.0  ·  1998", font_pixel, 10, Color(0.80, 0.80, 0.76, 0.45), 3)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.offset_left = -260
	ver.offset_right = -44
	ver.offset_top = -38
	ver.offset_bottom = -18
	title_root.add_child(ver)


func show_title() -> void:
	title_root.visible = true
	ending_root.visible = false
	pause_root.visible = false
	settings_root.visible = false
	phone_root.visible = false
	note_root.visible = false
	intro_root.visible = false
	hud.visible = false
	phone_open = false
	note_open = false
	intro_open = false
	fade_rect.color.a = 0.0
	blackout_rect.color.a = 0.0
	subtitle_label.modulate.a = 0.0
	set_warning("")
	objective_label.text = ""
	objective_root.visible = false
	prompt_panel.visible = false
	osd_root.visible = true
	set_osd_play("PLAY", true)
	title_start_btn.grab_focus()


# ======================================================================= ending screen
func _build_ending() -> void:
	ending_root = _make_root(Color(0.0, 0.0, 0.0, 0.0))
	ending_root.name = "EndingScreen"
	add_child(ending_root)
	ending_bg = ending_root.get_child(0) as ColorRect
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ending_root.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	vbox.custom_minimum_size = Vector2(940, 0)
	center.add_child(vbox)
	ending_kicker = _lbl("КОНЦОВКА 1 / 3", font_pixel, 15, C_AMBER, 4)
	ending_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(ending_kicker)
	ending_title = _lbl("", font_bold, 84, C_CREAM, 6)
	ending_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(ending_title)
	ending_sub = _lbl("", font_pixel, 14, Color(0.72, 0.70, 0.66), 4)
	ending_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(ending_sub)
	var rule_wrap := CenterContainer.new()
	vbox.add_child(rule_wrap)
	var rule := ColorRect.new()
	rule.color = Color(0.95, 0.74, 0.38, 0.7)
	rule.custom_minimum_size = Vector2(160, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_wrap.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(gap)
	ending_lines = VBoxContainer.new()
	ending_lines.add_theme_constant_override("separation", 10)
	vbox.add_child(ending_lines)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 12)
	vbox.add_child(gap2)
	ending_stats = _lbl("", font_pixel, 11, Color(0.74, 0.73, 0.68), 4)
	ending_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(ending_stats)
	var gap3 := Control.new()
	gap3.custom_minimum_size = Vector2(0, 14)
	vbox.add_child(gap3)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 28)
	vbox.add_child(btns)
	ending_restart_btn = _make_button("Ещё раз", 28, 250.0, 54.0)
	ending_restart_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_restart_btn.pressed.connect(func() -> void: restart.emit())
	btns.add_child(ending_restart_btn)
	var b_menu := _make_button("В меню", 28, 250.0, 54.0)
	b_menu.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_menu.pressed.connect(func() -> void: to_menu.emit())
	btns.add_child(b_menu)


const ENDING_DATA := {
	"bad": {
		"index": 1, "title": "ОНА УЖЕ ДОМА", "sub": "SHE IS ALREADY HOME", "color": Color(0.30, 0.04, 0.04),
		"lines": ["Ты смотрел в зеркало слишком долго.", "Теперь она стоит у тебя за спиной. И ты уже не обернёшься."],
	},
	"good": {
		"index": 2, "title": "ЗА ДВЕРЬЮ", "sub": "BEHIND THE DOOR", "color": Color(0.015, 0.02, 0.03),
		"lines": ["Ты успел. Дверь захлопнулась за спиной.", "В подъезде пахнет сыростью и чужим дымом. Ты не оборачиваешься. Пока что."],
	},
	"marked": {
		"index": 3, "title": "ОНА ИДЁТ СЛЕДОМ", "sub": "SHE FOLLOWS", "color": Color(0.07, 0.045, 0.02),
		"lines": ["Ты успел закрыть дверь. Но она слишком долго смотрела на тебя из зеркала.", "Теперь в отражениях витрин — на одно лицо больше. Не оборачивайся в лифте."],
	},
}


func show_ending(kind: String, stats: Dictionary = {}) -> void:
	var d: Dictionary = ENDING_DATA.get(kind, ENDING_DATA["good"])
	for c in ending_lines.get_children():
		c.queue_free()
	var title_text: String = d["title"]
	var idx: int = d["index"]
	var unlocked: int = int(stats.get("unlocked", 0))
	var total: int = int(stats.get("total", 3))
	var is_new: bool = bool(stats.get("new", false))
	ending_bg.color = Color(d["color"], 0.93)
	ending_kicker.text = "КОНЦОВКА %d / %d%s" % [idx, total, "   ·   НОВАЯ" if is_new else ""]
	ending_title.text = title_text
	ending_title.add_theme_color_override("font_color", C_RED if kind == "bad" else C_CREAM)
	ending_title.add_theme_font_size_override("font_size", 76 if title_text.length() > 12 else 88)
	ending_sub.text = d["sub"]
	for line in d["lines"]:
		var l := _lbl(str(line), font_ui, 28, Color(0.88, 0.86, 0.82), 5)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(880, 0)
		ending_lines.add_child(l)
	var secs := int(stats.get("time", 0.0))
	ending_stats.text = "ВРЕМЯ  %02d:%02d    ·    ОТКРЫТО КОНЦОВОК  %d / %d" % [secs / 60, secs % 60, unlocked, total]
	hide_hud()
	title_root.visible = false
	pause_root.visible = false
	ending_root.visible = true
	ending_root.modulate.a = 0.0
	osd_root.visible = true
	set_osd_play("STOP", false)
	var tw := create_tween()
	tw.tween_property(ending_root, "modulate:a", 1.0, 0.8)
	Sound.play("tape_stop", -8.0, 1.0)
	ending_restart_btn.grab_focus()


# ======================================================================= pause menu
func _build_pause() -> void:
	pause_root = _make_root(Color(0.008, 0.010, 0.016, 0.80))
	pause_root.name = "PauseMenu"
	add_child(pause_root)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_root.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	center.add_child(vbox)
	var title := _lbl("ПАУЗА", font_pixel, 34, C_AMBER, 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var sub := _lbl("ЗАПИСЬ ПРИОСТАНОВЛЕНА", font_pixel, 11, Color(0.72, 0.72, 0.68))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	vbox.add_child(gap)
	pause_continue_btn = _make_button("Продолжить", 30, 360.0, 56.0)
	pause_continue_btn.pressed.connect(func() -> void: resume.emit())
	vbox.add_child(pause_continue_btn)
	var b := _make_button("Настройки", 30, 360.0, 56.0)
	b.pressed.connect(func() -> void: _open_settings(false, pause_continue_btn))
	vbox.add_child(b)
	b = _make_button("Начать заново", 30, 360.0, 56.0)
	b.pressed.connect(func() -> void: restart.emit())
	vbox.add_child(b)
	b = _make_button("Выйти в меню", 30, 360.0, 56.0)
	b.pressed.connect(func() -> void: to_menu.emit())
	vbox.add_child(b)


func show_pause() -> void:
	pause_root.visible = true
	set_warning("")
	prompt_panel.visible = false
	pause_continue_btn.grab_focus()


func hide_pause() -> void:
	pause_root.visible = false


# ======================================================================= settings
func _build_settings() -> void:
	settings_root = _make_root(Color(0.006, 0.008, 0.014, 0.90))
	settings_root.name = "Settings"
	add_child(settings_root)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(800, 0)
	panel.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.07, 0.085, 0.98), Color(0.42, 0.36, 0.26), 2, 8, 36.0))
	center.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var head := _lbl("НАСТРОЙКИ", font_bold, 44, C_CREAM)
	vbox.add_child(head)
	var sub := _lbl("ЗВУК  ·  УПРАВЛЕНИЕ  ·  ВИДЕО", font_pixel, 11, C_AMBER)
	vbox.add_child(sub)
	var rule := ColorRect.new()
	rule.color = Color(0.95, 0.74, 0.38, 0.35)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(rule)

	var row1 := _make_slider_row(vbox, "Общая громкость", 0.0, 1.0, 0.01)
	slider_volume = row1[0]
	val_volume = row1[1]
	slider_volume.value_changed.connect(func(v: float) -> void:
		settings["volume"] = v
		val_volume.text = "%d%%" % int(round(v * 100.0))
		settings_changed.emit())

	var row2 := _make_slider_row(vbox, "Чувствительность мыши", 0.4, 2.4, 0.05)
	slider_sens = row2[0]
	val_sens = row2[1]
	slider_sens.value_changed.connect(func(v: float) -> void:
		settings["sensitivity"] = v
		val_sens.text = "×%.2f" % v
		settings_changed.emit())

	var row3 := _make_slider_row(vbox, "Эффект VHS", 0.0, 1.5, 0.05)
	slider_vhs = row3[0]
	val_vhs = row3[1]
	slider_vhs.value_changed.connect(func(v: float) -> void:
		settings["vhs"] = v
		val_vhs.text = "%d%%" % int(round(v * 100.0))
		settings_changed.emit())

	var check_row := HBoxContainer.new()
	vbox.add_child(check_row)
	var check_lbl := _lbl("Полный экран", font_ui, 28, C_CREAM)
	check_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check_row.add_child(check_lbl)
	check_fullscreen = CheckButton.new()
	check_fullscreen.focus_mode = Control.FOCUS_ALL
	check_fullscreen.add_theme_color_override("font_color", C_CREAM)
	check_fullscreen.toggled.connect(func(on: bool) -> void:
		settings["fullscreen"] = on
		Sound.play("ui_select", -12.0, 1.05 if on else 0.92)
		settings_changed.emit())
	check_fullscreen.focus_entered.connect(func() -> void: Sound.play("ui_hover", -17.0))
	check_row.add_child(check_fullscreen)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(gap)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	vbox.add_child(footer)
	var back := _make_button("Назад", 28, 220.0, 52.0)
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.pressed.connect(_close_settings)
	footer.add_child(back)
	var note := _lbl("Изменения применяются сразу и сохраняются автоматически.\nEsc — вернуться назад.", font_ui, 20, C_DIM)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_child(note)


func _make_slider_row(parent: VBoxContainer, title: String, minv: float, maxv: float, stepv: float) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var l := _lbl(title, font_ui, 28, C_CREAM)
	l.custom_minimum_size = Vector2(320, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = minv
	s.max_value = maxv
	s.step = stepv
	s.focus_mode = Control.FOCUS_ALL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(260, 28)
	var track := _sb(Color(0.18, 0.19, 0.21), Color(0, 0, 0, 0), 0, 3)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := _sb(Color(0.95, 0.74, 0.38), Color(0, 0, 0, 0), 0, 3)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	row.add_child(s)
	var v := _lbl("", font_pixel, 12, C_CREAM)
	v.custom_minimum_size = Vector2(86, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	return [s, v]


func set_settings(d: Dictionary) -> void:
	for k in d.keys():
		if settings.has(k):
			settings[k] = d[k]
	_sync_settings_controls()
	vhs_mat.set_shader_parameter("strength", float(settings["vhs"]))


func _sync_settings_controls() -> void:
	slider_volume.set_value_no_signal(float(settings["volume"]))
	val_volume.text = "%d%%" % int(round(float(settings["volume"]) * 100.0))
	slider_sens.set_value_no_signal(float(settings["sensitivity"]))
	val_sens.text = "×%.2f" % float(settings["sensitivity"])
	slider_vhs.set_value_no_signal(float(settings["vhs"]))
	val_vhs.text = "%d%%" % int(round(float(settings["vhs"]) * 100.0))
	check_fullscreen.set_pressed_no_signal(bool(settings["fullscreen"]))


func _open_settings(from_title: bool, return_focus: Control = null) -> void:
	_settings_from_title = from_title
	_settings_return_focus = return_focus
	_sync_settings_controls()
	settings_root.visible = true
	slider_volume.grab_focus()


func _close_settings() -> void:
	if not settings_root.visible:
		return
	settings_root.visible = false
	if _settings_return_focus != null and is_instance_valid(_settings_return_focus) and _settings_return_focus.is_visible_in_tree():
		_settings_return_focus.grab_focus()
	settings_closed.emit()


func show_settings(from_title := true, return_focus: Control = null) -> void:
	_open_settings(from_title, return_focus)


# ======================================================================= external helpers
func is_modal_open() -> bool:
	return phone_open or note_open or intro_open or settings_root.visible


func set_objective_visible(v: bool) -> void:
	objective_root.visible = v and objective_label.text != ""


func reset_transient() -> void:
	clear_subtitle()
	set_warning("")
	prompt_panel.visible = false
	phone_root.visible = false
	note_root.visible = false
	intro_root.visible = false
	phone_open = false
	note_open = false
	intro_open = false
	blackout_rect.color.a = 0.0
