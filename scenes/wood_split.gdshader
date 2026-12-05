shader_type canvas_item;

uniform sampler2D wood_texture : filter_linear, repeat_enable;
uniform float pixel_amount : hint_range(0.0, 4.0, 0.5) = 0.0;
uniform float darkness : hint_range(0.0, 0.85, 0.05) = 0.35;
uniform float edge_vignette : hint_range(0.0, 0.6, 0.05) = 0.22;

void fragment() {
	vec2 uv = UV;
	
	if (pixel_amount > 0.0) {
		vec2 tex_size = vec2(textureSize(wood_texture, 0));
		uv = floor(uv * tex_size / pixel_amount) * pixel_amount / tex_size;
	}
	
	vec4 col = texture(wood_texture, uv);
	
	col.rgb = mix(col.rgb, vec3(0.0), darkness);
	
	vec2 centered = UV * 2.0 - 1.0;
	float dist = clamp(length(centered * vec2(0.85, 1.0)), 0.0, 1.0);
	float vignette = smoothstep(0.45, 1.25, dist) * edge_vignette;
	col.rgb *= (1.0 - vignette);

	COLOR = col;
}