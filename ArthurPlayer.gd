extends CharacterBody3D

@export var speed := 5.0
@export var jump_velocity := 4.5

# This creates a clickable slot in your Inspector panel on the right!
@export var anim_tree: AnimationTree

var anim_state

func _ready():
	if anim_tree:
		anim_tree.active = true
		anim_state = anim_tree["parameters/playback"]
	else:
		print("Hey bro! You forgot to assign the AnimationTree node in the Inspector panel on the right!")

func _physics_process(delta):
	var input_dir = Vector3.ZERO

	# WASD inputs
	if Input.is_action_pressed("move_forward"):
		input_dir.z -= 1
	if Input.is_action_pressed("move_back"):
		input_dir.z += 1
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1

	var transform_basis = global_transform.basis
	var direction = (transform_basis.z * input_dir.z + transform_basis.x * input_dir.x).normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		
		var target_rotation = atan2(-direction.x, -direction.z)
		$Arthur.rotation.y = lerp_angle($Arthur.rotation.y, target_rotation, 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	# Gravity
	if not is_on_floor():
		velocity.y -= 9.8 * delta

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	move_and_slide()

	# --- ANIMATION DRIVER ---
	if anim_state:
		if velocity.length() > 0.1:
			anim_state.travel("walk")
		else:
			anim_state.travel("Start")

func _input(event):
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * 0.005)

		if has_node("SpringArm3D"):
			var new_x = clamp(
				$SpringArm3D.rotation.x - event.relative.y * 0.005,
				deg_to_rad(-45),
				deg_to_rad(45)
			)
			$SpringArm3D.rotation.x = new_x
