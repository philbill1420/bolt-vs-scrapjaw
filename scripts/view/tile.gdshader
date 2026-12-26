shader_type spatial;
// One steel floor tile. The game sends: x = warning fill, y = hit flash, z = you are here, w = lane warning.
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
varying vec4 info;
varying vec4 extra;
varying vec3 local;
varying vec3 world;
varying float top;

void vertex() {
	info = INSTANCE_CUSTOM;
	extra = COLOR;
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	top = step(0.5, NORMAL.y);
}

void fragment() {
	vec2 q = abs(local.xz) / 0.48;
	float edge = max(q.x, q.y);
	float dirt = texture(grime, world.xz * 0.17).r;
	float fine = texture(grime, world.xz * 0.71).r;
	vec3 steel = mix(vec3(0.17, 0.18, 0.215), vec3(0.25, 0.26, 0.30), extra.b) * (0.35 + dirt * 0.85);
	steel *= mix(1.0, 1.55, smoothstep(0.86, 0.93, edge) * top); // worn, shiny edges
	float rivet = 1.0 - smoothstep(0.05, 0.075, length(q - vec2(0.76)));
	steel = mix(steel, vec3(0.42, 0.42, 0.46), rivet * top);
	float warn = max(info.x, info.w * 0.6);
	ALBEDO = steel * (1.0 - 0.65 * clamp(max(warn, info.y), 0.0, 1.0) * top);
	METALLIC = 0.55;
	ROUGHNESS = clamp(0.25 + fine * 0.45, 0.0, 1.0);
	vec3 amber = vec3(1.0, 0.42, 0.03);
	vec3 red = vec3(1.0, 0.07, 0.02);
	vec3 teal = vec3(0.04, 0.75, 0.62);
	vec3 g = vec3(0.0);
	if (info.x > 0.0) {
		float inside = 1.0 - smoothstep(info.x - 0.04, info.x + 0.02, edge);
		g += amber * 0.28 + mix(amber, red, info.x * 0.55) * inside * 0.75;
		g = mix(g, red * 1.2, smoothstep(0.87, 0.92, edge));
	}
	if (info.w > 0.0) {
		vec2 way = extra.rg * 2.0 - 1.0;
		float along = dot(local.xz, way);
		float across = abs(dot(local.xz, vec2(-way.y, way.x)));
		float arrow = step(0.66, fract(along + across - TIME * 2.2)) * step(across, 0.34);
		g = max(g, amber * (0.16 + 0.30 * info.w) + red * arrow * info.w * 1.1);
	}
	if (info.y > 0.0) {
		vec3 burn = mix(vec3(1.0, 0.78, 0.5) * 1.7, red * 1.6, smoothstep(0.45, 0.95, edge));
		g = mix(g, burn, info.y);
	}
	g += teal * info.z * (0.25 + 1.5 * smoothstep(0.80, 0.88, edge));
	EMISSION = g * top;
}
