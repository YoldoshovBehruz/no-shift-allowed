class_name BaseEnemy
extends CharacterBody2D
## Base class for all enemies and bosses. Handles HealthComponent, phase visuals, sprite sheet animation, Hurtbox, and arena helpers.

signal enemy_died(enemy: BaseEnemy)

const ARENA_CENTER: Vector2 = Vector2(240.0, 136.0)
const ARENA_MIN: Vector2 = Vector2(36.0, 36.0)
const ARENA_MAX: Vector2 = Vector2(444.0, 236.0)

@export var sprite_texture: Texture2D
@export var sprite_hframes: int = 1
@export var sprite_vframes: int = 1
@export var max_hp: float = 10.0
@export var enemy_phase: HealthComponent.EnemyPhase = HealthComponent.EnemyPhase.PASTEL

@export var pastel_color: Color = Color(1.0, 0.92, 0.96, 1.0)
@export var dark_color: Color = Color(1.25, 0.55, 0.78, 1.0)
@export var both_color: Color = Color(1.15, 0.85, 1.25, 1.0)

const PIXEL_FONT: Font = preload("res://assets/Comic Sans MS Pixel.ttf")
const IMMUNE_HINT_HIT_THRESHOLD: int = 2
const IMMUNE_HINT_COOLDOWN: float = 1.6
const IMMUNE_HINT_RISE_PX: float = 14.0
const IMMUNE_HINT_DURATION: float = 0.9

const SMOKE_DEATH_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Smoke/Smoke/SpriteSheet.png")
const EMOTE_TEXTURES: Dictionary = {
	"alert": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote22.png"),
	"rage": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote4.png"),
	"skull": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote15.png"),
	"dizzy": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote20.png"),
	"stun": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote3.png"),
	"phase": preload("res://assets/Ninja Adventure - Asset Pack/Ui/Emote/emote29.png"),
}

@export var knockback_immune: bool = false
@export var is_elite: bool = false

var health_component: HealthComponent
var room_origin: Vector2 = Vector2.ZERO
var arena_inset: float = 0.0
var is_dying: bool = false
var _sprite: Sprite2D
var _fallback_poly: Polygon2D
var _hp_fill: ColorRect
var _is_dying: bool = false
var _anim_timer: float = 0.0
var _knockback_velocity: Vector2 = Vector2.ZERO
var _last_hit_dir: Vector2 = Vector2.ZERO
var _base_visual_scale: Vector2 = Vector2.ONE
var _squash_tween: Tween = null
var _base_emote_sprite: Sprite2D = null
var _base_emote_tween: Tween = null
var _immune_hit_streak: int = 0
var _immune_hint_next_msec: int = 0


func _ready() -> void:
	z_index = 5
	z_as_relative = false
	add_to_group("enemies")

	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	_fallback_poly = get_node_or_null("FallbackPolygon") as Polygon2D
	_hp_fill = get_node_or_null("HpBarBg/HpBarFill") as ColorRect

	_setup_visuals()
	_setup_health_component()
	GameState.phase_changed.connect(_on_game_phase_changed)
	_apply_phase_color()
	_on_enemy_ready()
	_cache_base_visual_scale()


func _cache_base_visual_scale() -> void:
	if _sprite != null and _sprite.visible:
		_base_visual_scale = _sprite.scale
	elif _fallback_poly != null and _fallback_poly.visible:
		_base_visual_scale = _fallback_poly.scale
	else:
		_base_visual_scale = Vector2.ONE


func _physics_process(delta: float) -> void:
	if _is_dying or is_dying or knockback_immune:
		return
	if _knockback_velocity.length_squared() > 4.0:
		move_and_collide(_knockback_velocity * delta)
		global_position = clamp_to_arena(global_position, 8.0)
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 420.0 * delta)


func _on_enemy_ready() -> void:
	pass


func _setup_visuals() -> void:
	if _sprite != null and sprite_texture != null:
		_sprite.texture = sprite_texture
		_sprite.hframes = maxi(1, sprite_hframes)
		_sprite.vframes = maxi(1, sprite_vframes)
		_sprite.frame = 0
		_sprite.visible = true
		if _fallback_poly != null:
			_fallback_poly.visible = false
	elif _fallback_poly != null:
		_fallback_poly.visible = true
		if _sprite != null:
			_sprite.visible = false
	elif _sprite != null:
		var fallback := PlaceholderTexture2D.new()
		fallback.size = Vector2(16.0, 16.0)
		_sprite.texture = fallback
		_sprite.visible = true


func set_sprite_sheet(tex: Texture2D, hframes_count: int = 1, vframes_count: int = 1) -> void:
	if sprite_texture != null or tex == null or _sprite == null:
		return
	_sprite.texture = tex
	_sprite.hframes = maxi(1, hframes_count)
	_sprite.vframes = maxi(1, vframes_count)
	_sprite.frame_coords = Vector2i.ZERO
	_sprite.visible = true
	if _fallback_poly != null:
		_fallback_poly.visible = false
	if health_component != null:
		health_component.visual_node = _get_active_visual()
	_apply_phase_color()


func swap_sprite_texture(tex: Texture2D, hframes_count: int = 1, vframes_count: int = 1) -> void:
	if tex == null or _sprite == null:
		return
	_sprite.texture = tex
	_sprite.hframes = maxi(1, hframes_count)
	_sprite.vframes = maxi(1, vframes_count)
	_sprite.visible = true
	if _fallback_poly != null:
		_fallback_poly.visible = false


func update_directional_walk_anim(dir: Vector2, delta: float, fps: float = 6.0) -> void:
	if _sprite == null or not _sprite.visible:
		return
	if _sprite.hframes < 4 or _sprite.vframes < 4:
		update_strip_anim(delta, fps)
		return
	_anim_timer += delta
	var col: int = 0
	if absf(dir.x) > absf(dir.y):
		col = 2 if dir.x < 0.0 else 3
	else:
		col = 1 if dir.y < 0.0 else 0
	var row: int = int(_anim_timer * fps) % _sprite.vframes
	_sprite.frame_coords = Vector2i(col, row)


func update_strip_anim(delta: float, fps: float = 7.0) -> void:
	if _sprite == null or not _sprite.visible or _sprite.hframes <= 1:
		return
	_anim_timer += delta
	var col: int = int(_anim_timer * fps) % _sprite.hframes
	_sprite.frame_coords = Vector2i(col, 0)


func update_character_sheet_anim(dir: Vector2, delta: float, is_moving: bool = true, is_attacking: bool = false, fps: float = 8.0) -> void:
	## Drives Ninja Adventure 4x7 Character SpriteSheets (rows 0..3 walk, row 4 attack).
	if _sprite == null or not _sprite.visible:
		return
	if _sprite.hframes < 4 or _sprite.vframes < 5:
		update_directional_walk_anim(dir, delta, fps)
		return
	var col: int = 0
	if absf(dir.x) > absf(dir.y):
		col = 2 if dir.x < 0.0 else 3
	else:
		col = 1 if dir.y < 0.0 else 0
	var row: int = 0
	if is_attacking:
		row = 4
	elif is_moving:
		_anim_timer += delta
		row = int(_anim_timer * fps) % 4
	else:
		_anim_timer = 0.0
		row = 0
	_sprite.frame_coords = Vector2i(col, row)


func _setup_health_component() -> void:
	health_component = get_node_or_null("HealthComponent") as HealthComponent
	if health_component == null:
		health_component = HealthComponent.new()
		health_component.name = "HealthComponent"
		add_child(health_component)

	health_component.enemy_phase = enemy_phase
	health_component.visual_node = _get_active_visual()
	health_component.set_max_hp(max_hp)
	health_component.hp_changed.connect(_on_hp_changed)
	health_component.died.connect(_on_died)
	health_component.disguise_stripped_changed.connect(_on_disguise_stripped_changed)
	_on_hp_changed(health_component.current_hp, health_component.max_hp)


func _get_active_visual() -> CanvasItem:
	if _sprite != null and _sprite.visible:
		return _sprite
	if _fallback_poly != null:
		return _fallback_poly
	return self


func get_phase_color(phase: HealthComponent.EnemyPhase) -> Color:
	match phase:
		HealthComponent.EnemyPhase.PASTEL:
			return pastel_color
		HealthComponent.EnemyPhase.DARK:
			return dark_color
		_:
			return both_color


func set_enemy_phase(new_phase: HealthComponent.EnemyPhase) -> void:
	enemy_phase = new_phase
	if health_component != null:
		health_component.enemy_phase = new_phase
	_apply_phase_color()


func _on_game_phase_changed(_new_phase: GameState.Phase) -> void:
	if health_component != null and health_component.disguise_stripped_timer > 0.0:
		return
	_apply_phase_color()


func _apply_phase_color() -> void:
	var c: Color = get_phase_color(enemy_phase)
	if GameState.current_phase == GameState.Phase.DARK:
		c = Color(c.r * 1.2, c.g * 1.2, c.b * 1.2, 1.0)
	var visual: CanvasItem = _get_active_visual()
	if health_component != null:
		health_component.base_color = c
	if visual != null:
		visual.modulate = c


func set_last_hit_direction(dir: Vector2) -> void:
	_last_hit_dir = dir.normalized() if dir.length_squared() > 0.0 else Vector2.ZERO


func take_damage(amount: float, bullet_type: int) -> void:
	if _is_dying or is_dying or health_component == null:
		return
	var blocked_by_phase: bool = amount > 0.0 and not health_component.is_dead and health_component.get_damage_multiplier(bullet_type) <= 0.0
	var dealt: float = health_component.apply_damage(amount, bullet_type)
	if blocked_by_phase and dealt <= 0.0:
		_on_phase_immune_hit()
		return
	if dealt > 0.0:
		_immune_hit_streak = 0
	if not _is_dying and not is_dying and health_component.current_hp > 0.0:
		_play_hit_squash()
		if not knockback_immune and _last_hit_dir.length_squared() > 0.0:
			_knockback_velocity = _last_hit_dir * 72.0


func _on_phase_immune_hit() -> void:
	_immune_hit_streak += 1
	if _immune_hit_streak < IMMUNE_HINT_HIT_THRESHOLD:
		return
	var now_msec: int = Time.get_ticks_msec()
	if now_msec < _immune_hint_next_msec:
		return
	_immune_hint_next_msec = now_msec + int(roundf(IMMUNE_HINT_COOLDOWN * 1000.0))
	_immune_hit_streak = 0
	_spawn_immune_phase_hint()


func _get_immune_hint_y_offset() -> float:
	return -24.0


func _spawn_immune_phase_hint() -> void:
	var host: Node = get_parent()
	if host == null:
		return

	var hint_color: Color = (
		Color(0.42, 0.92, 1.0, 1.0)
		if enemy_phase == HealthComponent.EnemyPhase.PASTEL
		else Color(1.0, 0.25, 0.55, 1.0)
	)

	var a_min: Vector2 = get_arena_min()
	var a_max: Vector2 = get_arena_max()
	var spawn_x: float = clampf(global_position.x, a_min.x + 56.0, a_max.x - 56.0)
	var spawn_y: float = global_position.y + _get_immune_hint_y_offset()

	var anchor := Node2D.new()
	anchor.global_position = Vector2(spawn_x, spawn_y)
	anchor.z_index = 40
	anchor.z_as_relative = false
	host.add_child(anchor)

	var lbl := Label.new()
	lbl.text = GameState.tc("hint_immune_shift")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-96.0, -10.0)
	lbl.size = Vector2(192.0, 20.0)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", hint_color)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 2)
	anchor.add_child(lbl)

	var tween: Tween = anchor.create_tween()
	tween.set_parallel(true)
	tween.tween_property(anchor, "global_position:y", spawn_y - IMMUNE_HINT_RISE_PX, IMMUNE_HINT_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(anchor, "modulate:a", 0.0, IMMUNE_HINT_DURATION * 0.55).set_delay(IMMUNE_HINT_DURATION * 0.45)
	tween.chain().tween_callback(anchor.queue_free)


func _play_hit_squash() -> void:
	var visual: Node2D = _get_active_visual() as Node2D
	if visual == null:
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	visual.scale = Vector2(_base_visual_scale.x * 1.24, _base_visual_scale.y * 0.78)
	_squash_tween = create_tween()
	_squash_tween.tween_property(visual, "scale", _base_visual_scale, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func show_emote(emote_key: String, duration: float = 0.45) -> void:
	if _is_dying or is_dying:
		return
	var tex: Texture2D = EMOTE_TEXTURES.get(emote_key, EMOTE_TEXTURES["alert"]) as Texture2D
	if tex == null:
		return
	if _base_emote_sprite == null or not is_instance_valid(_base_emote_sprite):
		_base_emote_sprite = Sprite2D.new()
		_base_emote_sprite.name = "EmoteSprite"
		_base_emote_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_base_emote_sprite.z_index = 25
		_base_emote_sprite.position = Vector2(0.0, -22.0)
		add_child(_base_emote_sprite)
	_base_emote_sprite.texture = tex
	_base_emote_sprite.visible = true
	_base_emote_sprite.modulate = Color.WHITE
	_base_emote_sprite.scale = Vector2(1.25, 1.25)
	if _base_emote_tween != null and _base_emote_tween.is_valid():
		_base_emote_tween.kill()
	_base_emote_tween = create_tween()
	_base_emote_tween.tween_property(_base_emote_sprite, "scale", Vector2(0.86, 0.86), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_base_emote_tween.tween_interval(maxf(0.05, duration - 0.14))
	_base_emote_tween.tween_callback(func() -> void:
		if is_instance_valid(_base_emote_sprite):
			_base_emote_sprite.visible = false
	)


func strip_disguise(duration: float = 3.0) -> void:
	if _is_dying or is_dying or health_component == null:
		return
	health_component.strip_disguise(duration)


func _on_disguise_stripped_changed(is_stripped: bool) -> void:
	var visual: CanvasItem = _get_active_visual()
	if visual == null:
		return
	if is_stripped:
		var vulnerable_color := Color(1.0, 0.95, 0.45, 1.0)
		health_component.base_color = vulnerable_color
		visual.modulate = vulnerable_color
		show_emote("stun", 0.5)
	else:
		_apply_phase_color()


func _on_hp_changed(current: float, maximum: float) -> void:
	if _hp_fill != null:
		var ratio: float = clampf(current / maxf(1.0, maximum), 0.0, 1.0)
		_hp_fill.size.x = 16.0 * ratio


func _on_died() -> void:
	if _is_dying or is_dying:
		return
	_is_dying = true
	is_dying = true
	_knockback_velocity = Vector2.ZERO
	_disable_enemy_collisions()
	queue_redraw()
	if is_in_group("enemies"):
		remove_from_group("enemies")
	if _base_emote_sprite != null and is_instance_valid(_base_emote_sprite):
		_base_emote_sprite.visible = false
	if _base_emote_tween != null and _base_emote_tween.is_valid():
		_base_emote_tween.kill()

	GameState.record_enemy_defeated()
	AudioManager.play_sfx("enemy_death", randf_range(0.92, 1.08))
	if is_elite or (health_component != null and health_component.max_hp >= 5.0):
		GameState.request_hit_stop(0.03)

	enemy_died.emit(self)
	_on_before_death()
	_play_death_animation()


func _disable_enemy_collisions() -> void:
	collision_layer = 0
	collision_mask = 0
	var hp_bg: CanvasItem = get_node_or_null("HpBarBg") as CanvasItem
	if hp_bg != null:
		hp_bg.visible = false
	for child: Node in get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			child.set_deferred("disabled", true)
		elif child is Area2D:
			var area: Area2D = child as Area2D
			area.set_deferred("monitoring", false)
			area.set_deferred("monitorable", false)
			for sub: Node in area.get_children():
				if sub is CollisionShape2D or sub is CollisionPolygon2D:
					sub.set_deferred("disabled", true)


func _play_death_animation() -> void:
	if health_component != null:
		health_component.cancel_flash()
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()

	_spawn_death_fx()

	var visual: Node2D = _get_active_visual() as Node2D
	if visual == null:
		queue_free()
		return

	if visual is Sprite2D:
		var spr: Sprite2D = visual as Sprite2D
		if spr.vframes >= 7:
			spr.frame_coords = Vector2i(0, 6)

	visual.modulate = Color(3.0, 3.0, 3.0, 1.0)
	var knock_dir: Vector2 = _last_hit_dir if _last_hit_dir.length_squared() > 0.01 else Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	var target_pos: Vector2 = clamp_to_arena(global_position + knock_dir * (0.0 if knockback_immune else 14.0), 8.0)

	var death_tween: Tween = create_tween()
	if not knockback_immune:
		death_tween.tween_property(self, "global_position", target_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	death_tween.parallel().tween_property(visual, "scale", Vector2(_base_visual_scale.x * 1.3, _base_visual_scale.y * 0.2), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	death_tween.tween_property(visual, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	death_tween.parallel().tween_property(visual, "rotation", randf_range(-0.65, 0.65), 0.25)
	death_tween.parallel().tween_property(visual, "modulate:a", 0.0, 0.25)
	death_tween.tween_callback(queue_free)


func _spawn_death_fx() -> void:
	var host: Node = get_parent()
	if host == null:
		return

	var smoke := Sprite2D.new()
	smoke.texture = SMOKE_DEATH_TEX
	smoke.hframes = 6
	smoke.vframes = 1
	smoke.frame = 0
	smoke.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	smoke.global_position = global_position
	smoke.z_index = 14
	smoke.z_as_relative = false
	host.add_child(smoke)

	var smoke_tween: Tween = smoke.create_tween()
	smoke_tween.set_parallel(true)
	smoke_tween.tween_method(
		func(f: float) -> void:
			if is_instance_valid(smoke):
				smoke.frame = clampi(int(f), 0, 5),
		0.0,
		5.9,
		0.32
	)
	smoke_tween.tween_property(smoke, "modulate:a", 0.0, 0.32)
	smoke_tween.chain().tween_callback(smoke.queue_free)

	var particles := CPUParticles2D.new()
	particles.global_position = global_position
	particles.z_index = 15
	particles.z_as_relative = false
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 7
	particles.lifetime = 0.32
	particles.spread = 180.0
	particles.initial_velocity_min = 32.0
	particles.initial_velocity_max = 76.0
	particles.gravity = Vector2.ZERO
	particles.scale_amount_min = 1.6
	particles.scale_amount_max = 2.8
	particles.color = get_phase_color(enemy_phase)
	particles.emitting = true
	host.add_child(particles)

	var p_tween: Tween = particles.create_tween()
	p_tween.tween_interval(0.38)
	p_tween.tween_callback(particles.queue_free)


func _on_before_death() -> void:
	pass


func get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func get_arena_center() -> Vector2:
	return room_origin + ARENA_CENTER


func get_arena_min() -> Vector2:
	return room_origin + ARENA_MIN + Vector2(arena_inset, arena_inset)


func get_arena_max() -> Vector2:
	return room_origin + ARENA_MAX - Vector2(arena_inset, arena_inset)


func clamp_to_arena(pos: Vector2, margin: float = 0.0) -> Vector2:
	var a_min: Vector2 = get_arena_min()
	var a_max: Vector2 = get_arena_max()
	return Vector2(
		clampf(pos.x, a_min.x + margin, a_max.x - margin),
		clampf(pos.y, a_min.y + margin, a_max.y - margin)
	)
