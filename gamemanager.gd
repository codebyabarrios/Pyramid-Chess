extends Node

var white_points: float = 1.0
var black_points: float = 1.0
var white_health: int = 3
var black_health: int = 3

var max_energy: float = 100.0
var white_energy: float = 100.0
var black_energy: float = 100.0

var white_is_frenzy: bool = false
var black_is_frenzy: bool = false
var frenzy_duration: float = 10.0
var white_frenzy_timer: float = 0.0
var black_frenzy_timer: float = 0.0

var white_is_stunned: bool = false
var black_is_stunned: bool = false
var stun_duration: float = 2.0
var white_stun_timer: float = 0.0
var black_stun_timer: float = 0.0

var tiempo_inicial_seleccionado: float = 180.0
var incremento_seleccionado: float = 0.0

var active_game: bool = false
var current_board: int = 1
const MAX_BOARDS: int = 3

var _tiempo_real_blancas: float = 180.0
var _tiempo_real_negras: float = 180.0

var white_is_moving: bool = false
var black_is_moving: bool = false
var _white_move_grace_timer: float = 0.0
var _black_move_grace_timer: float = 0.0

const MOVE_ACTIVE_GRACE: float = 0.25
const DARK_MODULATE_COLOR := Color(0.0, 0.0, 0.0, 1.0)

var white_time_left: float:
	get: return _tiempo_real_blancas
	set(_val): pass

var black_time_left: float:
	get: return _tiempo_real_negras
	set(_val): pass

var white_clock_active: bool = true
var black_clock_active: bool = true

var kings_captured_this_round: int = 0
var is_changing_board: bool = false
var is_game_over_triggered: bool = false

var total_points_p1: float = 0.0
var total_points_p2: float = 0.0
var rounds_won_p1: int = 0
var rounds_won_p2: int = 0
var best_time_p1: float = 0.0
var best_time_p2: float = 0.0

var captures_p1: int = 0
var captures_p2: int = 0
var best_op_p1: String = ""
var best_op_p2: String = ""
var _best_op_score_p1: float = -1.0
var _best_op_score_p2: float = -1.0

var _timer_acumulador: float = 0.0
var _training_music_started: bool = false
var _dark_mode_setup_done: bool = false

var current_darkness: CanvasModulate = null
var is_board_dark: bool = false
var dark_event_timer: float = 0.0
var hard_bulbs_spawned: int = 0
var next_event_threshold: float = 0.0

const PERIODIC_BLACKOUT_INTERVAL: float = 28.0
var periodic_dark_timer: float = 0.0
const LIGHT_TRANSITION_DURATION: float = 3.2
const INITIAL_DARKOUT_DELAY: float = 3.5
var initial_darkout_timer: float = 0.0
var _initial_darkout_started: bool = false

const HARD_SURVIVAL_CONFIG: Dictionary = {
	"idle_drain_per_sec": 4.0, 
	"move_drain_per_sec": 12.0,  
	"move_step_cost": 2.5,   
	"stun_recovery_ratio": 1.0,  
	"capture_energy_by_piece": {
		"pawn": 12.0,
		"knight": 24.0,
		"bishop": 28.0,
		"rook": 44.0,
		"queen": 75.0,
	},
}

func _ready() -> void:
	if get_parent() != get_tree().root:
		queue_free()
		return
	for child in get_children():
		if child is Timer:
			child.queue_free()
	_reset_energy_by_difficulty()

func _reset_round_stats() -> void:
	captures_p1 = 0
	captures_p2 = 0
	best_op_p1 = ""
	best_op_p2 = ""
	_best_op_score_p1 = -1.0
	_best_op_score_p2 = -1.0

func _record_capture_stat(rider_color: String, op_text: String, op_score: float) -> void:
	if rider_color == "white":
		captures_p1 += 1
		if op_text != "" and op_score >= _best_op_score_p1:
			_best_op_score_p1 = op_score
			best_op_p1 = op_text
	else:
		captures_p2 += 1
		if op_text != "" and op_score >= _best_op_score_p2:
			_best_op_score_p2 = op_score
			best_op_p2 = op_text

func _get_main_board() -> Node:
	var main_scene = get_tree().current_scene
	if not main_scene:
		return null
	var board = main_scene.get_node_or_null("Board2D_1")
	if board == null:
		board = main_scene.find_child("Board2D_*", true, false)
	return board

func _disable_all_boards_processing() -> void:
	var board = _get_main_board()
	if board:
		board.process_mode = Node.PROCESS_MODE_DISABLED

func _record_round_stats() -> void:
	if white_points > black_points:
		rounds_won_p1 += 1
	elif black_points > white_points:
		rounds_won_p2 += 1
	else:
		if _tiempo_real_blancas > _tiempo_real_negras:
			rounds_won_p1 += 1
		elif _tiempo_real_negras > _tiempo_real_blancas:
			rounds_won_p2 += 1
	
	if _tiempo_real_blancas > best_time_p1:
		best_time_p1 = _tiempo_real_blancas
	if _tiempo_real_negras > best_time_p2:
		best_time_p2 = _tiempo_real_negras
	
	total_points_p1 += white_points
	total_points_p2 += black_points

func process_capture(piece_type: String, same_color: bool, rider_color: String, _rider_node: Node2D = null):
	if rider_color == "white":
		_tiempo_real_blancas += incremento_seleccionado
	else:
		_tiempo_real_negras += incremento_seleccionado
	
	var old_points: float = white_points if rider_color == "white" else black_points
	var current_points: float = old_points
	var text_to_display: String = ""
	var visual_color: Color = Color("#ffffff")
	var energy_gain: float = 0.0
	var floating_gain_text: String = ""
	
	match piece_type:
		"pawn":
			energy_gain = 10.0
			if not same_color:
				current_points += 1
				text_to_display = "+1"
				visual_color = Color("#00ff00")
			else:
				current_points -= 1
				text_to_display = "-1"
				visual_color = Color("#ff4d4d")
		"knight":
			energy_gain = 20.0
			if not same_color:
				current_points *= 2
				text_to_display = "x2"
				visual_color = Color("#00ffff")
			else:
				current_points /= 2
				text_to_display = "÷2"
				visual_color = Color("#ff4d4d")
		"bishop":
			energy_gain = 30.0
			if not same_color:
				current_points *= 3
				text_to_display = "x3"
				visual_color = Color("#e2925b")
			else:
				current_points /= 3
				text_to_display = "÷3"
				visual_color = Color("#ff4d4d")
		"rook":
			energy_gain = 40.0
			if not same_color:
				current_points = pow(current_points, 2)
				text_to_display = "X²"
				visual_color = Color("#ffd700")
			else:
				current_points = sqrt(max(current_points, 0.0))
				text_to_display = "√"
				visual_color = Color("#ff00ff")
		"queen":
			energy_gain = 50.0
			if not same_color:
				current_points = pow(current_points, 3)
				text_to_display = "X³"
				visual_color = Color("#ffd700")
			else:
				current_points = pow(max(current_points, 0.0), 1.0 / 3.0)
				text_to_display = "³√"
				visual_color = Color("#ff00ff")
		"king":
			if not same_color:
				if is_changing_board or is_game_over_triggered:
					return
				current_points += 100
				text_to_display = "FINISH!"
				visual_color = Color("#ffd700")
				floating_gain_text = "+100 PTS"
				if rider_color == "white":
					white_points = current_points
					white_clock_active = false
				else:
					black_points = current_points
					black_clock_active = false
				
				_record_capture_stat(rider_color, text_to_display, current_points - old_points)
				
				kings_captured_this_round += 1
				var required_captures: int = 1 if Global.total_players == 1 else 2
				
				if kings_captured_this_round >= required_captures:
					kings_captured_this_round = 0
					is_game_over_triggered = true
					active_game = false
					AudioManager.play_round_finish()
					AudioManager.stop_music()
					
					_record_round_stats()
					_disable_all_boards_processing()
					_trigger_panel_display("Kings Captured")
					return
	
	var applied_energy_gain: float = 0.0
	if not same_color and piece_type != "king":
		AudioManager.play_killed()
		applied_energy_gain = energy_gain
		if Global.difficulty == "easy":
			applied_energy_gain = energy_gain
			_add_energy(rider_color, applied_energy_gain)
		elif Global.difficulty == "medium":
			applied_energy_gain = energy_gain * 0.5
			_add_energy(rider_color, applied_energy_gain)
		elif Global.difficulty == "hard":
			applied_energy_gain = _get_hard_capture_energy(piece_type)
			_add_energy(rider_color, applied_energy_gain)
		
		var multiplier: float = 1.0
		if rider_color == "white" and white_is_frenzy:
			multiplier = 2.0
		elif rider_color == "black" and black_is_frenzy:
			multiplier = 2.0
		if multiplier > 1.0:
			var point_diff: float = current_points - old_points
			if point_diff > 0.0:
				current_points = old_points + (point_diff * multiplier)
				text_to_display += " (x2)"
				visual_color = Color("#00ffff")
	
	if is_nan(current_points) or is_inf(current_points):
		current_points = 0.0
	current_points = round(current_points)
	if current_points < 0.0:
		current_points = 0.0
	
	var pts_delta: int = int(roundf(current_points - old_points))
	if pts_delta > 0.0:
		floating_gain_text = "+%s PTS" % format_points(pts_delta)
	elif pts_delta < 0.0:
		floating_gain_text = "-%d PTS" % format_points(absf(pts_delta))
	elif applied_energy_gain > 0.0:
		floating_gain_text = "+%d%%" % int(roundf(applied_energy_gain))
	
	if not same_color and piece_type != "king":
		_record_capture_stat(rider_color, text_to_display, float(pts_delta))
	
	if rider_color == "white":
		white_points = current_points
	else:
		black_points = current_points
	
	if same_color:
		_handle_player_damage(rider_color)
		
		if white_health <= 0 or black_health <= 0:
			is_game_over_triggered = true
			active_game = false
			AudioManager.play_game_over()
			
			if white_health <= 0:
				rounds_won_p2 += 1
			else:
				rounds_won_p1 += 1
			
			total_points_p1 += white_points
			total_points_p2 += black_points
			if _tiempo_real_blancas > best_time_p1:
				best_time_p1 = _tiempo_real_blancas
			if _tiempo_real_negras > best_time_p2:
				best_time_p2 = _tiempo_real_negras
			
			_disable_all_boards_processing()
			var loser_name: String = "Player 1" if white_health <= 0 else "Player 2"
			_trigger_panel_display(loser_name + " Died!")
			return
	
	var main_scene := get_tree().current_scene
	var score_interface = main_scene.find_child("ScoreInterface", true, false) if main_scene else null
	if score_interface:
		if score_interface.has_method("update_score_labels"):
			score_interface.update_score_labels()
		if text_to_display != "" and score_interface.has_method("show_active_operation"):
			var op_symbol := text_to_display.replace("x2", "× 2").replace("x3", "× 3").replace("÷2", "÷ 2").replace("÷3", "÷ 3")
			if op_symbol == "+1":
				op_symbol = "+ 1"
			elif op_symbol == "-1":
				op_symbol = "- 1"
			score_interface.show_active_operation(rider_color, "[ " + op_symbol + " ]", visual_color)
	
	if floating_gain_text != "":
		_spawn_floating_text(floating_gain_text, visual_color, rider_color)
	elif text_to_display != "":
		_spawn_floating_text(text_to_display, visual_color, rider_color)

func _process_energy_timers(delta: float) -> void:
	if _white_move_grace_timer > 0.0:
		_white_move_grace_timer = maxf(_white_move_grace_timer - delta, 0.0)
	if _black_move_grace_timer > 0.0:
		_black_move_grace_timer = maxf(_black_move_grace_timer - delta, 0.0)
	
	white_is_moving = _white_move_grace_timer > 0.0
	black_is_moving = _black_move_grace_timer > 0.0
	
	var diff: String = String(Global.difficulty).to_lower()
	
	if diff == "medium":
		if not white_is_stunned:
			white_energy = minf(white_energy + 8.0 * delta, max_energy)
		if not black_is_stunned:
			black_energy = minf(black_energy + 8.0 * delta, max_energy)
	elif diff == "hard":
		var idle_drain: float = float(HARD_SURVIVAL_CONFIG["idle_drain_per_sec"])
		var move_drain: float = float(HARD_SURVIVAL_CONFIG["move_drain_per_sec"])
		
		if not white_is_stunned:
			var w_drain: float = move_drain if white_is_moving else idle_drain
			_add_energy("white", -w_drain * delta)
		
		if Global.total_players == 2 and not black_is_stunned:
			var b_drain: float = move_drain if black_is_moving else idle_drain
			_add_energy("black", -b_drain * delta)
	
	if white_is_frenzy:
		white_frenzy_timer -= delta
		if white_frenzy_timer <= 0.0:
			white_is_frenzy = false
			white_energy = 0.0
	
	if black_is_frenzy:
		black_frenzy_timer -= delta
		if black_frenzy_timer <= 0.0:
			black_is_frenzy = false
			black_energy = 0.0
	
	if white_is_stunned:
		white_stun_timer -= delta
		var stun_progress: float = clampf(1.0 - (white_stun_timer / maxf(stun_duration, 0.01)), 0.0, 1.0)
		white_energy = stun_progress * max_energy
		if white_stun_timer <= 0.0:
			white_is_stunned = false
			white_stun_timer = 0.0
			if diff == "easy":
				white_energy = 0.0
			elif diff == "hard":
				white_energy = max_energy * float(HARD_SURVIVAL_CONFIG["stun_recovery_ratio"])
			else:
				white_energy = max_energy
	
	if black_is_stunned:
		black_stun_timer -= delta
		var stun_progress_b: float = clampf(1.0 - (black_stun_timer / maxf(stun_duration, 0.01)), 0.0, 1.0)
		black_energy = stun_progress_b * max_energy
		if black_stun_timer <= 0.0:
			black_is_stunned = false
			black_stun_timer = 0.0
			if diff == "easy":
				black_energy = 0.0
			elif diff == "hard":
				black_energy = max_energy * float(HARD_SURVIVAL_CONFIG["stun_recovery_ratio"])
			else:
				black_energy = max_energy

func _time_ran_out() -> void:
	if is_game_over_triggered:
		return
	is_game_over_triggered = true
	active_game = false
	AudioManager.play_round_finish()
	AudioManager.stop_music()
	
	_disable_all_boards_processing()
	_record_round_stats()
	_trigger_panel_display("Time Out!")

func _process(delta: float) -> void:
	if active_game and not _dark_mode_setup_done and _get_main_board() != null:
		_setup_dark_mode()
	
	_process_dark_mode(delta)
	
	if not active_game or is_game_over_triggered:
		_timer_acumulador = 0.0
		return
	
	_process_energy_timers(delta)
	
	_timer_acumulador += delta
	if _timer_acumulador >= 1.0:
		_timer_acumulador -= 1.0
		var time_ended = false
		if white_clock_active and _tiempo_real_blancas > 0:
			_tiempo_real_blancas -= 1.0
			if _tiempo_real_blancas <= 0:
				_tiempo_real_blancas = 0
				white_clock_active = false
				time_ended = true
		if black_clock_active and _tiempo_real_negras > 0:
			_tiempo_real_negras -= 1.0
			if _tiempo_real_negras <= 0:
				_tiempo_real_negras = 0
				black_clock_active = false
				time_ended = true
		
		if time_ended and not is_game_over_triggered:
			_time_ran_out()

func can_rider_move(rider_color: String) -> bool:
	if rider_color == "white":
		return not white_is_stunned
	return not black_is_stunned

func consume_movement_energy(rider_color: String):
	notify_rider_moved(rider_color)
	var diff: String = String(Global.difficulty).to_lower()
	if diff == "medium":
		_add_energy(rider_color, -15.0)
	elif diff == "hard":
		var step_cost: float = float(HARD_SURVIVAL_CONFIG["move_step_cost"])
		if rider_color == "white":
			white_energy = maxf(white_energy - step_cost, 0.0)
		else:
			black_energy = maxf(black_energy - step_cost, 0.0)

func apply_idle_drain(rider_color: String, delta: float):
	return

func _add_energy(rider_color: String, amount: float) -> void:
	var diff: String = String(Global.difficulty).to_lower()
	if rider_color == "white":
		if white_is_frenzy or white_is_stunned:
			return
		white_energy = clampf(white_energy + amount, 0.0, max_energy)
		if white_energy >= max_energy and diff == "easy":
			white_is_frenzy = true
			white_frenzy_timer = frenzy_duration
			_spawn_floating_text("FRENZY!", Color("#00ffff"), "white")
		elif white_energy <= 0.0 and diff in ["medium", "hard"]:
			white_is_stunned = true
			white_stun_timer = stun_duration
			_spawn_floating_text("STUNNED!", Color("#ff0000"), "white")
	else:
		if black_is_frenzy or black_is_stunned:
			return
		black_energy = clampf(black_energy + amount, 0.0, max_energy)
		if black_energy >= max_energy and diff == "easy":
			black_is_frenzy = true
			black_frenzy_timer = frenzy_duration
			_spawn_floating_text("FRENZY!", Color("#ff9900"), "black")
		elif black_energy <= 0.0 and diff in ["medium", "hard"]:
			black_is_stunned = true
			black_stun_timer = stun_duration
			_spawn_floating_text("STUNNED!", Color("#ff0000"), "black")

func _trigger_panel_display(reason: String):
	var main_scene = get_tree().current_scene
	if not main_scene:
		return
	var panel = main_scene.find_child("*GameOverPan*", true, false)
	if panel != null:
		var winner_text = "Tiebreak Victory!"
		if white_points > black_points:
			winner_text = "Winner: White (By Points)"
		elif black_points > white_points:
			winner_text = "Winner: Black (By Points)"
		if white_health <= 0:
			winner_text = "Winner: Black (Last Stand)"
		elif black_health <= 0:
			winner_text = "Winner: White (Last Stand)"
		var stats = {
			"points_j1": white_points,
			"points_j2": black_points,
			"time_j1": _tiempo_real_blancas,
			"time_j2": _tiempo_real_negras,
			"captures_j1": captures_p1,
			"captures_j2": captures_p2,
			"best_op_j1": best_op_p1,
			"best_op_j2": best_op_p2,
			"current_board": current_board
		}
		panel.process_mode = Node.PROCESS_MODE_ALWAYS
		panel.visible = true
		if panel.has_method("show_game_over"):
			panel.show_game_over(winner_text, reason, stats)
	get_tree().paused = true

func _reset_dark_mode_state() -> void:
	_dark_mode_setup_done = false
	is_board_dark = false
	dark_event_timer = 0.0
	hard_bulbs_spawned = 0
	next_event_threshold = 0.0
	periodic_dark_timer = 0.0
	initial_darkout_timer = 0.0
	_initial_darkout_started = false
	if current_darkness != null and is_instance_valid(current_darkness):
		current_darkness.queue_free()
	current_darkness = null

func _on_next_round_pressed() -> void:
	AudioManager.stop_heartbeat_sound()
	for rider in get_tree().get_nodes_in_group("players"):
		if is_instance_valid(rider) and rider.has_method("stop_critical_pulse"):
			rider.stop_critical_pulse()
	var s_ui: Node = _get_score_interface()
	if s_ui != null and s_ui.has_method("stop_all_critical_hud"):
		s_ui.stop_all_critical_hud()
	
	get_tree().paused = false
	var main_scene: Node = get_tree().current_scene
	if main_scene == null:
		return
	
	var panel: Node = main_scene.find_child("*GameOverPan*", true, false)
	if panel != null:
		panel.hide()
	
	if current_board >= MAX_BOARDS:
		AudioManager.play_final_round()
		var final_panel: Node = main_scene.find_child("*FinalWinnerPan*", true, false)
		if final_panel != null:
			final_panel.process_mode = Node.PROCESS_MODE_ALWAYS
			final_panel.visible = true
			if final_panel.has_method("show_final_stats"):
				final_panel.show_final_stats()
			get_tree().paused = true
		return
	
	is_changing_board = true
	is_game_over_triggered = false
	active_game = false
	
	white_points = 1.0
	black_points = 1.0
	white_health = 3
	black_health = 3
	_reset_round_stats()
	_reset_energy_by_difficulty()
	_tiempo_real_blancas = tiempo_inicial_seleccionado
	_tiempo_real_negras = tiempo_inicial_seleccionado
	white_clock_active = true
	black_clock_active = true
	kings_captured_this_round = 0
	_timer_acumulador = 0.0
	_training_music_started = false
	_reset_dark_mode_state()
	
	var all_riders: Array[Node] = get_tree().get_nodes_in_group("players")
	for rider in all_riders:
		if is_instance_valid(rider):
			rider.process_mode = Node.PROCESS_MODE_INHERIT
			rider.has_finished = false
			rider.is_frozen = false
			rider.is_riding_rank = false
			rider.direction = 0
	
	var score_interface: Node = _get_score_interface()
	if score_interface != null:
		score_interface.process_mode = Node.PROCESS_MODE_INHERIT
		if score_interface.has_method("clear_active_operations"):
			score_interface.clear_active_operations()
		elif score_interface.has_method("clear_history"):
			score_interface.clear_history()
		if score_interface.has_method("update_score_labels"):
			score_interface.update_score_labels()
		if score_interface.has_method("update_hearts"):
			score_interface.update_hearts()
	
	_teleport_rider_to_next_board()

func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	AudioManager.stop_music()
	reset_game()
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _teleport_rider_to_next_board(_rider_color_target: String = ""):
	var main_scene = get_tree().current_scene
	if not main_scene:
		return
	
	current_board += 1
	var board_node = _get_main_board()
	
	if board_node:
		board_node.process_mode = Node.PROCESS_MODE_INHERIT
		if board_node.has_method("reset_for_new_round"):
			board_node.reset_for_new_round()
	
	is_changing_board = false
	
	var camera = main_scene.get_node_or_null("Camera2D")
	if camera and camera.has_method("move_to_board"):
		camera.move_to_board(current_board)

func reset_game() -> void:
	white_points = 1.0
	black_points = 1.0
	active_game = false
	current_board = 1
	white_health = 3
	black_health = 3
	_reset_round_stats()
	_reset_energy_by_difficulty()
	_tiempo_real_blancas = tiempo_inicial_seleccionado
	_tiempo_real_negras = tiempo_inicial_seleccionado
	white_clock_active = true
	black_clock_active = true
	kings_captured_this_round = 0
	is_changing_board = false
	is_game_over_triggered = false
	total_points_p1 = 0.0
	total_points_p2 = 0.0
	rounds_won_p1 = 0
	rounds_won_p2 = 0
	best_time_p1 = 0.0
	best_time_p2 = 0.0
	_timer_acumulador = 0.0
	_training_music_started = false
	_reset_dark_mode_state()

func _reset_energy_by_difficulty():
	white_is_frenzy = false
	black_is_frenzy = false
	white_is_stunned = false
	black_is_stunned = false
	white_frenzy_timer = 0.0
	black_frenzy_timer = 0.0
	white_stun_timer = 0.0
	black_stun_timer = 0.0
	white_is_moving = false
	black_is_moving = false
	_white_move_grace_timer = 0.0
	_black_move_grace_timer = 0.0
	if Global.difficulty == "easy":
		white_energy = 0.0
		black_energy = 0.0
	else:
		white_energy = max_energy
		black_energy = max_energy

func restart_game_scene():
	get_tree().paused = false
	reset_game()
	get_tree().reload_current_scene()

func _spawn_floating_text(text_to_display: String, visual_color: Color, rider_color: String):
	var main_scene := get_tree().current_scene
	if not main_scene:
		return
	var players = get_tree().get_nodes_in_group("players")
	var spawn_position = Vector2.ZERO
	for player in players:
		if is_instance_valid(player) and "is_white" in player and player.is_white == (rider_color == "white"):
			spawn_position = player.global_position
			break
	var text_nodo = Label.new()
	text_nodo.text = text_to_display
	text_nodo.modulate = visual_color
	text_nodo.add_to_group("floating_texts")
	var settings = LabelSettings.new()
	if ResourceLoader.exists("res://PressStart2P.ttf"):
		settings.font = load("res://PressStart2P.ttf")
	settings.font_size = 18
	settings.font_color = visual_color
	settings.outline_size = 3
	settings.outline_color = Color(0, 0, 0)
	text_nodo.label_settings = settings
	text_nodo.top_level = true
	text_nodo.z_index = 100
	text_nodo.global_position = spawn_position + Vector2(-32, -28)
	main_scene.add_child(text_nodo)
	var tween = get_tree().create_tween().set_parallel(true)
	tween.tween_property(text_nodo, "global_position:y", text_nodo.global_position.y - 60, 0.8)
	tween.tween_property(text_nodo, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(text_nodo.queue_free)

func format_points(points: float) -> String:
	if is_nan(points) or points < 0.0:
		return "0"
	if is_inf(points):
		return "MAX"
	var rounded_val := roundf(points)
	if points < 1000.0:
		return str(int(points))
	var suffixes = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
	var index_suffix = 0
	var reduced_value: float = rounded_val
	while reduced_value >= 1000.0 and index_suffix < suffixes.size() - 1:
		reduced_value /= 1000.0
		index_suffix += 1
	var nearest_int := roundf(reduced_value)
	if absf(reduced_value - nearest_int) < 0.05:
		return "%d%s" % [int(nearest_int), suffixes[index_suffix]]
	return "%.1f%s" % [reduced_value, suffixes[index_suffix]]

func _setup_dark_mode():
	var current_board_node = _get_main_board()
	if not current_board_node:
		return
	
	_dark_mode_setup_done = true
	periodic_dark_timer = 0.0
	initial_darkout_timer = 0.0
	_initial_darkout_started = false
	
	var s_ui := get_tree().current_scene.find_child("ScoreInterface", true, false) if get_tree().current_scene else null
	
	if not Global.is_dark_mode_active:
		if current_darkness != null and is_instance_valid(current_darkness):
			current_darkness.color = Color.WHITE
		is_board_dark = false
		if s_ui and s_ui.has_method("set_dark_mode_status"):
			s_ui.set_dark_mode_status(false)
		return
	
	if current_darkness != null and is_instance_valid(current_darkness):
		current_darkness.queue_free()
	current_darkness = CanvasModulate.new()
	current_darkness.name = "DarkModeModulate"
	current_board_node.add_child(current_darkness)
	current_darkness.color = Color.WHITE
	
	is_board_dark = false
	dark_event_timer = 0.0
	hard_bulbs_spawned = 0
	
	if s_ui and s_ui.has_method("set_dark_mode_status"):
		s_ui.set_dark_mode_status(true)
	
	if Global.difficulty == "hard":
		next_event_threshold = tiempo_inicial_seleccionado * randf_range(0.25, 0.40)
	elif Global.difficulty == "medium":
		next_event_threshold = randf_range(5.0, 8.0)
	else:
		next_event_threshold = randf_range(6.0, 9.0)

func _process_dark_mode(delta: float):
	if not Global.is_dark_mode_active or not active_game or is_game_over_triggered:
		return
	
	if not _initial_darkout_started:
		initial_darkout_timer += delta
		if initial_darkout_timer >= INITIAL_DARKOUT_DELAY:
			_initial_darkout_started = true
			_fade_board_to_darkness()
		return
	
	if not is_board_dark:
		periodic_dark_timer += delta
		if periodic_dark_timer >= PERIODIC_BLACKOUT_INTERVAL:
			periodic_dark_timer = 0.0
			_fade_board_to_darkness()
			return
	else:
		periodic_dark_timer = 0.0
	
	if get_tree().get_nodes_in_group("lightbulbs").size() > 0:
		return
	
	dark_event_timer += delta
	if dark_event_timer >= next_event_threshold:
		dark_event_timer = 0.0
		
		match Global.difficulty:
			"easy":
				if not is_board_dark:
					next_event_threshold = randf_range(7.0, 10.5)
					_spawn_lightbulb(false, true)
				else:
					next_event_threshold = randf_range(6.0, 9.0)
					_spawn_lightbulb(true, true)
			"medium":
				if not is_board_dark:
					next_event_threshold = randf_range(6.5, 10.0)
					_spawn_lightbulb(false, false)
				else:
					next_event_threshold = randf_range(5.0, 8.0)
					_spawn_lightbulb(true, false)
			"hard":
				if hard_bulbs_spawned < 2:
					next_event_threshold = tiempo_inicial_seleccionado * randf_range(0.30, 0.45)
					_spawn_lightbulb(true, false)
					hard_bulbs_spawned += 1

func _fade_board_to_darkness():
	periodic_dark_timer = 0.0
	_spawn_floating_text("LIGHTS OUT...", Color("#ff4d4d"), "black")
	is_board_dark = true
	
	var s_ui := get_tree().current_scene.find_child("ScoreInterface", true, false) if get_tree().current_scene else null
	if s_ui and s_ui.has_method("set_dark_mode_status"):
		s_ui.set_dark_mode_status(true)
	
	if current_darkness and is_instance_valid(current_darkness):
		var tween = create_tween()
		tween.tween_property(current_darkness, "color", DARK_MODULATE_COLOR, LIGHT_TRANSITION_DURATION)

func _spawn_lightbulb(on: bool, moving: bool):
	var board_node = _get_main_board()
	if not board_node:
		return
	
	var free_spots: Array[Vector2i] = []
	for row in range(1, 7):
		var row_spots: Array[Vector2i] = []
		for col in range(8):
			var has_piece := false
			if "board" in board_node and row < board_node.board.size() and col < board_node.board[row].size():
				has_piece = (board_node.board[row][col] != null)
			if has_piece:
				continue
			
			var has_portal := false
			if board_node.has_method("_has_portal_at_cell"):
				has_portal = board_node._has_portal_at_cell(col, row)
			
			var has_bulb := false
			if board_node.has_method("_has_lightbulb_at_cell"):
				has_bulb = board_node._has_lightbulb_at_cell(col, row)
			
			if not has_portal and not has_bulb:
				row_spots.append(Vector2i(col, row))
		
		if not row_spots.is_empty():
			free_spots.append_array(row_spots)
	
	if free_spots.size() > 0:
		var pos: Vector2i = free_spots[randi() % free_spots.size()]
		var bulb = Lightbulb.new()
		bulb.is_on = on
		bulb.is_moving = moving
		bulb.grid_position = pos
		bulb.position = Vector2((pos.x * 64) + 32, (pos.y * 64) + 32)
		board_node.add_child(bulb)
		AudioManager.play_jump()

func eat_lightbulb(was_on: bool):
	AudioManager.play_slash()
	var tween = create_tween()
	var s_ui := get_tree().current_scene.find_child("ScoreInterface", true, false) if get_tree().current_scene else null
	
	if was_on:
		periodic_dark_timer = 0.0
		dark_event_timer = 0.0
		next_event_threshold = randf_range(6.5, 10.0)
		_spawn_floating_text("LIGHT RESTORED!", Color("#ffaa22"), "white")
		is_board_dark = false
		if s_ui and s_ui.has_method("set_dark_mode_status"):
			s_ui.set_dark_mode_status(false)
		
		if current_darkness and is_instance_valid(current_darkness):
			tween.tween_property(current_darkness, "color", Color.WHITE, LIGHT_TRANSITION_DURATION)
		
		if Global.difficulty == "hard":
			tween.tween_interval(5.0)
			if current_darkness and is_instance_valid(current_darkness):
				tween.tween_property(current_darkness, "color", DARK_MODULATE_COLOR, LIGHT_TRANSITION_DURATION)
			tween.tween_callback(func():
				is_board_dark = true
				periodic_dark_timer = 0.0
				if s_ui and s_ui.has_method("set_dark_mode_status"):
					s_ui.set_dark_mode_status(true)
			)
	else:
		periodic_dark_timer = 0.0
		dark_event_timer = 0.0
		next_event_threshold = randf_range(5.0, 8.0)
		_spawn_floating_text("TRAP! BLACKOUT!", Color("#ff3b1f"), "black")
		is_board_dark = true
		if s_ui and s_ui.has_method("set_dark_mode_status"):
			s_ui.set_dark_mode_status(true)
		if current_darkness and is_instance_valid(current_darkness):
			tween.tween_property(current_darkness, "color", DARK_MODULATE_COLOR, LIGHT_TRANSITION_DURATION)

func _handle_player_damage(rider_color: String) -> void:
	var remaining: int = 0
	if rider_color == "white":
		white_health = max(white_health - 1, 0)
		remaining = white_health
	else:
		black_health = max(black_health - 1, 0)
		remaining = black_health
	
	if remaining == 2:
		AudioManager.play_health_hurt()
	elif remaining == 1:
		AudioManager.play_health_critical_sfx()
	else:
		AudioManager.play_error()
	
	var target_rider := _find_rider_by_color(rider_color)
	if target_rider != null and target_rider.has_method("spawn_broken_heart"):
		target_rider.spawn_broken_heart()
	
	var s_interface := get_tree().current_scene.find_child("ScoreInterface", true, false) if get_tree().current_scene else null
	if s_interface:
		if s_interface.has_method("flash_hud_panel"):
			s_interface.flash_hud_panel()
		if s_interface.has_method("on_player_lost_health"):
			s_interface.on_player_lost_health(rider_color, remaining)
		elif s_interface.has_method("update_hearts"):
			s_interface.update_hearts()
	
	if remaining == 1:
		if target_rider != null and target_rider.has_method("start_critical_pulse"):
			target_rider.start_critical_pulse()
	elif remaining <= 0:
		if target_rider != null and target_rider.has_method("stop_critical_pulse"):
			target_rider.stop_critical_pulse()
	
	_do_hitstop_and_shake(0.06, 5.0)

func _find_rider_by_color(rider_color: String) -> Node:
	var want_white := (rider_color == "white")
	for p in get_tree().get_nodes_in_group("players"):
		if is_instance_valid(p) and "is_white" in p and p.is_white == want_white:
			return p
	return null

func _do_hitstop_and_shake(freeze_seconds: float = 0.06, shake_px: float = 5.0) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	var prev_scale: float = Engine.time_scale
	Engine.time_scale = 0.05
	
	var tree: SceneTree = get_tree()
	if tree != null:
		var timer: SceneTreeTimer = tree.create_timer(freeze_seconds, true, false, true)
		if timer != null:
			await timer.timeout
	
	Engine.time_scale = prev_scale if prev_scale > 0.05 else 1.0
	_hitstop_active = false
	
	var board: Node = _get_main_board()
	if board == null or not is_instance_valid(board):
		return
	
	var base_pos: Vector2 = board.position
	var t: Tween = create_tween()
	t.tween_property(board, "position", base_pos + Vector2(shake_px, -shake_px * 0.5), 0.035)
	t.tween_property(board, "position", base_pos + Vector2(-shake_px * 0.8, shake_px * 0.5), 0.035)
	t.tween_property(board, "position", base_pos + Vector2(shake_px * 0.4, 0.0), 0.035)
	t.tween_property(board, "position", base_pos, 0.04)
	t.chain().tween_callback(func() -> void:
		var s_ui: Node = _get_score_interface()
		if s_ui != null and s_ui.has_method("ensure_hud_visible"):
			s_ui.ensure_hud_visible()
	)

func notify_rider_moved(rider_color: String) -> void:
	if rider_color == "white":
		_white_move_grace_timer = MOVE_ACTIVE_GRACE
		white_is_moving = true
	else:
		_black_move_grace_timer = MOVE_ACTIVE_GRACE
		black_is_moving = true

func is_rider_moving(rider_color: String) -> bool:
	if rider_color == "white":
		return white_is_moving or _white_move_grace_timer > 0.0
	return black_is_moving or _black_move_grace_timer > 0.0

var _hitstop_active: bool = false

func set_game_active(active: bool) -> void:
	active_game = active

func request_next_round() -> void:
	_on_next_round_pressed()

func request_return_to_menu() -> void:
	_on_menu_button_pressed()

func _get_score_interface() -> Node:
	var tree: SceneTree = get_tree()
	if tree == null or tree.current_scene == null:
		return null
	var node: Node = tree.current_scene.find_child("ScoreInterface", true, false)
	if node != null and is_instance_valid(node):
		return node
	return null

func _get_hard_capture_energy(piece_type: String) -> float:
	var table: Dictionary = HARD_SURVIVAL_CONFIG["capture_energy_by_piece"]
	var key: String = piece_type.strip_edges().to_lower()
	return float(table.get(key, 10.0))
