extends BaseEnemy
## Enemy 2: Static Monk (DARK, 8 HP). Teleports every 3.0s with 0.5s telegraph and fires 3 fast ENEMY_DARK needles.

const TELEPORT_INTERVAL: float = 3.0
const TELEGRAPH_DURATION: float = 0.5
const BURST_COUNT: int = 3
const BURST_INTERVAL: float = 0.12
const NEEDLE_SPEED: float = 140.0
const MOVE_SPEED: float = 55.0
const STRAFE_MIN_DIST: float = 60.0
const STRAFE_MAX_DIST: float = 120.0
const STRAFE_SWITCH_INTERVAL: float = 1.6

const SORCERER_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/SorcererBlack/SeparateAnim/Walk.png")

var _teleport_timer: float = 2.0
var _is_telegraphing: bool = false
var _telegraph_timer: float = 0.0
var _teleport_target: Vector2 = Vector2.ZERO
var _burst_remaining: int = 0
var _burst_timer: float = 0.0
var _strafe_dir: float = 1.0
var _strafe_switch_timer: float = 1.6


func _on_enemy_ready() -> void:
	max_hp = 8.0
	enemy_phase = HealthComponent.EnemyPhase.DARK
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	set_sprite_sheet(SORCERER_TEX, 4, 4)
	_apply_phase_color()
	_teleport_timer = randf_range(1.5, TELEPORT_INTERVAL)
	_strafe_dir = 1.0 if randf() < 0.5 else -1.0
	_strafe_switch_timer = randf_range(0.8, STRAFE_SWITCH_INTERVAL)


func _physics_process(delta: float) -> void:
	if _is_dying or is_dying:
		return
	super(delta)

	var player: Node2D = get_player()
	var look_dir: Vector2 = (player.global_position - global_position).normalized() if player != null else Vector2.DOWN

	if _burst_remaining > 0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_fire_needle()
			_burst_remaining -= 1
			_burst_timer = BURST_INTERVAL

	if _is_telegraphing:
		velocity = Vector2.ZERO
		update_directional_walk_anim(look_dir, delta, 4.0)
		_telegraph_timer -= delta
		queue_redraw()
		if _telegraph_timer <= 0.0:
			_is_telegraphing = false
			global_position = _teleport_target
			queue_redraw()
			_burst_remaining = BURST_COUNT
			_burst_timer = 0.0
		return

	if player != null:
		_strafe_switch_timer -= delta
		if _strafe_switch_timer <= 0.0:
			_strafe_switch_timer = STRAFE_SWITCH_INTERVAL
			_strafe_dir = -_strafe_dir

		var to_player: Vector2 = player.global_position - global_position
		var dist: float = to_player.length()
		var dir_to_player: Vector2 = to_player / dist if dist > 0.001 else Vector2.DOWN

		if dist > STRAFE_MAX_DIST:
			velocity = dir_to_player * MOVE_SPEED
		elif dist < STRAFE_MIN_DIST:
			velocity = -dir_to_player * MOVE_SPEED
		else:
			velocity = dir_to_player.rotated(PI * 0.5 * _strafe_dir) * (MOVE_SPEED * 0.85)

		move_and_slide()
		global_position = clamp_to_arena(global_position, 6.0)
	else:
		velocity = Vector2.ZERO

	var anim_dir: Vector2 = velocity.normalized() if velocity.length_squared() > 1.0 else look_dir
	update_directional_walk_anim(anim_dir, delta, 6.0)
	if _sprite != null and absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x < -1.0

	_teleport_timer -= delta
	if _teleport_timer <= 0.0:
		_teleport_timer = TELEPORT_INTERVAL
		_start_telegraph()


func _start_telegraph() -> void:
	_is_telegraphing = true
	_telegraph_timer = TELEGRAPH_DURATION
	_teleport_target = _pick_random_arena_point()
	show_emote("phase", TELEGRAPH_DURATION)
	queue_redraw()


func _pick_random_arena_point() -> Vector2:
	var player: Node2D = get_player()
	var a_min: Vector2 = get_arena_min()
	var a_max: Vector2 = get_arena_max()
	for _attempt: int in range(10):
		var candidate := Vector2(
			randf_range(a_min.x + 16.0, a_max.x - 16.0),
			randf_range(a_min.y + 16.0, a_max.y - 16.0)
		)
		if (player == null or candidate.distance_to(player.global_position) > 64.0) and _is_teleport_pos_clear(candidate):
			return candidate
	for _attempt: int in range(10):
		var candidate := Vector2(
			randf_range(a_min.x + 16.0, a_max.x - 16.0),
			randf_range(a_min.y + 16.0, a_max.y - 16.0)
		)
		if _is_teleport_pos_clear(candidate):
			return candidate
	return global_position


func _is_teleport_pos_clear(world_pos: Vector2) -> bool:
	var world_2d: World2D = get_world_2d()
	if world_2d == null:
		return true
	var space_state: PhysicsDirectSpaceState2D = world_2d.direct_space_state
	if space_state == null:
		return true
	var params := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	params.shape = circle
	params.transform = Transform2D(0.0, world_pos)
	params.collision_mask = 1
	params.collide_with_bodies = true
	params.collide_with_areas = false
	return space_state.intersect_shape(params, 1).is_empty()


func _fire_needle() -> void:
	var dir: Vector2 = Vector2.DOWN
	var player: Node2D = get_player()
	if player != null:
		dir = (player.global_position - global_position).normalized()
	BulletPool.spawn_bullet(
		global_position + dir * 10.0,
		dir,
		NEEDLE_SPEED,
		1,
		BulletPool.BulletType.ENEMY_DARK,
		false
	)


func _draw() -> void:
	if _is_dying or is_dying or not _is_telegraphing:
		return
	var local_target: Vector2 = to_local(_teleport_target)
	var t: float = 1.0 - (_telegraph_timer / TELEGRAPH_DURATION)
	var radius: float = lerpf(14.0, 5.0, t)
	draw_arc(local_target, radius, 0.0, TAU, 20, Color(1.0, 0.25, 0.5, 0.9), 1.5)
	draw_line(Vector2.ZERO, local_target, Color(0.95, 0.2, 0.45, 0.35), 1.0)
