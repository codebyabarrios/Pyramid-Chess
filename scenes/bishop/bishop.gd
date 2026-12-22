extends Node2D

const TILE_SIZE: float = 64.0

var grid_position: Vector2i = Vector2i.ZERO
var is_white: bool = true
var direction: int = 1
var type_piece: String = "bishop"
var health: int = 3

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	health = 3
	add_to_group("chess_pieces")
	sync_grid_position()

func sync_grid_position() -> void:
	var half_tile: float = TILE_SIZE * 0.5
	var grid_real_pos: Vector2 = position - Vector2(half_tile, half_tile)
	grid_position = Vector2i(
		int(round(grid_real_pos.x / TILE_SIZE)),
		int(round(grid_real_pos.y / TILE_SIZE))
	)

func set_side(white: bool, texture_path: String) -> void:
	is_white = white
	if sprite == null:
		sprite = get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null or texture_path.is_empty():
		return
	var loaded: Resource = load(texture_path)
	if loaded is Texture2D:
		sprite.texture = loaded

func _exit_tree() -> void:
	pass
