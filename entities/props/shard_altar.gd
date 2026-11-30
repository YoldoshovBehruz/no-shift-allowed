class_name ShardAltar
extends Area2D
## Interactive Shift Shard Altar spawned after clearing a combat room.

signal activated

const ARTIFACT_BASE_Y: float = -11.0
const BOB_AMPLITUDE: float = 2.5
const BOB_SPEED: float = 4.0
const GLOW_SPEED: float = 3.0

var _anim_time: float = 0.0
var _is_collected: bool = false

@onready var _shadow: Sprite2D = $Shadow
@onready var _pedestal: Sprite2D = $Pedestal
@onready var _artifact: Sprite2D = $Artifact
@onready var _sparkles: CPUParticles2D = $Sparkles


func _ready() -> void:
	_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pedestal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_artifact.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sparkles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	area_entered.connect(_on_area_entered)

	scale = Vector2(0.1, 0.1)
	modulate.a = 0.0
	var spawn_tween: Tween = create_tween()
	spawn_tween.set_parallel(true)
	spawn_tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spawn_tween.tween_property(self, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_anim_time += delta

	var bob: float = sin(_anim_time * BOB_SPEED)
	_artifact.position.y = ARTIFACT_BASE_Y + bob * BOB_AMPLITUDE

	var glow: float = 0.5 + 0.5 * sin(_anim_time * GLOW_SPEED)
	_artifact.modulate = Color(
		lerpf(0.96, 1.18, glow),
		lerpf(1.0, 1.24, glow),
		lerpf(1.04, 1.32, glow),
		1.0
	)
	_shadow.modulate.a = lerpf(0.48, 0.58, 0.5 - 0.5 * bob)


func _on_area_entered(area: Area2D) -> void:
	if _is_collected:
		return
	var parent_node: Node = area.get_parent()
	if parent_node != null and parent_node.is_in_group("player"):
		_is_collected = true
		set_deferred("monitoring", false)
		activated.emit()
		queue_free()
