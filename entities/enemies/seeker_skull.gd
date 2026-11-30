class_name SeekerSkull
extends BaseEnemy
## Flying skull enemy (4 HP). Drifts slowly and shoots, but charges player at 135 px/s whenever Shift is held.

const SKULL_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/Skull/SpriteSheet.png")
const SKULL_BLUE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Monster/SkullBlue/SpriteSheet.png")

const MAX_HP: float = 4.0
const DRIFT_SPEED: float = 45.0
const HUNT_SPEED: float = 135.0
const FIRE_INTERVAL: float = 2.4
const BULLET_SPEED: float = 72.0
const RAM_COOLDOWN: float = 0.65
const KNOCKBACK_SPEED: float = 130.0
const KNOCKBACK_DECAY: float = 520.0

var _is_hunting: bool = false
var _drift_dir: Vector2 = Vector2.RIGHT
var _fire_timer: float = 1.5
var _ram_cooldown: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO

var _emote_label: Label
var _emote_tween: Tween
var _contact_hitbox: Area2D


func _on_enemy_ready() -> void:
	max_hp = MAX_HP
	health_component.enemy_phase = enemy_phase
	health_component.set_max_hp(max_hp)
	set_sprite_sheet(SKULL_TEX, 4, 4)
	_apply_phase_color()

	var start_angle: float = randf() * TAU
	_drift_dir = Vector2(cos(start_angle), sin(start_angle))
	_fire_timer = randf_range(0.9, FIRE_INTERVAL)

	_contact_hitbox = get_node_or_null("ContactHitbox") as Area2D
	if _contact_hitbox != null:
		_contact_hitbox.area_entered.connect(_on_contact_area_entered)

	_setup_emote_label()


func _setup_emote_label() -> void:
	_emote_label = Label.new()
	_emote_label.name = "AggroEmote"
	_emote_label.text = "!"
	_emote_label.position = Vector2(-4.0, -28.0)
	_emote_label.pivot_offset = Vector2(4.0, 8.0)
	_emote_label.z_index = 12
	_emote_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emote_label.add_theme_font_size_override("font_size", 12)
	_emote_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25, 1.0))
	_emote_label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.18, 1.0))
	_emote_label.add_theme_constant_override("outline_size", 3)
	_emote_label.visible = false
	add_child(_emote_label)


func _physics_process(delta: float) -> void:
	if _is_dying or is_dying:
		return
	super(delta)

	if _ram_cooldown > 0.0:
		_ram_cooldown = maxf(0.0, _ram_cooldown - delta)
	elif _contact_hitbox != null:
		for area: Area2D in _contact_hitbox.get_overlapping_areas():
			if _try_ram_area(area):
				break

	var shift_charging: bool = Input.is_action_pressed("phase_shift") and GameState.shift_charge > 0.0
	if shift_charging != _is_hunting:
		_set_hunting_state(shift_charging)

	var player: Node2D = get_player()
	if _is_hunting and player != null:
		var to_player: Vector2 = player.global_position - global_position
		var chase_dir: Vector2 = to_player.normalized() if to_player.length_squared() > 0.001 else _drift_dir
		velocity = chase_dir * HUNT_SPEED + _knockback_vel
		move_and_slide()
		global_position = clamp_to_arena(global_position, 6.0)
		update_directional_walk_anim(chase_dir, delta, 12.0)
	else:
		_steer_drift(delta)
		velocity = _drift_dir * DRIFT_SPEED + _knockback_vel
		move_and_slide()
		global_position = clamp_to_arena(global_position, 6.0)
		update_directional_walk_anim(_drift_dir, delta, 6.0)

		_fire_timer -= delta
		if _fire_timer <= 0.0:
			_fire_timer = FIRE_INTERVAL
			_fire_single_shot()

	if _knockback_vel.length_squared() > 0.0:
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)


func _steer_drift(delta: float) -> void:
	var a_min: Vector2 = get_arena_min() + Vector2(14.0, 14.0)
	var a_max: Vector2 = get_arena_max() - Vector2(14.0, 14.0)
	if global_position.x <= a_min.x and _drift_dir.x < 0.0:
		_drift_dir.x = -_drift_dir.x
	elif global_position.x >= a_max.x and _drift_dir.x > 0.0:
		_drift_dir.x = -_drift_dir.x
	if global_position.y <= a_min.y and _drift_dir.y < 0.0:
		_drift_dir.y = -_drift_dir.y
	elif global_position.y >= a_max.y and _drift_dir.y > 0.0:
		_drift_dir.y = -_drift_dir.y
	_drift_dir = _drift_dir.rotated(0.45 * delta).normalized()


func _set_hunting_state(hunting: bool) -> void:
	_is_hunting = hunting
	if hunting:
		swap_sprite_texture(SKULL_BLUE_TEX, 4, 4)
		_apply_phase_color()
		AudioManager.play_sfx("seeker_aggro", randf_range(0.95, 1.08), 0.0, 0.12)
		_show_aggro_emote()
	else:
		swap_sprite_texture(SKULL_TEX, 4, 4)
		_apply_phase_color()
		if _emote_label != null:
			_emote_label.visible = false


func _show_aggro_emote() -> void:
	show_emote("rage", 0.45)
	if _emote_label == null:
		return
	if _emote_tween != null and _emote_tween.is_valid():
		_emote_tween.kill()
	_emote_label.visible = true
	_emote_label.scale = Vector2(1.75, 1.75)
	_emote_tween = create_tween()
	_emote_tween.tween_property(_emote_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _apply_phase_color() -> void:
	if _is_hunting:
		if health_component != null and health_component.disguise_stripped_timer > 0.0:
			super._apply_phase_color()
			return
		var hunt_color := Color(0.75, 1.35, 1.75, 1.0)
		var visual: CanvasItem = _get_active_visual()
		if health_component != null:
			health_component.base_color = hunt_color
		if visual != null:
			visual.modulate = hunt_color
		return
	super._apply_phase_color()


func _fire_single_shot() -> void:
	var dir: Vector2 = _drift_dir
	var player: Node2D = get_player()
	if player != null:
		var to_player: Vector2 = player.global_position - global_position
		if to_player.length_squared() > 0.001:
			dir = to_player.normalized()

	var bullet_type: BulletPool.BulletType = (
		BulletPool.BulletType.ENEMY_PASTEL
		if enemy_phase == HealthComponent.EnemyPhase.PASTEL
		else BulletPool.BulletType.ENEMY_DARK
	)
	BulletPool.spawn_bullet(
		global_position + dir * 10.0,
		dir,
		BULLET_SPEED,
		1,
		bullet_type,
		false
	)


func _on_contact_area_entered(area: Area2D) -> void:
	_try_ram_area(area)


func _try_ram_area(area: Area2D) -> bool:
	if _is_dying or _ram_cooldown > 0.0 or area == null:
		return false
	var target: Node = area.get_parent()
	if target == null or not target.is_in_group("player") or not target.has_method("take_contact_damage"):
		return false
	if bool(target.call("take_contact_damage", 1)):
		_ram_cooldown = RAM_COOLDOWN
		var target_node2d: Node2D = target as Node2D
		if target_node2d != null:
			var push_dir: Vector2 = (global_position - target_node2d.global_position).normalized()
			_knockback_vel = (push_dir if push_dir.length_squared() > 0.0 else -_drift_dir) * KNOCKBACK_SPEED
		return true
	return false
