extends Area2D
## Pooled projectile node using crisp 16x16 Ninja Adventure sprites (WebGL-friendly, zero runtime GC).

const ARENA_MIN: Vector2 = Vector2(-512.0, -512.0)
const ARENA_MAX: Vector2 = Vector2(2560.0, 1536.0)
const MAX_LIFETIME: float = 6.0

const ENERGY_BALL_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Projectile/EnergyBall.png")
const FIREBALL_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Projectile/Fireball.png")
const SHURIKEN_MAGIC_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Projectile/ShurikenMagic.png")
const SHURIKEN_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Projectile/Shuriken.png")

@export var texture: Texture2D

var is_active: bool = false
var bullet_type: int = 0
var direction: Vector2 = Vector2.RIGHT
var speed: float = 0.0
var damage: float = 1.0
var piercing: bool = false
var is_enemy_bullet: bool = false
var spin_speed: float = 0.0

var _lifetime: float = 0.0
var _hit_instance_ids: Array[int] = []
var _override_texture: Texture2D = null
var _absorb_magnet_enabled: bool = false
var _absorb_magnet_delay: float = 0.0
var _absorb_magnet_duration: float = 0.0

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	z_index = 10
	z_as_relative = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	deactivate()


func _physics_process(delta: float) -> void:
	if not is_active:
		return

	if _absorb_magnet_enabled and is_enemy_bullet and _lifetime >= _absorb_magnet_delay and _lifetime <= _absorb_magnet_delay + _absorb_magnet_duration:
		var phase_matches: bool = (
			(bullet_type == BulletPool.BulletType.ENEMY_PASTEL and GameState.current_phase == GameState.Phase.PASTEL)
			or (bullet_type == BulletPool.BulletType.ENEMY_DARK and GameState.current_phase == GameState.Phase.DARK)
		)
		if phase_matches and not GameState.is_player_dying:
			var player_node: Node2D = get_tree().get_first_node_in_group("player") as Node2D
			if player_node != null and is_instance_valid(player_node):
				var to_player: Vector2 = player_node.global_position - global_position
				var dist: float = to_player.length()
				if dist > 2.0 and dist <= 135.0:
					var desired_dir: Vector2 = to_player / dist
					direction = direction.slerp(desired_dir, minf(1.0, 16.0 * delta)).normalized()
					rotation = direction.angle()
					speed = lerpf(speed, 240.0, minf(1.0, 10.0 * delta))

	global_position += direction * speed * delta
	_lifetime += delta

	if _sprite.hframes > 1:
		_sprite.frame = int(_lifetime * 12.0) % _sprite.hframes
	if spin_speed != 0.0:
		_sprite.rotation += spin_speed * delta

	if (
		_lifetime >= MAX_LIFETIME
		or global_position.x < ARENA_MIN.x
		or global_position.x > ARENA_MAX.x
		or global_position.y < ARENA_MIN.y
		or global_position.y > ARENA_MAX.y
	):
		deactivate()


func activate(
	pos: Vector2,
	dir: Vector2,
	bullet_speed: float,
	bullet_damage: float,
	type: int,
	is_piercing: bool = false,
	custom_texture: Texture2D = null,
	bullet_spin_speed: float = 0.0
) -> void:
	global_position = pos
	direction = dir.normalized() if dir.length_squared() > 0.0 else Vector2.RIGHT
	rotation = direction.angle()
	speed = bullet_speed
	damage = bullet_damage
	bullet_type = type
	piercing = is_piercing
	_override_texture = custom_texture
	spin_speed = bullet_spin_speed
	_lifetime = 0.0
	_hit_instance_ids.clear()

	_configure_type(type)

	is_active = true
	visible = true
	show()
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	_collision_shape.set_deferred("disabled", false)
	set_physics_process(true)


func enable_absorb_magnet(delay: float = 0.14, duration: float = 0.55) -> void:
	_absorb_magnet_enabled = true
	_absorb_magnet_delay = delay
	_absorb_magnet_duration = duration


func deactivate() -> void:
	is_active = false
	visible = false
	hide()
	spin_speed = 0.0
	_override_texture = null
	_absorb_magnet_enabled = false
	_absorb_magnet_delay = 0.0
	_absorb_magnet_duration = 0.0
	if _sprite != null:
		_sprite.rotation = 0.0
	set_physics_process(false)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	_collision_shape.set_deferred("disabled", true)
	_hit_instance_ids.clear()


func _configure_type(type: int) -> void:
	var chosen_tex: Texture2D = _override_texture if _override_texture != null else texture
	var chosen_hframes: int = 1
	var sprite_rot_offset: float = 0.0

	# Layer bits (1-indexed in project.godot):
	# 1: Walls (1), 2: Player_Hurtbox (2), 3: Enemy_Hurtbox (4),
	# 4: Pastel_Bullets (8), 5: Dark_Bullets (16), 6: Player_Projectiles (32), 7: Physical_Bullets (64)
	match type:
		BulletPool.BulletType.PLAYER_PASTEL:
			is_enemy_bullet = false
			collision_layer = 1 << 5 # Layer 6: Player_Projectiles
			collision_mask = (1 << 0) | (1 << 2) # Walls + Enemy_Hurtbox
			if chosen_tex == null:
				chosen_tex = ENERGY_BALL_TEX
				chosen_hframes = 4
				sprite_rot_offset = PI * 0.5
		BulletPool.BulletType.PLAYER_DARK:
			is_enemy_bullet = false
			collision_layer = 1 << 5 # Layer 6: Player_Projectiles
			collision_mask = (1 << 0) | (1 << 2) # Walls + Enemy_Hurtbox
			if chosen_tex == null:
				chosen_tex = FIREBALL_TEX
				chosen_hframes = 4
				sprite_rot_offset = PI * 0.25
		BulletPool.BulletType.PLAYER_DOUBLE:
			is_enemy_bullet = false
			collision_layer = 1 << 5 # Layer 6: Player_Projectiles
			collision_mask = (1 << 0) | (1 << 2) # Walls + Enemy_Hurtbox
			if chosen_tex == null:
				chosen_tex = SHURIKEN_MAGIC_TEX
				chosen_hframes = 2
				sprite_rot_offset = 0.0
		BulletPool.BulletType.ENEMY_PASTEL:
			is_enemy_bullet = true
			collision_layer = 1 << 3 # Layer 4: Pastel_Bullets
			collision_mask = (1 << 0) | (1 << 1) # Walls + Player_Hurtbox
			if chosen_tex == null:
				chosen_tex = ENERGY_BALL_TEX
				chosen_hframes = 4
				sprite_rot_offset = PI * 0.5
		BulletPool.BulletType.ENEMY_DARK:
			is_enemy_bullet = true
			collision_layer = 1 << 4 # Layer 5: Dark_Bullets
			collision_mask = (1 << 0) | (1 << 1) # Walls + Player_Hurtbox
			if chosen_tex == null:
				chosen_tex = FIREBALL_TEX
				chosen_hframes = 4
				sprite_rot_offset = PI * 0.25
		BulletPool.BulletType.ENEMY_PHYSICAL:
			is_enemy_bullet = true
			collision_layer = 1 << 6 # Layer 7: Physical_Bullets
			collision_mask = (1 << 0) | (1 << 1) # Walls + Player_Hurtbox
			if chosen_tex == null:
				chosen_tex = SHURIKEN_TEX
			chosen_hframes = 1
			sprite_rot_offset = 0.0
			if is_zero_approx(spin_speed):
				spin_speed = 14.0

	modulate = Color.WHITE
	_sprite.texture = chosen_tex
	_sprite.hframes = chosen_hframes
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.centered = true
	_sprite.offset = Vector2.ZERO
	_sprite.rotation = sprite_rot_offset
	_sprite.modulate = Color.WHITE
	_sprite.scale = Vector2.ONE


func _on_body_entered(body: Node2D) -> void:
	if not is_active:
		return
	if not is_enemy_bullet and body != null and body.has_method("take_damage"):
		var target_id: int = body.get_instance_id()
		if target_id in _hit_instance_ids:
			return
		if body.has_method("set_last_hit_direction"):
			body.call("set_last_hit_direction", direction)
		body.call("take_damage", damage, bullet_type)
		_hit_instance_ids.append(target_id)
		if not piercing:
			deactivate()
		return
	# Walls are on Layer 1; any wall contact deactivates the bullet.
	deactivate()


func _on_area_entered(area: Area2D) -> void:
	if not is_active:
		return

	if is_enemy_bullet:
		# Player Hurtbox / AbsorbZone handle hit detection, damage/absorb, and deactivation.
		return

	# Player projectile hitting an Enemy_Hurtbox.
	var target: Node = area.get_parent()
	if target == null:
		return

	var target_id: int = target.get_instance_id()
	if target_id in _hit_instance_ids:
		return

	if target.has_method("set_last_hit_direction"):
		target.call("set_last_hit_direction", direction)
	if target.has_method("take_damage"):
		target.call("take_damage", damage, bullet_type)
		_hit_instance_ids.append(target_id)
		if not piercing:
			deactivate()
