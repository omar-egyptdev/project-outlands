extends Reference

## Faceted, vertex-coloured models built in code.
const TEXTURES = preload("res://scripts/textures.gd")

static func begin():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func commit(st, detail = "stone_detail", scale = 1.5):
	var mesh = st.commit()
	var material = TEXTURES.material(detail, Color(1, 1, 1), scale)
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.8
	mesh.surface_set_material(0, material)
	return mesh

static func part(parent, mesh, position = Vector3.ZERO):
	var node = MeshInstance.new()
	node.mesh = mesh
	node.translation = position
	node.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# Godot's front faces wind clockwise; orient each face away from the shape centre.
static func tri(st, a, b, c, inside, color):
	var cross = (b - a).cross(c - a)
	if cross.length_squared() < 0.0000001:
		return
	if cross.dot((a + b + c) / 3.0 - inside) > 0:
		var keep = b
		b = c
		c = keep
		cross = -cross
	for v in [a, b, c]:
		st.add_color(color)
		st.add_normal(-cross.normalized())
		st.add_vertex(v)

static func blob(st, center, radii, color, segments = 9, rings = 5):
	for r in range(rings):
		for s in range(segments):
			var p = []
			for corner in [[r, s], [r + 1, s], [r + 1, s + 1], [r, s + 1]]:
				var lat = PI * corner[0] / rings - PI / 2.0
				var lon = TAU * (corner[1] % segments) / segments
				p.append(center + Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon)) * radii)
			var shade = color * (0.9 + 0.2 * abs(sin(r * 3.1 + s * 5.7)))
			shade.a = 1.0
			tri(st, p[0], p[1], p[2], center, shade)
			tri(st, p[0], p[2], p[3], center, shade)

static func limb(st, from, to, r1, r2, color, segments = 6):
	var axis = (to - from).normalized()
	var side = axis.cross(Vector3.UP if abs(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var other = axis.cross(side)
	var middle = (from + to) * 0.5
	for i in range(segments):
		var d0 = side * cos(TAU * i / segments) + other * sin(TAU * i / segments)
		var d1 = side * cos(TAU * (i + 1) / segments) + other * sin(TAU * (i + 1) / segments)
		tri(st, from + d0 * r1, to + d0 * r2, to + d1 * r2, middle, color)
		tri(st, from + d0 * r1, to + d1 * r2, from + d1 * r1, middle, color)
		tri(st, from, from + d0 * r1, from + d1 * r1, middle, color)
		tri(st, to, to + d0 * r2, to + d1 * r2, middle, color)

# A Shore Stalker facing -Z, with separate legs and claws so it can animate.
static func stalker(parent, boss):
	var shell = Color(0.55, 0.16, 0.12) if boss else Color(0.24, 0.36, 0.38)
	var ridge = Color(0.95, 0.66, 0.25) if boss else Color(0.82, 0.72, 0.55)
	var belly = Color(0.66, 0.5, 0.4)
	var body = Spatial.new()
	parent.add_child(body)
	var st = begin()
	blob(st, Vector3(0, 0.66, 0.08), Vector3(0.62, 0.36, 0.72), shell, 11, 6)
	blob(st, Vector3(0, 0.5, 0.05), Vector3(0.48, 0.22, 0.6), belly)
	blob(st, Vector3(0, 0.62, -0.68), Vector3(0.3, 0.22, 0.26), shell)
	for i in range(5):
		var z = -0.38 + i * 0.25
		var top = 0.66 + 0.36 * sqrt(max(0.0, 1.0 - pow((z - 0.08) / 0.72, 2)))
		limb(st, Vector3(0, top - 0.08, z), Vector3(0, top + (0.3 if boss else 0.18), z + 0.14), 0.09, 0.0, ridge)
	for x in [-0.13, 0.13]:
		limb(st, Vector3(x, 0.55, -0.85), Vector3(x * 0.3, 0.44, -1.08), 0.06, 0.005, ridge)
		limb(st, Vector3(x, 0.72, -0.82), Vector3(x * 1.3, 0.92, -0.9), 0.035, 0.025, shell)
	part(body, commit(st))
	var eye = SphereMesh.new()
	eye.radius = 0.065
	eye.height = 0.13
	var glow = SpatialMaterial.new()
	glow.flags_unshaded = true
	glow.albedo_color = Color(1.0, 0.25, 0.1) if boss else Color(1.0, 0.82, 0.2)
	eye.material = glow
	for x in [-0.17, 0.17]:
		part(body, eye, Vector3(x, 0.93, -0.9))
	var legs = []
	var claws = []
	for x in [-1, 1]:
		for i in range(3):
			st = begin()
			var knee = Vector3(x * 0.42, 0.14, (i - 1) * 0.16)
			limb(st, Vector3.ZERO, knee, 0.085, 0.065, shell)
			limb(st, knee, knee + Vector3(x * 0.16, -0.66, 0.04), 0.065, 0.015, belly)
			legs.append(part(body, commit(st), Vector3(x * 0.46, 0.58, -0.2 + i * 0.34)))
		st = begin()
		var hand = Vector3(x * 0.2, 0.02, -0.4)
		limb(st, Vector3.ZERO, hand, 0.09, 0.11, shell)
		blob(st, hand + Vector3(0, 0, -0.1), Vector3(0.17, 0.12, 0.2), shell)
		limb(st, hand + Vector3(0.07, 0, -0.2), hand + Vector3(0, 0, -0.5), 0.07, 0.005, ridge)
		limb(st, hand + Vector3(-0.09, 0, -0.2), hand + Vector3(-0.03, 0, -0.44), 0.055, 0.005, ridge)
		claws.append(part(body, commit(st), Vector3(x * 0.36, 0.58, -0.55)))
	return {"body": body, "legs": legs, "claws": claws}

# First-person tool with the hand holding it; the grip is at the origin.
static func tool_mesh(kind):
	var wood = Color(0.48, 0.3, 0.16)
	var stone = Color(0.62, 0.64, 0.66)
	var rope = Color(0.82, 0.72, 0.46)
	var skin = Color(0.78, 0.55, 0.4)
	var st = begin()
	var top = 0.82 if kind == "spear" else 0.48
	limb(st, Vector3(0, -0.28, 0), Vector3(0, top, 0), 0.03, 0.026, wood, 8)
	if kind == "axe":
		limb(st, Vector3(0.05, 0.4, 0), Vector3(-0.19, 0.4, 0), 0.055, 0.13, stone, 4)
		limb(st, Vector3(0.04, 0.4, 0), Vector3(0.1, 0.4, 0), 0.055, 0.04, stone, 5)
	elif kind == "pickaxe":
		for x in [-1, 1]:
			limb(st, Vector3(0, 0.45, 0), Vector3(x * 0.17, 0.44, 0), 0.055, 0.04, stone, 5)
			limb(st, Vector3(x * 0.17, 0.44, 0), Vector3(x * 0.3, 0.36, 0), 0.04, 0.004, stone, 5)
	else:
		limb(st, Vector3(0, top, 0), Vector3(0, top + 0.09, 0), 0.02, 0.065, stone, 4)
		limb(st, Vector3(0, top + 0.09, 0), Vector3(0, top + 0.3, 0), 0.065, 0.0, stone, 4)
	for i in range(4):
		var y = top - 0.14 + i * 0.035
		limb(st, Vector3(0, y, 0), Vector3(0, y + 0.022, 0), 0.042, 0.042, rope, 8)
	blob(st, Vector3(0.012, -0.08, 0.01), Vector3(0.062, 0.082, 0.062), skin, 8, 5)
	for i in range(4):
		var y = -0.13 + i * 0.033
		limb(st, Vector3(0.055, y, 0), Vector3(-0.038, y, -0.052), 0.018, 0.015, skin)
	limb(st, Vector3(0.02, -0.13, 0.04), Vector3(0.2, -0.42, 0.28), 0.052, 0.085, skin, 8)
	return commit(st, "planks", 2.5)

static func bush(berries, rng):
	var st = begin()
	var leaf = Color(0.24, 0.5, 0.2) if berries else Color(0.55, 0.64, 0.24)
	if berries:
		for i in range(7):
			var a = TAU * i / 7.0
			var spot = Vector3(cos(a) * 0.34, rng.randf_range(0.28, 0.5), sin(a) * 0.34)
			blob(st, spot, Vector3(0.3, 0.25, 0.3), leaf, 7, 4)
		blob(st, Vector3(0, 0.62, 0), Vector3(0.36, 0.28, 0.36), leaf, 7, 4)
		for i in range(22):
			var a = rng.randf_range(0.0, TAU)
			var h = rng.randf_range(0.3, 0.82)
			var r = 0.64 - abs(h - 0.45) * 0.6
			blob(st, Vector3(cos(a) * r, h, sin(a) * r), Vector3.ONE * 0.055, Color(0.85, 0.08, 0.2), 6, 3)
	else:
		for i in range(26):
			var a = rng.randf_range(0.0, TAU)
			var out = Vector3(cos(a), 0, sin(a))
			var bend = out * rng.randf_range(0.15, 0.3) + Vector3.UP * rng.randf_range(0.4, 0.8)
			limb(st, out * 0.1, bend, 0.035, 0.022, leaf * 0.85, 4)
			limb(st, bend, bend + out * 0.25 + Vector3.UP * 0.08, 0.022, 0.0, leaf, 4)
	return commit(st, "foliage_detail", 2.0)
