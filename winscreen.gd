extends CanvasLayer

@export var display_secs: float = 4.0
@export_file("*.tscn") var menu_scene: String

func _ready() -> void:
	
	# Allow the incoming fade-in to complete.
	var fade_in_duration: float = (
		FadeScreen.anim_player
		.get_animation("fade_to_normal")
		.length
	)

	await get_tree().create_timer(
		fade_in_duration + display_secs
	).timeout

	# Fade the win screen to black.
	FadeScreen.transition()
	await FadeScreen.on_transition_finished

	# Change to the menu while black.
	var error := get_tree().change_scene_to_file(menu_scene)

	if error != OK:
		push_error("Could not load menu: " + menu_scene)
