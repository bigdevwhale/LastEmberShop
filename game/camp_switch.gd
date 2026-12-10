extends Button

const Pal=preload("res://game/palette.gd")

# Draw the switch inside the same hit area as its caption.
func _draw() -> void:
	var center:=Vector2(size.x-32,size.y*0.5)
	var shade:=Pal.tc(Color("#689794")) if button_pressed else Pal.tc(Color("#e4eaed"))
	draw_line(center-Vector2(12,0),center+Vector2(12,0),shade,26,true)
	for x in [-12,12]:
		draw_circle(center+Vector2(x,0),13,shade,true,-1,true)
	var thumb:=center+Vector2(12 if button_pressed else -12,0)
	draw_circle(thumb+Vector2(0,1.5),11,Pal.tc(Color("#dee5e9")),true,-1,true)
	draw_circle(thumb,10,Pal.tc(Color("#917046")),true,-1,true)
	draw_circle(thumb-Vector2(0,1),8.4,Pal.tc(Color("#886420")) if button_pressed else Pal.tc(Color("#9e8561")),true,-1,true)
	if button_pressed:
		draw_polyline(PackedVector2Array([thumb+Vector2(-4,0),thumb+Vector2(-1,3),thumb+Vector2(4,-3)]),Pal.tc(Color("#e9f0ee")),1.8,true)
