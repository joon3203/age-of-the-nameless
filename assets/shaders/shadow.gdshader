shader_type canvas_item;
// Cast shadow: the sprite's own silhouette laid on the ground, leaning away from the sun.
// One shared material; World moves `sun` through the day (long at dawn and dusk, short at noon, faint under the moon).
uniform vec2 sun = vec2(0.6, 0.28);    // where a point one pixel up lands (x: along the ground, y: toward the viewer)
uniform float alpha = 0.3;
uniform vec3 tint = vec3(0.07, 0.06, 0.16);
void vertex() {
	float hgt = -VERTEX.y;
	VERTEX = vec2(VERTEX.x + hgt * sun.x, hgt * sun.y);
}
void fragment() {
	COLOR = vec4(tint, texture(TEXTURE, UV).a * alpha);
}
