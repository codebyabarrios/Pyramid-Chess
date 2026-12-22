extends Node2D

@onready var container: SubViewportContainer = $CanvasLayer2/HBoxContainer/SubViewportContainer
@onready var viewport: SubViewport = $CanvasLayer2/HBoxContainer/SubViewportContainer/SubViewport

func _ready():
	_set_game_active(false)
	
	if container != null:
		container.stretch = false
	
	var root: Window = get_tree().root if get_tree() != null else null
	if root != null and not root.size_changed.is_connected(_on_window_resized):
		root.size_changed.connect(_on_window_resized)
	
	_on_window_resized()
	
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var timer: SceneTreeTimer = tree.create_timer(0.1)
	if timer != null:
		await timer.timeout
	
	if not is_inside_tree():
		return
	_set_game_active(true)

func _on_window_resized():
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	await tree.process_frame 
	
	if not is_inside_tree() or container == null or viewport == null:
		return
	
	var new_size: Vector2i = Vector2i(container.size)
	if new_size.x > 0 and new_size.y > 0:
		viewport.size = new_size

func _set_game_active(active: bool) -> void:
	if Gamemanager == null:
		return
	if Gamemanager.has_method("set_game_active"):
		Gamemanager.call("set_game_active", active)
		return
	Gamemanager.active_game = active
