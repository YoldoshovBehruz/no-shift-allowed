class_name BossOutpostCaptain
extends BaseBoss
## Act 0 Mini-Boss: Капитан Заставы (150 HP).
## Attacks: 2-3 telegraphed dash-lunges with wide katana slashes, jump-back + 7-shuriken fan,
## and Battle Cry (<50% HP) boosting anim speed +20% and summoning 2 MeleeRushers + 1 WeaponThrower.

const CAPTAIN_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/SamuraiRed/redsamurai.png")
const SLASH_FX_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Slash/SpriteSheetArc.png")
const SHURIKEN_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Projectile/Shuriken.png")
const MELEE_RUSHER_SCENE: PackedScene = preload("res://entities/enemies/melee_rusher.tscn")
const WEAPON_THROWER_SCENE: PackedScene = preload("res://entities/enemies/weapon_thrower.tscn")

const APPROACH_SPEED: float = 95.0
const DASH_TELEGRAPH_TIME: float = 0.50
const DASH_DURATION: float = 0.20
const DASH_LUNGE_SPEED: float = 285.0
const SLASH_DURATION: float = 0.14
const SLASH_GAP_TIME: float = 0.16
const BACKSTEP_SPEED: float = 200.0
const BACKSTEP_TIME: float = 0.32
const RECOVER_TIME_P1: float = 1.25
const RECOVER_TIME_P2: float = 1.10
const SLASH_RADIUS: float = 38.0
const SLASH_HALF_ANGLE: float = deg_to_rad(68.0)
const SHURIKEN_SPEED: float = 142.0

enum State {
	APPROACH,
	DASH_TELEGRAPH,
	DASH_LUNGE,
	DASH_SLASH,
	SLASH_GAP,
	BACKSTEP_SHURIKEN,
	RECOVER,
}

var _state: State = State.APPROACH
var _state_timer: float = 0.0
var _attack_dir: Vector2 = Vector2.LEFT
var _backstep_dir: Vector2 = Vector2.RIGHT
var _did_hit_slash: bool = false
var _do_shuriken_next: bool = false
var _dash_combo_remaining: int = 0
var _dash_combo_index: int = 0
var _anim_speed_mult: float = 1.0
var _guards_summoned: bool = false
var _summoned_guards: Array[Node2D] = []


func _on_boss_ready() -> void:
	boss_name_key = "boss_outpost_captain"
	boss_name = GameState.tc(boss_name_key)
	max_hp = 105.0
	enemy_phase = HealthComponent.EnemyPhase.BOTH
	both_color = Color(1.05, 0.96, 0.96, 1.0)
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	configure_boss_sprite(CAPTAIN_TEX, 4, 7, Vector2(1.45, 1.45))
	_apply_phase_color()

	if global_position.distance_squared_to(room_origin) < 10.0:
		global_position = room_origin + Vector2(320.0, 136.0)
	_state = State.APPROACH
	_state_timer = 0.82
	_anim_speed_mult = 1.0


func _enter_phase_two() -> void:
	_anim_speed_mult = 1.2
	trigger_action_squash()
	show_emote("rage", 0.55)
	_trigger_camera_shake(2.5, 0.2)
	AudioManager.play_sfx("seeker_aggro", 0.85, 2.0)

	if _guards_summoned or has_live_minions(_summoned_guards):
		return
	_guards_summoned = true

	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	show_emote("skull", 0.6)
	_spawn_summon(MELEE_RUSHER_SCENE, get_arena_center() + Vector2(0.0, -56.0), parent_node)


func _spawn_summon(scene: PackedScene, world_pos: Vector2, parent_node: Node) -> void:
	if scene == null or parent_node == null:
		return
	var guard: Node2D = scene.instantiate() as Node2D
	if guard == null:
		return
	if "room_origin" in guard:
		guard.set("room_origin", room_origin)
	if "arena_inset" in guard:
		guard.set("arena_inset", arena_inset)
	guard.global_position = clamp_to_arena(world_pos, 14.0)
	_summoned_guards.append(guard)
	parent_node.call_deferred("add_child", guard)


func _on_death_started() -> void:
	_state = State.RECOVER
	queue_redraw()
	for guard: Node2D in _summoned_guards:
		if is_instance_valid(guard) and not guard.is_queued_for_deletion():
			guard.queue_free()
	_summoned_guards.clear()


func _physics_process(delta: float) -> void:
	if is_dying or _is_dying:
		return

	var player: Node2D = get_player()
	var dir_to_player: Vector2 = _attack_dir
	var dist_to_player: float = 120.0
	if player != null:
		var to_p: Vector2 = player.global_position - global_position
		dist_to_player = to_p.length()
		if dist_to_player > 0.001:
			dir_to_player = to_p / dist_to_player

	match _state:
		State.APPROACH:
			_state_timer -= delta
			velocity = dir_to_player * APPROACH_SPEED
			move_and_slide()
			global_position = clamp_to_arena(global_position, 14.0)
			_drive_sheet_and_motion(delta, dir_to_player, velocity, true, false, 8.5 * _anim_speed_mult)

			if dist_to_player <= 78.0 or _state_timer <= 0.0:
				if _do_shuriken_next and dist_to_player < 110.0:
					_start_backstep_shuriken(dir_to_player)
				else:
					_start_dash_combo(dir_to_player)

		State.DASH_TELEGRAPH:
			velocity = Vector2.ZERO
			_state_timer -= delta
			if _state_timer > DASH_TELEGRAPH_TIME * 0.5:
				_attack_dir = dir_to_player
			_drive_sheet_and_motion(delta, _attack_dir, Vector2.ZERO, false, false, 6.0 * _anim_speed_mult)
			queue_redraw()
			if _state_timer <= 0.0:
				_state = State.DASH_LUNGE
				_state_timer = DASH_DURATION
				queue_redraw()
				trigger_action_squash()
				AudioManager.play_sfx("dash", 1.0 + float(_dash_combo_index) * 0.1, 0.5)

		State.DASH_LUNGE:
			velocity = _attack_dir * DASH_LUNGE_SPEED
			move_and_slide()
			global_position = clamp_to_arena(global_position, 14.0)
			_drive_sheet_and_motion(delta, _attack_dir, velocity, true, false, 11.0 * _anim_speed_mult)

			_state_timer -= delta
			if _state_timer <= 0.0:
				velocity = Vector2.ZERO
				_state = State.DASH_SLASH
				_state_timer = SLASH_DURATION
				_did_hit_slash = false
				trigger_action_squash()
				var mirror_arc: bool = (_dash_combo_index % 2) == 1
				_spawn_slash_arc(_attack_dir, 1.35, mirror_arc)
				AudioManager.play_sfx("melee_slash", 0.95 + float(_dash_combo_index) * 0.1, 1.5)
				_check_slash_hit(player, SLASH_RADIUS)

		State.DASH_SLASH:
			velocity = Vector2.ZERO
			_drive_sheet_and_motion(delta, _attack_dir, Vector2.ZERO, false, true, 10.0 * _anim_speed_mult)
			_check_slash_hit(player, SLASH_RADIUS)

			_state_timer -= delta
			if _state_timer <= 0.0:
				_dash_combo_remaining -= 1
				_dash_combo_index += 1
				if _dash_combo_remaining > 0:
					_state = State.SLASH_GAP
					_state_timer = SLASH_GAP_TIME
				else:
					_do_shuriken_next = true
					_start_backstep_shuriken(dir_to_player)

		State.SLASH_GAP:
			velocity = Vector2.ZERO
			_state_timer -= delta
			_attack_dir = dir_to_player
			_drive_sheet_and_motion(delta, _attack_dir, Vector2.ZERO, false, false, 7.0 * _anim_speed_mult)
			if _state_timer <= 0.0:
				_start_dash_telegraph(_attack_dir)

		State.BACKSTEP_SHURIKEN:
			velocity = _backstep_dir * BACKSTEP_SPEED
			move_and_slide()
			global_position = clamp_to_arena(global_position, 14.0)
			_state_timer -= delta
			var jump_t: float = 1.0 - clampf(_state_timer / BACKSTEP_TIME, 0.0, 1.0)
			_drive_sheet_and_motion(delta, dir_to_player, velocity, true, jump_t > 0.65, 9.5 * _anim_speed_mult)
			if _sprite != null:
				_sprite.position.y -= sin(jump_t * PI) * 18.0
			if _state_timer <= 0.0:
				if _sprite != null:
					_sprite.position.y = 0.0
				_fire_seven_shuriken_fan(dir_to_player)
				_do_shuriken_next = false
				_enter_recover()

		State.RECOVER:
			velocity = Vector2.ZERO
			_state_timer -= delta
			_drive_sheet_and_motion(delta, dir_to_player, Vector2.ZERO, false, false, 6.0 * _anim_speed_mult)
			if _state_timer <= 0.0:
				if _do_shuriken_next:
					_start_backstep_shuriken(dir_to_player)
				else:
					_state = State.APPROACH
					_state_timer = 0.75


func _start_dash_combo(dir: Vector2) -> void:
	_dash_combo_remaining = 2
	_dash_combo_index = 0
	_start_dash_telegraph(dir)


func _start_dash_telegraph(dir: Vector2) -> void:
	_attack_dir = dir
	_state = State.DASH_TELEGRAPH
	_state_timer = DASH_TELEGRAPH_TIME
	velocity = Vector2.ZERO
	trigger_action_squash()
	show_emote("alert", DASH_TELEGRAPH_TIME)
	AudioManager.play_sfx("melee_windup", 0.9 + float(_dash_combo_index) * 0.08, 0.5)
	queue_redraw()


func _start_backstep_shuriken(dir_to_player: Vector2) -> void:
	_attack_dir = dir_to_player
	_backstep_dir = -dir_to_player
	_state = State.BACKSTEP_SHURIKEN
	_state_timer = BACKSTEP_TIME
	trigger_action_squash()
	AudioManager.play_sfx("dash", 1.15, 0.0)


func _enter_recover() -> void:
	velocity = Vector2.ZERO
	_state = State.RECOVER
	_state_timer = RECOVER_TIME_P1 if not is_phase_two else RECOVER_TIME_P2
	queue_redraw()


func _drive_sheet_and_motion(
	delta: float,
	face_dir: Vector2,
	move_vec: Vector2,
	is_moving: bool,
	is_attacking: bool,
	fps: float
) -> void:
	update_character_sheet_anim(face_dir, delta, is_moving, is_attacking, fps)
	update_boss_motion_visuals(delta, move_vec, face_dir.x, is_moving)
	if _sprite != null:
		_sprite.flip_h = false


func _check_slash_hit(player: Node2D, radius: float) -> void:
	if _did_hit_slash or player == null or not player.has_method("take_contact_damage"):
		return
	var to_p: Vector2 = player.global_position - global_position
	var p_dist: float = to_p.length()
	if p_dist <= radius:
		var angle_diff: float = absf(wrapf(to_p.angle() - _attack_dir.angle(), -PI, PI))
		if p_dist <= 18.0 or angle_diff <= SLASH_HALF_ANGLE:
			if bool(player.call("take_contact_damage", 1)):
				_did_hit_slash = true


func _fire_seven_shuriken_fan(base_dir: Vector2) -> void:
	var step_rad: float = deg_to_rad(18.0)
	for i: int in range(-2, 3):
		var dir: Vector2 = base_dir.rotated(float(i) * step_rad)
		BulletPool.spawn_bullet(
			global_position + dir * 14.0,
			dir,
			SHURIKEN_SPEED,
			1,
			BulletPool.BulletType.ENEMY_PHYSICAL,
			false,
			SHURIKEN_TEX,
			16.0
		)
	trigger_action_squash()
	AudioManager.play_sfx("weapon_throw", 0.9, 1.5)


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
	fx.modulate = Color(1.65, 0.35, 0.42, 0.98)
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


func _draw() -> void:
	if _state != State.DASH_TELEGRAPH or is_dying or _is_dying:
		return
	var progress: float = 1.0 - clampf(_state_timer / DASH_TELEGRAPH_TIME, 0.0, 1.0)
	var base_angle: float = _attack_dir.angle()
	var start_a: float = base_angle - SLASH_HALF_ANGLE
	var end_a: float = base_angle + SLASH_HALF_ANGLE

	# Red dash corridor + slash arc telegraph.
	var dash_end: Vector2 = _attack_dir * (DASH_LUNGE_SPEED * DASH_DURATION)
	draw_line(Vector2.ZERO, dash_end, Color(1.0, 0.16, 0.22, lerpf(0.35, 0.78, progress)), 8.0)
	var pts := PackedVector2Array([dash_end])
	for i: int in range(15):
		var a: float = lerpf(start_a, end_a, float(i) / 14.0)
		pts.append(dash_end + Vector2(cos(a), sin(a)) * SLASH_RADIUS)
	draw_colored_polygon(pts, Color(1.0, 0.16, 0.22, lerpf(0.2, 0.42, progress)))
	draw_arc(dash_end, SLASH_RADIUS, start_a, end_a, 16, Color(1.0, 0.32, 0.38, 0.92), 1.8)
