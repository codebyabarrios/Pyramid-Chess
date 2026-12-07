extends Camera2D

@export var mask_container: ColorRect
@export var board_focus_pos: Vector2 = Vector2(252.0, 310.0)
@export var board_zoom: Vector2 = Vector2(1.48, 1.48)

const BANNER_FONT: FontFile = preload("res://PressStart2P.ttf")

func _ready() -> void:
	limit_left = -1000000
	limit_top = -1000000
	limit_right = 1000000
	limit_bottom = 1000000
	
	make_current()
	enabled = true
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	
	global_position = board_focus_pos
	zoom = board_zoom
	
	var score_interface = get_tree().current_scene.find_child("ScoreInterface", true, false)
	if score_interface:
		score_interface.visible = false
		score_interface.modulate.a = 0.0
		
		var points_panel = score_interface.find_child("ControlDerecha", true, false)
		if points_panel == null:
			points_panel = score_interface.find_child("RightControl", true, false)
		if points_panel:
			points_panel.visible = false
			points_panel.modulate.a = 0.0
	
	if mask_container:
		mask_container.modulate.a = 1.0
	
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	if mask_container:
		tween.tween_property(mask_container, "modulate:a", 0.0, 0.5)
	else:
		tween.tween_interval(0.5)
	
	if score_interface:
		var points_panel = score_interface.find_child("ControlDerecha", true, false)
		if points_panel == null:
			points_panel = score_interface.find_child("RightControl", true, false)
		
		tween.tween_callback(func():
			score_interface.visible = true
			score_interface.modulate.a = 1.0
			
			if "white_clock_label" in score_interface and is_instance_valid(score_interface.white_clock_label): score_interface.white_clock_label.visible = false
			if "black_clock_label" in score_interface and is_instance_valid(score_interface.black_clock_label): score_interface.black_clock_label.visible = false
			if "white_hearts_box" in score_interface and is_instance_valid(score_interface.white_hearts_box): score_interface.white_hearts_box.visible = false
			if "black_hearts_box" in score_interface and is_instance_valid(score_interface.black_hearts_box): score_interface.black_hearts_box.visible = false
			if "white_energy_bar" in score_interface and is_instance_valid(score_interface.white_energy_bar): score_interface.white_energy_bar.visible = false
			if "black_energy_bar" in score_interface and is_instance_valid(score_interface.black_energy_bar): score_interface.black_energy_bar.visible = false
			if "white_id_label" in score_interface and is_instance_valid(score_interface.white_id_label): score_interface.white_id_label.visible = false
			if "black_id_label" in score_interface and is_instance_valid(score_interface.black_id_label): score_interface.black_id_label.visible = false
			if "white_mode_label" in score_interface and is_instance_valid(score_interface.white_mode_label):
				score_interface.white_mode_label.visible = false
				score_interface.white_mode_label.modulate.a = 0.0
			if "black_mode_label" in score_interface and is_instance_valid(score_interface.black_mode_label):
				score_interface.black_mode_label.visible = false
				score_interface.black_mode_label.modulate.a = 0.0
			
			if points_panel:
				points_panel.visible = false
		)
		
		var round_label = score_interface.find_child("RoundLabel", true, false)
		if round_label:
			tween.tween_callback(func():
				_show_banner(round_label, "3 ROUNDS\nBoard resets each round", true, false)
			)
			tween.tween_interval(2.0)
			tween.tween_property(round_label, "modulate:a", 0.0, 0.25)
			
			_append_round_and_countdown(tween, round_label, 1)
		
		tween.tween_callback(func():
			if score_interface.has_method("_reposition_ui"):
				score_interface._reposition_ui()
		)
		
		if points_panel:
			tween.tween_callback(func():
				points_panel.visible = true
				points_panel.modulate.a = 0.0
				if "white_mode_label" in score_interface and is_instance_valid(score_interface.white_mode_label):
					score_interface.white_mode_label.visible = true
					score_interface.white_mode_label.modulate.a = 0.0
				if "black_mode_label" in score_interface and is_instance_valid(score_interface.black_mode_label):
					score_interface.black_mode_label.visible = true
					score_interface.black_mode_label.modulate.a = 0.0
			)
			tween.set_parallel(true)
			tween.tween_property(points_panel, "modulate:a", 1.0, 0.5)
			if "white_mode_label" in score_interface and is_instance_valid(score_interface.white_mode_label):
				tween.tween_property(score_interface.white_mode_label, "modulate:a", 1.0, 0.5)
			if "black_mode_label" in score_interface and is_instance_valid(score_interface.black_mode_label):
				tween.tween_property(score_interface.black_mode_label, "modulate:a", 1.0, 0.5)
			tween.set_parallel(false)
		
		tween.tween_callback(func():
			_activate_round_gameplay(score_interface, points_panel, 1)
		)

func _append_round_and_countdown(tween: Tween, round_label: Control, board_index: int) -> void:
	tween.tween_callback(func():
		_show_banner(round_label, "ROUND %d" % board_index, false, false)
	)
	tween.tween_interval(1.1)
	tween.tween_property(round_label, "modulate:a", 0.0, 0.2)
	
	tween.tween_callback(func():
		_show_banner(round_label, "3", false, true)
	)
	tween.tween_interval(0.9)
	tween.tween_property(round_label, "modulate:a", 0.0, 0.1)
	
	tween.tween_callback(func():
		_show_banner(round_label, "2", false, false)
	)
	tween.tween_interval(0.9)
	tween.tween_property(round_label, "modulate:a", 0.0, 0.1)
	
	tween.tween_callback(func():
		_show_banner(round_label, "1", false, false)
	)
	tween.tween_interval(0.9)
	tween.tween_property(round_label, "modulate:a", 0.0, 0.1)
	
	tween.tween_callback(func():
		_show_banner(round_label, "PLAY!", false, false)
	)
	tween.tween_interval(0.75)
	tween.tween_property(round_label, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func():
		if is_instance_valid(round_label):
			round_label.visible = false
	)

func _activate_round_gameplay(score_interface: Node, points_panel: Node, board_index: int) -> void:
	get_tree().paused = false
	Gamemanager.is_game_over_triggered = false
	Gamemanager.is_changing_board = false
	Gamemanager.active_game = true
	
	if points_panel:
		points_panel.visible = true
		points_panel.modulate.a = 1.0
	
	Gamemanager.active_game = true
	
	if Global.total_players == 1:
		AudioManager.play_training()
	else:
		if Global.difficulty == "easy": AudioManager.play_easy()
		elif Global.difficulty == "medium": AudioManager.play_medium()
		elif Global.difficulty == "hard": AudioManager.play_hard()
	
	if "white_clock_label" in score_interface and is_instance_valid(score_interface.white_clock_label): score_interface.white_clock_label.visible = true
	if "black_clock_label" in score_interface and is_instance_valid(score_interface.black_clock_label): score_interface.black_clock_label.visible = true
	if "white_hearts_box" in score_interface and is_instance_valid(score_interface.white_hearts_box): score_interface.white_hearts_box.visible = true
	if "black_hearts_box" in score_interface and is_instance_valid(score_interface.black_hearts_box): score_interface.black_hearts_box.visible = true
	if "white_energy_bar" in score_interface and is_instance_valid(score_interface.white_energy_bar): score_interface.white_energy_bar.visible = true
	if "black_energy_bar" in score_interface and is_instance_valid(score_interface.black_energy_bar): score_interface.black_energy_bar.visible = true
	if "white_id_label" in score_interface and is_instance_valid(score_interface.white_id_label): score_interface.white_id_label.visible = true
	if "black_id_label" in score_interface and is_instance_valid(score_interface.black_id_label): score_interface.black_id_label.visible = true
	if "white_mode_label" in score_interface and is_instance_valid(score_interface.white_mode_label):
		score_interface.white_mode_label.visible = true
		score_interface.white_mode_label.modulate.a = 1.0
	if "black_mode_label" in score_interface and is_instance_valid(score_interface.black_mode_label):
		score_interface.black_mode_label.visible = true
		score_interface.black_mode_label.modulate.a = 1.0
	
	var board_node = _get_active_board(board_index)
	if board_node:
		board_node.process_mode = Node.PROCESS_MODE_INHERIT
		if "is_movement_active" in board_node:
			board_node.is_movement_active = true
		if board_node.has_method("activate_piece_movement"):
			board_node.activate_piece_movement()
		board_node.set_process(true)
	
	score_interface.set_process(true)

func _get_active_board(board_index: int) -> Node:
	var main_scene = get_tree().current_scene
	if not main_scene:
		return null
	var target = main_scene.get_node_or_null("Board2D_" + str(board_index))
	if target:
		return target
	return main_scene.get_node_or_null("Board2D_1")

func play_round_countdown(board_index: int) -> void:
	var score_interface = get_tree().current_scene.find_child("ScoreInterface", true, false)
	if not score_interface:
		return
	
	score_interface.visible = true
	score_interface.modulate.a = 1.0
	
	var round_label = score_interface.find_child("RoundLabel", true, false)
	var points_panel = score_interface.find_child("ControlDerecha", true, false)
	if points_panel == null:
		points_panel = score_interface.find_child("RightControl", true, false)
	
	if points_panel:
		points_panel.visible = false
		points_panel.modulate.a = 0.0
	
	if "white_clock_label" in score_interface and is_instance_valid(score_interface.white_clock_label): score_interface.white_clock_label.visible = false
	if "black_clock_label" in score_interface and is_instance_valid(score_interface.black_clock_label): score_interface.black_clock_label.visible = false
	if "white_hearts_box" in score_interface and is_instance_valid(score_interface.white_hearts_box): score_interface.white_hearts_box.visible = false
	if "black_hearts_box" in score_interface and is_instance_valid(score_interface.black_hearts_box): score_interface.black_hearts_box.visible = false
	if "white_energy_bar" in score_interface and is_instance_valid(score_interface.white_energy_bar): score_interface.white_energy_bar.visible = false
	if "black_energy_bar" in score_interface and is_instance_valid(score_interface.black_energy_bar): score_interface.black_energy_bar.visible = false
	if "white_id_label" in score_interface and is_instance_valid(score_interface.white_id_label): score_interface.white_id_label.visible = false
	if "black_id_label" in score_interface and is_instance_valid(score_interface.black_id_label): score_interface.black_id_label.visible = false
	if "white_mode_label" in score_interface and is_instance_valid(score_interface.white_mode_label):
		score_interface.white_mode_label.visible = false
		score_interface.white_mode_label.modulate.a = 0.0
	if "black_mode_label" in score_interface and is_instance_valid(score_interface.black_mode_label):
		score_interface.black_mode_label.visible = false
		score_interface.black_mode_label.modulate.a = 0.0
	
	if round_label:
		var tween = create_tween()
		_append_round_and_countdown(tween, round_label, board_index)
		
		tween.tween_callback(func():
			if score_interface.has_method("_reposition_ui"):
				score_interface._reposition_ui()
		)
		
		if points_panel:
			tween.tween_callback(func():
				points_panel.visible = true
				points_panel.modulate.a = 0.0
				if "white_mode_label" in score_interface and is_instance_valid(score_interface.white_mode_label):
					score_interface.white_mode_label.visible = true
					score_interface.white_mode_label.modulate.a = 0.0
				if "black_mode_label" in score_interface and is_instance_valid(score_interface.black_mode_label):
					score_interface.black_mode_label.visible = true
					score_interface.black_mode_label.modulate.a = 0.0
			)
			tween.set_parallel(true)
			tween.tween_property(points_panel, "modulate:a", 1.0, 0.5)
			if "white_mode_label" in score_interface and is_instance_valid(score_interface.white_mode_label):
				tween.tween_property(score_interface.white_mode_label, "modulate:a", 1.0, 0.5)
			if "black_mode_label" in score_interface and is_instance_valid(score_interface.black_mode_label):
				tween.tween_property(score_interface.black_mode_label, "modulate:a", 1.0, 0.5)
			tween.set_parallel(false)
		
		tween.tween_callback(func():
			_activate_round_gameplay(score_interface, points_panel, board_index)
		)

func move_to_board(board_index: int) -> void:
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "global_position", board_focus_pos, 0.6)
	tween.tween_callback(func(): play_round_countdown(board_index))

func _on_pause_menu_2_pressed() -> void:
	pass

var _intro_layer: CanvasLayer = null
var _intro_box: PanelContainer = null

func _ensure_intro_banner_container(round_label: Control) -> Label:
	if round_label == null:
		return null
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return round_label as Label

	if _intro_layer == null or not is_instance_valid(_intro_layer):
		_intro_layer = CanvasLayer.new()
		_intro_layer.name = "IntroBannerLayer"
		_intro_layer.layer = 50
		scene_root.add_child(_intro_layer)

	if _intro_box == null or not is_instance_valid(_intro_box):
		_intro_box = PanelContainer.new()
		_intro_box.name = "IntroBannerBox"
		_intro_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = Color.WHITE
		panel_style.border_color = Color.BLACK
		panel_style.border_width_left = 2
		panel_style.border_width_top = 2
		panel_style.border_width_right = 2
		panel_style.border_width_bottom = 2
		panel_style.set_corner_radius_all(6)
		panel_style.content_margin_left = 18
		panel_style.content_margin_right = 18
		panel_style.content_margin_top = 12
		panel_style.content_margin_bottom = 12
		_intro_box.add_theme_stylebox_override("panel", panel_style)

		var old_parent: Node = round_label.get_parent()
		if old_parent != null:
			old_parent.remove_child(round_label)
		_intro_box.add_child(round_label)
		_intro_layer.add_child(_intro_box)

	return round_label as Label

func _style_and_center_banner(round_label: Control, text_val: String, is_long_intro: bool = false) -> void:
	var lbl: Label = _ensure_intro_banner_container(round_label)
	if lbl == null:
		return

	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(420.0 if is_long_intro else 220.0, 0.0)

	var settings: LabelSettings = lbl.label_settings
	if settings == null:
		settings = LabelSettings.new()
		settings.font = load("res://PressStart2P.ttf")
		lbl.label_settings = settings

	settings.font_size = 16 if is_long_intro else 24
	settings.font_color = Color.BLACK
	settings.outline_size = 0

	lbl.reset_size()
	if is_instance_valid(_intro_box):
		_intro_box.reset_size()
		_intro_box.visible = true
		_intro_box.modulate.a = 1.0
		var vp_size: Vector2 = get_viewport().get_visible_rect().size
		var box_size: Vector2 = _intro_box.get_combined_minimum_size()
		_intro_box.global_position = Vector2(
			(vp_size.x - box_size.x) * 0.5,
			(vp_size.y - box_size.y) * 0.5
		)

	lbl.visible = true

func _hide_intro_banner(round_label: Control) -> void:
	if is_instance_valid(round_label):
		round_label.visible = false
	if is_instance_valid(_intro_box):
		_intro_box.visible = false

func _style_banner_label(round_label: Control, text_val: String, is_long_intro: bool = false) -> void:
	if round_label == null or not is_instance_valid(round_label):
		return

	var lbl := round_label as Label
	if lbl == null:
		round_label.visible = true
		return

	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if is_long_intro else TextServer.AUTOWRAP_OFF
	lbl.custom_minimum_size = Vector2(380.0, 0.0) if is_long_intro else Vector2(180.0, 0.0)
	lbl.z_index = 100

	var bg_panel := lbl.get_node_or_null("BannerBg") as Panel
	if bg_panel == null:
		bg_panel = Panel.new()
		bg_panel.name = "BannerBg"
		bg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_panel.show_behind_parent = true
		bg_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_panel.offset_left = -16.0
		bg_panel.offset_top = -12.0
		bg_panel.offset_right = 16.0
		bg_panel.offset_bottom = 12.0
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.WHITE
		sb.border_color = Color.BLACK
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.set_corner_radius_all(6)
		bg_panel.add_theme_stylebox_override("panel", sb)
		lbl.add_child(bg_panel)

	var settings: LabelSettings = lbl.label_settings
	if settings == null:
		settings = LabelSettings.new()
		settings.font = BANNER_FONT
		lbl.label_settings = settings
	elif settings.font == null:
		settings.font = BANNER_FONT

	settings.font_size = 15 if is_long_intro else 26
	settings.font_color = Color.BLACK
	settings.outline_size = 0

	lbl.reset_size()
	var min_sz: Vector2 = lbl.get_combined_minimum_size()
	lbl.size = min_sz
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	lbl.global_position = Vector2(
		(vp_size.x - min_sz.x) * 0.5,
		(vp_size.y - min_sz.y) * 0.5
	)
	lbl.visible = true

func _trigger_banner(round_label: Control, text_val: String, is_long_intro: bool, pitch: float = 1.0) -> void:
	_style_banner_label(round_label, text_val, is_long_intro)
	round_label.modulate.a = 1.0
	if AudioManager.has_method("play_banner_cue"):
		AudioManager.play_banner_cue(pitch)
	elif AudioManager.has_method("play_countdown"):
		AudioManager.play_countdown()

func _show_banner(round_label: Control, text_val: String, is_long_intro: bool, trigger_countdown_sound: bool = false) -> void:
	_style_banner_label(round_label, text_val, is_long_intro)
	round_label.modulate.a = 1.0
	if trigger_countdown_sound and AudioManager.has_method("start_countdown_audio"):
		AudioManager.start_countdown_audio()
