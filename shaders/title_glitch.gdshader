shader_type canvas_item;

// Chromatic VHS title glitch for Label nodes.

uniform vec4 tint : source_color = vec4(0.93, 0.90, 0.83, 1.0);
uniform float amount : hint_range(0.0, 2.0) = 1.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = UV;
	float line = floor(uv.y * 92.0);
	float tick = floor(TIME * 13.0);
	float glitch_on = step(0.80, hash11(floor(TIME * 5.0) * 2.3 + 0.4));
	float shift = (hash11(line * 1.7 + tick * 3.1) - 0.5) * 0.028 * amount * glitch_on;
	float wave = sin(TIME * 2.1 + uv.y * 24.0) * 0.0012 * amount;
	float split = (0.0045 + 0.007 * glitch_on) * amount;
	float aG = texture(TEXTURE, clamp(uv + vec2(shift + wave, 0.0), vec2(0.0), vec2(1.0))).a;
	float aR = texture(TEXTURE, clamp(uv + vec2(shift + wave + split, 0.0), vec2(0.0), vec2(1.0))).a;
	float aB = texture(TEXTURE, clamp(uv + vec2(shift + wave - split, 0.0), vec2(0.0), vec2(1.0))).a;
	float a = max(aG, max(aR, aB));
	vec3 col = vec3(tint.r * aR, tint.g * aG, tint.b * aB);
	// hot scan tears
	float tear = step(0.985, hash11(line * 2.3 + tick * 7.7)) * glitch_on;
	col += vec3(1.0, 0.8, 0.86) * tear * 0.35 * a;
	COLOR = vec4(col, a * tint.a) * vec4(1.0, 1.0, 1.0, 1.0);
}
