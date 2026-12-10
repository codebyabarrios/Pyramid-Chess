extends Node2D

var destination = null
var active: bool = false
var is_despawning: bool = false
var galaxy_color: Color = Color.WHITE
var galaxy_rotation: float = 0.0
var stars: Array = []
var grid_position: Vector2i = Vector2i(-1, -1)
var cooldown_id: int = 0
const TILE_SIZE = 64

func _ready():
	add_to_group("portals")
	z_index = 20
	scale = Vector2.ZERO
	if grid_position == Vector2i(-1, -1):
		var col := clampi(int(floor(position.x / TILE_SIZE)), 0, 7)
		var row := clampi(int(floor(position.y / TILE_SIZE)), 0, 7)
		grid_position = Vector2i(col, row)
	for i in range(12):
		stars.append(Vector2(randf_range(-22, 22), randf_range(-22, 22)))
	var tween = create_tween()
	if tween:
		tween.tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BOUNCE)
		tween.tween_callback(func(): if not is_despawning: active = true)
	else:
		active = true

func set_grid_position(grid: Vector2i):
	grid_position = grid
	position = Vector2(grid.x * TILE_SIZE + TILE_SIZE / 2.0, grid.y * TILE_SIZE + TILE_SIZE / 2.0)

func get_grid_position() -> Vector2i: return grid_position

func set_lifetime(duration: float):
	if not is_inside_tree(): await ready
	if not is_inside_tree() or is_despawning: return
	await get_tree().create_timer(duration).timeout
	if not is_instance_valid(self) or is_despawning: return
	despawn()

func despawn():
	if is_despawning: return
	is_despawning = true
	active = false
	if is_in_group("portals"): remove_from_group("portals")
	
	var other_portal = destination
	destination = null
	if is_instance_valid(other_portal):
		if other_portal.get("destination") == self: other_portal.destination = null
		if not other_portal.get("is_despawning"): other_portal.despawn()
		
	var tween = create_tween()
	if tween:
		tween.tween_property(self, "scale", Vector2.ZERO, 0.5)
		tween.tween_callback(queue_free)
	else: queue_free()

func _process(delta):
	galaxy_rotation += 2.0 * delta
	queue_redraw()
	if not active or is_despawning: return
	if not is_instance_valid(destination) or destination.is_queued_for_deletion(): return
	
	for player in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(player) or player.is_queued_for_deletion(): continue
		if position.distance_to(player.position) < 20.0:
			_teleport_rider(player)
			return

func _teleport_rider(player):
	if not active or is_despawning: return
	if not is_instance_valid(destination) or destination.get("is_despawning") or destination.is_queued_for_deletion(): return
	if not is_instance_valid(player) or player.is_queued_for_deletion(): return
	active = false
	if destination.has_method("start_cooldown"): destination.start_cooldown()
	if player.has_method("teleport_to"): player.teleport_to(destination.position)
	start_cooldown()

func start_cooldown():
	cooldown_id += 1
	var my_cooldown_id = cooldown_id
	active = false
	modulate.a = 0.2
	if not is_inside_tree(): return
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree() or is_despawning or is_queued_for_deletion(): return
	if my_cooldown_id != cooldown_id: return
	active = true
	modulate.a = 1.0

func _draw():
	var outline_col := Color(0.05, 0.04, 0.04, 0.68)
	var mid_ring := galaxy_color
	mid_ring.a = 0.78
	var inner_ring := galaxy_color.darkened(0.28)
	inner_ring.a = 0.85
	var soft_core := galaxy_color.lightened(0.35)
	soft_core.a = 0.95
	
	draw_circle(Vector2.ZERO, 16.0, outline_col)
	draw_circle(Vector2.ZERO, 14.2, mid_ring)
	draw_circle(Vector2.ZERO, 9.2, inner_ring)
	draw_circle(Vector2.ZERO, 5.2, soft_core)
	
	for arm in range(4):
		var arm_angle: float = (arm * PI * 2.0 / 4.0) + galaxy_rotation
		var prev_point := Vector2.ZERO
		for i in range(1, 15):
			var t: float = float(i) / 15.0
			var current_angle: float = arm_angle + (t * PI * 1.5)
			var current_point := Vector2(cos(current_angle), sin(current_angle)) * (t * 27.0)
			var width_t: float = 6.5 * (1.0 - t * 0.65)
			var arm_col: Color = galaxy_color.lightened(0.10 * (1.0 - t))
			arm_col.a = clampf((1.0 - t * 0.55) * 0.94, 0.28, 0.94)
			var under_col := Color(0.05, 0.04, 0.04, clampf((1.0 - t * 0.55) * 0.60, 0.18, 0.60))
			draw_line(prev_point, current_point, under_col, width_t + 2.4, true)
			draw_line(prev_point, current_point, arm_col, width_t, true)
			prev_point = current_point
	
	var star_col: Color = galaxy_color.lightened(0.45)
	star_col.a = 0.90
	for star in stars:
		var rot_star: Vector2 = star.rotated(galaxy_rotation * 0.5)
		draw_circle(rot_star, 2.3, Color(0.05, 0.04, 0.04, 0.70))
		draw_circle(rot_star, 1.7, star_col)
