extends Control

const Pal=preload("res://game/palette.gd")

signal swap_requested(a: int,b: int)
signal tapped_cell(p: int)
const INK := Color("#dde6e9")
const BRASS := Color("#886220")
const PALE := Color("#39291f")
const ARENAS := [
	Color("#f5f1e7"),Color("#f6f1e9"),Color("#e6edef"),Color("#eceff2"),
	Color("#f6f2ea"),Color("#f7f3eb"),Color("#f6f2ea"),Color("#e9ecf0")
]
const COLORS := [Color("#ff744b"), Color("#b9c8cf"), Color("#8bc47c"), Color("#61bcd4"), Color("#f3cf55")]
const DARK := [Color("#9a3433"), Color("#5d6c74"), Color("#397554"), Color("#326d8a"), Color("#aa782c")]
var game
var displayed: Array = []
var selected := -1
var chosen_tool := false
var preview_tiles := []
var stage := {}
var fraction := 0.0
var anim_time := 0.2
var animating := false
var origin := Vector2.ZERO
var down := -1
var pulse := 0.0
var guide := []
var low_motion := false
var tile_size: float:
	get: return size.x/7.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(dt: float) -> void:
	pulse+=dt
	if animating:
		fraction=minf(1.0,fraction+dt/anim_time)
	queue_redraw()

func cell_at(v: Vector2) -> int:
	if not Rect2(Vector2.ZERO,size).has_point(v): return -1
	return clampi(floori(v.x/tile_size),0,6)+7*clampi(floori(v.y/tile_size),0,6)

func _gui_input(event: InputEvent) -> void:
	if animating: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			down=cell_at(event.position)
			origin=event.position
		elif down!=-1:
			var start:=down
			down=-1
			var d:Vector2=event.position-origin
			if not chosen_tool and d.length()>tile_size*0.24:
				var off:int=(1 if d.x>0 else -1) if absf(d.x)>absf(d.y) else (7 if d.y>0 else -7)
				var end:=start+off
				if end>=0 and end<49 and game.board.near(start,end):
					swap_requested.emit(start,end)
			elif chosen_tool:
				tapped_cell.emit(start)
			elif selected>=0 and game.board.near(start,selected):
				swap_requested.emit(selected,start)
			else:
				selected=-1 if selected==start else start
				tapped_cell.emit(start)
		accept_event()

func center(p:int) -> Vector2:
	return (Vector2(p%7,p/7)+Vector2(0.5,0.5))*tile_size

const TOKENS=preload("res://art/tokens.png")
const PAPER=preload("res://art/paper.png")

func gem(v:int,pos:Vector2,scale_factor:float=1.0) -> void:
	if scale_factor<=0.01 or v<0: return
	var id:=5 if v==25 else v%5
	var k:=0 if v==25 else v/5
	var scale_value:float=tile_size/70.0*scale_factor
	draw_set_transform(pos,0,Vector2.ONE*scale_value)
	var side:=Vector2(TOKENS.get_size())/Vector2(3,2)
	var src:=Rect2(Vector2(id%3,id/3)*side,side)
	var bounds:=Rect2(-32,-32,64,64)
	# a soft pencil shadow sits the tile on the page
	draw_set_transform(pos+Vector2(0,25)*scale_value,0,Vector2(1.0,0.32)*scale_value)
	draw_circle(Vector2.ZERO,22,Color(0.0,0.0,0.0,0.22) if Pal.dark else Color(0.3,0.22,0.15,0.13),true,-1,true)
	draw_set_transform(pos,0,Vector2.ONE*scale_value)
	var tint:=Color("#6f8790") if v==25 and game.s.tutorial==1 else Color.WHITE
	if v==25 and game.s.tutorial>1:
		draw_circle(Vector2.ZERO,27,Pal.tc(Color(0.651,0.438,0.189,0.19)),true,-1,true)
	draw_texture_rect_region(TOKENS,bounds,src,tint)
	if k:
		draw_arc(Vector2.ZERO,24,-2.62,2.62,40,Pal.tc(PALE),2.0,true)
		var badge:=Vector2(16,16)
		draw_circle(badge,10,Pal.tc(INK),true,-1,true)
		draw_arc(badge,9,0,TAU,20,Pal.tc(BRASS),1.3,true)
		if k==1 or k==2:
			var delta:=Vector2(6,0) if k==1 else Vector2(0,6)
			draw_line(badge-delta,badge+delta,Pal.tc(PALE),3,true)
		elif k==3:
			draw_circle(badge,4,Pal.tc(Color("#884220")),true,-1,true)
		else:
			draw_polyline(PackedVector2Array([badge+Vector2(0,-6),badge+Vector2(5,0),badge+Vector2(0,6),badge+Vector2(-5,0),badge+Vector2(0,-6)]),Pal.tc(Color("#28817b")),2,true)

func _draw() -> void:
	if not game or displayed.size()!=49: return
	var s:Dictionary=game.s
	var ts:=tile_size
	for i in 49:
		var r:=Rect2(center(i)-Vector2.ONE*ts/2+Vector2.ONE,Vector2.ONE*(ts-2))
		var col:Color=Pal.tc(ARENAS[game.district()])
		if i%2: col=col.lightened(0.08)
		var threatened:bool=game.rule_on(0) and not s.tutorial and absi(i/7-int(s.mark/7))<s.phase
		if threatened:
			# Rows the bell will strike glow red, and pulse when the strike is next.
			var heat:=0.5+0.5*sin(pulse*5.0) if s.get("intent",3)==1 and not low_motion else 0.35
			col=Pal.tc(Color("#f3e3da")).lerp(Pal.tc(Color("#e2a594")),heat)
		draw_rect(r,col)
		draw_line(r.position+Vector2(1,1),r.position+Vector2(r.size.x-1,1),col.lightened(0.16),1)
		if game.rule_on(3) and i in s.ice:
			draw_rect(r,Pal.tc(Color("#c3dde6")))
			draw_line(r.position+Vector2(5,5),r.get_center(),Pal.tc(Color("#5f93a6")),2,true)
		if i in s.get("vines",[]): draw_rect(r,Pal.tc(Color("#bfd6ad")))
		if i==selected or i in guide:
			draw_rect(r.grow(-1),Pal.tc(Color(0.91,0.78,0.56,0.55)))
			draw_rect(r.grow(-1),Pal.tc(BRASS),false,3)
		if i==s.get("mark",-1) and (game.rule_on(0) or game.rule_on(1)) and not s.tutorial:
			draw_rect(r.grow(-2),Pal.tc(Color("#884220")),false,2)
		if s.get("objective","")=="beacon":
			if s.progress<s.needed and i==s.beacons[s.progress]: draw_rect(r.grow(-2),Pal.tc(PALE),false,4)
	if game.rule_on(0) and not s.tutorial:
		# Bell markers on both edges of the threatened rows.
		for row in 7:
			if absi(row-int(s.mark/7))<s.phase:
				var y:=(row+0.5)*ts
				for side in [0,1]:
					var x:float=3.0 if side==0 else size.x-3.0
					var d:=1.0 if side==0 else -1.0
					draw_colored_polygon(PackedVector2Array([Vector2(x,y-9),Vector2(x+9*d,y),Vector2(x,y+9)]),Pal.tc(Color("#884f20")))
	draw_texture_rect(PAPER,Rect2(Vector2.ZERO,size),true,Color(0.86,0.9,1.0,0.3) if Pal.dark else Color(0.42,0.31,0.2,1.0))
	var tiles:Array=stage.get("tiles",displayed) if animating else displayed
	for i in 49:
		var value:int=tiles[i]
		var at:=center(i)
		var sc:=1.0
		if animating:
			match str(stage.type):
				"swap","back":
					if i in [stage.a,stage.b]:
						var other:int=stage.b if i==stage.a else stage.a
						var f:=sin(fraction*PI)*0.45 if stage.type=="back" else smoothstep(0,1,fraction)
						at=at.lerp(center(other),f)
				"match":
					if i in stage.hit: sc=1.0+sin(fraction*PI)*0.14-fraction*0.85
				"fall":
					var old:int=stage.origins.get(i,i)
					var from:=center(old) if old>=0 else at+([Vector2.UP,Vector2.RIGHT,Vector2.LEFT][stage.direction] as Vector2)*ts*0.8
					at=from.lerp(at,1.0-pow(1.0-fraction,2))
					if old==-1: sc=0.35+0.65*fraction
		elif preview_tiles.size()==49:
			value=preview_tiles[i]
		elif i==selected and not low_motion:
			# the chosen tile lifts off the page and breathes
			sc=1.1+0.03*sin(pulse*6.0)
		gem(value,at,sc)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if animating and stage.type=="match" and i in stage.hit and not low_motion:
			# a splash of the tile's own colour, then droplets flung outwards
			var paint:Color=COLORS[value%5] if value>=0 and value<25 else Pal.tc(BRASS)
			draw_circle(at,ts*(0.18+0.34*fraction),Color(paint,0.34*(1.0-fraction)),true,-1,true)
			draw_arc(at,ts*(0.2+0.36*fraction),0,TAU,24,Color(paint.darkened(0.25),0.5*(1.0-fraction)),1.6,true)
			for n in 5:
				var posn:=at+Vector2.from_angle(n*TAU/5+i)*(8.0+fraction*ts*0.5)
				draw_circle(posn,3.2*(1-fraction),Color(paint.darkened(0.15),0.9),true,-1,true)
		if animating and stage.type=="match" and i in stage.made:
			draw_arc(at,ts*0.43*fraction,0,TAU,28,Pal.tc(PALE),3,true)
		if not animating and i==s.get("mark",-1) and (game.rule_on(0) or game.rule_on(1)) and not s.tutorial:
			var p:=at+Vector2(ts*0.30,-ts*0.30)
			draw_circle(p,10,Pal.tc(Color("#f4efe5")),true,-1,true)
			if game.rule_on(0):
				draw_colored_polygon(PackedVector2Array([p+Vector2(-7,4),p+Vector2(-5,1),p+Vector2(-4,-5),p+Vector2(0,-8),p+Vector2(4,-5),p+Vector2(5,1),p+Vector2(7,4)]),Pal.tc(BRASS))
				draw_circle(p+Vector2(0,6),2,Pal.tc(BRASS))
				draw_polyline(PackedVector2Array([p+Vector2(1,-5),p+Vector2(-1,-1),p+Vector2(1,2)]),Pal.tc(INK),1.4,true)
			else:
				draw_polyline(PackedVector2Array([p+Vector2(-6,-4),p,p+Vector2(5,-6)]),Pal.tc(BRASS),2,true)
				draw_line(p,p+Vector2(0,7),Pal.tc(BRASS),2,true)
	if guide.size()==2:
		var a:=center(guide[0])
		var b:=center(guide[1])
		draw_circle(a.lerp(b,0.5),8,Pal.tc(INK),true,-1,true)
		draw_line(a.lerp(b,0.42),a.lerp(b,0.58),Pal.tc(BRASS),3,true)

func run_frame(frame:Dictionary,dt:float) -> void:
	stage=frame
	anim_time=dt
	fraction=0
	animating=true
	await get_tree().create_timer(dt).timeout
	if is_inside_tree():
		animating=false

