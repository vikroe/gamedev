class_name DebugPoint extends MeshInstance3D

enum DEBUG_POINT_SOURCE {
  PATH,
  CSR
}

@export var type := DEBUG_POINT_SOURCE.PATH
@export var color: Color = Color.GREEN
@export var material: ShaderMaterial

var path: PackedVector3Array = []
var csr: MeshSampler = null

func _ready():
  mesh = ImmediateMesh.new()

func _process(_delta: float) -> void:
  match type:
    DEBUG_POINT_SOURCE.PATH:
      mesh.clear_surfaces()
      draw()

func draw():
  if len(path) < 2:
    return
  mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
  for point in path:
    mesh.surface_add_vertex(to_local(point))
  mesh.surface_end()

func draw_csr():
  if csr == null or not len(csr.nodes):
    return
  mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
  for i in len(csr.nodes):
    var first_edge = csr.first_edge[i]
    if first_edge == -1: continue
    var degree = csr.degree[i]
    var node = to_local(csr.nodes[i])
    for e in degree:
      var j := csr.edges[first_edge + e]
      if j <= i:
        continue
      var target := csr.nodes[j]
      mesh.surface_add_vertex(node)
      mesh.surface_add_vertex(target)
  mesh.surface_end()
