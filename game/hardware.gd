extends Control

const Pal=preload("res://game/palette.gd")

# Stamped silhouettes and bookbinding details are drawn at interface resolution.
var motif := ""
var ink := Pal.tc(Color("#885f20"))

const PAPER=preload("res://art/paper.png")

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED

func shape(points:Array,fill:Color,outline:=false) -> void:
	var polygon:=PackedVector2Array()
	for p in points: polygon.append(Vector2(p[0],p[1]))
	draw_colored_polygon(polygon,fill)
	if outline:
		polygon.append(polygon[0])
		draw_polyline(polygon,Pal.tc(Color("#f4efe5")),1.8,true)

func _draw() -> void:
	if motif=="enamel":
		# a sheet of warm sketchbook paper with a faint pencil margin
		var bounds:=Rect2(Vector2.ZERO,size)
		draw_rect(bounds,Pal.tc(Color("#f1e8d6")))
		# paper tooth and faint watercolour blooms: sepia on the day sheet, pale on the night one
		draw_texture_rect(PAPER,bounds,true,Color(0.86,0.9,1.0,0.3) if Pal.dark else Color(0.42,0.31,0.2,1.0))
		draw_rect(bounds.grow(-7),Pal.tc(Color(0.36,0.28,0.2,0.22)),false,1)
		return
	if motif=="bezel" or motif=="compass":
		var c:=size/2
		var r:=minf(c.x,c.y)-2
		if motif=="compass": draw_circle(c,r,Pal.tc(Color("#e2e9eb")),true,-1,true)
		draw_arc(c,r-2,0,TAU,104,Pal.tc(Color("#f6f1e9")),5,true)
		draw_arc(c,r-4,0,TAU,104,Pal.tc(Color("#a07936")),3.5,true)
		draw_arc(c,r-7,0,TAU,104,Pal.tc(Color("#916d45")),2,true)
		draw_arc(c,r-2,PI,TAU*0.86,60,Pal.tc(Color("#3d2d21")),1.4,true)
		var count:=48 if motif=="bezel" else 16
		for i in count:
			var dir:=Vector2.from_angle(i*TAU/count)
			draw_line(c+dir*(r-8),c+dir*(r-8-(5 if i%4==0 else 2)),Pal.tc(Color("#947742")),1,true)
		if motif=="compass":
			draw_set_transform(c,-0.45,Vector2.ONE*r/24)
			shape([[0,-17],[5,4],[0,2]],Pal.tc(Color("#886220")))
			shape([[0,-17],[0,2],[-5,4]],Pal.tc(Color("#98673f")))
			shape([[-5,4],[0,2],[5,4],[0,15]],Pal.tc(Color("#6d8d92")))
			draw_circle(Vector2.ZERO,2,Pal.tc(Color("#f5f0e6")),true,-1,true)
		return
	if motif=="hinge":
		var w:=size.x
		draw_rect(Rect2(Vector2.ZERO,size),Pal.tc(Color("#f5f1e7")))
		draw_rect(Rect2(1,1,w-2,size.y*0.48),Pal.tc(Color("#9d7439")))
		draw_line(Vector2(1,2),Vector2(w-1,2),Pal.tc(Color("#402f23")),1,true)
		for f in [0.18,0.48,0.78]:
			draw_line(Vector2(w*f,0),Vector2(w*f,size.y),Pal.tc(Color("#f8f4ed")),2,true)
		return
	if motif=="socket":
		var c:=size*0.5
		var r:=minf(c.x,c.y)-1
		draw_circle(c,r,Pal.tc(Color("#f5efe6")),true,-1,true)
		draw_arc(c,r-2,PI,TAU,58,Pal.tc(ink),3,true)
		draw_arc(c,r-2,0,PI,58,Pal.tc(ink).darkened(0.39),3,true)
		draw_circle(c,r-4,Pal.tc(Color("#dce4e8")),true,-1,true)
		for k in 16:
			var f:=k/16.0
			draw_circle(c+Vector2(0,-r*0.11*f),(r-7)*(1-f),Pal.tc(Color("#e1e8eb")).lerp(Pal.tc(ink).darkened(0.57),f),true,-1,true)
		for i in 4:
			var stud:=c+Vector2.from_angle(PI/4+i*PI/2)*(r-5)
			draw_circle(stud,2,Pal.tc(Color("#886320")),true,-1,true)
		return
	if motif=="tag":
		var w:=size.x
		var h:=size.y
		var edge:=[[0,19],[15,5],[w*0.55,0],[w-5,5],[w,h-8],[w*0.66,h-4],[w*0.31,h],[4,h-6]]
		var shadow:=[]
		for p in edge: shadow.append([p[0]+2,p[1]+4])
		shape(shadow,Pal.tc(Color("#d8c9ad")))
		shape(edge,Pal.tc(Color("#f2e4c8")))
		draw_circle(Vector2(20,31),7,Pal.tc(Color("#9a733d")),true,-1,true)
		draw_circle(Vector2(20,31),3.7,Pal.tc(Color("#f5f0e6")),true,-1,true)
		draw_polyline(PackedVector2Array([Vector2(20,31),Vector2(9,24),Vector2(-1,13),Vector2(-9,-7)]),Pal.tc(Color("#ac8253")),2.6,true)
		return
	if motif=="trail":
		var path:=PackedVector2Array()
		for p in [[0.08,0.65],[0.20,0.4],[0.33,0.56],[0.48,0.27],[0.64,0.52],[0.79,0.31],[0.92,0.42]]:
			path.append(Vector2(p[0],p[1])*size)
		draw_polyline(path,Pal.tc(Color("#f5f0e7")),8,true)
		draw_polyline(path,Pal.tc(Color("#886420")),3,true)
		for p in path:
			draw_circle(p,6,Pal.tc(Color("#f5f0e7")),true,-1,true)
			draw_circle(p,3.8,Pal.tc(Color("#412f23")),true,-1,true)
		return
	if motif=="page":
		var w:=size.x
		var h:=size.y
		var edge:=[[0,10],[w*0.24,5],[w*0.5,8],[w*0.78,1],[w,4],[w,h-8],[w*0.73,h-4],[w*0.45,h-7],[w*0.16,h],[0,h-4]]
		shape(edge,Pal.tc(Color("#f2e4c8")))
		return
	draw_set_transform(size*0.5,0,size/32.0)
	match motif:
		"special_mark":
			draw_circle(Vector2.ZERO,14,Pal.tc(Color("#dee7e9")),true,-1,true)
			draw_arc(Vector2.ZERO,13,0,TAU,32,Pal.tc(ink),1.6,true)
			match int(get_meta("kind",0)):
				0: draw_line(Vector2(-8,0),Vector2(8,0),Pal.tc(Color("#3b2b20")),3,true)
				1: draw_circle(Vector2.ZERO,5,Pal.tc(Color("#884220")),true,-1,true)
				2: shape([[0,-8],[6,0],[0,8],[-6,0]],Pal.tc(Color("#28817b")))
		"heart":
			shape([[-1,-7],[-6,-12],[-12,-11],[-15,-6],[-14,0],[-8,7],[0,14],[9,6],[15,-2],[14,-8],[9,-12],[4,-11]],Pal.tc(ink),true)
			draw_line(Vector2(-10,-5),Vector2(-6,-8),Pal.tc(Color("#3c2c20")),2.6,true)
		"shield":
			shape([[-13,-10],[0,-14],[13,-10],[12,2],[8,9],[0,15],[-9,8],[-12,2]],Pal.tc(ink),true)
			shape([[0,-10],[9,-7],[8,2],[5,7],[0,10]],Pal.tc(Color("#5e9ea1")))
		"coin":
			draw_circle(Vector2.ZERO,13,Pal.tc(Color("#f7f4ed")),true,-1,true)
			draw_circle(Vector2(0,-1),11,Pal.tc(ink),true,-1,true)
			draw_arc(Vector2(0,-1),8,0,TAU,24,Pal.tc(Color("#a26c35")),1.5,true)
			shape([[0,-7],[4,-1],[0,5],[-4,-1]],Pal.tc(Color("#a26c35")))
		"flame":
			shape([[-9,10],[-12,3],[-9,-5],[-6,-1],[-1,-15],[3,-9],[4,-5],[8,-10],[12,1],[11,8],[5,14],[-3,14]],Pal.tc(ink))
			shape([[-4,9],[0,1],[2,5],[4,2],[6,9],[2,13],[-2,13]],Pal.tc(Color("#3a2a1f")))
		"strike":
			shape([[11,-14],[9,-5],[-4,8],[-7,5]],Pal.tc(ink))
			draw_line(Vector2(-12,2),Vector2(-2,12),Pal.tc(ink),3,true)
			draw_line(Vector2(-7,8),Vector2(-12,13),Pal.tc(ink),3,true)
		"seal":
			var rim:=PackedVector2Array()
			for i in 28:
				rim.append(Vector2.from_angle(TAU*i/28)*(13.5 if i%2 else 15.0))
			draw_colored_polygon(rim,Pal.tc(Color("#9e4438")))
			draw_arc(Vector2.ZERO,10,0,TAU,32,Pal.tc(Color("#a65430")),1.5,true)
			shape([[-5,4],[-5,0],[-1,-5],[0,-9],[2,-3],[4,-5],[6,0],[4,6],[-1,8]],Pal.tc(Color("#885120")))
		"book":
			shape([[-14,-10],[-4,-11],[0,-8],[4,-11],[14,-10],[13,10],[4,9],[0,12],[-4,9],[-13,10]],Pal.tc(ink))
			draw_line(Vector2(0,-7),Vector2(0,9),Pal.tc(Color("#f5f0e7")),2,true)
