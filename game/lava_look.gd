# Purpose: (polish1 looks) the one look of molten lava, shared by Cinderreach's lava lakes (game/fantasy_land.gd) and its
# lava pools on the mountain road (game/fantasy_places.gd story props): slow-drifting dark crust plates over glowing
# rock, bright seams between them. Unshaded, no textures, cheap value noise in world space so neighbouring pools match.
# Dependencies: none (Godot shader only; runs on the Compatibility renderer).
extends RefCounted

const CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * 0.35;
	float t = TIME * 0.04;
	float plates = noise(p + vec2(t, t * 0.6)) * 0.65 + noise(p * 2.2 - vec2(t * 1.3, 0.0)) * 0.35;
	float fine = noise(p * 6.0 + vec2(0.0, t * 3.0));
	float crust = smoothstep(0.42, 0.52, plates);  // 1 = a cooled plate floating on top (about half the surface)
	float seam = 1.0 - smoothstep(0.0, 0.05, abs(plates - 0.47));  // the glowing edges of the plates
	vec3 molten = mix(vec3(0.95, 0.22, 0.02), vec3(1.0, 0.45, 0.06), fine);
	vec3 rock = mix(vec3(0.08, 0.035, 0.025), vec3(0.2, 0.07, 0.035), fine);
	vec3 col = mix(molten, rock, crust);
	col = mix(col, vec3(1.0, 0.62, 0.15), seam * 0.9);
	ALBEDO = col;
}
"""

static var _material: ShaderMaterial = null


static func material() -> ShaderMaterial:
	if _material == null:
		var shader := Shader.new()
		shader.code = CODE
		_material = ShaderMaterial.new()
		_material.shader = shader
	return _material
