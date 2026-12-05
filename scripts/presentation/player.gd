extends CharacterBody3D

@export var move_speed := 5.5
@export var sprint_speed := 8.0
@export var acceleration := 18.0
@export var rotation_speed := 12.0
@export var mouse_sensitivity := 0.003
@export var tilt_limit := 1.1

var _cam_yaw := 0.0
var _cam_pitch := -0.25
var _ui_blocking := false

@onready var cam_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var interact_ray: RayCast3D = $CameraPivot/Camera3D/InteractRay
@onready var mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("player")


func set_ui_blocking(v: bool) -> void:
	_ui_blocking = v
	if v:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		velocity = Vector3.ZERO
	else:
		if not Game.ended:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if _ui_blocking or Game.ended:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_cam_yaw -= event.relative.x * mouse_sensitivity
		_cam_pitch -= event.relative.y * mouse_sensitivity
		_cam_pitch = clampf(_cam_pitch, -tilt_limit, tilt_limit)
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not _ui_blocking:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	cam_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)

	if _ui_blocking or Game.ended or Game.time_paused:
		velocity = velocity.move_toward(Vector3.ZERO, acceleration * delta)
		velocity.y = 0.0
		move_and_slide()
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis := cam_pivot.global_transform.basis
	var forward := -basis.z
	var right := basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var wish := (forward * -input_dir.y + right * input_dir.x)
	if wish.length() > 1.0:
		wish = wish.normalized()

	var speed := sprint_speed if Input.is_action_pressed("sprint") else move_speed
	# Fatigue slows you
	speed *= lerpf(1.0, 0.7, Game.sleep_debt)
	speed *= lerpf(1.0, 0.75, Game.infection)

	var target_vel := wish * speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(target_vel, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	if wish.length() > 0.05:
		var look := atan2(wish.x, wish.z)
		mesh.rotation.y = lerp_angle(mesh.rotation.y, look, rotation_speed * delta)

	if Input.is_action_just_pressed("interact"):
		_try_interact()
	if Input.is_action_just_pressed("eat"):
		Game.eat_ration()
	if Input.is_action_just_pressed("sleep"):
		Game.sleep_now()


func _try_interact() -> void:
	interact_ray.force_raycast_update()
	if not interact_ray.is_colliding():
		# Fallback: nearest interactable in radius
		var nearest: Node3D = null
		var best := 2.8
		for node in get_tree().get_nodes_in_group("interactable"):
			if node is Node3D:
				var d: float = global_position.distance_to(node.global_position)
				if d < best:
					best = d
					nearest = node
		if nearest and nearest.has_method("interact"):
			nearest.interact(self)
		return
	var collider := interact_ray.get_collider()
	if collider and collider.has_method("interact"):
		collider.interact(self)
	elif collider and collider.get_parent() and collider.get_parent().has_method("interact"):
		collider.get_parent().interact(self)
