extends Button

const Pal=preload("res://game/palette.gd")

var brass := false
var decoration := true
var movement := true
var press_motion: Tween

func _ready() -> void:
	resized.connect(func(): pivot_offset=size*0.5)
	button_down.connect(press_feedback.bind(true))
	button_up.connect(press_feedback.bind(false))

func press_feedback(down:bool) -> void:
	queue_redraw()
	if not movement: return
	if press_motion: press_motion.kill()
	press_motion=create_tween()
	press_motion.tween_property(self,"scale",Vector2(0.984,0.958) if down else Vector2.ONE,0.07 if down else 0.13).set_trans(Tween.TRANS_SINE)

# A second, slightly offset pen line makes the frame look drawn by hand.
func _draw() -> void:
	if flat or disabled or not decoration: return
	var y:=1.0 if is_pressed() else 0.0
	var ink:=Pal.tc(Color(0.23,0.17,0.13,0.45))
	var a:=Vector2(4,3+y)
	var b:=Vector2(size.x-3,size.y-4+y)
	draw_polyline(PackedVector2Array([a+Vector2(3,-1),Vector2(b.x-6,a.y-2),Vector2(b.x+1,a.y+5),Vector2(b.x,b.y-4),Vector2(b.x-4,b.y+1),Vector2(a.x+5,b.y+2),Vector2(a.x-1,b.y-5),Vector2(a.x,a.y+6)]),ink,1.1,true)
	if brass:
		draw_line(Vector2(14,size.y-9+y),Vector2(size.x-14,size.y-10+y),Pal.tc(Color(0.66,0.26,0.18,0.55)),2,true)
