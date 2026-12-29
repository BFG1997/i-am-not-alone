shader_type spatial;
render_mode unshaded, cull_back;

// Bathroom mirror. The texture is rendered by a reflected camera in a SubViewport.
// Its U axis is flipped to undo the right-handed camera reflection.

uniform sampler2D mirror_tex : source_color, filter_linear, repeat_disable;
uniform float ghost : hint_range(0.0, 1.0) = 0.0;
uniform float dirt : hint_range(0.0, 1.0) = 0.55;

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
	vec2 uv = vec2(1.0 - UV.x, UV.y);
	// ripples when the thing behind you moves.
	uv.x += sin(UV.y * 26.0 + TIME * 1.2) * 0.0012;
	uv.x += ghost * sin(UV.y * 85.0 + TIME * 27.0) * 0.012;
	uv.y += ghost * sin(UV.x * 63.0 + TIME * 21.0) * 0.007;
	uv = clamp(uv, vec2(0.002), vec2(0.998));

	vec3 col = texture(mirror_tex, uv).rgb;
	// Cold, slightly green, lower-contrast reflection.
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, 0.66);
	col *= vec3(0.80, 0.90, 0.91);
	col = col * 0.86 + vec3(0.015, 0.02, 0.02);

	// Grime, dried water spots and fogged edges.
	float n = vnoise(UV * vec2(9.0, 13.0) + 4.0) * 0.6 + vnoise(UV * vec2(31.0, 27.0)) * 0.4;
	float spots = smoothstep(0.60, 0.68, vnoise(UV * 46.0 + 2.0)) * smoothstep(0.55, 0.70, n);
	col = mix(col, vec3(0.42, 0.46, 0.42), spots * 0.30 * dirt);
	float edge = smoothstep(0.0, 0.09, UV.x) * smoothstep(0.0, 0.09, 1.0 - UV.x)
			* smoothstep(0.0, 0.10, UV.y) * smoothstep(0.0, 0.10, 1.0 - UV.y);
	col = mix(col, vec3(0.35, 0.39, 0.36), (1.0 - edge) * 0.34 * dirt);
	col *= 0.88 + 0.12 * edge;
	// subtle diagonal sheen
	float sheen = smoothstep(0.10, 0.0, abs((UV.x + UV.y * 0.55) - 0.38));
	col += vec3(0.06, 0.075, 0.075) * sheen * 0.35;
	ALBEDO = col;
}
