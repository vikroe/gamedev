class_name DebugPoint extends MeshInstance3D

@export var color: Color = Color.GREEN

var path: PackedVector3Array = []
@export var material: ShaderMaterial

func _ready():
	mesh = ImmediateMesh.new()

func _process(delta: float) -> void:
	draw()

func draw():
	mesh.clear_surfaces()
	if len(path) == 0:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	for point in path:
		mesh.surface_add_vertex(to_local(point))
	mesh.surface_end()
