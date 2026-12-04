shader_type canvas_item;

uniform sampler2D lut;

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 sample_lut(vec3 hsv) {
	float hf = mod(hsv.x, 1.0) * 24.0;
	int h0 = int(floor(hf));
	h0 = h0 - (h0 / 24) * 24;
	int h1 = h0 + 1;
	h1 = h1 - (h1 / 24) * 24;
	float ht = fract(hf);

	float sf = clamp(hsv.y, 0.0, 1.0) * 3.0;
	int s0 = min(int(floor(sf)), 3);
	int s1 = min(s0 + 1, 3);
	float st = sf - float(s0);

	float vf = clamp(hsv.z, 0.0, 1.0) * 5.0;
	int v0 = min(int(floor(vf)), 5);
	int v1 = min(v0 + 1, 5);
	float vt = vf - float(v0);

	vec3 c000 = texelFetch(lut, ivec2(s0 * 24 + h0, v0), 0).rgb;
	vec3 c100 = texelFetch(lut, ivec2(s0 * 24 + h1, v0), 0).rgb;
	vec3 c010 = texelFetch(lut, ivec2(s1 * 24 + h0, v0), 0).rgb;
	vec3 c110 = texelFetch(lut, ivec2(s1 * 24 + h1, v0), 0).rgb;
	vec3 c001 = texelFetch(lut, ivec2(s0 * 24 + h0, v1), 0).rgb;
	vec3 c101 = texelFetch(lut, ivec2(s0 * 24 + h1, v1), 0).rgb;
	vec3 c011 = texelFetch(lut, ivec2(s1 * 24 + h0, v1), 0).rgb;
	vec3 c111 = texelFetch(lut, ivec2(s1 * 24 + h1, v1), 0).rgb;

	vec3 x00 = mix(c000, c100, ht);
	vec3 x10 = mix(c010, c110, ht);
	vec3 x01 = mix(c001, c101, ht);
	vec3 x11 = mix(c011, c111, ht);
	return mix(mix(x00, x10, st), mix(x01, x11, st), vt);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		COLOR = vec4(sample_lut(rgb_to_hsv(tex.rgb)), tex.a);
	}
}
