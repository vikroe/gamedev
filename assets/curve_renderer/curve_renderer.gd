class_name CurveRenderer extends MeshInstance3D

enum Type {
	PATH,
	CURVE,
}

var points: PackedVector3Array = []
var curve: Curve3D = null

@export var thickness := 0.1
@export var samples := 16
@export var corner_steps := 3
@export var type := Type.PATH
@export var material: Material

var camera: Camera3D


func _preprocess_points() -> PackedVector3Array:
	if type == Type.CURVE and curve:
		points = curve.get_baked_points()
	
	if len(points) < 2:
		return []
	var processed_points = [points[0]]
	for i in range(1, len(points)):
		if points[i] == processed_points[-1]:
			continue
		processed_points.push_back(points[i])
	return processed_points


func _sample_curve() -> PackedVector3Array:
	if not curve:
		return []
	
	var result = PackedVector3Array([])
	var length = curve.get_baked_length()
	for i in samples:
		var point = curve.sample_baked((float(i) / float(samples - 1)) * length)
		result.push_back(point)
	return result
	
func create_pseudo_ballistic(origin: Vector3, target: Vector3):
	if not curve:
		curve = Curve3D.new()
		curve.bake_interval = 0.05
	curve.clear_points()
	
	var mid := origin.lerp(target, 0.5) + Vector3.UP * 0.3
	var ab = (mid - origin)
	var bc = (target - mid)
	var dir := (target - origin).normalized()
	var distance := origin.distance_to(target)
	
	@warning_ignore("standalone_ternary")
	curve.add_point(origin)
	curve.set_point_out(0, ab * 0.5 )
	
	@warning_ignore("standalone_ternary")
	curve.add_point(mid)
	curve.set_point_in(1, -dir * (distance * 0.25))
	curve.set_point_out(1, dir * (distance * 0.25))
	
	@warning_ignore("standalone_ternary")
	curve.add_point(target)
	curve.set_point_in(2, -bc * 0.5)
	

func _calc_ortho(camera_origin: Vector3, A: Vector3, B: Vector3):
	var AB = B-A
	return (camera_origin - (A + B) / 2).cross(AB).normalized() * thickness


func _process(_delta: float):
	mesh.clear_surfaces()
	var used_points = _preprocess_points()
	if len(used_points) < 2:
		return
	
	camera = get_viewport().get_camera_3d()
	if camera == null:
		return
	var camera_origin = to_local(camera.global_position)
	
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	
	var UV_remainder = 0
	for i in range(len(used_points) - 1):
		var A = to_local(used_points[i])
		var B = to_local(used_points[i+1])
		
		var AB = B - A
		
		var ortho_AB = _calc_ortho(camera_origin, A, B)
		
		var A1 = A + ortho_AB
		var A2 = A - ortho_AB
		var B1 = B + ortho_AB
		var B2 = B - ortho_AB
		
		var AB_length = AB.length() 
		var UV_start = UV_remainder
		var UV_end = UV_start + AB_length
		UV_remainder = UV_end
		
		mesh.surface_set_uv(Vector2(UV_start, 0))
		mesh.surface_add_vertex(A1)
		mesh.surface_set_uv(Vector2(UV_end, 0))
		mesh.surface_add_vertex(B1)
		mesh.surface_set_uv(Vector2(UV_start, 1))
		mesh.surface_add_vertex(A2)
		mesh.surface_set_uv(Vector2(UV_end, 0))
		mesh.surface_add_vertex(B1)
		mesh.surface_set_uv(Vector2(UV_end, 1))
		mesh.surface_add_vertex(B2)
		mesh.surface_set_uv(Vector2(UV_start, 1))
		mesh.surface_add_vertex(A2)
		
		if i >= len(used_points) - 2 or corner_steps == 0:
			continue
		else:
			var C = to_local(used_points[i+2])
			var BC_ortho = _calc_ortho(camera_origin, B, C)
			
			var angle_dot = AB.dot(BC_ortho)
			if angle_dot > 0:
				UV_remainder += corner(B, B1, B + BC_ortho, corner_steps, UV_remainder, true)
			else:
				UV_remainder += corner(B, B - BC_ortho, B2, corner_steps, UV_remainder, false)
	
	mesh.surface_end()
	mesh.surface_set_material(0, material)


func corner(center: Vector3, start: Vector3, end: Vector3, num_steps: int, UV_offset: float, cw: bool):
	var point_array: Array[Vector3] = []
	var uv_array: Array[float] = []
	for i in range(num_steps + 1):
		point_array.push_back(Vector3(0,0,0))
		uv_array.push_back(UV_offset)
	point_array[0] = start
	point_array[-1] = end
	
	var axis = start.cross(end).normalized()
	if axis == Vector3.ZERO:
		return 0
	var offset = start - center
	var angle = offset.angle_to(end - center)
	var distance := 0.0
	
	for i in range(1, num_steps):
		point_array[i] = center + offset.rotated(axis, lerp(0.0, angle, float(i)/num_steps))
		distance += point_array[i].distance_to(point_array[i-1])
	distance += point_array[-1].distance_to(point_array[-2])
	distance = distance / 20
	if not cw:
		uv_array[0] = UV_offset + distance
		
	for i in range(1, num_steps + 1):
		if cw:
			uv_array[i] = UV_offset + lerpf(0, distance, float(i)/num_steps)
		else:
			uv_array[i] = UV_offset + lerpf(distance, 0, float(i)/num_steps)
		
		mesh.surface_set_uv(Vector2(uv_array[i-1], 0))
		mesh.surface_add_vertex(point_array[i-1])
		mesh.surface_set_uv(Vector2(uv_array[i], 0))
		mesh.surface_add_vertex(point_array[i])
		mesh.surface_set_uv(Vector2(uv_array[i], 0.5))
		mesh.surface_add_vertex(center)
	
	return distance
