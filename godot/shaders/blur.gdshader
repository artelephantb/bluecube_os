shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE: hint_screen_texture;


void fragment() {
	COLOR = texture(SCREEN_TEXTURE, ceil(SCREEN_UV * 5000.0) / 5000.0, 2.0);
}
