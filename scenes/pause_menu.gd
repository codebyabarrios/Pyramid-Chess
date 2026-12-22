extends CanvasLayer

const FONT_PATH := "res://assets/fonts/upheavtt.ttf"

@onready var overlay: ColorRect = get_node_or_null("Overlay")
@onready var panel: Control = get_node_or_null("Panel")

var margin_box: MarginContainer
var vbox: VBoxContainer
var title_label: Label
var resume_button: Button
var restart_button: Button
var menu_button: Button

var _shared_font: Font = null
var _tween: Tween
var _is_closing: bool = false
var _saved_modulates: Dictionary = {}
var _mouse_moved_since_open: bool = false
var _open_timestamp_msec: int = 0

const COLOR_WHITE := Color("#f8fafc")
const COLOR_GOLD_BORDER := Color("#ffd166")
const COLOR_GOLD_LIGHT := Color("#ffe082")
const COLOR_GOLD_SHADOW := Color("#9e6b1d")
const COLOR_PANEL_BG := Color("#262b3d")
const COLOR_PANEL_SHADOW := Color(0.02, 0.02, 0.05, 0.65)

const COLOR_RESUME_BG := Color("#e09f3e")
const COLOR_RESUME_HOVER := Color("#f0b454")
const COLOR_RESUME_PRESSED := Color("#c68628")
const COLOR_DARK_TEXT := Color("#161822")

const COLOR_SEC_BG := Color("#363d54")
const COLOR_SEC_HOVER := Color("#454e6b")
const COLOR_SEC_PRESSED := Color("#282d3f")
const COLOR_SEC_BORDER := Color("#556082")
const COLOR_SEC_SHADOW := Color("#1a1e2b")
const COLOR_AUDIO_FLASH := Color("#7ce8ff")

const BLUR_SHADER := """
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

void fragment() {
	float strength = 2.2;
	vec2 step_size = SCREEN_PIXEL_SIZE * strength;
	
	vec3 total = vec3(0.0);
	total += texture(screen_texture, SCREEN_UV + vec2(-step_size.x, -step_size.y)).rgb;
	total += texture(screen_texture, SCREEN_UV + vec2(0.0, -step_size.y)).rgb;
	total += texture(screen_texture, SCREEN_UV + vec2(step_size.x, -step_size.y)).rgb;
	total += texture(screen_texture, SCREEN_UV + vec2(-step_size.x, 0.0)).rgb;
	total += texture(screen_texture, SCREEN_UV).rgb;
	total += texture(screen_texture, SCREEN_UV + vec2(step_size.x, 0.0)).rgb;
	total += texture(screen_texture, SCREEN_UV + vec2(-step_size.x, step_size.y)).rgb;
	total += texture(screen_texture, SCREEN_UV + vec2(0.0, step_size.y)).rgb;
	total += texture(screen_texture, SCREEN_UV + vec2(step_size.x, step_size.y)).rgb;
	
	vec3 blurred = total / 9.0;
	
	vec3 dark_color = vec3(0.05, 0.06, 0.10);
	float darkness = 0.58;
	vec3 result = mix(blurred, dark_color, darkness);
	
	COLOR = vec4(result, 1.0);
}
"""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 200
	hide()
	
	_ensure_ui_nodes()
	_setup_layout_and_styles()
	_apply_always_process_recursive(self)
	_connect_signals()
	_refresh_all_labels()
	_center_panel()
	
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_center_panel):
		vp.size_changed.connect(_center_panel)

func _mark_input_handled() -> void:
	var vp := get_viewport()
	if vp:
		vp.set_input_as_handled()

func _apply_always_process_recursive(node: Node) -> void:
	node.process_mode = Node.PROCESS_MODE_ALWAYS
	for child in node.get_children():
		_apply_always_process_recursive(child)

func _collect_canvas_modulates(node: Node, list: Array[CanvasModulate]) -> void:
	if node is CanvasModulate:
		list.append(node as CanvasModulate)
	for child in node.get_children():
		_collect_canvas_modulates(child, list)

func _set_scene_modulate_normal(enable: bool) -> void:
	var root := get_tree().root
	if root == null:
		return
	if enable:
		_saved_modulates.clear()
		var mods: Array[CanvasModulate] = []
		_collect_canvas_modulates(root, mods)
		for cm in mods:
			if cm and is_instance_valid(cm) and cm.color != Color.WHITE:
				_saved_modulates[cm.get_instance_id()] = {
					"node": cm,
					"color": cm.color
				}
				cm.color = Color.WHITE
	else:
		for id in _saved_modulates.keys():
			var entry: Dictionary = _saved_modulates[id]
			var cm: CanvasModulate = entry.get("node")
			var orig_color: Color = entry.get("color", Color.WHITE)
			if cm and is_instance_valid(cm):
				cm.color = orig_color
		_saved_modulates.clear()

func _ensure_ui_nodes() -> void:
	if overlay == null:
		overlay = ColorRect.new()
		overlay.name = "Overlay"
		add_child(overlay)
	
	if panel == null:
		panel = PanelContainer.new()
		panel.name = "Panel"
		add_child(panel)
	
	if overlay.get_parent() == self and panel.get_parent() == self:
		move_child(overlay, 0)
		move_child(panel, 1)
	
	margin_box = panel.get_node_or_null("MarginContainer") as MarginContainer
	if margin_box == null:
		margin_box = MarginContainer.new()
		margin_box.name = "MarginContainer"
		panel.add_child(margin_box)
	elif margin_box.get_parent() != panel:
		margin_box.reparent(panel)
	
	vbox = margin_box.get_node_or_null("VBoxContainer") as VBoxContainer
	if vbox == null:
		vbox = VBoxContainer.new()
		vbox.name = "VBoxContainer"
		margin_box.add_child(vbox)
	elif vbox.get_parent() != margin_box:
		vbox.reparent(margin_box)
	
	var valid_button_names := ["ResumeButton", "MusicButton", "SfxButton", "GuideArrowsButton", "RestartButton", "MenuButton"]
	for child_ctrl in find_children("*", "Control", true, false):
		var ctrl := child_ctrl as Control
		if ctrl == null or ctrl == overlay or ctrl == panel or ctrl == margin_box or ctrl == vbox:
			continue
		if ctrl is Button:
			var b := ctrl as Button
			if b.name not in valid_button_names:
				b.visible = false
				b.focus_mode = Control.FOCUS_NONE
				b.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if b.get_parent() == vbox:
					vbox.remove_child(b)
	
	for lbl in find_children("*", "Label", true, false):
		var label_node := lbl as Label
		if label_node and label_node.text.strip_edges().to_upper() == "PAUSED":
			if title_label == null:
				title_label = label_node
			elif label_node != title_label:
				label_node.visible = false
	
	if title_label == null:
		title_label = Label.new()
		title_label.name = "Title"
		title_label.text = "PAUSED"
	
	if title_label.get_parent() != vbox:
		if title_label.get_parent():
			title_label.reparent(vbox)
		else:
			vbox.add_child(title_label)
	
	resume_button = _get_or_create_button("ResumeButton", "RESUME")
	var music_btn := _get_or_create_button("MusicButton", "MUSIC: ON")
	var sfx_btn := _get_or_create_button("SfxButton", "SFX: ON")
	var arrows_btn := _get_or_create_button("GuideArrowsButton", "GUIDE ARROWS: ON")
	restart_button = _get_or_create_button("RestartButton", "RESTART")
	menu_button = _get_or_create_button("MenuButton", "MAIN MENU")
	
	var sep := vbox.get_node_or_null("MenuSeparator") as Control
	if sep == null:
		sep = Control.new()
		sep.name = "MenuSeparator"
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(sep)
	sep.custom_minimum_size = Vector2(360, 14)
	
	var ordered_children: Array[Control] = [
		title_label,
		resume_button,
		music_btn,
		sfx_btn,
		arrows_btn,
		restart_button,
		sep,
		menu_button
	]
	for i in range(ordered_children.size()):
		var item := ordered_children[i]
		if item:
			if item.get_parent() != vbox:
				if item.get_parent():
					item.reparent(vbox)
				else:
					vbox.add_child(item)
			vbox.move_child(item, i)
			item.visible = true
			item.modulate = Color.WHITE
			item.self_modulate = Color.WHITE
			item.scale = Vector2.ONE

func _get_or_create_button(node_name: String, default_text: String) -> Button:
	var found := find_child(node_name, true, false) as Button
	if found == null:
		found = Button.new()
		found.name = node_name
		found.text = default_text
	elif found.text.strip_edges() == "":
		found.text = default_text
	
	if found.get_parent() != vbox:
		if found.get_parent():
			found.reparent(vbox)
		else:
			vbox.add_child(found)
	
	found.disabled = false
	found.mouse_filter = Control.MOUSE_FILTER_STOP
	found.focus_mode = Control.FOCUS_ALL
	return found

func _style_pause_trigger(btn: Button, shared_font: Font) -> void:
	if btn == null:
		return
	
	btn.text = "|| [ESC]"
	btn.theme = null
	btn.custom_minimum_size = Vector2(128, 44)
	btn.position = Vector2(24, 12)
	if shared_font:
		btn.add_theme_font_override("font", shared_font)
	btn.add_theme_font_size_override("font_size", 18)
	
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#262b3d", 0.92)
	normal.border_color = COLOR_GOLD_BORDER
	normal.set_border_width_all(2)
	normal.border_width_bottom = 3
	normal.set_corner_radius_all(4)
	normal.shadow_color = COLOR_PANEL_SHADOW
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 3)
	
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = COLOR_SEC_HOVER
	hover.border_color = COLOR_GOLD_LIGHT
	
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = COLOR_SEC_PRESSED
	pressed.border_color = COLOR_GOLD_BORDER
	pressed.set_border_width_all(2)
	pressed.border_width_bottom = 0
	pressed.set_corner_radius_all(4)
	
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", COLOR_GOLD_BORDER)
	btn.add_theme_color_override("font_hover_color", COLOR_GOLD_LIGHT)
	btn.add_theme_color_override("font_focus_color", COLOR_GOLD_LIGHT)
	btn.add_theme_color_override("font_pressed_color", COLOR_WHITE)

func _setup_layout_and_styles() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.anchor_left = 0.0
		overlay.anchor_top = 0.0
		overlay.anchor_right = 1.0
		overlay.anchor_bottom = 1.0
		overlay.offset_left = 0.0
		overlay.offset_top = 0.0
		overlay.offset_right = 0.0
		overlay.offset_bottom = 0.0
		overlay.color = Color.WHITE
		overlay.mouse_filter = Control.MOUSE_FILTER_STOP
		overlay.modulate = Color.WHITE
		overlay.material = _get_blur_material()
	
	var pad_x: int = 32
	var pad_y: int = 28
	
	if panel != null and is_instance_valid(panel):
		panel.theme = null
		panel.clip_contents = false
		panel.anchor_left = 0.0
		panel.anchor_top = 0.0
		panel.anchor_right = 0.0
		panel.anchor_bottom = 0.0
		panel.offset_left = 0.0
		panel.offset_top = 0.0
		panel.offset_right = 0.0
		panel.offset_bottom = 0.0
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.modulate = Color.WHITE
		panel.self_modulate = Color.WHITE
		panel.scale = Vector2.ONE
		
		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = COLOR_PANEL_BG
		panel_style.border_color = COLOR_GOLD_BORDER
		panel_style.set_border_width_all(2)
		panel_style.border_width_top = 3
		panel_style.border_width_bottom = 4
		panel_style.set_corner_radius_all(6)
		panel_style.shadow_color = COLOR_PANEL_SHADOW
		panel_style.shadow_size = 10
		panel_style.shadow_offset = Vector2(0, 6)
		panel_style.content_margin_left = 0
		panel_style.content_margin_right = 0
		panel_style.content_margin_top = 0
		panel_style.content_margin_bottom = 0
		panel.add_theme_stylebox_override("panel", panel_style)
	
	if margin_box != null and is_instance_valid(margin_box):
		margin_box.anchor_left = 0.0
		margin_box.anchor_top = 0.0
		margin_box.anchor_right = 1.0
		margin_box.anchor_bottom = 1.0
		margin_box.offset_left = 0.0
		margin_box.offset_top = 0.0
		margin_box.offset_right = 0.0
		margin_box.offset_bottom = 0.0
		margin_box.mouse_filter = Control.MOUSE_FILTER_PASS
		margin_box.add_theme_constant_override("margin_left", pad_x)
		margin_box.add_theme_constant_override("margin_right", pad_x)
		margin_box.add_theme_constant_override("margin_top", pad_y)
		margin_box.add_theme_constant_override("margin_bottom", pad_y)
	
	if vbox != null and is_instance_valid(vbox):
		vbox.clip_contents = false
		vbox.mouse_filter = Control.MOUSE_FILTER_PASS
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 12)
	
	_shared_font = null
	if ResourceLoader.exists(FONT_PATH):
		var loaded_font: Resource = load(FONT_PATH)
		if loaded_font is Font:
			_shared_font = loaded_font as Font
	elif resume_button != null and is_instance_valid(resume_button):
		_shared_font = resume_button.get_theme_font("font")
	
	if title_label != null and is_instance_valid(title_label):
		title_label.theme = null
		title_label.label_settings = null
		title_label.visible = true
		title_label.custom_minimum_size = Vector2(360, 44)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_label.modulate = Color.WHITE
		title_label.self_modulate = Color.WHITE
		if _shared_font != null:
			title_label.add_theme_font_override("font", _shared_font)
		title_label.add_theme_font_size_override("font_size", 32)
		title_label.add_theme_color_override("font_color", COLOR_GOLD_BORDER)
		title_label.add_theme_constant_override("outline_size", 0)
		title_label.add_theme_constant_override("shadow_offset_x", 0)
		title_label.add_theme_constant_override("shadow_offset_y", 3)
		title_label.add_theme_color_override("font_shadow_color", COLOR_PANEL_SHADOW)
	
	for btn in _get_menu_buttons():
		_style_pixel_button(btn, false, false, _shared_font)
		_set_indicators(btn, false)
	
	_center_panel()

func _set_indicators(btn: Button, active: bool) -> void:
	if btn == null:
		return
	var current_text := btn.text.strip_edges()
	if current_text.begins_with(">"):
		current_text = current_text.substr(1).strip_edges()
	if current_text.ends_with("<"):
		current_text = current_text.substr(0, current_text.length() - 1).strip_edges()
	
	if active:
		btn.text = "> %s <" % current_text
	else:
		btn.text = current_text

func _center_panel() -> void:
	var vp := get_viewport()
	if not panel or not vp:
		return
	
	panel.visible = true
	panel.modulate = Color.WHITE
	panel.self_modulate = Color.WHITE
	panel.scale = Vector2.ONE
	
	var min_size := panel.get_combined_minimum_size()
	var total_size := Vector2(maxf(424.0, min_size.x), maxf(360.0, min_size.y))
	panel.size = total_size
	var vp_size := vp.get_visible_rect().size
	panel.position = (vp_size - total_size) * 0.5
	panel.pivot_offset = panel.size * 0.5
	
	for btn in _get_menu_buttons():
		if btn:
			btn.pivot_offset = btn.size * 0.5

func _connect_signals() -> void:
	var pause_btn := get_tree().root.find_child("PauseMenu2", true, false) as Button
	if pause_btn:
		_style_pause_trigger(pause_btn, _shared_font)
		if not pause_btn.pressed.is_connected(_on_pause_button_pressed):
			pause_btn.pressed.connect(_on_pause_button_pressed)
	
	var buttons := _get_menu_buttons()
	for i in range(buttons.size()):
		var btn := buttons[i]
		if not btn.pressed.is_connected(_on_menu_button_pressed_custom):
			btn.pressed.connect(_on_menu_button_pressed_custom.bind(btn))
		if not btn.button_down.is_connected(_on_menu_button_down):
			btn.button_down.connect(_on_menu_button_down.bind(btn))
		if not btn.button_up.is_connected(_on_menu_button_up):
			btn.button_up.connect(_on_menu_button_up.bind(btn))
		if not btn.mouse_entered.is_connected(_on_menu_button_mouse_entered):
			btn.mouse_entered.connect(_on_menu_button_mouse_entered.bind(i))

func _trigger_button_action(btn: Button) -> void:
	if btn == null:
		return
	if _is_toggle_button(btn):
		_toggle_button_value(btn, 0)
		return
	match btn.name:
		"ResumeButton":
			_on_resume_button_pressed()
		"RestartButton":
			_on_restart_button_pressed()
		"MenuButton":
			_on_menu_button_pressed()

func _input(event: InputEvent) -> void:
	if not visible or _is_closing:
		if event.is_action_pressed("ui_cancel") and not get_tree().paused:
			_on_pause_button_pressed()
			_mark_input_handled()
		return
	
	if Time.get_ticks_msec() - _open_timestamp_msec < 120:
		return
	
	if event is InputEventMouseMotion:
		_mouse_moved_since_open = true
		var vp := get_viewport()
		var mpos := vp.get_mouse_position() if vp else Vector2.ZERO
		var buttons := _get_menu_buttons()
		for i in range(buttons.size()):
			if buttons[i].get_global_rect().has_point(mpos):
				_select_button_by_index(i)
				break
		return
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var vp := get_viewport()
		var mouse_pos := vp.get_mouse_position() if vp else Vector2.ZERO
		var buttons := _get_menu_buttons()
		for i in range(buttons.size()):
			if buttons[i].get_global_rect().has_point(mouse_pos):
				_mouse_moved_since_open = true
				_select_button_by_index(i)
				return
		return
	
	if event.is_action_pressed("ui_cancel"):
		_on_resume_button_pressed()
		_mark_input_handled()
		return
	
	var buttons := _get_menu_buttons()
	if buttons.is_empty():
		return
	
	var current_idx := 0
	for i in range(buttons.size()):
		if buttons[i].has_focus():
			current_idx = i
			break
	
	if event.is_action_pressed("ui_down"):
		_select_button_by_index((current_idx + 1) % buttons.size())
		_mark_input_handled()
	elif event.is_action_pressed("ui_up"):
		_select_button_by_index((current_idx - 1 + buttons.size()) % buttons.size())
		_mark_input_handled()
	elif event.is_action_pressed("ui_left"):
		if _is_toggle_button(buttons[current_idx]):
			_toggle_button_value(buttons[current_idx], -1)
			_mark_input_handled()
	elif event.is_action_pressed("ui_right"):
		if _is_toggle_button(buttons[current_idx]):
			_toggle_button_value(buttons[current_idx], 1)
			_mark_input_handled()
	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		_style_pixel_button(buttons[current_idx], true, true, _shared_font)
		_trigger_button_action(buttons[current_idx])
		_mark_input_handled()

func _on_pause_button_pressed() -> void:
	if visible and not _is_closing:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_is_closing = false
	_mouse_moved_since_open = false
	_open_timestamp_msec = Time.get_ticks_msec()
	_set_transient_hud_paused(true)
	_ensure_ui_nodes()
	if overlay != null and is_instance_valid(overlay):
		overlay.modulate = Color.WHITE
	if panel != null and is_instance_valid(panel):
		panel.modulate = Color.WHITE
		panel.scale = Vector2.ONE
	_refresh_all_labels()
	_center_panel()
	show()
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = true
	_animate_open()
	_select_button_by_index(0)

func _on_resume_button_pressed() -> void:
	if not visible or _is_closing:
		return
	_is_closing = true
	_set_transient_hud_paused(false)
	get_tree().paused = false
	_animate_close()

func _find_board_to_reset() -> Node:
	var root := get_tree().root
	if not root:
		return null
	var named_board := root.find_child("Board2D_1", true, false)
	if named_board and named_board.has_method("reset_for_new_round"):
		return named_board
	return _find_node_with_method(root, "reset_for_new_round")

func _find_node_with_method(node: Node, method_name: String) -> Node:
	if node != self and node.has_method(method_name):
		return node
	for child in node.get_children():
		var found := _find_node_with_method(child, method_name)
		if found:
			return found
	return null

func _on_restart_button_pressed() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_is_closing = false
	_saved_modulates.clear()
	_set_transient_hud_paused(false)
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	hide()
	
	var gm: Node = get_node_or_null("/root/Gamemanager")
	if gm != null and is_instance_valid(gm) and gm.has_method("reset_game"):
		gm.reset_game()
	
	if tree != null and tree.current_scene != null:
		tree.reload_current_scene()

func _on_menu_button_pressed_custom(btn: Button) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	if Time.get_ticks_msec() - _open_timestamp_msec < 120:
		return
	var buttons: Array[Button] = _get_menu_buttons()
	var idx: int = buttons.find(btn)
	if idx != -1:
		_mouse_moved_since_open = true
		_select_button_by_index(idx)
	_trigger_button_action(btn)


func _animate_open() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_center_panel()
	if panel:
		panel.scale = Vector2(0.94, 0.94)
		panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if overlay:
		overlay.modulate = Color(1.0, 1.0, 1.0, 1.0)
	
	_tween = create_tween()
	if panel:
		_tween.tween_property(panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _animate_close() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_center_panel()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if overlay:
		_tween.tween_property(overlay, "modulate:a", 0.0, 0.12)
	if panel:
		_tween.tween_property(panel, "modulate:a", 0.0, 0.12)
		_tween.tween_property(panel, "scale", Vector2(0.85, 0.85), 0.12)
	_tween.chain().tween_callback(func():
		_is_closing = false
		hide()
	)

func _on_pause_menu_2_pressed() -> void:
	_on_pause_button_pressed()

func _get_menu_buttons() -> Array[Button]:
	var list: Array[Button] = []
	for node_name in ["ResumeButton", "MusicButton", "SfxButton", "GuideArrowsButton", "RestartButton", "MenuButton"]:
		var b := find_child(node_name, true, false) as Button
		if b and b.visible and not b.disabled:
			list.append(b)
	return list

func _is_toggle_button(btn: Button) -> bool:
	if btn == null:
		return false
	return btn.name in ["MusicButton", "SfxButton", "GuideArrowsButton"]

func _get_toggle_state(btn: Button) -> bool:
	if btn == null:
		return false
	var am := get_node_or_null("/root/AudioManager")
	match btn.name:
		"MusicButton":
			var bus := AudioServer.get_bus_index("Music")
			if bus != -1:
				return not AudioServer.is_bus_mute(bus)
			if am and "music_muted" in am:
				return not bool(am.music_muted)
			return true
		"SfxButton":
			var bus := AudioServer.get_bus_index("SFX")
			if bus != -1:
				return not AudioServer.is_bus_mute(bus)
			if am and "sfx_muted" in am:
				return not bool(am.sfx_muted)
			return true
		"GuideArrowsButton":
			return bool(Global.get("show_guide_arrows"))
	return false

func _set_toggle_state(btn: Button, enabled: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	match btn.name:
		"MusicButton":
			var bus: int = AudioServer.get_bus_index("Music")
			if bus != -1:
				AudioServer.set_bus_mute(bus, not enabled)
			if am != null and is_instance_valid(am):
				if "music_muted" in am:
					am.music_muted = not enabled
				if am.has_method("set_music_enabled"):
					am.set_music_enabled(enabled)
		"SfxButton":
			var bus_sfx: int = AudioServer.get_bus_index("SFX")
			if bus_sfx != -1:
				AudioServer.set_bus_mute(bus_sfx, not enabled)
			if am != null and is_instance_valid(am):
				if "sfx_muted" in am:
					am.sfx_muted = not enabled
				if am.has_method("set_sfx_enabled"):
					am.set_sfx_enabled(enabled)
		"GuideArrowsButton":
			if Global != null:
				if Global.has_method("set_guide_arrows"):
					Global.set_guide_arrows(enabled)
				else:
					Global.set("show_guide_arrows", enabled)
	_refresh_all_labels()

func _toggle_button_value(btn: Button, step_dir: int = 0) -> void:
	if not _is_toggle_button(btn):
		return
	var current := _get_toggle_state(btn)
	var next_val := not current if step_dir == 0 else (step_dir > 0)
	_set_toggle_state(btn, next_val)
	btn.pivot_offset = btn.size * 0.5
	var tw := btn.create_tween().set_parallel(true)
	tw.tween_property(btn, "modulate", COLOR_AUDIO_FLASH, 0.08)
	tw.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.08)
	tw.chain().set_parallel(true)
	tw.tween_property(btn, "modulate", Color.WHITE, 0.14)
	tw.tween_property(btn, "scale", Vector2(1.02, 1.02), 0.14)

func _style_pixel_button(btn: Button, is_focused: bool, is_pressed: bool, shared_font: Font) -> void:
	if btn == null:
		return
	
	btn.theme = null
	btn.visible = true
	btn.disabled = false
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_ALL
	btn.modulate = Color.WHITE
	btn.self_modulate = Color.WHITE
	btn.custom_minimum_size = Vector2(360, 50)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	if shared_font:
		btn.add_theme_font_override("font", shared_font)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_constant_override("outline_size", 0)
	btn.add_theme_constant_override("shadow_offset_x", 0)
	btn.add_theme_constant_override("shadow_offset_y", 0)
	
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(3)
	sb.set_border_width_all(2)
	
	if is_focused:
		sb.bg_color = Color("#ffd400")
		sb.border_color = Color("#fff3a1")
		sb.border_width_bottom = 0 if is_pressed else 3
		sb.shadow_color = Color("#8a6d00")
		sb.shadow_offset = Vector2(0, 0 if is_pressed else 3)
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.content_margin_top = 15 if is_pressed else 12
		sb.content_margin_bottom = 9 if is_pressed else 12
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("focus", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_color_override("font_color", COLOR_DARK_TEXT)
		btn.add_theme_color_override("font_hover_color", COLOR_DARK_TEXT)
		btn.add_theme_color_override("font_focus_color", COLOR_DARK_TEXT)
		btn.add_theme_color_override("font_pressed_color", COLOR_DARK_TEXT)
	else:
		sb.bg_color = Color("#1e2230")
		sb.border_color = Color("#4a526d")
		sb.border_width_bottom = 0 if is_pressed else 3
		sb.shadow_color = Color("#0c0e14")
		sb.shadow_offset = Vector2(0, 0 if is_pressed else 2)
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.content_margin_top = 15 if is_pressed else 12
		sb.content_margin_bottom = 9 if is_pressed else 12
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("focus", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		
		if _is_toggle_button(btn):
			var is_on := _get_toggle_state(btn)
			var val_color := Color("#39ff14") if is_on else Color("#8a92a6")
			btn.add_theme_color_override("font_color", val_color)
			btn.add_theme_color_override("font_hover_color", val_color)
			btn.add_theme_color_override("font_focus_color", val_color)
			btn.add_theme_color_override("font_pressed_color", val_color)
		else:
			btn.add_theme_color_override("font_color", Color("#ffffff"))
			btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
			btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
			btn.add_theme_color_override("font_pressed_color", Color("#ffffff"))

func _refresh_all_labels() -> void:
	var buttons := _get_menu_buttons()
	var focused_btn: Button = null
	for b in buttons:
		if b.has_focus():
			focused_btn = b
			break
	
	for b in buttons:
		var base_label := ""
		match b.name:
			"ResumeButton":
				base_label = "RESUME"
			"MusicButton":
				base_label = "MUSIC: ON" if _get_toggle_state(b) else "MUSIC: OFF"
			"SfxButton":
				base_label = "SFX: ON" if _get_toggle_state(b) else "SFX: OFF"
			"GuideArrowsButton":
				base_label = "GUIDE ARROWS: ON" if _get_toggle_state(b) else "GUIDE ARROWS: OFF"
			"RestartButton":
				base_label = "RESTART"
			"MenuButton":
				base_label = "MAIN MENU"
		
		var is_act := (b == focused_btn)
		b.text = "> %s <" % base_label if is_act else base_label
		_style_pixel_button(b, is_act, false, _shared_font)

func _select_button_by_index(idx: int) -> void:
	var buttons := _get_menu_buttons()
	if buttons.is_empty():
		return
	var wrapped := wrapi(idx, 0, buttons.size())
	var selected := buttons[wrapped]
	for i in range(buttons.size()):
		var b := buttons[i]
		var active := (i == wrapped)
		var base_label := _strip_arrows(b.text)
		b.text = "> %s <" % base_label if active else base_label
		_style_pixel_button(b, active, false, _shared_font)
		b.pivot_offset = b.size * 0.5
		var target_scale := Vector2(1.03, 1.03) if active else Vector2.ONE
		var tw := b.create_tween()
		tw.tween_property(b, "scale", target_scale, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if selected.has_focus() == false:
		selected.grab_focus()

func _strip_arrows(raw: String) -> String:
	var t := raw.strip_edges()
	if t.begins_with(">"):
		t = t.substr(1).strip_edges()
	if t.ends_with("<"):
		t = t.substr(0, t.length() - 1).strip_edges()
	return t

func _on_menu_button_mouse_entered(index: int) -> void:
	if not _mouse_moved_since_open:
		return
	_select_button_by_index(index)

func _on_menu_button_down(btn: Button) -> void:
	if not _mouse_moved_since_open:
		return
	var buttons := _get_menu_buttons()
	var idx := buttons.find(btn)
	if idx != -1:
		_select_button_by_index(idx)
	_style_pixel_button(btn, true, true, _shared_font)

func _on_menu_button_up(btn: Button) -> void:
	if not is_instance_valid(btn):
		return
	_style_pixel_button(btn, btn.has_focus(), false, _shared_font)

func _set_transient_hud_paused(paused_active: bool) -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	var score_ui := scene.find_child("ScoreInterface", true, false)
	if score_ui and score_ui.has_method("set_pause_hud_state"):
		score_ui.set_pause_hud_state(paused_active)

func _on_menu_button_pressed() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_is_closing = false
	_saved_modulates.clear()
	_set_transient_hud_paused(false)
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	hide()
	
	var gm: Node = get_node_or_null("/root/Gamemanager")
	if gm != null and is_instance_valid(gm) and gm.has_method("request_return_to_menu"):
		gm.request_return_to_menu()
		return
	
	if tree != null:
		tree.change_scene_to_file("res://MainMenu.tscn")

func _set_external_guide_arrows_visible(show_external: bool) -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	for node in scene.find_children("*", "CanvasItem", true, false):
		if node == null or not is_instance_valid(node):
			continue
		if is_ancestor_of(node) or node == self:
			continue
		var n_lower := String(node.name).to_lower()
		if "guide_arrow" in n_lower or "guidearrow" in n_lower or "arrows_toggle" in n_lower or "arrow_toggle" in n_lower:
			node.visible = show_external
		elif node is Label and (node as Label).text.strip_edges().to_upper().begins_with("GUIDE ARROWS"):
			node.visible = show_external
			var parent_ctrl := node.get_parent() as Control
			if parent_ctrl and parent_ctrl != scene and not is_ancestor_of(parent_ctrl):
				if parent_ctrl is HBoxContainer or parent_ctrl is VBoxContainer:
					parent_ctrl.visible = show_external

var _blur_material: ShaderMaterial = null

func _get_blur_material() -> ShaderMaterial:
	if _blur_material == null:
		var sh := Shader.new()
		sh.code = BLUR_SHADER
		_blur_material = ShaderMaterial.new()
		_blur_material.shader = sh
	return _blur_material
