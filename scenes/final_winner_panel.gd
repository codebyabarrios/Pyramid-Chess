extends CanvasLayer

@onready var menu_btn: BaseButton = $PanelContainer/VBoxContainer/HBoxContainer/MenuButton

var _overlay_root: Control = null
var _dim_rect: ColorRect = null
var _header_panel: PanelContainer = null
var _title_label: Label = null
var _winner_label: Label = null
var _motif_label: Label = null
var _p1_panel: PanelContainer = null
var _p2_panel: PanelContainer = null
var _p1_rows: Dictionary = {}
var _p2_rows: Dictionary = {}
var _footer_box: HBoxContainer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 130
	hide()
	_build_duel_layout()
	
	if is_instance_valid(menu_btn):
		menu_btn.process_mode = Node.PROCESS_MODE_ALWAYS
		menu_btn.text = "MAIN MENU"
		if not menu_btn.pressed.is_connected(_on_menu_pressed):
			menu_btn.pressed.connect(_on_menu_pressed)

func show_final_stats() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 130
	_build_duel_layout()
	
	var legacy_panel := find_child("PanelContainer", true, false) as CanvasItem
	if is_instance_valid(legacy_panel) and legacy_panel.get_parent() == self:
		legacy_panel.visible = false
	
	var r1: int = int(Gamemanager.rounds_won_p1)
	var r2: int = int(Gamemanager.rounds_won_p2)
	var p1_total: float = float(Gamemanager.total_points_p1)
	var p2_total: float = float(Gamemanager.total_points_p2)
	var t1: float = float(Gamemanager.best_time_p1)
	var t2: float = float(Gamemanager.best_time_p2)
	
	var winner_side := 0
	if r1 > r2:
		winner_side = 1
	elif r2 > r1:
		winner_side = 2
	elif p1_total > p2_total:
		winner_side = 1
	elif p2_total > p1_total:
		winner_side = 2
	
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
	
	_title_label.text = "THE GRAND FINAL"
	if winner_side == 1:
		_winner_label.text = "★ PLAYER 1 (WHITE) WINS! ★"
		_motif_label.text = "THREE ROUNDS COMPLETED  |  ROUNDS %d - %d" % [r1, r2]
	elif winner_side == 2:
		_winner_label.text = "★ PLAYER 2 (BLACK) WINS! ★"
		_motif_label.text = "THREE ROUNDS COMPLETED  |  ROUNDS %d - %d" % [r1, r2]
	else:
		_winner_label.text = "PERFECT TIE"
		_motif_label.text = "THREE ROUNDS COMPLETED  |  ROUNDS %d - %d" % [r1, r2]
	
	_set_label_style(_title_label, header_text, 24, 3, header_outline)
	_set_label_style(_winner_label, header_text, 20, 3, header_outline)
	_set_label_style(_motif_label, header_text, 12, 2, header_outline)
	_winner_label.modulate = Color.WHITE
	_winner_label.visible = true
	
	var p1_outline := _contrast_outline(p1_col)
	var p2_outline := _contrast_outline(p2_col)
	
	_set_row_data(_p1_rows, "header", "PLAYER 1 (WHITE)", p1_col, p1_outline, winner_side == 1)
	_set_row_data(_p2_rows, "header", "PLAYER 2 (BLACK)", p2_col, p2_outline, winner_side == 2)
	
	var r_win := 1 if r1 > r2 else (2 if r2 > r1 else 0)
	_set_row_data(_p1_rows, "rounds", "ROUNDS WON: %d" % r1, p1_col, p1_outline, r_win == 1)
	_set_row_data(_p2_rows, "rounds", "ROUNDS WON: %d" % r2, p2_col, p2_outline, r_win == 2)
	
	var pts_win := 1 if p1_total > p2_total else (2 if p2_total > p1_total else 0)
	_set_row_data(_p1_rows, "total_pts", "TOTAL: %s PTS" % Gamemanager.format_points(p1_total), p1_col, p1_outline, pts_win == 1)
	_set_row_data(_p2_rows, "total_pts", "TOTAL: %s PTS" % Gamemanager.format_points(p2_total), p2_col, p2_outline, pts_win == 2)
	
	var t_win := 1 if t1 > t2 else (2 if t2 > t1 else 0)
	_set_row_data(_p1_rows, "best_time", "BEST TIME: %s" % format_time(t1), p1_col, p1_outline, t_win == 1)
	_set_row_data(_p2_rows, "best_time", "BEST TIME: %s" % format_time(t2), p2_col, p2_outline, t_win == 2)
	
	_reparent_button_to_footer()
	_overlay_root.visible = true
	show()
	animate_entry(winner_side)

func format_time(seconds: float) -> String:
	var minutes := int(seconds) / 60
	var segs := int(seconds) % 60
	return "%02d:%02d" % [minutes, segs]

func animate_entry(winner_side: int = 0) -> void:
	if is_instance_valid(_header_panel):
		_header_panel.pivot_offset = _header_panel.size * 0.5
		_header_panel.scale = Vector2(0.95, 0.95)
		var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.bind_node(self)
		tween.tween_property(_header_panel, "scale", Vector2.ONE, 0.26)
	
	var target := _p1_panel if winner_side == 1 else (_p2_panel if winner_side == 2 else null)
	if is_instance_valid(target):
		target.pivot_offset = target.size * 0.5
		target.scale = Vector2(0.97, 0.97)
		var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.bind_node(self)
		tw.tween_property(target, "scale", Vector2(1.02, 1.02), 0.30)
		tw.tween_property(target, "scale", Vector2.ONE, 0.14)

const PIXEL_FONT_PATH: String = "res://PressStart2P.ttf"
var _pixel_font: Font = null

func _get_pixel_font() -> Font:
	if _pixel_font == null and ResourceLoader.exists(PIXEL_FONT_PATH):
		var res: Resource = load(PIXEL_FONT_PATH)
		if res is Font:
			_pixel_font = res as Font
	return _pixel_font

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
	_overlay_root.name = "FinalDuelOverlay"
	_overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_root.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_root)
	
	_dim_rect = ColorRect.new()
	_dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = Color(0.04, 0.05, 0.08, 0.88)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_root.add_child(_dim_rect)
	
	_header_panel = PanelContainer.new()
	_header_panel.anchor_left = 0.5
	_header_panel.anchor_right = 0.5
	_header_panel.anchor_top = 0.0
	_header_panel.offset_left = -360.0
	_header_panel.offset_right = 360.0
	_header_panel.offset_top = 20.0
	_header_panel.offset_bottom = 146.0
	_header_panel.custom_minimum_size = Vector2(720, 126)
	_overlay_root.add_child(_header_panel)
	
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	_header_panel.add_child(vbox)
	
	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.custom_minimum_size = Vector2(0, 28)
	vbox.add_child(_title_label)
	
	_winner_label = Label.new()
	_winner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_winner_label.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(_winner_label)
	
	_motif_label = Label.new()
	_motif_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motif_label.custom_minimum_size = Vector2(0, 18)
	vbox.add_child(_motif_label)
	
	_p1_panel = PanelContainer.new()
	_p1_panel.anchor_left = 0.05
	_p1_panel.anchor_right = 0.47
	_p1_panel.anchor_top = 0.27
	_p1_panel.anchor_bottom = 0.78
	_overlay_root.add_child(_p1_panel)
	_p1_rows = _build_stat_column(_p1_panel)
	
	_p2_panel = PanelContainer.new()
	_p2_panel.anchor_left = 0.53
	_p2_panel.anchor_right = 0.95
	_p2_panel.anchor_top = 0.27
	_p2_panel.anchor_bottom = 0.78
	_overlay_root.add_child(_p2_panel)
	_p2_rows = _build_stat_column(_p2_panel)
	
	_footer_box = HBoxContainer.new()
	_footer_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_box.anchor_left = 0.5
	_footer_box.anchor_right = 0.5
	_footer_box.anchor_top = 0.83
	_footer_box.anchor_bottom = 0.94
	_footer_box.offset_left = -160.0
	_footer_box.offset_right = 160.0
	_overlay_root.add_child(_footer_box)

func _build_stat_column(parent_panel: PanelContainer) -> Dictionary:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	parent_panel.add_child(margin)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)
	
	var keys := ["header", "rounds", "total_pts", "best_time"]
	var rows := {}
	for k in keys:
		var row := PanelContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size = Vector2(0, 52)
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

func _reparent_button_to_footer() -> void:
	if not is_instance_valid(menu_btn) or not is_instance_valid(_footer_box):
		return
	var current_parent: Node = menu_btn.get_parent()
	if current_parent != _footer_box:
		if current_parent != null:
			current_parent.remove_child(menu_btn)
		_footer_box.add_child(menu_btn)
	menu_btn.custom_minimum_size = Vector2(260, 56)
	menu_btn.visible = true

func _set_row_data(rows: Dictionary, key: String, text: String, col: Color, outline: Color, is_winner: bool) -> void:
	if not rows.has(key):
		return
	var row := rows[key]["row"] as PanelContainer
	var lbl := rows[key]["label"] as Label
	row.visible = true
	lbl.visible = true
	lbl.modulate = Color.WHITE
	lbl.text = ("★ " + text + " ★") if (is_winner and key != "header") else text
	var font_size := 18 if key == "header" else (17 if is_winner else 15)
	_set_label_style(lbl, Color("#ffd700") if is_winner else col, font_size, 3 if is_winner else 2, Color.BLACK if is_winner else outline)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r, col.g, col.b, 0.24 if is_winner else 0.16).darkened(0.32)
	sb.border_color = Color("#ffd700") if is_winner else Color(col.r, col.g, col.b, 0.78)
	sb.set_border_width_all(2 if is_winner else 1)
	sb.set_corner_radius_all(6)
	row.add_theme_stylebox_override("panel", sb)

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
