class_name Grate extends Interactable


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	impassable = true
	
	if connected_to:
		connected_to.connect("activated", _on_connection_on)
		connected_to.connect("deactivated", _on_connection_off)

func _on_connection_on():
	if impassable:
		SFX.play_once(self, SFX.grate_slide)
	impassable = false
	visible = false
	collider.set_deferred("disabled", true)

func _on_connection_off():
	impassable = true
	visible = true
	collider.set_deferred("disabled", false)
