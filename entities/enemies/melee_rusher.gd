class_name MeleeRusher
extends BaseEnemy
## Fast outpost swordsman (8 HP). Chases player at 92 px/s, telegraphs a red slash arc for 0.45s, then lunges with a physical cleave.

const SAMURAI_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Samurai/SpriteSheet.png")
const SLASH_FX_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Slash/SpriteSheetArc.png")

const MAX_HP: float = 8.0
const MOVE_SPEED: float = 92.0
const ATTACK_TRIGGER_DIST: float = 28.0
const TELEGRAPH_DURATION: float = 0.45
const LUNGE_DURATION: float = 0.16
const LUNGE_SPEED: float = 195.0
const RECOVER_DURATION: float = 0.55
const SLASH_RADIUS: float = 28.0
const SLASH_HALF_ANGLE: float = deg_to_rad(58.0)

enum State { CHASE, TELEGRAPH, LUNGE, RECOVER }

var _state: State = State.CHASE
var _state_timer: float = 0.0
var _attack_dir: Vector2 = Vector2.DOWN
var _facing_dir: Vector2 = Vector2.DOWN
var _did_hit_in_lunge: bool = false


func _on_enemy_ready() -> void:
	max_hp = MAX_HP
	enemy_phase = HealthComponent.EnemyPhase.BOTH
	both_color = Color(1.0, 0.96, 0.96, 1.0)
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	set_sprite_sheet(SAMURAI_TEX, 4, 7)
	_apply_phase_color()


func _physics_process(delta: float) -> void:
	if _is_dying or is_dying:
		return
	super(delta)

	var player: Node2D = get_player()

	match _state:
		State.CHASE:
			if player == null:
				velocity = Vector2.ZERO
				update_character_sheet_anim(_facing_dir, delta, false, false, 6.0)
				return

			var to_player: Vector2 = player.global_position - global_position
			var dist: float = to_player.length()
			var dir: Vector2 = (to_player / dist) if dist > 0.001 else _facing_dir
			_facing_dir = dir

			if dist <= ATTACK_TRIGGER_DIST:
				_attack_dir = dir
				velocity = Vector2.ZERO
				_state = State.TELEGRAPH
				_state_timer = TELEGRAPH_DURATION
				_did_hit_in_lunge = false
				AudioManager.play_sfx("melee_windup", randf_range(0.95, 1.08), -2.0)
				show_emote("alert", TELEGRAPH_DURATION)
				queue_redraw()
				return

			velocity = dir * MOVE_SPEED
			move_and_slide()
			global_position = clamp_to_arena(global_position, 7.0)
			update_character_sheet_anim(dir, delta, true, false, 9.0)

		State.TELEGRAPH:
			velocity = Vector2.ZERO
			_state_timer -= delta
			update_character_sheet_anim(_attack_dir, delta, false, false, 6.0)
			queue_redraw()
			if _state_timer <= 0.0:
				_state = State.LUNGE
				_state_timer = LUNGE_DURATION
				_did_hit_in_lunge = false
				queue_redraw()
				_spawn_slash_fx(_attack_dir)
				AudioManager.play_sfx("melee_slash", randf_range(0.92, 1.08))

		State.LUNGE:
			velocity = _attack_dir * LUNGE_SPEED
			move_and_slide()
			global_position = clamp_to_arena(global_position, 7.0)
			update_character_sheet_anim(_attack_dir, delta, true, true, 10.0)

			if not _did_hit_in_lunge and player != null and player.has_method("take_contact_damage"):
				var to_p: Vector2 = player.global_position - global_position
				var p_dist: float = to_p.length()
				if p_dist <= SLASH_RADIUS:
					var angle_diff: float = absf(wrapf(to_p.angle() - _attack_dir.angle(), -PI, PI))
					if p_dist <= 12.0 or angle_diff <= SLASH_HALF_ANGLE:
						if bool(player.call("take_contact_damage", 1)):
							_did_hit_in_lunge = true

			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = RECOVER_DURATION
				velocity = Vector2.ZERO
				queue_redraw()

		State.RECOVER:
			velocity = Vector2.ZERO
			_state_timer -= delta
			update_character_sheet_anim(_attack_dir, delta, false, false, 5.0)
			if _state_timer <= 0.0:
				_state = State.CHASE


func _spawn_slash_fx(dir: Vector2) -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var fx := Sprite2D.new()
	fx.texture = SLASH_FX_TEX
	fx.hframes = 6
	fx.vframes = 1
	fx.frame = 0
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = global_position + dir * 14.0
	fx.rotation = dir.angle() - PI * 0.5
	fx.scale = Vector2(0.85, 0.85)
	fx.modulate = Color(1.55, 0.45, 0.45, 0.95)
	fx.z_index = 11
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
	if _is_dying or is_dying or _state != State.TELEGRAPH:
		return
	var progress: float = 1.0 - clampf(_state_timer / TELEGRAPH_DURATION, 0.0, 1.0)
	var base_angle: float = _attack_dir.angle()
	var start_a: float = base_angle - SLASH_HALF_ANGLE
	var end_a: float = base_angle + SLASH_HALF_ANGLE

	var pts := PackedVector2Array([Vector2.ZERO])
	var steps: int = 14
	for i: int in range(steps + 1):
		var a: float = lerpf(start_a, end_a, float(i) / float(steps))
		pts.append(Vector2(cos(a), sin(a)) * SLASH_RADIUS)
	draw_colored_polygon(pts, Color(1.0, 0.16, 0.22, lerpf(0.22, 0.45, progress)))
	draw_arc(Vector2.ZERO, SLASH_RADIUS, start_a, end_a, 16, Color(1.0, 0.28, 0.34, 0.92), 1.6)
	draw_arc(Vector2.ZERO, lerpf(8.0, SLASH_RADIUS, progress), start_a, end_a, 14, Color(1.0, 0.8, 0.4, 0.85), 1.2)
