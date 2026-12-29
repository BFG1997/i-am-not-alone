shader_type spatial;
render_mode unshaded, cull_disabled;

// CRT television: analogue static with an optional standing silhouette.

uniform float power : hint_range(0.0, 1.0) = 0.0;
uniform float figure : hint_range(0.0, 1.0) = 0.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float brightness = 1.35;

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
	float t = TIME;
	vec2 uv = UV;
	float p = clamp(power, 0.0, 1.0);

	// Horizontal sync jitter and giant roll.
	float roll_phase = fract(t * 0.19);
	float roll = smoothstep(0.09, 0.0, abs(UV.y - roll_phase));
	uv.x += (hash21(vec2(floor(uv.y * 90.0), floor(t * 28.0))) - 0.5) * (0.007 + glitch * 0.035);
	uv.x += sin(uv.y * 55.0 + t * 23.0) * 0.0015 * (1.0 + glitch * 6.0);
	uv.y = fract(uv.y + glitch * 0.03 * sin(t * 31.0));

	// Snow layers.
	float fine = hash21(floor(uv * vec2(310.0, 230.0)) + vec2(floor(t * 30.0) * 11.0, floor(t * 30.0) * 5.0));
	float coarse = vnoise(uv * vec2(55.0, 38.0) + vec2(floor(t * 24.0) * 9.0, 0.0));
	float lum = mix(coarse, fine, 0.45);
	lum = 0.40 + 0.85 * lum;
	lum *= 0.82 + 0.18 * sin(UV.y * 430.0 + t * 18.0);
	lum += roll * 0.32;
	// Roll bar black gap just under bright roll.
	lum *= 1.0 - 0.55 * smoothstep(0.05, 0.0, abs(fract(UV.y - roll_phase + 0.06) - 0.5) * 0.0);
	lum *= 1.0 - 0.35 * smoothstep(0.025, 0.0, abs(fract(UV.y - roll_phase - 0.025)));

	// Standing long-haired silhouette.
	if (figure > 0.001) {
		vec2 q = (UV - vec2(0.5, 0.55)) * vec2(1.0, 1.52);
		float head = smoothstep(0.088, 0.060, length((q - vec2(0.0, 0.215)) * vec2(1.0, 1.18)));
		float hair = smoothstep(0.122, 0.078, abs(q.x)) * smoothstep(0.40, 0.27, q.y) * smoothstep(-0.30, -0.20, q.y);
		float shoulders = smoothstep(0.185 + 0.16 * (q.y + 0.08), 0.115 + 0.12 * (q.y + 0.08), abs(q.x))
				* smoothstep(-0.48, -0.36, q.y) * smoothstep(0.10, 0.0, q.y);
		float mask = clamp(head + hair * 0.95 + shoulders, 0.0, 1.0);
		float stutter = 0.72 + 0.28 * step(0.35, hash21(vec2(floor(t * 9.0), 4.0)));
		lum = mix(lum, 0.02, mask * figure * stutter * 1.8);
		// pin-prick eyes
		vec2 ep = abs(q - vec2(0.0, 0.222));
		float eyes = smoothstep(0.021, 0.005, length(vec2(ep.x - 0.030, ep.y * 1.25)));
		float blink = step(0.25, hash21(vec2(floor(t * 7.0), 12.0)));
		lum = mix(lum, 0.95, eyes * figure * blink);
		// horizontal tearing bands across the figure
		float tear = step(0.93, hash21(vec2(floor(UV.y * 42.0), floor(t * 13.0))));
		lum = mix(lum, lum * 0.2 + 0.7, tear * figure * 0.35);
	}

	// Dark dead channel when power is off.
	vec2 qv = UV - 0.5;
	float vig = 1.0 - smoothstep(0.35, 0.78, length(qv * vec2(1.05, 1.15)));
	vec3 col = vec3(lum * 0.80, lum * 0.94, lum * 1.08);
	col += vec3(0.015, 0.0, 0.035) * sin(UV.y * 320.0);
	col *= 0.25 + 0.75 * vig;
	col += vec3(0.012, 0.016, 0.022) * (1.0 - p); // faint grey glass when off
	ALBEDO = col * p * brightness;
}
