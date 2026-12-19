shader_type canvas_item;
// Hit flash / telegraph tint for characters. flash=0 normal, 1 = solid flash_color.
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	vec4 c = COLOR;
	COLOR.rgb = mix(c.rgb, flash_color.rgb, flash);
}
