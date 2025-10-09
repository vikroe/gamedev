shader_type spatial;
render_mode unshaded, fog_disabled, ambient_light_disabled, depth_test_disabled, cull_disabled, depth_draw_never;
stencil_mode read, compare_equal, 2;

uniform sampler2D screen_texture : hint_screen_texture;

void vertex() {
	POSITION = vec4(VERTEX, 1.0);
}

void fragment() {
	//vec3 screen_rgb = texture(screen_texture, SCREEN_UV).rgb;
	//screen_rgb.r += 0.1;
	ALBEDO = vec3(0.7,0.1,0.3);
	ALPHA = 0.7;
}
