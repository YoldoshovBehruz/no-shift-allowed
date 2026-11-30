extends BaseEnemy
## Enemy 1: Sun Watcher (PASTEL, 6 HP). Orbits smoothly and fires 10-bullet ENEMY_PASTEL rings every 2.2s.

const FIRE_INTERVAL: float = 2.2
const RING_COUNT: int = 10
const BULLET_SPEED: float = 58.0
const ORBIT_SPEED: float = 1.1
const ORBIT_RADIUS: float = 72.0

const BUTTERFLY_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/Butterfly/SpriteSheet.png")

var _orbit_angle: float = 0.0
var _fire_timer: float = 1.2
var _ring_offset: float = 0.0


func _on_enemy_ready() -> void:
	max_hp = 6.0
	enemy_phase = HealthComponent.EnemyPhase.PASTEL
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	set_sprite_sheet(BUTTERFLY_TEX, 4, 4)
	_apply_phase_color()

	var to_self: Vector2 = global_position - get_arena_center()
	_orbit_angle = to_self.angle() if to_self.length_squared() > 1.0 else randf() * TAU
	_fire_timer = randf_range(0.8, FIRE_INTERVAL)


func _physics_process(delta: float) -> void:
	if _is_dying or is_dying:
		return
	super(delta)

	_orbit_angle += ORBIT_SPEED * delta
	var anchor: Vector2 = get_arena_center()
	var player: Node2D = get_player()
	if player != null:
		anchor = get_arena_center().lerp(player.global_position, 0.35)

	var target_pos: Vector2 = clamp_to_arena(anchor + Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS, 8.0)
	velocity = (target_pos - global_position) * 3.0
	move_and_slide()
	global_position = clamp_to_arena(global_position, 8.0)

	if _sprite != null and _sprite.visible:
		update_directional_walk_anim(velocity if velocity.length_squared() > 1.0 else Vector2.DOWN, delta, 8.0)
	elif _fallback_poly != null and _fallback_poly.visible:
		_fallback_poly.rotation += 1.5 * delta

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = FIRE_INTERVAL
		_fire_ring()


func _fire_ring() -> void:
	for i: int in range(RING_COUNT):
		var angle: float = _ring_offset + (TAU / float(RING_COUNT)) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		BulletPool.spawn_bullet(
			global_position + dir * 10.0,
			dir,
			BULLET_SPEED,
			1,
			BulletPool.BulletType.ENEMY_PASTEL,
			false
		)
	_ring_offset += 0.31
