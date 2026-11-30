class_name LanternTwin
extends BaseEnemy
## Twin lantern enemy (PASTEL/DARK pair). Enters dormant state on first KO and revives after 7.5s unless partner is killed.

const LANTERN_GREEN_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/LanternGreen/SpriteSheet.png")
const LANTERN_RED_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/LanternRed/SpriteSheet.png")

const MAX_HP: float = 8.0
const ORBIT_RADIUS: float = 84.0
const ORBIT_SPEED: float = 1.05
const FIRE_INTERVAL: float = 1.85
const BULLET_SPEED: float = 82.0
const REVIVE_DURATION: float = 7.5
const BURST_ANGLES_DEG: Array[float] = [-18.0, 0.0, 18.0]

var partner: LanternTwin = null
var is_dormant: bool = false

var _revive_timer: float = 0.0
var _orbit_angle: float = 0.0
var _fire_timer: float = 1.1
var _beam_time: float = 0.0

var _link_line: Line2D
var _revive_bar_bg: ColorRect
var _revive_bar_fill: ColorRect
var _hurtbox: Area2D
var _hurtbox_col: CollisionShape2D
var _hp_bar_bg: ColorRect


func set_partner(other: LanternTwin) -> void:
	partner = other
	if partner != null and is_instance_valid(partner) and enemy_phase == HealthComponent.EnemyPhase.DARK:
		_orbit_angle = partner._orbit_angle + PI


func _on_enemy_ready() -> void:
	if enemy_phase == HealthComponent.EnemyPhase.BOTH:
		enemy_phase = HealthComponent.EnemyPhase.PASTEL

	max_hp = MAX_HP
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)

	var tex: Texture2D = LANTERN_GREEN_TEX if enemy_phase == HealthComponent.EnemyPhase.PASTEL else LANTERN_RED_TEX
	set_sprite_sheet(tex, 4, 4)

	_hurtbox = get_node_or_null("Hurtbox") as Area2D
	_hurtbox_col = get_node_or_null("Hurtbox/CollisionShape2D") as CollisionShape2D
	_hp_bar_bg = get_node_or_null("HpBarBg") as ColorRect

	if _hp_fill != null:
		_hp_fill.color = (
			Color(0.55, 0.95, 0.88, 1.0)
			if enemy_phase == HealthComponent.EnemyPhase.PASTEL
			else Color(1.0, 0.4, 0.62, 1.0)
		)

	_apply_phase_color()

	var to_self: Vector2 = global_position - get_arena_center()
	_orbit_angle = to_self.angle() if to_self.length_squared() > 1.0 else randf() * TAU
	if partner != null and is_instance_valid(partner) and enemy_phase == HealthComponent.EnemyPhase.DARK:
		_orbit_angle = partner._orbit_angle + PI
	_fire_timer = randf_range(0.8, FIRE_INTERVAL)

	_setup_link_line()
	_setup_revive_indicator()


func _setup_link_line() -> void:
	_link_line = Line2D.new()
	_link_line.name = "TwinLinkBeam"
	_link_line.top_level = true
	_link_line.z_index = 4
	_link_line.z_as_relative = false
	_link_line.width = 1.8
	_link_line.default_color = Color(0.95, 0.95, 1.0, 0.55)
	_link_line.visible = false
	add_child(_link_line)


func _setup_revive_indicator() -> void:
	_revive_bar_bg = ColorRect.new()
	_revive_bar_bg.name = "ReviveBarBg"
	_revive_bar_bg.position = Vector2(-10.0, -20.0)
	_revive_bar_bg.size = Vector2(20.0, 3.0)
	_revive_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_revive_bar_bg.color = Color(0.1, 0.08, 0.14, 0.9)
	_revive_bar_bg.visible = false
	add_child(_revive_bar_bg)

	_revive_bar_fill = ColorRect.new()
	_revive_bar_fill.name = "ReviveBarFill"
	_revive_bar_fill.position = Vector2.ZERO
	_revive_bar_fill.size = Vector2(20.0, 3.0)
	_revive_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_revive_bar_fill.color = Color(1.0, 0.88, 0.3, 1.0)
	_revive_bar_bg.add_child(_revive_bar_fill)


func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	_update_link_line(delta)

	if is_dormant:
		velocity = Vector2.ZERO
		var smolder_pulse: float = 0.25 + 0.15 * sin(_beam_time * 6.0)
		var visual: CanvasItem = _get_active_visual()
		if visual != null:
			visual.modulate = Color(0.65, 0.6, 0.72, smolder_pulse)
		return

	if _revive_timer > 0.0:
		_revive_timer = maxf(0.0, _revive_timer - delta)
		_update_revive_indicator()
		if _revive_timer <= 0.0:
			if _revive_bar_bg != null:
				_revive_bar_bg.visible = false
			if partner != null and is_instance_valid(partner) and partner.is_dormant:
				partner.revive_from_dormant(0.5)

	_orbit_angle += ORBIT_SPEED * delta
	var anchor: Vector2 = get_arena_center()
	var player: Node2D = get_player()
	if player != null:
		anchor = get_arena_center().lerp(player.global_position, 0.55)

	var target_pos: Vector2 = clamp_to_arena(
		anchor + Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS,
		10.0
	)
	velocity = (target_pos - global_position) * 3.2
	move_and_slide()
	global_position = clamp_to_arena(global_position, 6.0)

	if _sprite != null and _sprite.visible:
		var look_dir: Vector2 = (player.global_position - global_position) if player != null else velocity
		update_directional_walk_anim(look_dir if look_dir.length_squared() > 1.0 else Vector2.DOWN, delta, 7.0)
	elif _fallback_poly != null and _fallback_poly.visible:
		_fallback_poly.rotation += 1.4 * delta

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = FIRE_INTERVAL
		_fire_burst()


func _update_link_line(delta: float) -> void:
	_beam_time += delta
	if _link_line == null:
		return

	var valid_partner: bool = (
		partner != null
		and is_instance_valid(partner)
		and not _is_dying
		and not partner._is_dying
		and get_instance_id() < partner.get_instance_id()
	)
	if not valid_partner:
		_link_line.visible = false
		return

	_link_line.visible = true
	_link_line.points = PackedVector2Array([global_position, partner.global_position])

	if is_dormant or partner.is_dormant:
		var blink_fast: bool = int(_beam_time * 14.0) % 2 == 0
		_link_line.width = 2.4 if blink_fast else 1.2
		_link_line.default_color = (
			Color(1.0, 0.92, 0.35, 0.95)
			if blink_fast
			else Color(1.0, 0.35, 0.5, 0.35)
		)
	else:
		var pulse: float = 0.5 + 0.5 * sin(_beam_time * 4.5)
		_link_line.width = lerpf(1.4, 2.2, pulse)
		_link_line.default_color = Color(0.85, 0.92, 1.0, lerpf(0.32, 0.65, pulse))


func _update_revive_indicator() -> void:
	if _revive_bar_bg == null or _revive_bar_fill == null:
		return
	var ratio: float = clampf(_revive_timer / REVIVE_DURATION, 0.0, 1.0)
	_revive_bar_fill.size.x = 20.0 * (1.0 - ratio)
	var blink_on: bool = int(_beam_time * 12.0) % 2 == 0
	_revive_bar_fill.color = Color(1.0, 0.92, 0.35, 1.0) if blink_on else Color(1.0, 0.55, 0.25, 0.9)


func _fire_burst() -> void:
	var base_dir: Vector2 = Vector2.DOWN
	var player: Node2D = get_player()
	if player != null:
		var to_player: Vector2 = player.global_position - global_position
		if to_player.length_squared() > 0.001:
			base_dir = to_player.normalized()

	var bullet_type: BulletPool.BulletType = (
		BulletPool.BulletType.ENEMY_PASTEL
		if enemy_phase == HealthComponent.EnemyPhase.PASTEL
		else BulletPool.BulletType.ENEMY_DARK
	)
	for angle_deg: float in BURST_ANGLES_DEG:
		var dir: Vector2 = base_dir.rotated(deg_to_rad(angle_deg))
		BulletPool.spawn_bullet(
			global_position + dir * 10.0,
			dir,
			BULLET_SPEED,
			1,
			bullet_type,
			false
		)


func _apply_phase_color() -> void:
	if is_dormant:
		var visual: CanvasItem = _get_active_visual()
		if visual != null:
			visual.modulate = Color(0.65, 0.6, 0.72, 0.35)
		return
	super._apply_phase_color()


func take_damage(amount: float, bullet_type: int) -> void:
	if is_dormant:
		return
	super.take_damage(amount, bullet_type)


func strip_disguise(duration: float = 3.0) -> void:
	if is_dormant:
		return
	super.strip_disguise(duration)


func start_revive_timer() -> void:
	if _is_dying or is_dormant:
		return
	_revive_timer = REVIVE_DURATION
	if _revive_bar_bg != null:
		_revive_bar_bg.visible = true
	_update_revive_indicator()


func revive_from_dormant(hp_ratio: float = 0.5) -> void:
	if _is_dying or not is_dormant:
		return
	is_dormant = false
	health_component.is_dead = false
	health_component.current_hp = ceilf(max_hp * clampf(hp_ratio, 0.1, 1.0))
	health_component.hp_changed.emit(health_component.current_hp, health_component.max_hp)

	if _hurtbox_col != null:
		_hurtbox_col.set_deferred("disabled", false)
	if _hurtbox != null:
		_hurtbox.set_deferred("monitorable", true)
	if _hp_bar_bg != null:
		_hp_bar_bg.visible = true

	_fire_timer = 1.0
	_apply_phase_color()
	AudioManager.play_sfx("lantern_revive", randf_range(0.95, 1.05))


func _on_died() -> void:
	if _is_dying:
		return

	if partner != null and is_instance_valid(partner) and not partner._is_dying and not partner.is_dormant:
		_enter_dormant()
		partner.start_revive_timer()
		return

	if partner != null and is_instance_valid(partner) and not partner._is_dying:
		partner.finalize_death()
	finalize_death()


func _enter_dormant() -> void:
	is_dormant = true
	_revive_timer = 0.0
	if _revive_bar_bg != null:
		_revive_bar_bg.visible = false
	if _hp_bar_bg != null:
		_hp_bar_bg.visible = false
	if _hurtbox_col != null:
		_hurtbox_col.set_deferred("disabled", true)
	if _hurtbox != null:
		_hurtbox.set_deferred("monitorable", false)
	if health_component != null:
		health_component.cancel_flash()
	_apply_phase_color()
	AudioManager.play_sfx("lantern_dormant", randf_range(0.95, 1.05))


func finalize_death() -> void:
	if _is_dying or is_dying:
		return
	is_dormant = false
	_revive_timer = 0.0
	if _revive_bar_bg != null:
		_revive_bar_bg.visible = false
	if _link_line != null:
		_link_line.visible = false
	super._on_died()
