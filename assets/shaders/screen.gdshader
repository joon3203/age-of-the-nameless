shader_type canvas_item;
// "Painted light" grade, drawn over the world and under the HUD.
// The art carries the colour; this pass paints the hour and the weather over it:
//   dawn rose-gold -> clear warm noon -> amber dusk with violet shadows -> deep blue night where only fire stays warm.
// Plus: soft bloom around anything bright (windows, fires, moonwells, sunlit water), drifting cloud shadows,
// slanting sun shafts under trees, layered fog, a light vignette.
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear;
uniform float hour = 12.0;
uniform float night = 0.0;          // 0 day .. 1 deep night
uniform float vignette = 0.40;
uniform float grim = 1.0;             // dark-fantasy grade: drained colour, cold shadows, heavier edges (0 = the old bright look)
uniform float clouds = 0.0;
uniform float fog = 0.0;
uniform vec2 cam = vec2(0.0);
uniform float warmth = 0.0;         // indoors: firelit
uniform float gloom = 0.0;          // dark forest, storms
uniform float shafts = 0.0;         // sun shafts (woods by day)
uniform float overcast = 0.0;       // rain / snow: flatter, cooler
uniform float bloom = 0.55;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float noise(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
float luma(vec3 c){ return dot(c, vec3(0.299, 0.587, 0.114)); }
float bump(float x, float c, float w){ return exp(-(x - c) * (x - c) / (w * w)); }
void fragment() {
	vec2 res = vec2(720.0, 405.0);
	vec3 c = texture(SCREEN_TEXTURE, SCREEN_UV).rgb;
	vec2 wp = SCREEN_UV * res + cam;                  // world-anchored pixel
	vec2 px = floor(wp / 2.0) * 2.0;
	float day = 1.0 - night;
	float golden = max(bump(hour, 6.4, 1.0), bump(hour, 18.7, 1.3)) * (1.0 - overcast * 0.7) * (1.0 - warmth);
	// --- bloom: bright things breathe light into their surroundings
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5236 + 0.26;
		float r = (i % 2 == 0) ? 3.0 : 7.5;
		vec3 s = texture(SCREEN_TEXTURE, SCREEN_UV + vec2(cos(a), sin(a)) * r / res).rgb;
		float th = mix(0.9, 0.62, night);
		glow += s * smoothstep(th, th + 0.3, max(s.r, max(s.g, s.b)));
	}
	c += glow / 12.0 * bloom * mix(0.35, 0.9, max(night, warmth * 0.6));
	// --- cloud shadows drifting over the land by day
	if (clouds > 0.0) {
		float n = noise(px * 0.004 + vec2(TIME * 0.04, TIME * 0.015)) * 0.6 + noise(px * 0.009 - vec2(TIME*0.025,0.0)) * 0.4;
		float sh = smoothstep(0.52, 0.78, n) * clouds * day;
		c *= mix(vec3(1.0), vec3(0.74, 0.78, 0.9), sh * (0.75 + overcast * 0.25));
	}
	// --- sun shafts slanting through the canopy
	if (shafts > 0.0) {
		float lean = (hour - 12.5) * 0.11;
		float u = wp.x + wp.y * (0.55 - lean);
		float band = noise(vec2(u * 0.018, TIME * 0.05)) * noise(vec2(u * 0.05 + 7.0, wp.y * 0.004 - TIME * 0.03));
		float ray = smoothstep(0.22, 0.6, band) * shafts * day * (1.0 - overcast);
		c += vec3(1.0, 0.86, 0.55) * ray * (0.10 + golden * 0.16) * (0.4 + luma(c));
	}
	// --- the hour: split toning
	float l = luma(c);
	vec3 noon_sh = vec3(0.90, 0.95, 1.06); vec3 noon_hi = vec3(1.05, 1.01, 0.94);
	vec3 gold_sh = vec3(0.90, 0.80, 1.04); vec3 gold_hi = vec3(1.12, 0.99, 0.80);
	vec3 nite_sh = vec3(0.62, 0.78, 1.22); vec3 nite_hi = vec3(1.10, 0.98, 0.82);
	vec3 sh_t = mix(mix(noon_sh, gold_sh, golden), nite_sh, night);
	vec3 hi_t = mix(mix(noon_hi, gold_hi, golden), nite_hi, night);
	c *= mix(sh_t, hi_t, smoothstep(0.08, 0.72, l));
	c += vec3(0.03, 0.014, -0.008) * golden * smoothstep(0.25, 0.9, l);        // low sun catches the tops of things
	// overcast flattens and cools; storms and the deep wood press in
	c = mix(c, vec3(luma(c)) * vec3(0.92, 0.97, 1.05), overcast * 0.35);
	c *= 1.0 - gloom * 0.26;
	// --- tone: lifted exposure by day, gentle filmic curve, a touch more colour in the midtones
	c *= mix(0.98, 1.0, night);
	l = luma(c);
	c = mix(vec3(l), c, 1.06 - 0.04 * golden - 0.06 * night);
	c = clamp(c, 0.0, 1.4);
	c = c / (1.0 + c * 0.22) * 1.16;                                            // soft shoulder: highlights roll off, mids stay put
	vec3 sc = clamp(c, 0.0, 1.0);
	c = mix(c, sc * sc * (3.0 - 2.0 * sc), 0.55);                               // S-curve for depth
	// --- grim: drain the colour out of everything but fire and blood, cool and deepen the shadows
	if (grim > 0.0) {
		float lg = luma(c);
		float warm = clamp((c.r - max(c.g, c.b)) * 3.2, 0.0, 1.0);
		c = mix(c, vec3(lg), grim * 0.44 * (1.0 - warm * 0.85));
		c *= mix(vec3(1.0), mix(vec3(0.80, 0.86, 0.92), vec3(1.0, 0.97, 0.93), smoothstep(0.10, 0.75, lg)), grim);
		c = mix(c, (c - 0.5) * 1.10 + 0.46, grim);
		c = max(c, vec3(0.0));
	}
	// --- fog in layers
	if (fog > 0.0) {
		float n = noise(px * 0.008 + vec2(TIME * 0.035, 0.0)) * 0.7 + noise(px * 0.02 - vec2(0.0, TIME * 0.02)) * 0.3;
		vec3 fc = mix(vec3(0.72, 0.76, 0.82), vec3(0.20, 0.25, 0.38), night);
		fc = mix(fc, vec3(0.95, 0.72, 0.55), golden * 0.5);
		c = mix(c, fc, fog * (0.22 + 0.42 * n) * (0.75 + 0.25 * SCREEN_UV.y));
	}
	c += vec3(0.045, 0.02, -0.02) * warmth;
	// --- vignette, tinted toward the shadows of the hour
	vec2 d = SCREEN_UV - 0.5;
	float v = smoothstep(0.86, 0.25, length(d * vec2(1.0, 0.86)));
	c *= mix(mix(vec3(1.0), sh_t * 0.9, 0.55) * (1.0 - vignette - night * 0.12 - gloom * 0.1), vec3(1.0), v);
	c += (hash(px + vec2(fract(TIME) * 91.0, fract(TIME * 1.3) * 37.0)) - 0.5) * (0.012 + 0.010 * grim);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
