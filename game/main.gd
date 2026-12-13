extends Control

const Caravan = preload("res://game/caravan.gd")
const Road = preload("res://game/road.gd")
const Mara = preload("res://game/mara.gd")
const Guards = preload("res://game/road_guards.gd")
const Field = preload("res://game/playfield.gd")
const Hardware=preload("res://game/hardware.gd")
const ShopButton=preload("res://game/shop_button.gd")
const Pal=preload("res://game/palette.gd")
const NIGHT := Color("#ece2cc")
const DEEP := Color("#f5ecda")
const CREAM := Color("#2f241b")
const PAPER := Color("#4a3a2c")
const GOLD := Color("#8a4f1f")
const COPPER := Color("#a8432f")
const TEAL := Color("#d9e2da")
const MUTED := Color("#6b5a4a")
const INK_LINE := Color("#3a2c22")
var hp_before := -1
var armor_before := -1
var g := Caravan.new()
var canvas: Control
var H := 960.0
const Fonts=preload("res://game/fonts.gd")
var DISPLAY_FACE:Font=Fonts.display
var SIGN_FACE:Font=Fonts.sign
var TEXT_FACE:Font=Fonts.text
var overlay := ""
# the key of the first-visit note on screen, if one is open
var tip_open := ""
var rules_tab := 0
var rules_item := 0
var inspected_relic := -1
var rules_from := ""
var map_note:Label
var replay := -2
var journal_page := 0
var book_page := 0
var field
var busy := false
var tool_mode := false
var tool_target := -1
var tooltip: Label
var hint_box:Vector2
var tool_down := 0
var tool_long := false
var tool_generation := 0
var comic_down := Vector2.ZERO
var sound_player := AudioStreamPlayer.new()
# a quiet stove-and-wind loop under everything; it has its own switch in the pause menu
var ambience_player := AudioStreamPlayer.new()
var sounds := {}
var timer_label: Label
var bubble: Panel
var bubble_text: Label
var focus_active := true
var tap_guard := 0
var shop_tab := 0
var counter_shown := -1
var foe_portrait: Control
var foe_fill: Panel
var foe_track_w := 0.0
# where matched tiles fly to, by colour: the foe, armour, health, the tool and the purse
var fly_targets := {}
var atlas = preload("res://art/atlas.png")
var relic_atlas:Texture2D
var delivery_art:Texture2D
var atlas_b
var S:Dictionary:
	get: return g.s

func t(ru:String,en:String) -> String:
	return ru if S.lang==0 else en

func l(pair:Array) -> String:
	return str(pair[S.lang])

func _ready() -> void:
	get_tree().quit_on_go_back=false
	# detailed paintings are shown far smaller than they were painted; mipmaps keep them smooth
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ResourceLoader.exists("res://art/road.png"): atlas_b=load("res://art/road.png")
	relic_atlas=load("res://art/relics.webp")
	delivery_art=load("res://art/delivery.webp")
	g.restore()
	# the first launch follows the phone's light or dark setting
	if not S.get("theme_chosen",false): S.dark=DisplayServer.is_dark_mode()
	add_child(sound_player)
	add_child(ambience_player)
	if ResourceLoader.exists("res://art/ambience.wav") and DisplayServer.get_name()!="headless":
		ambience_player.stream=load("res://art/ambience.wav")
		ambience_player.volume_db=-21.0
	for cue in ["tap","match","charge","strike","win"]:
		if ResourceLoader.exists("res://art/"+cue+".wav"):
			sounds[cue]=load("res://art/"+cue+".wav")
	resized.connect(on_resize)
	render()

func on_resize() -> void:
	if not busy and not S.is_empty(): render.call_deferred()

func _exit_tree() -> void:
	ambience_player.stop()
	ambience_player.stream=null

func update_ambience() -> void:
	var wanted:bool=ambience_player.stream!=null and focus_active and not S.is_empty() and S.get("sound",true) and S.get("ambience",true)
	if wanted and not ambience_player.playing: ambience_player.play()
	elif not wanted and ambience_player.playing: ambience_player.stop()

func tone(key:String) -> void:
	if S.sound and sounds.has(key):
		sound_player.stream=sounds[key]
		sound_player.volume_db=-12.0
		sound_player.play()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		focus_active=false
		update_ambience()
		if not S.is_empty(): g.persist()
	elif what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		focus_active=true
		update_ambience()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and not S.is_empty():
		back()

func _input(event:InputEvent) -> void:
	if S.is_empty() or busy: return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		back()
		get_viewport().set_input_as_handled()
	if (S.screen=="comic" and overlay=="") or overlay=="read":
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				comic_down=event.position
			elif absf(event.position.x-comic_down.x)>45 and absf(event.position.y-comic_down.y)<90:
				page_move(1 if event.position.x<comic_down.x else -1)
				get_viewport().set_input_as_handled()

func back() -> void:
	if busy: return
	if tip_open!="" and overlay=="":
		close_tip()
		return
	if overlay=="rules": overlay=rules_from
	elif overlay=="read": overlay="journal"
	elif overlay=="journal": overlay="pause"
	elif overlay!="": overlay=""
	elif tool_mode:
		tool_mode=false
		tool_target=-1
	else: overlay="pause"
	render()

func _process(dt:float) -> void:
	if focus_active and S.has("time_log"):
		var section: int={"battle":0,"map":1,"victory":1,"defeat":1,"reward":2,"replace":2,"shop":2,"forge":2,"comic":3,"choice":3}.get(S.screen,-1)
		if overlay=="read" or overlay=="journal": section=3
		elif overlay!="": section=-1
		if section>=0: S.time_log[section]+=minf(dt,0.5)
	if focus_active and not busy and overlay=="" and S.get("screen","")=="battle" and S.timed:
		S.timer=maxf(0,S.timer-dt)
		if is_instance_valid(timer_label): timer_label.text=t("%d с","%d s") % ceili(S.timer)

func pos(n:Control,x:float,y:float,w:float,h:float) -> void:
	canvas.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)

func plate(x:float,y:float,w:float,h:float,col:Color,edge:=Color.TRANSPARENT,rad:=4,border:=1) -> Panel:
	var p:=Panel.new()
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",skin(col,edge,rad,border))
	pos(p,x,y,w,h)
	return p

func skin(col:Color,edge:Color,rad:int,border:int) -> StyleBoxFlat:
	var st:=StyleBoxFlat.new()
	st.bg_color=Pal.tc(col)
	st.border_color=Pal.tc(edge)
	st.set_border_width_all(border)
	st.set_corner_radius_all(rad)
	st.content_margin_left=8
	st.content_margin_right=8
	return st

func label(value:String,x:float,y:float,w:float,h:float,sz:int,col:=CREAM,title:=false,align:=HORIZONTAL_ALIGNMENT_LEFT,face:Font=null) -> Label:
	var n:=Label.new()
	n.size=Vector2(w,h)
	n.text=value
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var chosen:Font=face if face else (DISPLAY_FACE if title else TEXT_FACE)
	n.add_theme_font_override("font",chosen)
	# each face is set at its own scale so the pairs read at the same size
	if chosen==DISPLAY_FACE or chosen==SIGN_FACE: sz=roundi(sz*Fonts.scale)
	elif chosen==TEXT_FACE: sz=roundi(sz*Fonts.text_scale)
	n.add_theme_font_size_override("font_size",sz)
	n.add_theme_color_override("font_color",Pal.tc(col))
	# Literata has a tall line box; wrapped body text is set a little tighter
	n.add_theme_constant_override("line_spacing",-4 if chosen==TEXT_FACE else 0)
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	n.horizontal_alignment=align
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	pos(n,x,y,w,h)
	fit_copy(n,Vector2(w,h),sz)
	return n

func fit_copy(n:Label,box:Vector2,point_size:int) -> void:
	n.add_theme_font_size_override("font_size",point_size)
	while point_size>15 and n.get_minimum_size().y>box.y:
		point_size-=1
		n.add_theme_font_size_override("font_size",point_size)
	n.size=box

func button(value:String,x:float,y:float,w:float,h:float,action:Callable,primary:=false,sz:=21) -> Button:
	var n:=ShopButton.new()
	n.brass=primary
	n.movement=S.fx
	n.text=value
	n.focus_mode=Control.FOCUS_NONE
	n.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	n.add_theme_font_override("font",SIGN_FACE)
	n.add_theme_font_size_override("font_size",roundi(sz*Fonts.button_scale))
	# paper cards outlined in ink; the main action gets an ochre watercolour wash
	var bg:=Color("#e8c690") if primary else Color("#f8f1e3")
	var fg:=CREAM
	for key in ["normal","hover","pressed"]:
		var col:=bg if key=="normal" else bg.lightened(0.12) if key=="hover" else bg.darkened(0.08)
		var st:=skin(col,INK_LINE,mini(9,int(h/5)),2)
		st.corner_detail=4
		st.shadow_color=Color(0.23,0.17,0.12,0.18)
		st.shadow_size=0
		st.shadow_offset=Vector2(2,3 if key!="pressed" else 1)
		st.content_margin_top=2
		n.add_theme_stylebox_override(key,st)
		n.add_theme_color_override("font_"+("color" if key=="normal" else key+"_color"),Pal.tc(fg))
	n.pressed.connect(func():
		if Time.get_ticks_msec()<tap_guard or busy: return
		tone("tap")
		action.call())
	pos(n,x,y,w,h)
	return n

func stamp(kind:String,x:float,y:float,w:float,h:float,col:=GOLD) -> Control:
	var mark:=Hardware.new()
	mark.motif=kind
	mark.ink=col
	pos(mark,x,y,w,h)
	return mark

func wash(x:float,y:float,w:float,h:float,colors:PackedColorArray,vertical:=true) -> void:
	var gradient:=Gradient.new()
	var themed:=PackedColorArray()
	for c in colors: themed.append(Pal.tc(c))
	gradient.colors=themed
	var texture:=GradientTexture2D.new()
	texture.gradient=gradient
	texture.fill_from=Vector2.ZERO
	texture.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	var rect:=TextureRect.new()
	rect.texture=texture
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pos(rect,x,y,w,h)

func quiet_button(words:String,x:float,y:float,w:float,h:float,action:Callable) -> Button:
	var n:=button(words,x,y,w,h,action,false,18)
	n.flat=true
	for state in ["normal","hover","pressed"]:
		n.add_theme_stylebox_override(state,skin(Color(0.04,0.08,0.09,0.76 if state=="normal" else 0.95),Color("#a08c5f"),4,1))
	return n

func art(index:int,x:float,y:float,w:float,h:float,framed:=true) -> TextureRect:
	if framed: plate(x-3,y-3,w+6,h+6,DEEP,GOLD,4,1)
	var im:=TextureRect.new()
	var source:Texture2D=atlas if index<16 or not atlas_b else atlas_b
	var id:=index%16
	var columns:=4
	var rows:=4
	if index>=Guards.ART_START:
		source=preload("res://art/road_guards.webp")
		id=index-Guards.ART_START
		rows=2
	elif index>=32:
		source=relic_atlas
		id=index-32
		rows=2
	elif index==12 or index==24 or index==25:
		source=delivery_art if index==12 else (preload("res://art/ending_shared.webp") if index==24 else preload("res://art/ending_hearth.webp"))
		id=0
		columns=1
		rows=1
	var aw:=source.get_width()/float(columns)
	var ah:=source.get_height()/float(rows)
	var a:=AtlasTexture.new()
	a.atlas=source
	a.region=Rect2(floorf((id%columns)*aw)+2,floorf((id/columns)*ah)+2,floorf(aw)-4,floorf(ah)-4)
	a.filter_clip=true
	im.texture=a
	im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	im.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	im.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pos(im,x,y,w,h)
	return im

func header(where:String,numeral:String="",pause:=true) -> void:
	plate(18,20,504,51,DEEP,Color("#748b7f"),5)
	label(where,32,22,360,46,19,GOLD)
	if numeral!="": label(numeral,373,22,130,46,20,CREAM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if pause: button("Ⅱ",462,19,60,54,func(): overlay="pause";render(),false,23)

func room(index:int,name:String,location:String,bottom:float,emblem:String,can_pause:=true) -> void:
	art(index,10,8,520,bottom-18,false)
	wash(0,0,540,124,[Color(0.848,0.891,0.899,0.86),Color(0.848,0.891,0.899,0)])
	wash(0,bottom-119,540,119,[Color(0.848,0.891,0.899,0),Color(0.848,0.891,0.899,0.96)])
	plate(16,16,365,43,Color("#e0e7eb"),Color("#967241"),12)
	stamp(emblem,27,24,24,25)
	label(location,60,17,309,41,17,Color("#3f2e22"))
	if can_pause: button("Ⅱ",462,13,60,52,func():overlay="pause";render(),false,22)
	var font_size:=38
	while font_size>25 and DISPLAY_FACE.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(font_size*Fonts.scale)).x>486:
		font_size-=1
	label(name,25,bottom-69,490,62,font_size,CREAM,true)
	plate(7,bottom-9,526,4,Color("#a88257"))
	for x in [45,415]: stamp("hinge",x,bottom-13,78,11)
	if S.fx and index in [1,12,24,25,26]: fireflies(Rect2(27,65,475,maxf(30,bottom-145)))

func token(id:int,x:float,y:float,side:float) -> TextureRect:
	var sheet:=preload("res://art/tokens.png")
	var a:=AtlasTexture.new()
	a.atlas=sheet
	var cell_size:=Vector2(sheet.get_size())/Vector2(3,2)
	a.region=Rect2(Vector2(id%3,id/3)*cell_size,cell_size)
	var image:=TextureRect.new()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.texture=a
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pos(image,x,y,side,side)
	return image

func title_block(title:String,sub:String="") -> void:
	label(title,24,80,492,78,38,CREAM,true)
	if sub!="": label(sub,26,155,490,50,21,MUTED)

func backdrop() -> void:
	stamp("enamel",0,0,540,H)

func render() -> void:
	if not is_inside_tree() or S.is_empty(): return
	if is_instance_valid(canvas):
		remove_child(canvas)
		canvas.queue_free()
	Pal.dark=S.get("dark",false)
	update_ambience()
	field=null
	foe_portrait=null
	foe_fill=null
	tooltip=null
	bubble=null
	bubble_text=null
	timer_label=null
	tip_open=""
	canvas=Control.new()
	add_child(canvas)
	var sc:=minf(size.x/540.0,size.y/960.0)
	sc=maxf(sc,0.1)
	H=clampf(size.y/sc,960,1310)
	canvas.scale=Vector2.ONE*sc
	canvas.position=(size-Vector2(540,H)*sc)*0.5
	canvas.size=Vector2(540,H)
	backdrop()
	if overlay=="rules":
		show_rules()
		return
	if overlay=="pause":
		pause_screen()
		return
	if overlay=="journal":
		journal()
		return
	if overlay=="colophon":
		colophon()
		return
	if overlay=="read":
		comic(replay,book_page,true)
		return
	match str(S.screen):
		"comic": comic(S.comic,S.page,false)
		"battle": battle_view()
		"map": atlas_screen()
		"reward","replace": rewards()
		"forge": supplies()
		"victory","defeat": result_screen()
		"shop": workshop()
		"choice","credits": finale()
	first_visit_tip()

# A short note the first time Mara reaches the road atlas, the forge, the workshop and the relic drawer:
# what coins, wax and relics are for, and where each is spent.
func first_visit_tip() -> void:
	var key:String={"map":"map","forge":"forge","shop":"shop","reward":"reward"}.get(str(S.screen),"")
	if key=="" or key in S.get("tips",[]): return
	var heading:=""
	var lines:=[]
	match key:
		"map":
			heading=t("Монеты и воск","Coins and wax")
			lines=[["coin",t("Монеты дают шестерни в бою. Их тратят в кузнице по дороге и у прилавка в конце маршрута. В новый забег монеты не переходят.","Gears in a fight give coins. Spend them at the forge on the road and at the counter when a route ends. Coins don’t carry into a new run.")],
				["seal",t("Воск дают за каждую победу. Он остаётся навсегда: в мастерской на него чинят инструменты и покупают улучшения.","Every victory earns wax. It is yours to keep: in the workshop it mends tools and buys upgrades.")],
				["heart",t("Здоровье переходит из боя в бой. Лечат листья, привал и аптечка в кузнице.","Health carries from fight to fight. Leaves, a rest stop and the forge’s medicine restore it.")]]
		"forge":
			heading=t("Кузница","The forge")
			lines=[["coin",t("Здесь монеты превращаются в подготовку к следующему бою: заряд для инструмента, броню или лечение.","Here coins become help for the next fight: charge for the tool, armour or healing.")],
				["seal",t("Можно уехать без покупки. Тогда монеты пригодятся у прилавка в мастерской.","You can leave without buying. Then save the coins for the workshop counter.")]]
		"shop":
			heading=t("Мастерская","The workshop")
			lines=[["seal",t("Воск тратится здесь. «Инструменты»: ремонт открывает новый инструмент для боя.","Wax is spent here. Tools: each repair opens a new tool for fights.")],
				["heart",t("«Улучшения» остаются навсегда: больше здоровья, монет и заряда в начале забега.","Upgrades last forever: more health, coins and charge at the start of every run.")],
				["coin",t("«Прилавок» появляется после маршрута: там монеты меняют на воск и припасы.","The counter opens after a route: trade coins there for wax and supplies.")]]
		"reward":
			heading=t("Реликвии","Relics")
			lines=[["seal",t("Реликвия меняет правила боя. Нажми на вещь в ряду, чтобы прочитать, что она делает, и возьми одну.","A relic changes the rules of a fight. Tap an item in the row to read what it does, then take one.")],
				["book",t("Реликвии едут с Марой до конца забега. С новым забегом сумка пустеет.","Relics stay with Mara until the run ends. A new run starts with an empty bag.")],
				["flame",t("Мест в сумке: %d. Когда она полна, новую вещь можно взять только вместо старой.","The bag holds %d. Once it is full, a new relic can only replace an old one.")%g.max_relics()]]
	tip_open=key
	var shade:=plate(0,0,540,H,Color(0.12,0.09,0.06,0.5))
	shade.mouse_filter=Control.MOUSE_FILTER_STOP
	var card_h:=150.0+lines.size()*98
	var y:=H-card_h-24
	plate(18,y,504,card_h,Color("#f8f1e3"),INK_LINE,12,2)
	label(heading,40,y+14,460,50,28,CREAM,true)
	var ly:=y+70
	for line in lines:
		stamp(line[0],40,ly+24,34,34,Color("#a64530") if line[0]=="heart" else GOLD)
		label(line[1],90,ly,410,92,19,Color("#3c2c20"))
		ly+=98
	button(t("Понятно","Got it"),40,y+card_h-74,460,58,close_tip,true)

func close_tip() -> void:
	if tip_open=="": return
	if not S.has("tips"): S.tips=[]
	if tip_open not in S.tips: S.tips.append(tip_open)
	tip_open=""
	g.persist()
	render()

func language() -> void:
	S.lang=1-S.lang
	g.persist()
	render()

func comic_frames(id:int) -> Array:
	if id==Mara.PROFILE or Mara.is_stop(id): return Mara.frames(id,S)
	if id==-1: return Road.INTRO
	if id==Mara.EPILOGUE: return [[24+int(S.ending),Road.ENDINGS[S.ending][0],Road.ENDINGS[S.ending][1]]]+Road.ENDING_MORE[S.ending]
	if Mara.is_arrival(id): return Road.ARRIVALS[id-Mara.ARRIVAL]
	var a:Array=Road.LETTERS[id]
	return [[4+id,a[0][0],a[0][1]],[27,a[1][0],a[1][1]]]

func comic(id:int,page:int,reading:bool) -> void:
	var frames:=comic_frames(id)
	var f:Array=frames[page]
	var first:=id==-1 and page==0
	var paper_y:=H-268.0
	if id==-1 and f[0] is String:
		scene_picture(intro_picture(f[0]),0,0,540,paper_y+26)
	elif id==Mara.PROFILE or Mara.is_stop(id):
		wash(10,9,520,paper_y+16,[Color("#e4e9ed"),Color("#f6f1e9"),Color("#dfe6e9")])
		var side:=minf(516,paper_y-156)
		var top:=137+(paper_y-137-side)*0.45
		art(f[0],(540-side)/2,top,side,side)
		for x in [46,425]: stamp("hinge",x,top+side-2,69,9)
	else:
		art(f[0],0,0,540,paper_y+26,false)
	wash(0,0,540,190,[Color(0.85,0.883,0.9,0.89),Color(0.85,0.883,0.9,0)])
	var chapter:=t("Пролог","Prologue") if id==-1 else (t("Эпилог","Epilogue") if id==Mara.EPILOGUE else t("В дороге","On the road"))
	plate(20,21,206,44,Color("#f4eee3"),Color("#a88d57"),5)
	stamp("flame",30,29,25,26)
	label(chapter+"   %d/%d"%[page+1,frames.size()],62,22,157,42,18,CREAM)
	quiet_button("Русский / English",324,20,196,48,language)
	var title:=t("Лавка\nпоследнего огня","The Last\nEmber Shop") if first else (l(Road.TOWNS[mini(id,7)]) if id>=0 and id<8 else t("После рассвета","After daybreak"))
	if id==Mara.PROFILE or Mara.is_stop(id): title=Mara.title(id,S.lang)
	if Mara.is_arrival(id): title=l(Road.TOWNS[id-Mara.ARRIVAL])
	if id==-1 and not first:
		title=["",t("Мара и Ян","Mara and Jan"),t("Последние угли","The last embers"),l(Road.TOWNS[7]),t("Стражи у ворот","Guards at the gates"),t("Мара","Mara"),t("За закрытыми воротами","Behind the gate"),t("Детский фонарь","The child’s lantern")][page]
	var heading:=label(title,28,76,487,145 if first else 82,48 if first else 35,Color("#37281e"),true)
	heading.add_theme_color_override("font_outline_color",Pal.tc(Color("#f3ead9")))
	heading.add_theme_constant_override("outline_size",14 if first else 10)
	if S.fx: fireflies(Rect2(24,paper_y*0.56,490,paper_y*0.38))
	stamp("page",0,paper_y-3,540,151)
	label(str(f[1+S.lang]),28,paper_y+7,484,129,24,CREAM)
	for i in frames.size():
		plate(29+i*30,H-111,23,4,GOLD if i<=page else TEAL,Color.TRANSPARENT,2)
	var choosing:bool=not reading and id in [Mara.FERRY,Mara.MAIL] and page==frames.size()-1
	if not choosing: quiet_button(t("Пропустить","Skip"),370,H-132,148,46,func():end_comic(reading))
	if choosing:
		var answers:=[t("Починить лампу · 4 брони в следующем бою","Mend the lamp · 4 armour next battle"),t("Провести паром · 5 монет","Steer the ferry · 5 coins")]
		if id==Mara.MAIL: answers=[t("Послать сестре сухие фитили","Send the nurse a tin of dry wicks"),t("Попросить Яна подменить сестру","Ask Jan to take the night shift")]
		for i in 2:
			button(answers[i],22,H-130+i*64,496,58,func():g.advance_comic(i);render(),true,20)
		return
	var next:=t("Дальше","Next") if page<frames.size()-1 else t("Закрыть письмо","Close letter")
	if id==-1:
		var lines:=[t("Дальше","Next"),t("Дальше","Next"),t("Дальше","Next"),t("Дальше","Next"),t("Подъехать к воротам","Approach the gate"),t("Постучать","Knock on the gate"),t("Присмотреться","Look closer"),t("Зажечь фонарь","Light the lantern") if not reading else t("Закрыть журнал","Close journal")]
		next=lines[page]
	elif page==frames.size()-1 and not reading and Mara.is_arrival(id):
		next=t("В путь","Set off")
	elif page==frames.size()-1 and not reading and id==Mara.EPILOGUE:
		next=t("Последняя страница","The last page")
	elif page==frames.size()-1 and not reading and Mara.is_stop(id):
		next=t("К развилке","Choose a road") if S.story_return=="map" else t("Вернуться в лавку","Return to the shop")
	elif page==frames.size()-1 and reading:
		next=t("В журнал","Back to journal")
	if page>0: button("‹",22,H-79,68,58,func():page_move(-1),false,31)
	var bx:=103 if page>0 else 22
	button(next+"   ›",bx,H-79,518-bx,58,func():page_move(1),true,23)

# Prologue paintings: the arrival at night, the three gate panels and the paintings in art/prologue_*.
func intro_picture(key:String) -> Texture2D:
	if key=="night": return preload("res://art/night_arrival.webp")
	if key.begins_with("gate"):
		var strip:=preload("res://art/gate_triptych.webp")
		var frame:=AtlasTexture.new()
		frame.atlas=strip
		var width:=strip.get_width()/3.0
		frame.region=Rect2(roundf(int(key.trim_prefix("gate"))*width)+2,0,floorf(width)-4,strip.get_height())
		frame.filter_clip=true
		return frame
	return load("res://art/"+key+".webp")

func end_comic(reading:bool) -> void:
	if reading: overlay="journal"
	else: g.advance_comic()
	render()

func page_move(direction:int) -> void:
	var reading:=overlay=="read"
	var id:int=replay if reading else S.comic
	var p:int=book_page if reading else S.page
	var n:=comic_frames(id).size()
	if p+direction>=n:
		if not reading and id in [Mara.FERRY,Mara.MAIL]: return
		end_comic(reading)
		return
	p=clampi(p+direction,0,n-1)
	if reading: book_page=p
	else:
		S.page=p
		g.persist()
	render()

func goal_text() -> String:
	if S.tutorial:
		return [t("Собери угли у фонаря, чтобы зажечь фитиль.","Light the child’s lantern. Slide a coal."),t("Поставь три щита в ряд.","Match the shields to protect Mara."),t("Собери три капли для щипцов.","Match drops to charge the tongs.")][S.tutorial-1]
	match str(S.objective):
		"lantern": return t("Доведи фонарь до нижнего ряда","Bring the lantern to the bottom")
		"ice": return t("Расколи оставшийся лёд (%d)","Break the remaining ice (%d)")%S.ice.size()+boss_goal()
		"beacon": return t("Зажги маяки","Light the wicks")+" · %d/%d"%[S.progress,S.needed]+boss_goal()
		"cargo": return t("Пройди с почтой · ремней %d/%d","Get the mail through · straps %d/%d")%[S.cargo,S.get("straps",3)]
		"survive": return t("Переживи удары","Survive strikes")+" · %d/%d"%[mini(S.hits,S.needed),S.needed]+boss_goal()
		_: return fight_goal()

func fight_goal() -> String:
	if S.chief and S.rule==0: return t("Утихомирь Колокольщика","Silence the Bell Keeper")
	if S.route==0 and S.step==1: return t("Пройди мимо стража к пекарне","Get past the watchman to the bakery")
	return t("Одолей стража, чтобы проехать","Defeat the guard to pass")

func boss_goal() -> String:
	return t("   ·   Победи стража","   ·   Defeat the guard") if S.chief else ""

func turn_phrase(n:int) -> String:
	if S.lang==1: return "Next turn" if n==1 else "In %d turns"%n
	var suffix:="ходов"
	if n%10==1 and n%100!=11: suffix="ход"
	elif n%10 in [2,3,4] and n%100 not in [12,13,14]: suffix="хода"
	return "Через %d %s"%[n,suffix]

func foe_name(guard:int,chief:bool) -> String:
	if guard>=0: return l(Guards.NAMES[guard])
	return l(Road.BOSSES[g.district()] if chief else Road.SCOUTS[g.district()])

func foe_art(guard:int,chief:bool) -> int:
	if guard>=0: return Guards.ART_START+guard
	return (4 if chief else 16)+g.district()

func intent_text() -> String:
	if S.tutorial: return t("За воротами ждут.","Someone is waiting.")
	if S.guard>=0:
		if not S.countered: return l(Guards.INTENTS[S.guard])
		if S.guard in [Guards.ROOK,Guards.OWL,Guards.LYNX]: return l(Guards.COUNTERS[S.guard])
		return t("Обычный удар","Plain strike")
	match int(S.rule):
		-1: return t("Прямой удар","A plain blow")
		0:
			var row:=int(S.mark/7)
			if S.phase==2: return t("Удар по рядам %d–%d","Strike on rows %d–%d")%[maxi(1,row),mini(7,row+2)]
			var ordinal:String=["первому","второму","третьему","четвёртому","пятому","шестому","седьмому"][row]
			return "Удар по %s ряду"%ordinal if S.lang==0 else "Strike on row %d"%(row+1)
		1: return t("Лоза тянется к лавке","The vine creeps closer")
		2: return t("Прилив  ","Tide  ")+["↓","←","→"][S.gravity]
		3: return t("Ледяное перо","Ice quill") if S.phase==1 else t("Цапля наморозит лёд","The heron brings frost")
		4: return t("Проверка груза","Cargo inspection") if S.phase==1 else t("Двойная пошлина","Double toll")
		5: return t("Фитиль вспыхнет","The wick will flare")
		6: return t("Бой барабана","Drumbeat")
		_: return t("Печать · ","Seal · ")+l(Road.COLORS[S.seal])+(" + "+l(Road.COLORS[(S.seal+1)%5]) if S.phase==2 else "")

func battle_view() -> void:
	var d:=g.district()
	var tut:bool=S.tutorial>0
	var by:float=192+(H-960)*0.55
	var top:=by+62
	var id:int=(3 if S.tutorial==1 else 30) if tut else foe_art(S.guard,S.chief)
	var pw:=minf(300,by+9)
	fly_targets={0:Vector2(pw*0.5,by*0.55)}
	plate(0,0,540,by,Color("#dde6e9"))
	foe_portrait=art(id,0,0,pw,by,false)
	foe_portrait.pivot_offset=Vector2(pw*0.5,by*0.8)
	if not tut and S.intent==1 and S.fx:
		# The foe winds up before its strike.
		var windup:=foe_portrait.create_tween().set_loops()
		windup.tween_property(foe_portrait,"scale",Vector2.ONE*1.045,0.5).set_trans(Tween.TRANS_SINE)
		windup.parallel().tween_property(foe_portrait,"modulate",Color("#ffc6b0"),0.5)
		windup.tween_property(foe_portrait,"scale",Vector2.ONE,0.55).set_trans(Tween.TRANS_SINE)
		windup.parallel().tween_property(foe_portrait,"modulate",Color.WHITE,0.55)
	wash(pw-58,0,62,by,[Color(0.868,0.9,0.912,0),Color("#dde6e9")],false)
	wash(0,0,540,54,[Color(0.85,0.887,0.9,0.88),Color(0.85,0.887,0.9,0)])
	label(l(Road.TOWNS[d]),19,7,386,36,21,Color("#3b2b20"),true)
	button("Ⅱ",466,8,56,48,func(): overlay="pause";render(),false,22)
	var tx:=pw+1
	var tw:=524-tx
	# on a tall screen the card under the name is deeper, and long words wrap instead of shrinking
	var roomy:bool=by>=250
	var card_h:=98.0 if roomy else 70.0
	var attack_y:=by-card_h-9
	var name:=t("Детский фонарь","The child’s lantern") if tut else foe_name(S.guard,S.chief)
	var name_size:=35
	var longest:=name
	if roomy:
		longest=""
		for word in name.split(" "):
			if word.length()>longest.length(): longest=word
	while name_size>18 and DISPLAY_FACE.get_string_size(longest,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(name_size*Fonts.scale)).x>tw-4:
		name_size-=1
	label(name,tx,42 if not roomy else 50,tw-4,attack_y-(77 if not roomy else 90),name_size,CREAM,true)
	if not tut:
		var ratio:=clampf(float(S.enemy)/S.max_enemy,0,1)
		plate(tx,attack_y-11,tw,8,Color("#f5efe5"))
		foe_track_w=tw
		foe_fill=plate(tx,attack_y-11,maxf(0,tw*ratio),8,Color("#a64b30"))
		var phase:=("   ·   "+t("Фаза ","Phase ")+str(S.phase)) if S.chief else ""
		label("%d / %d"%[maxi(0,S.enemy),S.max_enemy]+phase,tx,attack_y-36,tw,25,19,Color("#423023"),false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)
	else:
		label(t("Первые шаги","First steps")+"   %d/3"%S.tutorial,tx,attack_y-37,tw,28,18,GOLD)
	var damage:=g.forecast_damage()
	var warning:=Color("#e3bab5") if S.intent==1 and not tut else Color("#f5f0e7")
	var heavy:bool=not tut and g.heavy_next()
	plate(tx-7,attack_y,tw+7,card_h,warning,Color("#a8432f") if heavy else Color("#a67959"),6,2 if heavy else 1)
	if tut: stamp("flame",tx+1,attack_y+17,28,30,Color("#885720"))
	if tut:
		var lines:=[t("Нужна искра","A spark will do"),t("Фитиль горит!","It’s burning!"),t("Капли для щипцов","Drops for the tongs")]
		label(lines[S.tutorial-1],tx+38,attack_y+2,tw-45,card_h-6,22,CREAM,true)
	else:
		var intent:=t("Пробный замах","A practice swing") if S.practice and S.hits==0 else intent_text()
		var intent_size:=23
		while not roomy and intent_size>15 and SIGN_FACE.get_string_size(intent,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(intent_size*Fonts.scale)).x>tw-(91 if heavy else 73): intent_size-=1
		# the word "heavy" needs a wider column than the word "damage"
		var col:=84.0 if heavy else 70.0
		label(intent,tx+5,attack_y+3,tw-col-7,card_h-37,intent_size,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)
		plate(tx+tw-col,attack_y+10,1,card_h-21,Color("#9e7e61"))
		var dy:=(card_h-70)*0.5
		var mid:=tx+tw-col*0.5
		stamp("strike",mid-27,attack_y+10+dy,21,22,COPPER if heavy else Color("#885720"))
		label(str(damage),mid-5,attack_y+2+dy,33,36,26,COPPER if heavy else CREAM,false,HORIZONTAL_ALIGNMENT_CENTER,SIGN_FACE)
		label(t("Тяжёлый","Heavy") if heavy else t("Урон","Damage"),tx+tw-col+2,attack_y+36+dy,col-5,25,15,COPPER if heavy else Color("#402f23"),false,HORIZONTAL_ALIGNMENT_CENTER)
		var threat:=t("Бьёт после хода","Strikes next turn") if S.intent==1 else turn_phrase(S.intent)
		var threat_size:=19
		while threat_size>13 and SIGN_FACE.get_string_size(threat,HORIZONTAL_ALIGNMENT_LEFT,-1,threat_size).x>tw-col-12: threat_size-=1
		var warning_label:=label(threat,tx+6,attack_y+card_h-35,tw-col-8,30,threat_size,Color("#3f2e22"),false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)
		if S.intent==1 and S.fx:
			var pulse:=warning_label.create_tween().set_loops()
			pulse.tween_property(warning_label,"modulate",Color("#ffb286"),0.55)
			pulse.tween_property(warning_label,"modulate",Color.WHITE,0.65)
	plate(0,by,540,56,Color("#f5f0e7"),Color("#ab8654"),2)
	var has_order:bool=not S.orders.is_empty()
	stamp("flame",19,by+14,25,27)
	label(goal_text(),54,by+2,395 if S.timed else 460,27 if has_order else 52,19 if has_order else 21,Color("#3a2b1f"),false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)
	if has_order:
		label(t("Заказ","Order"),54,by+27,62,26,17,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)
		for i in S.orders.size():
			var piece:=token(S.orders[i],118+i*30,by+26,27)
			if i<S.orders_done: piece.modulate=Color("#829087")
			elif i>S.orders_done: piece.modulate=Color(1,1,1,0.4)
			if i==S.orders_done: plate(120+i*30,by+52,23,2,GOLD)
		var payout_x:float=126+S.orders.size()*30
		var payout:=t("→ талон в кузницу","→ forge voucher") if S.orders_done<S.orders.size() else t("✓ Талон за победу","✓ Voucher on victory")
		label(payout,payout_x,by+27,(450 if S.timed else 519)-payout_x,26,17,GOLD,false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)
		var order_tip:=Button.new()
		order_tip.flat=true
		order_tip.focus_mode=Control.FOCUS_NONE
		order_tip.accessibility_name=t("Как выполнить заказ кузнеца","How to fill the smith’s order")
		for state in ["normal","hover","pressed"]: order_tip.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		pos(order_tip,16,by,433 if S.timed else 508,56)
		order_tip.pressed.connect(func():
			if not busy: hint(t("Собирай тройки по порядку. За готовый заказ кузнец даст одну вещь даром.","Match the colours in order. Finish the order and win a free item at the forge.")))
	if S.timed:
		timer_label=label(t("%d с","%d s")%ceili(S.timer),457,by+1,62,54,17,CREAM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	plate(15,top-5,510,510,Color("#f6f2ea"),GOLD,6,2)
	field=Field.new()
	field.game=g
	field.displayed=g.board.tiles.duplicate()
	field.chosen_tool=tool_mode
	field.selected=tool_target
	field.low_motion=not S.fx
	if tut: field.guide=S.lesson_path[S.tutorial-1]
	if tool_target>=0 and tool_mode:
		var preview:=g.preview(tool_target)
		field.preview_tiles=preview.get("tiles",[])
	field.swap_requested.connect(attempt_swap)
	field.tapped_cell.connect(tile_tap)
	pos(field,20,top,500,500)
	var foot:=top+511
	plate(14,foot,512,76,Color("#f4efe4"),Color("#988967"),7,2)
	art(0,20,foot+5,64,65,false)
	stamp("heart",95,foot+9,24,24,Color("#a64330"))
	label(t("Мара","Mara"),125,foot+3,75,31,20,CREAM,true)
	label("%d / %d"%[S.hp,g.max_hp()],186,foot+4,70,31,19,CREAM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var ember_lit:bool=S.get("ember",false)
	var ember:=stamp("flame",262,foot+8,20,23,COPPER if ember_lit else Color("#cdc3b0"))
	if ember_lit and S.fx and not tut:
		ember.pivot_offset=Vector2(10,20)
		var glow:=ember.create_tween().set_loops()
		glow.tween_property(ember,"scale",Vector2(1.12,1.18),0.9).set_trans(Tween.TRANS_SINE)
		glow.tween_property(ember,"scale",Vector2.ONE,0.9).set_trans(Tween.TRANS_SINE)
	fly_targets[1]=Vector2(324,foot+38)
	fly_targets[2]=Vector2(107,foot+21)
	fly_targets[3]=Vector2(48,H-42)
	fly_targets[4]=Vector2(446,foot+35)
	var bar_x:=98.0
	var bar_w:=183.0
	plate(bar_x,foot+40,bar_w,16,Color("#f5f0e6"),Color("#a2745d"),3)
	var fill:=plate(bar_x+2,foot+42,maxf(1,(bar_w-4)*S.hp/g.max_hp()),12,Color("#a64630"))
	if hp_before>=0 and hp_before!=S.hp and S.fx:
		var target:=fill.size.x
		fill.size.x=maxf(1,(bar_w-4)*hp_before/g.max_hp())
		fill.create_tween().tween_property(fill,"size:x",target,0.36).set_trans(Tween.TRANS_SINE)
	if not tut and S.intent==1 and damage>S.armor:
		var exposed:=mini(S.hp,damage-S.armor)
		var start:float=bar_x+2+(bar_w-4)*(S.hp-exposed)/g.max_hp()
		var length:float=(bar_w-4)*exposed/g.max_hp()
		plate(start,foot+42,length,12,Color("#885b20"),Color.TRANSPARENT,2)
	for i in range(1,4): plate(bar_x+i*bar_w/4,foot+42,2,12,Color("#f8f4ed"))
	plate(296,foot+9,1,55,Color("#76897f"))
	var shield:=stamp("shield",308,foot+21,33,35,Color("#443224"))
	label(t("Броня","Armour"),347,foot+6,91,26,16,MUTED)
	label(str(S.armor),347,foot+29,83,40,26,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)
	if armor_before>=0 and armor_before!=S.armor and S.fx:
		shield.pivot_offset=shield.size*0.5
		shield.scale=Vector2.ONE*1.25
		shield.create_tween().tween_property(shield,"scale",Vector2.ONE,0.32)
	hp_before=-1
	armor_before=-1
	stamp("coin",433,foot+22,27,27)
	label(str(S.money),465,foot+11,54,49,22,GOLD,true)
	if not tool_mode:
		var tool_width:=190 if S.battle_bread else 310
		var toolbtn:=button(l(Road.TOOLS[S.tool])+"  ×%d"%int(S.charge/6),18,H-70,tool_width,59,func(): toggle_tool(),S.charge>=6 and not tut)
		for state in ["normal","hover","pressed","disabled"]:
			var padded:StyleBox=toolbtn.get_theme_stylebox(state).duplicate()
			padded.content_margin_left=60
			padded.content_margin_right=10
			toolbtn.add_theme_stylebox_override(state,padded)
		toolbtn.clip_text=true
		art(28+int(S.tool),29,H-62,40,40,false)
		for i in 6:
			var spacing:=18 if S.battle_bread else 35
			plate(78+i*spacing,H-23,spacing-5,4,Color("#3e2e22") if S.charge>=6 or i<S.charge%6 else DEEP,Color.TRANSPARENT,2)
		toolbtn.button_down.connect(tool_pressed)
		toolbtn.button_up.connect(func(): tool_down=0)
		button(t("Памятка","Rules"),340,H-70,182,59,func(): open_rules(""))
		stamp("book",353,H-52,20,20)
		if S.battle_bread:
			var hungry:bool=S.hp<g.max_hp()
			var bread:=button(t("Хлеб +6","Bread +6") if hungry else t("Хлеб","Bread"),214,H-70,120,59,func():
				if g.eat_bread(): render()
				else: hint(t("Мара сыта. Хлеб пригодится, когда здоровье упадёт.","Mara is full. Save the bread for when she is hurt.")),hungry,19)
			if not hungry:
				bread.add_theme_color_override("font_color",Pal.tc(Color("#443124")))
	else:
		button(t("Отмена","Cancel"),23,H-70,190,57,func(): tool_mode=false;tool_target=-1;render())
		var confirm:=button(t("Применить  −6","Use tool  −6"),225,H-70,292,57,confirm_tool,true)
		confirm.disabled=tool_target<0
	var msg:=""
	if tool_mode:
		msg=t("Коснись фишки, чтобы увидеть, как изменится поле.","Choose a tile to preview the result.")
		if tool_target>=0:
			var forecast:=g.preview(tool_target)
			var outcome:=g.forecast_tool(tool_target)
			var parts:=[t("Урон врагу %d","Damage %d")%outcome.get("dealt",0)]
			if outcome.get("armor",0)>0: parts.append(t("броня +%d","armour +%d")%outcome.armor)
			if outcome.get("healed",0)>0: parts.append(t("здоровье +%d","health +%d")%outcome.healed)
			if outcome.get("charge",0)>0: parts.append(t("заряд +%d","charge +%d")%outcome.charge)
			if outcome.get("coins",0)>0: parts.append(t("монеты +%d","coins +%d")%outcome.coins)
			if forecast.waves>1: parts.append(t("каскадов %d","cascades %d")%forecast.waves)
			msg=" · ".join(parts)
			if outcome.get("win",false): msg=t("Этим ходом победишь! ","This wins the fight! ")+msg
			if g.rule_on(0) and tool_target==S.mark: msg+=t(" · звон сорван"," · bell silenced")
			if forecast.breaks_tell: msg=l(Guards.COUNTERS[S.guard])+" · "+msg
	elif S.chief and S.turn==0 and S.route<24 and not tut: msg=foe_name(S.guard,true)+": «"+l(Road.BOSS_TAUNTS[d])+"»"
	elif not tut and g.heavy_next() and S.intent<=2 and g.forecast_damage()>S.armor: msg=t("Идёт тяжёлый удар: он в полтора раза сильнее. Собирай щиты.","A heavy strike is coming, half as strong again. Gather shields.")
	elif S.guard>=0 and not S.countered: msg=l(Guards.HINTS[S.guard])
	elif not S.get("procs",[]).is_empty(): msg="✦ "+l(Road.RELICS[S.procs.back()][0])
	elif tut: msg=t("Проведи по отмеченным фишкам или коснись их по очереди.","Swipe or tap the two outlined tiles")
	elif S.get("extra_rule",-1)>=0: msg=t("Второе правило · ","Second rule · ")+intent_for_extra()
	elif g.has_errand(): msg=l(Road.ERRANDS[d])+"  %d/%d"%[int(S.cargo==S.get("straps",3)) if d==4 else S.get("errand",0),g.errand_target()]
	elif S.chief and S.phase==2: msg=l(Road.PHASES[d])
	elif S.get("first_fight",false): msg=t("Угли бьют стража. Щиты примут его удар, листья лечат Мару. Удар придёт, когда счётчик дойдёт до нуля.","Coals hurt the guard. Shields take its blow, leaves heal Mara. The strike lands when the counter runs out.")
	else: msg=l(Road.RULES[d])
	var hint_space:=H-71-foot-77
	var strip_top:=foot+77
	if not tut and not S.relics.is_empty() and hint_space>=104:
		relic_strip(strip_top+4)
		strip_top+=52
		hint_space-=52
	var hint_h:=clampf(hint_space-2,44,92)
	var hint_y:=strip_top+maxf(0,(hint_space-hint_h)*0.45)
	# Mara's note: a slip of paper with a pen rule down the side
	plate(16,hint_y,508,hint_h,Color("#f8f1e3"),Color("#c9b592"),6,1)
	plate(25,hint_y+7,3,hint_h-14,Color("#a88557"))
	tooltip=label(msg,38,hint_y,474,hint_h,19,Color("#3c2c20"))
	hint_box=Vector2(474,hint_h)
	var vitals:=Button.new()
	vitals.flat=true
	vitals.focus_mode=Control.FOCUS_NONE
	vitals.accessibility_name=t("Здоровье и броня Мары","Mara’s health and armour")
	for style in ["normal","hover","pressed"]: vitals.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	pos(vitals,19,foot,410,73)
	vitals.pressed.connect(func():
		if busy: return
		if tut: hint(t("Щиты защищают от ближайшего удара. Листья залечивают раны.","Shields block the next strike. Leaves heal Mara."))
		elif damage<=S.armor: hint(t("Брони хватит. Следующий удар не отнимет здоровья.","Your armour will absorb the next strike."))
		else: hint(t("Щиты примут %d урона. Мара потеряет %d здоровья.","Armour will absorb %d damage. Mara will lose %d health.")%[mini(damage,S.armor),damage-S.armor]))
	var ember_tip:=Button.new()
	ember_tip.flat=true
	ember_tip.focus_mode=Control.FOCUS_NONE
	ember_tip.accessibility_name=t("Последний уголёк","The last ember")
	for style in ["normal","hover","pressed"]: ember_tip.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	pos(ember_tip,252,foot,42,38)
	ember_tip.pressed.connect(func():
		if busy: return
		if S.get("ember",false): hint(t("Последний уголёк. Смертельный удар оставит Маре 1 здоровье и зарядит инструмент. Один раз до возвращения в лавку.","The last ember. A deadly strike leaves Mara on 1 health and charges the tool. Once until you return to the shop."))
		else: hint(t("Последний уголёк погас. Следующий смертельный удар закончит забег.","The last ember is spent. The next deadly strike ends the run.")))

# Relics on the road, lit up when they fired on the last move. Tap one to read it.
func relic_strip(y:float) -> void:
	label(t("Сумка","Bag"),24,y,70,44,17,MUTED,false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)
	var fired:Array=S.get("procs",[])
	for i in S.relics.size():
		var id:int=S.relics[i]
		var x:float=92+i*56
		var lit:bool=id in fired
		plate(x,y,48,44,Color("#f5f0e6") if lit else Color("#dfe7ea"),Color("#886420") if lit else Color("#f7f4ec"),8,2 if lit else 1)
		relic_cutout(id,x+4,y+2,40)
		var tap:=Button.new()
		tap.flat=true
		tap.focus_mode=Control.FOCUS_NONE
		tap.accessibility_name=l(Road.RELICS[id][0])
		for style in ["normal","hover","pressed"]: tap.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		pos(tap,x,y,48,44)
		tap.pressed.connect(func():
			if not busy: hint(l(Road.RELICS[id][0])+" · "+l(Road.RELICS[id][1])))
	var used:int=S.relics.size()
	for j in range(used,g.max_relics()):
		plate(92+j*56,y,48,44,Color(0.942,0.913,0.858,0),Color("#f6f2e9"),8,1)

func hint(words:String) -> void:
	tooltip.text=words
	fit_copy(tooltip,hint_box,18)

func intent_for_extra() -> String:
	match int(S.extra_rule):
		0: return t("Колокол в ряду ","Bell on row ")+str(int(S.mark/7)+1)
		1: return t("Лоза у корня","Vine at the root")
		2: return t("Прилив ","Tide ")+["↓","←","→"][S.gravity]
		_: return t("Печать · ","Seal · ")+l(Road.COLORS[S.seal])

func tool_pressed() -> void:
	tool_long=false
	tool_down=Time.get_ticks_msec()
	tool_generation+=1
	var id:=tool_generation
	await get_tree().create_timer(0.48).timeout
	if tool_down!=0 and tool_generation==id and is_instance_valid(tooltip):
		tool_long=true
		hint(l(Road.TOOL_HELP[S.tool]))

func toggle_tool() -> void:
	if tool_long:
		tool_long=false
		return
	if S.tutorial:
		hint(t("Щипцы пригодятся, когда мы зажжём фонарь.","We’ll use the tongs once the lantern is lit."))
		return
	if S.charge<6:
		hint(l(Road.TOOL_HELP[S.tool])+" · "+t("Нужно 6 капель","Needs 6 drops"))
		return
	tool_mode=true
	tool_target=-1
	render()

func tile_tap(p:int) -> void:
	if busy: return
	if tool_mode:
		if g.tool_legal(p):
			tool_target=p
			render()
		else: hint(t("Попробуй на другой фишке.","Choose another tile for this tool."))
	elif g.board.tiles[p]<25:
		var color:=g.board.color_of(g.board.tiles[p])
		var words:=l(Road.COLOR_HELP[color])
		if color==0: words=t("Один уголь наносит %d урона","Each coal deals %d damage")%g.coal_damage()
		if color==0 and S.guard==Guards.LYNX and not S.countered: words=l(Guards.HINTS[Guards.LYNX])
		if g.board.kind(g.board.tiles[p]): words+=" · "+[ "",t("Ряд","Row"),t("Столбец","Column"),t("Взрыв","Blast"),t("Призма","Prism")][g.board.kind(g.board.tiles[p])]
		hint(words)
		cell_note(p,words)

func cell_note(p:int,words:String) -> void:
	if is_instance_valid(bubble): bubble.queue_free()
	if is_instance_valid(bubble_text): bubble_text.queue_free()
	var at:Vector2=field.position+field.center(p)
	var x:=clampf(at.x-142,19,231)
	var y:=at.y-85 if p/7>=1 else at.y+35
	bubble=plate(x,y,290,50,DEEP,GOLD,5)
	bubble_text=label(words,x+8,y+1,274,48,16,CREAM,false,HORIZONTAL_ALIGNMENT_CENTER)
	var note:=bubble
	var words_node:=bubble_text
	await get_tree().create_timer(1.35).timeout
	if is_instance_valid(note): note.queue_free()
	if is_instance_valid(words_node): words_node.queue_free()

func fireflies(area:Rect2) -> void:
	for i in 3:
		var x:float=area.position.x+area.size.x*[0.16,0.66,0.84][i]
		var y:=area.end.y-i*12.0
		var dot:=plate(x,y,3+i%2,3+i%2,GOLD,Color.TRANSPARENT,2)
		dot.modulate.a=0
		var drift:=dot.create_tween().set_loops()
		drift.tween_interval(1.8+i*0.9)
		drift.tween_property(dot,"modulate:a",0.8,0.8)
		drift.parallel().tween_property(dot,"position",Vector2(x+8,y-28),1.8)
		drift.tween_property(dot,"modulate:a",0,0.75)
		drift.tween_property(dot,"position",Vector2(x,y),0)

func attempt_swap(a:int,b:int) -> void:
	if busy or tool_mode or not is_instance_valid(field): return
	busy=true
	if is_instance_valid(bubble): bubble.queue_free()
	if is_instance_valid(bubble_text): bubble_text.queue_free()
	var old:Array=g.board.tiles.duplicate()
	var view=field
	hp_before=S.hp
	armor_before=S.armor
	var good:bool=g.play(a,b)
	await view.run_frame({"type":"swap" if good else "back","tiles":old,"a":a,"b":b},0.13 if good else 0.21)
	if good:
		await animate_resolution(view)
	else:
		view.selected=-1
		busy=false
		if is_instance_valid(tooltip): hint(t("Тройка не сложилась. Ход за тобой.","Try a neighbouring tile. Your turn is safe."))

func confirm_tool() -> void:
	if busy or not tool_mode or tool_target<0: return
	busy=true
	var p:=tool_target
	tool_target=-1
	tool_mode=false
	hp_before=S.hp
	armor_before=S.armor
	if g.use_tool(p):
		tone("charge")
		await animate_resolution(field)
	else:
		busy=false
		render()

func animate_resolution(view) -> void:
	var frames:Array=g.board.frames.duplicate(true)
	var chain:=0
	for f in frames:
		if not is_instance_valid(view): break
		if f.type=="match":
			# Each cascade rings a little higher.
			sound_player.pitch_scale=1.0+0.08*mini(chain,6)
			tone("match")
			chain+=1
			fly_tiles(view,f)
		await view.run_frame(f,0.13 if f.type=="match" else 0.16)
	sound_player.pitch_scale=1.0
	hit_foe(int(g.report.get("dealt",0)))
	if chain>=3: await feedback(t("Каскад ×%d","Cascade ×%d")%chain,Color("#3e2e22"))
	if g.report.get("lit",false): await feedback(t("Фонарь загорелся!","The lantern is lit!"),GOLD)
	if g.report.has("counter"): await feedback(l(Guards.COUNTERS[g.report.counter]),GOLD)
	if not S.get("procs",[]).is_empty():
		var tags:=[]
		for id in S.procs: tags.append(l(Road.RELICS[id][0]))
		await feedback("✦  "+"  ·  ".join(tags),GOLD)
	if g.report.get("charge",0)>0:
		tone("charge")
		await feedback(t("Заряд +","Charge +")+str(g.report.charge),Color("#277581"))
	if g.report.get("strike",false):
		tone("strike")
		var text_hit:=t("Здоровье −%d   ·   Щиты поглотили %d","Health −%d   ·   Blocked %d")%[g.report.lost,g.report.blocked]
		if g.report.canceled: text_hit=t("Удар не прошёл!","Strike canceled!")
		elif g.report.get("softened",false): text_hit=t("Маяк ослабил удар · Здоровье −%d","The beacon took half · Health −%d")%g.report.lost
		elif g.report.blocked>0 and g.report.lost==0: text_hit=t("Щиты выдержали удар!","Your shields held!")
		if S.fx and g.report.lost>0 and is_instance_valid(view):
			var base:Vector2=view.position
			var shake:Tween=view.create_tween()
			shake.tween_property(view,"position",base+Vector2(5,0),0.045)
			shake.tween_property(view,"position",base-Vector2(5,0),0.065)
			shake.tween_property(view,"position",base+Vector2(2,0),0.05)
			shake.tween_property(view,"position",base,0.06)
			Input.vibrate_handheld(90)
		await feedback(text_hit,Color("#3e2d21"))
		if g.report.get("ember",false):
			tone("win")
			await feedback(t("Последний уголёк! Мара устояла","The last ember! Mara holds on"),COPPER,0.9)
		if g.report.get("stolen",0)>0: await feedback(t("Сорока унесла монеты: %d","Coins stolen: %d")%g.report.stolen,GOLD)
		if g.report.get("drained",0)>0: await feedback(t("Жаба выпила заряд: %d","Charge drained: %d")%g.report.drained,Color("#277581"))
	if g.report.get("phase",false) and S.screen=="battle": await feedback(t("Вторая фаза","Second phase"),GOLD)
	busy=false
	tap_guard=Time.get_ticks_msec()+150
	if S.screen=="victory": tone("win")
	elif S.get("intent",0)==1: tone("strike")
	render()

# Matched tiles fly to what they feed: coals to the foe, shields to armour, leaves to health.
func fly_tiles(view,frame:Dictionary) -> void:
	if not S.fx or fly_targets.is_empty(): return
	var sent:=0
	for p in frame.hit:
		var value:int=frame.tiles[p]
		if value<0 or value>=25: continue
		var color:int=value%5
		if not fly_targets.has(color): continue
		sent+=1
		if sent>10: break
		var start:Vector2=view.position+view.center(p)
		var piece:=token(color,start.x-18,start.y-18,36)
		piece.pivot_offset=Vector2(18,18)
		piece.modulate.a=0.0
		var flight:=piece.create_tween()
		flight.tween_interval(0.07+0.02*(sent%5))
		flight.tween_property(piece,"modulate:a",0.95,0.04)
		flight.tween_property(piece,"position",(fly_targets[color] as Vector2)-Vector2(18,18),0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		flight.parallel().tween_property(piece,"scale",Vector2.ONE*0.45,0.36)
		flight.tween_callback(piece.queue_free)

# The foe's bar drains, the portrait flinches and the damage floats up beside the name.
func hit_foe(amount:int) -> void:
	if amount<=0 or not is_instance_valid(foe_fill) or not is_instance_valid(foe_portrait): return
	var ratio:=clampf(float(S.enemy)/S.max_enemy,0,1)
	if S.screen!="battle": ratio=0.0
	var drain:=foe_fill.create_tween()
	drain.tween_property(foe_fill,"size:x",foe_track_w*ratio,0.3 if S.fx else 0.0).set_trans(Tween.TRANS_SINE)
	var at:=foe_fill.position+Vector2(foe_track_w*0.55,-46)
	var pop:=label("−%d"%amount,at.x,at.y,120,44,34,Color("#884520"),true)
	pop.add_theme_color_override("font_outline_color",Pal.tc(Color("#e3bbb5")))
	pop.add_theme_constant_override("outline_size",6)
	if S.fx:
		var rise:=pop.create_tween()
		rise.tween_property(pop,"position:y",at.y-30,0.55).set_trans(Tween.TRANS_SINE)
		rise.parallel().tween_property(pop,"modulate:a",0.0,0.55).set_delay(0.25)
		var base:=foe_portrait.position
		var flinch:=foe_portrait.create_tween()
		flinch.tween_property(foe_portrait,"modulate",Color("#ff9f8a"),0.05)
		flinch.parallel().tween_property(foe_portrait,"position",base+Vector2(-6,0),0.05)
		flinch.tween_property(foe_portrait,"position",base+Vector2(4,0),0.06)
		flinch.tween_property(foe_portrait,"position",base,0.06)
		flinch.parallel().tween_property(foe_portrait,"modulate",Color.WHITE,0.18)
	else:
		pop.create_tween().tween_property(pop,"modulate:a",0.0,0.6).set_delay(0.4)

func feedback(words:String,tint:Color,hold:=0.39) -> void:
	if not is_instance_valid(field): return
	var y:float=field.position.y-54
	var panel:=plate(21,y,498,46,DEEP,tint,4,2)
	var msg:=label(words,25,y+1,490,44,19,tint,true,HORIZONTAL_ALIGNMENT_CENTER)
	await get_tree().create_timer(hold).timeout
	if is_instance_valid(panel): panel.queue_free()
	if is_instance_valid(msg): msg.queue_free()

func route_name(route:int) -> String:
	if route>=24: return t("Бесконечная дорога","The endless road")+" %d"%(route-23)
	return l(Road.ROADS[route/3][route%3])

func road_choices() -> Array:
	if S.step==4: return ["boss"]
	if g.neighbors_at_fork(): return ["baker","ferry","elite"]
	if S.step==2 and S.get("branch","")=="elite": return ["shortcut","forge","elite"]
	if S.step==2 and S.get("branch","")=="letter": return ["road","forge","rest"]
	var choices: Array
	match int(S.step):
		0: choices=["road","clock"] if S.route>0 else ["road"]
		1: choices=["road","letter","elite"]
		2: choices=["elite","rest","forge"]
		_: choices=["road","forge","clock"]
	return choices

func path_info(path:String) -> Array:
	var guard:=g.guard_for(path)
	var chief:=g.boss_stop()
	var portrait:=foe_art(guard,chief)
	var name:=foe_name(guard,chief)
	match path:
		"baker": return [12,t("Дрова для пекаря","Wood for the baker"),t("Хлеб на следующий бой: +6 здоровья. По пути есть кузница.","Take bread for 6 health next fight. The road passes the forge.")]
		"ferry": return [18,t("Фонарь для паромщика","A lamp for the ferryman"),t("Переправа прямо к заставе. Кузница и ящик останутся на берегу.","Cross straight to the gate. Skip the forge and the relic drawer.")]
		"clock": return [portrait,name,t("Бой на время · за 100 секунд ещё 2 воска","Timed fight · 2 extra wax within 100 seconds")]
		"rest": return [26,t("Привал у костра","Fireside rest"),t("Восстанови 10 здоровья","Recover 10 health")]
		"shortcut": return [14,t("Вдоль старой стены","Along the old wall"),t("Сразу к заставе с полным здоровьем","Go straight to the gate at full health")]
		"forge": return [15,t("Затопленная кузница","Drowned forge"),t("Припасы за 3–6 монет. Выбери одну покупку.","Supplies cost 3–6 coins. Pick one purchase.")]
		"letter": return [27,t("Попутная почта","Mail run"),t("Доставь письмо · 5 монет и 3 здоровья","Carry a letter · 5 coins and 3 health")]
		"elite": return [portrait,name,t("Опасный перевал · за победу 2 воска","Elite crossing · earn 2 wax")]
		"boss":
			return [portrait,name,t("Две фазы · конец маршрута","Two phases · final stop") if chief else t("Сильный страж на последней заставе","Elite · final stop")]
		_: return [portrait,name,t("Дорога через город · за победу 1 воск","Town road · earn 1 wax")]

func row_card(idx:int,name:String,detail:String,y:float,action:Callable,active:=true) -> void:
	var b:=button("",24,y,492,94,action)
	b.disabled=not active
	if not active: b.add_theme_stylebox_override("disabled",skin(Color("#efe6d4"),Color("#c9b592"),6,1))
	b.accessibility_name=name
	var icon:=art(idx,34,y+10,73,73,false)
	round_glass(icon)
	label(name,121,y+6,377,33,23,CREAM if active else MUTED,true)
	label(detail,122,y+38,376,50,18,GOLD if active else MUTED)

func atlas_screen() -> void:
	var choices:=road_choices()
	var y:=minf(H*0.62,H-267-103*choices.size())
	var where:=t("Дорожный атлас","Road atlas")
	if S.route<24: where+=t(" · город %d из 8"," · town %d of 8")%(g.district()+1)
	room(14,route_name(S.route),where,y,"book")
	stamp("compass",447,81,69,69)
	stamp("enamel",12,y+7,516,H-y-119)
	var origin:=Vector2(268,y-103)
	var targets:Array[Vector2]=[]
	for i in choices.size():
		var px:float=270 if choices.size()==1 else lerpf(89,393,float(i)/(choices.size()-1))
		var target:=Vector2(px,104+(y-196)*(0.27 if i%2==0 else 0.11))
		targets.append(target)
		var path:=Curve2D.new()
		path.add_point(origin,Vector2.ZERO,Vector2(0,-(origin.y-target.y)*0.63))
		path.add_point(target,Vector2(0,(origin.y-target.y)*0.48))
		# the route is inked onto the map by hand: a pale halo and a dashed pen line
		var points:=path.get_baked_points()
		var halo:=Line2D.new()
		halo.points=points
		halo.width=9
		halo.default_color=Pal.tc(Color(0.96,0.94,0.9,0.5))
		halo.antialiased=true
		halo.joint_mode=Line2D.LINE_JOINT_ROUND
		canvas.add_child(halo)
		var travelled:=0.0
		var dash:=PackedVector2Array()
		for k in range(1,points.size()+1):
			var inked:bool=k<points.size() and fmod(travelled,19.0)<11.0
			if inked:
				if dash.is_empty(): dash.append(points[k-1])
				dash.append(points[k])
			elif dash.size()>1:
				var stroke:=Line2D.new()
				stroke.points=dash
				stroke.width=3.4
				stroke.default_color=Pal.tc(Color("#4a3423"))
				stroke.antialiased=true
				stroke.begin_cap_mode=Line2D.LINE_CAP_ROUND
				stroke.end_cap_mode=Line2D.LINE_CAP_ROUND
				canvas.add_child(stroke)
				dash=PackedVector2Array()
			else: dash=PackedVector2Array()
			if k<points.size(): travelled+=points[k-1].distance_to(points[k])
	plate(origin.x-7,origin.y-7,14,14,Color("#3f2e22"),Color("#f7f3eb"),7,2)
	for i in choices.size():
		var path:String=choices[i]
		var details:=path_info(path)
		var at:=targets[i]
		var pin:=button(" ",at.x-38,at.y-38,76,76,func():choose_path(path),true)
		pin.decoration=false
		pin.tooltip_text=details[1]
		pin.accessibility_name=details[1]
		var cameo:=art(details[0],at.x-31,at.y-31,62,62,false)
		if pin.disabled: cameo.modulate=Color(1,1,1,0.45)
		round_glass(cameo)
	label(l(Road.TOWNS[g.district()]),31,y+20,339,41,26,CREAM,true)
	route_strip(y+22)
	var ahead:=l(Road.FIRE_REQUESTS[g.district()] if S.route<24 else Road.RULES[g.district()])
	if g.neighbors_at_fork(): ahead=t("У пекаря кончаются дрова. У паромщика погас фонарь над сходнями. К кому заедем?","The baker needs firewood. The lamp over the ferry ramp has gone out. Who shall we visit?")
	elif S.branch=="baker" and S.step==3: ahead=t("Пекарь завернул хлеб в полотенце. В следующем бою съешь его, когда понадобится лечение.","The baker wrapped a loaf for Mara. Eat it when you need healing in the next fight.")
	elif S.branch=="ferry" and S.step==4: ahead=t("При свете новой лампы Тихоня сошла на берег у самой заставы.","By the new lamp’s light, Mallow stepped ashore right beside the gate.")
	elif S.step==1: ahead=t("За перевалом есть короткий путь к заставе. С письмом можно пройти к кузнице без боя.","The pass opens a shortcut to the gate. Carry the mail to reach the forge without a fight.")
	elif S.step==2 and "shortcut" in choices: ahead=t("У стены Тихоня знает ход прямо к заставе. Но тогда придётся проехать мимо ящика с реликвиями.","Mallow knows a shortcut along the wall. Take it and you’ll pass up the relic drawer.")
	elif S.step==3 or (S.route==0 and S.step==2): ahead=t("У заставы откроем ящик и выберем реликвию. Где остановимся по пути?","We’ll open the relic drawer before the gate. Where shall we stop on the way?")
	elif S.step==2: ahead=t("В кузнице берут монеты. Дальше будет ещё одна остановка перед заставой.","The forge takes coins. There’s one more stop ahead before the gate.")
	elif g.has_errand(): ahead=l(Road.ERRANDS[g.district()])+t(" Награда: 2 воска."," Reward: 2 wax.")
	elif S.route==12 and S.step==0: ahead=t("В сумке письмо для Мары. Береги ремни: за перевалом его можно будет прочесть.","There’s a letter for Mara in the bag. Protect its straps and read it beyond the pass.")
	map_note=label(ahead,32,y+63,476,70,19,Color("#3e2d21"))
	var cy:=y+143
	for path in choices:
		var a:=path_info(path)
		row_card(a[0],a[1],a[2],cy,func():choose_path(path))
		cy+=103
	stamp("enamel",13,H-95,514,75)
	stamp("heart",31,H-70,24,24,Color("#a64530"))
	label("%d / %d"%[S.hp,g.max_hp()],66,H-80,113,48,20,CREAM,true)
	stamp("coin",201,H-70,24,24)
	label(str(S.money),237,H-80,76,48,21,GOLD,true)
	label(t("Воск","Wax")+"   %d"%S.wax,344,H-80,154,48,20,CREAM,true,HORIZONTAL_ALIGNMENT_RIGHT)

# Five stops on the road: done, here, the relic drawer and the final gate with its guard.
func route_strip(y:float) -> void:
	var x0:=318.0
	var gap:=44.0
	plate(x0+10,y+18,gap*4,3,Color("#f8f4ed"))
	for i in 5:
		var cx:=x0+10+i*gap
		var here:bool=i==S.step
		var done:bool=i<S.step
		if i==4:
			var chief:bool=S.route>=24 or S.route%3==2 or S.route==0
			var face:=art((4 if chief else 16)+g.district(),cx-17,y+2,34,34,false)
			if not done and not here: face.modulate=Color(1,1,1,0.5)
			round_glass(face)
			continue
		var r:=13.0 if here else 9.0
		plate(cx-r,y+19-r,2*r,2*r,GOLD if done else (Color("#3d2d21") if here else Color("#e1e8eb")),Color("#f7f3ec") if not here else Color("#37281e"),int(r),2)
		if i==3 and not done: stamp("seal",cx-8,y+11,16,16,Color("#a66730"))

func choose_path(path:String) -> void:
	if S.screen!="map": return
	g.stop_at(path)
	render()

func supplies() -> void:
	var y:=minf(H*0.41,H-550)
	room(15,t("Затопленная кузница","Drowned forge"),route_name(S.route),y,"coin")
	stamp("enamel",12,y+7,516,H-y-22)
	stamp("coin",32,y+26,29,29)
	var purse:=t("В кошеле · %d","In your purse · %d")%S.money
	if S.vouchers>0: purse+=t("   Талонов · %d","   Vouchers · %d")%S.vouchers
	label(purse,77,y+15,425,48,24,GOLD,true)
	var spring:bool=3 not in S.relics and S.relics.size()<3
	var names:=[t("Наладить инструмент","Service the tool"),t("Латунная подкладка","Brass lining"),t("Походная аптечка","Travelling medicine")]
	var details:=[t("+8 заряда","+8 charge")+(t(" и пружина эха"," and Echo Spring") if spring else ""),t("+6 брони в следующем бою","6 extra armour next fight"),t("здоровье %d → %d","health %d → %d")%[S.hp,mini(g.max_hp(),S.hp+10)]]
	for i in 3:
		var useful:bool=(i!=2 or S.hp<g.max_hp()) and (i!=0 or spring or S.charge<18)
		var price:=t("1 талон","1 voucher") if S.vouchers>0 else [t("6 монет","6 coins"),t("4 монеты","4 coins"),t("3 монеты","3 coins")][i] as String
		row_card([28,17,26][i],names[i],price+" · "+details[i],y+77+i*104,func():g.buy_supplies(i);render(),S.money>=g.forge_price(i) and useful)
	button(t("Уехать без покупки","Leave without buying"),24,H-91,492,63,func():g.buy_supplies(-1);render())

func relic_cutout(id:int,x:float,y:float,side:float) -> TextureRect:
	var sheet:Texture2D=preload("res://art/relic_cutouts.webp") if id<8 else preload("res://art/relic_cutouts2.webp")
	var sub:=AtlasTexture.new()
	sub.atlas=sheet
	var cell:=Vector2(sheet.get_size())/Vector2(4,2)
	var slot:=id%8
	sub.region=Rect2(Vector2(slot%4,slot/4)*cell,cell)
	sub.filter_clip=true
	return scene_picture(sub,x,y,side,side)

func rewards() -> void:
	var replacing:bool=S.screen=="replace"
	var items:Array=S.relics if replacing else S.reward
	var tray_bottom:=H-(510 if replacing else 445)
	var base:=Color("#f3ede2")
	plate(0,0,540,H,base)
	scene_picture(preload("res://art/relic_case.webp"),0,0,540,tray_bottom+45)
	wash(0,0,540,141,[Color(0.948,0.922,0.872,0.89),Color(0.948,0.922,0.872,0)])
	var starter:bool=S.starter_drawer and not replacing
	label(t("Первая реликвия","Your first relic") if starter else t("Ящик с товарами","The relic drawer"),26,18,415,58,35,Color("#37281d"),true)
	quiet_button("Ⅱ",465,18,53,51,func():overlay="pause";render())
	var heading:=t("Выбери одну вещь в дорогу","Choose one for the road")
	if starter: heading=t("На что сделаем ставку в этом забеге?","How will you fight on this run?")
	if replacing: heading=t("Что оставим ради «%s»?","What will you trade for %s?")%l(Road.RELICS[S.pending][0])
	label(heading,28,79,475,48,20,Color("#3e2e21"))
	if items.is_empty():
		button(t("Перевязать раны  +8","Restock medicine  +8"),25,H-100,490,65,func():g.claim(-1);render(),true)
		return
	if inspected_relic not in items: inspected_relic=items[0]
	var hero_size:=clampf(tray_bottom*0.49,197,338)
	var hero_y:float=142+(tray_bottom-355)*0.32
	var hero:=relic_cutout(inspected_relic,(540-hero_size)/2,hero_y,hero_size)
	if S.fx:
		hero.position.y+=5
		hero.create_tween().tween_property(hero,"position:y",hero_y,0.22).set_trans(Tween.TRANS_SINE)
	var rail:=tray_bottom-24
	plate(0,rail+13,540,H-rail-13,base)
	var gap:=12
	var tile_w:=119
	var start:float=(540.0-(tile_w+gap)*items.size()+gap)/2
	for i in items.size():
		var id:int=items[i]
		var x:=start+i*(tile_w+gap)
		var picked:=id==inspected_relic
		var b:=button(" ",x,rail,tile_w,87,func():inspected_relic=id;tone("charge");render())
		b.decoration=false
		b.accessibility_name=l(Road.RELICS[id][0])
		for state in ["normal","hover","pressed"]:
			var bg:=Color("#f5f0e7") if picked else Color("#f4eee3")
			var frame:=skin(bg.lightened(0.06) if state=="pressed" else bg,Color("#885d20") if picked else Color("#f8f4ed"),9,2 if picked else 1)
			frame.corner_detail=1
			b.add_theme_stylebox_override(state,frame)
		var side:=54 if starter else 77
		relic_cutout(id,x+(tile_w-side)*0.5,rail+4,side)
		if starter:
			var styles:=[t("Ответный удар","Riposte"),t("Особые фишки","Special tiles"),t("Каскады","Cascades")]
			label(styles[i],x+4,rail+55,tile_w-8,25,15,CREAM,false,HORIZONTAL_ALIGNMENT_CENTER,SIGN_FACE)
		if picked: plate(x+39,rail+82,41,3,Color("#885c20"))
	var tag_y:=rail+106
	stamp("tag",21,tag_y,497,211)
	label(l(Road.RELICS[inspected_relic][0]),62,tag_y+16,429,49,29,COPPER,true)
	label(l(Road.RELICS[inspected_relic][1]),45,tag_y+68,452,78,21,CREAM)
	label(l(Road.RELIC_EXAMPLES[inspected_relic]),45,tag_y+148,451,56,17,MUTED)
	var sy:=tag_y+225
	label(t("В сумке","In the bag"),35,sy,140,38,19,Color("#453325"))
	for j in g.max_relics():
		var col:=Color("#865d23") if j<S.relics.size() else Color("#f5f1e8")
		plate(144+17*j,sy+13,11,11,col,Color("#9b8564"),4)
	if replacing: button(t("Оставить свой набор","Keep my relics"),26,H-150,488,49,func():g.replace_relic(-1);inspected_relic=-1;render())
	var pick:=button(t("Заменить реликвию","Trade relics") if replacing else t("Взять в дорогу","Pack this relic"),26,H-91,488,65,func():
		var chosen:=inspected_relic
		inspected_relic=-1
		if replacing: g.replace_relic(chosen)
		else: g.claim(chosen)
		render(),true,24)
	pick.add_theme_font_override("font",DISPLAY_FACE)
	for state in ["normal","hover","pressed"]:
		var wash_col:=Color("#dcb57a") if state=="pressed" else (Color("#f0d4a4") if state=="hover" else Color("#e8c690"))
		pick.add_theme_stylebox_override(state,skin(wash_col,INK_LINE,8,2))
		pick.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Pal.tc(CREAM))
	stamp("seal",49,H-74,31,31,COPPER)

func result_screen() -> void:
	var won:bool=S.screen=="victory"
	var ah:=minf(700,H-456)
	var bakery:bool=won and S.route==0 and S.step==1
	var scene_id:=13
	var heading:=t("Фитиль погас","A wick gone dark")
	if won:
		scene_id=foe_art(S.guard,S.chief)
		heading=t("Путь открыт","The way is clear")
		if bakery:
			scene_id=12
			heading=t("В пекарне снова тепло","The oven is lit")
		elif S.objective=="beacon":
			scene_id=30
			heading=t("На мысу виден свет","Lights on the cape")
		elif S.objective=="cargo":
			scene_id=27
			heading=t("Почта дошла","The mail is here")
		elif S.objective=="lantern":
			scene_id=30
			heading=t("Фонарь на месте","The lantern is home")
	room(scene_id,heading,route_name(S.route),ah,"flame")
	var y:=ah+18
	stamp("enamel",12,y-8,516,H-y-14)
	var reason:=goal_text() if won else (t("У груза лопнул последний ремень.","The last cargo strap snapped.") if S.cargo<=0 and S.objective=="cargo" else t("Мара пропустила удар стража.","The guard’s strike broke through."))
	if won:
		match str(S.objective):
			"lantern": reason=t("У ворот от фонаря уже зажигают лампы в окнах.","At the gate, neighbours are lighting their lamps from yours.")
			"ice": reason=t("Лёд треснул. Тихоня провезла угли к стекольной печи.","The ice gave way. Mallow carried the coals through to the glass kiln.")
			"cargo": reason=t("Груз на месте. Уцелело ремней: ","Mail delivered. Straps left: ")+str(S.cargo)
			"beacon": reason=t("С лодок снова видно, где камни и куда вести нос.","The crews can see the rocks again and steer for home.")
			"survive": reason=t("Барабан умолк. Мара устояла.","Mara stood through the last drumbeat.")
			_: reason=t("Страж пропустил Тихоню. Угли в лавке ещё красные.","The guard let Mallow through. The coals aboard are still glowing.")
		if S.chief and S.route<24: reason=l(Road.BOSS_YIELDS[g.district()])
		if bakery: reason=t("Митька поднёс огонёк к растопке. Теперь у всей улицы будет свежий хлеб.","Mitya touched his flame to the kindling. There’ll be fresh bread for the whole street.")
	label(reason,26,y,486,68,23,CREAM)
	fight_summary(y+70)
	var pay:=t("Воск для лавки","Wax for the shop")+"  +%d"%S.get("gain",0) if won else t("Воск этого забега остаётся в лавке: ","Wax from this run stays in the shop: ")+str(S.run_wax)
	if won and S.bonus: pay+="   ·   "+t("успели!","in time!")
	if won and g.has_errand() and S.get("errand",0)>=g.errand_target(): pay+=t(" · 2 за поручение"," · 2 from the errand")
	stamp("seal",28,y+124,31,31)
	label(pay,72,y+115,423,46,22,GOLD)
	if not won:
		label(defeat_advice(),27,y+160,485,72,19,Color("#402f23"))
		var goal:=next_purchase()
		if goal!="": label(goal,27,y+234,485,36,18,MUTED)
	var best:=-1
	for id in S.stats:
		if best==-1 or S.stats[id]>S.stats[best]: best=id
	var order_reward:bool=won and S.order_paid
	if order_reward:
		label(t("За заказ · в кузнице одна покупка за талон","Order filled · redeem one item at the forge"),27,y+163,485,36,19,GOLD)
	if best>=0 and won:
		var units:Array=[t("возврат урона","damage returned"),t("заряд","charge"),t("заряд","charge"),t("урон","damage"),t("урон","damage"),t("урон","damage"),t("урон","damage"),t("отсрочка","turns delayed"),
			t("броня","armour"),t("урон","damage"),t("заряд","charge"),t("броня сохранена","armour kept"),t("урон","damage"),t("урон","damage"),t("здоровье","health"),t("монеты","coins")]
		label(l(Road.RELICS[best][0])+" · "+units[best]+" +%d"%S.stats[best],27,y+(198 if order_reward else 165),485,36 if order_reward else 58,18,MUTED)
	if won:
		var dest:=t("Дальше по дороге","Coming up on the road")
		var place:=route_name(S.route)
		var picture:=14
		if S.step==4:
			picture=1
			place=t("Мастерская на спине Тихони","The workshop on Mallow’s back")
		elif S.step==3 or (S.route==0 and S.step==2):
			picture=31
			place=t("Ящик с реликвиями","The relic drawer")
		elif g.bakery_gift():
			picture=31
			place=t("Выбери реликвию для этого забега","Choose a relic for this run")
		elif bakery: place=t("Пекарня, паром или перевал","Bakery, ferry or mountain pass")
		stamp("page",23,H-200,494,93)
		art(picture,33,H-188,67,65,false)
		label(dest,113,H-188,380,28,16,Color("#915d45"))
		label(place,113,H-160,380,41,20,CREAM,true)
	if not won: button(t("Зайти в мастерскую","Visit the workshop"),24,H-160,492,52,func():S.screen="shop";g.persist();render())
	var next:=t("К развилке","Choose a road")
	if won and g.bakery_gift(): next=t("Выбрать реликвию","Choose a relic")
	elif S.route==12 and S.step==0 and Mara.MAIL not in S.memories: next=t("Вскрыть конверт","Open the envelope")
	elif S.step==4: next=t("Вернуться в лавку","Return to the shop")
	elif S.step==3: next=t("Открыть ящик","Open the drawer")
	button(next if won else t("Начать новый забег","Begin a new run"),24,H-95,492,68,func():
		if won: g.after_victory()
		else: g.new_run()
		render(),true)

# Four numbers that tell the story of the fight.
func fight_summary(y:float) -> void:
	var cells:=[[t("Урон","Dealt"),str(S.get("dealt",0))],[t("Ударов","Strikes"),str(S.get("hits",0))],[t("Потеряно","Health lost"),str(S.get("lost_hp",0))],[t("Каскад","Best chain"),"×%d"%maxi(1,S.get("fight_waves",1))]]
	for i in 4:
		var x:=26+i*123
		plate(x,y-3,115,50,Color("#e1e8eb"),Color("#f8f4ed"),6)
		label(cells[i][0],x+8,y-2,104,24,16,MUTED)
		label(cells[i][1],x+8,y+20,100,26,21,CREAM,false,HORIZONTAL_ALIGNMENT_LEFT,SIGN_FACE)

func defeat_advice() -> String:
	if S.objective=="cargo" and S.cargo<=0: return t("Совет: держи щиты к удару — груз рвётся только от пробитой брони.","Tip: keep shields up before each strike. Straps only break when armour fails.")
	if S.get("hits",0)>=3 and S.get("dealt",0)<S.max_enemy/2: return t("Совет: угли — единственная прямая атака. Щиты и листья только защищают.","Tip: coals are your only direct attack. Shields and leaves only protect you.")
	if S.guard>=0: return t("Совет: у стража есть повадка. Сорви её, и удар ослабнет — см. «Памятка → Страж».","Tip: every guard has a tell. Break it to blunt the strike. See Rules → Foe.")
	return t("Совет: следи за счётчиком. За ход до удара собирай щиты, а инструмент придержи на крайний случай.","Tip: watch the countdown. Gather shields the turn before a strike and keep a tool use in reserve.")

func next_purchase() -> String:
	var cheapest:=-1
	if S.repairs<3: cheapest=2+S.repairs*2
	for entry in Caravan.UPGRADES:
		var cost:=g.upgrade_cost(entry[0])
		if cost>0 and (cheapest<0 or cost<cheapest): cheapest=cost
	if cheapest<0: return ""
	if S.wax>=cheapest: return t("В мастерской хватает воска на улучшение.","You have enough wax for a workshop upgrade.")
	return t("До улучшения в мастерской: ещё %d воска.","%d more wax for the next workshop upgrade.")%(cheapest-S.wax)

func workshop() -> void:
	var y:=minf(300,H-700)
	room(1 if S.ending<0 else 24+int(S.ending),t("Мастерская Мары","Mara’s workshop"),t("На спине у Тихони","On Mallow’s back"),y,"flame")
	stamp("enamel",12,y+7,516,H-y-22)
	label(t("Воск","Wax")+"   ◈ %d"%S.wax,30,y+14,190,45,24,GOLD,true)
	# One lantern under the awning for every town that has its fire back.
	for i in 8:
		var lamp:=token(5,236+i*35,y+16,34)
		if i>=S.letters.size(): lamp.modulate=Color(1,1,1,0.35)
	var tabs:=[t("Инструменты","Tools"),t("Улучшения","Upgrades")]
	var trading:bool=not S.get("offers",[]).is_empty()
	if trading:
		tabs.append(t("Прилавок","Counter"))
		# customers are waiting: show them first, once
		if counter_shown!=S.unlocked:
			counter_shown=S.unlocked
			shop_tab=2
	elif shop_tab==2: shop_tab=0
	var tab_w:=(492.0-4*(tabs.size()-1))/tabs.size()
	for i in tabs.size():
		var tab:=button(tabs[i],24+i*(tab_w+4),y+66,tab_w,48,func():shop_tab=i;render(),shop_tab==i,20 if tabs.size()==2 else 18)
		tab.decoration=false
	var top:=y+126
	if shop_tab==0: workshop_tools(top)
	elif shop_tab==1: workshop_upgrades(top)
	else: workshop_counter(top)
	var buttons_top:=H-(170.0 if S.run_active else 100.0)
	label(t("Фонари под навесом: %d из 8. Каждый — город, где снова горит огонь.","Lanterns on the awning: %d of 8. One for every town with its fire back.")%S.letters.size(),30,buttons_top-58,478,52,17,MUTED)
	if S.run_active: button(t("Ехать дальше с этими реликвиями","Travel on with these relics"),24,H-162,492,57,func():g.continue_road();render())
	button(t("Новый забег","Begin a new run")+"  ›",24,H-89,492,63,func():g.new_run();render(),true)

func workshop_tools(y:float) -> void:
	var names:=[t("Починить мехи","Mend the bellows"),t("Починить фонарь","Glaze the lantern"),t("Собрать дорожные наборы","Pack the starter kits")]
	if S.repairs<3:
		row_card(28+mini(2,S.repairs+1),names[S.repairs],t("Воск на ремонт: %d","Cost: %d wax")%(2+S.repairs*2),y,func():g.repair();render(),S.wax>=2+S.repairs*2)
	else: label(t("Все инструменты в порядке.","All tools are in working order."),30,y,478,60,21,CREAM)
	var shelf:=y+104
	label(t("Что взять в дорогу?","Tool for the next run"),26,shelf,488,36,22,CREAM,true)
	# the shelf grows with the screen: taller pictures, then a note about the chosen tool
	var floor_y:=H-(170.0 if S.run_active else 100.0)-64
	var spare:=maxf(0,floor_y-(shelf+40+121)-(58 if S.repairs>=3 else 0))
	var card_h:=121+minf(spare,110.0)
	for i in 3:
		var x:=25+i*166
		var unlocked:bool=i<=S.repairs
		var b:=button(" ",x,shelf+40,158,card_h,func():S.selected_tool=i;g.persist();render(),S.selected_tool==i)
		b.accessibility_name=l(Road.TOOLS[i])
		b.disabled=not unlocked
		b.add_theme_stylebox_override("disabled",skin(Color("#efe6d4"),Color("#c9b592"),9,1))
		var tool_image:=art(28+i,x+9,shelf+47,140,card_h-53,false)
		if not unlocked: tool_image.modulate=Color(1,1,1,0.4)
		var words:=l(Road.TOOLS[i]) if unlocked else t("Нужен ремонт","Needs repair")
		label(words,x+5,shelf+35+card_h-40,148,37,17,CREAM if unlocked else MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
	var below:=shelf+40+card_h+8
	if S.repairs>=3:
		var kits:=[-1,0,2,4,6]
		var kit_names:=[t("Без набора","No kit"),t("Ответный удар","Riposte"),t("Стеклодув","Glassblower"),t("Жар","Wildfire"),t("Механик","Mechanic")]
		button(t("Набор: ","Kit: ")+kit_names[kits.find(S.kit)]+"  ›",24,below,492,50,func():S.kit=kits[(kits.find(S.kit)+1)%kits.size()];g.persist();render())
		below+=58
	if floor_y-below>=62:
		var note_h:=minf(84,floor_y-below-4)
		plate(24,below,492,note_h,Color("#f8f1e3"),Color("#c9b592"),6,1)
		plate(33,below+7,3,note_h-14,Color("#a88557"))
		label(l(Road.TOOLS[S.selected_tool])+" · "+l(Road.TOOL_HELP[S.selected_tool]),46,below,460,note_h,18,Color("#3c2c20"))

# Townsfolk come to the counter once their fire is back. Each deal can be struck once.
func workshop_counter(y:float) -> void:
	var names:=[[t("Свечник","The chandler"),t("воск: +1","wax: +1")],[t("Пасечница","The beekeeper"),t("воск: +2","wax: +2")],
		[t("Кузнец подобьёт панцирь","The smith lines the shell"),t("+6 брони в первом бою","6 armour in your first fight")],
		[t("Маслёнщик зальёт лампы","The oilman fills the lamps"),t("+6 заряда в первом бою","6 charge in your first fight")],
		[t("Травница соберёт аптечку","The herbalist packs a remedy"),t("+8 здоровья перед первым боем","8 health before your first fight")]]
	var pictures:=[27,27,15,29,19]
	stamp("coin",32,y+4,26,26)
	label(t("В кошеле · %d","In your purse · %d")%S.money,68,y-4,300,42,21,GOLD,true)
	label(t("В городе снова огонь. У прилавка трое.","The town has its fire back. Three have come to the counter."),30,y+34,478,30,17,MUTED)
	var cy:=y+70
	for id in S.offers:
		var deal:Array=Caravan.OFFERS[id]
		var served:bool=id in S.served
		var price:=t("%d монет","%d coins")%deal[1]
		var detail:String=t("Сделка состоялась","Deal struck")+"  ✓" if served else price+"  →  "+str(names[id][1])
		row_card(pictures[id],names[id][0],detail,cy,func():
			if g.trade(id): tone("win")
			render(),g.offer_open(id))
		cy+=101
	label(t("Монеты не переходят в новый забег. Потрать их здесь.","Coins do not carry into a new run. Spend them here."),30,cy,478,30,16,MUTED)

func workshop_upgrades(y:float) -> void:
	var names:={"hull":[t("Крепкий панцирь","Sturdy shell"),t("+4 к здоровью Мары","+4 to Mara’s health")],
		"purse":[t("Тугой кошель","Heavy purse"),t("+3 монеты в начале забега","+3 coins at the start of a run")],
		"oil":[t("Запас масла","Oil reserve"),t("+3 заряда в начале забега","+3 charge at the start of a run")],
		"hook":[t("Четвёртый крючок","A fourth hook"),t("В сумке помещается 4 реликвии","Carry four relics instead of three")]}
	var icons:={"hull":"heart","purse":"coin","oil":"","hook":"seal"}
	var cy:=y
	for entry in Caravan.UPGRADES:
		var key:String=entry[0]
		var levels:int=entry[1].size()
		var level:=g.upgrade(key)
		var cost:=g.upgrade_cost(key)
		var b:=button("",24,cy,492,68,func():
			if g.buy_upgrade(key): tone("win")
			render())
		b.disabled=cost<0 or S.wax<cost
		b.accessibility_name=names[key][0]
		if icons[key]=="": token(3,38,cy+12,44)
		else: stamp(icons[key],40,cy+14,40,40,Color("#a64330") if key=="hull" else GOLD)
		label(names[key][0],96,cy+4,300,32,21,CREAM if cost>=0 else MUTED,true)
		label(names[key][1],96,cy+34,300,28,17,Color("#3e2d21"))
		for k in levels:
			plate(410+k*16,cy+12,11,11,GOLD if k<level else Color("#f5f1e8"),Color("#9b8564"),4)
		label(t("Готово","Done") if cost<0 else "◈ %d"%cost,400,cy+28,104,34,20,MUTED if cost<0 else (GOLD if S.wax>=cost else Color("#a68159")),true,HORIZONTAL_ALIGNMENT_RIGHT)
		cy+=76
	if S.get("best_endless",0)>0:
		label(t("Рекорд бесконечной дороги: %d","Endless road record: %d")%S.best_endless,30,cy,478,32,19,GOLD)

func scene_picture(texture:Texture2D,x:float,y:float,w:float,h:float) -> TextureRect:
	var picture:=TextureRect.new()
	picture.texture=texture
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pos(picture,x,y,w,h)
	return picture

func round_glass(picture:TextureRect) -> void:
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://game/round_glass.gdshader")
	glass.set_shader_parameter("diameter",picture.size.x)
	picture.material=glass
	stamp("bezel",picture.position.x-6,picture.position.y-6,picture.size.x+12,picture.size.y+12)

func camp_link(words:String,detail:String,icon:int,y:float,action:Callable) -> void:
	var link:=button(words,26,y,488,82,action,false,24)
	link.decoration=false
	link.alignment=HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal","hover","pressed"]:
		var bg:=Color("#e2e9ec") if state=="normal" else Color("#ebf0f2")
		var style:=skin(bg,Color("#9e8861"),12,1)
		style.content_margin_left=96
		style.content_margin_bottom=25
		link.add_theme_stylebox_override(state,style)
	link.add_theme_font_override("font",DISPLAY_FACE)
	round_glass(art(icon,39,y+12,57,57,false))
	label(detail,122,y+41,326,29,17,Color("#423124"))
	label("›",465,y+3,35,70,33,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER)

func camp_toggle(words:String,key:String,y:float,x:=30.0,w:=480.0) -> void:
	var row:=preload("res://game/camp_switch.gd").new()
	row.toggle_mode=true
	row.button_pressed=S.get(key,true)
	row.text=words
	row.focus_mode=Control.FOCUS_NONE
	row.alignment=HORIZONTAL_ALIGNMENT_LEFT
	row.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	row.add_theme_font_override("font",SIGN_FACE)
	row.add_theme_font_size_override("font_size",22)
	row.add_theme_color_override("font_color",Pal.tc(CREAM))
	row.add_theme_color_override("font_pressed_color",Pal.tc(CREAM))
	for state in ["normal","hover","pressed","hover_pressed"]:
		var bg:=Color(0.942,0.913,0.858,0) if state in ["normal","pressed"] else Color("#e2ebec")
		row.add_theme_stylebox_override(state,skin(bg,Color.TRANSPARENT,3,0))
	row.toggled.connect(func(enabled:bool):
		S[key]=enabled
		if key=="dark": S.theme_chosen=true
		g.persist()
		tone("tap")
		render())
	pos(row,x,y,w,55)
	plate(x+7,y+55,w-14,1,Color("#f6f2e9"))

func pause_screen() -> void:
	var fighting:bool=S.screen=="battle"
	var y:=H-558.0-(94.0 if fighting else 0.0)
	var base:=Color("#e0e7ea")
	var side:=minf(430,y-129)
	var py:=(y-98-side)*0.5
	wash(16,16,508,y-22,[Color("#e7ecef"),Color("#dee5e9")])
	var portrait:=scene_picture(preload("res://art/awning_rest.webp"),(540-side)/2,py+5,side,side)
	round_glass(portrait)
	if S.fx: fireflies(Rect2(248,py+side*0.62,42,side*0.14))
	label(t("Передышка","A moment’s rest"),25,y-88,490,65,41,Color("#3f2e22"),true,HORIZONTAL_ALIGNMENT_CENTER)
	for x in [32,428]: stamp("hinge",x,y-12,80,10)
	camp_link(t("Дорожный журнал","Road journal"),t("Письма и истории с дороги","Letters and roadside stories"),27,y,func():overlay="journal";render())
	var controls:=y+96
	if fighting:
		camp_link(t("Памятка Мары","Mara’s field guide"),l(Road.TOWNS[g.district()]),14,controls,func():open_rules("pause"))
		controls+=94
	camp_toggle(t("Звук","Sound"),"sound",controls)
	camp_toggle(t("Треск огня и ветер","Crackling fire and wind"),"ambience",controls+57)
	camp_toggle(t("Тряска и вспышки","Shake and flashes"),"fx",controls+114)
	camp_toggle(t("Тёмная тема","Dark theme"),"dark",controls+171)
	controls+=114
	label(t("Язык","Language"),37,controls+121,133,53,22,CREAM)
	for i in 2:
		var words:String=["Русский","English"][i]
		var lang:=button(words,199+i*151,controls+122,148,49,func():
			if S.lang!=i: language(),false,19)
		lang.decoration=false
		for state in ["normal","hover","pressed"]:
			var chosen:bool=S.lang==i
			var bg:=Color("#f7f4ec") if chosen else base
			if state=="pressed": bg=bg.lightened(0.12)
			lang.add_theme_stylebox_override(state,skin(bg,GOLD if chosen else Color("#f8f4ed"),4,1))
		lang.add_theme_color_override("font_color",Pal.tc(Color("#3c2c20") if S.lang==i else MUTED))
	label(t("Сложность","Difficulty"),37,controls+178,150,53,22,CREAM)
	var levels:=[t("Очаг","Hearth"),t("Дорога","Road"),t("Буря","Storm")]
	for i in 3:
		var level:=button(levels[i],199+i*101,controls+179,98,49,func():
			S.difficulty=i
			g.persist()
			render(),false,18)
		level.decoration=false
		var chosen:bool=int(S.get("difficulty",1))==i
		for state in ["normal","hover","pressed"]:
			var bg:=Color("#f7f4ec") if chosen else base
			if state=="pressed": bg=bg.lightened(0.12)
			level.add_theme_stylebox_override(state,skin(bg,GOLD if chosen else Color("#f8f4ed"),4,1))
		level.add_theme_color_override("font_color",Pal.tc(Color("#3c2c20") if chosen else MUTED))
	button(t("Продолжить","Continue")+"   ›",26,controls+251,488,66,func():overlay="";render(),true,24)

func open_rules(origin:String) -> void:
	rules_from=origin
	rules_tab=0
	rules_item=0
	overlay="rules"
	render()

func show_rules() -> void:
	var py:=minf(495,H-631)
	var d:=g.district()
	var colors:=[Color("#a65c30"),Color("#423023"),Color("#789d39"),Color("#33a2a3"),Color("#a68130")]
	var pieces:=[t("Угли","Coals"),t("Щиты","Shields"),t("Листья","Leaves"),t("Капли","Drops"),t("Шестерни","Gears")]
	var specials:=[t("Луч","Beam"),t("Взрыв","Blast"),t("Призма","Prism")]
	var item:=clampi(rules_item,0,4)
	var name:String=pieces[item]
	var ink:Color=colors[item]
	var detail:String=[t("Атака","Attack"),t("Защита","Defence"),t("Лечение","Healing"),t("Заряд","Charge"),t("Запасы","Supplies")][item]
	var picture:=-1
	var piece:=item
	if rules_tab==1:
		name=specials[clampi(item,0,2)]
		piece=[0,2,3][clampi(item,0,2)]
		ink=colors[piece]
		detail=t("Особая фишка","Special tile")
	elif rules_tab==2:
		picture=foe_art(S.guard,S.chief)
		name=foe_name(S.guard,S.chief)
		detail=l(Road.TOWNS[d])
		ink=Color("#884620")
	elif rules_tab==3:
		picture=28+int(S.tool)
		name=l(Road.TOOLS[S.tool])
		detail=t("Инструмент Мары","Mara’s tool")
		ink=GOLD
	# The top of the case holds the current specimen, with controls on the shelf below.
	var interior:=art(31,8,7,524,py-77,false)
	interior.modulate=Color("#686064")
	wash(8,7,524,py-77,[Color("#dce3e899"),Color("#dde6e8e8")],false)
	label(t("Памятка Мары","Mara’s field guide"),28,15,486,50,31,CREAM,true)
	var side:=clampf(py-162,106,210)
	var cy:=(py-64+65)*0.5
	var x:=30.0
	var sy:=cy-side*0.5
	stamp("socket",x,sy,side,side,ink)
	if picture>=0: round_glass(art(picture,x+side*0.12,sy+side*0.12,side*0.76,side*0.76,false))
	else:
		token(piece,x+side*0.13,sy+side*0.13,side*0.74)
		if rules_tab==1:
			var badge:=side*0.27
			stamp("special_mark",x+side*0.68,sy+side*0.67,badge,badge,ink).set_meta("kind",item)
	var tx:=x+side+18
	label(detail,tx,cy-59,515-tx,39,20,ink.lightened(0.25))
	label(name,tx,cy-20,515-tx,79,31,CREAM,true)
	var tabs:=[t("Фишки","Tiles"),t("Особые","Specials"),t("Страж","Foe"),t("Сумка","Bag")]
	for i in tabs.size():
		var tab:=button(tabs[i],15+i*128,py-62,124,52,func():rules_tab=i;rules_item=0;render(),rules_tab==i,21)
		tab.decoration=false
	stamp("enamel",10,py,520,H-py-104)
	wash(20,py+10,500,H-py-124,[Color("#e4ebed"),Color("#dee6e9")])
	match rules_tab:
		0: guide_tiles(py)
		1: guide_specials(py)
		2: guide_enemy(py)
		3: guide_pack(py)
	button(t("Вернуться","Return")+"   ›",24,H-91,492,63,back,true)

func guide_tiles(y:float) -> void:
	var names:=[t("Угли","Coals"),t("Щиты","Shields"),t("Листья","Leaves"),t("Капли","Drops"),t("Шестерни","Gears")]
	for i in 5:
		var b:=button(" ",29+i*98,y+23,88,80,func():rules_item=i;render(),rules_item==i)
		b.decoration=false
		b.accessibility_name=names[i]
		token(i,41+i*98,y+32,63)
	var i:=clampi(rules_item,0,4)
	plate(29,y+131,482,124,Color("#dfe7ea"),Color("#ab8754"),14,2)
	label(t("Три в ряд","Three in a row"),50,y+141,442,41,24,GOLD,true)
	for k in 3: token(i,48+k*51,y+188,46)
	var effects:=[t("%d урона","%d damage")%g.coal_hit(3*g.coal_damage()),t("+%d брони","%d armour")%(5 if 0 in S.relics else 3),t("до 3 здоровья","up to 3 health"),t("до 3 заряда","up to 3 charge"),t("+3 монеты","3 coins")]
	label("→   "+effects[i],211,y+179,278,60,28,CREAM,true)
	var advice:=[t("Угли бьют сразу. Четыре в ряд ещё и оставят на поле особую фишку.","Coals hit immediately. Four in a row also leave a special tile."),t("Броня примет следующий удар. Урона щиты не наносят — собирай их, когда удар близко.","Armour absorbs the next strike. Shields deal no damage, so gather them when a strike is near."),t("Листья залечивают раны Мары. Урона не наносят.","Leaves mend Mara’s wounds. They deal no damage."),t("За шесть капель можно один раз применить инструмент. Подержи его кнопку, чтобы узнать, как он работает.","Six drops power one tool use. Hold the tool button to see what it does."),t("Монеты пригодятся в кузнице. Проехать мимо можно бесплатно.","Spend your coins at the forge, or keep them and take another road.")]
	label(advice[i],38,y+270,464,121,23,CREAM)
	var count:=0
	for value in g.board.tiles:
		if g.board.color_of(value)==i: count+=1
	label(t("На поле сейчас","On the board"),38,y+395,216,36,20,GOLD,true)
	label(names[i]+"   ×%d"%count,38,y+433,216,46,23,CREAM)
	if S.get("orders_done",0)<S.get("orders",[]).size():
		var wanted:int=S.orders[S.orders_done]
		label(t("Талон за заказ","Forge voucher"),264,y+395,230,36,20,GOLD,true)
		token(wanted,262,y+432,42)
		label(t("Собери %s","Match %s")%l(Road.COLORS[wanted]),310,y+426,189,57,20,CREAM)

func guide_specials(y:float) -> void:
	var names:=[t("Луч","Beam"),t("Взрыв","Blast"),t("Призма","Prism")]
	for i in 3:
		button(names[i],28+i*164,y+22,155,55,func():rules_item=i;render(),rules_item==i,20)
	var i:=clampi(rules_item,0,2)
	label(t("Как собрать","Match shape"),33,y+91,263,39,22,GOLD,true)
	label(t("Действие","Effect"),317,y+91,184,39,22,GOLD,true)
	var patterns: Array=[[[0,1],[1,1],[2,1],[3,1]],[[0,0],[1,0],[2,0],[1,1],[1,2]],[[0,1],[1,1],[2,1],[3,1],[4,1]]]
	for point in patterns[i]:
		var x:float=34+point[0]*52
		var ty:float=y+144+point[1]*50
		plate(x,ty,49,49,TEAL,Color("#a2875d"),5)
		token([0,2,3][i],x+1,ty+1,47)
	var preview:=Control.new()
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pos(preview,324,y+141,158,158)
	var squares:=[]
	var target_color:=2
	for row in 5:
		for col in 5:
			var idx:=row*5+col
			var sample_color: int=(col*2+row)%5
			var square:=ColorRect.new()
			square.color=Pal.tc(Color("#f6f1e8"))
			square.mouse_filter=Control.MOUSE_FILTER_IGNORE
			preview.add_child(square)
			square.position=Vector2(col,row)*30
			square.size=Vector2(28,28)
			var piece:=token(sample_color,0,0,26)
			piece.reparent(square,false)
			piece.position=Vector2.ONE
			if (i==0 and row==2) or (i==1 and absi(row-2)<2 and absi(col-2)<2) or (i==2 and (col*2+row)%5==target_color): squares.append([square,idx])
	var demo:=button(t("Испытать","Try it"),314,y+298,178,49,func():
		tone("match")
		for entry in squares:
			var sq:ColorRect=entry[0]
			var tween:=sq.create_tween()
			tween.tween_property(sq,"modulate:a",0.12,0.12 if S.fx else 0)
			tween.tween_interval(0.8)
			tween.tween_property(sq,"modulate:a",1.0,0.18 if S.fx else 0),true,17)
	demo.accessibility_name=t("Показать действие фишки","Preview the special tile")
	var notes:=[t("Собери четыре фишки в линию. Луч очистит ряд или столбец — направление видно на самой фишке.","Match four in a line. The mark on the beam shows whether it clears a row or column."),t("Собери две тройки одного цвета буквой Т или Г. Взрыв заденет соседние клетки.","Cross two lines of one colour in a T or an L. The blast clears nearby tiles."),t("Пять в одну линию дают призму. Поменяй её с обычной фишкой, чтобы убрать с поля весь её цвет.","Five in a line make a prism. Swap it with a plain tile to clear that colour.")]
	label(notes[i],35,y+352,465,99,22,CREAM)
	label(t("Две особые рядом? Поменяй их местами.","Two specials side by side? Swap them."),35,y+463,465,53,19,GOLD)

func guide_enemy(y:float) -> void:
	var d:=g.district()
	plate(29,y+26,482,139,Color("#f5efe5"),Color("#97643f"),14,2)
	stamp("strike",45,y+46,41,43,Color("#885020"))
	label(intent_text(),104,y+37,383,56,26,CREAM,true)
	label(turn_phrase(S.intent)+t("   ·   Урон %d","   ·   %d damage")%g.forecast_damage()+(t(" · тяжёлый"," · heavy") if g.heavy_next() else ""),104,y+102,382,47,21,GOLD)
	label(l(Road.RULES[d]),36,y+185,466,111,24,CREAM)
	if S.chief:
		label(t("Вторая фаза","Second phase"),35,y+317,466,49,25,GOLD,true)
		label(l(Road.PHASES[d]),35,y+372,465,130,22,CREAM)
	elif S.guard>=0:
		label(t("Повадка стража","The guard’s tell"),35,y+317,466,49,25,GOLD,true)
		label(l(Guards.TACTICS[S.guard]),35,y+372,465,130,22,CREAM)
	else:
		label(t("До следующего удара","Before the next strike"),35,y+317,466,49,25,GOLD,true)
		label(t("Каждый третий удар тяжёлый: в полтора раза сильнее, а замах на ход дольше. Смертельный удар один раз оставит Маре 1 здоровье — это последний уголёк.","Every third strike is heavy: half as strong again, with one more turn to wind up. Once, a deadly strike leaves Mara on 1 health. That is the last ember."),35,y+372,465,130,21,CREAM)

func guide_pack(y:float) -> void:
	var id:int=S.tool
	plate(29,y+26,482,98,Color("#e0e8eb"),Color("#9f8a60"),14,2)
	token(3,40,y+41,61)
	label(t("Применений · %d","Uses ready · %d")%int(S.charge/6),117,y+31,365,45,26,CREAM,true)
	label(t("Заряд %d/18 · за применение 6","Charge %d/18 · each use costs 6")%S.charge,118,y+76,365,34,19,GOLD)
	label(l(Road.TOOL_HELP[id]),36,y+140,464,76,23,CREAM)
	label(t("Реликвии в дороге","Your travelling relics"),36,y+232,465,48,25,GOLD,true)
	if S.relics.is_empty():
		label(t("Пока пусто. На развилке загляни в ящик с товарами и выбери, что взять с собой.","Empty for now. Look in the relic drawer on the road and choose what to carry."),36,y+291,462,101,22,CREAM)
		return
	for i in S.relics.size():
		var b:=button(" ",32+96*i,y+287,85,81,func():rules_item=i;render(),rules_item==i)
		b.accessibility_name=l(Road.RELICS[S.relics[i]][0])
		relic_cutout(S.relics[i],39+96*i,y+291,70)
	var relic:int=S.relics[clampi(rules_item,0,S.relics.size()-1)]
	label(l(Road.RELICS[relic][0]),36,y+378,464,44,23,GOLD,true)
	label(l(Road.RELICS[relic][1]),36,y+426,465,83,20,CREAM)

func journal() -> void:
	var entries:=[]
	for route in range(23,-1,-1):
		var district:=int(route/3)
		if route%3==2:
			if district in S.letters: entries.append(district)
		else:
			var memory:=Mara.FIRST_STOP+district*2+route%3
			if memory in S.memories: entries.append(memory)
			if route%3==0 and Mara.ARRIVAL+district in S.memories: entries.append(Mara.ARRIVAL+district)
	if S.ending>=0: entries.push_front(Mara.EPILOGUE)
	entries.append(-1)
	var per_page:=4
	var pages:=ceili(entries.size()/float(per_page))
	journal_page=clampi(journal_page,0,pages-1)
	var shown:=entries.slice(journal_page*per_page,journal_page*per_page+per_page)
	var y:=clampf(H-470-67*shown.size(),236,H*0.52)
	room(27,t("Письма у огня","Letters by firelight"),t("Дорожный журнал","Road journal"),y,"seal",false)
	button(t("О Маре","About Mara"),384,16,136,47,func():replay=Mara.PROFILE;book_page=0;overlay="read";render(),false,18)
	stamp("enamel",12,y+7,516,H-y-21)
	var cy:=y+31
	for i in shown.size():
		var id:int=shown[i]
		var name:=t("Детский фонарь","The child’s lantern")
		if Mara.is_stop(id): name=Mara.title(id,S.lang)
		elif Mara.is_arrival(id): name=t("У ворот · ","At the gate · ")+l(Road.TOWNS[id-Mara.ARRIVAL])
		elif id==Mara.EPILOGUE: name=t("Эпилог","Epilogue")
		elif id>=0: name=l(Road.TOWNS[id])
		var featured:=i==0
		var height:=clampf(H-cy-177-(shown.size()-1)*88,174,320) if featured else 73.0
		var envelope:=button(" ",28,cy,484,height,func():replay=id;book_page=0;overlay="read";render())
		envelope.accessibility_name=name
		if featured:
			stamp("page",35,cy+3,470,height-13)
			stamp("seal",48,cy+19,40,40)
			label(name,99,cy+10,383,50,27,CREAM,true)
			var frames:=comic_frames(id)
			var frame:Array=frames[0] if id<0 else frames.back()
			var words:=label(str(frame[1+S.lang]),54,cy+62,430,height-105,21,CREAM)
			words.add_theme_font_override("font",TEXT_FACE)
			label(t("Раскрыть  ›","Unfold  ›"),54,cy+height-49,425,32,18,COPPER,true,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			stamp("seal",45,cy+17,37,37)
			label(name,99,cy+7,346,56,23,CREAM,true)
			label("›",451,cy+8,40,55,29,GOLD,true)
		plate(32,cy+height-6,476,5,Color("#927344"))
		cy+=height+15
	if pages>1: button(t("Ящик","Drawer")+"  %d / %d   ›"%[journal_page+1,pages],25,H-155,490,47,func():journal_page=(journal_page+1)%pages;render())
	button(t("К привалу","Back to camp"),25,H-90,490,64,func():overlay="pause";render(),true)

func finale() -> void:
	var choosing:bool=S.screen=="choice"
	var ah:=minf(595,H-462)
	room(11 if choosing else 24+int(S.ending),t("Наше обещание","Our promise") if choosing else t("Рассвет","Daybreak"),t("Последняя страница","The last page"),ah,"flame",false)
	stamp("page",13,ah+9,514,177)
	var words:=t("«Если понесём огонь дальше, кто останется у детских кроватей?» Ян вложил Маре в ладонь ключ от колпака.","“If we carry the flame on, who will keep watch over the cradles?” Jan put the key to the dome in Mara’s hand.") if choosing else l(Road.ENDINGS[S.ending])
	label(words,34,ah+19,471,145,24,CREAM,true)
	if choosing:
		if S.decisions.has(Mara.MAIL):
			var reply:=t("У кроватки лежала знакомая жестянка с фитилями. Ещё полная.","The familiar wick tin stood beside the cradle. Still nearly full.") if S.decisions[Mara.MAIL]==0 else t("Сестра узнала Яна. «Сегодня моя смена. Ступайте, я побуду с ними».","The nurse recognised Jan. “My shift tonight. Go on. I’ll stay with them.”")
			label(reply,34,ah+192,471,71,20,CREAM)
		button(t("Разделить огонь между городами","Share the flame among the towns"),24,H-167,492,62,func():g.finish(0);render(),true,20)
		button(t("Оставить очаг и возить лампы","Keep the hearth and carry lamps"),24,H-90,492,62,func():g.finish(1);render(),false,20)
	else:
		var total:=0.0
		for seconds in S.time_log: total+=seconds
		var minutes:=maxi(1,roundi(total/60.0))
		var spent:=t("%d ч %d мин","%d h %d min")%[minutes/60,minutes%60] if minutes>=60 else t("%d мин","%d min")%minutes
		label(t("Побед: %d · Городов с огнём: %d · В пути: %s","Victories: %d · Towns lit: %d · On the road: %s")%[S.won,S.letters.size(),spent],26,H-221,488,65,19,GOLD)
		button(t("Титры и благодарности","Credits and acknowledgements"),25,H-157,490,49,func():overlay="colophon";render(),false,18)
		button(t("Отправиться в путь","Set out on the endless road"),24,H-90,492,64,func():S.screen="shop";g.persist();render(),true)

func colophon() -> void:
	var y:=minf(315,H*0.28)
	room(1,t("Титры","Credits"),t("Лавка последнего огня","The Last Ember Shop"),y,"flame",false)
	label(t("Спасибо, что довезли огонь.","Thank you for carrying the flame."),28,y+15,484,69,28,CREAM,true)
	var notes:=RichTextLabel.new()
	notes.add_theme_font_override("normal_font",TEXT_FACE)
	notes.add_theme_font_size_override("normal_font_size",19)
	notes.add_theme_color_override("default_color",Pal.tc(CREAM))
	notes.selection_enabled=true
	notes.text=t("Игра создана на Godot Engine. Иллюстрации для лавки, городов и героев сделаны с помощью генерации изображений.\n\nШрифты лавки — Caveat и Lora.\n\nЛицензии\n\n","Built with Godot Engine. The shop, towns and characters were illustrated with the help of image generation.\n\nThe shop is lettered in Caveat and Lora.\n\nLicences\n\n")
	notes.text+=Engine.get_license_text()+"\n\nKurale · Literata\n"+FileAccess.get_file_as_string("res://art/type/OFL.txt")
	pos(notes,29,y+99,482,H-y-213)
	button(t("К эпилогу","Back to the epilogue"),25,H-90,490,64,back,true)


