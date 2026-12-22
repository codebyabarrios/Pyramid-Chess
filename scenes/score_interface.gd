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

const PANEL_BG_COLOR := Color("#161210", 0.72)
const PANEL_BORDER_COLOR := Color("#c89d4c", 0.88)
const NAME_TEXT_COLOR := Color("#fff7ed")
const HEART_FILLED_COLOR := Color("#ff2a3c")
const HEART_EMPTY_COLOR := Color("#2a2e39", 0.70)

var p1_column_panel: PanelContainer = null
var p2_column_panel: PanelContainer = null
var p1_name_label: Label = null
var p2_name_label: Label = null
var white_op_badge: PanelContainer = null
var black_op_badge: PanelContainer = null
var white_op_label: Label = null
var black_op_label: Label = null
var unified_clock_panel: PanelContainer = null
var unified_clock_label: Label = null

const P1_PANEL_WIDTH := 260.0
const P1_PANEL_HEIGHT := 430.0
const P1_PANEL_X := 24.0

const P2_PANEL_WIDTH := 260.0
const P2_PANEL_HEIGHT := 430.0
const P2_MARGIN_RIGHT := 24.0

var white_op_tween: Tween = null
var black_op_tween: Tween = null
var intro_hud_hidden: bool = false

const P2_LIGHT_PANEL_BG := Color("#786552", 0.84)
const DARK_TEXT_OUTLINE := Color("#f8fafc", 0.90)
const P1_LIGHT_PANEL_BG := Color("#786552", 0.84)

var _last_white_score_str: String = ""
var _last_black_score_str: String = ""
var _last_white_panel_w: float = -1.0
var _last_black_panel_w: float = -1.0

func _ready() -> void:
	self.process_mode = Node.PROCESS_MODE_ALWAYS
	self.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not self.resized.is_connected(_reposition_ui):
		self.resized.connect(_reposition_ui)
	_connect_global_signals()
	
	var legacy_white := find_child("WhitePoints", true, false)
	if is_instance_valid(legacy_white) and legacy_white is CanvasItem:
		(legacy_white as CanvasItem).visible =  false
	var legacy_black := find_child("BlackPoints", true, false)
	if is_instance_valid(legacy_black) and legacy_black is CanvasItem:
		(legacy_black as CanvasItem).visible = false
	
	white_history = find_child("WhiteHistory", true, false)
	black_history = find_child("BlackHistory", true, false)
	if is_instance_valid(white_history):
		white_history.visible = false
	if is_instance_valid(black_history):
		black_history.visible = false
	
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
	
	p1_column_panel = _create_side_column_panel("P1SidePanel", PANEL_BORDER_COLOR)
	p2_column_panel = _create_side_column_panel("P2SidePanel", PANEL_BORDER_COLOR)
	add_child(p1_column_panel)
	add_child(p2_column_panel)
	
	p1_name_label = _create_player_header_label("PLAYER 1")
	p2_name_label = _create_player_header_label("PLAYER 2")
	add_child(white_score_label)
	add_child(black_score_label)
	
	white_hearts_box = _create_ui_hearts()
	black_hearts_box = _create_ui_hearts()
	white_energy_bar = _create_energy_bar(P1_COLOR)
	black_energy_bar = _create_energy_bar(P2_COLOR)
	white_bar_border = _create_bar_outer_frame(P1_COLOR)
	black_bar_border = _create_bar_outer_frame(P2_COLOR)
	white_op_badge = _create_active_op_badge("WhiteOpBadge")
	black_op_badge = _create_active_op_badge("BlackOpBadge")
	white_op_label = white_op_badge.get_node("OpLabel") as Label
	black_op_label = black_op_badge.get_node("OpLabel") as Label
	
	_setup_unified_clock()
	
	add_child(white_mode_label)
	add_child(black_mode_label)
	add_child(white_hearts_box)
	add_child(black_hearts_box)
	add_child(white_energy_bar)
	add_child(black_energy_bar)
	add_child(white_op_badge)
	add_child(black_op_badge)
	
	white_energy_bar.add_child(white_stun_bar_label)
	black_energy_bar.add_child(black_stun_bar_label)
	white_energy_bar.add_child(white_bar_border)
	black_energy_bar.add_child(black_bar_border)
	
	move_child(p1_column_panel, 0)
	move_child(p2_column_panel, 1)
	_apply_player_identity_styles()
	_update_energy_bar_colors()
	
	await get_tree().process_frame
	_reposition_ui()
	update_score_labels(true)
	update_hearts()
	clear_active_operations()
	_setup_dark_mode_badge()
	
	smooth_white_energy = Gamemanager.white_energy
	smooth_black_energy = Gamemanager.black_energy
	prev_w_energy = Gamemanager.white_energy
	prev_b_energy = Gamemanager.black_energy

func _create_clean_score_label(node_name: String) -> Label:
	var lbl := Label.new()
	lbl.name = node_name
	lbl.text = "0 PTS"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.clip_contents = true
	lbl.scale = Vector2.ONE
	
	var settings := LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 24
	settings.font_color = NAME_TEXT_COLOR
	settings.outline_size = 0
	settings.outline_color = Color(0.0, 0.0, 0.0, 0.0)
	lbl.label_settings = settings
	return lbl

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
	_update_unified_clock_process()
	
	smooth_white_energy = lerpf(smooth_white_energy, Gamemanager.white_energy, delta * 8.0)
	smooth_black_energy = lerpf(smooth_black_energy, Gamemanager.black_energy, delta * 8.0)
	
	var w_moving: bool = Gamemanager.is_rider_moving("white") if Gamemanager.has_method("is_rider_moving") else false
	var b_moving: bool = Gamemanager.is_rider_moving("black") if Gamemanager.has_method("is_rider_moving") else false
	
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
	if ResourceLoader.exists("res://PressStart2P.ttf"):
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

func _get_score_font_safe(lbl: Label) -> Font:
	if is_instance_valid(lbl) and lbl.label_settings != null and lbl.label_settings.font != null:
		return lbl.label_settings.font
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		return load("res://PressStart2P.ttf")
	return null

func update_score_labels(force_refresh: bool = false) -> void:
	var diff: String = String(Global.difficulty).to_lower()
	var palette: Dictionary = _get_rider_style_colors()
	
	for side in ["white", "black"]:
		var lbl: Label = white_score_label if side == "white" else black_score_label
		var panel: PanelContainer = p1_column_panel if side == "white" else p2_column_panel
		if not is_instance_valid(lbl):
			continue
		
		if lbl.label_settings == null:
			lbl.label_settings = LabelSettings.new()
		
		var pts: float = Gamemanager.white_points if side == "white" else Gamemanager.black_points
		var is_frenzy: bool = Gamemanager.white_is_frenzy if side == "white" else Gamemanager.black_is_frenzy
		var suffix: String = " [x2]" if (diff == "easy" and is_frenzy) else ""
		var formatted_str: String = Gamemanager.format_points(pts) + " PTS" + suffix
		
		var panel_w: float = panel.size.x if (is_instance_valid(panel) and panel.size.x > 0.0) else P1_PANEL_WIDTH
		var last_str: String = _last_white_score_str if side == "white" else _last_black_score_str
		var last_w: float = _last_white_panel_w if side == "white" else _last_black_panel_w
		
		if not force_refresh and formatted_str == last_str and is_equal_approx(panel_w, last_w):
			continue
		
		if side == "white":
			_last_white_score_str = formatted_str
			_last_white_panel_w = panel_w
		else:
			_last_black_score_str = formatted_str
			_last_black_panel_w = panel_w
		
		var side_col: Color = palette["p1"] if side == "white" else palette["p2"]
		var side_outline: Color = Color(0.0, 0.0, 0.0, 0.85) if side_col.get_luminance() > 0.35 else Color(1.0, 1.0, 1.0, 0.85)
		var fnt: Font = _get_score_font_safe(lbl)
		if fnt != null:
			lbl.label_settings.font = fnt
		
		lbl.text = formatted_str
		lbl.scale = Vector2.ONE
		lbl.modulate = Color.WHITE
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		lbl.clip_contents = false
		lbl.label_settings.font_color = side_col
		lbl.label_settings.outline_size = 2
		lbl.label_settings.outline_color = side_outline
		lbl.add_theme_color_override("font_color", side_col)
		
		var usable_w: float = maxf(100.0, panel_w - 28.0)
		var chosen_size: int = 24
		if fnt != null:
			while chosen_size > 11:
				var measured_w: float = fnt.get_string_size(formatted_str, HORIZONTAL_ALIGNMENT_CENTER, -1, chosen_size).x + 8.0
				if measured_w <= usable_w:
					break
				chosen_size -= 1
		
		lbl.label_settings.font_size = chosen_size
		lbl.custom_minimum_size = Vector2(usable_w, 38.0)
		lbl.size = Vector2(usable_w, 38.0)
		lbl.pivot_offset = Vector2(usable_w * 0.5, 19.0)
		if is_instance_valid(panel):
			var panel_x: float = panel.global_position.x if panel.global_position.x != 0.0 else panel.position.x
			lbl.global_position.x = panel_x + (panel_w - usable_w) * 0.5

func clear_history() -> void:
	if is_instance_valid(white_history):
		for child in white_history.get_children():
			child.queue_free()
		white_history.visible = false
	if is_instance_valid(black_history):
		for child in black_history.get_children():
			child.queue_free()
		black_history.visible = false
	clear_active_operations()

func _create_ui_hearts() -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(3):
		var heart := Label.new()
		heart.text = "♥"
		heart.custom_minimum_size = Vector2(56, 56)
		heart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heart.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var settings := LabelSettings.new()
		if ResourceLoader.exists("res://PressStart2P.ttf"):
			settings.font = load("res://PressStart2P.ttf")
		settings.font_size = 44
		settings.font_color = HEART_FILLED_COLOR
		settings.outline_size = 4
		settings.outline_color = Color.BLACK
		heart.label_settings = settings
		box.add_child(heart)
	return box

func update_hearts():
	var p2_exists := (Global.total_players == 2)
	for p in get_tree().get_nodes_in_group("players"):
		if is_instance_valid(p) and "is_white" in p and not p.is_white:
			p2_exists = true
	
	if is_instance_valid(white_hearts_box):
		white_hearts_box.visible = true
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
		var lbl := box.get_child(i) as Label
		if lbl == null:
			continue
		lbl.custom_minimum_size = Vector2(56, 56)
		lbl.scale = Vector2.ONE
		if i < health:
			lbl.modulate = Color.WHITE
			if lbl.label_settings:
				lbl.label_settings.font_color = HEART_FILLED_COLOR
				lbl.label_settings.outline_size = 4
				lbl.label_settings.outline_color = Color.BLACK
		else:
			lbl.modulate = Color.WHITE
			if lbl.label_settings:
				lbl.label_settings.font_color = HEART_EMPTY_COLOR
				lbl.label_settings.outline_size = 3
				lbl.label_settings.outline_color = Color("#f8fafc", 0.85)

func ensure_hud_visible() -> void:
	if is_instance_valid(white_score_label):
		white_score_label.visible = true
		white_score_label.modulate = Color.WHITE
	if is_instance_valid(black_score_label):
		black_score_label.visible = true
		black_score_label.modulate = Color.WHITE
	if is_instance_valid(unified_clock_panel):
		unified_clock_panel.visible = true
		unified_clock_panel.modulate = Color.WHITE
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

func _create_energy_bar(border_color: Color = Color("#000000")) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(204, 30)
	bar.size = Vector2(204, 30)
	bar.show_percentage = false
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color("#090d16", 0.92)
	bg_style.border_width_left = 6
	bg_style.border_width_top = 6
	bg_style.border_width_right = 6
	bg_style.border_width_bottom = 6
	bg_style.border_color = border_color
	bg_style.set_corner_radius_all(4)
	bg_style.content_margin_left = 3
	bg_style.content_margin_right = 3
	bg_style.content_margin_top = 3
	bg_style.content_margin_bottom = 3
	bar.add_theme_stylebox_override("background", bg_style)
	
	var fg_style := StyleBoxFlat.new()
	fg_style.bg_color = Color("#22c55e")
	fg_style.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fg_style)
	return bar

func _update_energy_bar_colors():
	_apply_player_identity_styles()

func _reposition_ui() -> void:
	_hide_legacy_duplicate_labels()
	
	if is_instance_valid(unified_clock_panel):
		var esc_btn := _find_esc_button()
		var clock_x := P1_PANEL_X
		var clock_w := 156.0
		if esc_btn != null and is_instance_valid(esc_btn):
			clock_x = esc_btn.global_position.x
			if esc_btn.size.x > 40.0:
				clock_w = maxf(156.0, esc_btn.size.x + 24.0)
		unified_clock_panel.custom_minimum_size = Vector2(clock_w, 48)
		unified_clock_panel.size = Vector2(clock_w, 48)
		var clock_y := size.y - unified_clock_panel.size.y - 16.0
		unified_clock_panel.global_position = Vector2(clock_x, clock_y)
		unified_clock_panel.visible = true
		
		var clock_center := unified_clock_panel.get_node_or_null("ClockCenter") as Control
		if is_instance_valid(clock_center):
			clock_center.position = Vector2.ZERO
			clock_center.size = unified_clock_panel.size
		if is_instance_valid(unified_clock_label):
			unified_clock_label.visible = true
			unified_clock_label.modulate = Color.WHITE
	
	var show_p1 := (Global.total_players == 2) or (Global.selected_side == "white")
	var show_p2 := (Global.total_players == 2) or (Global.selected_side == "black")
	var board_left_edge := size.x * 0.28
	var board_right_edge := size.x * 0.72
	var board_center_y := size.y * 0.5
	
	var board_node := get_tree().current_scene.find_child("Board2D_1", true, false) if get_tree().current_scene else null
	if board_node is Node2D and is_instance_valid(board_node):
		var b2d := board_node as Node2D
		var local_rect := Rect2(Vector2(-40.0, -40.0), Vector2(592.0, 592.0))
		var screen_xform := b2d.get_global_transform_with_canvas()
		var screen_rect := screen_xform * local_rect
		board_left_edge = screen_rect.position.x
		board_right_edge = screen_rect.end.x
		board_center_y = screen_rect.get_center().y
	
	var outer_margin := 20.0
	var board_gap := 12.0
	var left_free := maxf(0.0, board_left_edge - outer_margin - board_gap)
	var p1_w := clampf(left_free, 190.0, P1_PANEL_WIDTH) if left_free >= 190.0 else maxf(150.0, left_free)
	var p1_x := outer_margin + maxf(0.0, (left_free - p1_w) * 0.5)
	var right_free := maxf(0.0, (size.x - outer_margin - board_gap) - board_right_edge)
	var p2_w := clampf(right_free, 190.0, P2_PANEL_WIDTH) if right_free >= 190.0 else maxf(150.0, right_free)
	var p2_x := board_right_edge + board_gap + maxf(0.0, (right_free - p2_w) * 0.5)
	
	var panel_h := P1_PANEL_HEIGHT
	var centered_y := clampf(board_center_y - (panel_h * 0.54), 36.0, size.y - panel_h - 24.0)
	
	if is_instance_valid(p1_column_panel):
		p1_column_panel.scale = Vector2.ONE
		p1_column_panel.visible = show_p1
		p1_column_panel.position = Vector2(p1_x, centered_y)
		p1_column_panel.size = Vector2(p1_w, panel_h)
	
	if is_instance_valid(p2_column_panel):
		p2_column_panel.scale = Vector2.ONE
		p2_column_panel.visible = show_p2
		p2_column_panel.position = Vector2(p2_x, centered_y)
		p2_column_panel.size = Vector2(p2_w, panel_h)
	
	_layout_player_column(
		"white",
		show_p1,
		p1_x,
		centered_y,
		p1_w,
		p1_name_label,
		white_hearts_box,
		white_energy_bar,
		white_score_label,
		white_op_badge,
		_white_bar_base_pos
	)
	_layout_player_column(
		"black",
		show_p2,
		p2_x,
		centered_y,
		p2_w,
		p2_name_label,
		black_hearts_box,
		black_energy_bar,
		black_score_label,
		black_op_badge,
		_black_bar_base_pos
	)
	apply_rider_colors_to_ui()
	update_hearts()
	update_score_labels(true)
	_position_dark_mode_badge()
	
	if intro_hud_hidden:
		set_intro_hud_hidden(true)

func _on_check_button_toggled(toggled_on: bool) -> void:
	if Global == null:
		return
	if Global.has_method("set_guide_arrows"):
		Global.set_guide_arrows(toggled_on)
	else:
		Global.show_guide_arrows = toggled_on

func set_pause_hud_state(paused_active: bool) -> void:
	for child in get_children():
		if child is Label and child != white_score_label and child != black_score_label and child != unified_clock_label:
			var lbl := child as Label
			if lbl.top_level:
				lbl.visible = not paused_active
	for lbl in get_tree().get_nodes_in_group("floating_texts"):
		if is_instance_valid(lbl) and lbl is CanvasItem:
			(lbl as CanvasItem).visible = not paused_active

func _create_bar_mode_label() -> Label:
	var lbl := Label.new()
	lbl.text = "BONUS x2"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var settings := LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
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
	if ResourceLoader.exists("res://PressStart2P.ttf"):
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

func _update_single_energy_visual(side: String, bar: ProgressBar, mode_lbl: Node, stun_lbl: Label, smooth_val: float, raw_val: float, is_frenzy: bool, is_stunned: bool, _is_moving: bool, base_pos: Vector2) -> void:
	if not is_instance_valid(bar):
		return
	
	var palette: Dictionary = _get_rider_style_colors()
	var text_col: Color = palette["p1"] if side == "white" else palette["p2"]
	var panel_bg_col: Color = palette["p2"] if side == "white" else palette["p1"]
	var text_outline: Color = Color(0.0, 0.0, 0.0, 0.85) if text_col.get_luminance() > 0.35 else Color(1.0, 1.0, 1.0, 0.85)
	
	var set_name: String = String(Global.current_set_name).strip_edges().to_lower()
	set_name = set_name.replace("btn_set_", "").replace("btn set ", "").replace("set_", "").replace("set ", "").strip_edges()
	
	var bg: StyleBox = bar.get_theme_stylebox("background")
	if not (bg is StyleBoxFlat):
		bg = StyleBoxFlat.new()
		bar.add_theme_stylebox_override("background", bg)
	var bg_flat := bg as StyleBoxFlat
	bg_flat.bg_color = _get_energy_track_color(set_name, side, panel_bg_col)
	
	var fg: StyleBox = bar.get_theme_stylebox("fill")
	if not (fg is StyleBoxFlat):
		fg = StyleBoxFlat.new()
		bar.add_theme_stylebox_override("fill", fg)
	var fg_flat := fg as StyleBoxFlat
	
	var diff: String = String(Global.difficulty).to_lower()
	var header_text: String = "STAMINA"
	var show_stun: bool = false
	
	if diff in ["medium", "hard"] and (is_stunned or raw_val <= 0.0):
		show_stun = true
		bar.value = clampf(raw_val, 0.0, 100.0)
	else:
		bar.value = smooth_val
		if diff == "easy" and is_frenzy:
			header_text = "STAMINA x2"
	
	fg_flat.bg_color = text_col
	
	if is_instance_valid(mode_lbl) and mode_lbl is Label:
		var lbl := mode_lbl as Label
		lbl.text = header_text
		if lbl.label_settings != null:
			lbl.label_settings.font_color = text_col
			lbl.label_settings.outline_size = 2
			lbl.label_settings.outline_color = text_outline
		lbl.add_theme_color_override("font_color", text_col)
		var bar_width: float = bar.custom_minimum_size.x if bar.custom_minimum_size.x > 0.0 else bar.size.x
		var bar_center_x: float = bar.global_position.x + (bar_width * 0.5)
		lbl.reset_size()
		var mode_w: float = lbl.get_combined_minimum_size().x
		lbl.global_position = Vector2(bar_center_x - (mode_w * 0.5), bar.global_position.y - 26.0)
	
	if is_instance_valid(stun_lbl):
		stun_lbl.visible = show_stun
		if show_stun:
			var stun_blink: float = 0.3 + (0.7 * absf(sin(_shake_clock * 14.0)))
			stun_lbl.modulate = Color(1.0, 1.0, 1.0, stun_blink)
	
	if base_pos != Vector2.ZERO:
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
	sb.border_width_left = 6
	sb.border_width_top = 6
	sb.border_width_right = 6
	sb.border_width_bottom = 6
	sb.border_color = frame_color
	sb.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", sb)

func _get_rider_style_colors() -> Dictionary:
	var set_name := String(Global.current_set_name).strip_edges().to_lower()
	set_name = set_name.replace("btn_set_", "").replace("btn set ", "").replace("set_", "").replace("set ", "").strip_edges()
	
	match set_name:
		"warhol":
			return {
				"p1": Color("#C84B8A"),
				"p2": Color("#1646B5")
			}
		"beige":
			return {
				"p1": Color("#EDE39A"),
				"p2": Color("#242220")
			}
		"retro":
			return {
				"p1": Color("#B7D5E5"),
				"p2": Color("#242945")
			}
		_:
			return {
				"p1": Color("#EFECE4"),
				"p2": Color("#242322")
			}

func _set_label_text_color(lbl: Label, col: Color) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.add_theme_color_override("font_color", col)
	if lbl.label_settings != null:
		lbl.label_settings.font_color = col

func apply_rider_colors_to_ui() -> void:
	var palette := _get_rider_style_colors()
	var set_val: Variant = Global.get("selected_piece_set") if ("selected_piece_set" in Global) else ""
	var is_warhol := String(set_val).to_lower() == "warhol"
	var p1_text_col: Color = palette["p1"]
	var p2_text_col: Color = palette["p2"]
	
	var p1_bg_raw: Color = p2_text_col.lerp(Color("#1A2438"), 0.22) if is_warhol else p2_text_col
	var p2_bg_raw: Color = p1_text_col.lerp(Color("#2A1B24"), 0.28) if is_warhol else p1_text_col
	
	var p1_bg_col := Color(p1_bg_raw.r, p1_bg_raw.g, p1_bg_raw.b, 0.88)
	var p2_bg_col := Color(p2_bg_raw.r, p2_bg_raw.g, p2_bg_raw.b, 0.88)
	
	var p1_outline := Color(0.0, 0.0, 0.0, 0.85) if p1_text_col.get_luminance() > 0.35 else Color(1.0, 1.0, 1.0, 0.85)
	var p2_outline := Color(0.0, 0.0, 0.0, 0.85) if p2_text_col.get_luminance() > 0.35 else Color(1.0, 1.0, 1.0, 0.85)
	
	if is_instance_valid(p1_column_panel):
		var sb1 := p1_column_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb1 != null:
			sb1.bg_color = p1_bg_col
			sb1.border_color = PANEL_BORDER_COLOR
	
	if is_instance_valid(p2_column_panel):
		var sb2 := p2_column_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb2 != null:
			sb2.bg_color = p2_bg_col
			sb2.border_color = PANEL_BORDER_COLOR
	
	if is_instance_valid(p1_name_label):
		if p1_name_label.label_settings != null:
			p1_name_label.label_settings = p1_name_label.label_settings.duplicate()
			p1_name_label.label_settings.font_color = p1_text_col
			p1_name_label.label_settings.outline_size = 3
			p1_name_label.label_settings.outline_color = p1_outline
		p1_name_label.add_theme_color_override("font_color", p1_text_col)
	
	if is_instance_valid(p2_name_label):
		if p2_name_label.label_settings != null:
			p2_name_label.label_settings = p2_name_label.label_settings.duplicate()
			p2_name_label.label_settings.font_color = p2_text_col
			p2_name_label.label_settings.outline_size = 3
			p2_name_label.label_settings.outline_color = p2_outline
		p2_name_label.add_theme_color_override("font_color", p2_text_col)
	
	if is_instance_valid(white_mode_label) and white_mode_label.label_settings != null:
		white_mode_label.label_settings = white_mode_label.label_settings.duplicate()
		white_mode_label.label_settings.font_color = p1_text_col
		white_mode_label.label_settings.outline_size = 2
		white_mode_label.label_settings.outline_color = p1_outline
		white_mode_label.add_theme_color_override("font_color", p1_text_col)
	
	if is_instance_valid(black_mode_label) and black_mode_label.label_settings != null:
		black_mode_label.label_settings = black_mode_label.label_settings.duplicate()
		black_mode_label.label_settings.font_color = p2_text_col
		black_mode_label.label_settings.outline_size = 2
		black_mode_label.label_settings.outline_color = p2_outline
		black_mode_label.add_theme_color_override("font_color", p2_text_col)
	
	if is_instance_valid(white_op_label):
		if white_op_label.label_settings != null:
			white_op_label.label_settings = white_op_label.label_settings.duplicate()
			white_op_label.label_settings.font_color = p1_text_col
			white_op_label.label_settings.outline_size = 2
			white_op_label.label_settings.outline_color = p1_outline
		white_op_label.add_theme_color_override("font_color", p1_text_col)
	
	if is_instance_valid(black_op_label):
		if black_op_label.label_settings != null:
			black_op_label.label_settings = black_op_label.label_settings.duplicate()
			black_op_label.label_settings.font_color = p2_text_col
			black_op_label.label_settings.outline_size = 2
			black_op_label.label_settings.outline_color = p2_outline
		black_op_label.add_theme_color_override("font_color", p2_text_col)
	
	_apply_outer_frame_style(white_bar_border, p1_text_col)
	_apply_outer_frame_style(black_bar_border, p2_text_col)
	update_score_labels(true)

func _is_heart_label(lbl: Label) -> bool:
	if not is_instance_valid(lbl):
		return false
	if is_instance_valid(white_hearts_box) and white_hearts_box.is_ancestor_of(lbl):
		return true
	if is_instance_valid(black_hearts_box) and black_hearts_box.is_ancestor_of(lbl):
		return true
	return false

func _position_dark_mode_badge() -> void:
	if not is_instance_valid(dark_mode_badge):
		return
	
	var board_center_x: float = size.x * 0.5
	var board_top_y: float = 14.0
	
	var board_node := get_tree().current_scene.find_child("Board2D_1", true, false) if get_tree().current_scene else null
	if board_node is Node2D and is_instance_valid(board_node):
		var b2d := board_node as Node2D
		var local_rect := Rect2(Vector2(-40.0, -40.0), Vector2(592.0, 592.0))
		var screen_rect := b2d.get_global_transform_with_canvas() * local_rect
		board_center_x = screen_rect.get_center().x
		board_top_y = maxf(6.0, screen_rect.position.y - 24.0)
	
	var measured_w: float = 0.0
	var settings := dark_mode_badge.label_settings
	if settings != null and settings.font != null:
		measured_w = settings.font.get_string_size(
			dark_mode_badge.text,
			HORIZONTAL_ALIGNMENT_CENTER,
			-1,
			settings.font_size
		).x
	
	dark_mode_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dark_mode_badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	dark_mode_badge.reset_size()
	var min_size := dark_mode_badge.get_combined_minimum_size()
	var badge_w: float = maxf(measured_w + 8.0, min_size.x)
	var badge_h: float = maxf(18.0, min_size.y)
	
	dark_mode_badge.custom_minimum_size = Vector2(badge_w, badge_h)
	dark_mode_badge.size = Vector2(badge_w, badge_h)
	dark_mode_badge.global_position = Vector2(board_center_x - (badge_w * 0.5), board_top_y)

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
	dark_mode_badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	var settings := LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 12
	settings.font_color = Color("#ffd700")
	settings.outline_size = 3
	settings.outline_color = Color.BLACK
	dark_mode_badge.label_settings = settings
	add_child(dark_mode_badge)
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
		if is_dark:
			dark_mode_badge.text = "DARKNESS"
			_set_label_text_color(dark_mode_badge, Color("#ffaa22"))
		else:
			dark_mode_badge.text = "LIGHTS ON"
			_set_label_text_color(dark_mode_badge, Color("#ffd700"))
		_position_dark_mode_badge()
		call_deferred("_position_dark_mode_badge")

func _create_side_column_panel(panel_name: String, border_col: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG_COLOR
	sb.border_color = border_col
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	return panel

func _create_player_header_label(text_val: String) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var settings := LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 20
	settings.font_color = NAME_TEXT_COLOR
	settings.outline_size = 4
	settings.outline_color = Color.BLACK
	lbl.label_settings = settings
	return lbl

func _create_active_op_badge(badge_name: String) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = badge_name
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(148, 42)
	
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0f172a", 0.90)
	sb.border_color = Color("#94a3b8")
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", sb)
	
	var lbl := Label.new()
	lbl.name = "OpLabel"
	lbl.text = "[ -- ]"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var settings := LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 15
	settings.font_color = Color("#e2e8f0")
	settings.outline_size = 3
	settings.outline_color = Color.BLACK
	lbl.label_settings = settings
	box.add_child(lbl)
	return box

func show_active_operation(rider_color: String, operation_text: String, op_color: Color) -> void:
	var badge := white_op_badge if rider_color == "white" else black_op_badge
	var lbl: Label = white_op_label if rider_color == "white" else black_op_label
	var panel := p1_column_panel if rider_color == "white" else p2_column_panel
	if not is_instance_valid(badge) or not is_instance_valid(lbl):
		return
	
	var palette := _get_rider_style_colors()
	var p1_col: Color = palette["p1"]
	var p2_col: Color = palette["p2"]
	var player_text_col: Color = p1_col if rider_color == "white" else p2_col
	var player_bg_col: Color = p2_col if rider_color == "white" else p1_col
	var outline_col := Color(0.0, 0.0, 0.0, 0.85) if player_text_col.get_luminance() > 0.35 else Color(1.0, 1.0, 1.0, 0.85)
	
	var clean_op := operation_text.strip_edges()
	if not clean_op.begins_with("["):
		clean_op = "[ " + clean_op + " ]"
	
	lbl.text = clean_op
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if lbl.label_settings != null:
		lbl.label_settings = lbl.label_settings.duplicate()
		lbl.label_settings.font_color = player_text_col
		lbl.label_settings.outline_size = 2
		lbl.label_settings.outline_color = outline_col
		lbl.label_settings.font_size = 13 if clean_op.length() >= 11 else 15
	lbl.add_theme_color_override("font_color", player_text_col)
	
	var sb := badge.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		sb = StyleBoxFlat.new()
		badge.add_theme_stylebox_override("panel", sb)
	sb.bg_color = Color(player_bg_col.r, player_bg_col.g, player_bg_col.b, 0.92).darkened(0.18)
	sb.border_color = player_text_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	
	var col_w := panel.size.x if (is_instance_valid(panel) and panel.size.x > 0.0) else 216.0
	var badge_w := maxf(120.0, col_w - 40.0)
	badge.visible = true
	badge.scale = Vector2.ONE
	badge.custom_minimum_size = Vector2(badge_w, 42.0)
	badge.reset_size()
	var badge_size := Vector2(badge_w, maxf(42.0, badge.get_combined_minimum_size().y))
	badge.size = badge_size
	if is_instance_valid(panel) and panel.visible:
		var col_center_x := panel.global_position.x + (col_w * 0.5)
		badge.global_position.x = col_center_x - (badge_size.x * 0.5)
	badge.pivot_offset = badge_size * 0.5

func clear_active_operations() -> void:
	var palette := _get_rider_style_colors()
	var p1_col: Color = palette["p1"]
	var p2_col: Color = palette["p2"]
	
	var p1_bg := Color(p2_col.r, p2_col.g, p2_col.b, 0.92).darkened(0.18)
	var p2_bg := Color(p1_col.r, p1_col.g, p1_col.b, 0.92).darkened(0.18)
	
	var p1_outline := Color(0.0, 0.0, 0.0, 0.85) if p1_col.get_luminance() > 0.35 else Color(1.0, 1.0, 1.0, 0.85)
	var p2_outline := Color(0.0, 0.0, 0.0, 0.85) if p2_col.get_luminance() > 0.35 else Color(1.0, 1.0, 1.0, 0.85)
	
	if is_instance_valid(white_op_badge) and is_instance_valid(white_op_label):
		white_op_label.text = "[ -- ]"
		if white_op_label.label_settings != null:
			white_op_label.label_settings = white_op_label.label_settings.duplicate()
			white_op_label.label_settings.font_color = p1_col
			white_op_label.label_settings.outline_size = 2
			white_op_label.label_settings.outline_color = p1_outline
		white_op_label.add_theme_color_override("font_color", p1_col)
		var sb_w := white_op_badge.get_theme_stylebox("panel") as StyleBoxFlat
		if sb_w == null:
			sb_w = StyleBoxFlat.new()
			white_op_badge.add_theme_stylebox_override("panel", sb_w)
		sb_w.bg_color = p1_bg
		sb_w.border_color = p1_col
		sb_w.set_border_width_all(3)
		sb_w.set_corner_radius_all(6)
		white_op_badge.visible = true
	
	if is_instance_valid(black_op_badge) and is_instance_valid(black_op_label):
		black_op_label.text = "[ -- ]"
		if black_op_label.label_settings != null:
			black_op_label.label_settings = black_op_label.label_settings.duplicate()
			black_op_label.label_settings.font_color = p2_col
			black_op_label.label_settings.outline_size = 2
			black_op_label.label_settings.outline_color = p2_outline
		black_op_label.add_theme_color_override("font_color", p2_col)
		var sb_b := black_op_badge.get_theme_stylebox("panel") as StyleBoxFlat
		if sb_b == null:
			sb_b = StyleBoxFlat.new()
			black_op_badge.add_theme_stylebox_override("panel", sb_b)
		sb_b.bg_color = p2_bg
		sb_b.border_color = p2_col
		sb_b.set_border_width_all(3)
		sb_b.set_corner_radius_all(6)
		black_op_badge.visible = true

func _find_esc_button() -> Control:
	var root := get_tree().current_scene
	if root == null:
		return null
	for candidate_name in ["PauseMenu2", "PauseButton", "BtnPause", "EscButton", "BtnEsc"]:
		var node := root.find_child(candidate_name, true, false)
		if node is Control:
			return node as Control
	return null

func _setup_unified_clock() -> void:
	if is_instance_valid(unified_clock_panel):
		unified_clock_panel.queue_free()
	
	unified_clock_panel = PanelContainer.new()
	unified_clock_panel.name = "UnifiedClockPanel"
	unified_clock_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	unified_clock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#262b3d", 0.92)
	sb.border_color = PANEL_BORDER_COLOR
	sb.set_border_width_all(2)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(4)
	sb.shadow_color = Color(0.02, 0.02, 0.05, 0.65)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	unified_clock_panel.add_theme_stylebox_override("panel", sb)
	
	var center_box := CenterContainer.new()
	center_box.name = "ClockCenter"
	center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var initial_text := "--:--"
	if "tiempo_inicial_seleccionado" in Gamemanager and float(Gamemanager.tiempo_inicial_seleccionado) > 0.0:
		var init_sec := int(maxf(0.0, float(Gamemanager.tiempo_inicial_seleccionado)))
		initial_text = "%02d:%02d" % [init_sec / 60, init_sec % 60]
	
	unified_clock_label = Label.new()
	unified_clock_label.name = "UnifiedClockLabel"
	unified_clock_label.text = initial_text
	unified_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unified_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var settings := LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 22
	settings.font_color = NAME_TEXT_COLOR
	settings.outline_size = 3
	settings.outline_color = Color.BLACK
	unified_clock_label.label_settings = settings
	center_box.add_child(unified_clock_label)
	unified_clock_panel.add_child(center_box)
	add_child(unified_clock_panel)
	white_clock_label = unified_clock_label
	black_clock_label = unified_clock_label

func _update_unified_clock_process() -> void:
	if not is_instance_valid(unified_clock_label):
		return
	
	if is_instance_valid(unified_clock_panel):
		unified_clock_panel.visible = true
		unified_clock_panel.modulate = Color.WHITE
		unified_clock_panel.z_index = 50
	unified_clock_label.visible = true
	unified_clock_label.modulate = Color.WHITE
	unified_clock_label.z_index = 51
	
	var active_seconds: float = float(Gamemanager.white_time_left)
	if Global.total_players == 1 and Global.selected_side == "black":
		active_seconds = float(Gamemanager.black_time_left)
	elif Global.total_players == 2:
		active_seconds = minf(float(Gamemanager.white_time_left), float(Gamemanager.black_time_left))
	
	active_seconds = maxf(0.0, active_seconds)
	var mins := int(active_seconds) / 60
	var secs := int(active_seconds) % 60
	unified_clock_label.text = "%02d:%02d" % [mins, secs]
	
	var col := Color("#fff7ed")
	if active_seconds <= 0.0:
		col = CLOCK_ZERO_TIME_COLOR
	elif active_seconds < 30.0:
		col = CLOCK_LOW_TIME_COLOR
	
	if unified_clock_label.label_settings != null:
		unified_clock_label.label_settings.font_color = col
		unified_clock_label.label_settings.outline_size = 3
		unified_clock_label.label_settings.outline_color = Color.BLACK
	unified_clock_label.add_theme_color_override("font_color", col)

func _layout_player_column(
	side: String,
	visible_col: bool,
	col_x: float,
	top_y: float,
	col_w: float,
	name_lbl: Label,
	hearts_box: HBoxContainer,
	bar: ProgressBar,
	score_lbl: Label,
	op_badge: PanelContainer,
	_base_pos_unused: Vector2
) -> void:
	for ctrl in [name_lbl, hearts_box, bar, score_lbl, op_badge]:
		if is_instance_valid(ctrl):
			ctrl.visible = visible_col
			ctrl.scale = Vector2.ONE
	
	if is_instance_valid(score_lbl):
		score_lbl.modulate = Color.WHITE
		score_lbl.z_index = 30
	if is_instance_valid(op_badge):
		op_badge.z_index = 30
	
	if not visible_col:
		return
	
	var panel := p1_column_panel if side == "white" else p2_column_panel
	var panel_h := panel.size.y if (is_instance_valid(panel) and panel.size.y > 0.0) else P1_PANEL_HEIGHT
	var center_x := col_x + (col_w * 0.5)
	
	if is_instance_valid(name_lbl):
		name_lbl.reset_size()
		var n_size := name_lbl.get_combined_minimum_size()
		name_lbl.size = n_size
		name_lbl.global_position = Vector2(center_x - n_size.x * 0.5, top_y + 22.0)
	
	if is_instance_valid(hearts_box):
		hearts_box.reset_size()
		var h_size := hearts_box.get_combined_minimum_size()
		hearts_box.size = h_size
		hearts_box.global_position = Vector2(center_x - h_size.x * 0.5, top_y + 74.0)
	
	if is_instance_valid(bar):
		var bw := minf(196.0, maxf(120.0, col_w - 24.0))
		bar.custom_minimum_size.x = bw
		bar.size.x = bw
		var bar_pos := Vector2(center_x - bw * 0.5, top_y + 196.0)
		bar.global_position = bar_pos
		if side == "white":
			_white_bar_base_pos = bar_pos
		else:
			_black_bar_base_pos = bar_pos
		_position_bar_labels(bar, null, white_mode_label if side == "white" else black_mode_label)
	
	if is_instance_valid(score_lbl):
		var score_w := maxf(100.0, col_w - 20.0)
		score_lbl.custom_minimum_size = Vector2(score_w, 38.0)
		score_lbl.size = Vector2(score_w, 38.0)
		score_lbl.global_position = Vector2(center_x - (score_w * 0.5), top_y + 266.0)
	
	if is_instance_valid(op_badge):
		var badge_w := maxf(120.0, col_w - 36.0)
		op_badge.scale = Vector2.ONE
		op_badge.custom_minimum_size = Vector2(badge_w, 42.0)
		op_badge.reset_size()
		var o_size := Vector2(badge_w, maxf(42.0, op_badge.get_combined_minimum_size().y))
		op_badge.size = o_size
		op_badge.global_position = Vector2(center_x - (o_size.x * 0.5), top_y + maxf(334.0, panel_h - o_size.y - 28.0))
		op_badge.pivot_offset = o_size * 0.5

func _hide_legacy_duplicate_labels() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	for lbl_node in root.find_children("*", "Label", true, false):
		var lbl := lbl_node as Label
		if lbl == null or not is_instance_valid(lbl):
			continue
		if lbl == p1_name_label or lbl == p2_name_label:
			continue
		if lbl == white_score_label or lbl == black_score_label:
			continue
		if lbl == white_op_label or lbl == black_op_label:
			continue
		if lbl == white_mode_label or lbl == black_mode_label:
			continue
		if lbl == unified_clock_label or lbl == dark_mode_badge:
			continue
		if _is_heart_label(lbl):
			continue
		var txt := lbl.text.strip_edges().to_upper()
		if txt.begins_with("PLAYER 1") or txt.begins_with("PLAYER 2") or txt.ends_with("PTS") or txt.begins_with("TIME:"):
			lbl.visible = false

func _get_readable_accent_color(col: Color) -> Color:
	if col.get_luminance() < 0.14:
		return col.lightened(0.55)
	return col

func set_intro_hud_hidden(hidden: bool) -> void:
	intro_hud_hidden = hidden
	var show_hud := not intro_hud_hidden
	var show_p1 := show_hud and ((Global.total_players == 2) or (Global.selected_side == "white"))
	var show_p2 := show_hud and ((Global.total_players == 2) or (Global.selected_side == "black"))
	
	for ctrl in [p1_column_panel, p1_name_label, white_hearts_box, white_energy_bar, white_score_label, white_op_badge]:
		if is_instance_valid(ctrl):
			ctrl.visible = show_p1
	
	for ctrl in [p2_column_panel, p2_name_label, black_hearts_box, black_energy_bar, black_score_label, black_op_badge]:
		if is_instance_valid(ctrl):
			ctrl.visible = show_p2
	
	if is_instance_valid(white_mode_label):
		white_mode_label.visible = show_p1
		white_mode_label.modulate.a = 1.0 if show_p1 else 0.0
	if is_instance_valid(black_mode_label):
		black_mode_label.visible = show_p2
		black_mode_label.modulate.a = 1.0 if show_p2 else 0.0
	
	if is_instance_valid(unified_clock_panel):
		unified_clock_panel.visible = show_hud
	if is_instance_valid(unified_clock_label):
		unified_clock_label.visible = show_hud

func pulse_score_label(lbl: Label) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.pivot_offset = lbl.size * 0.5
	lbl.scale = Vector2(1.08, 1.08)
	var t := create_tween()
	t.tween_property(lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func style_score_panel_border(panel: PanelContainer, border_col: Color) -> void:
	if not is_instance_valid(panel):
		return
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		sb = StyleBoxFlat.new()
		panel.add_theme_stylebox_override("panel", sb)
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)

func _apply_panel_style_and_tween(panel: PanelContainer, bg_col: Color, border_col: Color) -> void:
	if not is_instance_valid(panel):
		return
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		sb = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.97, 0.97)
	var t := create_tween()
	t.tween_property(panel, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

const PIXEL_FONT_PATH: String = "res://PressStart2P.ttf"
var _pixel_font_cache: Font = null

func _get_pixel_font_cached() -> Font:
	if _pixel_font_cache == null and ResourceLoader.exists(PIXEL_FONT_PATH):
		var res: Resource = load(PIXEL_FONT_PATH)
		if res is Font:
			_pixel_font_cache = res as Font
	return _pixel_font_cache

func _connect_global_signals() -> void:
	if Global == null:
		return
	if Global.has_signal("theme_changed") and not Global.theme_changed.is_connected(_on_global_theme_changed):
		Global.theme_changed.connect(_on_global_theme_changed)
	if Global.has_signal("dark_mode_changed") and not Global.dark_mode_changed.is_connected(_on_global_dark_mode_changed):
		Global.dark_mode_changed.connect(_on_global_dark_mode_changed)
	if Global.has_signal("guide_arrows_changed") and not Global.guide_arrows_changed.is_connected(_on_global_guide_arrows_changed):
		Global.guide_arrows_changed.connect(_on_global_guide_arrows_changed)

func _on_global_theme_changed(_set_name: String) -> void:
	apply_rider_colors_to_ui()
	_position_dark_mode_badge()

func _on_global_dark_mode_changed(enabled: bool) -> void:
	if not enabled:
		if is_instance_valid(dark_mode_badge):
			dark_mode_badge.visible = false
		return
	_setup_dark_mode_badge()
	_position_dark_mode_badge()

func _on_global_guide_arrows_changed(_enabled: bool) -> void:
	_reposition_ui()

func _get_energy_track_color(set_name: String, side: String, panel_bg_col: Color) -> Color:
	var normalized: String = set_name.strip_edges().to_lower()
	var base: Color = Color(panel_bg_col.r, panel_bg_col.g, panel_bg_col.b, 1.0)
	
	match normalized:
		"warhol":
			base = base.darkened(0.42) if side == "white" else base.lightened(0.18)
		"beige":
			base = base.darkened(0.35) if side == "white" else base.lightened(0.28)
		"retro":
			base = base.darkened(0.40) if side == "white" else base.lightened(0.22)
		_:
			base = base.darkened(0.45) if side == "white" else base.lightened(0.22)
	
	if base.get_luminance() < 0.12:
		base = base.lightened(0.14)
	base.a = 0.92
	return base
