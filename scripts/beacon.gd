extends StaticBody

## The lighthouse: repaired in chapter 8, then summons the Broodmother.
const TEXTURES = preload("res://scripts/textures.gd")
const ENEMY = preload("res://scripts/enemy.gd")
var display_name = "Old beacon"
var _flame = null
var _boss = null

func _ready():
	add_to_group("beacon")
	var stone = TEXTURES.material("stone_detail", Color(0.72, 0.7, 0.64))
	var red = TEXTURES.material("stone_detail", Color(0.62, 0.22, 0.17))
	var wood = TEXTURES.material("planks", Color(0.6, 0.42, 0.26))
	for level in range(4):
		_cylinder(1.6 - level * 0.2, 1.8 - level * 0.2, 1.5, 0.75 + level * 1.5, red if level % 2 else stone)
	_cylinder(1.5, 1.5, 0.25, 6.1, wood)
	for index in range(4):
		var angle = TAU * index / 4.0 + PI / 4.0
		var post = _cylinder(0.1, 0.1, 1.3, 6.85, wood)
		post.translation += Vector3(cos(angle), 0, sin(angle)) * 0.95
	_cylinder(0.05, 1.35, 0.9, 7.95, red)

	var collision = CollisionShape.new()
	var shape = CylinderShape.new()
	shape.radius = 1.75
	shape.height = 6.0
	collision.shape = shape
	collision.translation.y = 3.0
	add_child(collision)

	_flame = Spatial.new()
	add_child(_flame)
	var orb = MeshInstance.new()
	var mesh = SphereMesh.new()
	mesh.radius = 0.55
	mesh.height = 1.1
	orb.mesh = mesh
	var glow = SpatialMaterial.new()
	glow.flags_unshaded = true
	glow.albedo_color = Color(1.0, 0.82, 0.3)
	orb.material_override = glow
	orb.translation.y = 6.85
	_flame.add_child(orb)
	var light = OmniLight.new()
	light.light_color = Color(1.0, 0.7, 0.3)
	light.light_energy = 2.0
	light.omni_range = 22.0
	light.translation.y = 6.9
	_flame.add_child(light)
	_flame.visible = false

func _cylinder(top, bottom, height, y, material):
	var mesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10
	var instance = MeshInstance.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.translation.y = y
	add_child(instance)
	return instance

# Follows saved state, so loading a save restores the light and the fight.
func _process(_delta):
	_flame.visible = ProgressionManager.beacon_lit
	var needed = ProgressionManager.beacon_lit and not ProgressionManager.boss_defeated
	if needed and not is_instance_valid(_boss):
		_boss = ENEMY.new()
		_boss.is_boss = true
		_boss.display_name = "Broodmother"
		_boss.max_health = 320.0
		_boss.move_speed = 2.7
		_boss.attack_damage = 16.0
		_boss.attack_range = 2.4
		_boss.model_scale = 2.2
		_boss.translation = translation + Vector3(5.0, 1.0, 2.0)
		get_parent().add_child(_boss)
	elif not needed and is_instance_valid(_boss):
		_boss.queue_free()

func interact(actor):
	var message = "The lamp is cold. You do not yet know how to mend it."
	if ProgressionManager.beacon_lit:
		message = "The beacon burns."
	elif ProgressionManager.chapter == 7:
		if ProgressionManager.repair_beacon():
			AudioManager.play("fire_add", 0.0, 0.7)
			return true
		message = "Repair needs 20 Wood, 15 Stone and 4 Fiber Rope."
	actor.show_message(message)
	return false
