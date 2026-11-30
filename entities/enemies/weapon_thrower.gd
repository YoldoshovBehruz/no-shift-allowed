class_name WeaponThrower
extends BaseEnemy
## Agile blade thrower (7 HP). Keeps mid-range while strafing and throws spinning physical shurikens or telegraphed heavy axes/kunais.

const NINJA_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/NinjaBlue/SpriteSheet.png")
const SHURIKEN_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Projectile/Shuriken.png")
const AXE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Weapons/Axe/Sprite.png")
const KUNAI_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Projectile/Kunai.png")

const MAX_HP: float = 7.0
const STRAFE_SPEED: float = 56.0
const MIN_RANGE: float = 78.0
const MAX_RANGE: float = 132.0
const ATTACK_INTERVAL: float = 1.75
const HEAVY_WINDUP_DURATION: float = 0.5
const SHURIKEN_SPEED: float = 148.0
const HEAVY_SPEED: float = 215.0
const AIM_LINE_LENGTH: float = 190.0

enum State { STRAFE, HEAVY_WINDUP }

## 0 = alternate Variant A & B, 1 = Variant A (3-shuriken fan), 2 = Variant B (telegraphed heavy axe/kunai)
@export var attack_variant: int = 0

var _state: State = State.STRAFE
var _strafe_sign: float = 1.0
var _strafe_flip_timer: float = 1.8
var _attack_timer: float = 1.2
var _windup_timer: float = 0.0
var _aim_dir: Vector2 = Vector2.DOWN
var _next_is_heavy: bool = false
var _heavy_use_kunai: bool = false


func _on_enemy_ready() -> void:
	max_hp = MAX_HP
	enemy_phase = HealthComponent.EnemyPhase.BOTH
	both_color = Color(0.95, 0.98, 1.05, 1.0)
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	set_sprite_sheet(NINJA_TEX, 4, 7)
	_apply_phase_color()

	_strafe_sign = -1.0 if randf() < 0.5 else 1.0
	_strafe_flip_timer = randf_range(1.2, 2.2)
	_attack_timer = randf_range(0.8, ATTACK_INTERVAL)
	_next_is_heavy = (attack_variant == 2) or (attack_variant == 0 and randf() < 0.45)


func _physics_process(delta: float) -> void:
	if _is_dying or is_dying:
		return
	super(delta)

	var player: Node2D = get_player()
	var dir_to_player: Vector2 = _aim_dir
	var dist: float = 100.0
	if player != null:
		var to_p: Vector2 = player.global_position - global_position
		dist = to_p.length()
		if dist > 0.001:
			dir_to_player = to_p / dist

	match _state:
		State.STRAFE:
			_strafe_flip_timer -= delta
			if _strafe_flip_timer <= 0.0:
				_strafe_flip_timer = randf_range(1.4, 2.4)
				_strafe_sign = -_strafe_sign

			var radial_weight: float = 0.0
			if dist < MIN_RANGE:
				radial_weight = -0.85
			elif dist > MAX_RANGE:
				radial_weight = 0.85

			var perp := Vector2(-dir_to_player.y, dir_to_player.x) * _strafe_sign
			var move_dir: Vector2 = (perp + dir_to_player * radial_weight).normalized()

			var a_min: Vector2 = get_arena_min() + Vector2(18.0, 18.0)
			var a_max: Vector2 = get_arena_max() - Vector2(18.0, 18.0)
			if (
				(global_position.x <= a_min.x and move_dir.x < 0.0)
				or (global_position.x >= a_max.x and move_dir.x > 0.0)
				or (global_position.y <= a_min.y and move_dir.y < 0.0)
				or (global_position.y >= a_max.y and move_dir.y > 0.0)
			):
				_strafe_sign = -_strafe_sign
				perp = Vector2(-dir_to_player.y, dir_to_player.x) * _strafe_sign
				move_dir = (perp + dir_to_player * radial_weight).normalized()

			velocity = move_dir * STRAFE_SPEED
			move_and_slide()
			global_position = clamp_to_arena(global_position, 7.0)
			update_character_sheet_anim(dir_to_player, delta, velocity.length_squared() > 4.0, false, 8.0)

			_attack_timer -= delta
			if _attack_timer <= 0.0:
				var use_heavy: bool = false
				if attack_variant == 1:
					use_heavy = false
				elif attack_variant == 2:
					use_heavy = true
				else:
					use_heavy = _next_is_heavy
					_next_is_heavy = not _next_is_heavy

				if not use_heavy:
					_fire_shuriken_fan(dir_to_player)
					_attack_timer = ATTACK_INTERVAL
				else:
					_state = State.HEAVY_WINDUP
					_windup_timer = HEAVY_WINDUP_DURATION
					_aim_dir = dir_to_player
					_heavy_use_kunai = not _heavy_use_kunai
					AudioManager.play_sfx("melee_windup", 1.2, -4.0)
					show_emote("alert", HEAVY_WINDUP_DURATION)
					queue_redraw()

		State.HEAVY_WINDUP:
			velocity = Vector2.ZERO
			_windup_timer -= delta
			# Track during the first 0.25s, then lock the red warning line for final 0.25s so player can dodge.
			if _windup_timer > HEAVY_WINDUP_DURATION * 0.5 and player != null:
				_aim_dir = dir_to_player
			update_character_sheet_anim(_aim_dir, delta, false, _windup_timer < 0.12, 6.0)
			queue_redraw()
			if _windup_timer <= 0.0:
				_fire_heavy_weapon(_aim_dir)
				_state = State.STRAFE
				_attack_timer = ATTACK_INTERVAL
				queue_redraw()


func _fire_shuriken_fan(base_dir: Vector2) -> void:
	var spread: float = deg_to_rad(15.0)
	for i: int in range(-1, 2):
		var dir: Vector2 = base_dir.rotated(float(i) * spread)
		BulletPool.spawn_bullet(
			global_position + dir * 10.0,
			dir,
			SHURIKEN_SPEED,
			1,
			BulletPool.BulletType.ENEMY_PHYSICAL,
			false,
			SHURIKEN_TEX,
			14.0
		)
	AudioManager.play_sfx("weapon_throw", randf_range(0.95, 1.08), -2.0)


func _fire_heavy_weapon(dir: Vector2) -> void:
	var tex: Texture2D = KUNAI_TEX if _heavy_use_kunai else AXE_TEX
	BulletPool.spawn_bullet(
		global_position + dir * 11.0,
		dir,
		HEAVY_SPEED,
		1,
		BulletPool.BulletType.ENEMY_PHYSICAL,
		false,
		tex,
		16.0
	)
	AudioManager.play_sfx("heavy_throw", randf_range(0.92, 1.05))


func _draw() -> void:
	if _is_dying or is_dying or _state != State.HEAVY_WINDUP:
		return
	var progress: float = 1.0 - clampf(_windup_timer / HEAVY_WINDUP_DURATION, 0.0, 1.0)
	var line_alpha: float = lerpf(0.35, 0.95, progress)
	var line_width: float = lerpf(1.0, 2.0, progress)
	var start_pt: Vector2 = _aim_dir * 8.0
	var end_pt: Vector2 = _aim_dir * AIM_LINE_LENGTH
	draw_line(start_pt, end_pt, Color(1.0, 0.18, 0.24, line_alpha), line_width)
	draw_circle(start_pt, 3.0, Color(1.0, 0.65, 0.35, line_alpha))
