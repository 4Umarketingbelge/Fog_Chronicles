// Постобработка всего экрана «Хроник Тумана».
// Ударная волна — по мотивам shockwave.gdshader из GDQuest godot-shaders (MIT, © 2020 GDQuest):
// там смещение берётся из маски-тора, здесь тот же тор считается аналитически.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 sw_center = vec2(0.5);
uniform float sw_radius = -1.0;
uniform float sw_width = 0.07;
uniform float sw_strength = 0.0;
uniform float ca = 0.0;
uniform float vignette = 0.2;
uniform vec4 vig_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform vec4 grade : source_color = vec4(1.0);
uniform float aspect = 1.7778;

void fragment() {
	vec2 uv = SCREEN_UV;
	if (sw_strength > 0.0 && sw_radius >= 0.0) {
		vec2 d = uv - sw_center;
		d.x *= aspect;
		float dist = length(d);
		float ring = 1.0 - smoothstep(0.0, sw_width, abs(dist - sw_radius));
		vec2 dir = dist > 0.0001 ? d / dist : vec2(0.0);
		dir.x /= aspect;
		uv -= dir * ring * sw_strength;
	}
	vec3 col;
	if (ca > 0.0) {
		vec2 o = (uv - 0.5) * ca;
		col = vec3(texture(screen_tex, uv + o).r, texture(screen_tex, uv).g, texture(screen_tex, uv - o).b);
	} else {
		col = texture(screen_tex, uv).rgb;
	}
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = clamp((col - 0.5) * contrast + 0.5, 0.0, 1.0) * grade.rgb;
	vec2 v = SCREEN_UV - 0.5;
	v.x *= 1.2;
	float vig = smoothstep(0.38, 0.82, length(v)) * vignette;
	col = mix(col, vig_color.rgb, vig);
	COLOR = vec4(col, 1.0);
}
