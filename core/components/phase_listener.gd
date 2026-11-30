class_name PhaseListener
extends Node
## Reusable component that subscribes to GameState.phase_changed and syncs on ready.

signal phase_updated(new_phase: GameState.Phase)
signal switched_to_pastel
signal switched_to_dark

@export var target_visual: CanvasItem
@export var apply_tint: bool = false
@export var pastel_tint: Color = Color.WHITE
@export var dark_tint: Color = Color(0.9, 0.35, 0.55, 1.0)


func _ready() -> void:
	GameState.phase_changed.connect(_on_phase_changed)
	_apply_phase(GameState.current_phase)


func _on_phase_changed(new_phase: GameState.Phase) -> void:
	_apply_phase(new_phase)


func _apply_phase(phase: GameState.Phase) -> void:
	if apply_tint and target_visual != null:
		target_visual.modulate = pastel_tint if phase == GameState.Phase.PASTEL else dark_tint

	phase_updated.emit(phase)
	if phase == GameState.Phase.PASTEL:
		switched_to_pastel.emit()
	else:
		switched_to_dark.emit()
