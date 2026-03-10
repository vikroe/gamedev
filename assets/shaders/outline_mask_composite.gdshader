shader_type canvas_item;
render_mode unshaded;

uniform sampler2D mask_texture;
uniform vec4 outline_color : source_color = vec4(0.9607843, 0.4627451, 0.4627451, 0.9);
uniform float thickness_px : hint_range(1.0, 8.0, 0.1) = 3.0;
uniform float alpha_threshold : hint_range(0.0, 1.0, 0.01) = 0.01;


float mask_sample(vec2 uv) {
  vec4 sample_color = texture(mask_texture, uv);
  return max(max(sample_color.r, sample_color.g), max(sample_color.b, sample_color.a));
}


void fragment() {
  vec2 texel = 1.0 / vec2(textureSize(mask_texture, 0));
  float center = step(alpha_threshold, mask_sample(UV));

  float dilated = center;
  vec2 radius = texel * thickness_px;
  dilated = max(dilated, step(alpha_threshold, mask_sample(UV + vec2(radius.x, 0.0))));
  dilated = max(dilated, step(alpha_threshold, mask_sample(UV + vec2(-radius.x, 0.0))));
  dilated = max(dilated, step(alpha_threshold, mask_sample(UV + vec2(0.0, radius.y))));
  dilated = max(dilated, step(alpha_threshold, mask_sample(UV + vec2(0.0, -radius.y))));
  dilated = max(dilated, step(alpha_threshold, mask_sample(UV + vec2(radius.x, radius.y))));
  dilated = max(dilated, step(alpha_threshold, mask_sample(UV + vec2(radius.x, -radius.y))));
  dilated = max(dilated, step(alpha_threshold, mask_sample(UV + vec2(-radius.x, radius.y))));
  dilated = max(dilated, step(alpha_threshold, mask_sample(UV + vec2(-radius.x, -radius.y))));

  float outline = clamp(dilated - center, 0.0, 1.0);
  COLOR = vec4(outline_color.rgb, outline * outline_color.a);
}
