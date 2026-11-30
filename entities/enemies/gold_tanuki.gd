class_name GoldTanuki
extends BaseEnemy
## Bonus loot-event enemy (7 HP). Flees player along arena perimeter, swaps phase every 3.0s, and vanishes after 12.0s.

const TANUKI_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/GoldRacoon/SpriteSheet.png")
const SMOKE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Smoke/SmokeCircular/SpriteSheet.png")
const ONIGIRI_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Food/Onigiri.png")
const MONEY_BAG_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Object/MoneyBag.png")

const MAX_HP: float = 7.0
const FLEE_SPEED: float = 115.0
const PHASE_SWITCH_INTERVAL: float = 3.0
const ESCAPE_LIFETIME: float = 12.0
const PERIMETER_MARGIN: float = 24.0

var is_bonus_enemy: bool = true

var _phase_timer: float = PHASE_SWITCH_INTERVAL
var _escape_timer: float = ESCAPE_LIFETIME
var _perimeter_dir: float = 1.0


func _on_enemy_ready() -> void:
	max_hp = MAX_HP
	if enemy_phase == HealthComponent.EnemyPhase.BOTH:
		enemy_phase = HealthComponent.EnemyPhase.PASTEL if randf() < 0.5 else HealthComponent.EnemyPhase.DARK
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	set_sprite_sheet(TANUKI_TEX, 4, 4)
	_apply_phase_color()
	_perimeter_dir = 1.0 if randf() < 0.5 else -1.0


func _physics_process(delta: float) -> void:
	if _is_dying or is_dying:
		return
	super(delta)

	_escape_timer -= delta
	if _escape_timer <= 0.0:
		_escape_vanish()
		return

	if _escape_timer <= 2.0:
		modulate.a = 0.45 if int(_escape_timer * 10.0) % 2 == 0 else 1.0

	_phase_timer -= delta
	if _phase_timer <= 0.0:
		_phase_timer = PHASE_SWITCH_INTERVAL
		_toggle_tanuki_phase()

	var flee_dir: Vector2 = _compute_flee_direction()
	velocity = flee_dir * FLEE_SPEED
	move_and_slide()
	global_position = clamp_to_arena(global_position, 8.0)

	update_directional_walk_anim(flee_dir, delta, 11.0)


func _compute_flee_direction() -> Vector2:
	var center: Vector2 = get_arena_center()
	var player: Node2D = get_player()
	var away_dir: Vector2 = (global_position - center).normalized()
	if player != null:
		var delta_pos: Vector2 = global_position - player.global_position
		if delta_pos.length_squared() > 1.0:
			away_dir = delta_pos.normalized()

	var to_center: Vector2 = (center - global_position).normalized()
	if to_center.length_squared() < 0.001:
		to_center = Vector2.DOWN
	var tangent: Vector2 = Vector2(-to_center.y, to_center.x) * _perimeter_dir

	# Flip perimeter circulation only when player clearly cuts off current path.
	if away_dir.dot(tangent) < -0.35:
		_perimeter_dir = -_perimeter_dir
		tangent = -tangent

	var a_min: Vector2 = get_arena_min()
	var a_max: Vector2 = get_arena_max()
	var near_wall: bool = (
		global_position.x <= a_min.x + PERIMETER_MARGIN
		or global_position.x >= a_max.x - PERIMETER_MARGIN
		or global_position.y <= a_min.y + PERIMETER_MARGIN
		or global_position.y >= a_max.y - PERIMETER_MARGIN
	)

	if near_wall:
		var wall_repel: Vector2 = Vector2.ZERO
		if global_position.x <= a_min.x + PERIMETER_MARGIN:
			wall_repel.x += 1.0
		elif global_position.x >= a_max.x - PERIMETER_MARGIN:
			wall_repel.x -= 1.0
		if global_position.y <= a_min.y + PERIMETER_MARGIN:
			wall_repel.y += 1.0
		elif global_position.y >= a_max.y - PERIMETER_MARGIN:
			wall_repel.y -= 1.0
		var blended: Vector2 = tangent * 0.85 + wall_repel.normalized() * 0.45 + away_dir * 0.25
		return blended.normalized() if blended.length_squared() > 0.001 else tangent

	return (away_dir + tangent * 0.45).normalized()


func _toggle_tanuki_phase() -> void:
	var next_phase: HealthComponent.EnemyPhase = (
		HealthComponent.EnemyPhase.DARK
		if enemy_phase == HealthComponent.EnemyPhase.PASTEL
		else HealthComponent.EnemyPhase.PASTEL
	)
	set_enemy_phase(next_phase)
	show_emote("phase", 0.4)
	_spawn_phase_particles(next_phase)

	var visual: CanvasItem = _get_active_visual()
	if visual != null:
		visual.scale = Vector2(1.3, 0.75)
		var tween: Tween = create_tween()
		tween.tween_property(visual, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_ELASTIC)


func _spawn_phase_particles(phase: HealthComponent.EnemyPhase) -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var particles := CPUParticles2D.new()
	particles.global_position = global_position
	particles.z_index = 8
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 12
	particles.lifetime = 0.35
	particles.spread = 180.0
	particles.initial_velocity_min = 24.0
	particles.initial_velocity_max = 52.0
	particles.gravity = Vector2.ZERO
	particles.scale_amount_min = 1.5
	particles.scale_amount_max = 2.5
	particles.color = (
		Color(0.55, 1.0, 0.95, 1.0)
		if phase == HealthComponent.EnemyPhase.PASTEL
		else Color(1.0, 0.35, 0.72, 1.0)
	)
	host.add_child(particles)

	var cleanup_tween: Tween = particles.create_tween()
	cleanup_tween.tween_interval(0.42)
	cleanup_tween.tween_callback(particles.queue_free)


func _escape_vanish() -> void:
	if _is_dying or is_dying:
		return
	_is_dying = true
	is_dying = true
	if is_in_group("enemies"):
		remove_from_group("enemies")
	_disable_enemy_collisions()
	_spawn_smoke_puff()
	AudioManager.play_sfx("tanuki_vanish", randf_range(0.95, 1.08))
	queue_free()


func _spawn_smoke_puff() -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var smoke := Sprite2D.new()
	smoke.texture = SMOKE_TEX
	smoke.hframes = 8
	smoke.vframes = 1
	smoke.frame = 0
	smoke.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	smoke.global_position = global_position
	smoke.z_index = 9
	smoke.z_as_relative = false
	host.add_child(smoke)

	var tween: Tween = smoke.create_tween()
	tween.set_parallel(true)
	tween.tween_method(
		func(f: float) -> void:
			if is_instance_valid(smoke):
				smoke.frame = clampi(int(f), 0, 7),
		0.0,
		7.9,
		0.45
	)
	tween.tween_property(smoke, "modulate:a", 0.0, 0.45)
	tween.chain().tween_callback(smoke.queue_free)


func _on_before_death() -> void:
	AudioManager.play_sfx("tanuki_loot")
	var host: Node = get_parent()
	if host == null:
		return
	_spawn_pickup(host, global_position + Vector2(-12.0, 0.0), ONIGIRI_TEX, "heal")
	_spawn_pickup(host, global_position + Vector2(12.0, 0.0), MONEY_BAG_TEX, "caps")


func _spawn_pickup(host: Node, spawn_pos: Vector2, tex: Texture2D, reward_kind: String) -> void:
	var pickup := Area2D.new()
	pickup.name = "TanukiPickup_%s" % reward_kind
	var clamped_world: Vector2 = clamp_to_arena(spawn_pos, 12.0)
	pickup.position = (host as Node2D).to_local(clamped_world) if host is Node2D else clamped_world
	pickup.collision_layer = 0
	pickup.collision_mask = 2
	pickup.monitoring = true
	pickup.monitorable = false
	pickup.z_index = 6

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 10.0
	col.shape = shape
	pickup.add_child(col)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pickup.add_child(spr)

	var bob_tween: Tween = spr.create_tween()
	bob_tween.set_loops()
	bob_tween.tween_property(spr, "position:y", -2.5, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob_tween.tween_property(spr, "position:y", 1.5, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	pickup.area_entered.connect(func(area: Area2D) -> void:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			return
		if pickup.get_meta("collected", false):
			return
		var target: Node = area.get_parent()
		if target == null or not target.is_in_group("player"):
			return
		pickup.set_meta("collected", true)
		pickup.set_deferred("monitoring", false)
		if reward_kind == "heal":
			GameState.heal(1)
			AudioManager.play_sfx("absorb", 1.2)
		else:
			GameState.add_caps_charge(50.0)
			AudioManager.play_sfx("tanuki_loot", 1.15)
		pickup.queue_free()
	)

	host.call_deferred("add_child", pickup)
