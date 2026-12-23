
extends CharacterBody3D

var SPEED: float = 5.5
const MAX_SPEED: float = 9.0
const SPEED_INCREASE: float = 0.5
const SPEED_DISTANCE_INTERVAL: float = 400.0

const SIDE_SPEED = 3.0
const JUMP_VELOCITY = 5.0
const GRAVITY = 16.0

# TURN SETTINGS
const TURN_DELAY = 0.2
const CORNER_DETECTION_DISTANCE = 3.0
const CORNER_SIDE_TOLERANCE = 7.0
const CORNER_BEHIND_TOLERANCE = 2.0

# CROUCH SETTINGS
const CAMERA_RETURN_DELAY = 0.1
const CAMERA_MOVE_SPEED = 8.0
const CAMERA_DOWN_DISTANCE = 0.8
const CROUCH_HEIGHT_RATIO = 0.5
const CROUCH_DURATION = 0.8

@export var player_camera: Camera3D
@export var player_collision: CollisionShape3D
@export var platform_spawner: Node3D

var distance_travelled: float = 0.0

var move_direction = Vector3(-1, 0, 0)

var is_turning = false
var turn_cooldown = false

var is_crouching = false
var camera_return_timer = 0.0
var crouch_timer = 0.0

var original_camera_position := Vector3.ZERO
var target_camera_position := Vector3.ZERO

var original_collision_position := Vector3.ZERO
var original_capsule_height = 0.0
var original_box_height = 0.0
var collision_shape_type = ""


func _ready() -> void:
	if is_instance_valid(player_camera):
		original_camera_position = player_camera.position
		target_camera_position = original_camera_position
	else:
		push_warning("Assign Player Camera in the Player Inspector.")

	if is_instance_valid(player_collision):
		original_collision_position = player_collision.position

		if player_collision.shape != null:
			player_collision.shape = player_collision.shape.duplicate()

		if player_collision.shape is CapsuleShape3D:
			collision_shape_type = "capsule"
			original_capsule_height = (
				(player_collision.shape as CapsuleShape3D).height
			)

		elif player_collision.shape is BoxShape3D:
			collision_shape_type = "box"
			original_box_height = (
				(player_collision.shape as BoxShape3D).size.y
			)
		else:
			push_warning(
				"Crouching supports CapsuleShape3D or BoxShape3D."
			)
	else:
		push_warning("Assign Player Collision in the Player Inspector.")

	if not is_instance_valid(platform_spawner):
		push_warning("Assign PlatformSpawner in the Player Inspector.")


func _process(delta: float) -> void:
	if not is_crouching and camera_return_timer > 0.0:
		camera_return_timer -= delta

		if camera_return_timer <= 0.0:
			target_camera_position = original_camera_position

	if is_instance_valid(player_camera):
		player_camera.position = player_camera.position.lerp(
			target_camera_position,
			clampf(CAMERA_MOVE_SPEED * delta, 0.0, 1.0)
		)


func _physics_process(delta: float) -> void:
	# CROUCH INPUT
	if Input.is_action_just_pressed("crouch") and not is_crouching:
		start_crouching()
		crouch_timer = CROUCH_DURATION

	# CROUCH TIMER
	if is_crouching:
		crouch_timer -= delta

		if crouch_timer <= 0.0:
			stop_crouching()

	# GRAVITY
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	# JUMP
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		if is_crouching:
			stop_crouching()

		velocity.y = JUMP_VELOCITY

	# TURN ONLY NEAR CORNERS
	if not is_turning:
		if Input.is_action_just_pressed("ui_right"):
			if is_near_corner():
				request_turn(true)

		elif Input.is_action_just_pressed("ui_left"):
			if is_near_corner():
				request_turn(false)

	# UPDATE PLAYER SPEED
	update_player_speed()

	# AUTOMATIC FORWARD MOVEMENT
	velocity.x = move_direction.x * SPEED
	velocity.z = move_direction.z * SPEED

	# SIDEWAYS MOVEMENT
	var right_direction = move_direction.cross(Vector3.UP).normalized()

	if Input.is_action_pressed("ui_up"):
		velocity.x += right_direction.x * SIDE_SPEED
		velocity.z += right_direction.z * SIDE_SPEED
	elif Input.is_action_pressed("ui_down"):
		velocity.x -= right_direction.x * SIDE_SPEED
		velocity.z -= right_direction.z * SIDE_SPEED

	move_and_slide()

	# COUNT ACTUAL HORIZONTAL DISTANCE
	distance_travelled += Vector2(
		velocity.x,
		velocity.z
	).length() * delta


func update_player_speed() -> void:
	var speed_increases: int = int(
		distance_travelled / SPEED_DISTANCE_INTERVAL
	)

	SPEED = minf(
		5.5 + speed_increases * SPEED_INCREASE,
		MAX_SPEED
	)


func is_near_corner() -> bool:
	var corners = get_tree().get_nodes_in_group("corner_platform")

	var forward = Vector3(
		move_direction.x,
		0.0,
		move_direction.z
	).normalized()

	for corner in corners:
		if not is_instance_valid(corner):
			continue

		if not corner is Node3D:
			continue

		var offset = corner.global_position - global_position
		offset.y = 0.0

		var ahead_distance = offset.dot(forward)
		var sideways_offset = offset - forward * ahead_distance
		sideways_offset.y = 0.0

		if (
			ahead_distance >= -CORNER_BEHIND_TOLERANCE
			and ahead_distance <= CORNER_DETECTION_DISTANCE
			and sideways_offset.length() <= CORNER_SIDE_TOLERANCE
		):
			return true

	return false


func request_turn(turn_right: bool) -> void:
	if is_turning or turn_cooldown:
		return

	is_turning = true
	turn_cooldown = true

	await get_tree().create_timer(TURN_DELAY).timeout

	if not is_inside_tree():
		return

	var turn_angle = deg_to_rad(-90.0 if turn_right else 90.0)

	move_direction = move_direction.rotated(
		Vector3.UP,
		turn_angle
	).normalized()

	rotation.y += turn_angle

	is_turning = false

	while (
		Input.is_action_pressed("ui_right")
		or Input.is_action_pressed("ui_left")
	):
		await get_tree().process_frame

	turn_cooldown = false


func start_crouching() -> void:
	is_crouching = true
	camera_return_timer = 0.0

	target_camera_position = (
		original_camera_position
		+ Vector3(0.0, -CAMERA_DOWN_DISTANCE, 0.0)
	)

	if not is_instance_valid(player_collision):
		return

	if collision_shape_type == "capsule":
		var capsule := player_collision.shape as CapsuleShape3D

		var new_height = maxf(
			capsule.radius * 2.0,
			original_capsule_height * CROUCH_HEIGHT_RATIO
		)

		player_collision.position.y = (
			original_collision_position.y
			- (original_capsule_height - new_height) / 2.0
		)

		capsule.height = new_height

	elif collision_shape_type == "box":
		var box := player_collision.shape as BoxShape3D
		var new_height = original_box_height * CROUCH_HEIGHT_RATIO

		player_collision.position.y = (
			original_collision_position.y
			- (original_box_height - new_height) / 2.0
		)

		var new_size = box.size
		new_size.y = new_height
		box.size = new_size


func stop_crouching() -> void:
	is_crouching = false
	crouch_timer = 0.0

	if is_instance_valid(player_collision):
		player_collision.position = original_collision_position

		if collision_shape_type == "capsule":
			var capsule := player_collision.shape as CapsuleShape3D
			capsule.height = original_capsule_height

		elif collision_shape_type == "box":
			var box := player_collision.shape as BoxShape3D
			var restored_size = box.size
			restored_size.y = original_box_height
			box.size = restored_size

	camera_return_timer = CAMERA_RETURN_DELAY
