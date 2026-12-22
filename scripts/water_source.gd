extends Area

var display_name = "Freshwater spring"
export(int, 1, 100) var thirst_restore = 38

func _ready():
    add_to_group("interactable")
    add_to_group("water_sources")
    collision_layer = 1
    collision_mask = 0
    monitoring = false
    var pool_mesh = PlaneMesh.new()
    pool_mesh.size = Vector2(4.5, 3.4)
    var pool_material = SpatialMaterial.new()
    pool_material.albedo_color = Color(0.12, 0.48, 0.58, 0.88)
    pool_material.roughness = 0.22
    pool_material.flags_transparent = true
    pool_material.flags_unshaded = true
    pool_mesh.material = pool_material
    var pool = MeshInstance.new()
    pool.name = "FreshwaterSurface"
    pool.mesh = pool_mesh
    pool.translation.y = 0.08
    add_child(pool)
    var rng = RandomNumberGenerator.new()
    rng.seed = 42931
    var stone_material = SpatialMaterial.new()
    stone_material.albedo_color = Color(0.39, 0.43, 0.40)
    stone_material.roughness = 0.92
    for index in range(10):
        var angle = TAU * float(index) / 10.0
        var stone_mesh = SphereMesh.new()
        stone_mesh.radius = 0.22
        stone_mesh.height = 0.32
        stone_mesh.radial_segments = 6
        stone_mesh.rings = 3
        var stone = MeshInstance.new()
        stone.mesh = stone_mesh
        stone.translation = Vector3(cos(angle) * 2.35, 0.04, sin(angle) * 1.85)
        stone.scale = Vector3(rng.randf_range(0.8, 1.25), 0.8, rng.randf_range(0.8, 1.2))
        stone.material_override = stone_material
        add_child(stone)
    var collision = CollisionShape.new()
    var shape = BoxShape.new()
    shape.extents = Vector3(2.2, 0.35, 1.65)
    collision.shape = shape
    collision.translation.y = 0.08
    add_child(collision)

func interact(actor):
    if not actor.has_method("restore_thirst"):
        return false
    var restored = float(actor.call("restore_thirst", thirst_restore))
    if restored <= 0.0:
        if actor.has_method("show_message"):
            actor.call("show_message", "You are not thirsty right now.")
        return false
    if actor.has_method("show_message"):
        actor.call("show_message", "Drank from the freshwater spring. Thirst +%d." % int(round(restored)))
    return true
