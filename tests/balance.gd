extends SceneTree

# Plays the campaign with the test driver and reports how tense the fights are.
const Caravan=preload("res://game/caravan.gd")
const Driver=preload("res://tests/driver.gd")

func _initialize() -> void:
	run.call_deferred()

func play(difficulty:int,seed_value:int,routes:int,random_moves:=false) -> Dictionary:
	var g:=Caravan.new()
	g.file_base="user://balance-"+str(OS.get_process_id())
	g.fresh()
	g.s.difficulty=difficulty
	g.board.rng.seed=seed_value
	var m:={"fights":0,"defeats":0,"clean":0,"turns":0,"hits":0,"lost":0,"low":0,"ember":0,"actions":0,"kinds":{}}
	var start_hp:=0
	for action in (2500 if random_moves else 12000):
		m.actions=action
		match str(g.s.screen):
			"comic": g.advance_comic(0)
			"battle":
				if not g.s.tutorial and g.s.turn==0: start_hp=g.s.hp
				if g.s.turn>160: break
				var mv:=[]
				if random_moves and not g.s.tutorial:
					var all:Array=g.board.moves()
					if not all.is_empty(): mv=all[g.board.rng.randi_range(0,all.size()-1)]
				else: mv=Driver.suggest(g,false,true)
				if mv.is_empty() or not g.play(mv[0],mv[1]): break
				if g.s.screen in ["victory","defeat"] and g.s.last_path!="lesson":
					m.fights+=1
					m.turns+=g.s.turn
					m.hits+=g.s.hits
					m.lost+=g.s.get("lost_hp",0)
					if g.s.hits==0: m.clean+=1
					if g.s.screen=="victory" and g.s.hp*2<g.max_hp(): m.low+=1
					if g.s.screen=="victory" and not g.s.get("ember",true): m.ember+=1
					var kind:String=("chief " if g.s.chief else ("elite " if g.s.elite else ""))+str(g.s.objective)
					var k:Array=m.kinds.get(kind,[0,0,0])
					k[0]+=1
					k[1]+=int(g.s.screen=="defeat")
					k[2]+=g.s.turn
					m.kinds[kind]=k
			"victory": g.after_victory()
			"defeat":
				m.defeats+=1
				g.new_run()
			"map":
				if g.s.route>=routes: break
				var path="boss" if g.s.step==4 else "road"
				if g.s.step==2:
					if g.neighbors_at_fork(): path="baker"
					elif g.s.branch=="elite": path="forge"
					else: path="rest"
				if g.s.step==3 and g.s.money>=6: path="forge"
				if g.s.step==1 and g.s.route%3==2 and g.s.hp>20: path="elite"
				g.stop_at(path)
			"reward": g.claim(-1 if g.s.reward.is_empty() else g.s.reward[0])
			"forge": g.buy_supplies(2 if g.s.hp<g.max_hp()-8 and g.s.money>=3 else (0 if g.s.money>=6 else -1))
			"replace": g.replace_relic(g.s.relics[0])
			"shop":
				for offer in g.s.get("offers",[]).duplicate(): g.trade(offer)
				g.repair()
				for u in ["hull","purse","oil","hook"]: g.buy_upgrade(u)
				g.continue_road()
			"choice": g.finish(0)
			"credits": g.s.screen="shop"
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file_base+str(i)+".sav"))
	m.route=g.s.route
	return m

func run() -> void:
	var routes:=24
	var detail:="--detail" in OS.get_cmdline_user_args()
	if "--random" in OS.get_cmdline_user_args():
		# A driver that swaps at random: the gap to the planning driver is what skill is worth.
		var r:={"fights":0,"defeats":0,"turns":0}
		for seed_value in [119302,5521,90817]:
			var m:=play(1,seed_value,routes,true)
			for k in r: r[k]+=m[k]
		print("RANDOM MOVES fights %d defeats %d (%.0f%%) | turns/fight %.1f"%[r.fights,r.defeats,100.0*r.defeats/maxf(1,r.fights),r.turns/maxf(1.0,r.fights)])
	var levels:=[0,1,2]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): levels=[int(arg.trim_prefix("--only="))]
	for difficulty in levels:
		var total:={"fights":0,"defeats":0,"clean":0,"turns":0,"hits":0,"lost":0,"low":0,"ember":0}
		var reached:=[]
		var kinds:={}
		for seed_value in [119302,5521,90817]:
			var m:=play(difficulty,seed_value,routes)
			reached.append(m.route)
			for k in total: total[k]+=m[k]
			for kind in m.kinds:
				var sum:Array=kinds.get(kind,[0,0,0])
				for i in 3: sum[i]+=m.kinds[kind][i]
				kinds[kind]=sum
		var f:float=maxf(1,total.fights)
		print("DIFFICULTY %d fights %d defeats %d | clean wins %.0f%% | turns/fight %.1f | strikes/fight %.2f | hp lost/fight %.1f | won below half hp %.0f%% | won on the last ember %.0f%% | routes reached %s"%[difficulty,total.fights,total.defeats,100.0*total.clean/f,total.turns/f,total.hits/f,total.lost/f,100.0*total.low/f,100.0*total.ember/f,str(reached)])
		if detail:
			for kind in kinds: print("    %-16s fights %3d defeats %2d turns %.1f"%[kind,kinds[kind][0],kinds[kind][1],float(kinds[kind][2])/kinds[kind][0]])
	quit(0)
