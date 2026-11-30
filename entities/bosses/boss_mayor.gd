extends BaseBoss
## Boss 1: Идол Безмолвия (260 HP).
## Phase 1: Orbits around center, rotates dual clock hands (+25% speed), fires counter-rotating spirals + lead-predicted aimed triple bursts.
## Periodically performs a telegraphed Jump Slam (0.6s) dealing AoE shockwave + 14-bullet alternating ring.
## At <60% HP summons 1 Oblivion Totem + 2 MeleeRushers. Phase 2 (<50% HP) intensifies spirals, aimed bursts, and slams.

const TOTEM_SCENE: PackedScene = preload("res://entities/enemies/oblivion_totem.tscn")
const MELEE_RUSHER_SCENE: PackedScene = preload("res://entities/enemies/melee_rusher.tscn")

const P1_FIRE_INTERVAL: float = 1.30
const P2_FIRE_INTERVAL: float = 1.05
const P1_AIMED_INTERVAL: float = 2.05
const P2_AIMED_INTERVAL: float = 1.70
const HAND_LENGTH: float = 28.0

const P1_SPIRAL_SPEED: float = 81.0
const P2_SPIRAL_SPEED: float = 86.0
const AIMED_SPEED: float = 140.0

const SLAM_INTERVAL_P1: float = 7.2
const SLAM_INTERVAL_P2: float = 5.6
const SLAM_DURATION: float = 0.65
const SLAM_RADIUS: float = 36.0
const SLAM_RING_COUNT: int = 9
const SLAM_RING_SPEED: float = 86.0

const IDLE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/GiantBamboo/Idle.png")
const WALK_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/GiantBamboo/Walk.png")
const ATTACK_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Boss/GiantBamboo/Attack.png")

enum State { ORBIT, SLAM_JUMP }

var _state: State = State.ORBIT
var _hand_angle: float = -PI * 0.5
var _counter_hand_angle: float = PI * 0.5
var _hand_speed: float = 1.5
var _fire_timer: float = 0.75
var _aimed_timer: float = 1.1
var _aimed_toggle: bool = false
var _orbit_time: float = 0.0
var _attack_anim_timer: float = 0.0

var _slam_cooldown: float = 3.6
var _slam_timer: float = 0.0
var _slam_start: Vector2 = Vector2.ZERO
var _slam_target: Vector2 = Vector2.ZERO

var _summon_triggered: bool = false
var _summoned_minions: Array[Node2D] = []


func _on_boss_ready() -> void:
	boss_name_key = "boss_mayor"
	boss_name = GameState.tc(boss_name_key)
	max_hp = 175.0
	enemy_phase = HealthComponent.EnemyPhase.PASTEL
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	configure_boss_sprite(IDLE_TEX, 6, 1, Vector2(0.75, 0.75))
	_apply_phase_color()
	global_position = get_arena_center()
	_state = State.ORBIT
	_hand_speed = 1.5


func _on_hp_changed(current: float, maximum: float) -> void:
	super._on_hp_changed(current, maximum)
	if not _summon_triggered and current > 0.0 and current < maximum * 0.5:
		_summon_triggered = true
		_summon_totem_and_guards()


func _enter_phase_two() -> void:
	set_enemy_phase(HealthComponent.EnemyPhase.DARK)
	_hand_speed = 3.0
	_fire_timer = minf(_fire_timer, 0.35)
	_aimed_timer = minf(_aimed_timer, 0.5)
	_slam_cooldown = minf(_slam_cooldown, 2.0)
	_counter_hand_angle = wrapf(_hand_angle + PI, 0.0, TAU)
	trigger_action_squash()
	show_emote("rage", 0.55)
	AudioManager.play_sfx("phase_switch", 0.9, 1.0)


func _on_death_started() -> void:
	_state = State.ORBIT
	queue_redraw()
	for minion: Node2D in _summoned_minions:
		if is_instance_valid(minion) and not minion.is_queued_for_deletion():
			minion.queue_free()
	_summoned_minions.clear()


func _summon_totem_and_guards() -> void:
	if has_live_minions(_summoned_minions):
		return
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var center: Vector2 = get_arena_center()
	_spawn_minion(TOTEM_SCENE, center + Vector2(0.0, -48.0), parent_node)
	trigger_action_squash()
	show_emote("skull", 0.55)
	AudioManager.play_sfx("seeker_aggro", 0.85, 1.5)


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


func _physics_process(delta: float) -> void:
	if is_dying or _is_dying:
		return

	var player: Node2D = get_player()

	_hand_angle = wrapf(_hand_angle + _hand_speed * delta, 0.0, TAU)
	_counter_hand_angle = wrapf(_counter_hand_angle - _hand_speed * delta, 0.0, TAU)

	if _state == State.SLAM_JUMP:
		_process_slam_jump(delta, player)
		return

	var prev_pos: Vector2 = global_position
	var orbit_speed: float = 1.05 if not is_phase_two else 1.55
	_orbit_time += delta * orbit_speed
	var target_pos: Vector2 = get_arena_center() + Vector2(
		sin(_orbit_time) * 48.0,
		sin(_orbit_time * 2.0) * 26.0
	)
	global_position = clamp_to_arena(global_position.lerp(target_pos, minf(1.0, 5.0 * delta)), 16.0)
	var move_vec: Vector2 = (global_position - prev_pos) / maxf(delta, 0.0001)

	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
		set_boss_anim(ATTACK_TEX, 5, 1, 8.5, delta)
	else:
		set_boss_anim(WALK_TEX, 12, 1, 8.0 if not is_phase_two else 9.0, delta)

	var look_dir_x: float = (player.global_position.x - global_position.x) if player != null else move_vec.x
	update_boss_motion_visuals(delta, move_vec, look_dir_x, true)
	queue_redraw()

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = P1_FIRE_INTERVAL if not is_phase_two else P2_FIRE_INTERVAL
		_fire_counter_spirals()

	_aimed_timer -= delta
	if _aimed_timer <= 0.0:
		_aimed_timer = P1_AIMED_INTERVAL if not is_phase_two else P2_AIMED_INTERVAL
		_fire_aimed_triple(player)

	_slam_cooldown -= delta
	if _slam_cooldown <= 0.0:
		_start_slam_jump(player)


func _start_slam_jump(player: Node2D) -> void:
	_state = State.SLAM_JUMP
	_slam_timer = SLAM_DURATION
	_slam_start = global_position
	_slam_target = clamp_to_arena(player.global_position, 22.0) if player != null else get_arena_center()
	trigger_action_squash()
	AudioManager.play_sfx("dash", 0.7, 1.0)
	queue_redraw()


func _process_slam_jump(delta: float, player: Node2D) -> void:
	_slam_timer -= delta
	var t: float = 1.0 - clampf(_slam_timer / SLAM_DURATION, 0.0, 1.0)
	global_position = _slam_start.lerp(_slam_target, t)
	var jump_vec: Vector2 = _slam_target - _slam_start
	set_boss_anim(ATTACK_TEX, 5, 1, 9.0, delta)
	update_boss_motion_visuals(delta, jump_vec, jump_vec.x, true)
	if _sprite != null:
		_sprite.position.y -= sin(t * PI) * 44.0
	queue_redraw()

	if _slam_timer <= 0.0:
		global_position = _slam_target
		if _sprite != null:
			_sprite.position.y = 0.0
		_state = State.ORBIT
		_slam_cooldown = SLAM_INTERVAL_P1 if not is_phase_two else SLAM_INTERVAL_P2
		_attack_anim_timer = 0.35
		trigger_action_squash()
		_trigger_camera_shake(4.0, 0.2)
		AudioManager.play_sfx("player_thud", 0.75, 3.0)
		_spawn_slam_shockwave()

		if player != null and player.global_position.distance_to(global_position) <= SLAM_RADIUS:
			if player.has_method("take_contact_damage"):
				player.call("take_contact_damage", 1)

		_fire_slam_ring()
		queue_redraw()


func _fire_counter_spirals() -> void:
	var arms: int = 3 if not is_phase_two else 4
	var speed: float = P1_SPIRAL_SPEED if not is_phase_two else P2_SPIRAL_SPEED
	for i: int in range(arms):
		var cw_angle: float = _hand_angle + (TAU / float(arms)) * float(i)
		var cw_dir := Vector2(cos(cw_angle), sin(cw_angle))
		BulletPool.spawn_bullet(
			global_position + cw_dir * 14.0,
			cw_dir,
			speed,
			1,
			BulletPool.BulletType.ENEMY_PASTEL,
			false
		)

		var ccw_angle: float = _counter_hand_angle + (TAU / float(arms)) * float(i)
		var ccw_dir := Vector2(cos(ccw_angle), sin(ccw_angle))
		BulletPool.spawn_bullet(
			global_position + ccw_dir * 14.0,
			ccw_dir,
			speed,
			1,
			BulletPool.BulletType.ENEMY_DARK,
			false
		)
	_attack_anim_timer = 0.36
	trigger_action_squash()
	AudioManager.play_sfx("shot_pastel", 0.95, -4.0, 0.12)


func _fire_aimed_triple(player: Node2D) -> void:
	var base_dir: Vector2 = Vector2.DOWN
	if player != null:
		var player_vel: Vector2 = player.velocity if player is CharacterBody2D else Vector2.ZERO
		var dist: float = (player.global_position - global_position).length()
		var t_lead: float = clampf(dist / AIMED_SPEED, 0.0, 0.55)
		var predicted_pos: Vector2 = player.global_position + player_vel * t_lead
		var to_pred: Vector2 = predicted_pos - global_position
		if to_pred.length_squared() > 0.001:
			base_dir = to_pred.normalized()

	_aimed_toggle = not _aimed_toggle
	var b_type: BulletPool.BulletType = (
		BulletPool.BulletType.ENEMY_DARK
		if _aimed_toggle
		else BulletPool.BulletType.ENEMY_PASTEL
	)
	var spread: float = deg_to_rad(13.0)
	for i: float in [-0.5, 0.5]:
		var dir: Vector2 = base_dir.rotated(i * spread)
		BulletPool.spawn_bullet(
			global_position + dir * 14.0,
			dir,
			AIMED_SPEED,
			1,
			b_type,
			false
		)
	_attack_anim_timer = 0.34
	trigger_action_squash()
	AudioManager.play_sfx("shot_dark", 1.05, -2.0, 0.1)


func _fire_slam_ring() -> void:
	var offset: float = randf() * TAU
	for i: int in range(SLAM_RING_COUNT):
		var angle: float = offset + (TAU / float(SLAM_RING_COUNT)) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		var b_type: BulletPool.BulletType = (
			BulletPool.BulletType.ENEMY_PASTEL
			if (i % 2 == 0)
			else BulletPool.BulletType.ENEMY_DARK
		)
		BulletPool.spawn_bullet(
			global_position + dir * 14.0,
			dir,
			SLAM_RING_SPEED,
			1,
			b_type,
			false
		)


func _spawn_slam_shockwave() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var ring := Line2D.new()
	ring.width = 2.5
	ring.default_color = Color(1.0, 0.32, 0.45, 0.95)
	ring.closed = true
	ring.global_position = global_position
	ring.z_index = 11
	ring.z_as_relative = false

	var pts := PackedVector2Array()
	for i: int in range(24):
		var a: float = (TAU / 24.0) * float(i)
		pts.append(Vector2(cos(a), sin(a)) * 12.0)
	ring.points = pts
	parent_node.add_child(ring)

	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(4.2, 4.2), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.32)
	tween.chain().tween_callback(ring.queue_free)


func _draw() -> void:
	if _state == State.SLAM_JUMP and not is_dying and not _is_dying:
		var t: float = 1.0 - clampf(_slam_timer / SLAM_DURATION, 0.0, 1.0)
		var local_target: Vector2 = to_local(_slam_target)
		draw_circle(local_target, SLAM_RADIUS, Color(1.0, 0.18, 0.25, lerpf(0.14, 0.34, t)))
		draw_arc(local_target, SLAM_RADIUS, 0.0, TAU, 32, Color(1.0, 0.28, 0.35, 0.9), 1.8)
		draw_arc(local_target, lerpf(SLAM_RADIUS, 6.0, t), 0.0, TAU, 24, Color(1.0, 0.8, 0.45, 0.85), 1.4)

	# Clock face ring + rotating dual hands.
	var ring_color: Color = Color(1.0, 0.85, 0.5, 0.65) if not is_phase_two else Color(1.0, 0.25, 0.5, 0.75)
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 32, ring_color, 1.5)
	var hand_end := Vector2(cos(_hand_angle), sin(_hand_angle)) * HAND_LENGTH
	draw_line(Vector2.ZERO, hand_end, Color.WHITE, 2.0)
	var counter_end := Vector2(cos(_counter_hand_angle), sin(_counter_hand_angle)) * HAND_LENGTH
	draw_line(Vector2.ZERO, counter_end, Color(1.0, 0.28, 0.45, 0.9), 2.0)
