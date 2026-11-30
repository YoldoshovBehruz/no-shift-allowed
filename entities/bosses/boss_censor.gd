extends BaseBoss
## Boss 2: Око Статики (320 HP).
## Roams and dashes across 5 arena anchors, teleports near the player for 2 wide melee slashes + 5 DARK needles,
## builds double runic walls (or staggered double horizontal walls) with a narrow corridor + sniper laser orb,
## and at <50% HP summons 1 StaticMonk + 1 WeaponThrower while cycling its own vulnerability phase every 8.5s.

const SLASH_FX_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Slash/SpriteSheetArc.png")
const STATIC_MONK_SCENE: PackedScene = preload("res://entities/enemies/static_monk.tscn")
const WEAPON_THROWER_SCENE: PackedScene = preload("res://entities/enemies/weapon_thrower.tscn")
const IDLE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/DemonCyclop2/Idle.png")
const WALK_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/DemonCyclop2/Walk.png")

const ANCHOR_POINTS: Array[Vector2] = [
	Vector2(240.0, 136.0), # Center
	Vector2(156.0, 72.0),  # Top-Left
	Vector2(324.0, 72.0),  # Top-Right
	Vector2(156.0, 196.0), # Bottom-Left
	Vector2(324.0, 196.0), # Bottom-Right
]

const WALK_SPEED_P1: float = 68.0
const WALK_SPEED_P2: float = 84.0
const DASH_SPEED_P1: float = 235.0
const DASH_SPEED_P2: float = 280.0
const ANCHOR_HOLD_P1: float = 1.35
const ANCHOR_HOLD_P2: float = 1.10
const DASH_TELEGRAPH_TIME: float = 0.35
const MOVE_TIMEOUT: float = 2.6

const P1_WALL_INTERVAL: float = 1.55
const P1_WALL_SPEED: float = 70.0
const P2_LETTER_INTERVAL: float = 1.45
const LETTER_X_SPEED: float = 86.0
const LETTER_H_SPEED: float = 80.0

const AIMED_FAN_INTERVAL: float = 1.70
const AIMED_FAN_SPEED: float = 108.0

const TP_COMBO_INTERVAL_P1: float = 6.8
const TP_COMBO_INTERVAL_P2: float = 5.2
const TP_TELEGRAPH_TIME: float = 0.45
const TP_SLASH_DURATION: float = 0.14
const TP_SLASH_RADIUS: float = 38.0
const TP_SLASH_HALF_ANGLE: float = deg_to_rad(68.0)
const TP_NEEDLE_SPEED: float = 135.0

const SNIPER_TELEGRAPH_TIME: float = 0.80
const SNIPER_SPEED: float = 238.0
const SELF_PHASE_INTERVAL: float = 8.5

const ANTI_CHEESE_RADIUS: float = 75.0
const ANTI_CHEESE_BEHIND_RANGE: float = 175.0
const ANTI_CHEESE_COUNT: int = 8
const ANTI_CHEESE_SPEED: float = 78.0
const ANTI_CHEESE_COOLDOWN_P1: float = 1.25
const ANTI_CHEESE_COOLDOWN_P2: float = 1.05

enum MoveState {
	MOVING,
	HOLDING,
	DASH_WINDUP,
	DASHING,
	TP_TELEGRAPH,
	TP_SLASH_1,
}

var _move_state: MoveState = MoveState.MOVING
var _target_anchor_idx: int = 0
var _state_timer: float = 0.0
var _move_elapsed: float = 0.0
var _moves_until_dash: int = 2
var _dash_ghost_timer: float = 0.0
var _facing_dir: Vector2 = Vector2.DOWN

var _fire_timer: float = 0.85
var _aimed_fan_timer: float = 1.0
var _aimed_type_toggle: bool = false
var _wave_toggle: bool = false
var _anti_cheese_cooldown: float = 0.5

var _tp_combo_timer: float = 3.2
var _tp_target: Vector2 = Vector2.ZERO
var _tp_slash_dir: Vector2 = Vector2.DOWN
var _did_hit_tp_slash: bool = false

var _sniper_active: bool = false
var _sniper_timer: float = 0.0
var _sniper_dir: Vector2 = Vector2.DOWN
var _sniper_type_toggle: bool = false

var _self_phase_timer: float = SELF_PHASE_INTERVAL
var _guards_summoned: bool = false
var _summoned_minions: Array[Node2D] = []


func _on_boss_ready() -> void:
	boss_name_key = "boss_censor"
	boss_name = GameState.tc(boss_name_key)
	max_hp = 220.0
	enemy_phase = HealthComponent.EnemyPhase.PASTEL
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	configure_boss_sprite(IDLE_TEX, 5, 1, Vector2(0.85, 0.85))
	_apply_phase_color()
	global_position = room_origin + Vector2(240.0, 72.0)
	_target_anchor_idx = 0
	_move_state = MoveState.MOVING
	_move_elapsed = 0.0
	_moves_until_dash = 1
	_anti_cheese_cooldown = 0.5
	_tp_combo_timer = 3.2
	_self_phase_timer = SELF_PHASE_INTERVAL


func _enter_phase_two() -> void:
	set_enemy_phase(HealthComponent.EnemyPhase.DARK)
	_fire_timer = minf(_fire_timer, 0.45)
	_aimed_fan_timer = minf(_aimed_fan_timer, 0.5)
	_tp_combo_timer = minf(_tp_combo_timer, 1.8)
	_self_phase_timer = SELF_PHASE_INTERVAL
	_moves_until_dash = 0
	trigger_action_squash()
	show_emote("rage", 0.55)
	AudioManager.play_sfx("phase_switch", 0.95, 1.0)

	if not _guards_summoned and not has_live_minions(_summoned_minions):
		_guards_summoned = true
		var parent_node: Node = get_parent()
		if parent_node != null:
			var center: Vector2 = get_arena_center()
			_spawn_minion(STATIC_MONK_SCENE, center + Vector2(-96.0, -40.0), parent_node)
			show_emote("skull", 0.6)
			AudioManager.play_sfx("seeker_aggro", 0.9, 1.5)


func _spawn_minion(scene: PackedScene, world_pos: Vector2, parent_node: Node) -> void:
	if scene == null or parent_node == null:
		return
	var minion: Node2D = scene.instantiate() as Node2D
	if minion == null:
		return
	if "room_origin" in minion:
		minion.set("room_origin", room_origin)
	if "arena_inset" in minion:
		minion.set("arena_inset", arena_inset)
	minion.global_position = clamp_to_arena(world_pos, 16.0)
	_summoned_minions.append(minion)
	parent_node.call_deferred("add_child", minion)


func _on_death_started() -> void:
	_sniper_active = false
	_move_state = MoveState.HOLDING
	queue_redraw()
	for minion: Node2D in _summoned_minions:
		if is_instance_valid(minion) and not minion.is_queued_for_deletion():
			minion.queue_free()
	_summoned_minions.clear()


func _physics_process(delta: float) -> void:
	if is_dying or _is_dying:
		return

	if is_phase_two:
		_self_phase_timer -= delta
		if _self_phase_timer <= 0.0:
			_self_phase_timer = SELF_PHASE_INTERVAL
			var next_phase: HealthComponent.EnemyPhase = (
				HealthComponent.EnemyPhase.DARK
				if enemy_phase == HealthComponent.EnemyPhase.PASTEL
				else HealthComponent.EnemyPhase.PASTEL
			)
			set_enemy_phase(next_phase)
			trigger_action_squash()
			AudioManager.play_sfx("phase_switch", 1.15, -1.0)

	_update_sniper_shot(delta)
	_update_movement(delta)

	var in_tp_combo: bool = _move_state in [
		MoveState.TP_TELEGRAPH,
		MoveState.TP_SLASH_1,
	]

	if not in_tp_combo:
		_check_anti_cheese(delta)
		_tp_combo_timer -= delta
		if _tp_combo_timer <= 0.0:
			_start_teleport_combo()
			return

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		if not is_phase_two:
			_fire_timer = P1_WALL_INTERVAL
			_fire_phase_wall()
		else:
			_fire_timer = P2_LETTER_INTERVAL
			_wave_toggle = not _wave_toggle
			if _wave_toggle:
				_fire_letter_x()
			else:
				_fire_letter_h()

	_aimed_fan_timer -= delta
	if _aimed_fan_timer <= 0.0:
		_aimed_fan_timer = AIMED_FAN_INTERVAL
		_fire_aimed_fan()


func _start_teleport_combo() -> void:
	var player: Node2D = get_player()
	if player != null:
		var away: Vector2 = global_position - player.global_position
		var away_dir: Vector2 = away.normalized() if away.length_squared() > 0.001 else Vector2.UP
		var found: bool = false
		for attempt: int in range(10):
			var angle_offset: float = 0.0 if attempt == 0 else (TAU / 10.0) * float(attempt)
			var dist: float = 26.0 if attempt < 5 else 38.0
			var candidate: Vector2 = clamp_to_arena(player.global_position + away_dir.rotated(angle_offset) * dist, 18.0)
			if _is_teleport_pos_clear(candidate):
				_tp_target = candidate
				found = true
				break
		if not found:
			for anchor: Vector2 in ANCHOR_POINTS:
				var fallback_pos: Vector2 = clamp_to_arena(room_origin + anchor, 18.0)
				if _is_teleport_pos_clear(fallback_pos):
					_tp_target = fallback_pos
					found = true
					break
		if not found:
			_tp_target = global_position
	else:
		_tp_target = get_arena_center()

	velocity = Vector2.ZERO
	_move_state = MoveState.TP_TELEGRAPH
	_state_timer = TP_TELEGRAPH_TIME
	trigger_action_squash()
	AudioManager.play_sfx("melee_windup", 1.05, 0.5)
	queue_redraw()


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


func _execute_tp_slash(player: Node2D) -> void:
	_tp_slash_dir = _get_dir_to_player()
	_facing_dir = _tp_slash_dir
	_did_hit_tp_slash = false
	_move_state = MoveState.TP_SLASH_1
	_state_timer = TP_SLASH_DURATION
	trigger_action_squash()
	_spawn_slash_arc(_tp_slash_dir, 1.35, false)
	AudioManager.play_sfx("melee_slash", 0.98, 1.5)
	_check_tp_slash_hit(player)
	_fire_tp_needle_arc(_tp_slash_dir)


func _check_tp_slash_hit(player: Node2D) -> void:
	if _did_hit_tp_slash or player == null or not player.has_method("take_contact_damage"):
		return
	var to_p: Vector2 = player.global_position - global_position
	var p_dist: float = to_p.length()
	if p_dist <= TP_SLASH_RADIUS:
		var angle_diff: float = absf(wrapf(to_p.angle() - _tp_slash_dir.angle(), -PI, PI))
		if p_dist <= 18.0 or angle_diff <= TP_SLASH_HALF_ANGLE:
			if bool(player.call("take_contact_damage", 1)):
				_did_hit_tp_slash = true


func _fire_tp_needle_arc(base_dir: Vector2) -> void:
	var spread: float = deg_to_rad(18.0)
	for i: int in range(-1, 2):
		var dir: Vector2 = base_dir.rotated(float(i) * spread)
		BulletPool.spawn_bullet(
			global_position + dir * 14.0,
			dir,
			TP_NEEDLE_SPEED,
			1,
			BulletPool.BulletType.ENEMY_DARK,
			false
		)
	AudioManager.play_sfx("shot_dark", 1.15, -1.0, 0.08)


func _start_sniper_shot(target_world_pos: Vector2) -> void:
	var to_target: Vector2 = target_world_pos - global_position
	_sniper_dir = to_target.normalized() if to_target.length_squared() > 0.001 else Vector2.DOWN
	_sniper_active = true
	_sniper_timer = SNIPER_TELEGRAPH_TIME
	AudioManager.play_sfx("seeker_aggro", 1.35, -1.5, 0.15)
	queue_redraw()


func _update_sniper_shot(delta: float) -> void:
	if not _sniper_active:
		return
	_sniper_timer -= delta
	queue_redraw()
	if _sniper_timer <= 0.0:
		_sniper_active = false
		_sniper_type_toggle = not _sniper_type_toggle
		var b_type: BulletPool.BulletType = (
			BulletPool.BulletType.ENEMY_DARK
			if _sniper_type_toggle
			else BulletPool.BulletType.ENEMY_PASTEL
		)
		BulletPool.spawn_bullet(
			global_position + _sniper_dir * 14.0,
			_sniper_dir,
			SNIPER_SPEED,
			1,
			b_type,
			false
		)
		trigger_action_squash()
		AudioManager.play_sfx("heavy_throw", 1.2, 2.0, 0.08)
		queue_redraw()


func _update_movement(delta: float) -> void:
	var target_pos: Vector2 = room_origin + ANCHOR_POINTS[_target_anchor_idx]
	var player: Node2D = get_player()
	var look_x: float = (player.global_position.x - global_position.x) if player != null else _facing_dir.x

	match _move_state:
		MoveState.MOVING:
			_move_elapsed += delta
			var to_target: Vector2 = target_pos - global_position
			if to_target.length() <= 6.0 or _move_elapsed >= MOVE_TIMEOUT:
				velocity = Vector2.ZERO
				_move_state = MoveState.HOLDING
				_state_timer = ANCHOR_HOLD_P1 if not is_phase_two else ANCHOR_HOLD_P2
				set_boss_anim(IDLE_TEX, 5, 1, 6.5, delta)
				update_boss_motion_visuals(delta, Vector2.ZERO, look_x, false)
				return
			var dir: Vector2 = to_target.normalized()
			_facing_dir = dir
			var speed: float = WALK_SPEED_P1 if not is_phase_two else WALK_SPEED_P2
			velocity = dir * speed
			move_and_slide()
			global_position = clamp_to_arena(global_position, 14.0)
			set_boss_anim(WALK_TEX, 6, 1, 7.5, delta)
			update_boss_motion_visuals(delta, velocity, look_x, true)

		MoveState.HOLDING:
			velocity = Vector2.ZERO
			_state_timer -= delta
			set_boss_anim(IDLE_TEX, 5, 1, 6.5, delta)
			update_boss_motion_visuals(delta, Vector2.ZERO, look_x, false)
			if _state_timer <= 0.0:
				_pick_next_anchor()
				_moves_until_dash -= 1
				if _moves_until_dash <= 0:
					_moves_until_dash = 2
					_move_state = MoveState.DASH_WINDUP
					_state_timer = DASH_TELEGRAPH_TIME
					trigger_action_squash()
					AudioManager.play_sfx("melee_windup", 1.1, -2.0, 0.1)
				else:
					_move_state = MoveState.MOVING
					_move_elapsed = 0.0

		MoveState.DASH_WINDUP:
			velocity = Vector2.ZERO
			_state_timer -= delta
			var windup_dir: Vector2 = (target_pos - global_position).normalized()
			if windup_dir.length_squared() > 0.0:
				_facing_dir = windup_dir
			set_boss_anim(IDLE_TEX, 5, 1, 8.0, delta)
			update_boss_motion_visuals(delta, Vector2.ZERO, _facing_dir.x, false)
			if _state_timer <= 0.0:
				_move_state = MoveState.DASHING
				_move_elapsed = 0.0
				_dash_ghost_timer = 0.0
				trigger_action_squash()
				_spawn_dash_ghost()
				AudioManager.play_sfx("dash", 1.0, 0.0)

		MoveState.DASHING:
			_move_elapsed += delta
			var to_target: Vector2 = target_pos - global_position
			if to_target.length() <= 8.0 or _move_elapsed >= 1.2:
				global_position = clamp_to_arena(target_pos, 14.0)
				velocity = Vector2.ZERO
				_move_state = MoveState.HOLDING
				_state_timer = ANCHOR_HOLD_P1 if not is_phase_two else ANCHOR_HOLD_P2
				set_boss_anim(IDLE_TEX, 5, 1, 6.5, delta)
				update_boss_motion_visuals(delta, Vector2.ZERO, look_x, false)
				return
			var dir: Vector2 = to_target.normalized()
			_facing_dir = dir
			var dash_speed: float = DASH_SPEED_P1 if not is_phase_two else DASH_SPEED_P2
			velocity = dir * dash_speed
			move_and_slide()
			global_position = clamp_to_arena(global_position, 14.0)

			_dash_ghost_timer -= delta
			if _dash_ghost_timer <= 0.0:
				_dash_ghost_timer = 0.07
				_spawn_dash_ghost()

			set_boss_anim(WALK_TEX, 6, 1, 8.0, delta)
			update_boss_motion_visuals(delta, velocity, look_x, true)

		MoveState.TP_TELEGRAPH:
			velocity = Vector2.ZERO
			_state_timer -= delta
			set_boss_anim(IDLE_TEX, 5, 1, 9.0, delta)
			update_boss_motion_visuals(delta, Vector2.ZERO, look_x, false)
			queue_redraw()
			if _state_timer <= 0.0:
				_spawn_dash_ghost()
				global_position = _tp_target
				AudioManager.play_sfx("tanuki_vanish", 0.95, 1.0)
				queue_redraw()
				_execute_tp_slash(player)

		MoveState.TP_SLASH_1:
			velocity = Vector2.ZERO
			_state_timer -= delta
			set_boss_anim(IDLE_TEX, 5, 1, 10.0, delta)
			update_boss_motion_visuals(delta, Vector2.ZERO, _tp_slash_dir.x, false)
			_check_tp_slash_hit(player)
			if _state_timer <= 0.0:
				_move_state = MoveState.HOLDING
				_state_timer = 1.15
				_tp_combo_timer = TP_COMBO_INTERVAL_P1 if not is_phase_two else TP_COMBO_INTERVAL_P2


func _pick_next_anchor() -> void:
	var candidates: Array[int] = []
	for i: int in range(ANCHOR_POINTS.size()):
		if i != _target_anchor_idx:
			candidates.append(i)
	if not candidates.is_empty():
		_target_anchor_idx = candidates[randi() % candidates.size()]


func _spawn_dash_ghost() -> void:
	if _sprite == null or not _sprite.visible or _sprite.texture == null:
		return
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.hframes = _sprite.hframes
	ghost.vframes = _sprite.vframes
	ghost.frame_coords = _sprite.frame_coords
	ghost.flip_h = _sprite.flip_h
	ghost.scale = _sprite.scale
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_position = global_position + _sprite.position
	ghost.modulate = Color(1.0, 0.35, 0.65, 0.5)
	ghost.z_index = z_index - 1
	ghost.z_as_relative = false
	parent_node.add_child(ghost)

	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.2)
	tween.tween_callback(ghost.queue_free)


func _spawn_slash_arc(dir: Vector2, fx_scale: float, mirror: bool) -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var fx := Sprite2D.new()
	fx.texture = SLASH_FX_TEX
	fx.hframes = 6
	fx.vframes = 1
	fx.frame = 0
	fx.flip_h = mirror
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = global_position + dir * 20.0
	fx.rotation = dir.angle() - PI * 0.5
	fx.scale = Vector2(fx_scale, fx_scale)
	fx.modulate = Color(1.5, 0.22, 0.78, 0.98)
	fx.z_index = 12
	fx.z_as_relative = false
	parent_node.add_child(fx)

	var tween: Tween = fx.create_tween()
	tween.set_parallel(true)
	tween.tween_method(
		func(v: float) -> void:
			if is_instance_valid(fx):
				fx.frame = clampi(int(v), 0, 5),
		0.0,
		5.9,
		0.22
	)
	tween.tween_property(fx, "modulate:a", 0.0, 0.1).set_delay(0.12)
	tween.chain().tween_callback(fx.queue_free)


func _check_anti_cheese(delta: float) -> void:
	if _anti_cheese_cooldown > 0.0:
		_anti_cheese_cooldown = maxf(0.0, _anti_cheese_cooldown - delta)
		return

	var player: Node2D = get_player()
	if player == null:
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist: float = to_player.length()
	var is_too_close: bool = dist < ANTI_CHEESE_RADIUS
	var is_behind: bool = (
		dist > 0.01
		and dist < ANTI_CHEESE_BEHIND_RANGE
		and (to_player / dist).dot(_facing_dir) < -0.35
	)

	if is_too_close or is_behind:
		var base_angle: float = to_player.angle() if dist > 0.01 else 0.0
		_fire_anti_cheese_ring(base_angle)
		if dist > 0.01:
			_facing_dir = to_player / dist
		trigger_action_squash()
		_anti_cheese_cooldown = ANTI_CHEESE_COOLDOWN_P1 if not is_phase_two else ANTI_CHEESE_COOLDOWN_P2


func _fire_anti_cheese_ring(base_angle: float) -> void:
	for i: int in range(ANTI_CHEESE_COUNT):
		var angle: float = base_angle + (TAU / float(ANTI_CHEESE_COUNT)) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		var b_type: BulletPool.BulletType = (
			BulletPool.BulletType.ENEMY_PASTEL
			if (i % 2 == 0)
			else BulletPool.BulletType.ENEMY_DARK
		)
		BulletPool.spawn_bullet(
			global_position + dir * 12.0,
			dir,
			ANTI_CHEESE_SPEED,
			1,
			b_type,
			false
		)
	AudioManager.play_sfx("shot_dark", 0.9, -2.0, 0.1)


func _fire_aimed_fan() -> void:
	var dir_to_player: Vector2 = _get_dir_to_player()
	_aimed_type_toggle = not _aimed_type_toggle
	var b_type: BulletPool.BulletType = (
		BulletPool.BulletType.ENEMY_DARK
		if _aimed_type_toggle
		else BulletPool.BulletType.ENEMY_PASTEL
	)
	var spread: float = deg_to_rad(12.0)
	for i: int in range(-1, 2):
		var dir: Vector2 = dir_to_player.rotated(float(i) * spread)
		BulletPool.spawn_bullet(
			global_position + dir * 14.0,
			dir,
			AIMED_FAN_SPEED,
			1,
			b_type,
			false
		)
	trigger_action_squash()
	AudioManager.play_sfx("shot_pastel" if b_type == BulletPool.BulletType.ENEMY_PASTEL else "shot_dark", 1.0, -3.0, 0.08)


func _fire_phase_wall() -> void:
	# Fires a double staggered horizontal wall with a wide 2-column pass-through gap + sniper laser aimed through it.
	var player: Node2D = get_player()
	var player_in_top_half: bool = (
		player != null and player.global_position.y < room_origin.y + ARENA_CENTER.y
	)
	var wall_y: float = 216.0 if player_in_top_half else 52.0
	var wall_dir: Vector2 = Vector2.UP if player_in_top_half else Vector2.DOWN

	var gap_col: int = randi_range(2, 8)
	var start_x: float = 50.0
	var step_x: float = 34.0
	for row: int in range(2):
		var row_y: float = wall_y - wall_dir.y * (float(row) * 20.0)
		for col: int in range(12):
			if col == gap_col or col == gap_col + 1:
				continue
			var spawn_pos := room_origin + Vector2(start_x + float(col) * step_x, row_y)
			var b_type: BulletPool.BulletType = (
				BulletPool.BulletType.ENEMY_PASTEL
				if ((col + row) % 2 == 0)
				else BulletPool.BulletType.ENEMY_DARK
			)
			BulletPool.spawn_bullet(spawn_pos, wall_dir, P1_WALL_SPEED, 1, b_type, false)

	var gap_x: float = room_origin.x + start_x + (float(gap_col) + 0.5) * step_x
	var target_y: float = player.global_position.y if player != null else (room_origin.y + ARENA_CENTER.y)
	_start_sniper_shot(Vector2(gap_x, target_y))
	trigger_action_squash()
	AudioManager.play_sfx("shot_pastel", 0.9, -2.0, 0.08)


func _fire_letter_x() -> void:
	var dir_to_player: Vector2 = _get_dir_to_player()
	var perp := Vector2(-dir_to_player.y, dir_to_player.x)
	var offsets: Array[Vector2] = [
		Vector2(-12, -12), Vector2(12, -12), Vector2(0, 0), Vector2(-12, 12), Vector2(12, 12),
	]
	for side: float in [-1.0, 1.0]:
		var wall_center: Vector2 = global_position + dir_to_player * 14.0 + perp * (side * 48.0)
		for off: Vector2 in offsets:
			BulletPool.spawn_bullet(
				wall_center + off,
				dir_to_player,
				LETTER_X_SPEED,
				1,
				BulletPool.BulletType.ENEMY_DARK,
				false
			)
	_start_sniper_shot(global_position + dir_to_player * 140.0)
	trigger_action_squash()
	AudioManager.play_sfx("shot_dark", 0.95, -2.0, 0.08)


func _fire_letter_h() -> void:
	var dir_to_player: Vector2 = _get_dir_to_player()
	var perp := Vector2(-dir_to_player.y, dir_to_player.x)
	var offsets: Array[Vector2] = [
		Vector2(-10, -12), Vector2(-10, 0), Vector2(-10, 12),
		Vector2(10, -12), Vector2(10, 0), Vector2(10, 12),
	]
	for side: float in [-1.0, 1.0]:
		var wall_center: Vector2 = global_position + dir_to_player * 14.0 + perp * (side * 48.0)
		for off: Vector2 in offsets:
			BulletPool.spawn_bullet(
				wall_center + off,
				dir_to_player,
				LETTER_H_SPEED,
				1,
				BulletPool.BulletType.ENEMY_PASTEL,
				false
			)
	_start_sniper_shot(global_position + dir_to_player * 140.0)
	trigger_action_squash()
	AudioManager.play_sfx("shot_pastel", 0.95, -2.0, 0.08)


func _get_dir_to_player() -> Vector2:
	var player: Node2D = get_player()
	if player != null:
		var to_player: Vector2 = player.global_position - global_position
		if to_player.length_squared() > 0.0:
			return to_player.normalized()
	return Vector2.DOWN


func _draw() -> void:
	if is_dying or _is_dying:
		return

	if _move_state == MoveState.TP_TELEGRAPH:
		var t: float = 1.0 - clampf(_state_timer / TP_TELEGRAPH_TIME, 0.0, 1.0)
		var local_tp: Vector2 = to_local(_tp_target)
		draw_circle(local_tp, 14.0, Color(0.95, 0.15, 0.55, lerpf(0.15, 0.4, t)))
		draw_arc(local_tp, lerpf(24.0, 10.0, t), 0.0, TAU, 24, Color(1.0, 0.35, 0.7, 0.95), 1.8)
		draw_line(local_tp + Vector2(-8.0, 0.0), local_tp + Vector2(8.0, 0.0), Color(1.0, 0.9, 0.95, 0.9), 1.2)
		draw_line(local_tp + Vector2(0.0, -8.0), local_tp + Vector2(0.0, 8.0), Color(1.0, 0.9, 0.95, 0.9), 1.2)

	if _sniper_active:
		var st: float = 1.0 - clampf(_sniper_timer / SNIPER_TELEGRAPH_TIME, 0.0, 1.0)
		var beam_end: Vector2 = _sniper_dir * 340.0
		var beam_color: Color = Color(1.0, 0.2, 0.35, lerpf(0.35, 0.95, st))
		draw_line(Vector2.ZERO, beam_end, beam_color, lerpf(1.2, 2.6, st))
		draw_line(Vector2.ZERO, beam_end, Color(1.0, 0.95, 0.95, lerpf(0.25, 0.75, st)), 0.8)
