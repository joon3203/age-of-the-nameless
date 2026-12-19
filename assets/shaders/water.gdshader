shader_type canvas_item;
// Living water: slow swells of deeper and paler colour, thin wave crests that slide along, and glints of the sky's light
// (white at noon, gold at dusk, cold silver under the moon). World-anchored and snapped to pixels.
uniform vec3 glint : source_color = vec3(1.0, 0.98, 0.9);
uniform float glint_amt = 1.0;
varying vec2 wp;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float noise(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 c = COLOR;
	vec2 p = floor(wp);
	float swell = noise(p * 0.011 + vec2(TIME * 0.05, TIME * 0.02));
	c.rgb *= mix(vec3(0.80, 0.88, 0.98), vec3(1.12, 1.10, 1.04), smoothstep(0.25, 0.8, swell));
	float crest = noise(vec2(p.x * 0.045 + TIME * 0.35, p.y * 0.42 + sin(p.x * 0.02 + TIME * 0.6) * 0.8));
	float line = smoothstep(0.70, 0.74, crest) * (0.5 + 0.5 * swell);
	c.rgb += glint * line * 0.20 * glint_amt;
	float tw = step(0.9965, hash(p + floor(TIME * 2.5) * 13.0)) * smoothstep(0.45, 0.8, swell);
	c.rgb += glint * tw * 0.75 * glint_amt;
	COLOR = c;
}
