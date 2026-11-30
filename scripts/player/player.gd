class_name Player extends CharacterBody2D

signal move_tween_finished
signal moved

enum Direction { LEFT, RIGHT, UP, DOWN }

var directions = {
	Direction.LEFT : Vector2.LEFT,
	Direction.RIGHT : Vector2.RIGHT,
	Direction.UP : Vector2.UP,
	Direction.DOWN : Vector2.DOWN
}

var inputs = {
	"move_left" : Vector2.LEFT,
	"move_right" : Vector2.RIGHT,
	"move_up" : Vector2.UP,
	"move_down" : Vector2.DOWN
}

@onready var wasd : Control = $WASD
@onready var reset_timer : Timer = $ResetTimer
@onready var sprite : AnimatedSprite2D = $AnimatedSprite2D
@export var sprite_init_pos : float = -11.0
var hold_time : float = 0.9
@export var facing : Direction = Direction.DOWN
var is_moving : bool = false # make this into a state machine later if necessary
var floating : bool = false
@export var fiery : bool = false
var float_tween : Tween = null

@export var wind_rune_texture: Texture2D
@export var fire_rune_texture: Texture2D
@export var around_rune_texture: Texture2D
@export var below_rune_texture: Texture2D
@export var there_rune_texture: Texture2D

@onready var element_rune : Sprite2D = $ElementRune
@onready var modifier_rune : Sprite2D = $ModifierRune

@onready var spell_controller: SpellController = $SpellController


# Called when the node enters the scene tree for the first time.
func _ready():
	#position = position.snapped(Vector2.ONE * G.TILE_SIZE)
	
	# clear floating visuals
	floating = false
	#sprite.global_position.y = global_position.y
	sprite.material.set_shader_parameter("onoff", 0.0)
	
	SFX.set_loop(self, &"FireBelowAudio", SFX.fire_below, fiery)

	# set up reset timer
	reset_timer.wait_time = hold_time
	reset_timer.one_shot = true
	reset_timer.timeout.connect(reset_level)
	
	spell_controller.selection_changed.connect(_on_spell_selection_changed)
	
	_on_spell_selection_changed(spell_controller.currentElement, spell_controller.currentModifier)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	#if fiery:
		#sprite.modulate = Color(sprite.modulate.r, fposmod(sprite.modulate.g - 1.0 * delta, 1.0), fposmod(sprite.modulate.b - 1.0 * delta, 1.0))
	
	# changed the raycast to handle the input action rather than direction
	if is_moving:
		return
	
	for action in inputs:
		if Input.is_action_pressed(action):
			update_dir(action)
			
			var collider = raycast_query(inputs[action], 1.0).get("collider")
			if collider is Interactable and (collider.float_over and !floating):
				print("Pit collided! Can't pass over this without floating.")
			elif collider is Interactable and collider.impassable:
				print("Wall collided! We can't pass this.")
			else:
				move(action)

func _unhandled_input(event):
	# This is separate from movement code to allow the player to change which way they are
	# facing even if they are colliding with an object
	
	# Level reset handling
	if event.is_action_pressed("reset_level"):
		reset_timer.start()
	elif event.is_action_released("reset_level"):
		reset_timer.stop()
	
	# DEBUG RAYCAST
	if event.is_action_pressed("DEBUG RAYCAST"):
		print(raycast_query(directions[facing], 3.0))

func update_dir(dir: String) -> void:
	match dir:
		"move_left":
			facing = Direction.LEFT
			sprite.animation = "left"
		"move_right":
			facing = Direction.RIGHT
			sprite.animation = "right"
		"move_up":
			facing = Direction.UP
			sprite.animation = "back"
		"move_down":
			facing = Direction.DOWN
			sprite.animation = "front"

# let's roll!
func move(dir):
	# old movement
	# position += inputs[dir] * G.TILE_SIZE
	
	# new smooth movement
	is_moving = true
	var move_tween = create_tween()
	move_tween.tween_property(self, "position", position + inputs[dir] * G.TILE_SIZE, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# set up signal for when movement finishes, so that game does not accept new movement inputs until current is done
	move_tween.finished.connect(_on_move_tween_finished)
	
	if !floating:
		SFX.play_once(self, SFX.player_step)
	moved.emit()

func raycast_query(
	direction: Vector2,
	range_in_tiles: float
) -> Dictionary: # static typed for readability. why not!
	var space_state := get_viewport().get_world_2d().direct_space_state

	# global position rather than local since i think space_state uses globals only?
	var start := global_position
	var end = global_position + direction * (
		range_in_tiles * G.TILE_SIZE + 1.0
	)
	
	# prev ray = position + directioin * G.TILE_SIZE / 2. this didn't reach the end of the tile!
	# we'd go from center to center and this just pushes us a lil more in
	
	
	# the ray only went halfway into the next space, and mixed with the dir issues, made the ray a bit unreliable

	var query := PhysicsRayQueryParameters2D.create(start, end)

	query.collide_with_areas = true
	query.collide_with_bodies = true # in case we want body2D's to come into play
	query.exclude = [self.get_rid()]

	return space_state.intersect_ray(query)

func get_wind(dir : Vector2):
	if !floating:
		floating = true
		# bob up and down
		sprite.global_position.y = global_position.y - 21
		sprite.material.set_shader_parameter("onoff", 1.0)
	else:
		floating = false
		sprite.global_position.y = global_position.y - 11
		sprite.material.set_shader_parameter("onoff", 0.0)

	SFX.set_loop(self, &"WindBelowAudio", SFX.wind_below, floating)

func get_fire():
	if !fiery:
		fiery = true
	elif fiery:
		fiery = false
		#sprite.modulate = Color(1.0, 1.0, 1.0)

	SFX.set_loop(self, &"FireBelowAudio", SFX.fire_below, fiery)

func reset_level():
	print("Resetting level...")
	FadeScreen.transition()
	await FadeScreen.on_transition_finished
	get_tree().reload_current_scene()

func _on_move_tween_finished():
	# ok i take new movement now !
	is_moving = false

func update_element_rune(element: SpellController.Element) -> void:
	match element:
		SpellController.Element.WIND:
			element_rune.texture = wind_rune_texture
			element_rune.show()
		SpellController.Element.FIRE:
			element_rune.texture = fire_rune_texture
			element_rune.show()
		_:
			element_rune.hide()

func update_modifier_rune(modifier: SpellController.Modifier) -> void:
	match modifier:
		SpellController.Modifier.AROUND:
			modifier_rune.texture = around_rune_texture
			modifier_rune.show()
		SpellController.Modifier.BELOW:
			modifier_rune.texture = below_rune_texture
			modifier_rune.show()
		SpellController.Modifier.THERE:
			modifier_rune.texture = there_rune_texture
			modifier_rune.show()
		_:
			modifier_rune.hide()

func _on_spell_selection_changed(element: SpellController.Element, modifier: SpellController.Modifier)-> void:
	update_element_rune(element)
	update_modifier_rune(modifier)
