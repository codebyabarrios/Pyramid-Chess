extends Control

@onready var white_score_label: Label = $RightControl/WhitePoints
@onready var black_score_label: Label = $RightControl/BlackPoints
@onready var white_history: VBoxContainer = $RightControl/WhiteHistory
@onready var black_history: VBoxContainer = $RightControl/BlackHistory

var white_clock_label: Label = null
var black_clock_label: Label = null
var white_hearts_box: HBoxContainer = null
var black_hearts_box: HBoxContainer = null
var white_energy_bar: ProgressBar = null
var black_energy_bar: ProgressBar = null

var smooth_white_energy: float = 100.0
var smooth_black_energy: float = 100.0

var prev_w_frenzy: bool = false
var prev_b_frenzy: bool = false
var prev_w_stun: bool = false
var prev_b_stun: bool = false
var prev_w_energy: float = 100.0
var prev_b_energy: float = 100.0

var white_pulse_tween: Tween = null
var black_pulse_tween: Tween = null
var panel_flash_tween: Tween = null
var right_panel_node: Control = null
var right_panel_original_modulate: Color = Color.WHITE

const P1_COLOR := Color("#38bdf8")
const P2_COLOR := Color("#fb7185")

const CLOCK_LOW_TIME_COLOR := Color("#ff4d4d")
const CLOCK_ZERO_TIME_COLOR := Color("#ff0000")

var white_id_label: Label = null
var black_id_label: Label = null
var white_mode_label: Label = null
var black_mode_label: Label = null
var white_stun_bar_label: Label = null
var black_stun_bar_label: Label = null

var _white_bar_base_pos: Vector2 = Vector2.ZERO
var _black_bar_base_pos: Vector2 = Vector2.ZERO
var _shake_clock: float = 0.0

var white_bar_border: Panel = null
var black_bar_border: Panel = null
var dark_mode_badge: Label = null

func _ready():
	self.process_mode = Node.PROCESS_MODE_ALWAYS
	self.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	white_score_label = find_child("WhitePoints", true, false)
	black_score_label = find_child("BlackPoints", true, false)
	white_history = find_child("WhiteHistory", true, false)
	black_history = find_child("BlackHistory", true, false)
	
	right_panel_node = find_child("ControlDerecha", true, false)
	if right_panel_node == null:
		right_panel_node = find_child("RightControl", true, false)
	if right_panel_node != null:
		right_panel_original_modulate = right_panel_node.modulate
	
	white_id_label = null
	black_id_label = null
	white_mode_label = _create_bar_mode_label()
	black_mode_label = _create_bar_mode_label()
	white_mode_label.visible = false
	black_mode_label.visible = false
	white_mode_label.modulate.a = 0.0
	black_mode_label.modulate.a = 0.0
	
	white_stun_bar_label = _create_stun_overlay_label()
	black_stun_bar_label = _create_stun_overlay_label()
	
	var init_w_time := float(Gamemanager.white_time_left) if "white_time_left" in Gamemanager else -1.0
	var init_b_time := float(Gamemanager.black_time_left) if "black_time_left" in Gamemanager else -1.0
	white_clock_label = _create_ui_clock(init_w_time)
	black_clock_label = _create_ui_clock(init_b_time)
	white_hearts_box = _create_ui_hearts()
	black_hearts_box = _create_ui_hearts()
	white_energy_bar = _create_energy_bar(P1_COLOR)
	black_energy_bar = _create_energy_bar(P2_COLOR)
	white_bar_border = _create_bar_outer_frame(P1_COLOR)
	black_bar_border = _create_bar_outer_frame(P2_COLOR)
	
	add_child(white_mode_label)
	add_child(black_mode_label)
	add_child(white_clock_label)
	add_child(black_clock_label)
	add_child(white_hearts_box)
	add_child(black_hearts_box)
	add_child(white_energy_bar)
	add_child(black_energy_bar)
	white_energy_bar.add_child(white_stun_bar_label)
	black_energy_bar.add_child(black_stun_bar_label)
	white_energy_bar.add_child(white_bar_border)
	black_energy_bar.add_child(black_bar_border)
	
	_apply_player_identity_styles()
	_update_energy_bar_colors() 
	
	await get_tree().process_frame
	_reposition_ui()
	update_score_labels()
	update_hearts()
	_setup_dark_mode_badge()
	
	smooth_white_energy = Gamemanager.white_energy
	smooth_black_energy = Gamemanager.black_energy
	prev_w_energy = Gamemanager.white_energy
	prev_b_energy = Gamemanager.black_energy

func _update_clock_color(clock_lbl: Label, time_left: float, normal_color: Color) -> void:
	if not is_instance_valid(clock_lbl):
		return
	if time_left <= 0.0:
		_set_label_text_color(clock_lbl, CLOCK_ZERO_TIME_COLOR)
	elif time_left < 30.0:
		_set_label_text_color(clock_lbl, CLOCK_LOW_TIME_COLOR)
	else:
		_set_label_text_color(clock_lbl, normal_color)

func _process(delta: float) -> void:
	_shake_clock += delta

	var palette := _get_rider_style_colors()
	var p1_col: Color = palette["p1"]
	var p2_col: Color = palette["p2"]

	if is_instance_valid(white_clock_label):
		var w_time = max(0, Gamemanager.white_time_left)
		var w_min = int(w_time) / 60
		var w_sec = int(w_time) % 60
		white_clock_label.text = "TIME: %02d:%02d" % [w_min, w_sec]
		_update_clock_color(white_clock_label, w_time, p1_col)

	if is_instance_valid(black_clock_label):
		var b_time = max(0, Gamemanager.black_time_left)
		var b_min = int(b_time) / 60
		var b_sec = int(b_time) % 60
		black_clock_label.text = "TIME: %02d:%02d" % [b_min, b_sec]
		_update_clock_color(black_clock_label, b_time, p2_col)

	smooth_white_energy = lerpf(smooth_white_energy, Gamemanager.white_energy, delta * 8.0)
	smooth_black_energy = lerpf(smooth_black_energy, Gamemanager.black_energy, delta * 8.0)

	var w_moving := Gamemanager.is_rider_moving("white") if Gamemanager.has_method("is_rider_moving") else false
	var b_moving := Gamemanager.is_rider_moving("black") if Gamemanager.has_method("is_rider_moving") else false

	if not is_instance_valid(white_mode_label):
		white_mode_label = null
	if not is_instance_valid(black_mode_label):
		black_mode_label = null
	if not is_instance_valid(white_energy_bar):
		white_energy_bar = null
	if not is_instance_valid(black_energy_bar):
		black_energy_bar = null
	if not is_instance_valid(white_stun_bar_label):
		white_stun_bar_label = null
	if not is_instance_valid(black_stun_bar_label):
		black_stun_bar_label = null

	_update_single_energy_visual("white", white_energy_bar, white_mode_label, white_stun_bar_label, smooth_white_energy, Gamemanager.white_energy, Gamemanager.white_is_frenzy, Gamemanager.white_is_stunned, w_moving, _white_bar_base_pos)
	_update_single_energy_visual("black", black_energy_bar, black_mode_label, black_stun_bar_label, smooth_black_energy, Gamemanager.black_energy, Gamemanager.black_is_frenzy, Gamemanager.black_is_stunned, b_moving, _black_bar_base_pos)

	update_score_labels()

	_check_status_popups("white", Gamemanager.white_is_frenzy, Gamemanager.white_is_stunned, Gamemanager.white_energy, prev_w_frenzy, prev_w_stun, prev_w_energy)
	_check_status_popups("black", Gamemanager.black_is_frenzy, Gamemanager.black_is_stunned, Gamemanager.black_energy, prev_b_frenzy, prev_b_stun, prev_b_energy)

	prev_w_frenzy = Gamemanager.white_is_frenzy
	prev_w_stun = Gamemanager.white_is_stunned
	prev_w_energy = Gamemanager.white_energy

	prev_b_frenzy = Gamemanager.black_is_frenzy
	prev_b_stun = Gamemanager.black_is_stunned
	prev_b_energy = Gamemanager.black_energy

func _check_status_popups(side: String, is_frenzy: bool, is_stunned: bool, current_energy: float, p_frenzy: bool, p_stunned: bool, p_energy: float):
	var diff = Global.difficulty
	
	if diff == "easy":
		if is_frenzy and not p_frenzy:
			_show_ui_popup("⚡ FRENZY ACTIVE! (2X PTS) ⚡", side, Color("#ffd700"))
			
	elif diff in ["medium", "hard"]:
		if is_stunned and not p_stunned:
			_show_ui_popup("STUNNED!", side, Color("#ff0000"))
		elif not is_stunned and p_stunned:
			_show_ui_popup("RECOVERED!", side, Color("#00ff00"))
			
		if current_energy >= 100.0 and p_energy < 100.0 and not is_stunned:
			_show_ui_popup("MAX STAMINA", side, Color("#ffffff"))

func _show_ui_popup(msg: String, side: String, color: Color):
	if get_tree().paused:
		return
	var lbl = Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.custom_minimum_size = Vector2(300, 30)
	lbl.add_to_group("floating_texts")
	
	var settings = LabelSettings.new()
	settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 12
	settings.font_color = color
	settings.outline_size = 4
	settings.outline_color = Color.BLACK
	lbl.label_settings = settings
	
	lbl.top_level = true
	add_child(lbl)
	
	var start_pos = Vector2.ZERO
	if side == "white" and is_instance_valid(white_energy_bar):
		start_pos = white_energy_bar.global_position + Vector2(white_energy_bar.size.x / 2.0 - 150, -25)
	elif side == "black" and is_instance_valid(black_energy_bar):
		start_pos = black_energy_bar.global_position + Vector2(black_energy_bar.size.x / 2.0 - 150, -25)
	else:
		lbl.queue_free()
		return
	
	lbl.global_position = start_pos
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(lbl, "global_position:y", start_pos.y - 45, 1.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(lbl, "modulate:a", 0.0, 1.8).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(lbl.queue_free)

func update_score_labels() -> void:
	var diff := String(Global.difficulty).to_lower()
	if is_instance_valid(white_score_label):
		white_score_label.visible = true
		var w_suffix := " [x2]" if (diff == "easy" and Gamemanager.white_is_frenzy) else ""
		white_score_label.text = Gamemanager.format_points(Gamemanager.white_points) + "  PTS" + w_suffix
	if is_instance_valid(black_score_label):
		black_score_label.visible = true
		var b_suffix := " [x2]" if (diff == "easy" and Gamemanager.black_is_frenzy) else ""
		black_score_label.text = Gamemanager.format_points(Gamemanager.black_points) + "  PTS" + b_suffix

func add_operation_to_history(rider_color: String, operation_text: String, text_color: Color) -> void:
	var target = white_history if rider_color == "white" else black_history
	if not is_instance_valid(target): 
		return
	var palette := _get_rider_style_colors()
	var final_col: Color = palette["p1"] if rider_color == "white" else palette["p2"]
	
	var item = Label.new()
	item.text = operation_text
	item.horizontal_alignment = 0
	item.grow_horizontal = 0
	var settings = LabelSettings.new()
	settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 20 
	settings.font_color = final_col
	settings.outline_size = 0
	item.label_settings = settings
	_set_label_text_color(item, final_col)
	
	target.add_child(item)
	target.move_child(item, 0)
	if target.get_child_count() > 4: 
		target.get_child(target.get_child_count() - 1).queue_free()

func clear_history() -> void:
	if is_instance_valid(white_history):
		for child in white_history.get_children(): child.queue_free()
	if is_instance_valid(black_history):
		for child in black_history.get_children(): child.queue_free()
	update_hearts() 

func _create_ui_hearts() -> HBoxContainer:
	var box = HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(3):
		var heart = Label.new()
		heart.text = "♥" 
		heart.custom_minimum_size = Vector2(28, 28)
		heart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heart.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var settings = LabelSettings.new()
		settings.font = load("res://PressStart2P.ttf")
		settings.font_size = 22
		settings.font_color = Color("#ff2222")
		settings.outline_size = 5
		settings.outline_color = Color(0.75, 0.75, 0.75, 0.75)
		heart.label_settings = settings
		box.add_child(heart)
	return box

func update_hearts():
	var p2_exists = false
	
	for p in get_tree().get_nodes_in_group("players"):
		if "is_white" in p and not p.is_white:
			p2_exists = true
	
	if is_instance_valid(white_hearts_box):
		_update_heart_box(white_hearts_box, Gamemanager.white_health)
	
	if is_instance_valid(black_hearts_box):
		if p2_exists:
			black_hearts_box.visible = true
			_update_heart_box(black_hearts_box, Gamemanager.black_health)
		else:
			black_hearts_box.visible = false

func _update_heart_box(box: HBoxContainer, health: int):
	if not is_instance_valid(box):
		return
	for i in range(box.get_child_count()):
		var heart = box.get_child(i) as Control
		if heart == null:
			continue
		heart.custom_minimum_size = Vector2(28, 28)
		if i < health:
			heart.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if health != 1 or i != 0:
				heart.scale = Vector2.ONE
		else:
			heart.scale = Vector2.ONE
			heart.modulate = Color(0.45, 0.45, 0.45, 0.55)

func ensure_hud_visible() -> void:
	if is_instance_valid(white_score_label):
		white_score_label.visible = true
		white_score_label.modulate = Color.WHITE
	if is_instance_valid(black_score_label):
		black_score_label.visible = true
		black_score_label.modulate = Color.WHITE
	if is_instance_valid(white_clock_label):
		white_clock_label.visible = true
		white_clock_label.modulate = Color.WHITE
	if is_instance_valid(black_clock_label):
		black_clock_label.visible = true
		black_clock_label.modulate = Color.WHITE
	_reposition_ui()

func flash_hud_panel() -> void:
	var targets: Array[CanvasItem] = []
	if is_instance_valid(white_hearts_box):
		targets.append(white_hearts_box)
	if is_instance_valid(black_hearts_box) and black_hearts_box.visible:
		targets.append(black_hearts_box)
	
	for item in targets:
		item.modulate = Color(1.6, 0.3, 0.3, 1.0)
		var t := create_tween()
		t.tween_property(item, "modulate", Color.WHITE, 0.3)

func on_player_lost_health(side: String, new_health: int) -> void:
	var box := white_hearts_box if side == "white" else black_hearts_box
	if not is_instance_valid(box):
		ensure_hud_visible()
		return
	
	update_hearts()
	_refresh_critical_heartbeat()
	
	var lost_index := clampi(new_health, 0, box.get_child_count() - 1)
	var heart := box.get_child(lost_index) as Control
	if is_instance_valid(heart):
		var pivot := heart.get_combined_minimum_size() * 0.5
		heart.pivot_offset = pivot
		heart.modulate = Color(1.8, 1.8, 1.8, 1.0)
		heart.scale = Vector2(1.3, 1.3)
		var t := create_tween()
		t.set_parallel(true)
		t.tween_property(heart, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(heart, "modulate", Color(0.45, 0.45, 0.45, 0.55), 0.25)
	
	ensure_hud_visible()

func _refresh_critical_heartbeat() -> void:
	var white_crit := (Gamemanager.white_health == 1 and Gamemanager.active_game and not Gamemanager.is_game_over_triggered)
	var black_crit := (Gamemanager.black_health == 1 and Gamemanager.active_game and not Gamemanager.is_game_over_triggered)
	
	if white_crit:
		_start_heart_loop("white")
	else:
		_stop_heart_loop("white")
	
	if black_crit:
		_start_heart_loop("black")
	else:
		_stop_heart_loop("black")
	
	if not white_crit and not black_crit:
		AudioManager.stop_heartbeat_sound()

func _start_heart_loop(side: String) -> void:
	var box := white_hearts_box if side == "white" else black_hearts_box
	if not is_instance_valid(box) or not box.visible or box.get_child_count() == 0:
		return
	
	var last_heart := box.get_child(0) as Control
	if not is_instance_valid(last_heart):
		return
	
	_stop_heart_loop(side)
	last_heart.pivot_offset = last_heart.get_combined_minimum_size() * 0.5
	
	var beat_len := AudioManager.get_critical_duration()
	var half_beat := beat_len * 0.5
	
	var tween := create_tween()
	tween.set_loops()
	tween.tween_callback(func():
		if Gamemanager.active_game and not Gamemanager.is_game_over_triggered:
			AudioManager.play_heartbeat_beat()
	)
	tween.tween_property(last_heart, "scale", Vector2(1.25, 1.25), half_beat)
	tween.tween_property(last_heart, "scale", Vector2(1.0, 1.0), half_beat)
	
	if side == "white":
		white_pulse_tween = tween
	else:
		black_pulse_tween = tween

func _stop_heart_loop(side: String) -> void:
	var box := white_hearts_box if side == "white" else black_hearts_box
	if side == "white":
		if white_pulse_tween != null and white_pulse_tween.is_valid():
			white_pulse_tween.kill()
		white_pulse_tween = null
	else:
		if black_pulse_tween != null and black_pulse_tween.is_valid():
			black_pulse_tween.kill()
		black_pulse_tween = null
	
	if is_instance_valid(box) and box.get_child_count() > 0:
		var last_heart := box.get_child(0) as Control
		if is_instance_valid(last_heart):
			last_heart.scale = Vector2.ONE

func stop_all_critical_hud() -> void:
	_stop_heart_loop("white")
	_stop_heart_loop("black")
	AudioManager.stop_heartbeat_sound()

func _create_ui_clock(initial_seconds: float = -1.0) -> Label:
	var label = Label.new()
	if initial_seconds >= 0.0:
		var t = max(0.0, initial_seconds)
		var mins := int(t) / 60
		var secs := int(t) % 60
		label.text = "TIME: %02d:%02d" % [mins, secs]
	else:
		label.text = "TIME: --:--"
	label.process_mode = Node.PROCESS_MODE_ALWAYS
	var settings = LabelSettings.new()
	settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 18 
	settings.font_color = Color.WHITE
	settings.outline_size = 0
	label.label_settings = settings
	return label

func _create_energy_bar(border_color: Color = Color("#000000")) -> ProgressBar:
	var bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(196, 24)
	bar.size = Vector2(196, 24)
	bar.show_percentage = false
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100

	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	bg_style.border_width_left = 0
	bg_style.border_width_top = 0
	bg_style.border_width_right = 0
	bg_style.border_width_bottom = 0
	bg_style.border_color = border_color
	bg_style.set_corner_radius_all(3)
	bg_style.content_margin_left = 2
	bg_style.content_margin_right = 2
	bg_style.content_margin_top = 2
	bg_style.content_margin_bottom = 2
	bar.add_theme_stylebox_override("background", bg_style)

	var fg_style = StyleBoxFlat.new()
	fg_style.bg_color = Color("#22c55e")
	fg_style.set_corner_radius_all(2)
	fg_style.expand_margin_left = 0.0
	fg_style.expand_margin_right = 0.0
	fg_style.expand_margin_top = 0.0
	fg_style.expand_margin_bottom = 0.0
	fg_style.content_margin_left = 0.0
	fg_style.content_margin_right = 0.0
	fg_style.content_margin_top = 0.0
	fg_style.content_margin_bottom = 0.0
	bar.add_theme_stylebox_override("fill", fg_style)
	return bar

func _update_energy_bar_colors():
	_apply_player_identity_styles()

func _reposition_ui() -> void:
	var clock_y = size.y - 80.0
	var hearts_offset_y = 100.0
	var energy_offset_y = 145.0

	if Global.total_players == 1:
		if Global.selected_side == "white":
			if is_instance_valid(white_score_label):
				white_score_label.visible = true
				var center_x = white_score_label.global_position.x + (white_score_label.size.x / 2.0)
				if is_instance_valid(white_clock_label):
					white_clock_label.global_position = Vector2(center_x - 70.0, clock_y)
					white_clock_label.visible = true
				if is_instance_valid(white_hearts_box):
					var half_w = white_hearts_box.get_minimum_size().x / 2.0
					white_hearts_box.global_position = Vector2(center_x - half_w, white_score_label.global_position.y - hearts_offset_y)
					white_hearts_box.visible = true
				if is_instance_valid(white_energy_bar):
					var half_bar = white_energy_bar.custom_minimum_size.x / 2.0
					_white_bar_base_pos = Vector2(center_x - half_bar, white_score_label.global_position.y - energy_offset_y)
					white_energy_bar.global_position = _white_bar_base_pos
					white_energy_bar.visible = true
					_position_bar_labels(white_energy_bar, white_id_label, white_mode_label)

			if is_instance_valid(black_clock_label): black_clock_label.queue_free()
			if is_instance_valid(black_hearts_box): black_hearts_box.queue_free()
			if is_instance_valid(black_energy_bar): black_energy_bar.queue_free()
			if is_instance_valid(black_id_label): black_id_label.queue_free()
			if is_instance_valid(black_mode_label): black_mode_label.queue_free()
		else:
			if is_instance_valid(black_score_label):
				black_score_label.visible = true
				var center_x = black_score_label.global_position.x + (black_score_label.size.x / 2.0)
				if is_instance_valid(black_clock_label):
					black_clock_label.global_position = Vector2(center_x - 70.0, clock_y)
					black_clock_label.visible = true
				if is_instance_valid(black_hearts_box):
					var half_w = black_hearts_box.get_minimum_size().x / 2.0
					black_hearts_box.global_position = Vector2(center_x - half_w, black_score_label.global_position.y - hearts_offset_y)
					black_hearts_box.visible = true
				if is_instance_valid(black_energy_bar):
					var half_bar = black_energy_bar.custom_minimum_size.x / 2.0
					_black_bar_base_pos = Vector2(center_x - half_bar, black_score_label.global_position.y - energy_offset_y)
					black_energy_bar.global_position = _black_bar_base_pos
					black_energy_bar.visible = true
					_position_bar_labels(black_energy_bar, black_id_label, black_mode_label)

			if is_instance_valid(white_clock_label): white_clock_label.queue_free()
			if is_instance_valid(white_hearts_box): white_hearts_box.queue_free()
			if is_instance_valid(white_energy_bar): white_energy_bar.queue_free()
			if is_instance_valid(white_id_label): white_id_label.queue_free()
			if is_instance_valid(white_mode_label): white_mode_label.queue_free()
	else:
		if is_instance_valid(white_score_label):
			white_score_label.visible = true
			var center_x1 = white_score_label.global_position.x + (white_score_label.size.x / 2.0)
			if is_instance_valid(white_clock_label):
				white_clock_label.global_position = Vector2(center_x1 - 70.0, clock_y)
				white_clock_label.visible = true
			if is_instance_valid(white_hearts_box):
				var half_w1 = white_hearts_box.get_minimum_size().x / 2.0
				white_hearts_box.global_position = Vector2(center_x1 - half_w1, white_score_label.global_position.y - hearts_offset_y)
				white_hearts_box.visible = true
			if is_instance_valid(white_energy_bar):
				var half_bar1 = white_energy_bar.custom_minimum_size.x / 2.0
				_white_bar_base_pos = Vector2(center_x1 - half_bar1, white_score_label.global_position.y - energy_offset_y)
				white_energy_bar.global_position = _white_bar_base_pos
				white_energy_bar.visible = true
				_position_bar_labels(white_energy_bar, white_id_label, white_mode_label)

		if is_instance_valid(black_score_label):
			black_score_label.visible = true
			var center_x2 = black_score_label.global_position.x + (black_score_label.size.x / 2.0)
			if is_instance_valid(black_clock_label):
				black_clock_label.global_position = Vector2(center_x2 - 70.0, clock_y)
				black_clock_label.visible = true
			if is_instance_valid(black_hearts_box):
				var half_w2 = black_hearts_box.get_minimum_size().x / 2.0
				black_hearts_box.global_position = Vector2(center_x2 - half_w2, black_score_label.global_position.y - hearts_offset_y)
				black_hearts_box.visible = true
			if is_instance_valid(black_energy_bar):
				var half_bar2 = black_energy_bar.custom_minimum_size.x / 2.0
				_black_bar_base_pos = Vector2(center_x2 - half_bar2, black_score_label.global_position.y - energy_offset_y)
				black_energy_bar.global_position = _black_bar_base_pos
				black_energy_bar.visible = true
				_position_bar_labels(black_energy_bar, black_id_label, black_mode_label)

	apply_rider_colors_to_ui()

func _on_check_button_toggled(toggled_on: bool):
	Global.show_guide_arrows = toggled_on

func set_pause_hud_state(paused_active: bool) -> void:
	for child in get_children():
		if child is Label and child != white_score_label and child != black_score_label and child != white_clock_label and child != black_clock_label:
			var lbl := child as Label
			if lbl.top_level:
				lbl.visible = not paused_active
	for lbl in get_tree().get_nodes_in_group("floating_texts"):
		if is_instance_valid(lbl) and lbl is CanvasItem:
			(lbl as CanvasItem).visible = not paused_active

func _create_player_id_label(text_val: String, color_val: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var settings := LabelSettings.new()
	settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 13
	settings.font_color = color_val
	settings.outline_size = 4
	settings.outline_color = Color.BLACK
	lbl.label_settings = settings
	return lbl

func _create_bar_mode_label() -> Label:
	var lbl := Label.new()
	lbl.text = "BONUS x2"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var settings := LabelSettings.new()
	settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 15
	settings.font_color = Color.WHITE
	settings.outline_size = 0
	lbl.label_settings = settings
	return lbl

func _create_stun_overlay_label() -> Label:
	var lbl := Label.new()
	lbl.text = "STUNNED!"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.visible = false
	var settings := LabelSettings.new()
	settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 10
	settings.font_color = Color("#ff2a2a")
	settings.outline_size = 3
	settings.outline_color = Color.BLACK
	lbl.label_settings = settings
	return lbl

func _position_bar_labels(bar: ProgressBar, id_lbl: Label, mode_lbl: Label) -> void:
	if is_instance_valid(id_lbl):
		id_lbl.visible = false
	if not is_instance_valid(bar) or not is_instance_valid(mode_lbl):
		return
	var bar_width := bar.custom_minimum_size.x if bar.custom_minimum_size.x > 0.0 else bar.size.x
	var bar_center_x := bar.global_position.x + (bar_width * 0.5)
	mode_lbl.reset_size()
	var mode_w := mode_lbl.get_combined_minimum_size().x
	mode_lbl.global_position = Vector2(bar_center_x - (mode_w * 0.5), bar.global_position.y - 26.0)

func _apply_player_identity_styles() -> void:
	if is_instance_valid(white_id_label):
		white_id_label.visible = false
	if is_instance_valid(black_id_label):
		black_id_label.visible = false

	apply_rider_colors_to_ui()

func _update_single_energy_visual(side: String, bar: ProgressBar, mode_lbl: Node, stun_lbl: Label, smooth_val: float, raw_val: float, is_frenzy: bool, is_stunned: bool, is_moving: bool, base_pos: Vector2) -> void:
	if not is_instance_valid(bar):
		return

	var fg := bar.get_theme_stylebox("fill")
	if not (fg is StyleBoxFlat):
		fg = StyleBoxFlat.new()
		bar.add_theme_stylebox_override("fill", fg)
	var fg_flat := fg as StyleBoxFlat

	var palette := _get_rider_style_colors()
	var side_col: Color = palette["p1"] if side == "white" else palette["p2"]

	var diff := String(Global.difficulty).to_lower()
	var fill_color := side_col
	var header_text := "BONUS x2"
	var header_color := side_col
	var shake_amp := 0.0
	var show_stun := false

	if diff == "easy":
		header_text = "BONUS x2"
		if is_frenzy:
			var pulse := (sin(_shake_clock * 18.0) + 1.0) * 0.5
			fill_color = side_col.lerp(Color("#ffffff"), pulse)
			header_text = "BONUS x2 [ACTIVE]"
			header_color = side_col.lightened(0.35)
		else:
			fill_color = side_col
			header_color = side_col
	elif diff == "medium":
		header_text = "STAMINA"
		if is_stunned or raw_val <= 0.0:
			show_stun = true
			fill_color = side_col.lerp(Color("#ef4444"), 0.75)
			header_text = "STAMINA"
			header_color = Color("#ff4d4d")
			bar.value = clampf(raw_val, 0.0, 100.0)
		else:
			bar.value = smooth_val
			if raw_val > 30.0:
				fill_color = side_col
				header_color = side_col
			elif raw_val >= 15.0:
				fill_color = side_col.lerp(Color("#f97316"), 0.55)
				header_color = side_col.lerp(Color("#fb923c"), 0.55)
			else:
				var crit_pulse := (sin(_shake_clock * 16.0) + 1.0) * 0.5
				fill_color = side_col.lerp(Color("#dc2626"), 0.7).lerp(Color("#ff9e9e"), crit_pulse * 0.5)
				header_color = Color("#ff4d4d")
	else:
		header_text = "SURVIVAL"
		bar.value = smooth_val
		if is_moving:
			var glow := (sin(_shake_clock * 8.0) + 1.0) * 0.5
			fill_color = side_col.lerp(Color("#38bdf8"), glow * 0.45)
			header_text = "SURVIVAL ▲"
			header_color = side_col
		else:
			fill_color = side_col.lerp(Color("#ef4444"), 0.65)
			header_text = "SURVIVAL ▼"
			header_color = Color("#ff4d4d")
			shake_amp = 2.0

	if not (diff == "medium" and (is_stunned or raw_val <= 0.0)):
		bar.value = smooth_val

	fg_flat.bg_color = fill_color

	if is_instance_valid(mode_lbl) and mode_lbl is Label:
		var lbl := mode_lbl as Label
		lbl.text = header_text
		_set_label_text_color(lbl, header_color)
		var bar_width := bar.custom_minimum_size.x if bar.custom_minimum_size.x > 0.0 else bar.size.x
		var bar_center_x := bar.global_position.x + (bar_width * 0.5)
		lbl.reset_size()
		var mode_w := lbl.get_combined_minimum_size().x
		lbl.global_position = Vector2(bar_center_x - (mode_w * 0.5), bar.global_position.y - 26.0)

	if is_instance_valid(stun_lbl):
		stun_lbl.visible = show_stun
		if show_stun:
			var stun_blink := 0.3 + (0.7 * absf(sin(_shake_clock * 14.0)))
			stun_lbl.modulate = Color(1.0, 1.0, 1.0, stun_blink)

	if base_pos != Vector2.ZERO:
		if shake_amp > 0.0:
			var jitter_x := sin(_shake_clock * 55.0) * shake_amp
			var jitter_y := cos(_shake_clock * 43.0) * (shake_amp * 0.5)
			bar.global_position = base_pos + Vector2(jitter_x, jitter_y)
		else:
			bar.global_position = base_pos

func _create_bar_outer_frame(frame_color: Color) -> Panel:
	var frame := Panel.new()
	frame.name = "OuterFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.z_index = 20
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_outer_frame_style(frame, frame_color)
	return frame

func _apply_outer_frame_style(frame: Panel, frame_color: Color) -> void:
	if not is_instance_valid(frame):
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = frame_color
	sb.set_corner_radius_all(3)
	frame.add_theme_stylebox_override("panel", sb)

func _get_rider_style_colors() -> Dictionary:
	var set_name := String(Global.current_set_name).to_lower()
	match set_name:
		"warhol":
			return {
				"p1": Color("#eb2a88"),
				"p2": Color("#1646b5")
			}
		"beige":
			return {
				"p1": Color("#ede39a"),
				"p2": Color("#242220")
			}
		"retro":
			return {
				"p1": Color("#b7d5e5"),
				"p2": Color("#242945")
			}
		_:
			# BTN SET B&W ("comun")
			return {
				"p1": Color("#efece4"),
				"p2": Color("#242322")
			}

func _set_label_text_color(lbl: Label, col: Color) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.add_theme_color_override("font_color", col)
	if lbl.label_settings != null:
		lbl.label_settings.font_color = col
		lbl.label_settings.outline_size = 0

func apply_rider_colors_to_ui() -> void:
	var palette := _get_rider_style_colors()
	var p1_col: Color = palette["p1"]
	var p2_col: Color = palette["p2"]
	
	_set_label_text_color(white_score_label, p1_col)
	_set_label_text_color(black_score_label, p2_col)
	_update_clock_color(white_clock_label, max(0.0, Gamemanager.white_time_left), p1_col)
	_update_clock_color(black_clock_label, max(0.0, Gamemanager.black_time_left), p2_col)
	
	var white_title_lbl := find_child("WhiteTitle", true, false) as Label
	if white_title_lbl == null:
		white_title_lbl = find_child("WhiteLabel", true, false) as Label
	_set_label_text_color(white_title_lbl, p1_col)
	
	var black_label_lbl := find_child("Black_label", true, false) as Label
	if black_label_lbl == null:
		black_label_lbl = find_child("BlackLabel", true, false) as Label
	_set_label_text_color(black_label_lbl, p2_col)
	
	_apply_color_to_history_container(white_history, p1_col)
	_apply_color_to_history_container(black_history, p2_col)
	
	# Contorno opuesto en cada barra
	_apply_outer_frame_style(white_bar_border, p2_col)
	_apply_outer_frame_style(black_bar_border, p1_col)
	
	var scene_root := get_tree().current_scene
	if scene_root != null:
		_apply_side_colors_to_remaining_labels(scene_root, p1_col, p2_col)

func _apply_color_to_history_container(history_box: VBoxContainer, side_color: Color) -> void:
	if not is_instance_valid(history_box):
		return
	for child in history_box.get_children():
		if child is Label:
			_set_label_text_color(child as Label, side_color)

func _is_heart_label(lbl: Label) -> bool:
	if not is_instance_valid(lbl):
		return false
	if is_instance_valid(white_hearts_box) and white_hearts_box.is_ancestor_of(lbl):
		return true
	if is_instance_valid(black_hearts_box) and black_hearts_box.is_ancestor_of(lbl):
		return true
	return false

func _apply_side_colors_to_remaining_labels(root: Node, p1_col: Color, p2_col: Color) -> void:
	if root == null:
		return
	var mid_x := size.x * 0.5
	for child in root.get_children():
		if child is Label:
			var lbl := child as Label
			if _is_heart_label(lbl):
				continue
			if lbl == white_clock_label or lbl == black_clock_label:
				continue
			if lbl == white_score_label or lbl == black_score_label:
				continue
			var side_col := p1_col if lbl.global_position.x < mid_x else p2_col
			_set_label_text_color(lbl, side_col)
		_apply_side_colors_to_remaining_labels(child, p1_col, p2_col)

func _setup_dark_mode_badge() -> void:
	if not Global.is_dark_mode_active:
		return
	if dark_mode_badge != null and is_instance_valid(dark_mode_badge):
		set_dark_mode_status(false)
		return
	dark_mode_badge = Label.new()
	dark_mode_badge.name = "DarkModeBadge"
	dark_mode_badge.text = "LIGHTS ON"
	dark_mode_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var settings := LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 12
	settings.font_color = Color("#ffd700")
	settings.outline_size = 3
	settings.outline_color = Color.BLACK
	dark_mode_badge.label_settings = settings
	add_child(dark_mode_badge)
	dark_mode_badge.position = Vector2((size.x * 0.5) - 70.0, 14.0)
	set_dark_mode_status(false)

func set_dark_mode_status(is_dark: bool) -> void:
	if not Global.is_dark_mode_active:
		if is_instance_valid(dark_mode_badge):
			dark_mode_badge.visible = false
		return
	if dark_mode_badge == null or not is_instance_valid(dark_mode_badge):
		_setup_dark_mode_badge()
	if is_instance_valid(dark_mode_badge):
		dark_mode_badge.visible = true
		dark_mode_badge.position = Vector2((size.x * 0.5) - 70.0, 14.0)
		if is_dark:
			dark_mode_badge.text = "DARKNESS"
			_set_label_text_color(dark_mode_badge, Color("#ffaa22"))
		else:
			dark_mode_badge.text = "LIGHTS ON"
			_set_label_text_color(dark_mode_badge, Color("#ffd700"))
