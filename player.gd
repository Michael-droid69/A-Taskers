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
@export var GRAVITY_STRENGTH: float = 30.0
@export var PLANET_CENTER: Vector3 = Vector3(0, 0, 0)
@export var use_planet_gravity: bool = false

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var visual_mesh: Node3D = $Arthur
@onready var anim_player: AnimationPlayer = $Arthur/AnimationPlayer

const IDLE_ANIM = "idle/Idle"
const WALK_ANIM = "Walk"
const RUN_ANIM  = "run/Run Anime"

var current_anim: String = ""
var on_bike: bool = false
var current_bike: Node = null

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

	# Mount / dismount bike
	if event is InputEventKey and event.pressed and not event.echo:
		if Input.is_action_just_pressed("interact"):
			if on_bike:
				try_dismount_bike()
			elif has_meta("near_bike") and get_meta("near_bike"):
				try_mount_bike()

func _play_anim(anim_name: String) -> void:
	if current_anim == anim_name:
		return
	current_anim = anim_name
	anim_player.play(anim_name)
	var anim = anim_player.get_animation(anim_name)
	if anim:
		anim.loop_mode = Animation.LOOP_LINEAR

func _align_to_planet() -> void:
	var up_dir = (global_position - PLANET_CENTER).normalized()
	var current_up = global_transform.basis.y
	if current_up.dot(up_dir) < 0.9999:
		var rotation_axis = current_up.cross(up_dir)
		if rotation_axis.length() > 0.0001:
			var angle = current_up.angle_to(up_dir)
			rotate(rotation_axis.normalized(), angle * min(15.0 * get_physics_process_delta_time(), 1.0))

func return_basis_to_upright(delta: float) -> void:
	transform.basis = transform.basis.slerp(Basis.IDENTITY, delta * 15.0)

func _physics_process(delta: float) -> void:
	if not use_planet_gravity:
		# Snap Arthur upright every frame inside house
		return_basis_to_upright(delta)

	if use_planet_gravity:
		_align_to_planet()

	var up_dir = Vector3.UP
	if use_planet_gravity:
		up_dir = (global_position - PLANET_CENTER).normalized()

	# Gravity
	if not is_on_floor():
		if use_planet_gravity:
			velocity += -up_dir * GRAVITY_STRENGTH * delta
		else:
			velocity.y -= GRAVITY_STRENGTH * delta
	else:
		if use_planet_gravity:
			var gravity_component = velocity.dot(-up_dir)
			if gravity_component < 0:
				velocity -= gravity_component * -up_dir

	# Jump
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity += up_dir * JUMP_FORCE

	var is_running := Input.is_action_pressed("run")
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")

	if is_running and input_dir == Vector2.ZERO:
		input_dir = Vector2(0, -1)

	var move_speed := RUN_SPEED if is_running else SPEED

	var direction := Vector3(-input_dir.x, 0.0, input_dir.y).normalized()
	direction = direction.rotated(Vector3.UP, camera_pivot.rotation.y)
	direction = (direction - direction.dot(up_dir) * up_dir).normalized()

	if direction.length() > 0.1:
		var vertical_vel = velocity.dot(-up_dir)
		velocity = direction * move_speed + (-up_dir * vertical_vel)

		var target_angle := atan2(direction.x, direction.z)
		visual_mesh.rotation.y = lerp_angle(
			visual_mesh.rotation.y, target_angle, ROTATION_SPEED * delta)

		if is_running:
			_play_anim(RUN_ANIM)
		else:
			_play_anim(WALK_ANIM)
	else:
		var vertical_vel = velocity.dot(-up_dir)
		var surface_vel = velocity + (up_dir * vertical_vel)
		surface_vel = surface_vel.move_toward(Vector3.ZERO, SPEED)
		velocity = surface_vel + (-up_dir * vertical_vel)
		_play_anim(IDLE_ANIM)

	move_and_slide()

func try_mount_bike() -> void:
	if not has_meta("near_bike"):
		return
	if not get_meta("near_bike"):
		return
	var bike = get_meta("bike_ref")
	if bike and not bike.is_occupied:
		on_bike = true
		current_bike = bike
		bike.mount(self)

func try_dismount_bike() -> void:
	if current_bike:
		current_bike.dismount()
		on_bike = false
		current_bike = null
	
	
