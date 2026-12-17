# Purpose: the material of the island ground. Blends three surfaces of data/surfaces.json per pixel: beach sand, a grass
# patch with a ragged edge around each island's middle (up to four islands), and darker wet sand at the waterline. Flat look = one sand colour
# with each island's grass patch in one green over it, hills and all (polish pass: was a flat green disc the hills stood up through).
# One shader source compiled with #defines, valid in Compatibility and Forward+.
# Dependencies: game/surface_library.gd (texture sets and current quality). Configured by game/render_style.gd after it.
extends RefCounted

const SurfaceLibrary = preload("res://game/surface_library.gd")

const LAYERS := ["sand", "grass", "shore"]
const SURFACES := {"sand": "island_sand", "grass": "island_grass", "shore": "island_shore"}

const CODE := """
shader_type spatial;
#ifdef TOON
render_mode cull_back, diffuse_toon, specular_toon;
#else
render_mode cull_back;
#endif

uniform vec3 flat_color : source_color = vec3(0.9, 0.8, 0.55);
uniform vec3 flat_grass : source_color = vec3(0.35, 0.65, 0.3);
uniform vec3 patches[6];  // each island's grass patch: world x, world z, radius (0 = none)
#ifdef TEXTURED
uniform float water_level = -0.4;
uniform vec3 tiles = vec3(1.5, 2.0, 7.5);
uniform vec3 sand_tint : source_color = vec3(1.0);
uniform vec3 grass_tint : source_color = vec3(1.0);
uniform vec3 shore_tint : source_color = vec3(1.0);
uniform float normal_gain = 1.0;  // (depth pass) relief strength
uniform float ao_light = 0.0;     // (depth pass) occlusion in direct light too
uniform float macro = 0.0;        // (depth pass) broad light / dark / dry patches over the ground
uniform sampler2D sand_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shore_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
#ifdef NORMALS
uniform sampler2D sand_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shore_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
#endif
#ifdef ARM
uniform sampler2D sand_arm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_arm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shore_arm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
#endif
#endif

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef NORMALS
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
#endif
}

void fragment() {
#ifdef TEXTURED
	vec2 p = world_pos.xz;
	vec2 uv_sand = p / tiles.x;
	vec2 uv_grass = p / tiles.y;
	vec2 uv_shore = p / tiles.z;
	float ragged = texture(grass_diff, p / (tiles.y * 6.3)).g;
	float grass = 0.0;
	for (int i = 0; i < 6; i++) {
		float from_center = distance(p, patches[i].xy) + (ragged - 0.3) * 6.0;
		grass = max(grass, (1.0 - smoothstep(patches[i].z - 1.0, patches[i].z + 1.0, from_center)) * step(0.5, patches[i].z));
	}
	float above = world_pos.y - water_level;
	float shore = 1.0 - smoothstep(0.08, 0.5, above);
	float wet = 1.0 - smoothstep(-0.05, 0.2, above);
	// (depth pass) the grass and sand textures again at a second, turned scale, blended by a slow pattern, so the
	// repeats of one tile do not line up; then broad darker and drier patches over the whole ground.
	float swap = smoothstep(0.35, 0.65, texture(grass_diff, p / (tiles.y * 17.0) + vec2(0.31, 0.77)).g);
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec3 grass_col = mix(texture(grass_diff, uv_grass).rgb, texture(grass_diff, turn * uv_grass * 0.73).rgb, swap);
	vec3 sand_col = mix(texture(sand_diff, uv_sand).rgb, texture(sand_diff, turn * uv_sand * 0.71).rgb, swap);
	float broad = texture(grass_diff, p / (tiles.y * 41.0)).g;
	float patchy = smoothstep(0.25, 0.75, texture(sand_diff, p / (tiles.x * 53.0) + vec2(0.5)).r);
	grass_col *= grass_tint * mix(1.0, 0.72 + 0.5 * broad, macro * 2.5);
	grass_col = mix(grass_col, grass_col * vec3(1.18, 1.05, 0.62), patchy * macro * 2.2);  // dry, yellowed patches
	sand_col *= sand_tint * mix(1.0, 0.85 + 0.3 * broad, macro * 2.0);
	vec3 color = mix(sand_col, grass_col, grass);
	color = mix(color, texture(shore_diff, uv_shore).rgb * shore_tint, shore);
	ALBEDO = color * mix(1.0, 0.62, wet);
	float rough = 0.92;
#ifdef NORMALS
	vec3 n = mix(texture(sand_nor, uv_sand).rgb, texture(grass_nor, uv_grass).rgb, grass);
	NORMAL_MAP = mix(n, texture(shore_nor, uv_shore).rgb, shore);
	NORMAL_MAP_DEPTH = normal_gain;
#endif
#ifdef ARM
	vec3 arm = mix(texture(sand_arm, uv_sand).rgb, texture(grass_arm, uv_grass).rgb, grass);
	arm = mix(arm, texture(shore_arm, uv_shore).rgb, shore);
	AO = arm.r * arm.r;
	AO_LIGHT_AFFECT = ao_light;
	rough = arm.g;
#endif
	ROUGHNESS = mix(rough, 0.3, wet);
	SPECULAR = 0.4;
#else
	float grass = 0.0;
	for (int i = 0; i < 6; i++) {
		grass = max(grass, (1.0 - smoothstep(patches[i].z - 0.15, patches[i].z + 0.15, distance(world_pos.xz, patches[i].xy))) * step(0.5, patches[i].z));
	}
	ALBEDO = mix(flat_color, flat_grass, grass);
	ROUGHNESS = 1.0;
#endif
}
"""

static var _material: ShaderMaterial
static var _shaders := {}  # "#define ..." prefix -> Shader
static var _toon := false


# The one island ground material. patches = up to six grass patches (one per island), each (world x, world z, radius).
static func material(flat: Color, patches: PackedVector3Array, water_level: float) -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
	_material.set_shader_parameter("flat_color", flat)
	var six := patches.duplicate()
	six.resize(6)  # unused ones stay (0, 0, 0)
	_material.set_shader_parameter("patches", six)
	_material.set_shader_parameter("water_level", water_level)
	_refresh()
	return _material


static var _depth := {}


static func configure(toon: bool, depth := {}) -> void:
	_toon = toon
	_depth = depth
	if _material != null:
		_refresh()


static func _refresh() -> void:
	var maps := SurfaceLibrary.map_count()
	var textured := SurfaceLibrary.is_textured()
	var tiles := Vector3.ONE
	if textured:
		for i in LAYERS.size():
			var layer := String(LAYERS[i])
			var def := SurfaceLibrary.definition(String(SURFACES[layer]))
			var set_id := String(def.get("set", ""))
			var diff := SurfaceLibrary.texture(set_id, "diff")
			if diff == null:
				textured = false
				break
			tiles[i] = maxf(float(def.get("tile", 2.0)), 0.01)
			_material.set_shader_parameter(layer + "_tint", Color.html(String(def.get("tint", "#ffffff"))))
			_material.set_shader_parameter(layer + "_diff", diff)
			if maps >= 2:
				_material.set_shader_parameter(layer + "_nor", SurfaceLibrary.texture(set_id, "nor"))
			if maps >= 3:
				_material.set_shader_parameter(layer + "_arm", SurfaceLibrary.texture(set_id, "arm"))
	_material.set_shader_parameter("tiles", tiles)
	_material.set_shader_parameter("normal_gain", float(_depth.get("normal_gain", 1.0)))
	_material.set_shader_parameter("ao_light", float(_depth.get("ao_light", 0.0)))
	_material.set_shader_parameter("macro", float(_depth.get("macro", 0.0)))
	var defines := ""
	if textured:
		defines += "#define TEXTURED\n"
		if maps >= 2:
			defines += "#define NORMALS\n"
		if maps >= 3:
			defines += "#define ARM\n"
	if _toon:
		defines += "#define TOON\n"
	if not _shaders.has(defines):
		var shader := Shader.new()
		shader.code = defines + CODE
		_shaders[defines] = shader
	_material.shader = _shaders[defines]
