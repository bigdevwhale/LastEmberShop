extends Control

# Stamped silhouettes and bookbinding details are drawn at interface resolution.
var motif := ""
var ink := Color("#e8bc78")

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func shape(points:Array,fill:Color,outline:=false) -> void:
	var polygon:=PackedVector2Array()
	for p in points: polygon.append(Vector2(p[0],p[1]))
	draw_colored_polygon(polygon,fill)
	if outline:
		polygon.append(polygon[0])
		draw_polyline(polygon,Color("#372c29"),1.8,true)

func _draw() -> void:
	if motif=="enamel":
		var bounds:=Rect2(Vector2.ZERO,size)
		draw_rect(bounds,Color("#102630"))
		draw_rect(bounds.grow(-2),Color("#8c6b40"),false,2)
		draw_rect(bounds.grow(-6),Color("#384f55"),false,1)
		for p in [Vector2(12,12),Vector2(size.x-12,12),size-Vector2(12,12),Vector2(12,size.y-12)]:
			draw_circle(p,4.2,Color("#40382a"),true,-1,true)
			draw_circle(p-Vector2(0,0.7),3.2,Color("#c79d64"),true,-1,true)
			draw_line(p-Vector2(1.7,-1.7),p+Vector2(1.7,-1.7),Color("#60452e"),1.1,true)
		return
	if motif=="bezel" or motif=="compass":
		var c:=size/2
		var r:=minf(c.x,c.y)-2
		if motif=="compass": draw_circle(c,r,Color("#193740"),true,-1,true)
		draw_arc(c,r-2,0,TAU,104,Color("#593f2b"),5,true)
		draw_arc(c,r-4,0,TAU,104,Color("#cfac70"),3.5,true)
		draw_arc(c,r-7,0,TAU,104,Color("#82623e"),2,true)
		draw_arc(c,r-2,PI,TAU*0.86,60,Color("#ffe6a5"),1.4,true)
		var count:=48 if motif=="bezel" else 16
		for i in count:
			var dir:=Vector2.from_angle(i*TAU/count)
			draw_line(c+dir*(r-8),c+dir*(r-8-(5 if i%4==0 else 2)),Color("#c0a472"),1,true)
		if motif=="compass":
			draw_set_transform(c,-0.45,Vector2.ONE*r/24)
			shape([[0,-17],[5,4],[0,2]],Color("#ffce78"))
			shape([[0,-17],[0,2],[-5,4]],Color("#ac7547"))
			shape([[-5,4],[0,2],[5,4],[0,15]],Color("#93abaf"))
			draw_circle(Vector2.ZERO,2,Color("#453327"),true,-1,true)
		return
	if motif=="hinge":
		var w:=size.x
		draw_rect(Rect2(Vector2.ZERO,size),Color("#4b382b"))
		draw_rect(Rect2(1,1,w-2,size.y*0.48),Color("#c69c61"))
		draw_line(Vector2(1,2),Vector2(w-1,2),Color("#efd6a0"),1,true)
		for f in [0.18,0.48,0.78]:
			draw_line(Vector2(w*f,0),Vector2(w*f,size.y),Color("#735539"),2,true)
		return
	if motif=="socket":
		var c:=size*0.5
		var r:=minf(c.x,c.y)-1
		draw_circle(c,r,Color("#412e24"),true,-1,true)
		draw_arc(c,r-2,PI,TAU,58,ink,3,true)
		draw_arc(c,r-2,0,PI,58,ink.darkened(0.39),3,true)
		draw_circle(c,r-4,Color("#101e26"),true,-1,true)
		for k in 16:
			var f:=k/16.0
			draw_circle(c+Vector2(0,-r*0.11*f),(r-7)*(1-f),Color("#1c3037").lerp(ink.darkened(0.57),f),true,-1,true)
		for i in 4:
			var stud:=c+Vector2.from_angle(PI/4+i*PI/2)*(r-5)
			draw_circle(stud,2,Color("#e3bc76"),true,-1,true)
		return
	if motif=="tag":
		var w:=size.x
		var h:=size.y
		var edge:=[[0,19],[15,5],[w*0.55,0],[w-5,5],[w,h-8],[w*0.66,h-4],[w*0.31,h],[4,h-6]]
		var shadow:=[]
		for p in edge: shadow.append([p[0]+2,p[1]+4])
		shape(shadow,Color("#121d1d"))
		shape(edge,Color("#edd5aa"))
		draw_circle(Vector2(20,31),7,Color("#a77d42"),true,-1,true)
		draw_circle(Vector2(20,31),3.7,Color("#3d342a"),true,-1,true)
		draw_polyline(PackedVector2Array([Vector2(20,31),Vector2(9,24),Vector2(-1,13),Vector2(-9,-7)]),Color("#b28b60"),2.6,true)
		return
	if motif=="trail":
		var path:=PackedVector2Array()
		for p in [[0.08,0.65],[0.20,0.4],[0.33,0.56],[0.48,0.27],[0.64,0.52],[0.79,0.31],[0.92,0.42]]:
			path.append(Vector2(p[0],p[1])*size)
		draw_polyline(path,Color("#4a3027"),8,true)
		draw_polyline(path,Color("#ecc377"),3,true)
		for p in path:
			draw_circle(p,6,Color("#4a3027"),true,-1,true)
			draw_circle(p,3.8,Color("#ffdd8f"),true,-1,true)
		return
	if motif=="page":
		var w:=size.x
		var h:=size.y
		var edge:=[[0,10],[w*0.24,5],[w*0.5,8],[w*0.78,1],[w,4],[w,h-8],[w*0.73,h-4],[w*0.45,h-7],[w*0.16,h],[0,h-4]]
		shape(edge,Color("#ebd2a6"))
		return
	draw_set_transform(size*0.5,0,size/32.0)
	match motif:
		"special_mark":
			draw_circle(Vector2.ZERO,14,Color("#16282d"),true,-1,true)
			draw_arc(Vector2.ZERO,13,0,TAU,32,ink,1.6,true)
			match int(get_meta("kind",0)):
				0: draw_line(Vector2(-8,0),Vector2(8,0),Color("#ffe6b4"),3,true)
				1: draw_circle(Vector2.ZERO,5,Color("#ff915c"),true,-1,true)
				2: shape([[0,-8],[6,0],[0,8],[-6,0]],Color("#a1e2de"))
		"heart":
			shape([[-1,-7],[-6,-12],[-12,-11],[-15,-6],[-14,0],[-8,7],[0,14],[9,6],[15,-2],[14,-8],[9,-12],[4,-11]],ink,true)
			draw_line(Vector2(-10,-5),Vector2(-6,-8),Color("#ffddae"),2.6,true)
		"shield":
			shape([[-13,-10],[0,-14],[13,-10],[12,2],[8,9],[0,15],[-9,8],[-12,2]],ink,true)
			shape([[0,-10],[9,-7],[8,2],[5,7],[0,10]],Color("#51888a"))
		"coin":
			draw_circle(Vector2.ZERO,13,Color("#79512e"),true,-1,true)
			draw_circle(Vector2(0,-1),11,ink,true,-1,true)
			draw_arc(Vector2(0,-1),8,0,TAU,24,Color("#a36d35"),1.5,true)
			shape([[0,-7],[4,-1],[0,5],[-4,-1]],Color("#a36d35"))
		"flame":
			shape([[-9,10],[-12,3],[-9,-5],[-6,-1],[-1,-15],[3,-9],[4,-5],[8,-10],[12,1],[11,8],[5,14],[-3,14]],ink)
			shape([[-4,9],[0,1],[2,5],[4,2],[6,9],[2,13],[-2,13]],Color("#fff0b8"))
		"strike":
			shape([[11,-14],[9,-5],[-4,8],[-7,5]],ink)
			draw_line(Vector2(-12,2),Vector2(-2,12),ink,3,true)
			draw_line(Vector2(-7,8),Vector2(-12,13),ink,3,true)
		"seal":
			var rim:=PackedVector2Array()
			for i in 28:
				rim.append(Vector2.from_angle(TAU*i/28)*(13.5 if i%2 else 15.0))
			draw_colored_polygon(rim,Color("#9f4438"))
			draw_arc(Vector2.ZERO,10,0,TAU,32,Color("#e48c65"),1.5,true)
			shape([[-5,4],[-5,0],[-1,-5],[0,-9],[2,-3],[4,-5],[6,0],[4,6],[-1,8]],Color("#eeb17b"))
		"book":
			shape([[-14,-10],[-4,-11],[0,-8],[4,-11],[14,-10],[13,10],[4,9],[0,12],[-4,9],[-13,10]],ink)
			draw_line(Vector2(0,-7),Vector2(0,9),Color("#47382c"),2,true)
