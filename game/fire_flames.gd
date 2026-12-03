# Purpose: the flames of an open fire (polish pass, director 2026-12-03 "fire pit flames"): each tongue of fire is
# three crossed upright sheets drawn by one shader (a flame shape torn by scrolling noise, white-yellow at its heart,
# orange, then red at its tips, added onto what is behind it), all of a fire's sheets in ONE mesh (one draw call),
# plus a few embers rising from it. Nothing casts shadows; no light (a light costs a redraw on Compatibility).
# `build(parent, spots, embers)`: spots = [[Vector3 foot, width, height], ...]; returns the embers so they can be switched
# (null with embers = false: torches in a row, game/club_beach.gd).
# Dependencies: none (used by game/traps.gd for the islands' FIRE PIT and game/club_beach.gd for the tiki torches).
extends RefCounted

const FLAME_CODE := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 1.0;
varying float seed;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	seed = COLOR.r;
}
void fragment() {
	float h = 1.0 - UV.y;
	float t = TIME * 1.7 + seed * 23.0;
	float n = noise(vec2(UV.x * 4.0 + seed * 7.0, h * 3.0 - t * 2.3)) * 0.65 + noise(vec2(UV.x * 9.0 + 3.0, h * 6.5 - t * 3.7)) * 0.35;
	float x = (UV.x - 0.5) * 2.0 + (n - 0.5) * 0.8 * h;
	float width = mix(0.9, 0.06, pow(h, 0.75));
	float body = 1.0 - smoothstep(width * 0.45, width, abs(x));
	float top = 1.0 - smoothstep(0.3, 1.0, h + (n - 0.5) * 0.5);
	float f = body * top * smoothstep(0.0, 0.1, h);
	vec3 col = mix(vec3(0.75, 0.1, 0.02), vec3(1.0, 0.42, 0.06), smoothstep(0.05, 0.45, f));
	col = mix(col, vec3(1.0, 0.78, 0.35), smoothstep(0.7, 1.0, f) * (1.0 - h));
	ALBEDO = col * strength * 1.15;
	ALPHA = f;
}
"""

static var _material: ShaderMaterial


static func build(parent: Node3D, spots: Array, with_embers: bool = true) -> CPUParticles3D:
	if _material == null:
		var shader := Shader.new()
		shader.code = FLAME_CODE
		_material = ShaderMaterial.new()
		_material.shader = shader
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	var low := Vector3(INF, INF, INF)
	var high := -low
	for spot: Array in spots:
		var foot: Vector3 = spot[0]
		var half := float(spot[1]) * 0.5
		var tall := float(spot[2])
		for n in 3:  # three sheets crossed at 60 degrees, each with its own beat (seed in the vertex colour)
			var a := PI * float(n) / 3.0 + 0.4 * float(k)
			var across := Vector3(cos(a), 0.0, sin(a)) * half
			var up := Vector3(0.0, tall, 0.0)
			var beat := Color(fmod(float(k) * 0.618, 1.0), 0.0, 0.0)
			var corners := [foot - across, foot + across, foot + across + up, foot - across + up]
			var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(beat)
				st.set_uv(uvs[i])
				st.add_vertex(corners[i])
			low = low.min(foot - Vector3(half, 0.0, half))
			high = high.max(foot + Vector3(half, tall, half))
			k += 1
	var sheets := MeshInstance3D.new()
	sheets.mesh = st.commit()
	sheets.material_override = _material
	sheets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sheets)
	if not with_embers:
		return null
	var embers := CPUParticles3D.new()  # sparks drifting up out of the fire
	embers.amount = 28
	embers.lifetime = 1.8
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3((high.x - low.x) * 0.35, 0.2, (high.z - low.z) * 0.35)
	embers.position = Vector3((low.x + high.x) * 0.5, low.y + 0.4, (low.z + high.z) * 0.5)
	embers.direction = Vector3.UP
	embers.spread = 18.0
	embers.gravity = Vector3(0.0, 0.5, 0.0)
	embers.initial_velocity_min = 1.0
	embers.initial_velocity_max = 2.4
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.75, 0.3, 1.0))
	fade.set_color(1, Color(1.0, 0.3, 0.05, 0.0))
	embers.color_ramp = fade
	var bit := QuadMesh.new()
	bit.size = Vector2(0.08, 0.08)
	var bit_look := StandardMaterial3D.new()
	bit_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bit_look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	bit_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bit_look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bit_look.vertex_color_use_as_albedo = true
	bit.material = bit_look
	embers.mesh = bit
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(embers)
	return embers
