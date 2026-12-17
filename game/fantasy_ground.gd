# Purpose: the ground material of the fantasy world. With textures on, each piece of land blends four surfaces of
# data/surfaces.json per pixel: the ground of its two nearest regions, rock on steep slopes and the trodden ground of
# places and paths; the land's own colour (per corner) tints all of it, so regions keep their colours and distant flat
# land matches. Without textures it is the plain coloured land. One shader source with #defines, valid in
# Compatibility and Forward+.
# Dependencies: game/surface_library.gd (texture sets, gains, current quality). Configured by game/render_style.gd.
# The mix weights come per corner from game/fantasy_land.gd (CUSTOM0: second region, rock, trodden, snow).
# (polish1 F1a) Rock is read from three sides (triplanar, so steep faces facing any way are not streaked) and snow
# settles on the level parts of snowy ground (ledges and tops), leaving the steep faces rock. (polish1 looks) Steep rock
# also mixes in one large read of the photo, so its rock layers do not line up into stripes across mountainsides.
# (geometry pass) Trodden ground with a height map (cobbles) gets real relief: parallax along the eye's ray, dark joints.
extends RefCounted

const SurfaceLibrary = preload("res://game/surface_library.gd")

const CODE := """
shader_type spatial;
#ifdef TOON
render_mode cull_back, diffuse_toon, specular_toon;
#else
render_mode cull_back;
#endif

#ifdef TEXTURED
uniform vec4 tiles = vec4(3.0);
uniform vec3 gain_a = vec3(1.0);
uniform vec3 gain_b = vec3(1.0);
uniform vec3 gain_rock = vec3(1.0);
uniform vec3 gain_yard = vec3(1.0);
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_yard : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
#ifdef NORMALS
uniform sampler2D nor_a : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor_b : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor_rock : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor_yard : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
#endif
#ifdef YARD_HEIGHT
uniform sampler2D disp_yard : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform float yard_depth = 0.04;
#endif
#endif

varying vec3 world_pos;
varying vec3 world_up;
varying vec4 mix_w;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	mix_w = CUSTOM0;
#ifdef NORMALS
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, -1.0);
#endif
}

// A land colour chosen by eye turned into what the ground really reflects (the models are baked with the same sum:
// tools/blender/fantasy_kit.py real).
vec3 toned(vec3 c) {
	vec3 lin = pow(max(c, vec3(0.0)), vec3(2.2));
	float lum = dot(lin, vec3(0.2126, 0.7152, 0.0722));
	return mix(vec3(lum), lin, 0.7) * 0.62;
}

const vec3 SNOW = vec3(0.92, 0.94, 0.97);

void fragment() {
	vec3 wn = normalize(world_up);
	float snowy = mix_w.a * smoothstep(0.55, 0.82, wn.y);
#ifdef TEXTURED
	vec2 p = world_pos.xz;
	vec3 side = pow(abs(wn), vec3(4.0));
	side /= (side.x + side.y + side.z);
	vec2 steep = side.x > side.z ? world_pos.zy : world_pos.xy;  // the face's own side, for the rock's normals
	// each ground is read twice, once large: the large copy hides the repeat in the distance
	vec3 a = mix(texture(tex_a, p / tiles.x).rgb, texture(tex_a, p / (tiles.x * 5.3)).rgb, 0.45) * gain_a;
	vec3 b = mix(texture(tex_b, p / tiles.y).rgb, texture(tex_b, p / (tiles.y * 5.3)).rgb, 0.45) * gain_b;
	vec3 grain = mix(a, b, mix_w.r);
	if (mix_w.g > 0.01) {
		vec3 rock = texture(tex_rock, world_pos.zy / tiles.z).rgb * side.x + texture(tex_rock, p / tiles.z).rgb * side.y + texture(tex_rock, world_pos.xy / tiles.z).rgb * side.z;
		// (polish1 looks) one large read on the face's own side: the photo's rock layers repeated every few metres lined up
		// into fine stripes across whole mountainsides
		rock = mix(rock, texture(tex_rock, steep / (tiles.z * 4.7) + vec2(0.37, 0.61)).rgb, 0.5 * (1.0 - side.y));
		// (polish1 F3) the rock adds only its light and dark: its own gains reach 30 on blue, and on white snow ground the
		// blue grain clipped into blue stripes down every slope. Its brightness, brought to an average of one.
		float rock_l = dot(rock, vec3(0.2126, 0.7152, 0.0722)) / max(dot(1.0 / gain_rock, vec3(0.2126, 0.7152, 0.0722)), 0.001);
		grain = mix(grain, vec3(rock_l), mix_w.g);
	}
	vec2 py = p / tiles.w;
	float crevice = 1.0;
#ifdef YARD_HEIGHT
	// (geometry pass) the trodden ground's relief: the cobbles stand up out of the ground and their joints sink, the
	// picture read along the eye's ray through the height map (twelve steps, then the last two blended), and the
	// joints darkened. Only where there is trodden ground.
	vec2 gx = dFdx(py);
	vec2 gy = dFdy(py);
	if (mix_w.b > 0.01) {
		vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec2 shift = -to_eye.xz / max(to_eye.y, 0.3) * (yard_depth / tiles.w) / 12.0;
		vec2 uv = py;
		float layer = 0.0;
		float h = textureGrad(disp_yard, uv, gx, gy).r;
		vec2 prev_uv = uv;
		float prev_layer = 0.0;
		float prev_h = h;
		for (int i = 0; i < 12; i++) {
			if (layer >= 1.0 - h) {
				break;
			}
			prev_uv = uv;
			prev_layer = layer;
			prev_h = h;
			uv += shift;
			layer += 1.0 / 12.0;
			h = textureGrad(disp_yard, uv, gx, gy).r;
		}
		float after = (1.0 - h) - layer;
		float before = (1.0 - prev_h) - prev_layer;
		uv = mix(uv, prev_uv, clamp(after / (after - before - 0.0001), 0.0, 1.0));
		py = mix(py, uv, smoothstep(0.0, 0.25, mix_w.b));
		crevice = mix(0.55, 1.0, textureGrad(disp_yard, py, gx, gy).r);
	}
#endif
	grain = mix(grain, texture(tex_yard, py).rgb * gain_yard * crevice, mix_w.b);
	ALBEDO = grain * toned(COLOR.rgb);
	ALBEDO = mix(ALBEDO, toned(SNOW) * (0.9 + 0.2 * dot(grain, vec3(0.33))), snowy);
#ifdef NORMALS
	vec3 n = mix(texture(nor_a, p / tiles.x).rgb, texture(nor_b, p / tiles.y).rgb, mix_w.r);
	n = mix(n, texture(nor_rock, steep / tiles.z).rgb, mix_w.g);
	NORMAL_MAP = mix(n, texture(nor_yard, py).rgb, mix_w.b);
#endif
	ROUGHNESS = 0.94;
	SPECULAR = 0.3;
#else
	ALBEDO = mix(toned(COLOR.rgb), toned(SNOW), snowy);
	ROUGHNESS = 1.0;
#endif
}
"""

# The whole land seen from afar (the far mesh of game/fantasy_land.gd): the land's own colour through the same toned()
# sum and under the same light as the near ground, times what the near ground's photos do to that colour on average
# (TINTED, per corner in CUSTOM0: see far_tint), so the ground under the player and the land beyond are one colour.
# (Before: raw colour, no tint: far sand was orange round a patch of pale sand that moved with the player.)
# `hole` = the square where the near ground is shown instead.
const FAR_CODE := """
shader_type spatial;
#ifdef TOON
render_mode cull_back, diffuse_toon, specular_toon;
#else
render_mode cull_back;
#endif
uniform vec4 hole = vec4(0.0, 0.0, -1.0, 0.0);
varying vec3 spot;
#ifdef TINTED
varying vec3 tint;
#endif
void vertex() {
	spot = VERTEX;
#ifdef TINTED
	tint = CUSTOM0.rgb;
#endif
}
void fragment() {
	if (abs(spot.x - hole.x) < hole.z && abs(spot.z - hole.y) < hole.z) {
		discard;
	}
	vec3 lin = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = mix(vec3(dot(lin, vec3(0.2126, 0.7152, 0.0722))), lin, 0.7) * 0.62;
#ifdef TINTED
	ALBEDO *= tint;
#endif
	ROUGHNESS = 0.94;  // the near ground's own two numbers
	SPECULAR = 0.3;
}
"""

const ROCK := "g_rock"

static var _materials := {}  # "a|b|yard" -> ShaderMaterial
static var _shaders := {}  # "#define ..." prefix -> Shader
static var _toon := false
static var _far: ShaderMaterial


# The material for land whose two regions use surfaces `a` and `b` and whose trodden ground is `yard`.
static func material(a: String, b: String, yard: String) -> ShaderMaterial:
	var key := "%s|%s|%s" % [a, b, yard]
	if not _materials.has(key):
		_materials[key] = ShaderMaterial.new()
		_fill(key)
	return _materials[key]


# The same sum as the shader's toned(): for things coloured from the land's palette outside this shader (grass tufts).
static func toned(c: Color) -> Color:
	var lin := Color(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2))
	var lum := 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b
	return Color(lerpf(lum, lin.r, 0.7) * 0.62, lerpf(lum, lin.g, 0.7) * 0.62, lerpf(lum, lin.b, 0.7) * 0.62)


static func configure(toon: bool) -> void:
	_toon = toon
	for key: String in _materials:
		_fill(key)
	if _far != null:
		_fill_far()


static func far_material() -> ShaderMaterial:
	if _far == null:
		_far = ShaderMaterial.new()
		_fill_far()
	return _far


static func _fill_far() -> void:
	var prefix := "#define TOON\n" if _toon else ""
	if SurfaceLibrary.is_textured() and RenderingServer.get_rendering_device() == null:
		prefix += "#define TINTED\n"
	var shader := Shader.new()
	shader.code = FAR_CODE.replace("shader_type spatial;", "shader_type spatial;\n" + prefix)
	_far.shader = shader


# What surface `id`'s photo does to the land's colour on average, for land drawn without the photo (the far land).
# On the OpenGL renderer a shader's ALBEDO is sRGB and the engine turns it linear afterwards, so the photo multiplies
# the colour in sRGB and the ground comes out paler than the land's own colour: by gain ^ (1 - 1 / 2.2), because the
# gains of data/surfaces.json are one over the photo's linear average. (On Forward+ the photo averages white: no tint.)
static func far_tint(id: String) -> Color:
	var g: Array = SurfaceLibrary.definition(id).get("gain", [1.0, 1.0, 1.0])
	return Color(pow(float(g[0]), 0.545), pow(float(g[1]), 0.545), pow(float(g[2]), 0.545))


static func _fill(key: String) -> void:
	var m: ShaderMaterial = _materials[key]
	var names := key.split("|")
	var ids := [names[0], names[1], ROCK, names[2]]
	var slots := ["a", "b", "rock", "yard"]
	var textured := SurfaceLibrary.is_textured()
	var normals := textured and SurfaceLibrary.map_count() >= 2
	var tiles := Vector4(3, 3, 3, 3)
	if textured:
		for i in 4:
			var def := SurfaceLibrary.definition(String(ids[i]))
			var set_id := String(def.get("set", ""))
			var diff := SurfaceLibrary.texture(set_id, "diff")
			if diff == null:
				textured = false  # a set is missing on this machine: plain coloured land
				break
			tiles[i] = float(def.get("tile", 3.0))
			m.set_shader_parameter("tex_" + String(slots[i]), diff)
			var gain := SurfaceLibrary.gain(String(ids[i]))
			m.set_shader_parameter("gain_" + String(slots[i]), Vector3(gain.r, gain.g, gain.b))
			var nor := SurfaceLibrary.texture(set_id, "nor") if normals else null
			if nor == null:
				normals = false
			else:
				m.set_shader_parameter("nor_" + String(slots[i]), nor)
	m.set_shader_parameter("tiles", tiles)
	var prefix := ""
	if _toon:
		prefix += "#define TOON\n"
	if textured:
		prefix += "#define TEXTURED\n"
		if normals:
			prefix += "#define NORMALS\n"
			# (geometry pass) relief for trodden ground whose set has a height map ("height" metres in data/surfaces.json)
			var yard_def := SurfaceLibrary.definition(String(ids[3]))
			var disp := SurfaceLibrary.texture(String(yard_def.get("set", "")), "disp") if yard_def.has("height") and SurfaceLibrary.map_count() >= 3 else null
			if disp != null:
				prefix += "#define YARD_HEIGHT\n"
				m.set_shader_parameter("disp_yard", disp)
				m.set_shader_parameter("yard_depth", float(yard_def["height"]))
	if not _shaders.has(prefix):
		var shader := Shader.new()
		shader.code = CODE.replace("shader_type spatial;", "shader_type spatial;\n" + prefix)
		_shaders[prefix] = shader
	m.shader = _shaders[prefix]
