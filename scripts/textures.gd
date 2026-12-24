extends Reference

## Loads a tileable texture and builds materials that project it without UVs.
static func tiling(path):
	var texture = load(path)
	texture.flags = Texture.FLAGS_DEFAULT
	return texture

static func material(name, tint = Color(1, 1, 1), scale = 0.6):
	var result = SpatialMaterial.new()
	result.albedo_texture = tiling("res://assets/textures/%s.png" % name)
	result.albedo_color = tint
	result.uv1_triplanar = true
	result.uv1_scale = Vector3(scale, scale, scale)
	result.roughness = 0.95
	return result
