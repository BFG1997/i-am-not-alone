shader_type spatial;
render_mode unshaded, cull_disabled;

// Rain-streaked night window with a distant apartment block.

uniform float flash = 0.0;
uniform float rain_amount = 1.0;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	// Night sky with a low sodium-orange city glow near the horizon.
	vec3 sky = mix(vec3(0.012, 0.018, 0.045), vec3(0.045, 0.065, 0.115), smoothstep(0.0, 0.75, uv.y));
	sky += vec3(0.14, 0.07, 0.025) * smoothstep(0.45, 0.02, abs(uv.y - 0.60)) * 0.65;
	// low clouds
	float cloud = vnoise(vec2(uv.x * 5.0 + t * 0.006, uv.y * 9.0));
	sky += vec3(0.035, 0.04, 0.055) * smoothstep(0.45, 0.9, cloud) * smoothstep(0.85, 0.15, uv.y);

	// Distant buildings, each a column with its own roof height.
	float bx = floor(uv.x * 9.0);
	float fxp = fract(uv.x * 9.0);
	float roof = 0.40 + 0.28 * hash21(vec2(bx, 3.0));
	float in_building = step(roof, uv.y) * step(0.06, fxp) * step(fxp, 0.94);
	vec3 bcol = vec3(0.015, 0.020, 0.030) * (0.7 + 0.5 * hash21(vec2(bx, 7.0)));
	vec3 col = mix(sky, bcol, in_building);
	// warm / cold windows
	vec2 wcell = floor(vec2(uv.x * 63.0, uv.y * 56.0));
	vec2 wf = fract(vec2(uv.x * 63.0, uv.y * 56.0));
	float lit = step(0.83, hash21(wcell + vec2(0.0, bx)));
	float pane = step(0.25, wf.x) * step(wf.x, 0.75) * step(0.25, wf.y) * step(wf.y, 0.72);
	vec3 wcol = mix(vec3(1.0, 0.62, 0.25), vec3(0.55, 0.72, 1.0), step(0.6, hash21(wcell + 9.0)));
	col = mix(col, wcol * 0.85, in_building * lit * pane);
	// a few bare trees / wires
	float wire = smoothstep(0.004, 0.0, abs(uv.y - (0.62 + 0.03 * sin(uv.x * 7.0 + 0.5))));
	col = mix(col, vec3(0.01, 0.012, 0.016), wire * 0.8);

	// Rain droplets running down the glass in wobbling columns.
	for (int layer = 0; layer < 3; layer++) {
		float fl = float(layer);
		float cols = 16.0 + fl * 9.0;
		float cx = floor(uv.x * cols + fl * 3.17);
		float speed = 0.11 + 0.13 * hash21(vec2(cx, fl + 1.0));
		float phase = hash21(vec2(cx, fl + 7.0));
		float y = fract(uv.y * (0.75 + 0.25 * fl) + t * speed + phase);
		float wob = sin(uv.y * 35.0 + cx * 1.7) * 0.18 + (hash21(vec2(cx, 3.0)) - 0.5) * 0.5;
		float xfrac = fract(uv.x * cols + wob + fl * 0.37) - 0.5;
		float width = 0.035 + 0.035 * fl;
		float ribbon = smoothstep(width, 0.0, abs(xfrac));
		float head = smoothstep(0.0, 0.015, y) * smoothstep(0.11, 0.015, y);
		float core = smoothstep(0.55, 0.0, abs(xfrac)) * head;
		float r = ribbon * smoothstep(0.02, 0.10, y) * (1.0 - smoothstep(0.10, 0.24, y)) * 0.28 + core * 0.55;
		col += vec3(0.55, 0.68, 0.86) * r * rain_amount * (0.55 + 0.45 * (1.0 - fl * 0.3));
	}
	// Mist / condensation around the edges.
	float fog = smoothstep(0.25, 0.78, uv.x) * 0.25 + smoothstep(0.78, 1.0, uv.y) * 0.30;
	col = mix(col, vec3(0.34, 0.40, 0.48), fog * 0.32);

	// Lightning.
	col += vec3(0.55, 0.66, 0.9) * flash * (0.35 + 0.65 * vnoise(uv * 7.0 + t));
	ALBEDO = col * 1.55;
}
