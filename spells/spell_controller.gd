class_name SpellController extends Node

signal spell_casted # fire when a spell is casted
signal selection_changed(element: Element, modifier: Modifier)

enum Element{
	NONE,
	WIND,
	FIRE
}

enum Modifier{
	NONE,
	AROUND,
	BELOW,
	THERE
}

@export_flags_2d_physics var spell_mask : int = 1 # lets us mess w the masks
@export_range(1.0, 64.0) var target_query_size := 32.0 # finding interactables
@export var wind_gust : PackedScene
@export var spell_fx : PackedScene
@export var wind_around_fx : PackedScene
@export var wind_there_fx : PackedScene
@export var sfx_parent : Node2D

@onready var player : Player = get_parent() as Player

var fireball : PackedScene = preload("res://scripts/interactables/fireball.tscn")
var journal : Journal
var currentElement = Element.NONE
var currentModifier = Modifier.NONE

var isCasting = false
var spellActive = false


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	journal = get_tree().get_first_node_in_group("journal_ui")
	if journal:
		journal.element_selected.connect(_on_element_selected)
		journal.modifier_selected.connect(_on_modifier_selected)
		journal.casted.connect(_on_casted)
	
func cast_selected_spell() -> void:
	if isCasting:
		return # no double dipping
	
	if currentElement == Element.NONE || currentModifier == Modifier.NONE:
		print("Forgot to select either element or modifier.")
		print("Element was: ", currentElement)
		print("Modifier was: ", currentModifier)
		return
	
	isCasting = true # now we're actually casting
	spellActive = true
	spell_casted.emit()
	
	# so turns out godot doesn't have switches? but there's matches? let's try a match 
	match currentModifier:
		Modifier.AROUND:
			cast_around(currentElement)
		Modifier.BELOW:
			cast_below(currentElement)
		Modifier.THERE:
			cast_there(currentElement)
		
	isCasting = false # ready to do another.

func cast_around(element: Element) -> void:
	if player.fiery or player.floating:
		return
	match element:
		Element.WIND:
			cast_wind_around()
		Element.FIRE:
			cast_fire_around()

func cast_below(element : Element) -> void:
	match element:
		Element.WIND:
			cast_wind_below()
		Element.FIRE:
			cast_fire_below()

func cast_there(element : Element) -> void:
	if player.fiery or player.floating:
		return
	match element:
		Element.WIND:
			cast_wind_there()
		Element.FIRE:
			cast_fire_there()

func find_interactables_at(position: Vector2) -> Array[Interactable]:
	# https://www.reddit.com/r/godot/comments/18y85jd/the_code_works_but_wondering_if_there_is_a_better/
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = RectangleShape2D.new() # internet says a solid shape is better than a ray
	query.shape.size = Vector2.ONE * target_query_size # so this is how long we want or casted rectangle 2 look
	query.transform = Transform2D(0.0, position) # where the ray go
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = spell_mask
	query.exclude = [player.get_rid()]
	
	var hits:= player.get_world_2d().direct_space_state.intersect_shape(query, 10) # in what world will there be more than 10 objs
	
	var interactables: Array[Interactable] = []
	for hit in hits:
		var collider = hit.get("collider")
		if collider is Interactable:
			interactables.append(collider as Interactable)
	
	return interactables

# TO BE DEPRECATED, REPLACING WITH spawn_fx()
func wind_sfx(world_pos : Vector2, direction : Vector2 = Vector2.ZERO) -> void:
	var gust := wind_gust.instantiate() as WindGust
	get_tree().current_scene.add_child(gust)
	
	gust.global_position = world_pos
	gust.set_angle(direction)
	#gust.play()

# Play the specified FX at the set location and direction.
# Add an 'attach' for the animation to follow the selected node if it moves
func spawn_fx(world_pos : Vector2, dir : Vector2, name : String = "default", attach : Node = get_tree().current_scene) -> SpellFX:
	var fx := spell_fx.instantiate() as SpellFX
	attach.add_child(fx)
	
	fx.global_position = world_pos
	fx.set_angle(dir)
	fx.sprite.play(name)
	
	return fx

func cast_wind_around() -> void:
	SFX.play_once(player, SFX.wind_around)
	# Play one effect at the player's position.
	spawn_fx(player.global_position, Vector2.ZERO, "wind_around", player)

	# Apply wind to the four adjacent cells.
	var affected_cells = SpellTypes.aroundModifier(player.global_position, 1)

	for cell in affected_cells:
		var interactables = find_interactables_at(cell.pos)
		for interactable in interactables:
			interactable.get_spell(Element.WIND, cell.dir)

#func cast_wind_around() -> void:
	#var affectedCells := SpellTypes.aroundModifier(player.global_position, 1)
	#
	## for cells in affectedCells:
	## check if there's an interactable at the cell
	## if there is, apply wind to it, moving it back 1 tile based on direction
	#
	#for cells in affectedCells:
		#
		#wind_sfx(cells.pos, cells.dir)
		#var interactables := find_interactables_at(cells.pos)
		#print(interactables)
		#for interactable in interactables:
			#interactable.get_spell(Element.WIND, cells.dir)
	#
	## how's this gonna work?
	## get a list of targets that it's going to affect
	## for each target in targets apply effect
	## effect applied is moving each away by 1 space based on player pos and dir
	## each interactable should have like. impacted by x sort of spell
	## so we'd pass wind_impact or whateva onto each targeted item
	#pass

func cast_fire_around() -> void:
	SFX.play_once(player, SFX.fire_around)
	# Play one effect at the player's position.
	spawn_fx(player.global_position, Vector2.ZERO, "fire_around", player)

	# Apply wind to the four adjacent cells.
	var affected_cells = SpellTypes.aroundModifier(player.global_position, 1)

	for cell in affected_cells:
		var interactables = find_interactables_at(cell.pos)
		for interactable in interactables:
			interactable.get_spell(Element.FIRE, cell.dir)

func cast_wind_below() -> void:
	# only ever affects the player's cell
	var cell := SpellTypes.belowModifier(player.global_position)
	
	wind_sfx(cell.pos, cell.dir)
	
	#var player : Player = G.get_player()
	
	if !player.floating:	
		var fx = spawn_fx(player.global_position, Vector2.ZERO, "wind_below_a", player)
		await fx.sprite.animation_finished
		fx.sprite.play("wind_below_b")
	else:
		for c in player.get_children():
			if c is SpellFX:
				c.queue_free()
	
	player.get_wind(Vector2.DOWN)
	
	#var interactables := get_node()
	
	#for i in interactables:
		#i.get_spell(Element.WIND, cell.dir)

func cast_fire_below() -> void:
	
	if !player.fiery:
		var fx = spawn_fx(player.global_position, Vector2.ZERO, "fire_below_a", player)
		fx.scale = Vector2(0.7,0.7)
		await fx.sprite.animation_finished
		fx.sprite.play("fire_below_b")
	else:
		for c in player.get_children():
			if c is SpellFX:
				c.queue_free()
	
	player.get_fire()

func cast_wind_there() -> void:
	SFX.play_once(player, SFX.wind_there)
	
	var cell := SpellTypes.thereModifier(player.global_position, player.directions.get(player.facing))
	var interactables := find_interactables_at(cell.pos)
	
	for interactable in interactables:
		interactable.get_spell(Element.WIND, -cell.dir) # push backwards !
		spawn_fx(cell.pos, Vector2(-cell.dir.y, cell.dir.x), "wind_there", interactable) # direction is a lil wonky bc of orientation of the sprite
	
	# anything pulled will be on the same tile, so no need to play multiple 
	# instances of the same sound/effect
	#wind_sfx(cell.pos, cell.dir)

func cast_fire_there() -> void:
	SFX.play_once(player, SFX.fire_there)
	var fire : Interactable = fireball.instantiate()
	fire.global_position = player.global_position
	fire.rotation = player.directions.get(player.facing).angle()
	add_child(fire)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(("selectWind")):
		select_element(Element.WIND)
		print("WIND selected")
	elif event.is_action_pressed("selectAround"):
		select_modifier(Modifier.AROUND)
		print("AROUND selected")
	elif event.is_action_pressed("selectBelow"):
		select_modifier(Modifier.BELOW)
		print("BELOW selected")
	elif event.is_action_pressed("selectThere"):
		select_modifier(Modifier.THERE)
		print("THERE selected")
	elif event.is_action_pressed(("cast")):
		cast_selected_spell()

func clear_if_active() -> void:
	if spellActive:
		# temp disabled due to misbehavior
		#currentElement = Element.NONE
		#currentModifier = Modifier.NONE
		spellActive = false

func select_element(element: Element) -> void:
	clear_if_active()

	currentElement = element

	selection_changed.emit(
		currentElement,
		currentModifier
	)


func select_modifier(modifier: Modifier) -> void:
	clear_if_active()

	currentModifier = modifier

	selection_changed.emit(
		currentElement,
		currentModifier
	)

func _on_element_selected(element : Element):
	select_element(element)

func _on_modifier_selected(modifier : Modifier):
	select_modifier(modifier)

func _on_casted():
	cast_selected_spell()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
