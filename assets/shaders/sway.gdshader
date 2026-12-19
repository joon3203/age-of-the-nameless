shader_type canvas_item;
// Wind sway for foliage + seasonal tint. Top of sprite moves, base stays planted.
uniform float strength = 1.0;
uniform float wind = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float snow = 0.0;
varying float h;
void vertex() {
	h = 1.0 - UV.y;
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	VERTEX.x += sin(TIME * 1.4 + wp.x * 0.045 + wp.y * 0.031) * strength * wind * h * h * 1.6;
}
void fragment() {
	vec4 c = COLOR;
	c.rgb *= tint.rgb;
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	// snow settles on bright (upward-facing) leaves
	c.rgb = mix(c.rgb, vec3(0.88, 0.92, 1.0), snow * smoothstep(0.25, 0.6, lum));
	COLOR = c;
}
