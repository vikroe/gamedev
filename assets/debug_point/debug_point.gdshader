shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;

uniform vec4 base_color : source_color = vec4(0.2, 1.0, 0.2, 1.0);
uniform float pulse_speed = 1.5;
uniform float glow_strength = 2.0;

void vertex() {
  // Called for every vertex the material is visible on.
}

void fragment() {
  float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed + UV.x * 10.0);
  vec3 color = base_color.rgb * pulse;

  ALBEDO = color;
  EMISSION = color * glow_strength;
  ALPHA = base_color.a;
}

//void light() {
//  // Called for every pixel for every light affecting the material.
//  // Uncomment to replace the default light processing function with this one.
//}
