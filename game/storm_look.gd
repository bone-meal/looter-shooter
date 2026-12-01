# Purpose: (polish1 looks) the look of Stormcrown's storm walls (game/fantasy_places.gd story props): churning, see-through
# dark cloud whose edges break up, thinning at the top and bottom, with a lightning flash the caller sets ("flash" 0-1).
# Each wall gets its own material (its own flash). Unshaded, no textures, value noise in the mesh's own space.
# `wobble` swells the surface in and out with slow noise (the drums), so the wall has no straight edge or foot.
# Dependencies: none (Godot shader only; runs on the Compatibility renderer).
extends RefCounted

const CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float flash = 0.0;
uniform float top = 44.0;  // the drum's height: the cloud thins toward both ends
uniform float wobble = 0.0;  // (polish1 looks) how far the surface swells in and out (share of its radius), so no edge stands straight

varying vec3 local_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec2 around = normalize(VERTEX.xz + vec2(0.0001));
	float w = noise(around * 2.3 + vec2(VERTEX.y * 0.06, TIME * 0.12)) * 0.65 + noise(around * 5.1 - vec2(TIME * 0.2, VERTEX.y * 0.15)) * 0.35;
	VERTEX.xz *= 1.0 + wobble * (w - 0.5) * 2.0;
	local_pos = VERTEX;
}

void fragment() {
	float t = TIME * 0.18;
	vec3 q = local_pos * 0.09;
	float a = noise(q.xy + vec2(t, -t * 0.5)) * 0.5 + noise(q.zy * 1.7 + vec2(-t * 1.2, t * 0.4)) * 0.3 + noise((q.xz + q.yy) * 3.1 + t) * 0.2;
	float h = clamp((local_pos.y + top * 0.5) / top, 0.0, 1.0);
	float ends = smoothstep(0.0, 0.18, h) * (1.0 - smoothstep(0.7, 1.0, h) * 0.6);
	float facing = smoothstep(0.05, 0.55, abs(dot(normalize(NORMAL), normalize(VIEW))));  // (polish1 looks) thin toward the outline: no hard round edges on the puffs
	ALPHA = clamp((a - 0.34) * 2.4, 0.0, 0.88) * ends * facing;
	vec3 col = mix(vec3(0.09, 0.1, 0.13), vec3(0.3, 0.31, 0.38), a);
	ALBEDO = col + flash * a * vec3(0.75, 0.78, 0.95);
}
"""

static var _shader: Shader = null


static func material(height: float, swell: float = 0.0) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("top", height)
	mat.set_shader_parameter("wobble", swell)
	return mat
