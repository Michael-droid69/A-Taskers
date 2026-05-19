extends Node3D

const SPACE_SCENE = "res://space.tscn"

var near_exit: bool = false
var fade: ColorRect
var exit_prompt: Label

@onready var spawn_point: Marker3D = $SpawnPoint

func _ready() -> void:
	_setup_ui()
	await get_tree().process_frame
	await get_tree().process_frame

	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.rotation = Vector3.ZERO
		player.transform.basis = Basis.IDENTITY
		player.use_planet_gravity = false
		player.global_position = spawn_point.global_position
		print("Player found: ", player.name)
	else:
		print("Player NOT found")

	await _fade_in()

	var exit = get_node_or_null("ExitZone")
	if exit:
		exit.body_entered.connect(_on_body_entered_exit)
		exit.body_exited.connect(_on_body_exited_exit)
		print("ExitZone connected")
	else:
		print("ExitZone NOT found — check the node name")

func _setup_ui() -> void:
	var canvas = CanvasLayer.new()
	add_child(canvas)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(fade)

	exit_prompt = Label.new()
	exit_prompt.name = "ExitPrompt"
	exit_prompt.text = "Press E to Exit"
	exit_prompt.visible = false
	exit_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	exit_prompt.add_theme_font_size_override("font_size", 28)
	canvas.add_child(exit_prompt)

func _on_body_entered_exit(body: Node) -> void:
	if body.name == "Player2":
		near_exit = true
		exit_prompt.visible = true

func _on_body_exited_exit(body: Node) -> void:
	if body.name == "Player2":
		near_exit = false
		exit_prompt.visible = false

func _unhandled_input(_event: InputEvent) -> void:
	if _event.is_action_just_pressed("interact") and near_exit:
		await _fade_out()
		GameState.coming_from_interior = true
		get_tree().change_scene_to_file(SPACE_SCENE)	

func _fade_in() -> void:
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.8)
	await tween.finished

func _fade_out() -> void:
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.6)
	await tween.finished
