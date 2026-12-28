extends Node3D

@export var platform_scene: PackedScene
@export var corner_platform_left: PackedScene
@export var corner_platform_right: PackedScene
@export var player: CharacterBody3D

# PLATFORM DIMENSIONS
@export var platform_length: float = 5.704
@export var spawned_platform_scale: Vector3 = Vector3(1.0, 1.0, 1.0)
@export var corner_scale: Vector3 = Vector3(0.5, 0.5, 0.5)

# CORNER ADJUSTMENTS
@export var left_corner_rotation_adjustment: float = 90.0
@export var right_corner_rotation_adjustment: float = 0.0
@export var left_corner_height: float = 1.87
@export var right_corner_height: float = 1.62

# Pulls pieces together to hide small gaps.
@export var corner_overlap: float = 0.05

# ENDLESS SPAWNING
@export var initial_platform_count: int = 6
@export var platforms_ahead: int = 6
@export var platforms_behind: int = 3

const CORNER_GROUP: String = "corner_platform"

var platforms: Array[Node3D] = []
var current_direction := Vector3(-1, 0, 0)
var straight_platform_count: int = 0
var platforms_until_turn: int = 50


func _ready() -> void:
 randomize()

 if platform_scene == null or corner_platform_left == null or corner_platform_right == null:
  push_error("Assign all three platform scenes!")
  return
 if not is_instance_valid(player):
  push_error("Assign Player in PlatformSpawner!")
  return

 for i in range(initial_platform_count):
  spawn_platform()


func _process(_delta: float) -> void:
 if not is_instance_valid(player) or platforms.is_empty():
  return

 # Find the tile closest to the player.
 var current := 0
 var best := INF
 for i in platforms.size():
  var d := player.global_position.distance_squared_to(platforms[i].global_position)
  if d < best:
   best = d
   current = i

 if platforms.size() - 1 - current < platforms_ahead:
  spawn_platform()

 if current > platforms_behind:
  platforms.pop_front().queue_free()


func spawn_platform() -> void:
 # FIRST PLATFORM
 if platforms.is_empty():
  var first := platform_scene.instantiate() as Node3D
  first.scale = spawned_platform_scale
  add_child(first)
  first.global_position = Vector3.ZERO
  first.global_rotation = Vector3.ZERO
  platforms.append(first)
  straight_platform_count = 1
  return

 var previous: Node3D = platforms[-1]
 var incoming: Vector3 = current_direction
 var turning := straight_platform_count >= platforms_until_turn
 var turn_left := turning and randi_range(0, 1) == 0

 var scene_to_spawn: PackedScene = platform_scene
 if turning:
  scene_to_spawn = corner_platform_left if turn_left else corner_platform_right

 var new_platform := scene_to_spawn.instantiate() as Node3D
 new_platform.scale = corner_scale if turning else spawned_platform_scale
 add_child(new_platform)

 if turning:
  # CORNER PLATFORM
  var incoming_point := new_platform.get_node_or_null("IncomingPoint") as Marker3D
  var outgoing_point := new_platform.get_node_or_null("OutgoingPoint") as Marker3D

  if incoming_point == null or outgoing_point == null:
   push_error("Corner scene needs IncomingPoint and OutgoingPoint markers!")
   new_platform.queue_free()
   return

  new_platform.add_to_group(CORNER_GROUP)

  var rotation_angle := atan2(incoming.z, -incoming.x)
  if turn_left:
   rotation_angle += deg_to_rad(left_corner_rotation_adjustment)
  else:
   rotation_angle += deg_to_rad(right_corner_rotation_adjustment)
  new_platform.global_rotation.y = rotation_angle

  var previous_end := previous.global_position + incoming * (platform_length / 2.0 - corner_overlap)
  new_platform.global_position += previous_end - incoming_point.global_position
  new_platform.global_position.y += left_corner_height if turn_left else right_corner_height

  var turn_degrees := 90.0 if turn_left else -90.0
  current_direction = incoming.rotated(Vector3.UP, deg_to_rad(turn_degrees))
  current_direction = current_direction.round().normalized()
  straight_platform_count = 0
 else:
  # STRAIGHT PLATFORM
  if previous.is_in_group(CORNER_GROUP):
   var outgoing_point := previous.get_node("OutgoingPoint") as Marker3D
   new_platform.global_position = (
	outgoing_point.global_position
	+ current_direction * (platform_length / 2.0 - corner_overlap)
   )
   # Same height as the straight tile before the corner.
   new_platform.global_position.y = platforms[-2].global_position.y
  else:
   new_platform.global_position = (
	previous.global_position
	+ current_direction * platform_length
   )

  new_platform.global_rotation = Vector3(
   0, atan2(current_direction.z, -current_direction.x), 0
  )
  straight_platform_count += 1

 platforms.append(new_platform)


func get_platforms() -> Array:
 return platforms
