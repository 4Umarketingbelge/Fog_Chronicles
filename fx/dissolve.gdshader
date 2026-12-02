// dissolve2D.gdshader из GDQuest godot-shaders (MIT, © 2020 GDQuest), с пиксельным шагом шума.
shader_type canvas_item;

uniform sampler2D dissolve_texture : filter_nearest;
uniform vec4 burn_color : source_color = vec4(1);
uniform float burn_size : hint_range(0, 2) = 0.08;
uniform float dissolve_amount : hint_range(0, 1) = 0.0;
uniform float emission_amount = 1.0;

void fragment() {
	vec4 out_color = texture(TEXTURE, UV);
	float sample = texture(dissolve_texture, UV).r;
	float emission_value = 1.0 - smoothstep(dissolve_amount, dissolve_amount + burn_size, sample);
	vec3 emission = burn_color.rgb * emission_value * emission_amount;
	COLOR = vec4(
			max(out_color.rgb, emission),
			step(dissolve_amount, sample) * out_color.a);
}
