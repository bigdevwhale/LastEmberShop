extends RefCounted

const WIDTH := 7
const CELLS := 49
const COLORS := 5
const LANTERN := 25
const EMPTY := -1

var tiles: Array = []
var rng := RandomNumberGenerator.new()
var frames: Array = []
var delivered := false

func xy(i: int) -> Vector2i:
	return Vector2i(i % WIDTH, i / WIDTH)

func near(a: int, b: int) -> bool:
	var d := xy(a) - xy(b)
	return absi(d.x) + absi(d.y) == 1

func color_of(v: int) -> int:
	return v % COLORS if v >= 0 and v < LANTERN else -1

func kind(v: int) -> int:
	return v / COLORS if v >= 0 and v < LANTERN else 0

func exchange(a: int, b: int) -> void:
	var v = tiles[a]
	tiles[a] = tiles[b]
	tiles[b] = v

func lines() -> Array:
	var result := []
	for vertical in [false, true]:
		for lane in WIDTH:
			var run := []
			var last := -1
			for n in WIDTH + 1:
				var pos: int = n * WIDTH + lane if vertical else lane * WIDTH + n
				var c := color_of(tiles[pos]) if n < WIDTH else -1
				if last != c or c == -1:
					if run.size() >= 3:
						result.append(run)
					run = []
				if c >= 0:
					run.append(pos)
				last = c
	return result

func groups() -> Array:
	var found := []
	for line in lines():
		var cells: Array = line.duplicate()
		var shape := 0
		if line.size() >= 5:
			shape = 4
		elif line.size() == 4:
			shape = 1 if line[1] - line[0] == 1 else 2
		for i in range(found.size()-1, -1, -1):
			var other: Dictionary = found[i]
			if cells.any(func(p): return p in other.cells):
				shape = 4 if maxi(shape, other.shape) == 4 else 3
				for p in other.cells:
					if p not in cells:
						cells.append(p)
				found.remove_at(i)
		found.append({"cells":cells,"shape":shape})
	return found

func valid(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= CELLS or b >= CELLS or not near(a,b):
		return false
	if color_of(tiles[a]) < 0 or color_of(tiles[b]) < 0:
		return false
	var ka := kind(tiles[a])
	var kb := kind(tiles[b])
	if ka == 4 or kb == 4 or (ka > 0 and kb > 0):
		return true
	exchange(a,b)
	var good := false
	for l in lines():
		if a in l or b in l:
			good = true
			break
	exchange(a,b)
	return good

func moves(first_only := false) -> Array:
	var list := []
	for a in CELLS:
		for b in [a+1, a+WIDTH]:
			if valid(a,b):
				list.append([a,b])
				if first_only:
					return list
	return list

func generate() -> void:
	tiles.resize(CELLS)
	for i in CELLS:
		var allowed := [0,1,2,3,4]
		if i % WIDTH >= 2 and tiles[i-1] == tiles[i-2]:
			allowed.erase(tiles[i-1])
		if i >= 2*WIDTH and tiles[i-WIDTH] == tiles[i-2*WIDTH]:
			allowed.erase(tiles[i-WIDTH])
		tiles[i] = allowed[rng.randi_range(0,allowed.size()-1)]
	if moves(true).is_empty():
		generate()

func shuffle_safe() -> void:
	var places := []
	for i in CELLS:
		if tiles[i] != LANTERN:
			places.append(i)
	for attempt in 96:
		for k in range(places.size()-1,0,-1):
			exchange(places[k],places[rng.randi_range(0,k)])
		if lines().is_empty() and not moves(true).is_empty():
			return
	# A fresh colour layout also handles degenerate boards. Keep specials and cargo.
	var saved := tiles.duplicate()
	while true:
		generate()
		for i in CELLS:
			if saved[i] == LANTERN:
				tiles[i] = LANTERN
			elif kind(saved[i]) > 0:
				tiles[i] += COLORS * kind(saved[i])
		if lines().is_empty() and not moves(true).is_empty():
			return

func footprint(p: int, k: int, color: int) -> Array:
	var hit := []
	for i in CELLS:
		var d := xy(i) - xy(p)
		if (k == 1 and d.y == 0) or (k == 2 and d.x == 0) or (k == 3 and absi(d.x) <= 1 and absi(d.y) <= 1) or (k == 4 and color_of(tiles[i]) == color):
			if color_of(tiles[i]) >= 0:
				hit.append(i)
	return hit

func fall(direction: int) -> void:
	var before := tiles.duplicate()
	var origins := {}
	for lane in WIDTH:
		var path := []
		for n in WIDTH:
			match direction:
				1: path.append(lane*WIDTH+n)
				2: path.append(lane*WIDTH+WIDTH-1-n)
				_: path.append((WIDTH-1-n)*WIDTH+lane)
		var left := []
		for p in path:
			if tiles[p] != EMPTY:
				left.append(p)
		for j in path.size():
			var p: int = path[j]
			if j < left.size():
				tiles[p] = before[left[j]]
				origins[p] = left[j]
			else:
				tiles[p] = rng.randi_range(0,4)
				origins[p] = -1
	for i in range(CELLS-WIDTH,CELLS):
		if tiles[i] == LANTERN:
			delivered = true
			tiles[i] = rng.randi_range(0,4)
	frames.append({"type":"fall","tiles":tiles.duplicate(),"origins":origins,"direction":direction})

func resolve(priority: int, forced: Array, target_color: int, direction: int, combo: Array = []) -> Array:
	var waves := []
	delivered = false
	while true:
		var hit: Dictionary = {}
		var made: Dictionary = {}
		for g in groups():
			var place: int = priority if priority in g.cells else g.cells[g.cells.size()/2]
			for p in g.cells:
				hit[p] = true
			if g.shape and kind(tiles[place]) == 0:
				made[place] = color_of(tiles[place]) + COLORS*g.shape
		for p in forced:
			if color_of(tiles[p]) >= 0:
				hit[p] = true
		if not combo.is_empty():
			var a: int = combo[0]
			var b: int = combo[1]
			var ka := kind(tiles[a])
			var kb := kind(tiles[b])
			for i in CELLS:
				var d := xy(i)-xy(b)
				var extra := false
				if ka == 4 and kb == 4:
					extra = true
				elif ka == 4 or kb == 4:
					if color_of(tiles[i]) == target_color:
						var partner := kb if ka == 4 else ka
						for j in footprint(i,partner,target_color):
							hit[j] = true
				elif ka == 3 and kb == 3:
					extra = absi(d.x)<=2 and absi(d.y)<=2
				elif ka == 3 or kb == 3:
					extra = absi(d.x)<=1 or absi(d.y)<=1
				else:
					extra = d.x==0 or d.y==0
				if extra and color_of(tiles[i]) >= 0:
					hit[i] = true
			combo = []
		if hit.is_empty():
			break
		var queue := hit.keys()
		var index := 0
		while index < queue.size():
			var p: int = queue[index]
			index += 1
			var k := kind(tiles[p])
			if k == 0:
				continue
			var desired := target_color if target_color >= 0 else color_of(tiles[p])
			for i in footprint(p,k,desired):
				if not hit.has(i):
					hit[i] = true
					queue.append(i)
		var counts := [0,0,0,0,0]
		for p in hit:
			counts[color_of(tiles[p])] += 1
		frames.append({"type":"match","tiles":tiles.duplicate(),"hit":hit.keys(),"made":made.duplicate()})
		waves.append({"counts":counts,"hit":hit.keys(),"made":made.duplicate()})
		for p in hit:
			tiles[p] = made.get(p,EMPTY)
		fall(direction)
		forced = []
		priority = -1
		target_color = -1
	if moves(true).is_empty():
		shuffle_safe()
		frames.append({"type":"shuffle","tiles":tiles.duplicate()})
	return waves

func swap(a: int, b: int, direction := 0) -> Array:
	frames = []
	if not valid(a,b):
		return []
	exchange(a,b)
	var forced := []
	var combo := []
	var target := -1
	var ka := kind(tiles[a])
	var kb := kind(tiles[b])
	if ka == 4 or kb == 4 or (ka > 0 and kb > 0):
		forced = [a,b]
		target = color_of(tiles[b] if ka == 4 else tiles[a])
		if ka and kb:
			combo = [a,b]
	return resolve(b,forced,target,direction,combo)

func tool(tool_id: int, p: int, direction: int) -> Array:
	frames = []
	var hit := []
	match tool_id:
		0: hit.append(p)
		1:
			var start := (p / WIDTH)*WIDTH
			for j in range(6,0,-1):
				exchange(start+j,start+j-1)
		2: tiles[p] = 0
	frames.append({"type":"tool","tiles":tiles.duplicate(),"hit":[p]})
	return resolve(p,hit,-1,direction)

