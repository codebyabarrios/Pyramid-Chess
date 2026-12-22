extends Control

var scroll_offset: float = 0.0
var scroll_speed: float = 35.0
const TILE_SIZE: int = 64
const START_POS_1: float = 160.0
const START_POS_2: float = 288.0

func _ready() -> void:
	size = Vector2(512, 512)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_as_relative = false
	z_index = 50
	position = Vector2.ZERO
	scale = Vector2.ONE

	_connect_global_signals()
	_sync_from_global()
	call_deferred("_poner_al_frente")

func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_VISIBILITY_CHANGED:
		_connect_global_signals()
		_sync_from_global()

func _connect_global_signals() -> void:
	if Global == null:
		return
	if Global.has_signal("guide_arrows_changed") and not Global.guide_arrows_changed.is_connected(_on_guide_arrows_changed):
		Global.guide_arrows_changed.connect(_on_guide_arrows_changed)

func _sync_from_global() -> void:
	_set_guide_arrows_enabled(_is_guide_arrows_enabled())

func _is_guide_arrows_enabled() -> bool:
	if Global == null:
		return false
	if "show_guide_arrows" in Global:
		return bool(Global.show_guide_arrows)
	var val: Variant = Global.get("show_guide_arrows")
	return bool(val) if val != null else false

func _on_guide_arrows_changed(enabled: bool) -> void:
	_set_guide_arrows_enabled(enabled)

func _set_guide_arrows_enabled(enabled: bool) -> void:
	visible = enabled
	modulate = Color(1.0, 1.0, 1.0, 1.0) if enabled else Color(1.0, 1.0, 1.0, 0.0)
	set_process(true)
	if enabled:
		call_deferred("_poner_al_frente")
	queue_redraw()

func _poner_al_frente() -> void:
	var parent_node: Node = get_parent()
	if parent_node != null and is_instance_valid(parent_node):
		parent_node.move_child(self, -1)

func _process(delta: float) -> void:
	var enabled: bool = _is_guide_arrows_enabled()
	if visible != enabled:
		_set_guide_arrows_enabled(enabled)
	if not enabled:
		return

	var tree: SceneTree = get_tree()
	if tree != null and tree.paused:
		return

	scroll_offset += scroll_speed * delta
	queue_redraw()

func _draw() -> void:
	if not _is_guide_arrows_enabled():
		return
	
	var thickness: float = 3.0
	var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.35)
	var shadow_offset: Vector2 = Vector2(1.0, 2.0)
	
	for y in range(8):
		var direction: int = -1 if (y % 2 != 0) else 1
		var row_color: Color = Color(1.0, 0.6, 0.2, 0.45) if direction == 1 else Color(0.2, 0.8, 1.0, 0.45)
		var y_center: float = (float(y) * float(TILE_SIZE)) + (float(TILE_SIZE) * 0.5)
		
		var x_arrow_1: float = wrapf(START_POS_1 + (scroll_offset * float(direction)), -32.0, 544.0)
		var x_arrow_2: float = wrapf(START_POS_2 + (scroll_offset * float(direction)), -32.0, 544.0)
		
		_dibujar_flecha(Vector2(x_arrow_1, y_center), direction, row_color, thickness, shadow_color, shadow_offset)
		_dibujar_flecha(Vector2(x_arrow_2, y_center), direction, row_color, thickness, shadow_color, shadow_offset)

func _dibujar_flecha(center: Vector2, direction: int, color: Color, thickness: float, shadow_color: Color, shadow_offset: Vector2) -> void:
	var shadow_points := PackedVector2Array()
	var main_points := PackedVector2Array()
	var dir_sign: float = 1.0 if direction == 1 else -1.0
	
	var p_tail_top: Vector2 = center + Vector2(-8.0 * dir_sign, -12.0)
	var p_tip: Vector2 = center + Vector2(8.0 * dir_sign, 0.0)
	var p_tail_bot: Vector2 = center + Vector2(-8.0 * dir_sign, 12.0)
	
	shadow_points.push_back(p_tail_top + shadow_offset)
	shadow_points.push_back(p_tip + shadow_offset)
	shadow_points.push_back(p_tail_bot + shadow_offset)
	
	main_points.push_back(p_tail_top)
	main_points.push_back(p_tip)
	main_points.push_back(p_tail_bot)
	
	draw_polyline(shadow_points, shadow_color, thickness + 1.0, false)
	draw_polyline(main_points, color, thickness, false)
