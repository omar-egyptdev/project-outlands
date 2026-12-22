extends Spatial
const AXE_ID = "stone_axe"
const PICKAXE_ID = "stone_pickaxe"
var _pivot = null
var _axe = null
var _pickaxe = null
var _rest_position = Vector3.ZERO
var _rest_rotation = Vector3.ZERO
var _swing_time = -1.0
func _ready():
 _pivot = Spatial.new()
 _pivot.translation = Vector3(0.39,-0.38,-0.72)
 _pivot.rotation_degrees = Vector3(-9,-18,12)
 add_child(_pivot)
 _rest_position = _pivot.translation
 _rest_rotation = _pivot.rotation
 _axe = Spatial.new()
 _pivot.add_child(_axe)
 _build_axe(_axe)
 _pickaxe = Spatial.new()
 _pivot.add_child(_pickaxe)
 _build_pickaxe(_pickaxe)
 InventoryManager.connect("inventory_changed",self,"_refresh")
 InventoryManager.connect("selected_slot_changed",self,"_refresh")
 _refresh()
func _material(color):
 var m = SpatialMaterial.new()
 m.albedo_color = color
 m.roughness = 0.86
 return m
func _mesh(parent, mesh, color, pos, rot = Vector3.ZERO, scale = Vector3.ONE):
 var instance = MeshInstance.new()
 instance.mesh = mesh
 instance.translation = pos
 instance.rotation_degrees = rot
 instance.scale = scale
 instance.material_override = _material(color)
 parent.add_child(instance)
func _handle(parent):
 var handle = CylinderMesh.new()
 handle.top_radius = 0.035
 handle.bottom_radius = 0.048
 handle.height = 0.62
 handle.radial_segments = 7
 _mesh(parent,handle,Color(0.39,0.25,0.13),Vector3(0,-0.005,0))
 var hand = SphereMesh.new()
 hand.radius = 0.105
 hand.height = 0.15
 hand.radial_segments = 7
 _mesh(parent,hand,Color(0.66,0.47,0.33),Vector3(-0.005,-0.07,0.11),Vector3.ZERO,Vector3(0.95,0.78,0.9))
func _build_axe(parent):
 _handle(parent)
 var head = CubeMesh.new()
 head.size = Vector3(0.18,0.17,0.15)
 _mesh(parent,head,Color(0.31,0.35,0.34),Vector3(-0.035,0.285,0))
 var blade = SphereMesh.new()
 blade.radius = 0.15
 blade.height = 0.17
 blade.radial_segments = 6
 blade.rings = 3
 _mesh(parent,blade,Color(0.48,0.53,0.50),Vector3(0.105,0.29,0),Vector3.ZERO,Vector3(1.45,0.82,0.66))
func _build_pickaxe(parent):
 _handle(parent)
 var head = CubeMesh.new()
 head.size = Vector3(0.42,0.105,0.13)
 _mesh(parent,head,Color(0.42,0.47,0.46),Vector3(0,0.29,0))
 for side in [-1,1]:
  var tip = CylinderMesh.new()
  tip.top_radius = 0
  tip.bottom_radius = 0.068
  tip.height = 0.20
  tip.radial_segments = 5
  _mesh(parent,tip,Color(0.57,0.60,0.56),Vector3(0.275*side,0.29,0),Vector3(0,0,90*side))
func _refresh():
 if _axe == null:
  return
 var id = InventoryManager.get_selected_item_id()
 _axe.visible = id == AXE_ID
 _pickaxe.visible = id == PICKAXE_ID
 _pivot.visible = _axe.visible or _pickaxe.visible
func play_swing():
 if _pivot.visible:
  _swing_time = 0
func _process(delta):
 if _swing_time < 0:
  return
 _swing_time += delta
 var p = clamp(_swing_time/0.30,0,1)
 var amount = p/0.34 if p < 0.34 else 1.0-(p-0.34)/0.66
 _pivot.rotation = _rest_rotation + Vector3(-0.92,-0.08,0.20)*amount
 _pivot.translation = _rest_position + Vector3(-0.035,0.045,0.07)*amount
 if p >= 1:
  _swing_time = -1
  _pivot.rotation = _rest_rotation
  _pivot.translation = _rest_position
