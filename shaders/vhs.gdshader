shader_type canvas_item;
render_mode unshaded;

// Full-screen VHS / camcorder look. Sits on a CanvasLayer above the 3D view.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0, 1.5) = 1.0;
uniform float terror : hint_range(0.0, 1.0) = 0.0;
uniform float desaturate : hint_range(0.0, 1.0) = 0.30;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	float s = strength;

	// Line-synchronised wobble and ticker-style tearing.
	float line = floor(uv.y * 270.0);
	float jit = hash11(line * 3.17 + floor(t * 24.0) * 7.13) - 0.5;
	jit *= jit * jit * jit * 1.9;
	float wave = sin(uv.y * 8.0 + t * 1.3) * 0.0007 + sin(uv.y * 43.0 - t * 2.1) * 0.00035;
	float burst = step(0.976, hash11(floor(t * 2.4) * 1.7 + 0.3));
	float band_y = fract(t * 0.37);
	float tear = burst * smoothstep(0.055, 0.0, abs(fract(uv.y * 0.9 - band_y) - 0.5));
	float shake = terror * 0.004 * sin(t * 53.0 + uv.y * 9.0) + terror * 0.003 * (hash11(floor(t * 30.0) + 4.0) - 0.5);
	uv.x += (jit * 0.0014 * s + wave * s + tear * 0.05 * s) + shake;
	uv.y += terror * 0.0015 * sin(t * 47.0 + uv.x * 12.0);

	// Chromatic separation grows with strength / terror.
	float ca = (0.0012 + 0.0007 * sin(t * 0.9)) * s + terror * 0.007;
	vec2 ruv = clamp(uv + vec2(ca, 0.0), vec2(0.001), vec2(0.999));
	vec2 guv = clamp(uv, vec2(0.001), vec2(0.999));
	vec2 buv = clamp(uv - vec2(ca, 0.0), vec2(0.001), vec2(0.999));
	vec3 col;
	col.r = texture(screen_texture, ruv).r;
	col.g = texture(screen_texture, guv).g;
	col.b = texture(screen_texture, buv).b;

	// Colour grade: washed-out contrast, lifted blacks, slightly warm.
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, 1.0 - desaturate * min(s, 1.0));
	col = col * vec3(1.035, 1.0, 0.955);
	col = max(col, vec3(0.0));
	col = pow(col, vec3(0.955));
	col = col * 0.95 + vec3(0.018, 0.022, 0.026) * min(s, 1.0);
	col += vec3(0.018, 0.0, 0.012) * (1.0 - luma) * min(s, 1.0);

	// Horizontal scanlines + slow rolling brightness bar.
	float scan = 0.5 + 0.5 * sin(uv.y * 1080.0 * 1.2 + t * 2.5);
	col *= 1.0 - 0.065 * scan * s;
	float roll = 0.5 + 0.5 * sin((uv.y + t * 0.045) * 6.28318 * 2.0);
	col *= 0.96 + 0.04 * roll * s;
	float track_band = smoothstep(0.10, 0.0, abs(fract(uv.y - t * 0.055) - 0.5));
	col += track_band * 0.045 * s * vec3(0.9, 0.95, 1.0);
	col *= 1.0 - track_band * 0.06 * s;

	// Fine grain.
	vec2 px = floor(uv / SCREEN_PIXEL_SIZE);
	float grain = hash21(px * 0.631 + vec2(floor(t * 24.0) * 1.37, floor(t * 24.0) * 2.11)) - 0.5;
	col += grain * (0.075 + 0.05 * terror) * min(s, 1.0);

	// Occasional bright dropout streaks.
	float drop = hash21(vec2(floor(uv.y * 220.0), floor(t * 20.0) * 3.1));
	float dx = step(0.997, drop) * smoothstep(0.35, 0.85, hash11(floor(uv.y * 220.0) + 8.0));
	col += dx * 0.35 * s * vec3(0.92, 0.94, 1.0);

	// Vignette / tube corners.
	vec2 q = uv - 0.5;
	float corner = smoothstep(0.34, 0.80, dot(q, q) * 2.15);
	col *= mix(1.0, 0.50 + 0.18 * (1.0 - s), corner);
	col = mix(col, col * vec3(1.12, 0.62, 0.58), terror * corner * 0.85);

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.25)), 1.0);
}
