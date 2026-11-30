extends BaseActArena
## Act 2: Archive of Forgotten Letters — seamless 4-hall map connected by rune/pipe stone corridors.


func _init() -> void:
	act_index = 2


func _ready() -> void:
	super._ready()
	var inscriptions: Node = get_node_or_null("FloorInscriptions")
	if inscriptions != null:
		for child: Node in inscriptions.get_children():
			if child is Label:
				var lbl: Label = child as Label
				var raw_text: String = "NO SHIFT" if (lbl.name == "Insc2" or lbl.name == "Insc5") else lbl.text
				lbl.text = GameState.censor_text(raw_text)
