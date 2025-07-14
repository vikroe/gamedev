shader_type spatial;

render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

instance uniform vec4 tint_color : source_color = vec4(1.0);
uniform float softness : hint_range(0, 1.0) = 0.5;
uniform float cutoff : hint_range(0.0, 1.0) = 0.5;
uniform float dash_frequency: hint_range(0.0,100.0) = 10.0;
uniform float dash_speed: hint_range(-10,10) = 1.0;


void fragment() {
	vec2 centered_uv = UV * 2.0 - 1.0;
	float fade = smoothstep(cutoff, cutoff + softness, abs(centered_uv.y));
	
	float dashed = step(0.5, fract(UV.x * dash_frequency + TIME * dash_speed)) / 4.0 + 0.75;
	
	ALBEDO = tint_color.rgb;
	ALPHA = tint_color.a * (1.0 - fade) * dashed;
}
