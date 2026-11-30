extends BaseEnemy
## Enemy 3: Two-Faced Dummy (12 HP). Switches PASTEL <-> DARK every 6.0s with glitch flash.
## Slowly chases player; PASTEL fires 5-bullet fan, DARK fires 4-beam cross.

const PHASE_SWITCH_INTERVAL: float = 6.0
const CHASE_SPEED: float = 32.0
const PASTEL_FIRE_INTERVAL: float = 1.7
const DARK_FIRE_INTERVAL: float = 1.5

const PASTEL_STATUE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Statue/SeparateAnim/Walk.png")
const DARK_STATUE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/GoldStatue/SeparateAnim/Walk.png")

var _phase_timer: float = PHASE_SWITCH_INTERVAL
var _fire_timer: float = 1.0
var _cross_angle: float = 0.0


func _on_enemy_ready() -> void:
	max_hp = 12.0
	enemy_phase = HealthComponent.EnemyPhase.PASTEL
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	set_sprite_sheet(PASTEL_STATUE_TEX, 4, 4)
	_apply_phase_color()


func _physics_process(delta: float) -> void:
	if _is_dying or is_dying:
		return
	super(delta)

	var player: Node2D = get_player()
	if player != null:
		var dir: Vector2 = (player.global_position - global_position).normalized()
		velocity = dir * CHASE_SPEED
		move_and_slide()
		global_position = clamp_to_arena(global_position, 4.0)
		update_directional_walk_anim(dir, delta, 5.0)
	else:
		update_directional_walk_anim(Vector2.DOWN, delta, 4.0)

	_phase_timer -= delta
	if _phase_timer <= 0.0:
		_phase_timer = PHASE_SWITCH_INTERVAL
		_toggle_enemy_phase()

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		if enemy_phase == HealthComponent.EnemyPhase.PASTEL:
			_fire_timer = PASTEL_FIRE_INTERVAL
			_fire_pastel_fan()
		else:
			_fire_timer = DARK_FIRE_INTERVAL
			_fire_dark_cross()


func _toggle_enemy_phase() -> void:
	var next_phase: HealthComponent.EnemyPhase = (
		HealthComponent.EnemyPhase.DARK
		if enemy_phase == HealthComponent.EnemyPhase.PASTEL
		else HealthComponent.EnemyPhase.PASTEL
	)
	if sprite_texture == null:
		var tex: Texture2D = PASTEL_STATUE_TEX if next_phase == HealthComponent.EnemyPhase.PASTEL else DARK_STATUE_TEX
		swap_sprite_texture(tex, 4, 4)
	set_enemy_phase(next_phase)
	show_emote("phase", 0.45)
	_trigger_glitch_flash()


func _trigger_glitch_flash() -> void:
	var visual: CanvasItem = _get_active_visual()
	if visual == null:
		return
	var tween: Tween = create_tween()
	visual.scale = Vector2(1.35, 0.75)
	tween.tween_property(visual, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_ELASTIC)


func _fire_pastel_fan() -> void:
	var base_dir: Vector2 = Vector2.DOWN
	var player: Node2D = get_player()
	if player != null:
		base_dir = (player.global_position - global_position).normalized()

	var spread: float = deg_to_rad(14.0)
	for i: int in range(-2, 3):
		var dir: Vector2 = base_dir.rotated(float(i) * spread)
		BulletPool.spawn_bullet(
			global_position + dir * 10.0,
			dir,
			74.0,
			1,
			BulletPool.BulletType.ENEMY_PASTEL,
			false
		)


func _fire_dark_cross() -> void:
	for i: int in range(4):
		var angle: float = _cross_angle + (PI * 0.5) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		BulletPool.spawn_bullet(
			global_position + dir * 10.0,
			dir,
			105.0,
			1,
			BulletPool.BulletType.ENEMY_DARK,
			false
		)
	_cross_angle += PI * 0.25
