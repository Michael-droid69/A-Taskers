extends Node

const INTERIOR_SCENE = "res://interior.tscn"
const PLANET_SCENE = "res://space.tscn"

var near_house: bool = false
var near_bike: bool = false
var is_inside: bool = false
var near_exit: bool = false

@onready var fade: ColorRect = $"../UI/FadeOverlay"
@onready var prompt: Label = $"../UI/InteractPrompt"
@onready var player: CharacterBody3D = $"../Player2"

func _ready() -> void:
	# Returning from interior
	if GameState.coming_from_interior:
		player.global_position = GameState.planet_return_pos
		player.use_planet_gravity = true
		GameState.coming_from_interior = false
		await _fade_in()

	await get_tree().process_frame

	# Connect house zone
	var interact_zone = get_tree().get_first_node_in_group("interact_zone")
	if interact_zone:
		interact_zone.player_entered_range.connect(_on_near_house)
		interact_zone.player_exited_range.connect(_on_left_house)
		print("House zone connected")
	else:
		print("House zone NOT found")

	# Connect bike zone — bike_zone IS the Area3D directly
	var bike_zone = get_tree().get_first_node_in_group("bike_zone")
	if bike_zone:
		bike_zone.body_entered.connect(_on_near_bike)
		bike_zone.body_exited.connect(_on_left_bike)
		print("Bike zone connected")
	else:
		print("Bike zone NOT found")

func _on_near_house() -> void:
	near_house = true
	prompt.text = "Press E to Enter"
	prompt.visible = true

func _on_left_house() -> void:
	near_house = false
	if not near_bike:
		prompt.visible = false

func _on_near_bike(body: Node) -> void:
	if body.name == "Player2":
		near_bike = true
		prompt.text = "Press E to Ride"
		prompt.visible = true

func _on_left_bike(body: Node) -> void:
	if body.name == "Player2":
		near_bike = false
		if not near_house:
			prompt.visible = false

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("interact"):
		if near_house and not is_inside:
			_enter_house()

func _enter_house() -> void:
	await _fade_out()
	GameState.planet_return_pos = player.global_position
	GameState.coming_from_interior = false
	get_tree().change_scene_to_file(INTERIOR_SCENE)

func _fade_out() -> void:
	fade.color.a = 0.0
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.6)
	await tween.finished

func _fade_in() -> void:
	fade.color.a = 1.0
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.8)
	await tween.finished
