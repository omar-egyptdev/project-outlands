extends StaticBody

var page_id = ""
var display_name = "Journal page"
var _shape = null
var _paper = null

func _ready():
	add_to_group("journal_pages")
	_shape = CollisionShape.new()
	var box = BoxShape.new()
	box.extents = Vector3(0.55, 0.6, 0.55)
	_shape.shape = box
	_shape.translation.y = 0.6
	add_child(_shape)
	_paper = MeshInstance.new()
	var mesh = CubeMesh.new()
	mesh.size = Vector3(0.45, 0.6, 0.03)
	_paper.mesh = mesh
	var material = SpatialMaterial.new()
	material.albedo_color = Color(0.95, 0.88, 0.65)
	material.emission_enabled = true
	material.emission = Color(0.55, 0.42, 0.15)
	_paper.material_override = material
	add_child(_paper)

func _process(delta):
	var found = ProgressionManager.pages.has(page_id)
	visible = not found
	_shape.disabled = found
	_paper.rotation.y += delta
	_paper.translation.y = 0.8 + sin(OS.get_ticks_msec() * 0.003) * 0.1

func interact(_actor):
	AudioManager.play("pickup", -6.0, 0.8)
	return ProgressionManager.collect_page(page_id)
