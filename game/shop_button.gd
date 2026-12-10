extends Button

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

func _draw() -> void:
	if flat or disabled or not decoration: return
	var y:=2.0 if is_pressed() else 0.0
	var hi:=Color("#f8ce85") if brass else Color("#88a39a")
	var line:=Color("#b78551") if brass else Color("#506963")
	draw_line(Vector2(15,5+y),Vector2(size.x-15,5+y),hi.darkened(0.15),1,true)
	draw_line(Vector2(15,size.y-8+y),Vector2(size.x-15,size.y-8+y),line,1,true)
	for x in [9.0,size.x-9]:
		var pin:=Vector2(x,size.y*0.5+y)
		draw_circle(pin,2.7,Color("#26282a"),true,-1,true)
		draw_circle(pin-Vector2(0,0.8),1.85,hi,true,-1,true)
