extends Node2D

@onready var game_manager_node: Node = get_node("/root/Gamemanager")

var my_lantern: PointLight2D = null
var is_frozen: bool = false
var grid_position: Vector2i = Vector2i.ZERO
var is_white: bool = true
var direction: int = 1
var is_player_one: bool = true
var is_riding_rank: bool = false
var auto_movement_timer: float = 0.0

var input_buffer_timer: float = 0.0
const INPUT_BUFFER_DELAY: float = 0.08
var buffered_move_direction: Vector2 = Vector2.ZERO
var is_waiting_for_input: bool = false

const TILE_SIZE: int = 64
var initial_position_d1: Vector2 = Vector2((3 * TILE_SIZE) + (TILE_SIZE / 2), (7 * TILE_SIZE) + (TILE_SIZE / 2))
var initial_position_e1: Vector2 = Vector2((4 * TILE_SIZE) + (TILE_SIZE / 2), (7 * TILE_SIZE) + (TILE_SIZE / 2))

static var cont_same_color: int = 0
const STEP_DELAY: float = 0.75
const FLOATING_TEXT_SCENE: PackedScene = preload("res://FloatingText.tscn")

@export_enum("White", "Black") var my_color: String = "White"

var previous_move_position: Vector2 = Vector2.ZERO
var has_captured_this_turn: bool = false
var has_finished: bool = false

var _broken_heart_texture: Texture2D = null
var _critical_pulse_tween: Tween = null

const P1_ACCENT_COLOR: Color = Color("#38bdf8")
const P2_ACCENT_COLOR: Color = Color("#fb7185")

var _stun_indicator_label: Label = null
var _stun_blink_timer: float = 0.0
var _lantern_strength: float = 0.0
var _last_collided_piece_id: int = -1
var _collision_guard_timer: float = 0.0

func _ready() -> void:
	if has_node("Area2D") and not $Area2D.area_entered.is_connected(_on_area_entered):
		$Area2D.area_entered.connect(_on_area_entered)
	add_to_group("players")
	_setup_stun_indicator()
	
	if Global.is_dark_mode_active:
		my_lantern = PointLight2D.new()
		my_lantern.name = "TorchLight"
		my_lantern.energy = 1.35
		my_lantern.blend_mode = Light2D.BLEND_MODE_ADD
		
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color(1.0, 0.90, 0.35, 1.0),
			Color(1.0, 0.55, 0.10, 0.75),
			Color(0.85, 0.20, 0.05, 0.25),
			Color(0.0, 0.0, 0.0, 0.0)
		])
		grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
		
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 256
		tex.height = 256
		
		my_lantern.texture = tex
		my_lantern.z_index = 5
		add_child(my_lantern)
		my_lantern.enabled = false

func set_side(white: bool, texture_path: String = "") -> void:
	is_white = white
	is_player_one = !white
	var path_to_use: String = texture_path
	if path_to_use == "":
		var set_key: String = String(Global.current_set_name).strip_edges().to_lower()
		var active_set: Dictionary = Global.piece_sets[set_key] if Global.piece_sets.has(set_key) else Global.piece_sets["comun"]
		var rider_key: String = "white_rider" if white else "black_rider"
		if active_set.has(rider_key):
			path_to_use = active_set[rider_key]
	if path_to_use != "" and ResourceLoader.exists(path_to_use) and has_node("Sprite2D"):
		$Sprite2D.texture = load(path_to_use)
	_setup_stun_indicator()

func _get_rank_dir_for_row(row_y: int, board_node: Node) -> int:
	if row_y == 0:
		return 0
	if board_node and board_node.has_method("get_rank_direction"):
		var dir_from_board: int = board_node.get_rank_direction(row_y)
		if dir_from_board != 0:
			return 1 if dir_from_board > 0 else -1
	return -1 if (row_y % 2 != 0) else 1

func _snap_to_tile(pos: Vector2) -> Vector2:
	var gx: int = clampi(int(floor(pos.x / TILE_SIZE)), 0, 7)
	var gy: int = clampi(int(floor(pos.y / TILE_SIZE)), 0, 7)
	return Vector2((float(gx) + 0.5) * TILE_SIZE, (float(gy) + 0.5) * TILE_SIZE)

func _process(delta: float) -> void:
	_update_stun_indicator(delta)

	if _collision_guard_timer > 0.0:
		_collision_guard_timer = maxf(0.0, _collision_guard_timer - delta)
		if _collision_guard_timer == 0.0:
			_last_collided_piece_id = -1
	
	if my_lantern:
		var dark_mode_on: bool = Global.is_dark_mode_active and Gamemanager.active_game and not Gamemanager.is_game_over_triggered
		var target_strength: float = 0.0
		if dark_mode_on:
			var gm_darkness: Node = Gamemanager.get("current_darkness")
			if gm_darkness != null and is_instance_valid(gm_darkness) and "color" in gm_darkness:
				var c: Color = gm_darkness.color
				var lum: float = clampf((c.r + c.g + c.b) / 3.0, 0.0, 1.0)
				target_strength = clampf(1.0 - lum, 0.0, 1.0)
			elif Gamemanager.is_board_dark:
				target_strength = 1.0
		
		_lantern_strength = move_toward(_lantern_strength, target_strength, delta * 0.65)
		my_lantern.enabled = _lantern_strength > 0.02
		if my_lantern.enabled:
			var time_ms: int = Time.get_ticks_msec()
			var flicker: float = (sin(time_ms * 0.012) * 0.06) + (cos(time_ms * 0.023) * 0.03)
			my_lantern.energy = (1.35 + flicker) * _lantern_strength
			my_lantern.texture_scale = 1.0 + (flicker * 0.35)
	
	if get_tree().paused or not Gamemanager.active_game or Gamemanager.is_game_over_triggered or has_finished or is_frozen:
		buffered_move_direction = Vector2.ZERO
		is_waiting_for_input = false
		return
	
	var rider_color: String = "white" if is_white else "black"
	Gamemanager.apply_idle_drain(rider_color, delta)
	
	if is_riding_rank and direction != 0 and Gamemanager.active_game and not Gamemanager.is_game_over_triggered:
		if Gamemanager.has_method("notify_rider_moved"):
			Gamemanager.notify_rider_moved(rider_color)
	
	if not Gamemanager.can_rider_move(rider_color):
		buffered_move_direction = Vector2.ZERO
		is_waiting_for_input = false
		return
	
	var key_pressed_this_frame: bool = false
	
	if is_player_one:
		if Input.is_action_just_pressed("p1_right"): buffered_move_direction.x = 1; key_pressed_this_frame = true
		if Input.is_action_just_pressed("p1_left"): buffered_move_direction.x = -1; key_pressed_this_frame = true
		if Input.is_action_just_pressed("p1_up"): buffered_move_direction.y = -1; key_pressed_this_frame = true
	else:
		if Input.is_action_just_pressed("p2_right"): buffered_move_direction.x = 1; key_pressed_this_frame = true
		if Input.is_action_just_pressed("p2_left"): buffered_move_direction.x = -1; key_pressed_this_frame = true
		if Input.is_action_just_pressed("p2_up"): buffered_move_direction.y = -1; key_pressed_this_frame = true
	
	if key_pressed_this_frame and not is_waiting_for_input:
		is_waiting_for_input = true
		input_buffer_timer = 0.0
	
	if is_waiting_for_input:
		input_buffer_timer += delta
		if input_buffer_timer >= INPUT_BUFFER_DELAY:
			is_waiting_for_input = false
			var move_dir: Vector2 = buffered_move_direction
			buffered_move_direction = Vector2.ZERO
			
			if move_dir != Vector2.ZERO:
				var board_node: Node = get_parent()
				var new_pos_x: float = position.x + (move_dir.x * TILE_SIZE)
				var new_pos_y: float = position.y + (move_dir.y * TILE_SIZE)
				
				var min_limit_x: float = 0.0
				var max_limit_x: float = float(8 * TILE_SIZE)
				var min_limit_y: float = 0.0
				var max_limit_y: float = float(8 * TILE_SIZE)
				var is_border_jump: bool = false
				
				if new_pos_x > max_limit_x:
					new_pos_x = (0.0 * TILE_SIZE) + (TILE_SIZE / 2.0)
					is_border_jump = true
				elif new_pos_x < min_limit_x:
					new_pos_x = (7.0 * TILE_SIZE) + (TILE_SIZE / 2.0)
					is_border_jump = true
				
				var allowed_movement: bool = true
				var real_target_global_pos: Vector2 = global_position + (move_dir * TILE_SIZE * global_scale.x)
				if is_border_jump:
					var local_displacement: Vector2 = Vector2(new_pos_x, new_pos_y) - position
					real_target_global_pos = global_position + (local_displacement * global_scale)
				
				if move_dir.y == 0 and move_dir.x != 0:
					if board_node:
						for child in board_node.get_children():
							if child != self and not child.is_in_group("players") and is_instance_valid(child) and not child.is_queued_for_deletion():
								if "type_piece" in child and "global_position" in child:
									if abs(child.global_position.x - real_target_global_pos.x) < (5 * global_scale.x) and abs(child.global_position.y - real_target_global_pos.y) < (5 * global_scale.y):
										if child.type_piece != "lightbulb" and child.type_piece != "portal":
											allowed_movement = false
											break
				
				var all_main_characters: Array = get_tree().get_nodes_in_group("players")
				for player in all_main_characters:
					if player != self and is_instance_valid(player):
						if abs(player.global_position.x - real_target_global_pos.x) < (5 * global_scale.x) and abs(player.global_position.y - real_target_global_pos.y) < (5 * global_scale.y):
							allowed_movement = false
							break
				
				if allowed_movement and new_pos_y > min_limit_y and new_pos_y < max_limit_y:
					Gamemanager.consume_movement_energy(rider_color)
					AudioManager.play_jump()
					
					if board_node and board_node.has_method("remove_rider_from_matrix"):
						board_node.remove_rider_from_matrix(self)
					if is_border_jump and has_node("Area2D"):
						$Area2D.monitoring = false
					
					previous_move_position = _snap_to_tile(position)
					has_captured_this_turn = false
					position.x = new_pos_x
					position.y = new_pos_y
					grid_position = Vector2i(clampi(int(position.x / TILE_SIZE), 0, 7), clampi(int(position.y / TILE_SIZE), 0, 7))
					
					if is_border_jump:
						await get_tree().physics_frame
						if is_instance_valid(self) and has_node("Area2D"):
							$Area2D.monitoring = true
					
					is_riding_rank = false
					direction = 0
					var current_grid_y: int = clampi(int(position.y / TILE_SIZE), 0, 7)
					
					if current_grid_y == 0:
						var spawn_pos: Vector2 = global_position
						if is_inside_tree():
							get_tree().create_timer(0.05).timeout.connect(func():
								if not is_instance_valid(self) or has_finished or get_tree().paused:
									return
								if not has_captured_this_turn:
									if FLOATING_TEXT_SCENE:
										var text_instance: Node = FLOATING_TEXT_SCENE.instantiate()
										if board_node and is_instance_valid(board_node):
											board_node.add_child(text_instance)
											text_instance.add_to_group("floating_texts")
											text_instance.global_position = spawn_pos
											if text_instance.has_method("start"):
												text_instance.start("Coming Back!", Color.ORANGE)
											elif "label" in text_instance and text_instance.label != null:
												text_instance.label.text = "Coming Back!"
												text_instance.label.self_modulate = Color.ORANGE
									if board_node and is_instance_valid(board_node) and board_node.has_method("remove_rider_from_matrix"):
										board_node.remove_rider_from_matrix(self)
									is_riding_rank = false
									direction = 0
									if is_white:
										position = initial_position_e1
										grid_position = Vector2i(4, 7)
										if board_node and is_instance_valid(board_node) and board_node.has_method("register_rider_in_matrix"):
											board_node.register_rider_in_matrix(self, 4, 7)
									else:
										position = initial_position_d1
										grid_position = Vector2i(3, 7)
										if board_node and is_instance_valid(board_node) and board_node.has_method("register_rider_in_matrix"):
											board_node.register_rider_in_matrix(self, 3, 7)
							)
					else:
						var has_pieces_in_rank: bool = false
						for child in get_tree().get_nodes_in_group("chess_pieces"):
							if is_instance_valid(child) and not child.is_queued_for_deletion():
								if abs(child.position.y - position.y) < 10.0:
									has_pieces_in_rank = true
									break
						
						if has_pieces_in_rank:
							is_riding_rank = true
							direction = _get_rank_dir_for_row(current_grid_y, board_node)

func _on_area_entered(touched_area: Area2D) -> void:
	if "has_finished" in self and has_finished:
		return
	if _rapid_attack_lock_timer > 0.0:
		return
	if not is_instance_valid(touched_area) or touched_area.is_queued_for_deletion():
		return
	
	if "type_piece" in touched_area:
		if touched_area.type_piece == "lightbulb":
			Gamemanager.eat_lightbulb(touched_area.is_on)
			touched_area.queue_free()
			return
		if touched_area.type_piece == "portal":
			if touched_area.has_method("trigger_teleport"):
				touched_area.trigger_teleport(self)
			return
	
	var piece: Node = touched_area.get_parent()
	if piece == null or not is_instance_valid(piece) or piece.is_queued_for_deletion():
		return
	if not ("type_piece" in piece):
		return
	if "health" in piece and piece.health <= 0:
		return
	
	var piece_id: int = piece.get_instance_id()
	if piece_id == _last_collided_piece_id and _collision_guard_timer > 0.0:
		return
	_last_collided_piece_id = piece_id
	_collision_guard_timer = 0.05
	
	var same_color: bool = false
	if "is_white" in piece:
		same_color = (piece.is_white == is_white)
	elif "color" in piece:
		same_color = (piece.color == my_color)
	
	var board_node: Node = get_parent()
	var rider_color: String = "white" if is_white else "black"
	
	if same_color:
		if has_node("Area2D"):
			$Area2D.set_deferred("monitoring", false)
		_return_to_start_square(board_node)
		Gamemanager.process_capture(piece.type_piece, true, rider_color, self)
		_enable_area_smoothly(0.05)
		return
	
	var piece_tile: Vector2 = _snap_to_tile(piece.position)
	var origin_tile: Vector2 = _snap_to_tile(position)
	if origin_tile.distance_to(piece_tile) < (TILE_SIZE * 0.4):
		if previous_move_position != Vector2.ZERO and previous_move_position.distance_to(piece_tile) >= (TILE_SIZE * 0.4):
			origin_tile = _snap_to_tile(previous_move_position)
		elif attack_origin != Vector2.ZERO and attack_origin.distance_to(piece_tile) >= (TILE_SIZE * 0.4):
			origin_tile = _snap_to_tile(attack_origin)
	
	attack_origin = origin_tile
	is_riding_rank = false
	direction = 0
	buffered_move_direction = Vector2.ZERO
	is_waiting_for_input = false
	input_buffer_timer = 0.0
	
	if has_node("Area2D"):
		$Area2D.set_deferred("monitoring", false)
	
	if piece.type_piece == "king":
		if has_node("Area2D"):
			$Area2D.set_deferred("monitorable", false)
		has_captured_this_turn = true
		_handle_piece_destruction(piece)
		return
	
	_damage_piece(piece)

func _return_to_start_square(board_node: Node) -> void:
	is_riding_rank = false
	direction = 0
	buffered_move_direction = Vector2.ZERO
	is_waiting_for_input = false
	input_buffer_timer = 0.0
	has_captured_this_turn = false
	
	if board_node and board_node.has_method("remove_rider_from_matrix"):
		board_node.remove_rider_from_matrix(self)
	
	if is_white:
		position = initial_position_e1
		grid_position = Vector2i(4, 7)
	else:
		position = initial_position_d1
		grid_position = Vector2i(3, 7)
	
	previous_move_position = position
	if board_node and board_node.has_method("register_rider_in_matrix"):
		board_node.register_rider_in_matrix(self, grid_position.x, grid_position.y)

func _damage_piece(piece: Node) -> void:
	if not is_instance_valid(piece) or piece.is_queued_for_deletion() or has_finished:
		_enable_area_smoothly(0.03)
		return
	if "health" in piece and piece.health <= 0:
		_enable_area_smoothly(0.03)
		return
	
	var board_node: Node = get_parent()
	var piece_tile: Vector2 = _snap_to_tile(piece.position)
	var return_tile: Vector2 = _snap_to_tile(attack_origin) if attack_origin != Vector2.ZERO else _snap_to_tile(previous_move_position)
	
	if return_tile == Vector2.ZERO or return_tile.distance_to(piece_tile) < (TILE_SIZE * 0.4):
		var gx: int = clampi(int(floor(piece_tile.x / TILE_SIZE)), 0, 7)
		var gy: int = clampi(int(floor(piece_tile.y / TILE_SIZE)), 0, 7)
		var step_x: int = -1 if gx > 0 else 1
		return_tile = Vector2((float(gx + step_x) + 0.5) * TILE_SIZE, (float(gy) + 0.5) * TILE_SIZE)
	
	if piece.type_piece == "king":
		piece.health = 0
		_handle_piece_destruction(piece)
		return
	
	var max_health: float = 1.0
	match piece.type_piece:
		"pawn": max_health = 1.0
		"knight", "bishop": max_health = 3.0
		"rook": max_health = 5.0
		"queen": max_health = 9.0
	
	piece.health -= 1
	AudioManager.play_slash()
	buffered_move_direction = Vector2.ZERO
	is_waiting_for_input = false
	input_buffer_timer = 0.0
	
	if piece.health > 0:
		var life_bar: Node = piece.get_node_or_null("Area2D/VisualLife")
		if life_bar != null:
			_update_life_bar(life_bar, piece.health, max_health)
		
		var ret_gy: int = clampi(int(floor(return_tile.y / TILE_SIZE)), 0, 7)
		
		if board_node and board_node.has_method("remove_rider_from_matrix"):
			board_node.remove_rider_from_matrix(self)
		
		position = return_tile
		previous_move_position = return_tile
		attack_origin = return_tile
		grid_position = Vector2i(
			clampi(int(floor(return_tile.x / TILE_SIZE)), 0, 7),
			ret_gy
		)
		is_riding_rank = false
		direction = 0
		
		if has_node("Sprite2D"):
			$Sprite2D.position = Vector2.ZERO
			$Sprite2D.scale = Vector2(1.10, 0.90)
			var tw := create_tween()
			tw.tween_property($Sprite2D, "scale", Vector2.ONE, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		
		if board_node and board_node.has_method("register_rider_in_matrix"):
			board_node.register_rider_in_matrix(self, grid_position.x, grid_position.y)
		
		if board_node and "movement_timer" in board_node:
			auto_movement_timer = board_node.movement_timer
		
		_start_rapid_attack_cooldown(board_node, ret_gy, piece, 0.06)
		return
	
	if board_node and board_node.has_method("remove_piece_from_matrix"):
		board_node.remove_piece_from_matrix(piece)
	_apply_tile_position(piece_tile, board_node, true)
	if has_node("Sprite2D"):
		$Sprite2D.position = Vector2.ZERO
	_sync_rank_movement_for_row(grid_position.y, board_node, piece)
	_handle_piece_destruction(piece)
	_enable_area_smoothly(0.03)

func _recalculate_rank_movement() -> void:
	if has_finished:
		is_riding_rank = false
		direction = 0
		return
	var current_grid_y: int = clampi(int(position.y / TILE_SIZE), 0, 7)
	if current_grid_y == 0:
		is_riding_rank = false
		direction = 0
		return
	var board_node: Node = get_parent()
	if is_riding_rank:
		direction = _get_rank_dir_for_row(current_grid_y, board_node)
		return
	var has_pieces_in_rank: bool = false
	for child in get_tree().get_nodes_in_group("chess_pieces"):
		if is_instance_valid(child) and not child.is_queued_for_deletion():
			if abs(child.position.y - position.y) < 10.0:
				has_pieces_in_rank = true
				break
	if has_pieces_in_rank:
		is_riding_rank = true
		direction = _get_rank_dir_for_row(current_grid_y, board_node)
		if board_node and "movement_timer" in board_node:
			auto_movement_timer = board_node.movement_timer
		else:
			auto_movement_timer = 0.0

func _handle_piece_destruction(piece: Node) -> void:
	if has_finished:
		return
	if not is_instance_valid(piece) or piece.is_queued_for_deletion():
		if has_node("Area2D"):
			$Area2D.set_deferred("monitoring", true)
		return
	
	var board_node: Node = get_parent()
	var rider_color: String = "white" if is_white else "black"
	var target_pos: Vector2 = _snap_to_tile(piece.position)
	var target_grid: Vector2i = Vector2i(clampi(int(target_pos.x / TILE_SIZE), 0, 7), clampi(int(target_pos.y / TILE_SIZE), 0, 7))
	
	if piece.has_node("Area2D"):
		var p_area: Area2D = piece.get_node("Area2D") as Area2D
		if p_area != null:
			p_area.set_deferred("monitoring", false)
			p_area.set_deferred("monitorable", false)
	piece.visible = false
	
	if "type_piece" in piece and piece.type_piece == "king":
		if piece.is_white != is_white:
			if piece.has_method("mark_as_captured"):
				var is_first_capture: bool = piece.mark_as_captured()
				if not is_first_capture:
					return
			position = target_pos
			previous_move_position = target_pos
			grid_position = target_grid
			has_finished = true
			is_riding_rank = false
			direction = 0
			if has_node("Area2D"):
				$Area2D.set_deferred("monitoring", false)
				$Area2D.set_deferred("monitorable", false)
			if is_white:
				Gamemanager.white_clock_active = false
			else:
				Gamemanager.black_clock_active = false
			if board_node and board_node.has_method("register_frozen_rider"):
				board_node.register_frozen_rider(self)
			if board_node and board_node.has_method("remove_rider_from_matrix"):
				board_node.remove_rider_from_matrix(self)
			Gamemanager.process_capture(piece.type_piece, false, rider_color, self)
			piece.queue_free()
			return
	
	if piece.is_white == is_white:
		_return_to_start_square(board_node)
		if has_node("Area2D"):
			$Area2D.set_deferred("monitoring", true)
		return
	
	has_captured_this_turn = true
	buffered_move_direction = Vector2.ZERO
	is_waiting_for_input = false
	input_buffer_timer = 0.0
	
	var current_grid_y: int = target_grid.y
	var inherited_dir: int = _get_rank_dir_for_row(current_grid_y, board_node)
	
	if board_node and board_node.has_method("remove_rider_from_matrix"):
		board_node.remove_rider_from_matrix(self)
	
	capture_pieces(piece, rider_color)
	position = target_pos
	grid_position = target_grid
	previous_move_position = target_pos
	
	if current_grid_y == 0:
		is_riding_rank = false
		direction = 0
	else:
		is_riding_rank = true
		direction = inherited_dir
	
	if board_node and "movement_timer" in board_node:
		auto_movement_timer = board_node.movement_timer
	else:
		auto_movement_timer = 0.0
	
	if board_node and board_node.has_method("register_rider_in_matrix"):
		board_node.register_rider_in_matrix(self, grid_position.x, grid_position.y)
	
	if has_node("Area2D"):
		$Area2D.set_deferred("monitoring", true)

func _check_capture_penalty() -> bool:
	if has_finished:
		return false
	cont_same_color += 1
	if cont_same_color >= 3:
		var board_node: Node = get_parent()
		if not board_node:
			cont_same_color = 0
			return true
		for child in board_node.get_children():
			if is_instance_valid(child) and not child.is_queued_for_deletion() and "grid_position" in child:
				if (child.grid_position.x == 3 or child.grid_position.x == 4) and child.grid_position.y == 7:
					if not ("is_player_one" in child):
						if board_node.has_method("remove_piece_from_matrix"):
							board_node.remove_piece_from_matrix(child)
						child.queue_free()
		if board_node.has_method("remove_rider_from_matrix"):
			board_node.remove_rider_from_matrix(self)
		is_riding_rank = false
		direction = 0
		buffered_move_direction = Vector2.ZERO
		is_waiting_for_input = false
		has_captured_this_turn = false
		if is_white:
			position = initial_position_e1
			grid_position = Vector2i(4, 7)
			if board_node.has_method("register_rider_in_matrix"):
				board_node.register_rider_in_matrix(self, 4, 7)
		else:
			position = initial_position_d1
			grid_position = Vector2i(3, 7)
			if board_node.has_method("register_rider_in_matrix"):
				board_node.register_rider_in_matrix(self, 3, 7)
		previous_move_position = position
		cont_same_color = 0
		return true
	return false

func teleport_to(target_pos: Vector2) -> void:
	var board_node: Node = get_parent()
	if board_node and board_node.has_method("remove_rider_from_matrix"):
		board_node.remove_rider_from_matrix(self)
	position = target_pos
	previous_move_position = position
	buffered_move_direction = Vector2.ZERO
	is_waiting_for_input = false
	input_buffer_timer = 0.0
	var new_grid_x: int = clampi(int(target_pos.x / TILE_SIZE), 0, 7)
	var new_grid_y: int = clampi(int(target_pos.y / TILE_SIZE), 0, 7)
	grid_position = Vector2i(new_grid_x, new_grid_y)
	if board_node and board_node.has_method("register_rider_in_matrix"):
		board_node.register_rider_in_matrix(self, new_grid_x, new_grid_y)
	_recalculate_rank_movement()

func capture_pieces(captured_piece: Node, rider_color_that_captures: String) -> void:
	if is_instance_valid(captured_piece):
		var same_color: bool = (captured_piece.is_white == is_white)
		Gamemanager.process_capture(captured_piece.type_piece, same_color, rider_color_that_captures)
		captured_piece.queue_free()

func _update_life_bar(life_bar: TextureProgressBar, current_health: float, max_health: float) -> void:
	var health_percentage: float = current_health / max_health
	life_bar.nine_patch_stretch = true; life_bar.custom_minimum_size = Vector2(44, 10); life_bar.size = Vector2(44, 10)
	var transparent: Color = Color(0, 0, 0, 0); var black: Color = Color("#000000")
	var gradient_resource: Gradient = Gradient.new()
	var left_color: Color = Color.from_hsv(0.0, 0.9, 0.9)
	var current_hue: float = health_percentage * 0.33
	var right_color: Color = Color.from_hsv(current_hue, 0.9, 0.9)
	gradient_resource.set_color(0, left_color); gradient_resource.set_color(1, right_color)
	var base_gradient: GradientTexture2D = GradientTexture2D.new(); base_gradient.gradient = gradient_resource
	base_gradient.width = 44; base_gradient.height = 10
	base_gradient.fill_from = Vector2(0, 0); base_gradient.fill_to = Vector2(1, 0)
	var grad_img: Image = base_gradient.get_image()
	_apply_borders_and_corners(grad_img, black, transparent)
	life_bar.texture_progress = ImageTexture.create_from_image(grad_img)
	if life_bar.texture_under == null:
		var bg_img: Image = Image.create(44, 10, false, Image.FORMAT_RGBA8)
		bg_img.fill(Color("#1a1a1a"))
		_apply_borders_and_corners(bg_img, black, transparent)
		life_bar.texture_under = ImageTexture.create_from_image(bg_img)
	life_bar.texture_over = null
	life_bar.stretch_margin_left = 0; life_bar.stretch_margin_right = 0
	life_bar.stretch_margin_top = 0; life_bar.stretch_margin_bottom = 0
	life_bar.max_value = max_health; life_bar.value = current_health
	life_bar.tint_progress = Color.WHITE; life_bar.tint_under = Color.WHITE
	life_bar.visible = true; life_bar.z_index = 10

func _apply_borders_and_corners(img: Image, black: Color, transparent: Color) -> void:
	for x in range(44):
		for y in range(10):
			if x == 0 or x == 43 or y == 0 or y == 9: img.set_pixel(x, y, black)
	img.set_pixel(0, 0, transparent); img.set_pixel(1, 0, transparent); img.set_pixel(2, 0, transparent)
	img.set_pixel(0, 1, transparent); img.set_pixel(0, 2, transparent)
	img.set_pixel(1, 1, black); img.set_pixel(2, 1, black); img.set_pixel(1, 2, black)
	img.set_pixel(43, 0, transparent); img.set_pixel(42, 0, transparent); img.set_pixel(41, 0, transparent)
	img.set_pixel(43, 1, transparent); img.set_pixel(43, 2, transparent)
	img.set_pixel(42, 1, black); img.set_pixel(41, 1, black); img.set_pixel(42, 2, black)
	img.set_pixel(0, 9, transparent); img.set_pixel(1, 9, transparent); img.set_pixel(2, 9, transparent)
	img.set_pixel(0, 8, transparent); img.set_pixel(0, 7, transparent)
	img.set_pixel(1, 8, black); img.set_pixel(2, 8, black); img.set_pixel(1, 7, black)
	img.set_pixel(43, 9, transparent); img.set_pixel(42, 9, transparent); img.set_pixel(41, 9, transparent)
	img.set_pixel(43, 8, transparent); img.set_pixel(43, 7, transparent)
	img.set_pixel(42, 8, black); img.set_pixel(41, 8, black); img.set_pixel(42, 7, black)

func _show_finish_banner() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.layer = 60
	canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(canvas)
	var vp_rect: Rect2 = get_viewport().get_visible_rect()
	var label: Label = Label.new()
	label.text = "FINISH!"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = vp_rect.position
	label.size = vp_rect.size
	var settings: LabelSettings = LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 55
	settings.font_color = Color("#ffd700")
	settings.outline_size = 8
	settings.outline_color = Color.BLACK
	label.label_settings = settings
	canvas.add_child(label)
	await get_tree().create_timer(2.5, true, false, true).timeout
	if is_instance_valid(canvas):
		canvas.queue_free()

func start_critical_pulse() -> void:
	if not has_node("Sprite2D"):
		return
	var spr: CanvasItem = $Sprite2D as CanvasItem
	stop_critical_pulse()
	
	_critical_pulse_tween = create_tween()
	_critical_pulse_tween.set_loops()
	_critical_pulse_tween.tween_property(spr, "modulate", Color(1.0, 0.5, 0.5, 1.0), 1.0)
	_critical_pulse_tween.tween_property(spr, "modulate", Color.WHITE, 1.0)

func stop_critical_pulse() -> void:
	if _critical_pulse_tween != null and _critical_pulse_tween.is_valid():
		_critical_pulse_tween.kill()
	_critical_pulse_tween = null
	if has_node("Sprite2D"):
		$Sprite2D.modulate = Color.WHITE

func _get_or_create_broken_heart_texture() -> Texture2D:
	if _broken_heart_texture != null:
		return _broken_heart_texture
	
	var size: int = 24
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	var fill_color: Color = Color(1.0, 0.15, 0.25, 1.0)
	var border_color: Color = Color(0.12, 0.02, 0.05, 1.0)
	
	for py in range(size):
		for px in range(size):
			var nx: float = (float(px) / float(size - 1)) * 2.6 - 1.3
			var ny: float = -((float(py) / float(size - 1)) * 2.6 - 1.2)
			var a: float = nx * nx + ny * ny - 1.0
			var inside: bool = (a * a * a) - (nx * nx * ny * ny * ny) <= 0.0
			
			if inside:
				var gap_x: int = 0
				if absf(nx) < 0.08:
					continue
				if nx < 0.0:
					gap_x = -1
				else:
					gap_x = 1
				
				var target_x: int = clampi(px + gap_x, 0, size - 1)
				img.set_pixel(target_x, py, fill_color)
	
	for py in range(1, size - 1):
		for px in range(1, size - 1):
			if img.get_pixel(px, py).a == 0.0:
				var near_heart: bool = (
					img.get_pixel(px - 1, py).a > 0.0
					or img.get_pixel(px + 1, py).a > 0.0
					or img.get_pixel(px, py - 1).a > 0.0
					or img.get_pixel(px, py + 1).a > 0.0
				)
				if near_heart:
					img.set_pixel(px, py, border_color)
	
	_broken_heart_texture = ImageTexture.create_from_image(img)
	return _broken_heart_texture

func spawn_broken_heart() -> void:
	var parent_board: Node = get_parent()
	if parent_board == null:
		return
	
	var broken: Sprite2D = Sprite2D.new()
	broken.texture = _get_or_create_broken_heart_texture()
	broken.global_position = global_position + Vector2(0, -28)
	broken.modulate = Color(1.0, 1.0, 1.0, 1.0)
	broken.z_index = 90
	parent_board.add_child(broken)
	
	var t: Tween = create_tween()
	t.set_parallel(true)
	t.tween_property(broken, "position:y", broken.position.y - 20.0, 0.6)
	t.tween_property(broken, "modulate:a", 0.0, 0.6)
	t.chain().tween_callback(broken.queue_free)

func get_player_identity_color() -> Color:
	return P1_ACCENT_COLOR if is_player_one else P2_ACCENT_COLOR

func _setup_stun_indicator() -> void:
	if _stun_indicator_label != null and is_instance_valid(_stun_indicator_label):
		return
	var lbl: Label = Label.new()
	lbl.name = "StunIndicator"
	lbl.text = "✦ STUN ✦"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.z_index = 60
	lbl.position = Vector2(-42, -46)
	lbl.custom_minimum_size = Vector2(84, 18)
	lbl.visible = false
	
	var settings: LabelSettings = LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 10
	settings.font_color = Color("#ff3b30")
	settings.outline_size = 3
	settings.outline_color = Color.BLACK
	lbl.label_settings = settings
	
	add_child(lbl)
	_stun_indicator_label = lbl

func _update_stun_indicator(delta: float) -> void:
	if _stun_indicator_label == null or not is_instance_valid(_stun_indicator_label):
		return
	
	var is_stunned_now: bool = false
	if Global.difficulty == "medium" and not has_finished and not is_frozen:
		is_stunned_now = Gamemanager.white_is_stunned if is_white else Gamemanager.black_is_stunned
	
	_stun_indicator_label.visible = is_stunned_now
	if not is_stunned_now:
		_stun_blink_timer = 0.0
		return
	
	_stun_blink_timer += delta * 10.0
	var blink_alpha: float = 0.35 + (0.65 * absf(sin(_stun_blink_timer)))
	var id_color: Color = get_player_identity_color()
	_stun_indicator_label.modulate = Color(1.0, 1.0, 1.0, blink_alpha)
	if _stun_indicator_label.label_settings:
		_stun_indicator_label.label_settings.outline_color = id_color.darkened(0.35)

var attack_origin_position: Vector2 = Vector2.ZERO
var _move_tween: Tween = null

func _move_to_tile_clean(target_local_pos: Vector2, save_as_origin: bool = true) -> void:
	var snapped_target: Vector2 = _snap_to_tile(target_local_pos)
	if save_as_origin:
		attack_origin_position = _snap_to_tile(position)
	previous_move_position = attack_origin_position
	
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	
	position = snapped_target
	grid_position = Vector2i(
		clampi(int(floor(snapped_target.x / TILE_SIZE)), 0, 7),
		clampi(int(floor(snapped_target.y / TILE_SIZE)), 0, 7)
	)
	
	if has_node("Sprite2D"):
		var spr: Node2D = $Sprite2D
		spr.scale = Vector2(1.12, 0.88)
		_move_tween = create_tween()
		_move_tween.tween_property(spr, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

var last_tile_position: Vector2 = Vector2.ZERO
var _return_tween: Tween = null

func _set_rider_tile(target_pos: Vector2, board_node: Node, keep_riding: bool = false) -> void:
	var snapped: Vector2 = _snap_to_tile(target_pos)
	var gx: int = clampi(int(floor(snapped.x / TILE_SIZE)), 0, 7)
	var gy: int = clampi(int(floor(snapped.y / TILE_SIZE)), 0, 7)
	
	if board_node and board_node.has_method("remove_rider_from_matrix"):
		board_node.remove_rider_from_matrix(self)
	
	var start_visual_pos: Vector2 = position
	position = snapped
	grid_position = Vector2i(gx, gy)
	previous_move_position = snapped
	last_tile_position = snapped
	
	if keep_riding and gy > 0 and gy < 7:
		is_riding_rank = true
		direction = _get_rank_dir_for_row(gy, board_node)
	else:
		is_riding_rank = false
		direction = 0
	
	if board_node and board_node.has_method("register_rider_in_matrix"):
		board_node.register_rider_in_matrix(self, gx, gy)
	
	if start_visual_pos.distance_to(snapped) > 1.0 and has_node("Sprite2D"):
		if _return_tween != null and _return_tween.is_valid():
			_return_tween.kill()
		var spr: Node2D = $Sprite2D
		spr.position = start_visual_pos - snapped
		_return_tween = create_tween()
		_return_tween.tween_property(spr, "position", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

var attack_origin: Vector2 = Vector2.ZERO
var _attack_tween: Tween = null

func _apply_tile_position(target_pos: Vector2, board_node: Node, riding: bool) -> void:
	var snapped: Vector2 = _snap_to_tile(target_pos)
	var gx: int = clampi(int(floor(snapped.x / TILE_SIZE)), 0, 7)
	var gy: int = clampi(int(floor(snapped.y / TILE_SIZE)), 0, 7)
	
	if board_node and board_node.has_method("remove_rider_from_matrix"):
		board_node.remove_rider_from_matrix(self)
	
	var prev_visual_pos: Vector2 = position
	position = snapped
	grid_position = Vector2i(gx, gy)
	previous_move_position = snapped
	attack_origin = snapped
	
	if riding and gy > 0 and gy < 7:
		is_riding_rank = true
		direction = _get_rank_dir_for_row(gy, board_node)
	else:
		is_riding_rank = false
		direction = 0
	
	if board_node and board_node.has_method("register_rider_in_matrix"):
		board_node.register_rider_in_matrix(self, gx, gy)
	
	if has_node("Sprite2D") and prev_visual_pos.distance_to(snapped) > 2.0:
		if _attack_tween != null and _attack_tween.is_valid():
			_attack_tween.kill()
		var spr: Node2D = $Sprite2D
		spr.position = prev_visual_pos - snapped
		_attack_tween = create_tween()
		_attack_tween.tween_property(spr, "position", Vector2.ZERO, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _sync_rank_movement_for_row(row_y: int, board_node: Node, ignore_piece: Node = null) -> void:
	if has_finished or is_frozen or row_y <= 0 or row_y >= 7:
		is_riding_rank = false
		direction = 0
		return
	
	var has_pieces_in_row: bool = false
	if board_node and "board" in board_node and row_y < board_node.board.size():
		for col_x in range(board_node.board[row_y].size()):
			var cell_item = board_node.board[row_y][col_x]
			if cell_item != null and cell_item != self and cell_item != ignore_piece and is_instance_valid(cell_item) and not cell_item.is_queued_for_deletion():
				if not cell_item.is_in_group("players") and "type_piece" in cell_item:
					has_pieces_in_row = true
					break
	
	if not has_pieces_in_row:
		for child in get_tree().get_nodes_in_group("chess_pieces"):
			if is_instance_valid(child) and child != ignore_piece and not child.is_queued_for_deletion():
				var child_row: int = clampi(int(floor(child.position.y / TILE_SIZE)), 0, 7)
				if child_row == row_y:
					has_pieces_in_row = true
					break
	
	if has_pieces_in_row:
		is_riding_rank = true
		direction = _get_rank_dir_for_row(row_y, board_node)
		if board_node and "movement_timer" in board_node:
			auto_movement_timer = board_node.movement_timer
	else:
		is_riding_rank = false
		direction = 0

var _rearm_tween: Tween = null

func _arm_area_after_delay(delay: float = 0.14) -> void:
	if not has_node("Area2D"):
		return
	if _rearm_tween != null and _rearm_tween.is_valid():
		_rearm_tween.kill()
	_rearm_tween = create_tween()
	_rearm_tween.tween_interval(delay)
	_rearm_tween.tween_callback(func():
		if is_instance_valid(self) and has_node("Area2D") and not has_finished:
			$Area2D.monitoring = true
	)

var _return_area_tween: Tween = null

func _find_safe_return_tile(desired_tile: Vector2, attacked_piece: Node, board_node: Node) -> Vector2:
	var snapped: Vector2 = _snap_to_tile(desired_tile)
	var gx: int = clampi(int(floor(snapped.x / TILE_SIZE)), 0, 7)
	var gy: int = clampi(int(floor(snapped.y / TILE_SIZE)), 0, 7)
	
	var is_occupied := func(cx: int, cy: int) -> bool:
		var check_pos := Vector2((float(cx) + 0.5) * TILE_SIZE, (float(cy) + 0.5) * TILE_SIZE)
		for child in get_tree().get_nodes_in_group("chess_pieces"):
			if not is_instance_valid(child) or child == attacked_piece or child.is_queued_for_deletion():
				continue
			if child.position.distance_to(check_pos) < (TILE_SIZE * 0.45):
				return true
		if board_node and "board" in board_node and cy >= 0 and cy < board_node.board.size():
			if cx >= 0 and cx < board_node.board[cy].size():
				var cell_obj = board_node.board[cy][cx]
				if cell_obj != null and cell_obj != self and cell_obj != attacked_piece and is_instance_valid(cell_obj) and not cell_obj.is_queued_for_deletion():
					if not cell_obj.is_in_group("players"):
						return true
		return false
	
	if not is_occupied.call(gx, gy):
		return snapped
	
	for offset in [1, -1, 2, -2]:
		var nx: int = wrapi(gx + offset, 0, 8)
		if not is_occupied.call(nx, gy):
			return Vector2((float(nx) + 0.5) * TILE_SIZE, (float(gy) + 0.5) * TILE_SIZE)
	
	return snapped

func _enable_area_smoothly(delay: float = 0.18) -> void:
	if not has_node("Area2D"):
		return
	$Area2D.set_deferred("monitoring", false)
	if _return_area_tween != null and _return_area_tween.is_valid():
		_return_area_tween.kill()
	_return_area_tween = create_tween()
	_return_area_tween.tween_interval(delay)
	_return_area_tween.tween_callback(func():
		if is_instance_valid(self) and has_node("Area2D") and not has_finished:
			$Area2D.monitoring = true
	)

var _rapid_attack_lock_timer: float = 0.0
var _rapid_attack_tween: Tween = null
const RAPID_ATTACK_COOLDOWN: float = 0.40

func _start_rapid_attack_cooldown(board_node: Node, return_row_y: int, piece: Node, duration: float = RAPID_ATTACK_COOLDOWN) -> void:
	_rapid_attack_lock_timer = duration
	is_riding_rank = false
	direction = 0
	
	if has_node("Area2D"):
		$Area2D.set_deferred("monitoring", false)
	
	if _rapid_attack_tween != null and _rapid_attack_tween.is_valid():
		_rapid_attack_tween.kill()
	
	_rapid_attack_tween = create_tween()
	_rapid_attack_tween.tween_interval(duration)
	_rapid_attack_tween.tween_callback(func():
		if not is_instance_valid(self) or has_finished:
			return
		_rapid_attack_lock_timer = 0.0
		if has_node("Area2D"):
			$Area2D.monitoring = true
		var cur_row: int = clampi(int(floor(position.y / TILE_SIZE)), 0, 7)
		if cur_row == return_row_y:
			_sync_rank_movement_for_row(cur_row, board_node, piece)
	)

func make_hit_flash_box(bg_col: Color, border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(6)
	return sb
