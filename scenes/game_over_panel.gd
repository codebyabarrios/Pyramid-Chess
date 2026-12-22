extends CanvasLayer

@onready var restart_btn: BaseButton = %RestartButton
@onready var menu_btn: BaseButton = %MenuButton

var _overlay_root: Control = null
var _dim_rect: ColorRect = null
var _header_panel: PanelContainer = null
var _title_label: Label = null
var _rounds_label: Label = null
var _winner_label: Label = null
var _motif_label: Label = null
var _p1_panel: PanelContainer = null
var _p2_panel: PanelContainer = null
var _p1_rows: Dictionary = {}
var _p2_rows: Dictionary = {}
var _footer_box: HBoxContainer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	hide()
	_build_duel_layout()
	
	if is_instance_valid(restart_btn):
		restart_btn.process_mode = Node.PROCESS_MODE_ALWAYS
		if not restart_btn.pressed.is_connected(_on_restart_pressed):
			restart_btn.pressed.connect(_on_restart_pressed)
	
	if is_instance_valid(menu_btn):
		menu_btn.process_mode = Node.PROCESS_MODE_ALWAYS
		if not menu_btn.pressed.is_connected(_on_menu_pressed):
			menu_btn.pressed.connect(_on_menu_pressed)
		menu_btn.text = "MAIN MENU"

func show_game_over(winner_text: String, reason: String, stats: Dictionary) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	_build_duel_layout()
	
	var legacy_panel := find_child("PanelContainer", true, false) as CanvasItem
	if is_instance_valid(legacy_panel) and legacy_panel.get_parent() == self:
		legacy_panel.visible = false
	
	var round_num: int = int(stats.get("current_board", 1))
	if is_instance_valid(restart_btn):
		restart_btn.text = "SEE FINAL WINNER" if round_num >= 3 else "NEXT ROUND"
	
	var p1_pts: float = float(stats.get("points_j1", Gamemanager.white_points))
	var p2_pts: float = float(stats.get("points_j2", Gamemanager.black_points))
	var t1: float = float(stats.get("time_j1", 0.0))
	var t2: float = float(stats.get("time_j2", 0.0))
	var bonus1: float = float(stats.get("time_bonus_j1", stats.get("bonus_j1", 0.0)))
	var bonus2: float = float(stats.get("time_bonus_j2", stats.get("bonus_j2", 0.0)))
	
	var cap1_val: Variant = stats.get("captures_j1", Gamemanager.get("captures_p1") if ("captures_p1" in Gamemanager) else null)
	var cap2_val: Variant = stats.get("captures_j2", Gamemanager.get("captures_p2") if ("captures_p2" in Gamemanager) else null)
	var op1_val: Variant = stats.get("best_op_j1", Gamemanager.get("best_op_p1") if ("best_op_p1" in Gamemanager) else null)
	var op2_val: Variant = stats.get("best_op_j2", Gamemanager.get("best_op_p2") if ("best_op_p2" in Gamemanager) else null)
	
	var r1: int = int(Gamemanager.rounds_won_p1) if ("rounds_won_p1" in Gamemanager) else 0
	var r2: int = int(Gamemanager.rounds_won_p2) if ("rounds_won_p2" in Gamemanager) else 0
	
	var clean_reason := reason.strip_edges().to_upper()
	if clean_reason.is_empty():
		clean_reason = "ROUND COMPLETE"
	
	var winner_side := _resolve_winner_side(winner_text, p1_pts, p2_pts)
	var reason_lower := clean_reason.to_lower()
	if "player 1 died" in reason_lower:
		winner_side = 2
	elif "player 2 died" in reason_lower:
		winner_side = 1
	
	var winner_header := _format_winner_header(winner_side, winner_text)
	
	var set_name := _get_set_name()
	var palette := _get_palette(set_name)
	var p1_col: Color = palette["p1"]
	var p2_col: Color = palette["p2"]
	var p1_bg: Color = _make_panel_bg(set_name, p2_col, p1_col, true)
	var p2_bg: Color = _make_panel_bg(set_name, p1_col, p2_col, false)
	
	_apply_panel_style(_p1_panel, p1_bg, p1_col, winner_side == 1)
	_apply_panel_style(_p2_panel, p2_bg, p2_col, winner_side == 2)
	
	var header_theme := _get_header_tile_colors(set_name)
	var header_bg: Color = header_theme["bg"]
	var header_text: Color = header_theme["text"]
	var header_outline: Color = header_theme["outline"]
	_apply_header_panel_style(_header_panel, header_bg, header_text)
	
	_title_label.text = "ROUND %d COMPLETED" % round_num
	_rounds_label.text = "PLAYER 1 - %d   |   PLAYER 2 - %d" % [r1, r2]
	_winner_label.text = "★ " + winner_header + " ★" if winner_side != 0 else winner_header
	_motif_label.text = "BY %s" % clean_reason
	
	_set_label_style(_title_label, header_text, 22, 3, header_outline)
	_set_label_style(_rounds_label, header_text, 14, 2, header_outline)
	_set_label_style(_winner_label, header_text, 20, 3, header_outline)
	_set_label_style(_motif_label, header_text, 12, 2, header_outline)
	_winner_label.modulate = Color.WHITE
	_winner_label.visible = true
	
	var p1_outline := _contrast_outline(p1_col)
	var p2_outline := _contrast_outline(p2_col)
	
	_set_row_data(_p1_rows, "header", "PLAYER 1 (WHITE)", p1_col, p1_outline, winner_side == 1)
	_set_row_data(_p2_rows, "header", "PLAYER 2 (BLACK)", p2_col, p2_outline, winner_side == 2)
	
	var pts_win := 1 if p1_pts > p2_pts else (2 if p2_pts > p1_pts else 0)
	_set_row_data(_p1_rows, "score", "SCORE: %s PTS" % Gamemanager.format_points(p1_pts), p1_col, p1_outline, pts_win == 1)
	_set_row_data(_p2_rows, "score", "SCORE: %s PTS" % Gamemanager.format_points(p2_pts), p2_col, p2_outline, pts_win == 2)
	
	var time_win := 1 if t1 > t2 else (2 if t2 > t1 else 0)
	_set_row_data(_p1_rows, "time", "TIME: %s" % format_time(t1), p1_col, p1_outline, time_win == 1)
	_set_row_data(_p2_rows, "time", "TIME: %s" % format_time(t2), p2_col, p2_outline, time_win == 2)
	
	var show_bonus := (bonus1 > 0.0 or bonus2 > 0.0)
	var bonus_win := 1 if bonus1 > bonus2 else (2 if bonus2 > bonus1 else 0)
	_set_row_visible(_p1_rows, "bonus", show_bonus)
	_set_row_visible(_p2_rows, "bonus", show_bonus)
	if show_bonus:
		_set_row_data(_p1_rows, "bonus", "BONUS: +%s" % Gamemanager.format_points(bonus1), p1_col, p1_outline, bonus_win == 1)
		_set_row_data(_p2_rows, "bonus", "BONUS: +%s" % Gamemanager.format_points(bonus2), p2_col, p2_outline, bonus_win == 2)
	
	var cap1_num := int(cap1_val) if cap1_val != null else 0
	var cap2_num := int(cap2_val) if cap2_val != null else 0
	var cap_win := 1 if cap1_num > cap2_num else (2 if cap2_num > cap1_num else 0)
	_set_row_data(_p1_rows, "captures", "CAPTURES: %d" % cap1_num, p1_col, p1_outline, cap_win == 1)
	_set_row_data(_p2_rows, "captures", "CAPTURES: %d" % cap2_num, p2_col, p2_outline, cap_win == 2)
	
	var op1_str := str(op1_val).strip_edges() if op1_val != null and str(op1_val).strip_edges() != "" else "--"
	var op2_str := str(op2_val).strip_edges() if op2_val != null and str(op2_val).strip_edges() != "" else "--"
	_set_row_data(_p1_rows, "best_op", "BEST OP: %s" % op1_str, p1_col, p1_outline, false)
	_set_row_data(_p2_rows, "best_op", "BEST OP: %s" % op2_str, p2_col, p2_outline, false)
	
	_reparent_buttons_to_footer()
	_overlay_root.visible = true
	visible = true
	show()
	_animate_winner(winner_side)

func format_time(seconds: float) -> String:
	seconds = max(0.0, seconds)
	var minutes := int(seconds) / 60
	var segs := int(seconds) % 60
	return "%02d:%02d" % [minutes, segs]

func _on_restart_pressed() -> void:
	Gamemanager._on_next_round_pressed()

func _on_menu_pressed() -> void:
	if Gamemanager == null:
		return
	if Gamemanager.has_method("request_return_to_menu"):
		Gamemanager.request_return_to_menu()
	else:
		Gamemanager._on_menu_button_pressed()

func _build_duel_layout() -> void:
	if is_instance_valid(_overlay_root):
		_overlay_root.visible = true
		return
	
	_overlay_root = Control.new()
	_overlay_root.name = "DuelOverlay"
	_overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_root.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_root)
	
	_dim_rect = ColorRect.new()
	_dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = Color(0.04, 0.05, 0.08, 0.84)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_root.add_child(_dim_rect)
	
	_header_panel = PanelContainer.new()
	_header_panel.anchor_left = 0.5
	_header_panel.anchor_right = 0.5
	_header_panel.anchor_top = 0.0
	_header_panel.offset_left = -360.0
	_header_panel.offset_right = 360.0
	_header_panel.offset_top = 18.0
	_header_panel.offset_bottom = 148.0
	_header_panel.custom_minimum_size = Vector2(720, 130)
	_overlay_root.add_child(_header_panel)
	
	var hbox := VBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	_header_panel.add_child(hbox)
	
	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.custom_minimum_size = Vector2(0, 26)
	hbox.add_child(_title_label)
	
	_rounds_label = Label.new()
	_rounds_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rounds_label.custom_minimum_size = Vector2(0, 20)
	hbox.add_child(_rounds_label)
	
	_winner_label = Label.new()
	_winner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_winner_label.custom_minimum_size = Vector2(0, 24)
	hbox.add_child(_winner_label)
	
	_motif_label = Label.new()
	_motif_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motif_label.custom_minimum_size = Vector2(0, 18)
	hbox.add_child(_motif_label)
	
	_p1_panel = PanelContainer.new()
	_p1_panel.anchor_left = 0.04
	_p1_panel.anchor_right = 0.47
	_p1_panel.anchor_top = 0.27
	_p1_panel.anchor_bottom = 0.80
	_overlay_root.add_child(_p1_panel)
	_p1_rows = _build_stat_column(_p1_panel)
	
	_p2_panel = PanelContainer.new()
	_p2_panel.anchor_left = 0.53
	_p2_panel.anchor_right = 0.96
	_p2_panel.anchor_top = 0.27
	_p2_panel.anchor_bottom = 0.80
	_overlay_root.add_child(_p2_panel)
	_p2_rows = _build_stat_column(_p2_panel)
	
	_footer_box = HBoxContainer.new()
	_footer_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_box.add_theme_constant_override("separation", 24)
	_footer_box.anchor_left = 0.5
	_footer_box.anchor_right = 0.5
	_footer_box.anchor_top = 0.84
	_footer_box.anchor_bottom = 0.94
	_footer_box.offset_left = -260.0
	_footer_box.offset_right = 260.0
	_overlay_root.add_child(_footer_box)

func _build_stat_column(parent_panel: PanelContainer) -> Dictionary:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	parent_panel.add_child(margin)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)
	
	var keys := ["header", "score", "time", "bonus", "captures", "best_op"]
	var rows := {}
	for k in keys:
		var row := PanelContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size = Vector2(0, 46)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		lbl.visible = true
		lbl.modulate = Color.WHITE
		row.add_child(lbl)
		vbox.add_child(row)
		rows[k] = {"row": row, "label": lbl}
	return rows

func _reparent_buttons_to_footer() -> void:
	if not is_instance_valid(_footer_box):
		return
	for btn in [restart_btn, menu_btn]:
		if is_instance_valid(btn):
			var current_parent: Node = btn.get_parent()
			if current_parent != _footer_box:
				if current_parent != null:
					current_parent.remove_child(btn)
				_footer_box.add_child(btn)
			btn.custom_minimum_size = Vector2(220, 52)
			btn.visible = true

func _set_row_visible(rows: Dictionary, key: String, vis: bool) -> void:
	if rows.has(key):
		(rows[key]["row"] as CanvasItem).visible = vis

func _set_row_data(rows: Dictionary, key: String, text: String, col: Color, outline: Color, is_winner: bool) -> void:
	if not rows.has(key):
		return
	var row := rows[key]["row"] as PanelContainer
	var lbl := rows[key]["label"] as Label
	row.visible = true
	lbl.visible = true
	lbl.modulate = Color.WHITE
	lbl.text = ("★ " + text + " ★") if (is_winner and key != "header") else text
	var font_size := 17 if key == "header" else (16 if is_winner else 14)
	_set_label_style(lbl, Color("#ffd700") if is_winner else col, font_size, 3 if is_winner else 2, Color.BLACK if is_winner else outline)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r, col.g, col.b, 0.24 if is_winner else 0.16).darkened(0.32)
	sb.border_color = Color("#ffd700") if is_winner else Color(col.r, col.g, col.b, 0.78)
	sb.set_border_width_all(2 if is_winner else 1)
	sb.set_corner_radius_all(6)
	row.add_theme_stylebox_override("panel", sb)

func _animate_winner(winner_side: int) -> void:
	_header_panel.pivot_offset = _header_panel.size * 0.5
	_header_panel.scale = Vector2(0.95, 0.95)
	var t := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(_header_panel, "scale", Vector2.ONE, 0.24)
	
	var target := _p1_panel if winner_side == 1 else (_p2_panel if winner_side == 2 else null)
	if is_instance_valid(target):
		target.pivot_offset = target.size * 0.5
		target.scale = Vector2(0.97, 0.97)
		var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(target, "scale", Vector2(1.02, 1.02), 0.28)
		tw.tween_property(target, "scale", Vector2.ONE, 0.14)

func _resolve_winner_side(winner_text: String, p1_pts: float, p2_pts: float) -> int:
	var t := winner_text.to_lower()
	if "player 1" in t or "white" in t:
		return 1
	if "player 2" in t or "black" in t:
		return 2
	if p1_pts > p2_pts:
		return 1
	if p2_pts > p1_pts:
		return 2
	return 0

func _format_winner_header(winner_side: int, raw: String) -> String:
	if winner_side == 1:
		return "PLAYER 1 (WHITE) WINS!"
	if winner_side == 2:
		return "PLAYER 2 (BLACK) WINS!"
	return raw.strip_edges().to_upper() if not raw.strip_edges().is_empty() else "DRAW ROUND"

func _apply_header_panel_style(panel: PanelContainer, bg: Color, border_col: Color) -> void:
	if not is_instance_valid(panel):
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.98)
	sb.border_color = border_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)

func _apply_panel_style(panel: PanelContainer, bg: Color, accent: Color, highlight: bool) -> void:
	if not is_instance_valid(panel):
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color("#ffd700") if highlight else accent
	sb.set_border_width_all(4 if highlight else 2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)

func _set_label_style(lbl: Label, col: Color, size_px: int, outline_px: int, outline_col: Color = Color.BLACK) -> void:
	if not is_instance_valid(lbl):
		return
	var ls: LabelSettings = LabelSettings.new()
	var font: Font = _get_pixel_font()
	if font != null:
		ls.font = font
	ls.font_size = size_px
	ls.font_color = col
	ls.outline_size = outline_px
	ls.outline_color = outline_col
	lbl.label_settings = ls

func _contrast_outline(col: Color) -> Color:
	return Color(0.0, 0.0, 0.0, 0.85) if col.get_luminance() > 0.45 else Color(1.0, 1.0, 1.0, 0.85)

func _get_header_tile_colors(set_name: String) -> Dictionary:
	match set_name:
		"warhol":
			return {"bg": Color("#1b6f6a"), "text": Color("#8f6bd6"), "outline": Color("#140e24")}
		"beige":
			return {"bg": Color("#6c2f32"), "text": Color("#f2e5b8"), "outline": Color("#241112")}
		"retro":
			return {"bg": Color("#241c2b"), "text": Color("#d8b8cf"), "outline": Color("#120d17")}
		_:
			return {"bg": Color("#e9e4d8"), "text": Color("#232325"), "outline": Color("#f4f1ea")}

func _get_set_name() -> String:
	if Global == null:
		return "comun"
	var raw: String = ""
	if "current_set_name" in Global:
		raw = str(Global.current_set_name)
	if Global.has_method("normalize_set_name"):
		var normalized: String = str(Global.normalize_set_name(raw))
		if not normalized.is_empty():
			return normalized
	var s: String = raw.strip_edges().to_lower()
	if s.is_empty() or s in ["comun", "b&w", "b_w", "bw", "default"]:
		return "comun"
	if "warhol" in s:
		return "warhol"
	if "beige" in s:
		return "beige"
	if "retro" in s:
		return "retro"
	return "comun"

func _get_palette(set_name: String) -> Dictionary:
	var normalized: String = _get_set_name() if set_name.is_empty() else set_name
	var fallback_p1: Color = Color("#f4f1ea")
	var fallback_p2: Color = Color("#232325")
	match normalized:
		"warhol":
			fallback_p1 = Color("#ff4fa3")
			fallback_p2 = Color("#2d7dff")
		"beige":
			fallback_p1 = Color("#f5e79e")
			fallback_p2 = Color("#3a322c")
		"retro":
			fallback_p1 = Color("#7be0ff")
			fallback_p2 = Color("#2a3566")
		_:
			fallback_p1 = Color("#f4f1ea")
			fallback_p2 = Color("#232325")
	
	if Global != null and Global.has_method("get_theme_color"):
		fallback_p1 = Global.get_theme_color("p1_accent", fallback_p1, normalized)
		fallback_p2 = Global.get_theme_color("p2_accent", fallback_p2, normalized)
	
	return {"p1": fallback_p1, "p2": fallback_p2}

func _make_panel_bg(set_name: String, opposite_col: Color, own_col: Color, is_p1: bool) -> Color:
	var c := opposite_col
	match set_name:
		"warhol":
			c = opposite_col.darkened(0.35) if is_p1 else opposite_col.darkened(0.25)
		"beige":
			c = opposite_col.lightened(0.10) if is_p1 else opposite_col.darkened(0.18)
		"retro":
			c = opposite_col.darkened(0.28) if is_p1 else opposite_col.lightened(0.15)
		_:
			c = opposite_col.darkened(0.22) if is_p1 else opposite_col.lightened(0.22)
	if absf(c.get_luminance() - own_col.get_luminance()) < 0.18:
		c = c.darkened(0.32) if own_col.get_luminance() > 0.5 else c.lightened(0.32)
	c.a = 0.95
	return c

const PIXEL_FONT_PATH: String = "res://PressStart2P.ttf"
var _pixel_font: Font = null

func _get_pixel_font() -> Font:
	if _pixel_font == null and ResourceLoader.exists(PIXEL_FONT_PATH):
		var res: Resource = load(PIXEL_FONT_PATH)
		if res is Font:
			_pixel_font = res as Font
	return _pixel_font
