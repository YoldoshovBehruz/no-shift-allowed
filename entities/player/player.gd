extends CharacterBody2D
## Player controller: 8-way movement, 4-direction spritesheet + shoot lunge animation,
## visible "Камертон Сдвига" weapon pivot with recoil & muzzle flash, phase hurtbox/absorb, dash, and CAPS BURST.

signal dash_performed
signal caps_burst_performed(cleared_bullets: int)

const MOVE_SPEED: float = 110.0
const DASH_DISTANCE: float = 48.0
const DASH_DURATION: float = 0.12
const DASH_COOLDOWN: float = 0.8
const HIT_INVULN_DURATION: float = 1.0
const BASE_ABSORB_RADIUS: float = 14.0

const PASTEL_FIRE_INTERVAL: float = 0.12
const PASTEL_SPREAD_DEG: float = 10.0
const PASTEL_BULLET_SPEED: float = 260.0

const DARK_FIRE_INTERVAL: float = 0.30
const DARK_BULLET_SPEED: float = 380.0
const DOUBLE_BULLET_SPEED: float = 340.0

const ATTACK_ANIM_DURATION: float = 0.14
const WALK_SPEED_THRESHOLD: float = 5.0
const WALK_ANIM_FPS: float = 8.0
const WEAPON_BASE_OFFSET_X: float = 3.0

const PASTEL_SHEET_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/Inspector/SpriteSheet.png")
const DARK_SHEET_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Actor/Character/NinjaDark/SpriteSheet.png")
const PASTEL_WEAPON_RAW: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Weapons/MagicWand/Sprite.png")
const DARK_WEAPON_RAW: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Weapons/Sai/Sprite.png")
const SMOKE_DEATH_CIRCULAR_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Smoke/SmokeCircular/SpriteSheet.png")
const TRAUMA_DECAY: float = 14.0

@export var texture: Texture2D

var use_mouse_aim: bool = false
var last_move_dir: Vector2 = Vector2.RIGHT
var aim_direction: Vector2 = Vector2.RIGHT
var _facing_dir: Vector2 = Vector2.DOWN
var _anim_time: float = 0.0
var _attack_anim_timer: float = 0.0
var _fire_cooldown: float = 0.0
var _perfect_shift_timer: float = 0.0

var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _ghost_spawn_step: int = 0

var _invuln_timer: float = 0.0
var is_dead: bool = false
var _last_observed_hp: int = 5
var _trauma: float = 0.0
var _death_tween: Tween = null

var _pastel_weapon_tex: Texture2D
var _dark_weapon_tex: Texture2D
var _squash_tween: Tween
var _recoil_tween: Tween
var _muzzle_tween: Tween
var _weapon_acquire_tween: Tween
var _circle_anim_time: float = 0.0
var _perfect_flash_duration: float = 0.25

@onready var _shift_circle: Sprite2D = $ShiftCircle
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _weapon_pivot: Node2D = $WeaponPivot
@onready var _weapon_sprite: Sprite2D = $WeaponPivot/WeaponSprite
@onready var _muzzle_flash: Sprite2D = $WeaponPivot/MuzzleFlash
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _absorb_zone: Area2D = $AbsorbZone
@onready var _absorb_shape: CollisionShape2D = $AbsorbZone/CollisionShape2D
@onready var _hitbox_dot: ColorRect = $Hurtbox/HitboxDot
@onready var _phase_listener: Node = $PhaseListener
@onready var _camera: Camera2D = get_node_or_null("Camera2D") as Camera2D
@onready var _perfect_flash: Sprite2D = $PerfectFlash
@onready var _foot_dust: CPUParticles2D = get_node_or_null("FootDust") as CPUParticles2D


func _ready() -> void:
	z_index = 6
	z_as_relative = false
	if _camera != null:
		_camera.call_deferred("reset_smoothing")

	_shift_circle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_perfect_flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_muzzle_flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_muzzle_flash.visible = false

	_pastel_weapon_tex = _make_horizontal_weapon_tex(PASTEL_WEAPON_RAW)
	_dark_weapon_tex = _make_horizontal_weapon_tex(DARK_WEAPON_RAW)

	if texture != null:
		_sprite.texture = texture
	elif PASTEL_SHEET_TEX != null:
		_sprite.texture = PASTEL_SHEET_TEX
		_sprite.hframes = 4
		_sprite.vframes = 7
		_sprite.frame_coords = Vector2i(0, 0)
	elif _sprite.texture == null:
		var fallback := PlaceholderTexture2D.new()
		fallback.size = Vector2(16.0, 16.0)
		_sprite.texture = fallback

	_hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	_absorb_zone.area_entered.connect(_on_absorb_zone_area_entered)
	_phase_listener.phase_updated.connect(_on_phase_updated)
	GameState.upgrades_changed.connect(_sync_upgrade_stats)
	GameState.weapon_acquired.connect(_on_weapon_acquired)
	GameState.camera_trauma_requested.connect(add_trauma)
	GameState.hp_changed.connect(_on_game_hp_changed)

	# Sync initial hitbox/absorb masks, weapon texture, and upgrade stats immediately on spawn.
	_last_observed_hp = GameState.hp
	_weapon_sprite.offset.x = WEAPON_BASE_OFFSET_X
	_sync_upgrade_stats()
	_on_phase_updated(GameState.current_phase)
	_weapon_pivot.visible = GameState.has_weapon
	_perfect_shift_timer = 0.0
	_perfect_flash.visible = false


func _make_horizontal_weapon_tex(raw_tex: Texture2D) -> Texture2D:
	if raw_tex == null:
		return null
	var img: Image = raw_tex.get_image()
	if img == null or img.is_empty():
		return raw_tex
	img = img.duplicate()
	img.rotate_90(CLOCKWISE)
	return ImageTexture.create_from_image(img)


func _input(event: InputEvent) -> void:
	if is_dead:
		return
	if event is InputEventMouseMotion:
		use_mouse_aim = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		use_mouse_aim = true
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_K, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT:
				use_mouse_aim = false


func _physics_process(delta: float) -> void:
	_update_camera_shake(delta)
	if is_dead:
		velocity = Vector2.ZERO
		if _foot_dust != null:
			_foot_dust.emitting = false
		return
	_update_timers(delta)
	_handle_dash_input()
	_handle_caps_burst_input()
	_handle_movement(delta)
	_update_aim_direction()
	_handle_shooting()
	_update_weapon_visuals()
	_update_visual_feedback(delta)
	_update_shift_circle(delta)
	_update_perfect_flash()


func _update_timers(delta: float) -> void:
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _perfect_shift_timer > 0.0:
		_perfect_shift_timer = maxf(0.0, _perfect_shift_timer - delta)
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)


func _handle_movement(delta: float) -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length_squared() > 0.0:
		_facing_dir = input_dir.normalized()
		last_move_dir = _facing_dir

	if _is_dashing:
		_dash_timer -= delta
		velocity = _dash_dir * (DASH_DISTANCE / DASH_DURATION)
		move_and_slide()

		# Spawn 4 evenly-spaced ghost trail copies during the 0.12s dash.
		var elapsed: float = DASH_DURATION - maxf(0.0, _dash_timer)
		var target_step: int = int(elapsed / (DASH_DURATION / 4.0)) + 1
		while _ghost_spawn_step < mini(target_step, 4):
			_spawn_dash_ghost()
			_ghost_spawn_step += 1

		if _dash_timer <= 0.0:
			_is_dashing = false
			velocity = Vector2.ZERO
	else:
		velocity = input_dir * (MOVE_SPEED * GameState.move_speed_multiplier)
		move_and_slide()

	if _foot_dust != null:
		_foot_dust.emitting = (not is_dead and not _is_dashing and velocity.length() > WALK_SPEED_THRESHOLD)
		_sync_foot_dust_color(GameState.current_phase)


func _sync_foot_dust_color(phase: GameState.Phase) -> void:
	if _foot_dust != null:
		_foot_dust.color = Color(0.95, 0.9, 0.78, 0.75) if phase == GameState.Phase.PASTEL else Color(0.55, 0.45, 0.75, 0.75)


func _update_aim_direction() -> void:
	var dir: Vector2 = Vector2.RIGHT
	if use_mouse_aim:
		var to_mouse: Vector2 = get_global_mouse_position() - global_position
		dir = to_mouse.normalized() if to_mouse.length_squared() > 0.001 else last_move_dir
	else:
		dir = get_auto_aim_direction()

	if dir.length_squared() < 0.0001:
		dir = last_move_dir if last_move_dir.length_squared() > 0.0001 else Vector2.RIGHT
	aim_direction = dir.normalized()


func _handle_dash_input() -> void:
	if not Input.is_action_just_pressed("dash"):
		return
	if GameState.is_dash_blocked or _is_dashing or _dash_cooldown_timer > 0.0:
		return

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_dash_dir = input_dir.normalized() if input_dir.length_squared() > 0.0 else _facing_dir
	_is_dashing = true
	_dash_timer = DASH_DURATION
	_dash_cooldown_timer = maxf(0.35, DASH_COOLDOWN * GameState.dash_cooldown_multiplier)
	_ghost_spawn_step = 0
	_spawn_dash_ghost()
	_ghost_spawn_step = 1
	AudioManager.play_sfx("dash")
	dash_performed.emit()


func _handle_shooting() -> void:
	if not GameState.has_weapon or not Input.is_action_pressed("shoot") or _fire_cooldown > 0.0:
		return

	var aim_dir: Vector2 = aim_direction if aim_direction.length_squared() > 0.0 else Vector2.RIGHT
	var spawn_pos: Vector2 = _weapon_pivot.global_position + aim_dir * 10.0
	var rate_mult: float = maxf(0.1, GameState.fire_rate_multiplier)

	# Perfect Shift: empowered DOUBLE projectile(s) within perfect_shift_window.
	if _perfect_shift_timer > 0.0:
		_perfect_shift_timer = 0.0
		var double_dmg: float = 7.0 * GameState.damage_multiplier
		var count: int = maxi(1, GameState.double_shot_count)
		for i: int in range(count):
			var spread_deg: float = 0.0 if count == 1 else lerpf(-6.0, 6.0, float(i) / float(count - 1))
			BulletPool.spawn_bullet(
				spawn_pos,
				aim_dir.rotated(deg_to_rad(spread_deg)),
				DOUBLE_BULLET_SPEED,
				double_dmg,
				BulletPool.BulletType.PLAYER_DOUBLE,
				false
			)
		var base_interval: float = PASTEL_FIRE_INTERVAL if GameState.current_phase == GameState.Phase.PASTEL else DARK_FIRE_INTERVAL
		_fire_cooldown = base_interval / rate_mult
		AudioManager.play_sfx("shot_double", 1.0, 2.0)
		_trigger_shoot_feedback(BulletPool.BulletType.PLAYER_DOUBLE)
		return

	if GameState.current_phase == GameState.Phase.PASTEL:
		# "Feather" mode: rapid 3-shot fan.
		var pastel_dmg: float = 1.0 * GameState.damage_multiplier
		var half_spread: float = deg_to_rad(PASTEL_SPREAD_DEG)
		for angle_offset: float in [-half_spread, 0.0, half_spread]:
			BulletPool.spawn_bullet(
				spawn_pos,
				aim_dir.rotated(angle_offset),
				PASTEL_BULLET_SPEED,
				pastel_dmg,
				BulletPool.BulletType.PLAYER_PASTEL,
				false
			)
		_fire_cooldown = PASTEL_FIRE_INTERVAL / rate_mult
		AudioManager.play_sfx("shot_pastel", randf_range(0.95, 1.05), -4.0)
		_trigger_shoot_feedback(BulletPool.BulletType.PLAYER_PASTEL)
	else:
		# "Cutter" mode: slow, high-damage piercing needle.
		var dark_dmg: float = 5.5 * GameState.damage_multiplier
		BulletPool.spawn_bullet(
			spawn_pos,
			aim_dir,
			DARK_BULLET_SPEED,
			dark_dmg,
			BulletPool.BulletType.PLAYER_DARK,
			true
		)
		_fire_cooldown = DARK_FIRE_INTERVAL / rate_mult
		AudioManager.play_sfx("shot_dark", randf_range(0.97, 1.03), -2.0)
		_trigger_shoot_feedback(BulletPool.BulletType.PLAYER_DARK)


func _trigger_shoot_feedback(shot_type: int) -> void:
	_attack_anim_timer = ATTACK_ANIM_DURATION

	# Squash & stretch pulse on character sprite.
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_sprite.scale = Vector2(1.15, 0.85)
	_squash_tween = create_tween()
	_squash_tween.tween_property(_sprite, "scale", Vector2.ONE, ATTACK_ANIM_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Crisp 3px backward weapon kick along -aim_direction.
	if _recoil_tween != null and _recoil_tween.is_valid():
		_recoil_tween.kill()
	_weapon_sprite.offset.x = WEAPON_BASE_OFFSET_X - 3.0
	_recoil_tween = create_tween()
	_recoil_tween.tween_property(_weapon_sprite, "offset:x", WEAPON_BASE_OFFSET_X, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Muzzle flash burst at weapon tip.
	if _muzzle_tween != null and _muzzle_tween.is_valid():
		_muzzle_tween.kill()
	_muzzle_flash.visible = true
	_muzzle_flash.frame = 3
	var start_scale: Vector2 = Vector2(1.45, 1.45) if shot_type == BulletPool.BulletType.PLAYER_DOUBLE else Vector2(1.15, 1.15)
	_muzzle_flash.scale = start_scale
	match shot_type:
		BulletPool.BulletType.PLAYER_DOUBLE:
			_muzzle_flash.modulate = Color(1.4, 1.35, 0.55, 1.0)
			add_trauma(2.0)
		BulletPool.BulletType.PLAYER_DARK:
			_muzzle_flash.modulate = Color(1.6, 0.42, 0.72, 1.0)
			add_trauma(1.4)
		_:
			_muzzle_flash.modulate = Color(0.65, 1.45, 1.6, 1.0)

	_muzzle_tween = create_tween()
	_muzzle_tween.set_parallel(true)
	_muzzle_tween.tween_method(
		func(f: float) -> void:
			if is_instance_valid(_muzzle_flash):
				_muzzle_flash.frame = clampi(int(f), 3, 5),
		3.0,
		5.9,
		0.09
	)
	_muzzle_tween.tween_property(_muzzle_flash, "scale", Vector2(0.5, 0.5), 0.09)
	_muzzle_tween.tween_property(_muzzle_flash, "modulate:a", 0.0, 0.09)
	_muzzle_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(_muzzle_flash):
			_muzzle_flash.visible = false
	)


func _update_weapon_visuals() -> void:
	if _weapon_pivot == null:
		return
	_weapon_pivot.visible = GameState.has_weapon
	if not GameState.has_weapon:
		return
	_weapon_pivot.rotation = aim_direction.angle()
	_weapon_sprite.flip_v = aim_direction.x < 0.0
	_weapon_pivot.z_index = -1 if aim_direction.y < -0.35 else 1


func _on_weapon_acquired() -> void:
	if _weapon_pivot == null:
		return
	_weapon_pivot.visible = true
	_sync_weapon_phase(GameState.current_phase)
	if _weapon_acquire_tween != null and _weapon_acquire_tween.is_valid():
		_weapon_acquire_tween.kill()
	_weapon_pivot.scale = Vector2(1.45, 1.45)
	_weapon_acquire_tween = create_tween()
	_weapon_acquire_tween.tween_property(_weapon_pivot, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sync_weapon_phase(new_phase: GameState.Phase) -> void:
	if _weapon_sprite == null:
		return
	if new_phase == GameState.Phase.PASTEL:
		if _pastel_weapon_tex != null:
			_weapon_sprite.texture = _pastel_weapon_tex
		_weapon_sprite.modulate = Color(0.92, 1.05, 1.15, 1.0)
	else:
		if _dark_weapon_tex != null:
			_weapon_sprite.texture = _dark_weapon_tex
		_weapon_sprite.modulate = Color(1.35, 0.55, 0.85, 1.0)


func get_auto_aim_direction() -> Vector2:
	var best_priority_node: Node2D = null
	var best_priority_dist_sq: float = INF
	var best_any_node: Node2D = null
	var best_any_dist_sq: float = INF

	var player_phase: GameState.Phase = GameState.current_phase
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var enemy_node: Node2D = node as Node2D
		if enemy_node == null:
			continue
		if enemy_node.get("_is_dying") or enemy_node.get("is_dormant"):
			continue

		var dist_sq: float = global_position.distance_squared_to(enemy_node.global_position)
		if dist_sq < best_any_dist_sq:
			best_any_dist_sq = dist_sq
			best_any_node = enemy_node

		var is_match: bool = false
		var hc: HealthComponent = enemy_node.get("health_component") as HealthComponent
		if hc != null:
			if hc.disguise_stripped_timer > 0.0 or hc.enemy_phase == HealthComponent.EnemyPhase.BOTH:
				is_match = true
			elif player_phase == GameState.Phase.PASTEL and hc.enemy_phase == HealthComponent.EnemyPhase.PASTEL:
				is_match = true
			elif player_phase == GameState.Phase.DARK and hc.enemy_phase == HealthComponent.EnemyPhase.DARK:
				is_match = true

		if is_match and dist_sq < best_priority_dist_sq:
			best_priority_dist_sq = dist_sq
			best_priority_node = enemy_node

	var chosen: Node2D = best_priority_node if best_priority_node != null else best_any_node
	if chosen != null:
		var dir: Vector2 = chosen.global_position - global_position
		if dir.length_squared() > 0.0:
			return dir.normalized()

	return last_move_dir if last_move_dir.length_squared() > 0.0 else Vector2.RIGHT


func _handle_caps_burst_input() -> void:
	if not GameState.has_shift_ability or not Input.is_action_just_pressed("caps_burst"):
		return
	if not GameState.consume_caps_burst():
		return

	AudioManager.play_sfx("caps_burst", 1.0, 3.0)
	add_trauma(6.0)
	GameState.request_hit_stop(0.03)
	var cleared: int = BulletPool.clear_all_enemy_bullets()
	GameState.heal(1)
	get_tree().call_group("enemies", "strip_disguise", 3.0)
	_spawn_caps_shockwave()
	caps_burst_performed.emit(cleared)


func _sync_upgrade_stats() -> void:
	if _absorb_shape != null and _absorb_shape.shape is CircleShape2D:
		var circle: CircleShape2D = _absorb_shape.shape as CircleShape2D
		circle.radius = BASE_ABSORB_RADIUS * GameState.absorb_radius_multiplier


func _on_phase_updated(new_phase: GameState.Phase) -> void:
	_fire_cooldown = 0.0
	_perfect_shift_timer = GameState.perfect_shift_window
	_perfect_flash_duration = maxf(0.01, GameState.perfect_shift_window)

	# Layer bits: 4 = Pastel_Bullets (1 << 3 = 8), 5 = Dark_Bullets (1 << 4 = 16), 7 = Physical_Bullets (1 << 6 = 64)
	if new_phase == GameState.Phase.PASTEL:
		# In PASTEL: Hurtbox is vulnerable to Dark_Bullets & Physical_Bullets; AbsorbZone absorbs Pastel_Bullets.
		_hurtbox.collision_mask = (1 << 4) | (1 << 6)
		_absorb_zone.collision_mask = 1 << 3
		_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_hitbox_dot.color = Color(1.0, 0.2, 0.4, 1.0)
	else:
		# In DARK: Hurtbox is vulnerable to Pastel_Bullets & Physical_Bullets; AbsorbZone absorbs Dark_Bullets.
		_hurtbox.collision_mask = (1 << 3) | (1 << 6)
		_absorb_zone.collision_mask = 1 << 4
		_sprite.modulate = Color(1.25, 1.15, 1.25, 1.0)
		_hitbox_dot.color = Color(0.4, 1.0, 0.9, 1.0)
	_sync_weapon_phase(new_phase)
	_sync_foot_dust_color(new_phase)
	_sync_sprite_animation(0.0)
	queue_redraw()


func _on_hurtbox_area_entered(area: Area2D) -> void:
	# Invulnerable during dash (i-frames) or post-hit grace window.
	if is_dead or GameState.is_player_dying or _is_dashing or _invuln_timer > 0.0:
		return
	if not area.get("is_active"):
		return

	var bullet_dmg: int = maxi(1, ceili(float(area.get("damage")))) if area.get("damage") != null else 1
	area.call("deactivate")
	_invuln_timer = HIT_INVULN_DURATION
	GameState.take_damage(bullet_dmg)


func take_contact_damage(amount: int = 1) -> bool:
	if is_dead or GameState.is_player_dying or _is_dashing or _invuln_timer > 0.0:
		return false
	_invuln_timer = HIT_INVULN_DURATION
	GameState.take_damage(maxi(1, amount))
	return true


func _on_absorb_zone_area_entered(area: Area2D) -> void:
	if is_dead or not GameState.has_shift_ability or not area.get("is_active"):
		return
	area.call("deactivate")
	GameState.add_caps_charge(4.0 * GameState.caps_gain_multiplier)
	var charge_ratio: float = clampf(GameState.caps_charge / GameState.CAPS_MAX, 0.0, 1.0)
	AudioManager.play_sfx("absorb", lerpf(0.9, 1.6, charge_ratio), -4.0, 0.03)


func _update_visual_feedback(delta: float) -> void:
	_sync_sprite_animation(delta)
	_sprite.visible = true
	if _is_dashing:
		_sprite.modulate = (
			Color(0.5, 2.2, 2.5, 1.0)
			if GameState.current_phase == GameState.Phase.PASTEL
			else Color(2.5, 0.4, 1.2, 1.0)
		)
	elif _invuln_timer > 0.0:
		var blink_on: bool = int(_invuln_timer / 0.08) % 2 == 0
		_sprite.modulate = Color(2.5, 2.5, 2.5, 1.0) if blink_on else Color(1.0, 1.0, 1.0, 0.35)
	else:
		_sprite.modulate = Color.WHITE


func _sync_sprite_animation(delta: float) -> void:
	if texture != null:
		return

	var is_pastel: bool = GameState.current_phase == GameState.Phase.PASTEL
	_sprite.texture = PASTEL_SHEET_TEX if is_pastel else DARK_SHEET_TEX
	_sprite.hframes = 4
	_sprite.vframes = 7

	# Facing column strictly bound to aim_direction (0=Down, 1=Up, 2=Left, 3=Right).
	var dir_col: int = 0
	if absf(aim_direction.x) > absf(aim_direction.y):
		dir_col = 2 if aim_direction.x < 0.0 else 3
	else:
		dir_col = 1 if aim_direction.y < 0.0 else 0

	var row: int = 0
	if _attack_anim_timer > 0.0:
		row = 4
	elif velocity.length() > WALK_SPEED_THRESHOLD:
		_anim_time += delta
		row = int(_anim_time * WALK_ANIM_FPS) % 4
	else:
		_anim_time = 0.0
		row = 0

	_sprite.frame_coords = Vector2i(dir_col, row)


func _draw() -> void:
	draw_circle(Vector2(0.0, 6.0), 5.0, Color(0.0, 0.0, 0.0, 0.35))
	if GameState.current_phase == GameState.Phase.DARK:
		draw_arc(Vector2(0.0, 2.0), 8.0, 0.0, TAU, 20, Color(1.0, 0.25, 0.58, 0.65), 1.2)


func _spawn_dash_ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.hframes = _sprite.hframes
	ghost.vframes = _sprite.vframes
	ghost.frame_coords = _sprite.frame_coords
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_position = global_position
	ghost.modulate = (
		Color(0.45, 0.95, 1.0, 0.58)
		if GameState.current_phase == GameState.Phase.PASTEL
		else Color(1.0, 0.25, 0.65, 0.58)
	)
	ghost.z_index = z_index - 1
	get_parent().add_child(ghost)

	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tween.tween_callback(ghost.queue_free)


func add_trauma(amount: float) -> void:
	_trauma = maxf(_trauma, clampf(amount, 0.0, 10.0))


func _update_camera_shake(raw_delta: float) -> void:
	if _camera == null:
		return
	if _trauma <= 0.001:
		_trauma = 0.0
		_camera.offset = Vector2.ZERO
		return
	var unscaled_dt: float = clampf(raw_delta / maxf(0.05, Engine.time_scale), 0.0, 0.05)
	_trauma = maxf(0.0, _trauma - TRAUMA_DECAY * unscaled_dt)
	var shake_amp: float = _trauma * clampf(0.4 + (_trauma / 8.0) * 0.6, 0.4, 1.0)
	_camera.offset = Vector2(randf_range(-shake_amp, shake_amp), randf_range(-shake_amp, shake_amp))


func _on_game_hp_changed(new_hp: int, _max_hp: int) -> void:
	if GameState.is_resetting:
		_last_observed_hp = new_hp
		return
	if new_hp < _last_observed_hp:
		if new_hp > 0:
			add_trauma(6.0)
			GameState.request_damage_flash(1.0)
		elif not is_dead:
			_start_death_sequence()
	_last_observed_hp = new_hp


func _start_death_sequence() -> void:
	if is_dead:
		return
	is_dead = true
	GameState.is_player_dying = true
	GameState.clear_hit_stop()
	_is_dashing = false
	velocity = Vector2.ZERO

	_weapon_pivot.visible = false
	_shift_circle.visible = false
	_perfect_flash.visible = false
	_hitbox_dot.visible = false
	if _foot_dust != null:
		_foot_dust.emitting = false

	_hurtbox.set_deferred("monitoring", false)
	_hurtbox.set_deferred("monitorable", false)
	_absorb_zone.set_deferred("monitoring", false)
	var body_col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body_col != null:
		body_col.set_deferred("disabled", true)

	add_trauma(8.0)
	GameState.request_damage_flash(1.0)
	AudioManager.duck_music_for_death(0.45)
	AudioManager.play_sfx("game_over", 1.0, 1.5)

	Engine.time_scale = 0.05
	var t_stop: SceneTreeTimer = get_tree().create_timer(0.12, true, false, true)
	await t_stop.timeout
	if not is_inside_tree() or not GameState.is_player_dying:
		Engine.time_scale = 1.0
		return

	Engine.time_scale = 0.35
	_sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)
	if _sprite.vframes >= 7:
		_sprite.frame_coords = Vector2i(0, 6)
	else:
		_sprite.rotation = PI * 0.5
	_spawn_death_soul_fx()

	if _death_tween != null and _death_tween.is_valid():
		_death_tween.kill()
	_death_tween = create_tween()
	_death_tween.tween_property(_sprite, "modulate", Color(1.0, 0.35, 0.45, 0.85), 0.16)

	var t_slow: SceneTreeTimer = get_tree().create_timer(0.50, true, false, true)
	await t_slow.timeout
	if not is_inside_tree() or not GameState.is_player_dying:
		Engine.time_scale = 1.0
		return

	Engine.time_scale = 1.0
	var t_rest: SceneTreeTimer = get_tree().create_timer(0.48, true, false, true)
	await t_rest.timeout
	if not is_inside_tree() or not GameState.is_player_dying:
		return

	SceneFlow.show_game_over()


func _spawn_death_soul_fx() -> void:
	var host: Node = get_parent()
	if host == null:
		return

	var smoke := Sprite2D.new()
	smoke.texture = SMOKE_DEATH_CIRCULAR_TEX
	smoke.hframes = 8
	smoke.vframes = 1
	smoke.frame = 0
	smoke.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	smoke.global_position = global_position
	smoke.scale = Vector2(1.4, 1.4)
	smoke.z_index = 16
	smoke.z_as_relative = false
	host.add_child(smoke)

	var s_tween: Tween = smoke.create_tween()
	s_tween.set_parallel(true)
	s_tween.tween_method(
		func(f: float) -> void:
			if is_instance_valid(smoke):
				smoke.frame = clampi(int(f), 0, 7),
		0.0,
		7.9,
		0.55
	)
	s_tween.tween_property(smoke, "modulate:a", 0.0, 0.55)
	s_tween.chain().tween_callback(smoke.queue_free)

	var soul_particles := CPUParticles2D.new()
	soul_particles.global_position = global_position
	soul_particles.z_index = 17
	soul_particles.z_as_relative = false
	soul_particles.one_shot = true
	soul_particles.explosiveness = 1.0
	soul_particles.amount = 14
	soul_particles.lifetime = 0.65
	soul_particles.spread = 180.0
	soul_particles.initial_velocity_min = 30.0
	soul_particles.initial_velocity_max = 82.0
	soul_particles.gravity = Vector2(0, -18)
	soul_particles.scale_amount_min = 1.8
	soul_particles.scale_amount_max = 3.2
	soul_particles.color = (
		Color(0.55, 1.0, 0.98, 1.0)
		if GameState.current_phase == GameState.Phase.PASTEL
		else Color(1.0, 0.35, 0.72, 1.0)
	)
	soul_particles.emitting = true
	host.add_child(soul_particles)

	var p_tween: Tween = soul_particles.create_tween()
	p_tween.tween_interval(0.75)
	p_tween.tween_callback(soul_particles.queue_free)


func _spawn_caps_shockwave() -> void:
	var ring := Line2D.new()
	ring.width = 3.0
	ring.default_color = Color(1.0, 0.95, 0.5, 0.95)
	ring.closed = true
	ring.global_position = global_position
	ring.z_index = 10

	var points := PackedVector2Array()
	var segments: int = 24
	for i: int in range(segments):
		var angle: float = (TAU / float(segments)) * float(i)
		points.append(Vector2(cos(angle), sin(angle)) * 12.0)
	ring.points = points
	get_parent().add_child(ring)

	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(18.0, 18.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.35)
	tween.chain().tween_callback(ring.queue_free)


func _update_shift_circle(delta: float) -> void:
	var holding: bool = GameState.has_shift_ability and Input.is_action_pressed("phase_shift") and GameState.shift_charge > 0.0
	if not holding:
		_shift_circle.visible = false
		_circle_anim_time = 0.0
		return

	var p: float = clampf(GameState.shift_charge / maxf(0.01, GameState.shift_hold_duration), 0.0, 1.0)
	_shift_circle.visible = true
	_shift_circle.rotation += 4.0 * delta
	var s: float = lerpf(1.4, 0.65, p)
	_shift_circle.scale = Vector2(s, s)
	_circle_anim_time += delta
	_shift_circle.frame = int(_circle_anim_time * 10.0) % 4

	if GameState.current_phase == GameState.Phase.PASTEL:
		_shift_circle.modulate = Color(1.7, 0.25, 0.8, lerpf(0.55, 1.0, p))
	else:
		_shift_circle.modulate = Color(0.5, 1.35, 1.8, lerpf(0.55, 1.0, p))


func _update_perfect_flash() -> void:
	if _perfect_shift_timer > 0.0:
		_perfect_flash.visible = true
		var t: float = clampf(1.0 - (_perfect_shift_timer / maxf(0.01, _perfect_flash_duration)), 0.0, 1.0)
		_perfect_flash.frame = clampi(int(t * 5.0), 0, 4)
		var s: float = lerpf(0.9, 1.5, t)
		_perfect_flash.scale = Vector2(s, s)
		_perfect_flash.modulate = Color(1.6, 1.35, 0.45, lerpf(1.0, 0.6, t))
	else:
		_perfect_flash.visible = false
