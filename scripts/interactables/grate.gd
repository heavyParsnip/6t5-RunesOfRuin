class_name Grate extends Interactable

@onready var a_sprite : AnimatedSprite2D = $AnimatedSprite2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	impassable = true
	
	if connected_to:
		connected_to.connect("activated", _on_connection_on)
		connected_to.connect("deactivated", _on_connection_off)

func _on_connection_on():
	if impassable:
		SFX.play_once(self, SFX.grate_slide)
		a_sprite.play("open")
	impassable = false
	collider.set_deferred("disabled", true)

func _on_connection_off():
	if !impassable:
			a_sprite.play("close")
			await a_sprite.animation_finished
			a_sprite.play("default")
	impassable = true
	collider.set_deferred("disabled", false)
