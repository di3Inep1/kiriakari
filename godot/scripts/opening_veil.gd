class_name OpeningVeil
extends Control

const MARK := preload("res://content/app-icon.png")
const MARK_SIZE := 144.0
var fade: Tween
var glow := 0.0:
	set(value):
		glow = value
		queue_redraw()
var dismissing := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resized.connect(queue_redraw)
	fade = create_tween()
	fade.tween_property(self, "glow", 1.0, .48).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(dismiss)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d1e25"))
	var center := size * .5
	var extent := Vector2.ONE * (MARK_SIZE + glow * 12.0)
	draw_texture_rect(MARK, Rect2(center - extent * .5, extent), false)
	var source := center + Vector2(0, 14)
	for ring: int in range(14, 0, -1):
		draw_circle(source, ring * 5.0, Color(1.0, .73, .32, glow * .006), true, -1.0, true)
	for spark: int in range(7):
		var drift := Vector2(float(spark - 3) * 14.0, -22.0 - float(spark % 3) * 14.0)
		draw_circle(source + drift * (1.0 + glow), 1.3, Color(1.0, .84, .56, sin(glow * PI) * .7))

func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		get_viewport().set_input_as_handled()
		dismiss()

func dismiss() -> void:
	if dismissing:
		return
	dismissing = true
	if fade and fade.is_running():
		fade.kill()
	fade = create_tween()
	fade.tween_property(self, "modulate:a", 0.0, .29).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(queue_free)
