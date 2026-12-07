extends Node

var sfx_error = "res://audio/error.mp3"
var sfx_piece_killed = "res://audio/pieces killed.mp3"
var sfx_jump = "res://audio/riders jump.mp3"
var sfx_round_finished = "res://audio/round finished.mp3"
var sfx_slash = "res://audio/sword slash.mp3"
var sfx_health_hurt = "res://audio/health_hurt.wav"
var sfx_health_critical = "res://audio/health_critical.wav"
var heartbeat_player = AudioStreamPlayer.new()

var music_main_menu = "res://audio/Main Menu.mp3"
var music_training = "res://audio/training mode.mp3"
var music_final_round = "res://audio/final-round.mp3"
var music_game_over = "res://audio/game-over.mp3"
var music_countdown = preload("res://audio/Countdown.mp3") 

var music_easy = "res://audio/Easy music level final.mp3"
var music_medium = "res://audio/Medium music level final.mp3"
var music_hard = "res://audio/Hard music level final.mp3"

var music_player = AudioStreamPlayer.new()
var sfx_players: Array = []

var music_muted: bool = false
var sfx_muted: bool = false

var sfx_banner_cue = preload("res://audio/Countdown.mp3")
var countdown_player := AudioStreamPlayer.new()

func _ready():
	self.process_mode = Node.PROCESS_MODE_ALWAYS 
	music_player.bus = "Master"
	add_child(music_player)
	
	for i in range(8):
		var p = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		sfx_players.append(p)
	
	heartbeat_player.bus = "Master"
	add_child(heartbeat_player)
	
	_setup_countdown_player()

func set_music_enabled(enabled: bool):
	music_muted = not enabled
	if music_muted:
		music_player.volume_db = -80.0
		music_player.stop()
	else:
		music_player.volume_db = 0.0
		if music_player.stream != null and not music_player.playing:
			music_player.play()

func set_sfx_enabled(enabled: bool):
	sfx_muted = not enabled
	if sfx_muted:
		for p in sfx_players:
			p.volume_db = -80.0
			p.stop()
		heartbeat_player.volume_db = -80.0
		heartbeat_player.stop()
		countdown_player.volume_db = -80.0
		countdown_player.stop()
	else:
		for p in sfx_players:
			p.volume_db = 0.0
		heartbeat_player.volume_db = 0.0
		countdown_player.volume_db = 0.0

func play_music(music_stream):
	if music_stream == null: 
		return
	
	var actual_stream = music_stream
	if music_stream is String:
		actual_stream = load(music_stream)
		
	if actual_stream == null:
		return
		
	music_player.stream = actual_stream
	if music_muted:
		music_player.volume_db = -80.0
		return
	
	music_player.volume_db = 0.0
	if music_player.playing:
		return
	
	music_player.play()

func stop_music(): 
	music_player.stop()

func play_main_menu(): play_music(music_main_menu)
func play_training(): play_music(music_training)
func play_final_round(): play_music(music_final_round)
func play_game_over(): play_music(music_game_over)
func play_countdown(): play_music(music_countdown)
func play_easy(): play_music(music_easy)
func play_medium(): play_music(music_medium)
func play_hard(): play_music(music_hard)

func play_sfx(sfx_stream):
	if sfx_muted or sfx_stream == null:
		return
	
	var actual_stream = sfx_stream
	if sfx_stream is String:
		actual_stream = load(sfx_stream)
		
	if actual_stream == null:
		return
		
	for p in sfx_players:
		if not p.playing:
			p.volume_db = 0.0
			p.stream = actual_stream
			p.play()
			return
	
	sfx_players[0].volume_db = 0.0
	sfx_players[0].stream = actual_stream
	sfx_players[0].play()

func play_error(): 
	play_sfx(sfx_error)
	
func play_killed(): 
	play_sfx(sfx_piece_killed)

func play_jump(): 
	play_sfx(sfx_jump)

func play_slash(): 
	play_sfx(sfx_slash)

func play_round_finish(): 
	play_sfx(sfx_round_finished)

func play_health_hurt():
	play_sfx(sfx_health_hurt)

func play_health_critical_sfx():
	play_sfx(sfx_health_critical)

func play_heartbeat_beat():
	if sfx_muted:
		return
	var stream = load(sfx_health_critical) if sfx_health_critical is String else sfx_health_critical
	if stream == null:
		return
	heartbeat_player.volume_db = 0.0
	heartbeat_player.stream = stream
	heartbeat_player.play()

func stop_heartbeat_sound():
	if heartbeat_player.playing:
		heartbeat_player.stop()

func get_critical_duration() -> float:
	var stream = load(sfx_health_critical) if sfx_health_critical is String else sfx_health_critical
	if stream != null and stream.get_length() > 0.0:
		return stream.get_length()
	return 0.6

func _setup_countdown_player() -> void:
	countdown_player.bus = "Master"
	countdown_player.process_mode = Node.PROCESS_MODE_ALWAYS
	countdown_player.stream = music_countdown
	add_child(countdown_player)

func play_banner_cue(pitch: float = 1.0) -> void:
	if sfx_muted:
		return
	var stream: AudioStream = null
	if sfx_banner_cue is AudioStream:
		stream = sfx_banner_cue
	elif sfx_banner_cue is String:
		stream = load(sfx_banner_cue)
	if stream == null:
		return
	countdown_player.stream = stream
	countdown_player.pitch_scale = pitch
	countdown_player.volume_db = 0.0
	countdown_player.stop()
	countdown_player.play()

func start_countdown_audio() -> void:
	if sfx_muted or music_countdown == null:
		return
	countdown_player.stream = music_countdown
	countdown_player.pitch_scale = 1.0
	countdown_player.volume_db = 0.0
	if not countdown_player.playing:
		countdown_player.play()
