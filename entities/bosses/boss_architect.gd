extends BaseBoss
## Final Boss: Первородный Дух SHIFT -> [ ] (440 HP).
## Unique mechanic Forced [ ]: every 6.5s plays a 1.0s warning chime/visual, forcibly toggles player phase,
## and immediately fires a 7-bullet fan of the opposite (dangerous) phase.
## Features Phantom Blitz (4 diagonal dashes dropping delayed cross-exploding mines),
## close-range circular scythe slash ("Жатва Вырезанного Слова"), and Final Fury (<40% HP).

const CIRCULAR_SLASH_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Slash/SpriteSheetCircular.png")
const TWO_FACED_DUMMY_SCENE: PackedScene = preload("res://entities/enemies/two_faced_dummy.tscn")
const IDLE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/GiantSpirit/Idle.png")
const HIT_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/GiantSpirit/Hit.png")

const FORCED_INTERVAL: float = 9.5
const FORCED_WARNING_TIME: float = 1.0
const PHASE_SWITCH_INTERVAL: float = 8.0
const TELEPORT_INTERVAL_P1: float = 4.3
const TELEPORT_INTERVAL_P2: float = 3.2
const ATTACK_INTERVAL_P1: float = 1.50
const ATTACK_INTERVAL_P2: float = 1.20

const PASTEL_CIRCLE_SPEED: float = 86.0
const DARK_FAN_SPEED: float = 142.0
const TELEPORT_PASTEL_FAN_SPEED: float = 110.0
const FORCED_FAN_SPEED: float = 135.0

const BLITZ_INTERVAL_P1: float = 8.4
const BLITZ_INTERVAL_P2: float = 6.6
const BLITZ_TELEGRAPH_TIME: float = 0.32
const BLITZ_DASH_SPEED: float = 320.0
const BLITZ_MINE_DROP_INTERVAL: float = 0.16
const MINE_DELAY: float = 1.0
const MINE_BULLET_SPEED: float = 102.0

const SCYTHE_TRIGGER_RANGE: float = 64.0
const SCYTHE_RADIUS: float = 54.0
const SCYTHE_WINDUP_TIME: float = 0.32
const SCYTHE_COOLDOWN_P1: float = 4.3
const SCYTHE_COOLDOWN_P2: float = 3.1
const SCYTHE_WAVE_SPEED: float = 118.0

const FURY_SPIRAL_INTERVAL: float = 0.60
const FURY_AIMED_INTERVAL: float = 1.55
const FURY_SPIRAL_SPEED: float = 88.0
const FURY_AIMED_SPEED: float = 135.0

const BLITZ_CORNERS: Array[Vector2] = [
	Vector2(76.0, 62.0),   # Top-Left
	Vector2(404.0, 210.0), # Bottom-Right
	Vector2(404.0, 62.0),  # Top-Right
	Vector2(76.0, 210.0),  # Bottom-Left
]

enum State { HOVER, BLITZ_TELEGRAPH, BLITZ_DASH, SCYTHE_WINDUP }

var _state: State = State.HOVER
var _state_timer: float = 0.0

var _forced_timer: float = FORCED_INTERVAL
var _is_warning_forced: bool = false
var _warning_timer: float = 0.0

var _self_phase_timer: float = PHASE_SWITCH_INTERVAL
var _teleport_timer: float = TELEPORT_INTERVAL_P1
var _attack_timer: float = 0.9
var _attack_step: int = 0

var _blitz_timer: float = 4.2
var _blitz_targets: Array[Vector2] = []
var _blitz_step: int = 0
var _blitz_target_pos: Vector2 = Vector2.ZERO
var _blitz_ghost_timer: float = 0.0
var _blitz_mine_timer: float = 0.0
var _mine_diag_toggle: bool = false
var _mines: Array[Dictionary] = []

var _scythe_cooldown: float = 1.5

var _final_fury: bool = false
var _fury_spiral_timer: float = 0.2
var _fury_aimed_timer: float = 0.6
var _fury_spiral_angle: float = 0.0
var _fury_aimed_toggle: bool = false
var _summoned_minions: Array[Node2D] = []

var _anchor_pos: Vector2 = Vector2.ZERO
var _hover_time: float = 0.0
var _flare_anim_timer: float = 0.0
var _last_spot_idx: int = 2

@onready var _warning_label: Label = $WarningLabel


func _on_boss_ready() -> void:
	boss_name_key = "boss_architect"
	boss_name = GameState.tc(boss_name_key)
	max_hp = 290.0
	enemy_phase = HealthComponent.EnemyPhase.PASTEL
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	configure_boss_sprite(IDLE_TEX, 5, 1, Vector2(0.9, 0.9))
	_apply_phase_color()
	_anchor_pos = room_origin + Vector2(ARENA_CENTER.x, 84.0)
	global_position = _anchor_pos
	_last_spot_idx = 2
	_state = State.HOVER
	if _warning_label != null:
		_warning_label.visible = false


func _on_hp_changed(current: float, maximum: float) -> void:
	super._on_hp_changed(current, maximum)
	if not _final_fury and current > 0.0 and current < maximum * 0.4:
		_enter_final_fury()


func _enter_phase_two() -> void:
	_teleport_timer = minf(_teleport_timer, 0.65)
	_attack_timer = minf(_attack_timer, 0.45)
	_blitz_timer = minf(_blitz_timer, 1.5)
	_flare_anim_timer = 0.24
	trigger_action_squash()
	show_emote("rage", 0.55)
	AudioManager.play_sfx("phase_switch", 0.85, 1.5)


func _enter_final_fury() -> void:
	_final_fury = true
	_fury_spiral_timer = 0.15
	_fury_aimed_timer = 0.55
	_flare_anim_timer = 0.3
	trigger_action_squash()
	show_emote("skull", 0.6)
	_trigger_camera_shake(5.0, 0.35)
	AudioManager.play_sfx("caps_burst", 0.85, 2.0)

	var parent_node: Node = get_parent()
	if parent_node != null and not has_live_minions(_summoned_minions):
		var center: Vector2 = get_arena_center()
		_spawn_minion(TWO_FACED_DUMMY_SCENE, center + Vector2(0.0, -56.0), parent_node)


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
	_is_warning_forced = false
	_state = State.HOVER
	_mines.clear()
	if _warning_label != null:
		_warning_label.visible = false
	for minion: Node2D in _summoned_minions:
		if is_instance_valid(minion) and not minion.is_queued_for_deletion():
			minion.queue_free()
	_summoned_minions.clear()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_dying or _is_dying:
		return

	_handle_self_phase_switch(delta)
	_handle_forced_shift(delta)
	_update_mines(delta)
	_scythe_cooldown = maxf(0.0, _scythe_cooldown - delta)

	match _state:
		State.HOVER:
			_handle_hover_and_anim(delta)
			_handle_teleport(delta)
			if _final_fury:
				_handle_final_fury_attacks(delta)
			else:
				_handle_attacks(delta)

			var player: Node2D = get_player()
			if (
				player != null
				and _scythe_cooldown <= 0.0
				and global_position.distance_to(player.global_position) <= SCYTHE_TRIGGER_RANGE
			):
				_start_scythe_windup()
				return

			_blitz_timer -= delta
			if _blitz_timer <= 0.0:
				_start_phantom_blitz()

		State.BLITZ_TELEGRAPH:
			_process_blitz_telegraph(delta)

		State.BLITZ_DASH:
			_process_blitz_dash(delta)

		State.SCYTHE_WINDUP:
			_process_scythe_windup(delta)


func _handle_hover_and_anim(delta: float) -> void:
	var prev_pos: Vector2 = global_position
	_hover_time += delta
	var target_pos: Vector2 = _anchor_pos + Vector2(
		cos(_hover_time * 1.4) * 14.0,
		sin(_hover_time * 2.2) * 8.0
	)
	global_position = clamp_to_arena(target_pos, 16.0)
	var hover_vel: Vector2 = (global_position - prev_pos) / maxf(delta, 0.0001)

	if _flare_anim_timer > 0.0:
		_flare_anim_timer = maxf(0.0, _flare_anim_timer - delta)
		set_boss_anim(HIT_TEX, 3, 1, 8.5, delta)
	else:
		set_boss_anim(IDLE_TEX, 5, 1, 7.5 if not is_phase_two else 8.5, delta)

	var player: Node2D = get_player()
	var look_dir_x: float = (player.global_position.x - global_position.x) if player != null else hover_vel.x
	update_boss_motion_visuals(delta, Vector2.ZERO, look_dir_x, true)


func _handle_self_phase_switch(delta: float) -> void:
	_self_phase_timer -= delta
	if _self_phase_timer <= 0.0:
		_self_phase_timer = PHASE_SWITCH_INTERVAL
		var next_phase: HealthComponent.EnemyPhase = (
			HealthComponent.EnemyPhase.DARK
			if enemy_phase == HealthComponent.EnemyPhase.PASTEL
			else HealthComponent.EnemyPhase.PASTEL
		)
		set_enemy_phase(next_phase)
		AudioManager.play_sfx("phase_switch", 1.15, -2.0)


func _handle_forced_shift(delta: float) -> void:
	if _is_warning_forced:
		_warning_timer -= delta
		queue_redraw()
		if _warning_timer <= 0.0:
			_is_warning_forced = false
			if _warning_label != null:
				_warning_label.visible = false
			queue_redraw()
			_flare_anim_timer = 0.24
			trigger_action_squash()
			GameState.force_toggle_phase()
			AudioManager.play_sfx("caps_burst", 1.2, 0.0)
			_fire_forced_counter_fan()
		return

	_forced_timer -= delta
	if _forced_timer <= 0.0:
		_forced_timer = FORCED_INTERVAL
		_is_warning_forced = true
		_warning_timer = FORCED_WARNING_TIME
		_flare_anim_timer = 0.22
		if _warning_label != null:
			_warning_label.text = GameState.tc("boss_forced_shift_warn")
			_warning_label.visible = true
		AudioManager.play_sfx("seeker_aggro", 1.3, 1.5)
		queue_redraw()


func _fire_forced_counter_fan() -> void:
	var dir_to_player: Vector2 = _get_dir_to_player()
	var counter_type: BulletPool.BulletType = (
		BulletPool.BulletType.ENEMY_DARK
		if GameState.current_phase == GameState.Phase.PASTEL
		else BulletPool.BulletType.ENEMY_PASTEL
	)
	var step_rad: float = deg_to_rad(13.0)
	for i: int in range(-2, 3):
		var dir: Vector2 = dir_to_player.rotated(float(i) * step_rad)
		BulletPool.spawn_bullet(
			global_position + dir * 14.0,
			dir,
			FORCED_FAN_SPEED,
			1,
			counter_type,
			false
		)


func _handle_teleport(delta: float) -> void:
	_teleport_timer -= delta
	if _teleport_timer > 0.0:
		return

	_teleport_timer = TELEPORT_INTERVAL_P1 if not is_phase_two else TELEPORT_INTERVAL_P2
	var spots: Array[Vector2] = [
		Vector2(100.0, 80.0),
		Vector2(380.0, 80.0),
		Vector2(240.0, 72.0),
		Vector2(120.0, 180.0),
		Vector2(360.0, 180.0),
	]

	var player: Node2D = get_player()
	var preferred: Array[int] = []
	var fallback: Array[int] = []
	for i: int in range(spots.size()):
		if i == _last_spot_idx:
			continue
		fallback.append(i)
		if player == null or (room_origin + spots[i]).distance_to(player.global_position) >= 60.0:
			preferred.append(i)

	var pool: Array[int] = preferred if not preferred.is_empty() else fallback
	var chosen_idx: int = pool[randi() % pool.size()] if not pool.is_empty() else 0
	_last_spot_idx = chosen_idx
	_anchor_pos = room_origin + spots[chosen_idx]
	_spawn_dash_ghost()
	global_position = clamp_to_arena(
		_anchor_pos + Vector2(cos(_hover_time * 1.4) * 14.0, sin(_hover_time * 2.2) * 8.0),
		16.0
	)
	_flare_anim_timer = 0.24
	trigger_action_squash()
	AudioManager.play_sfx("tanuki_vanish", 1.05, 0.0)

	if is_phase_two:
		_fire_teleport_cross_fans()


func _handle_attacks(delta: float) -> void:
	_attack_timer -= delta
	if _attack_timer > 0.0:
		return

	_attack_timer = ATTACK_INTERVAL_P1 if not is_phase_two else ATTACK_INTERVAL_P2
	_attack_step = (_attack_step + 1) % 2
	if _attack_step == 0:
		_fire_pastel_circle()
		AudioManager.play_sfx("shot_pastel", 0.95, -2.5, 0.08)
	else:
		_fire_dark_cross_fans()
		AudioManager.play_sfx("shot_dark", 1.0, -2.0, 0.08)
	trigger_action_squash()


func _handle_final_fury_attacks(delta: float) -> void:
	_fury_spiral_timer -= delta
	if _fury_spiral_timer <= 0.0:
		_fury_spiral_timer = FURY_SPIRAL_INTERVAL
		_fury_spiral_angle = wrapf(_fury_spiral_angle + 0.38, 0.0, TAU)
		for i: int in range(3):
			var p_angle: float = _fury_spiral_angle + (TAU / 3.0) * float(i)
			var p_dir := Vector2(cos(p_angle), sin(p_angle))
			BulletPool.spawn_bullet(
				global_position + p_dir * 14.0,
				p_dir,
				FURY_SPIRAL_SPEED,
				1,
				BulletPool.BulletType.ENEMY_PASTEL,
				false
			)
			var d_angle: float = p_angle + (TAU / 6.0)
			var d_dir := Vector2(cos(d_angle), sin(d_angle))
			BulletPool.spawn_bullet(
				global_position + d_dir * 14.0,
				d_dir,
				FURY_SPIRAL_SPEED,
				1,
				BulletPool.BulletType.ENEMY_DARK,
				false
			)
		AudioManager.play_sfx("shot_pastel", 1.15, -4.0, 0.14)

	_fury_aimed_timer -= delta
	if _fury_aimed_timer <= 0.0:
		_fury_aimed_timer = FURY_AIMED_INTERVAL
		_fury_aimed_toggle = not _fury_aimed_toggle
		var b_type: BulletPool.BulletType = (
			BulletPool.BulletType.ENEMY_DARK
			if _fury_aimed_toggle
			else BulletPool.BulletType.ENEMY_PASTEL
		)
		var dir_to_player: Vector2 = _get_dir_to_player()
		var spread: float = deg_to_rad(13.0)
		for i: float in [-0.5, 0.5]:
			var dir: Vector2 = dir_to_player.rotated(i * spread)
			BulletPool.spawn_bullet(
				global_position + dir * 14.0,
				dir,
				FURY_AIMED_SPEED,
				1,
				b_type,
				false
			)
		trigger_action_squash()
		AudioManager.play_sfx("shot_dark", 1.1, -2.0, 0.12)


func _start_phantom_blitz() -> void:
	# Start at the corner farthest from current position so Dash 1 cuts diagonally across the arena.
	var best_idx: int = 0
	var best_dist_sq: float = -1.0
	for i: int in range(BLITZ_CORNERS.size()):
		var world_corner: Vector2 = room_origin + BLITZ_CORNERS[i]
		var d_sq: float = global_position.distance_squared_to(world_corner)
		if d_sq > best_dist_sq:
			best_dist_sq = d_sq
			best_idx = i

	_blitz_targets.clear()
	var dash_count: int = 2 if not is_phase_two else 3
	for offset: int in range(dash_count):
		var idx: int = (best_idx + offset) % BLITZ_CORNERS.size()
		_blitz_targets.append(clamp_to_arena(room_origin + BLITZ_CORNERS[idx], 16.0))

	_blitz_step = 0
	_begin_blitz_telegraph()


func _begin_blitz_telegraph() -> void:
	_blitz_target_pos = _blitz_targets[_blitz_step]
	_state = State.BLITZ_TELEGRAPH
	_state_timer = BLITZ_TELEGRAPH_TIME
	velocity = Vector2.ZERO
	trigger_action_squash()
	AudioManager.play_sfx("melee_windup", 1.15 + float(_blitz_step) * 0.08, -1.0)
	queue_redraw()


func _process_blitz_telegraph(delta: float) -> void:
	_state_timer -= delta
	var look_x: float = _blitz_target_pos.x - global_position.x
	set_boss_anim(HIT_TEX, 3, 1, 9.0, delta)
	update_boss_motion_visuals(delta, Vector2.ZERO, look_x, false)
	queue_redraw()
	if _state_timer <= 0.0:
		_state = State.BLITZ_DASH
		_state_timer = 1.1
		_blitz_ghost_timer = 0.0
		_blitz_mine_timer = 0.03
		_spawn_dash_ghost()
		AudioManager.play_sfx("dash", 1.25 + float(_blitz_step) * 0.06, 1.0)
		queue_redraw()


func _process_blitz_dash(delta: float) -> void:
	_state_timer -= delta
	var to_target: Vector2 = _blitz_target_pos - global_position
	var dist: float = to_target.length()
	if dist <= 12.0 or _state_timer <= 0.0:
		global_position = _blitz_target_pos
		velocity = Vector2.ZERO
		_blitz_step += 1
		if _blitz_step < _blitz_targets.size():
			_begin_blitz_telegraph()
		else:
			_anchor_pos = global_position
			_state = State.HOVER
			_blitz_timer = BLITZ_INTERVAL_P1 if not is_phase_two else BLITZ_INTERVAL_P2
			_attack_timer = maxf(_attack_timer, 1.2)
			queue_redraw()
		return

	var dir: Vector2 = to_target / dist
	velocity = dir * BLITZ_DASH_SPEED
	move_and_slide()
	global_position = clamp_to_arena(global_position, 16.0)
	set_boss_anim(HIT_TEX, 3, 1, 10.0, delta)
	update_boss_motion_visuals(delta, velocity, dir.x, true)

	_blitz_ghost_timer -= delta
	if _blitz_ghost_timer <= 0.0:
		_blitz_ghost_timer = 0.055
		_spawn_dash_ghost()

	_blitz_mine_timer -= delta
	if _blitz_mine_timer <= 0.0:
		_blitz_mine_timer = BLITZ_MINE_DROP_INTERVAL
		_mine_diag_toggle = not _mine_diag_toggle
		_mines.append({
			"pos": global_position,
			"timer": MINE_DELAY,
			"diag": _mine_diag_toggle,
		})
		queue_redraw()


func _update_mines(delta: float) -> void:
	if _mines.is_empty():
		return
	var remaining: Array[Dictionary] = []
	for m: Dictionary in _mines:
		var t: float = float(m["timer"]) - delta
		if t <= 0.0:
			_detonate_mine(m["pos"] as Vector2, bool(m["diag"]))
		else:
			m["timer"] = t
			remaining.append(m)
	_mines = remaining
	queue_redraw()


func _detonate_mine(pos: Vector2, diag: bool) -> void:
	var base_offset: float = PI * 0.25 if diag else 0.0
	for i: int in range(4):
		var angle: float = base_offset + (PI * 0.5) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		var b_type: BulletPool.BulletType = (
			BulletPool.BulletType.ENEMY_PASTEL
			if (i % 2 == 0)
			else BulletPool.BulletType.ENEMY_DARK
		)
		BulletPool.spawn_bullet(pos, dir, MINE_BULLET_SPEED, 1, b_type, false)
	AudioManager.play_sfx("shot_double", 1.1, -2.0, 0.08)


func _start_scythe_windup() -> void:
	_state = State.SCYTHE_WINDUP
	_state_timer = SCYTHE_WINDUP_TIME
	velocity = Vector2.ZERO
	trigger_action_squash()
	AudioManager.play_sfx("melee_windup", 0.8, 1.5)
	queue_redraw()


func _process_scythe_windup(delta: float) -> void:
	_state_timer -= delta
	var player: Node2D = get_player()
	var look_x: float = (player.global_position.x - global_position.x) if player != null else 0.0
	set_boss_anim(HIT_TEX, 3, 1, 10.0, delta)
	update_boss_motion_visuals(delta, Vector2.ZERO, look_x, false)
	queue_redraw()

	if _state_timer <= 0.0:
		_execute_scythe_harvest(player)
		_scythe_cooldown = SCYTHE_COOLDOWN_P1 if not is_phase_two else SCYTHE_COOLDOWN_P2
		_anchor_pos = global_position
		_state = State.HOVER
		queue_redraw()


func _execute_scythe_harvest(player: Node2D) -> void:
	_spawn_circular_scythe_fx()
	AudioManager.play_sfx("melee_slash", 0.75, 2.5)
	_trigger_camera_shake(3.5, 0.18)
	trigger_action_squash()

	if player != null and player.global_position.distance_to(global_position) <= SCYTHE_RADIUS:
		if player.has_method("take_contact_damage"):
			player.call("take_contact_damage", 1)
		var push: Vector2 = player.global_position - global_position
		var push_dir: Vector2 = push.normalized() if push.length_squared() > 0.001 else Vector2.DOWN
		if player is CharacterBody2D:
			(player as CharacterBody2D).move_and_collide(push_dir * 32.0)
		else:
			player.global_position = clamp_to_arena(player.global_position + push_dir * 32.0, 12.0)

	for i: int in range(12):
		var angle: float = (TAU / 12.0) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		var b_type: BulletPool.BulletType = (
			BulletPool.BulletType.ENEMY_PASTEL
			if (i % 2 == 0)
			else BulletPool.BulletType.ENEMY_DARK
		)
		BulletPool.spawn_bullet(
			global_position + dir * 14.0,
			dir,
			SCYTHE_WAVE_SPEED,
			1,
			b_type,
			false
		)


func _spawn_circular_scythe_fx() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var fx := Sprite2D.new()
	fx.texture = CIRCULAR_SLASH_TEX
	fx.hframes = 6
	fx.vframes = 1
	fx.frame = 0
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = global_position
	fx.scale = Vector2(1.75, 1.75)
	fx.modulate = Color(1.45, 0.35, 0.95, 0.98)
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
		0.26
	)
	tween.tween_property(fx, "modulate:a", 0.0, 0.12).set_delay(0.14)
	tween.chain().tween_callback(fx.queue_free)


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
	ghost.modulate = Color(0.9, 0.4, 1.0, 0.55)
	ghost.z_index = z_index - 1
	ghost.z_as_relative = false
	parent_node.add_child(ghost)

	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tween.tween_callback(ghost.queue_free)


func _fire_pastel_circle() -> void:
	var count: int = 10 if not is_phase_two else 14
	var offset: float = randf() * TAU
	for i: int in range(count):
		var angle: float = offset + (TAU / float(count)) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		BulletPool.spawn_bullet(
			global_position + dir * 14.0,
			dir,
			PASTEL_CIRCLE_SPEED,
			1,
			BulletPool.BulletType.ENEMY_PASTEL,
			false
		)


func _fire_dark_cross_fans() -> void:
	var base_angles: Array[float] = [0.0, PI * 0.5, PI, PI * 1.5]
	if is_phase_two:
		base_angles.clear()
		for i: int in range(6):
			base_angles.append((TAU / 6.0) * float(i))

	_spawn_angle_fans(base_angles, DARK_FAN_SPEED, BulletPool.BulletType.ENEMY_DARK)


func _fire_teleport_cross_fans() -> void:
	var cardinal_angles: Array[float] = [0.0, PI * 0.5, PI, PI * 1.5]
	var diagonal_angles: Array[float] = [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]
	_spawn_angle_fans(cardinal_angles, DARK_FAN_SPEED, BulletPool.BulletType.ENEMY_DARK)
	_spawn_angle_fans(diagonal_angles, TELEPORT_PASTEL_FAN_SPEED, BulletPool.BulletType.ENEMY_PASTEL)


func _spawn_angle_fans(base_angles: Array[float], speed: float, b_type: BulletPool.BulletType) -> void:
	var fan_spread: float = deg_to_rad(10.0)
	for base_a: float in base_angles:
		for k: float in [-0.5, 0.5]:
			var angle: float = base_a + k * fan_spread
			var dir := Vector2(cos(angle), sin(angle))
			BulletPool.spawn_bullet(
				global_position + dir * 14.0,
				dir,
				speed,
				1,
				b_type,
				false
			)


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

	for m: Dictionary in _mines:
		var local_m: Vector2 = to_local(m["pos"] as Vector2)
		var m_t: float = 1.0 - clampf(float(m["timer"]) / MINE_DELAY, 0.0, 1.0)
		draw_circle(local_m, lerpf(5.0, 9.0, m_t), Color(1.0, 0.25, 0.75, 0.45))
		draw_circle(local_m, 3.5, Color(1.0, 0.95, 0.8, 0.95))
		draw_arc(local_m, lerpf(14.0, 5.0, m_t), 0.0, TAU, 16, Color(1.0, 0.45, 0.85, 0.9), 1.4)

	if _state == State.BLITZ_TELEGRAPH:
		var bt: float = 1.0 - clampf(_state_timer / BLITZ_TELEGRAPH_TIME, 0.0, 1.0)
		var local_end: Vector2 = to_local(_blitz_target_pos)
		draw_line(Vector2.ZERO, local_end, Color(1.0, 0.3, 0.85, lerpf(0.35, 0.9, bt)), 3.0)
		draw_arc(local_end, 10.0, 0.0, TAU, 16, Color(1.0, 0.85, 0.45, 0.85), 1.5)

	if _state == State.SCYTHE_WINDUP:
		var st: float = 1.0 - clampf(_state_timer / SCYTHE_WINDUP_TIME, 0.0, 1.0)
		draw_circle(Vector2.ZERO, SCYTHE_RADIUS, Color(1.0, 0.15, 0.35, lerpf(0.12, 0.34, st)))
		draw_arc(Vector2.ZERO, SCYTHE_RADIUS, 0.0, TAU, 32, Color(1.0, 0.82, 0.32, 0.92), 2.0)
		draw_arc(Vector2.ZERO, lerpf(SCYTHE_RADIUS, 10.0, st), 0.0, TAU, 24, Color(1.0, 0.3, 0.55, 0.85), 1.5)

	if _is_warning_forced:
		var t: float = 1.0 - (_warning_timer / FORCED_WARNING_TIME)
		var radius: float = lerpf(36.0, 16.0, t)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(1.0, 0.95, 0.35, 0.95), 2.0)

		var player: Node2D = get_player()
		if player != null:
			var local_p: Vector2 = to_local(player.global_position)
			draw_arc(local_p, lerpf(24.0, 8.0, t), 0.0, TAU, 24, Color(1.0, 0.95, 0.35, 0.85), 1.5)
