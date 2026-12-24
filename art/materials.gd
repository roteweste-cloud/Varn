class_name Materials
## Ordnet jedem Materialnamen aus den Modellen den gemeinsamen Hauptshader zu.
const TEX := "res://art/textures/"
const ALIAS := {"Banner": "Trim_Cloth", "MetalOrnaments": "Trim_Metal", "Page_Empty": "Plaster", "WindowGlass": "Trim_Metal"}
static var _cache := {}
## Figuren vor gemalter Kulisse bekommen weicheres, gemaltes Licht
static var kulisse := false
static var _noise: NoiseTexture2D

static func noise() -> NoiseTexture2D:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.012
		f.fractal_octaves = 4
		_noise = NoiseTexture2D.new()
		_noise.width = 256; _noise.height = 256
		_noise.seamless = true; _noise.generate_mipmaps = true; _noise.noise = f
	return _noise

static func _tex(name: String) -> Texture2D:
	for ext: String in [".png", ".jpg"]:
		if ResourceLoader.exists(TEX + name + ext): return load(TEX + name + ext)
	return null

## opts: skin (Texturvariante), tint, wetness, salt, rim, glow, character
static func make(mat_name: String, opts := {}) -> ShaderMaterial:
	var figur: bool = kulisse and opts.get("character", false); var key := mat_name + str(opts) + ("K" if figur else "")
	if _cache.has(key): return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/shaders/figur.gdshader") if figur else preload("res://art/shaders/varn_master.gdshader")
	var base := mat_name.trim_prefix("MI_").trim_suffix("_Vertex").trim_suffix("_Wear")
	base = ALIAS.get(base, base)
	var albedo: Texture2D = _tex(opts.get("skin", "T_%s_BaseColor" % base))
	if albedo == null: albedo = _tex("T_%s_BaseColor_1" % base)
	if albedo == null and base == "Eyes": albedo = _tex("T_Eye_Brown")
	if albedo == null and base.begins_with("Superhero"): albedo = _tex("T_%s_Dark" % base) if base.ends_with("_Male") else _tex("T_%s_Dark_BaseColor" % base)
	if base == "Vine": albedo = _tex("T_VineLeaf"); m.set_shader_parameter("cutout", 0.4)
	if albedo: m.set_shader_parameter("albedo_tex", albedo)
	var nrm := _tex("T_%s_Normal" % ("Eye" if base == "Eyes" else base))
	if nrm: m.set_shader_parameter("normal_tex", nrm)
	var orm := _tex("T_%s_ORM" % base)
	if orm:
		m.set_shader_parameter("ao_strength", 1.0); m.set_shader_parameter("metal_strength", 1.0)
	else: orm = _tex("T_%s_Roughness" % base)
	if orm: m.set_shader_parameter("orm_tex", orm)
	var em := _tex("T_%s_Emissive" % base)
	if em: m.set_shader_parameter("emissive_tex", em)
	m.set_shader_parameter("noise_tex", noise())
	m.set_shader_parameter("vertex_tint", 1.0 if mat_name.ends_with("_Vertex") else 0.0)
	m.set_shader_parameter("tint", opts.get("tint", Color.WHITE))
	m.set_shader_parameter("wetness", opts.get("wetness", 0.35))
	m.set_shader_parameter("salt", opts.get("salt", 0.0))
	m.set_shader_parameter("rim_strength", opts.get("rim", 0.0))
	m.set_shader_parameter("glow_strength", opts.get("glow", 0.0))
	m.set_shader_parameter("saturation", opts.get("saturation", 0.82))
	m.set_shader_parameter("local_noise", 1.0 if opts.get("character", false) else 0.0)
	if not opts.get("character", false):
		var d := "ph_wood_planks_grey_diffuse" if "Wood" in base or "Furniture" in base else "ph_castle_wall_slates_diffuse"
		m.set_shader_parameter("detail_tex", _tex(d)); m.set_shader_parameter("detail_strength", 0.45)
	_cache[key] = m
	return m

static func apply(root: Node, opts := {}) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			mi.set_surface_override_material(s, make(src.resource_name if src else "MI_Trim_Props", opts))
