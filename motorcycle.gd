extends CharacterBody3D

@export var BIKE_SPEED: float = 15.0
@export var TURBO_SPEED: float = 35.0
@export var TURN_SPEED: float = 2.0
@export var GRAVITY_STRENGTH: float = 30.0
@export var PLANET_CENTER: Vector3 = Vector3(0, 0, 0)
@export var CAMERA_NORMAL_DISTANCE: float = 6.0
@export var CAMERA_TURBO_DISTANCE: float = 12.0

var is_occupied: bool = false
var player_node: Node3D = null
var rider_mesh: Node3D = null

@onready var mount_point: Marker3D = $MountPoint
@onready var dismount_point: Marker3D = $DismountPoint
@onready var interact_zone: Area3D = $InteractZone

func _ready() -> void:
	interact_zone.body_entered.connect(_on_body_entered)
	interact_zone.body_exited.connect(_on_body_exited)

	rider_mesh = get_node_or_null("MountPoint/RideMesh")
	if rider_mesh:
		rider_mesh.visible = false
		print("RiderMesh found")
	else:
		print("RiderMesh NOT found — check the node path")

func _on_body_entered(body: Node) -> void:
	if body.name == "Player2" and not is_occupied:
		body.set_meta("near_bike", true)
		body.set_meta("bike_ref", self)

func _on_body_exited(body: Node) -> void:
	if body.name == "Player2":
		body.set_meta("near_bike", false)

func mount(player: Node3D) -> void:
	is_occupied = true
	player_node = player
	player.visible = false
	player.set_physics_process(false)
	if rider_mesh:
		rider_mesh.visible = true

func dismount() -> void:
	is_occupied = false
	if rider_mesh:
		rider_mesh.visible = false
	if player_node:
		player_node.visible = true
		player_node.set_physics_process(true)
		player_node.global_position = dismount_point.global_position
		var anim = player_node.get_node_or_null("Arthur/AnimationPlayer")
		if anim:
			anim.play("idle/Idle")
		player_node = null

func _align_to_planet() -> void:
	var up_dir = (global_position - PLANET_CENTER).normalized()
	var current_up = global_transform.basis.y
	if current_up.dot(up_dir) < 0.9999:
		var rotation_axis = current_up.cross(up_dir)
		if rotation_axis.length() > 0.0001:
			var angle = current_up.angle_to(up_dir)
			rotate(rotation_axis.normalized(), angle * min(15.0 * get_physics_process_delta_time(), 1.0))

func _physics_process(delta: float) -> void:
	if not is_occupied:
		return

	_align_to_planet()

	var up_dir = (global_position - PLANET_CENTER).normalized()

	if not is_on_floor():
		velocity += -up_dir * GRAVITY_STRENGTH * delta
	else:
		var gravity_component = velocity.dot(-up_dir)
		if gravity_component < 0:
			velocity -= gravity_component * -up_dir

	var is_turbo = Input.is_action_pressed("bike_turbo")
	var current_speed = TURBO_SPEED if is_turbo else BIKE_SPEED

	if Input.is_action_pressed("bike_left"):
		rotate(up_dir, TURN_SPEED * delta)
	if Input.is_action_pressed("bike_right"):
		rotate(up_dir, -TURN_SPEED * delta)

	var forward = -global_transform.basis.z
	forward = (forward - forward.dot(up_dir) * up_dir).normalized()

	var move_dir = Vector3.ZERO
	if Input.is_action_pressed("bike_forward"):
		move_dir = forward
	elif Input.is_action_pressed("bike_backward"):
		move_dir = -forward * 0.5

	if move_dir.length() > 0.1:
		var vertical_vel = velocity.dot(-up_dir)
		velocity = move_dir * current_speed + (-up_dir * vertical_vel)
	else:
		var vertical_vel = velocity.dot(-up_dir)
		var surface_vel = velocity + (up_dir * vertical_vel)
		surface_vel = surface_vel.move_toward(Vector3.ZERO, 10.0)
		velocity = surface_vel + (-up_dir * vertical_vel)

	if player_node:
		player_node.global_position = mount_point.global_position
		player_node.global_transform.basis = global_transform.basis

	if player_node:
		var spring = player_node.get_node_or_null("CameraPivot/SpringArm3D")
		if spring:
			var target_dist = CAMERA_TURBO_DISTANCE if is_turbo else CAMERA_NORMAL_DISTANCE
			spring.spring_length = lerp(spring.spring_length, target_dist, delta * 3.0)

	move_and_slide()
