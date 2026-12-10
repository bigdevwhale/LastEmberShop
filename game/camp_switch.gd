extends Button

# Draw the switch inside the same hit area as its caption.
func _draw() -> void:
	var center:=Vector2(size.x-32,size.y*0.5)
	var shade:=Color("#476765") if button_pressed else Color("#263944")
	draw_line(center-Vector2(12,0),center+Vector2(12,0),shade,26,true)
	for x in [-12,12]:
		draw_circle(center+Vector2(x,0),13,shade,true,-1,true)
	var thumb:=center+Vector2(12 if button_pressed else -12,0)
	draw_circle(thumb+Vector2(0,1.5),11,Color("#13232c"),true,-1,true)
	draw_circle(thumb,10,Color("#a07c4d"),true,-1,true)
	draw_circle(thumb-Vector2(0,1),8.4,Color("#f4d293") if button_pressed else Color("#b5a286"),true,-1,true)
	if button_pressed:
		draw_polyline(PackedVector2Array([thumb+Vector2(-4,0),thumb+Vector2(-1,3),thumb+Vector2(4,-3)]),Color("#30594f"),1.8,true)
