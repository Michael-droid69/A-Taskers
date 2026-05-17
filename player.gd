extends CharacterBody3D

@export var SPEED: float = 3.0
@export var RUN_SPEED: float = 7.0
@export var ROTATION_SPEED: float = 12.0
@export var MOUSE_SENSITIVITY: float = 0.003
@export var CAMERA_DISTANCE: float = 5.0
@export var CAMERA_HEIGHT: float = 1.6
@export var PITCH_MIN: float = -40.0
@export var PITCH_MAX: float = 60.0
@export var JUMP_FORCE: float = 6.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var visual_mesh: Node3D = $Arthur
@onready var anim_player: AnimationPlayer = $Arthur/AnimationPlayer

const IDLE_ANIM = "idle/Idle"
const WALK_ANIM = "Walk"
const RUN_ANIM  = "run/Run Anime"

var current_anim: String = ""

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	spring_arm.spring_length = CAMERA_DISTANCE
	camera_pivot.position.y = CAMERA_HEIGHT
	_play_anim(IDLE_ANIM)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		spring_arm.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		spring_arm.rotation.x = clamp(
			spring_arm.rotation.x,
			deg_to_rad(PITCH_MIN),
			deg_to_rad(PITCH_MAX)
		)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _play_anim(anim_name: String) -> void:
	if current_anim == anim_name:
		return
	current_anim = anim_name
	anim_player.play(anim_name)
	# Force loop on the animation
	var anim = anim_player.get_animation(anim_name)
	if anim:
		anim.loop_mode = Animation.LOOP_LINEAR

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_FORCE

	var is_running := Input.is_action_pressed("run")

	# WASD input — if no WASD but R is held, auto-move forward
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	
	# R held with no WASD = auto forward
	if is_running and input_dir == Vector2.ZERO:
		input_dir = Vector2(0, -1)

	var move_speed := RUN_SPEED if is_running else SPEED
	var direction := Vector3(-input_dir.x, 0.0, input_dir.y).normalized()
	direction = direction.rotated(Vector3.UP, camera_pivot.rotation.y)

	if direction.length() > 0.1:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed

		var target_angle := atan2(direction.x, direction.z)
		visual_mesh.rotation.y = lerp_angle(
			visual_mesh.rotation.y, target_angle, ROTATION_SPEED * delta)

		if is_running:
			_play_anim(RUN_ANIM)
		else:
			_play_anim(WALK_ANIM)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)
		_play_anim(IDLE_ANIM)

	move_and_slide()
