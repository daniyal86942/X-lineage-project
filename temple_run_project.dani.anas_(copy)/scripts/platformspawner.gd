extends Node3D

@export var platform_scene: PackedScene
@export var corner_platform_scene: PackedScene
@export var player: CharacterBody3D

# Platform dimensions
@export var platform_length: float = 4.2
@export var corner_size: float = 0.0

# Endless spawning
@export var initial_platform_count: int = 6
@export var max_platform_count: int = 12
@export var spawn_distance: float = 27.0

# Turn settings
@export var straight_platforms_before_turn: int = 5
@export var right_corner_rotation_offset_degrees: float = 0.0

# Existing corner adjustments
@export var left_turn_platform_offset: float = 3.0
@export var left_corner_forward_offset: float = 3.0

var platforms: Array[Node3D] = []

var current_direction := Vector3(-1, 0, 0)
var straight_platform_count: int = 0
var turn_number: int = 0
var last_was_corner: bool = false
var spawning: bool = false

const CORNER_GROUP: String = "corner_platform"


func _ready() -> void:
	print("PLATFORM SPAWNER STARTED")
	randomize()

	if platform_scene == null:
		push_error("Assign your normal platform scene.")
		return

	if corner_platform_scene == null:
		push_error("Assign your corner platform scene.")
		return

	if not is_instance_valid(player):
		push_error("Assign Player in PlatformSpawner.")
		return

	for i in range(initial_platform_count):
		spawn_platform()


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return

	# Spawn another platform when the player approaches
	# the end of the current path.
	if not spawning and not platforms.is_empty():
		var last_platform: Node3D = platforms[-1]

		if is_instance_valid(last_platform):
			var distance_to_end: float = (
				player.global_position.distance_to(
					last_platform.global_position
				)
			)

			if distance_to_end <= spawn_distance:
				spawn_platform()

	# Keep only a limited number of platforms loaded.
	while platforms.size() > max_platform_count:
		var old_platform: Node3D = platforms.pop_front()

		if is_instance_valid(old_platform):
			old_platform.queue_free()


func spawn_platform() -> void:
	if spawning:
		return

	if platform_scene == null or corner_platform_scene == null:
		return

	spawning = true

	# FIRST PLATFORM
	if platforms.is_empty():
		var first := platform_scene.instantiate() as Node3D

		if first == null:
			push_error("Normal platform root must be Node3D.")
			spawning = false
			return

		add_child(first)

		first.global_position = Vector3.ZERO
		first.global_rotation = Vector3.ZERO

		platforms.append(first)

		current_direction = Vector3(-1, 0, 0)
		straight_platform_count = 1
		last_was_corner = false

		spawning = false
		return

	var previous: Node3D = platforms[-1]
	var incoming: Vector3 = current_direction

	# Decide whether to spawn a corner.
	var turning: bool = (
		straight_platform_count >= straight_platforms_before_turn
		and not last_was_corner
	)

	var turn_left: bool = false
	var outgoing: Vector3 = incoming

	# Alternate right and left turns.
	if turning:
		turn_left = (turn_number % 2 == 1)

		if turn_left:
			outgoing = incoming.rotated(
				Vector3.UP,
				deg_to_rad(90.0)
			).normalized()
		else:
			outgoing = incoming.rotated(
				Vector3.UP,
				deg_to_rad(-90.0)
			).normalized()

	# Choose the normal platform or corner platform.
	var scene_to_spawn: PackedScene

	if turning:
		scene_to_spawn = corner_platform_scene
	else:
		scene_to_spawn = platform_scene

	var new_platform := scene_to_spawn.instantiate() as Node3D

	if new_platform == null:
		push_error("Platform scene root must be Node3D.")
		spawning = false
		return

	add_child(new_platform)

	# CORNER PLATFORM
	if turning:
		new_platform.add_to_group(CORNER_GROUP)

		var corner_position: Vector3 = (
			previous.global_position
			+ incoming * (
				platform_length / 2.0
				+ corner_size / 2.0
			)
		)

		# Preserve your existing left-corner adjustment.
		if turn_left:
			corner_position += (
				incoming * left_corner_forward_offset
			)

		new_platform.global_position = corner_position

		var angle: float = atan2(
			-incoming.z,
			-incoming.x
		)

		# Preserve your working left-turn correction.
		if turn_left:
			angle += deg_to_rad(90.0)

		angle += deg_to_rad(
			right_corner_rotation_offset_degrees
		)

		new_platform.global_rotation = Vector3(0, angle, 0)

		current_direction = outgoing
		straight_platform_count = 0
		last_was_corner = true

		print("TURN: ", "LEFT" if turn_left else "RIGHT")

		turn_number += 1

	# NORMAL STRAIGHT PLATFORM
	else:
		var spacing: float = platform_length

		if last_was_corner:
			spacing = (
				corner_size / 2.0
				+ platform_length / 2.0
			)

		var spawn_position: Vector3 = (
			previous.global_position
			+ current_direction * spacing
		)

		# Preserve your existing adjustment after left turns.
		if (
			last_was_corner
			and turn_number % 2 == 0
		):
			spawn_position.x -= left_turn_platform_offset

		new_platform.global_position = spawn_position

		new_platform.global_rotation.y = atan2(
			-current_direction.z,
			-current_direction.x
		)

		straight_platform_count += 1
		last_was_corner = false

	platforms.append(new_platform)
	spawning = false


func get_platforms() -> Array:
	return platforms
