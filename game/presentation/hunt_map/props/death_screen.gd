extends CanvasLayer

## Hunter death (owner, 2026-12-04): the screen blurs and darkens, "Hunt failed" shows in red at the centre, then everything fades out.

const BLUR := """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, amount * 3.5).rgb;
	COLOR = vec4(c * (1.0 - 0.6 * amount), 1.0);
}"""
const IN_SECONDS := 1.2
const HOLD_SECONDS := 2.0
const OUT_SECONDS := 1.2


func _init() -> void:
	layer = 100


## Plays the whole sequence; returns when the screen is black.
func play() -> void:
	var blur := ColorRect.new()
	blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = BLUR
	blur.material = ShaderMaterial.new()
	blur.material.shader = shader
	add_child(blur)
	var label := Label.new()
	label.text = "Hunt failed"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 72)
	label.add_theme_color_override("font_color", Color(0.85, 0.05, 0.05))
	label.modulate.a = 0.0
	add_child(label)
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0, 0, 0, 0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: blur.material.set_shader_parameter("amount", v), 0.0, 1.0, IN_SECONDS)
	tween.parallel().tween_property(label, "modulate:a", 1.0, IN_SECONDS)
	tween.tween_interval(HOLD_SECONDS)
	tween.tween_property(black, "color:a", 1.0, OUT_SECONDS)
	await tween.finished
