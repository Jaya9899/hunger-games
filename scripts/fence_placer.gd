@tool
extends Node3D

@export var fence_scene: PackedScene = preload("res://assets/barbed_wire_fence.glb")
@export var spacing: float = 2.0
@export var boundary_margin: float = 50.0
@export var ray_height: float = 2000.0
@export var ray_length: float = 4000.0

@export var place_fences_button: bool = false : set = set_place_fences

func set_place_fences(val: bool):
	if val:
		place_fences()
	place_fences_button = false

func place_fences():
	# Find or create MultiMeshInstance3D
	var mm_instance = get_node_or_null("FenceMultiMesh")
	if mm_instance:
		mm_instance.free()
	
	mm_instance = MultiMeshInstance3D.new()
	mm_instance.name = "FenceMultiMesh"
	add_child(mm_instance)
	mm_instance.owner = get_tree().edited_scene_root if Engine.is_editor_hint() else owner

	# Extract mesh from fence_scene
	var temp_fence = fence_scene.instantiate()
	var mesh = find_first_mesh(temp_fence)
	if not mesh:
		push_error("Could not find a mesh in the fence_scene!")
		temp_fence.free()
		return
	
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	
	temp_fence.free()

	var aabb = calculate_scene_aabb()
	if aabb.size == Vector3.ZERO:
		# Fallback default if no objects found
		aabb = AABB(Vector3(-1000, -100, -1000), Vector3(2000, 200, 2000))
		print("No objects found to surround, using default AABB.")

	# Expand AABB by margin
	aabb = aabb.grow(boundary_margin)
	
	var min_x = aabb.position.x
	var max_x = aabb.position.x + aabb.size.x
	var min_z = aabb.position.z
	var max_z = aabb.position.z + aabb.size.z

	var points = []
	# Top edge
	points.append_array(generate_line_points(Vector3(min_x, 0, min_z), Vector3(max_x, 0, min_z)))
	# Right edge
	points.append_array(generate_line_points(Vector3(max_x, 0, min_z), Vector3(max_x, 0, max_z)))
	# Bottom edge
	points.append_array(generate_line_points(Vector3(max_x, 0, max_z), Vector3(min_x, 0, max_z)))
	# Left edge
	points.append_array(generate_line_points(Vector3(min_x, 0, max_z), Vector3(min_x, 0, min_z)))

	mm.instance_count = points.size()
	for i in range(points.size()):
		var p_data = points[i]
		var pos = p_data.pos
		var forward = p_data.dir
		
		# Raycast for height and normal
		var ray_result = get_terrain_data(pos)
		pos.y = ray_result.pos.y
		
		# Align to normal and face direction
		var basis = Basis()
		var up = ray_result.normal
		var right = forward.cross(up).normalized()
		var real_forward = up.cross(right).normalized()
		basis = Basis(right, up, real_forward)
		
		var xform = Transform3D(basis, pos)
		mm.set_instance_transform(i, xform)
	
	mm_instance.multimesh = mm

func generate_line_points(start: Vector3, end: Vector3) -> Array:
	var results = []
	var direction = (end - start).normalized()
	var distance = start.distance_to(end)
	var steps = int(distance / spacing)
	
	for i in range(steps):
		var pos = start + direction * (i * spacing)
		results.append({"pos": pos, "dir": direction})
	return results

func get_terrain_data(pos: Vector3) -> Dictionary:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		pos + Vector3.UP * ray_height,
		pos + Vector3.DOWN * ray_length
	)
	var result = space_state.intersect_ray(query)
	if result:
		return {"pos": result.position, "normal": result.normal}
	return {"pos": pos, "normal": Vector3.UP}

func find_first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D:
		return node.mesh
	for child in node.get_children():
		var m = find_first_mesh(child)
		if m: return m
	return null

func calculate_scene_aabb() -> AABB:
	var total_aabb = AABB()
	var first = true
	
	var root = get_tree().edited_scene_root if Engine.is_editor_hint() else get_parent()
	if not root:
		return total_aabb

	for child in root.get_children():
		if child == self or child.name == "FenceMultiMesh": continue
		if child is Node3D:
			var child_aabb = get_visual_aabb(child)
			if child_aabb.size != Vector3.ZERO:
				if first:
					total_aabb = child_aabb
					first = false
				else:
					total_aabb = total_aabb.merge(child_aabb)
	return total_aabb

func get_visual_aabb(node: Node) -> AABB:
	var total_aabb = AABB()
	var first = true
	
	if node is VisualInstance3D:
		total_aabb = node.global_transform * node.get_aabb()
		first = false
		
	for child in node.get_children():
		var child_aabb = get_visual_aabb(child)
		if child_aabb.size != Vector3.ZERO:
			if first:
				total_aabb = child_aabb
				first = false
			else:
				total_aabb = total_aabb.merge(child_aabb)
				
	return total_aabb
