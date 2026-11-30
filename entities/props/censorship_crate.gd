extends StaticBody2D
## Explosive Censorship Crate (2 hits -> explosion, 25 dmg in 64px, and 12-bullet phase ring absorbable for ~45% CAPS).

const EXPLOSION_RADIUS: float = 64.0
const EXPLOSION_DAMAGE: float = 25.0
const RING_BULLET_COUNT: int = 12
const RING_BULLET_SPEED: float = 126.0
const HITS_TO_DETONATE: int = 2

const EXPLOSION_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Elemental/Explosion/SpriteSheet.png")
const CRATE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/Items/Projectile/CrateDynamite.png")

var hp: int = HITS_TO_DETONATE
var _detonated: bool = false
var _is_primed: bool = false
var _pulse_time: float = 0.0
var _fuse_tick_timer: float = 0.0
var _hit_tween: Tween = null
var _shake_tween: Tween = null

@onready var _aura_sprite: Sprite2D = get_node_or_null("AuraSprite") as Sprite2D
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _body_col: CollisionShape2D = $CollisionShape2D
@onready var _hurtbox: Area2D = $Hurtbox
@onready var _hurtbox_col: CollisionShape2D = $Hurtbox/CollisionShape2D


func _ready() -> void:
	add_to_group("censorship_crates")
	z_index = 4
	z_as_relative = false
	_setup_padded_crate_texture()
	_setup_aura_texture()
	if _sprite != null:
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameState.phase_changed.connect(_on_phase_changed)
	_apply_phase_tint(GameState.current_phase)


func _setup_padded_crate_texture() -> void:
	if _sprite == null or CRATE_TEX == null:
		return
	var src_img: Image = CRATE_TEX.get_image()
	if src_img == null or src_img.is_empty():
		return
	var pad_img: Image = Image.create(src_img.get_width() + 2, src_img.get_height() + 2, false, Image.FORMAT_RGBA8)
	pad_img.blit_rect(src_img, Rect2i(Vector2i.ZERO, src_img.get_size()), Vector2i(1, 1))
	_sprite.texture = ImageTexture.create_from_image(pad_img)


func _setup_aura_texture() -> void:
	if _aura_sprite == null:
		return
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.9),
		Color(1.0, 1.0, 1.0, 0.45),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 40
	tex.height = 40
	_aura_sprite.texture = tex
	_aura_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	if _detonated:
		return
	_pulse_time += delta
	var pulse_speed: float = 18.0 if _is_primed else 4.5
	var pulse_01: float = 0.5 + 0.5 * sin(_pulse_time * pulse_speed)
	var is_pastel: bool = GameState.current_phase == GameState.Phase.PASTEL

	if _aura_sprite != null:
		var base_aura: Color = Color(0.35, 0.95, 1.0, 1.0) if is_pastel else Color(1.0, 0.18, 0.52, 1.0)
		if _is_primed:
			base_aura = base_aura.lerp(Color(1.0, 0.16, 0.16, 1.0), pulse_01)
		base_aura.a = lerpf(0.25, 0.65, pulse_01)
		_aura_sprite.modulate = base_aura
		var aura_scale: float = lerpf(0.95, 1.12, pulse_01)
		_aura_sprite.scale = Vector2(aura_scale, aura_scale)

	var mat: ShaderMaterial = _sprite.material as ShaderMaterial if _sprite != null else null
	if mat != null:
		var outline_col: Color = Color(0.45, 0.98, 1.0, 0.95) if is_pastel else Color(1.0, 0.22, 0.55, 0.95)
		if _is_primed:
			outline_col = outline_col.lerp(Color(1.0, 0.2, 0.2, 1.0), pulse_01)
		mat.set_shader_parameter("outline_color", outline_col)

	var hit_animating: bool = _hit_tween != null and _hit_tween.is_valid()
	if _sprite != null and not hit_animating:
		var s: float = lerpf(0.96, 1.05, 0.5 + 0.5 * sin(_pulse_time * 4.5))
		_sprite.scale = Vector2(s, s)
		if _is_primed:
			_sprite.modulate = _get_phase_tint(GameState.current_phase).lerp(Color(1.85, 0.32, 0.32, 1.0), pulse_01)
			if _shake_tween == null or not _shake_tween.is_valid():
				_sprite.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))

	if _is_primed:
		_fuse_tick_timer -= delta
		if _fuse_tick_timer <= 0.0:
			_fuse_tick_timer = 0.28
			AudioManager.play_sfx("crate_tick", 1.75, -4.0, 0.1)


func take_damage(_amount: float, _bullet_type: int = 0) -> void:
	if _detonated:
		return
	hp -= 1
	if hp > 0:
		_is_primed = true
		_fuse_tick_timer = 0.22
		_play_hit_feedback()
		AudioManager.play_sfx("player_hit", randf_range(1.3, 1.45), -2.0)
		AudioManager.play_sfx("crate_tick", 1.85, 0.0, 0.05)
	else:
		detonate()


func detonate() -> void:
	if _detonated:
		return
	_detonated = true

	collision_layer = 0
	collision_mask = 0
	if _body_col != null:
		_body_col.set_deferred("disabled", true)
	if _hurtbox != null:
		_hurtbox.set_deferred("monitoring", false)
		_hurtbox.set_deferred("monitorable", false)
	if _hurtbox_col != null:
		_hurtbox_col.set_deferred("disabled", true)
	if _aura_sprite != null:
		_aura_sprite.visible = false
	if _sprite != null:
		_sprite.visible = false

	_spawn_explosion_fx()
	AudioManager.play_sfx("crate_explosion", randf_range(0.92, 1.06), 1.5)
	GameState.request_camera_shake(6.5)
	GameState.request_hit_stop(0.03)

	_damage_nearby_enemies()
	_spawn_phase_bullet_ring()
	queue_free()


func _play_hit_feedback() -> void:
	if _sprite == null:
		return
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_sprite.modulate = Color(3.5, 3.5, 3.5, 1.0)
	_sprite.scale = Vector2(1.28, 0.76)
	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(_sprite, "modulate", Color(1.6, 0.35, 0.35, 1.0), 0.16)
	_hit_tween.tween_property(_sprite, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	_shake_tween = create_tween()
	_shake_tween.tween_property(_sprite, "position", Vector2(-3.0, -1.5), 0.03)
	_shake_tween.tween_property(_sprite, "position", Vector2(3.0, 1.5), 0.03)
	_shake_tween.tween_property(_sprite, "position", Vector2(-2.0, 1.0), 0.03)
	_shake_tween.tween_property(_sprite, "position", Vector2.ZERO, 0.04)


func _on_phase_changed(new_phase: GameState.Phase) -> void:
	_apply_phase_tint(new_phase)


func _apply_phase_tint(phase: GameState.Phase) -> void:
	if _sprite != null and not _detonated:
		_sprite.modulate = _get_phase_tint(phase)


func _get_phase_tint(phase: GameState.Phase) -> Color:
	return Color(1.0, 0.96, 1.0, 1.0) if phase == GameState.Phase.PASTEL else Color(1.15, 0.82, 0.98, 1.0)


func _damage_nearby_enemies() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if node.get("is_dying") or node.get("_is_dying"):
			continue
		if not (node is Node2D):
			continue
		var enemy: Node2D = node as Node2D
		if global_position.distance_to(enemy.global_position) <= EXPLOSION_RADIUS:
			var push_dir: Vector2 = (enemy.global_position - global_position).normalized()
			if enemy.has_method("set_last_hit_direction"):
				enemy.call("set_last_hit_direction", push_dir)
			if enemy.has_method("take_damage"):
				enemy.call("take_damage", EXPLOSION_DAMAGE, BulletPool.BulletType.PLAYER_DOUBLE)


func _spawn_phase_bullet_ring() -> void:
	var bullet_type: int = (
		BulletPool.BulletType.ENEMY_PASTEL
		if GameState.current_phase == GameState.Phase.PASTEL
		else BulletPool.BulletType.ENEMY_DARK
	)
	for i: int in range(RING_BULLET_COUNT):
		var angle: float = (TAU / float(RING_BULLET_COUNT)) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		var b: Node2D = BulletPool.spawn_bullet(
			global_position + dir * 8.0,
			dir,
			RING_BULLET_SPEED,
			1,
			bullet_type,
			false
		)
		if b != null and b.has_method("enable_absorb_magnet"):
			b.call("enable_absorb_magnet", 0.08, 0.70)


func _spawn_explosion_fx() -> void:
	var host: Node = get_parent()
	if host == null:
		return

	var boom := Sprite2D.new()
	boom.texture = EXPLOSION_TEX
	boom.hframes = 9
	boom.vframes = 1
	boom.frame = 0
	boom.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boom.global_position = global_position
	boom.scale = Vector2(1.5, 1.5)
	boom.z_index = 18
	boom.z_as_relative = false
	host.add_child(boom)

	var b_tween: Tween = boom.create_tween()
	b_tween.set_parallel(true)
	b_tween.tween_method(
		func(f: float) -> void:
			if is_instance_valid(boom):
				boom.frame = clampi(int(f), 0, 8),
		0.0,
		8.9,
		0.36
	)
	b_tween.tween_property(boom, "modulate:a", 0.0, 0.14).set_delay(0.22)
	b_tween.chain().tween_callback(boom.queue_free)

	var sparks := CPUParticles2D.new()
	sparks.global_position = global_position
	sparks.z_index = 17
	sparks.z_as_relative = false
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 14
	sparks.lifetime = 0.36
	sparks.spread = 180.0
	sparks.initial_velocity_min = 42.0
	sparks.initial_velocity_max = 98.0
	sparks.gravity = Vector2.ZERO
	sparks.scale_amount_min = 1.8
	sparks.scale_amount_max = 3.2
	sparks.color = (
		Color(0.55, 0.96, 1.0, 1.0)
		if GameState.current_phase == GameState.Phase.PASTEL
		else Color(1.0, 0.38, 0.72, 1.0)
	)
	sparks.emitting = true
	host.add_child(sparks)

	var s_tween: Tween = sparks.create_tween()
	s_tween.tween_interval(0.42)
	s_tween.tween_callback(sparks.queue_free)
