extends RefCounted

const Board = preload("res://game/board.gd")
const Road = preload("res://game/road.gd")
const Mara = preload("res://game/mara.gd")
const Guards = preload("res://game/road_guards.gd")
const MAX_HP := 32
const COST := 6
const START_RELICS := [0,2,3]
const BREAD_HEAL := 6
const RELIC_COUNT := 16
# Enemy health multiplier and strike bonus for each difficulty: warm hearth, the road, the storm.
const DIFFICULTY_HP := [0.8,1.0,1.35]
const DIFFICULTY_POWER := [0,4,5]
# Workshop upgrades bought with wax: key, wax cost per level.
const UPGRADES := [["hull",[4,7]],["purse",[3,5]],["oil",[4]],["hook",[9]]]
# Guards have more health than in 2.0 so a fight lasts three or four strikes, not two.
const FOE_HP := 1.9
# Every third strike is a heavy one: half as strong again, and it takes a turn longer to wind up.
const HEAVY_EVERY := 3
const STRIKE := 10
# A chief that also guards ice, mail, beacons or a drum has this share of a plain chief's health:
# the objective is half the fight, so the health bar should not be all of it.
const CHIEF_OBJECTIVE_HP := 0.8
# The drum chief only has to be outlasted for three strikes, so the fight is all health bar and drum.
const CHIEF_DRUM_HP := 0.65
# Customers at the counter after a finished route: what they pay with, how much, what they give, how much.
const OFFERS := [["money",5,"wax",1],["money",9,"wax",2],["money",4,"guard",6],["money",5,"charge",6],["money",5,"heal",8]]
var board := Board.new()
var dry := false
var file_base := "user://caravan"
var sequence := 0
var s := {}
var last_procs := []
var report := {}

func fresh() -> void:
	board.rng.randomize()
	s = {"screen":"comic","lang":0,"fx":true,"sound":true,"ambience":true,"dark":false,"theme_chosen":false,"seen_intro":false,"comic":-1,"page":0,
		"unlocked":0,"wax":0,"repairs":0,"selected_tool":0,"kit":-1,"ending":-1,"letters":[],
		"memories":[],"decisions":{},"next_guard":0,"story_return":"shop",
		"route":0,"step":0,"endless":0,"hp":MAX_HP,"armor":0,"money":0,"charge":6,"relics":[],
		"stats":{},"run_wax":0,"turn":0,"tutorial":0,"run_active":false,"last_path":"road",
		"won":0,"timed":false,"timer":0.0,"bonus":0,"reward":[],"tiles":[],"rng":board.rng.state,
		"difficulty":1,"upgrades":{},"best_endless":0,"offers":[],"served":[],"next_charge":0,"next_heal":0,"tips":[]}
	s.time_log=[0.0,0.0,0.0,0.0]
	new_run(false)
	s.screen = "comic"

func persist() -> void:
	if dry: return
	s.tiles = board.tiles.duplicate()
	s.rng = board.rng.state
	var payload := var_to_bytes(s)
	var f := FileAccess.open(file_base+str((sequence+1)%2)+".sav",FileAccess.WRITE)
	if f == null:
		push_error("Cannot write caravan save")
		return
	sequence += 1
	f.store_var([sequence,payload,payload.hex_encode().sha256_text()])
	f.flush()

func restore() -> bool:
	for i in 2:
		var path := file_base+str(i)+".sav"
		if not FileAccess.file_exists(path):
			continue
		var f := FileAccess.open(path,FileAccess.READ)
		if not f:
			continue
		var v = f.get_var()
		if v is Array and v.size()==3 and v[0] > sequence and v[1] is PackedByteArray and v[1].hex_encode().sha256_text()==v[2]:
			var data = bytes_to_var(v[1])
			if data is Dictionary and data.has("tiles"):
				sequence = v[0]
				s = data
	if s.is_empty():
		fresh()
		return false
	s.merge({"orders":[],"orders_done":0,"clock_spent":false,"time_log":[0.0,0.0,0.0,0.0],"guard":-1,"countered":false},false)
	if not s.has("memories"):
		s.memories=[]
		for route in mini(24,s.unlocked):
			if route%3!=2: s.memories.append(Mara.FIRST_STOP+2*int(route/3)+route%3)
	s.merge({"decisions":{},"next_guard":0,"story_return":"shop"},false)
	s.merge({"vouchers":0,"order_paid":false,"starter_drawer":false,"packed_bread":false,"battle_bread":false},false)
	s.merge({"dark":false,"theme_chosen":false})
	s.merge({"difficulty":1,"upgrades":{},"best_endless":0,"dealt":0,"lost_hp":0,"fight_waves":0},false)
	s.merge({"ember":true,"offers":[],"served":[],"next_charge":0,"next_heal":0,"tips":[]},false)
	s.merge({"ambience":true},false)
	board.tiles = s.tiles.duplicate()
	board.rng.state = s.rng
	return true

func upgrade(key:String) -> int:
	return int(s.get("upgrades",{}).get(key,0))

func upgrade_cost(key:String) -> int:
	for entry in UPGRADES:
		if entry[0]==key:
			var level:=upgrade(key)
			return -1 if level>=entry[1].size() else int(entry[1][level])
	return -1

func buy_upgrade(key:String) -> bool:
	var cost:=upgrade_cost(key)
	if cost<0 or s.wax<cost: return false
	s.wax-=cost
	if not s.has("upgrades"): s.upgrades={}
	s.upgrades[key]=upgrade(key)+1
	if key=="hull": s.hp+=4
	persist()
	return true

func max_hp() -> int:
	return MAX_HP+4*upgrade("hull")

func max_relics() -> int:
	return 3+upgrade("hook")

func district() -> int:
	return s.route / 3 if s.route < 24 else (s.route-24)%8

func rank_in_town() -> int:
	return s.route%3

func boss_stop() -> bool:
	return s.step==4 and (rank_in_town()==2 or s.route==0 or s.route>=24)

func guard_for(path:String) -> int:
	if boss_stop() or path=="lesson" or (s.route==0 and s.step==1): return -1
	if path=="elite": return district()
	if s.step==3:
		var night_patrol:bool=rank_in_town()!=0
		return district() if ((path=="road") == night_patrol) else -1
	if path=="clock": return district()
	if s.step==0: return -1
	if path=="road" and s.step==1: return -1
	if (s.step+rank_in_town())%2==1: return district()
	return -1

func new_run(save := true) -> void:
	s.merge({"route":s.unlocked,"step":0,"hp":max_hp(),"armor":0,"money":4+3*upgrade("purse"),"charge":6+3*upgrade("oil"),"relics":[],
		"stats":{},"run_wax":0,"turn":0,"run_active":true,"won":0,"tool":s.selected_tool,
		"last_path":"road","timed":false,"timer":0.0,"bonus":0,"tutorial":0,"screen":"map","guard":-1,"countered":false,
		"vouchers":0,"order_paid":false,"starter_drawer":false,"packed_bread":false,"battle_bread":false,"ember":true},true)
	s.branch=""
	s.offers=[]
	if s.kit >= 0:
		s.relics.append(s.kit)
	elif s.seen_intro or s.unlocked>0:
		open_starter_drawer()
	# with the starter drawer open, the town greets Mara once she has packed
	if s.screen=="map": greet_town()
	if save:
		persist()

# The first time Mara reaches a town, its arrival scene plays before the road.
func greet_town() -> void:
	if s.route<24 and s.route%3==0 and s.step==0 and district()>0:
		open_memory(Mara.ARRIVAL+district(),"map")

func shuffled(list: Array) -> Array:
	var result := list.duplicate()
	for j in range(result.size()-1,0,-1):
		var k := board.rng.randi_range(0,j)
		var v = result[j]
		result[j] = result[k]
		result[k] = v
	return result

func start_tutorial() -> void:
	battle("lesson",false)
	s.tutorial = 1
	# Authored three-move sequence with deterministic refills; the campaign keeps its own stream.
	s.road_rng=board.rng.state
	board.tiles=[
		1,4,3,3,1,3,4,
		0,0,2,0,0,1,3,
		0,1,4,3,2,2,1,
		1,0,0,25,0,0,1,
		1,2,4,0,0,1,2,
		4,3,1,2,2,0,0,
		0,0,4,1,1,0,0]
	board.rng.state=-4246938649784274220
	s.lesson_path=[[11,18],[12,13],[4,5]]
	s.screen = "battle"
	persist()

func battle(path: String,save := true) -> void:
	s.last_path = path
	var d := district()
	var elite: bool = s.step == 4 or path == "elite"
	var chief:=boss_stop()
	var practice: bool = s.step==0 and rank_in_town()==0 and s.route<24
	var rule := d
	# The first real fight after the lesson teaches only coals, shields, leaves and the announced strike;
	# the town's own rule (the bell) waits for the next one.
	var first_fight: bool = s.route==0 and s.step==1 and path!="lesson"
	if first_fight: rule = -1
	var objective := "fight"
	if path != "lesson":
		match rule:
			3: objective = "ice"
			4: objective = "cargo"
			5: objective = "beacon"
			6: objective = "survive"
		if not elite and ((d==2 and s.step==0) or (s.step==0 and s.route%3==1)):
			objective = "lantern"
	var hp := 42 + d*5 + (18 if elite else 0) + (20 if chief else 0)
	if s.route == 0 and not elite:
		hp = 18
	elif path!="lesson":
		hp = roundi(hp*FOE_HP*DIFFICULTY_HP[int(s.get("difficulty",1))]*chief_share(chief,objective))
	s.merge({"screen":"battle","enemy":hp,"max_enemy":hp,"elite":elite,"chief":chief,"practice":practice,
		"intent":3 if practice else 2,"power":maxi(2,STRIKE+d/2+(2 if elite else 0)+DIFFICULTY_POWER[int(s.get("difficulty",1))]),"phase":1,"rule":rule,"first_fight":first_fight,
		"mark":board.rng.randi_range(8,40),"seal":board.rng.randi_range(0,4),"objective":objective,
		"progress":0,"needed":3,"cargo":straps_for(elite),"straps":straps_for(elite),"ice":[9,25,38],"beacons":[36,24,12],"vines":[],
		"gravity":1 if rule==2 else 0,"tide_step":0,"turn":0,"tutorial":0,"armor":0,"hits":0,"interrupted":false,
		"timed":path=="clock","timer":100.0,"bonus":0,"procs":[],"extra_rule":-1,
		"guard":guard_for(path),"countered":false,"dealt":0,"lost_hp":0,"fight_waves":0},true)
	if s.route >=24:
		s.extra_rule=[0,1,2,7][(s.route-24)/2%4]
		if s.extra_rule==rule: s.extra_rule=[1,2,7,0][(s.route-24)/2%4]
		if s.extra_rule==2: s.gravity=1
	s.orders=[]
	s.orders_done=0
	s.order_paid=false
	s.battle_bread=s.packed_bread
	s.packed_bread=false
	if path!="lesson" and objective in ["fight","cargo"]:
		if s.route==0 and s.step==1: s.orders=[4]
		else: s.orders=shuffled([0,1,2,3,4]).slice(0,3 if elite else 2)
	if rule==3 and not practice:
		s.ice=shuffled([8,10,12,16,18,22,24,26,30,32,36,38,40]).slice(0,(9 if chief else 11) if elite else 9)
	if rule==5:
		# seven wicks to light in order, eight on an elite crossing, five at the chief who also has to fall;
		# a practice fight asks for two
		s.needed=(5 if chief else 8) if elite else 7
		s.beacons=shuffled([8,12,18,22,26,30,36,40]).slice(0,s.needed)
	if practice:
		s.needed=2
		if objective=="ice":
			s.ice = [9,38]
	board.generate()
	if objective=="lantern":
		board.tiles[3] = Board.LANTERN
		if board.moves(true).is_empty():
			board.shuffle_safe()
	s.reward = []
	s.clock_spent=false
	s.errand=0
	if path!="lesson" and s.next_guard>0:
		s.armor+=s.next_guard
		s.next_guard=0
	if path!="lesson":
		s.charge=mini(18,s.charge+s.get("next_charge",0))
		s.hp=mini(max_hp(),s.hp+s.get("next_heal",0))
		s.next_charge=0
		s.next_heal=0
	if path!="lesson" and 10 in s.relics:
		var oil:=mini(18-s.charge,6)
		s.charge+=oil
		s.stats[10]=s.stats.get(10,0)+oil
	if save: persist()

func chief_share(chief:bool,objective:String) -> float:
	if not chief: return 1.0
	if objective=="survive": return CHIEF_DRUM_HP
	return CHIEF_OBJECTIVE_HP if objective in ["ice","cargo","beacon"] else 1.0

# Mail straps: three on the road, five at an elite or the gate, one more in the storm where fights run longer.
func straps_for(elite:bool) -> int:
	return (5 if elite else 3)+int(int(s.get("difficulty",1))==2)

func rule_on(id: int) -> bool:
	return s.rule==id or s.extra_rule==id

func tool_legal(p: int) -> bool:
	if s.screen!="battle" or s.tutorial or s.charge<COST or p<0 or p>=49:
		return false
	var tile: int = board.tiles[p]
	match int(s.tool):
		0: return board.kind(tile)==0 and tile!=Board.LANTERN or (rule_on(0) and p==s.mark and tile!=Board.LANTERN)
		1: return true
		_: return board.kind(tile)==0 and tile>0 and tile<Board.LANTERN

func preview(p: int) -> Dictionary:
	if not tool_legal(p):
		return {}
	var copy := Board.new()
	copy.tiles = board.tiles.duplicate()
	copy.rng.state = board.rng.state
	var waves := copy.tool(s.tool,p,s.gravity)
	var counts := [0,0,0,0,0]
	var specials:=0
	for wave in waves:
		specials+=wave.made.size()
		for i in 5:
			counts[i]+=wave.counts[i]
	var breaks_tell:bool=s.guard>=0 and not s.countered and Guards.countered(s.guard,counts,waves.size(),true,specials)
	return {"tiles":copy.tiles,"counts":counts,"waves":waves.size(),"breaks_tell":breaks_tell}

# Plays the tool on a throwaway copy so the preview can show the real outcome, relics included.
func forecast_tool(p: int) -> Dictionary:
	if not tool_legal(p): return {}
	var copy=get_script().new()
	copy.dry=true
	copy.s=s.duplicate(true)
	copy.board.tiles=board.tiles.duplicate()
	copy.board.rng.state=board.rng.state
	copy.use_tool(p)
	var r:Dictionary=copy.report.duplicate()
	r.win=copy.s.screen=="victory"
	r.coins=maxi(0,copy.s.money-s.money)
	return r

func proc(id: int, n: int) -> void:
	if n<=0:
		return
	s.stats[id] = s.stats.get(id,0)+n
	if id not in last_procs:
		last_procs.append(id)

func touches(hit: Array, p: int) -> bool:
	for i in hit:
		if i==p or board.near(i,p):
			return true
	return false

func coal_damage() -> int:
	return 4 if 4 in s.relics and s.hp<=14 else 2

func coal_hit(raw:int) -> int:
	return maxi(0,raw-3) if s.guard==Guards.LYNX and not s.countered else raw

func has_errand() -> bool:
	return s.route<24 and rank_in_town()==1 and s.step==4

func errand_target() -> int:
	return 2 if district() in [0,7] else 1

func apply_turn(waves: Array, used_tool: bool, target := -1) -> void:
	var charges_before:int=s.charge
	var phase_before:int=s.phase
	var enemy_start:int=s.enemy
	var hp_start:int=s.hp
	report={"strike":false,"lost":0,"blocked":0,"charge":0,"phase":false,"canceled":false,"waves":waves.size(),"dealt":0,"healed":0,"armor":0}
	s.turn += 1
	last_procs = []
	s.interrupted = false
	var armor_start: int = s.armor
	var specials := 0
	var prisms := 0
	var extra_heal := 0
	var embers := 0
	var flare := 0
	var raw_heal := 0
	var shield_groups := 0
	var seal_colors := [false,false,false,false,false]
	var order_filled:=false
	var progress_before:int=s.progress
	var had_vines:bool=not s.vines.is_empty()
	var totals:=[0,0,0,0,0]
	for wave in waves:
		var c: Array = wave.counts
		if not order_filled and s.orders_done<s.orders.size() and c[s.orders[s.orders_done]]>=3:
			s.orders_done+=1
			order_filled=true
		embers += c[0]*2
		if 12 in s.relics and armor_start==0:
			embers += c[0]
			proc(12,c[0])
		if c[0]>=4 and 5 in s.relics:
			flare+=5
			s.hp=maxi(1,s.hp-3)
		s.armor += c[1]
		raw_heal += c[2]
		if c[1]:
			shield_groups += 1
		s.charge = mini(18,s.charge+c[3])
		s.money += c[4]
		specials += wave.made.size()
		for value in wave.made.values():
			prisms += int(board.kind(value)==4)
		var hit: Array = wave.hit
		if rule_on(0) and touches(hit,s.mark):
			s.interrupted = true
		if rule_on(1):
			if touches(hit,s.mark):
				s.interrupted = true
				s.vines.clear()
			for p in s.vines.duplicate():
				if p in hit:
					s.vines.erase(p)
					raw_heal += 2
		if rule_on(3):
			for p in s.ice.duplicate():
				if touches(hit,p) and s.progress-progress_before<(2 if s.chief else 1):
					s.ice.erase(p)
					s.progress+=1
		if rule_on(5) and s.progress < s.needed and s.progress-progress_before<(2 if has_errand() else 1) and touches(hit,s.beacons[mini(s.progress,s.beacons.size()-1)]):
			s.progress+=1
			s.interrupted=true
		for i in 5:
			totals[i]+=c[i]
			if c[i]>0: seal_colors[i]=true
	if rule_on(7) and seal_colors[s.seal] and (s.phase==1 or seal_colors[(s.seal+1)%5]):
		s.enemy-=5
		s.interrupted=true
	if used_tool and rule_on(0) and target==s.mark:
		s.interrupted=true
	if has_errand():
		var earned:=false
		match district():
			0,7: earned=s.interrupted
			1: earned=had_vines and s.interrupted
			2: earned=s.gravity!=0 and waves.size()>1
			3,5: earned=s.progress-progress_before>=2
		if earned: s.errand=mini(errand_target(),s.get("errand",0)+1)
	if coal_damage()==4:
		proc(4,embers)
		embers*=2
	var guard:int=s.guard
	if guard>=0 and not s.countered and Guards.countered(guard,totals,waves.size(),used_tool,specials):
		s.countered=true
		report.counter=guard
		match guard:
			Guards.BOAR: s.enemy-=4
			Guards.CRAB: s.enemy-=6
			Guards.SNAIL:
				s.enemy-=3
				if not s.ice.is_empty() and s.objective=="ice":
					s.ice.pop_front()
					s.progress+=1
	s.enemy-=coal_hit(embers)
	if 0 in s.relics:
		s.armor+=shield_groups*2
	if 1 in s.relics:
		var refund := mini(18-s.charge,int((s.armor-armor_start)/3))
		s.charge=mini(18,s.charge+refund)
		proc(1,refund)
	if 2 in s.relics:
		var added:=mini(18-s.charge,specials*3)
		s.charge+=added
		raw_heal+=prisms*4
		proc(2,added)
	if 3 in s.relics:
		var echo := maxi(0,waves.size()-1)*4
		s.enemy-=echo
		proc(3,echo)
	if 6 in s.relics and used_tool:
		s.charge=mini(18,s.charge+2)
		s.enemy-=3
		proc(6,3)
	if 9 in s.relics and totals[4]>0:
		s.enemy-=totals[4]
		proc(9,totals[4])
	if 13 in s.relics and specials:
		s.armor+=2*specials
		s.enemy-=2*specials
		proc(13,2*specials)
	if 7 in s.relics and specials and not s.get("clock_spent",false):
		s.clock_spent=true
		s.intent+=1
		proc(7,1)
	extra_heal = maxi(0,s.hp+raw_heal-max_hp())
	s.hp=mini(max_hp(),s.hp+raw_heal)
	if 5 in s.relics:
		s.enemy-=extra_heal+flare
		proc(5,extra_heal+flare)
	if 8 in s.relics and extra_heal>0:
		s.armor+=extra_heal
		proc(8,extra_heal)
	report.dealt=maxi(0,enemy_start-s.enemy)
	report.healed=maxi(0,s.hp-hp_start)
	report.armor=maxi(0,s.armor-armor_start)
	s.dealt=s.get("dealt",0)+report.dealt
	if waves.size()>s.get("fight_waves",0): s.fight_waves=waves.size()
	s.procs=last_procs.duplicate()
	if board.delivered and s.objective=="lantern":
		s.progress=1
	if s.tutorial:
		report.lit=s.tutorial==1
		s.tutorial+=1
		if s.tutorial==4:
			s.seen_intro=true
			s.tutorial=0
			s.step=1
			board.rng.state=s.get("road_rng",board.rng.state)
			battle("road",false)
		persist()
		return
	if s.chief and s.enemy*2<=s.max_enemy and s.phase==1:
		s.phase=2
		s.enemy=maxi(s.enemy,ceili(s.max_enemy*0.38))
		s.power+=2
		if rule_on(5):
			s.progress=maxi(0,s.progress-1)
		if rule_on(5) and s.progress<s.needed:
			var remaining: Array=s.beacons.slice(s.progress)
			remaining.reverse()
			s.beacons=s.beacons.slice(0,s.progress)+remaining
	if not complete():
		s.enemy=maxi(1,s.enemy)
		s.intent-=1
		if s.intent<=0:
			strike()
		elif s.interrupted and (rule_on(0) or rule_on(1) or rule_on(7)):
			s.intent=mini(5,s.intent+1)
			retarget()
	if rule_on(2):
		s.tide_step=s.get("tide_step",0)+1
		s.gravity = [1,0,2,0][s.tide_step%4] if s.phase==1 else [2,1,0][s.tide_step%3]
	if s.hp<=0 or (s.objective=="cargo" and s.cargo<=0):
		s.screen="defeat"
		s.run_active=false
	elif complete():
		win()
	s.procs=last_procs.duplicate()
	report.charge=maxi(0,s.charge-charges_before)
	report.phase=s.phase!=phase_before
	persist()

func retarget() -> void:
	s.mark=board.rng.randi_range(7,41)
	s.seal=(s.seal+1)%5

# The third strike, the sixth and so on. A practice fight has none.
func heavy_next() -> bool:
	return not s.tutorial and not s.practice and s.hits%HEAVY_EVERY==HEAVY_EVERY-1

func forecast_damage() -> int:
	if s.tutorial or (s.practice and s.hits==0): return 0
	var power:int=s.power
	if rule_on(1): power+=s.vines.size()
	if rule_on(4) and s.phase==2 and s.armor==0: power+=2
	if rule_on(6) and s.phase==2: power+=s.hits%2*2
	if heavy_next(): power=ceili(power*1.5)
	if s.guard==Guards.ROOK and s.countered: power=maxi(0,power-3)
	if s.guard==Guards.OWL and s.countered: return 0
	return power

func strike() -> void:
	var canceled: bool = s.interrupted and (rule_on(0) or rule_on(1) or rule_on(7))
	var power:int=0 if canceled else forecast_damage()
	# a wick lit on the strike turn takes half the blow, not all of it
	var softened: bool = not canceled and s.interrupted and rule_on(5) and power>0
	if softened: power=ceili(power/2.0)
	report.softened=softened
	if rule_on(0) and power>0:
		for p in 49:
			if absi(int(p/7)-int(s.mark/7)) < s.phase and board.kind(board.tiles[p])>0:
				board.tiles[p]=board.color_of(board.tiles[p])
	if rule_on(1) and not canceled:
		var shoots:=0
		# A shoot turns a neighbour into a leaf without introducing a free match.
		for p in shuffled([s.mark-1,s.mark+1,s.mark-7,s.mark+7]):
			if p<0 or p>=49 or not board.near(p,s.mark) or board.tiles[p]>=5 or p in s.vines:
				continue
			var old = board.tiles[p]
			board.tiles[p]=2
			if board.lines().is_empty():
				s.vines.append(p)
				shoots+=1
				if shoots>=s.phase: break
			else:
				board.tiles[p]=old
	if rule_on(3) and s.phase==2 and not s.ice.is_empty() and s.ice.size()<3:
		if s.mark not in s.ice:
			s.ice.append(s.mark)
	var blocked := mini(s.armor,power)
	report.strike=true
	report.blocked=blocked
	report.lost=power-blocked
	report.canceled=canceled
	if has_errand() and district()==6 and blocked==power and power>0: s.errand=1
	s.hp-=power-blocked
	s.lost_hp=s.get("lost_hp",0)+power-blocked
	if s.hp<=0 and s.get("ember",false):
		# The last ember: once between visits to the workshop a deadly strike leaves Mara standing.
		s.ember=false
		s.hp=1
		s.charge=mini(18,s.charge+COST)
		report.ember=true
	if rule_on(4) and blocked*4<power:
		# a strap holds while armour takes at least a quarter of the strike
		s.cargo-=2 if s.phase==2 and blocked==0 else 1
	if power>0:
		var kept:=int((s.armor-blocked)/2) if 11 in s.relics else 0
		s.armor=kept
		if kept>0: s.stats[11]=s.stats.get(11,0)+kept
	if power>0 and not s.countered:
		if s.guard==Guards.MAGPIE:
			report.stolen=mini(3,s.money)
			s.money-=report.stolen
		elif s.guard==Guards.TOAD:
			report.drained=mini(3,s.charge)
			s.charge-=report.drained
	if 0 in s.relics:
		s.enemy-=blocked
		proc(0,blocked)
	s.hits+=1
	s.countered=false
	s.clock_spent=false
	s.intent=(2 if s.phase==2 else 3)+int(heavy_next())
	retarget()
	if board.moves(true).is_empty():
		board.shuffle_safe()

func complete() -> bool:
	match str(s.objective):
		"lantern": return s.progress>0
		"ice": return s.ice.is_empty() and (not s.chief or s.enemy<=0)
		"beacon": return s.progress>=s.needed and (not s.chief or s.enemy<=0)
		"survive": return s.hits>=s.needed and (not s.chief or s.enemy<=0)
		"cargo": return s.enemy<=0 and s.cargo>0
		_: return s.enemy<=0

func play(a: int,b: int) -> bool:
	if s.screen!="battle":
		return false
	if s.tutorial:
		var mv: Array=s.lesson_path[s.tutorial-1]
		if not (a in mv and b in mv):
			return false
		a=mv[0]
		b=mv[1]
	var waves:=board.swap(a,b,s.gravity)
	if waves.is_empty():
		return false
	apply_turn(waves,false)
	return true

func use_tool(p: int) -> bool:
	if not tool_legal(p):
		return false
	s.charge-=COST
	var waves:=board.tool(s.tool,p,s.gravity)
	apply_turn(waves,true,p)
	return true

func win() -> void:
	if s.screen!="battle": return
	s.won+=1
	s.order_paid=not s.orders.is_empty() and s.orders_done>=s.orders.size()
	if s.order_paid: s.vouchers+=1
	var amount:int=2 if s.elite else 1
	if has_errand():
		if district()==4 and s.cargo==s.get("straps",3): s.errand=1
		if s.get("errand",0)>=errand_target(): amount+=2
	s.bonus=2 if s.timed and s.timer>0 else 0
	amount+=s.bonus
	s.wax+=amount
	s.run_wax+=amount
	s.gain=amount
	if 14 in s.relics:
		var mend:=mini(4,max_hp()-maxi(0,s.hp))
		s.hp+=mend
		s.stats[14]=s.stats.get(14,0)+mend
	if 15 in s.relics:
		s.money+=2
		s.stats[15]=s.stats.get(15,0)+2
	if s.route>=24: s.best_endless=maxi(s.get("best_endless",0),s.route-23)
	s.screen="victory"
	s.timed=false

func open_starter_drawer() -> void:
	s.reward=START_RELICS.duplicate()
	s.starter_drawer=true
	s.screen="reward"

func bakery_gift() -> bool:
	return s.route==0 and s.step==1 and s.relics.is_empty()

func reward() -> void:
	s.starter_drawer=false
	var pool: Array=[0,1,2,3,4,5,8,9,10,11,12,13,14,15]
	if s.repairs>=1: pool.append(6)
	if s.repairs>=2: pool.append(7)
	pool=shuffled(pool.filter(func(i): return i not in s.relics))
	s.reward=pool.slice(0,3)
	s.screen="reward"
	persist()

func claim(id: int) -> void:
	if s.screen!="reward" or (id not in s.reward and not (id==-1 and s.reward.is_empty())):
		return
	if id>=0 and s.relics.size()>=max_relics():
		s.pending=id
		s.screen="replace"
		persist()
		return
	if id>=0:
		s.relics.append(id)
	else:
		s.hp=mini(max_hp(),s.hp+8)
	s.reward=[]
	var packed:bool=s.starter_drawer
	if not s.starter_drawer: s.step+=1
	s.starter_drawer=false
	s.screen="map"
	if packed: greet_town()
	persist()

func replace_relic(old:int) -> void:
	if s.screen!="replace" or (old!=-1 and old not in s.relics): return
	if old!=-1:
		s.relics[s.relics.find(old)]=s.pending
	s.erase("pending")
	s.reward=[]
	s.step+=1
	s.screen="map"
	persist()

func after_victory() -> void:
	if s.screen!="victory":
		return
	if bakery_gift():
		s.step=2
		open_starter_drawer()
	elif s.step==4:
		s.unlocked=maxi(s.unlocked,s.route+1)
		s.screen="shop"
		open_counter()
		if rank_in_town()==2 and s.route<24:
			var d:=district()
			if d not in s.letters:
				s.letters.append(d)
			s.comic=d
			s.page=0
			s.screen="comic"
		elif s.route<24:
			open_memory(Mara.FIRST_STOP+district()*2+rank_in_town(),"shop")
	elif s.step==3 or (s.route==0 and s.step==2):
		s.step=3
		reward()
	else:
		s.step+=1
		s.screen="map"
		if s.route==12 and s.step==1 and s.objective=="cargo" and Mara.MAIL not in s.memories:
			s.mail_straps=s.cargo
			open_memory(Mara.MAIL,"map")
	persist()

func open_memory(id:int,return_to:String) -> void:
	if id in s.memories: return
	s.memories.append(id)
	s.comic=id
	s.page=0
	s.story_return=return_to
	s.screen="comic"

func stop_at(path: String) -> void:
	if s.screen!="map": return
	s.last_path=path
	if s.step==1: s.branch=path
	if path in ["baker","ferry"]:
		if not neighbors_at_fork(): return
		s.branch=path
		s.packed_bread=path=="baker"
		s.step=3 if path=="baker" else 4
		persist()
		return
	if path=="shortcut" and s.step==2 and s.get("branch","")=="elite":
		s.hp=max_hp()
		s.step=4
		persist()
		return
	if path=="rest":
		s.hp=mini(max_hp(),s.hp+10)
	elif path=="forge":
		s.screen="forge"
		persist()
		return
	elif path=="letter":
		s.money+=5
		s.hp=mini(max_hp(),s.hp+3)
	else:
		battle(path)
		return
	leave_stop()

const FORGE_PRICES := [6,4,3]

func neighbors_at_fork() -> bool:
	return district()==0 and s.step==2 and (s.route==0 or s.branch not in ["letter","elite"])

func eat_bread() -> bool:
	if s.screen!="battle" or not s.battle_bread or s.hp>=max_hp() or s.hp<=0: return false
	s.battle_bread=false
	s.hp=mini(max_hp(),s.hp+BREAD_HEAL)
	persist()
	return true

func forge_price(item:int) -> int:
	if s.vouchers>0: return 0
	return maxi(1,FORGE_PRICES[item]-(1 if 15 in s.relics else 0))

func buy_supplies(item:int) -> void:
	if s.screen!="forge" or item < -1 or item>=FORGE_PRICES.size(): return
	if item>=0:
		var price:=forge_price(item)
		if s.money<price: return
		if price==0: s.vouchers-=1
		s.money-=price
		match item:
			0:
				s.charge=mini(18,s.charge+8)
				if 3 not in s.relics and s.relics.size()<max_relics(): s.relics.append(3)
			1: s.next_guard+=6
			2: s.hp=mini(max_hp(),s.hp+10)
	leave_stop()

func leave_stop() -> void:
	if s.step==3 or (s.route==0 and s.step==2):
		s.step=3
		reward()
	else:
		s.step+=1
		s.screen="map"
	persist()

func advance_comic(answer: int=-1) -> void:
	if s.screen!="comic": return
	if Mara.is_arrival(s.comic):
		s.screen=s.story_return
		persist()
	elif s.comic==Mara.EPILOGUE:
		s.screen="credits"
		persist()
	elif Mara.is_stop(s.comic):
		var id:int=s.comic
		if id in [Mara.FERRY,Mara.MAIL] and answer in [0,1] and not s.decisions.has(id):
			s.decisions[id]=answer
			if id==Mara.FERRY:
				if answer==0: s.next_guard+=4
				else: s.money+=5
		s.screen=s.story_return
		persist()
	elif s.comic==-1:
		start_tutorial()
	elif s.comic==7 and s.ending==-1:
		s.screen="choice"
		persist()
	else:
		s.screen="shop"
		persist()

func finish(choice: int) -> void:
	if s.screen!="choice": return
	s.ending=choice
	# the epilogue plays first, then the credits
	s.comic=Mara.EPILOGUE
	s.page=0
	s.screen="comic"
	persist()

func repair() -> bool:
	var cost: int=2+s.repairs*2
	if s.repairs>=3 or s.wax<cost: return false
	s.wax-=cost
	s.repairs+=1
	persist()
	return true

# Three customers come to the counter when a route is finished. One of them always pays in wax.
func open_counter() -> void:
	var wax_deal:=board.rng.randi_range(0,1)
	var rest:=shuffled([1-wax_deal,2,3,4]).slice(0,2)
	s.offers=[wax_deal]+rest
	s.served=[]

func offer_open(id:int) -> bool:
	return id in s.get("offers",[]) and id not in s.get("served",[]) and s[OFFERS[id][0]]>=OFFERS[id][1]

func trade(id:int) -> bool:
	if s.screen!="shop" or not offer_open(id): return false
	var deal:Array=OFFERS[id]
	s[deal[0]]-=deal[1]
	match str(deal[2]):
		"wax": s.wax+=deal[3]
		"guard": s.next_guard+=deal[3]
		"charge": s.next_charge=s.get("next_charge",0)+deal[3]
		"heal": s.next_heal=s.get("next_heal",0)+deal[3]
	s.served.append(id)
	persist()
	return true

func continue_road() -> void:
	s.ember=true
	s.offers=[]
	s.route=s.unlocked
	s.tool=s.selected_tool
	s.branch=""
	s.step=0
	s.hp=mini(max_hp(),s.hp+6)
	s.charge=mini(18,s.charge+3)
	s.screen="map"
	greet_town()
	persist()

