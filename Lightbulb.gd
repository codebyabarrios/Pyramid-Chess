extends Area2D
class_name Lightbulb

var is_on: bool = true
var type_piece = "lightbulb"
var grid_position: Vector2i
const TILE_SIZE = 64

const MIN_RADIUS: float = 8.0
const MAX_RADIUS: float = 26.0
const MIN_LIGHT_ENERGY: float = 0.35
const MAX_LIGHT_ENERGY: float = 1.6
const TRAP_LIGHT_ENERGY: float = 1.45

var is_moving: bool = false
var move_timer: float = 0.0
var move_interval: float = 0.6
var steps_taken: int = 0
var move_direction: int = 1

var lifetime: float = 12.0
var age: float = 0.0
var _is_despawning: bool = false
var _bulb_light: PointLight2D = null

func _ready():
	add_to_group("lightbulbs")
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 24.0
	shape.shape = circle
	add_child(shape)
	z_index = 20
	
	move_direction = 1 if randi() % 2 == 0 else -1
	
	_bulb_light = PointLight2D.new()
	_bulb_light.name = "BulbTorchLight"
	_bulb_light.energy = MAX_LIGHT_ENERGY if is_on else 1.65
	_bulb_light.blend_mode = Light2D.BLEND_MODE_ADD
	
	var grad = Gradient.new()
	if is_on:
		grad.colors = PackedColorArray([
			Color(1.0, 0.92, 0.45, 1.0),
			Color(1.0, 0.58, 0.12, 0.85),
			Color(0.90, 0.25, 0.05, 0.35),
			Color(0.0, 0.0, 0.0, 0.0)
		])
	else:
		grad.colors = PackedColorArray([
			Color(1.0, 0.35, 0.12, 1.0),
			Color(0.95, 0.15, 0.08, 0.70),
			Color(0.55, 0.05, 0.05, 0.30),
			Color(0.0, 0.0, 0.0, 0.0)
		])
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	
	var tex = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_bulb_light.texture = tex
	add_child(_bulb_light)
	_update_pulse_and_light()

func _process(delta):
	if _is_despawning:
		return
	
	age += delta
	if age >= lifetime:
		_start_expire_fade()
		return
	
	_update_pulse_and_light()
	queue_redraw()
	
	if is_moving and steps_taken < 8:
		move_timer += delta
		if move_timer >= move_interval:
			move_timer = 0.0
			_move_horizontal()

func _update_pulse_and_light() -> void:
	var time_sec := Time.get_ticks_msec() * 0.001
	var time_left := maxf(lifetime - age, 0.0)
	var expiring_soon := time_left <= 3.0
	var freq := 14.0 if expiring_soon else 4.8
	var wave := (sin(time_sec * freq) + 1.0) * 0.5
	
	var current_radius := lerpf(MIN_RADIUS, MAX_RADIUS, wave)
	var size_ratio := clampf((current_radius - MIN_RADIUS) / maxf(MAX_RADIUS - MIN_RADIUS, 0.01), 0.0, 1.0)
	var max_e := 2.1 if is_on else 1.45
	var min_e := 0.55 if is_on else 0.30
	var energy_by_size := lerpf(max_e, min_e, size_ratio)
	
	var expire_factor := 1.0
	if expiring_soon:
		var urgent_t := clampf(time_left / 3.0, 0.0, 1.0)
		var blink := 0.25 + (0.75 * absf(sin(time_sec * 18.0)))
		expire_factor = lerpf(0.2, 1.0, urgent_t) * blink
	
	if is_instance_valid(_bulb_light):
		if is_on:
			_bulb_light.energy = energy_by_size * expire_factor
			_bulb_light.texture_scale = clampf((current_radius * 2.0) / 64.0, 0.35, 1.05)
		else:
			_bulb_light.energy = (energy_by_size * 0.45) * expire_factor
			_bulb_light.texture_scale = clampf((current_radius * 1.4) / 64.0, 0.2, 0.85)

func _start_expire_fade() -> void:
	if _is_despawning:
		return
	_is_despawning = true
	monitoring = false
	monitorable = false
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "scale", Vector2.ZERO, 0.25)
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	if is_instance_valid(_bulb_light):
		t.tween_property(_bulb_light, "energy", 0.0, 0.25)
	t.chain().tween_callback(queue_free)

func _move_horizontal():
	steps_taken += 1
	var next_x = grid_position.x + move_direction
	
	if next_x > 7: next_x = 0
	elif next_x < 0: next_x = 7
	
	grid_position.x = next_x
	var tween = create_tween()
	tween.tween_property(self, "position", Vector2((grid_position.x * TILE_SIZE) + (TILE_SIZE / 2), (grid_position.y * TILE_SIZE) + (TILE_SIZE / 2)), 0.3)
	
	if steps_taken >= 8:
		tween.tween_callback(self.queue_free)

func _draw():
	var time_sec := Time.get_ticks_msec() * 0.001
	var time_left := maxf(lifetime - age, 0.0)
	var expiring_soon := time_left <= 3.0
	var freq := 14.0 if expiring_soon else 5.2
	var wave := (sin(time_sec * freq) + 1.0) * 0.5
	
	var radius := lerpf(MIN_RADIUS, MAX_RADIUS, wave)
	var ratio := clampf((radius - MIN_RADIUS) / maxf(MAX_RADIUS - MIN_RADIUS, 0.01), 0.0, 1.0)
	var alpha_fade := lerpf(1.0, 0.45, ratio)
	if expiring_soon:
		alpha_fade *= (0.3 + 0.7 * absf(sin(time_sec * 18.0)))
	
	if is_on:
		var outer_col := Color(1.0, 0.52, 0.10, alpha_fade * 0.65)
		var core_col := Color(1.0, 0.92, 0.45, alpha_fade)
		draw_circle(Vector2.ZERO, radius, outer_col)
		draw_circle(Vector2.ZERO, radius * 0.58, core_col)
	else:
		var outer_trap := Color(1.0, 0.25, 0.10, alpha_fade * 0.85)
		var inner_trap := Color(1.0, 0.45, 0.15, alpha_fade)
		draw_circle(Vector2.ZERO, radius, outer_trap)
		draw_circle(Vector2.ZERO, radius * 0.52, inner_trap)
