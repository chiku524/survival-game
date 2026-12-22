extends RefCounted
## Homestead actions run only on the host. A structure saves its own ledger.
## Visitors receive only a short menu and the public resident/ward visuals.
const Mat := preload("res://src/materials.gd")
const Items := preload("res://src/items.gd")
const Balance := preload("res://src/balance.gd")
const GOODS := ["Wood","Stone","Fiber","Squash","Cooked Meat","Leather","Copper Ore","Hardwood","Iron Ore"]
const JOBS := ["Mira the gardener", "Corin the woodworker", "Tavi the miner"]
const YIELD_BY_JOB := [{"Squash":2,"Seeds":2},{"Wood":4,"Fiber":2},{"Stone":3,"Copper Ore":1}]
const PRICES := [1, 3, 5, 10, 20, 50]
const STATIONS := {"kitchen":["campfire"],"workshop":["workbench","rack"],"smithy":["workbench","furnace"],"benchseat":["table"]}
var world
var glass := {}
var raids := {}


func appearance(node) -> Array:
	return [node.home.get("count",0), raids.has(node.id),node.home.get("job",0)]


func show(id: int, data: Array) -> void:
	var node = world.structures.get(id)
	if node == null or world.dedicated:
		return
	if node.kind in ["warren","lodge"]:
		node.inhabitants(data[0],data[2])
	if node.ward != null:
		node.ward.queue_free()
		node.ward = null
	if data[1]:
		var sign := Label3D.new()
		sign.text = "☾  SHADE  •  E + 1 Wood"
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.position.y = 3.15
		sign.modulate = Color("ff9671")
		sign.font_size = 54
		sign.visibility_range_end = 42
		node.add_child(sign)
		node.ward = sign
		var shade := Node3D.new()
		sign.add_child(shade)
		shade.position.y = -0.6
		for s in [-1,1]:
			var wing := Mat.add_mesh(shade, Mat.sphere(), Mat.glowing(Color("a744df"),1.45), Vector3(s*0.34,0,0),Vector3(0.83,0.26,0.36))
			wing.rotation.z = s * 0.49
		var hover := shade.create_tween().set_loops()
		hover.tween_property(shade,"position:y",-0.34,0.6)
		hover.tween_property(shade,"position:y",-0.6,0.6)


func publish(node) -> void:
	var data := appearance(node)
	show(node.id, data)
	for peer in world.peer_key:
		if not world._is_local(peer):
			world.cl_world_state.rpc_id(peer, {"homestead":[node.id,data]})


# Index each canopy in the cells it overlaps, including rotated corners.
func canopy(node, added: bool) -> void:
	for x in range(floori((node.position.x-3.3)/8), floori((node.position.x+3.3)/8)+1):
		for z in range(floori((node.position.z-3.3)/8), floori((node.position.z+3.3)/8)+1):
			var key := Vector2i(x,z)
			if added:
				if not glass.has(key):
					glass[key] = []
				glass[key].append(node)
			elif glass.has(key):
				glass[key].erase(node)
				if glass[key].is_empty():
					glass.erase(key)


func sheltered(at: Vector3) -> bool:
	for roof in glass.get(Vector2i(floori(at.x/8),floori(at.z/8)),[]):
		var local: Vector3 = roof.to_local(at)
		if absf(local.x) <= 2.3 and absf(local.z) <= 2.3 and absf(local.y) < 0.6:
			return true
	return false


func free_bed(node) -> int:
	var taken := {}
	for house in world.structures.values():
		if house.kind == "lodge" and house != node:
			taken[house.home.get("bed",-1)] = true
	for bed in world.structures.values():
		if bed.kind == "bed" and bed.owner_key == node.owner_key and bed.position.distance_to(node.position) <= 8 and not taken.has(bed.id):
			return bed.id
	return -1


# Plan a complete payment first. The bag pays first, then owned chests in
# range. Never pull worn gear, bank deposits or another member's supplies.
func supply(peer: int, inv: Dictionary, cost: Dictionary) -> bool:
	var need := {}
	var plan := []
	for item in cost:
		var shortfall: int = cost[item] - inv.get(item,0)
		if shortfall > 0:
			if Items.max_uses(item) > 0:
				return false
			need[item] = shortfall
	for node in world.structures.values():
		if need.is_empty():
			break
		if node.kind != "chest" or node.owner_key != world.peer_key[peer] or not world._peer_within(peer,node.position,7.0):
			continue
		if world.market._container(peer,node.id) == null:
			continue
		for item in need.keys():
			var n := mini(node.items.get(item,0),need[item])
			if n > 0:
				plan.append([node,item,n])
				need[item] -= n
				if need[item] == 0:
					need.erase(item)
	if not need.is_empty():
		return false
	for draw in plan:
		draw[0].items[draw[1]] -= draw[2]
		inv[draw[1]] = inv.get(draw[1],0) + draw[2]
	return true


func options(node, owner: bool) -> Dictionary:
	var h: Dictionary = node.home
	var actions := {}
	match node.kind:
		"kitchen":
			actions["cook"] = "Roast up to 5 Raw Meat"
			actions["bake"] = "Bake up to 5 Squash"
		"cistern":
			actions["water"] = "Water nearby plots • 1 Full Waterskin"
		"warren":
			if owner:
				if h.get("count",0) == 0:
					actions["pair"] = "Bring in a breeding pair • 30 Coins"
				elif h.has("due"):
					actions["litter"] = "Welcome young • ready on day %d" % h.due
				elif h.count < 6:
					actions["breed"] = "Feed breeding pair • 2 Squash"
				if h.get("count",0) > 2:
					actions["harvest"] = "Harvest one • 2 Raw Meat and 1 Leather"
		"lodge":
			if owner:
				if h.get("count",0) == 0:
					for i in JOBS.size():
						actions["invite%d" % i] = "Invite " + JOBS[i]
				else:
					actions["garden"] = "Daily goods • " + Items.cost_text(YIELD_BY_JOB[h.job])
					actions["watch"] = "Ring the watch bell • repel three shades in 75s"
		"stall":
			var item: String = h.get("item",GOODS[0])
			var price: int = h.get("price",1)
			var stock: int = h.get("stock",0)
			if owner:
				if stock == 0:
					actions["goods"] = "Next good"
				actions["price"] = "Next price"
				actions["stock"] = "Stock one " + item
				if stock > 0:
					actions["withdraw"] = "Withdraw all goods"
				if h.get("coins",0) > 0:
					actions["collect"] = "Collect %d Coins" % h.coins
			elif stock > 0:
				actions["buy %s %d" % [item,price]] = "Buy one %s • %d Coins" % [item,price]
	return actions


func menu(peer: int, node, owner: bool, note: String) -> void:
	var h: Dictionary = node.home
	var text: String = node.PIECES[node.kind].info
	match node.kind:
		"stall":
			text = "%s × %d   •   %d Coins each" % [h.get("item",GOODS[0]),h.get("stock",0),h.get("price",1)]
		"warren":
			text = "%d / 6 hares • keep a pair to breed" % h.get("count",0)
		"lodge":
			text = JOBS[h.job] + " • in residence" if h.get("count",0) else "One personal bed within 8 m, 25 Coins and 3 Cooked Meat."
			text += "\nThe watch needs three other homestead stations within 24 m."
	var data := [node.id, text + "\n" + note, options(node,owner)]
	if world._is_local(peer):
		world.hud.homestead_menu(data)
	else:
		world.cl_world_state.rpc_id(peer,{"home_menu":data})


func use(peer: int, c: Dictionary, at: Vector3, arg: Variant) -> void:
	if not arg is Array or arg.size() != 2 or not arg[0] is int or not arg[1] is String or c.health <= 0:
		return
	var node = world.structures.get(arg[0])
	if node == null or node.kind not in node.HOMES or at.distance_to(node.position) > 5.5:
		return
	var action: String = arg[1]
	var owner: bool = node.owner_key == world.peer_key[peer]
	if action == "open" and raids.has(node.id):
		repel(peer,node)
		return
	if action != "open" and not options(node,owner).has(action):
		world._notice(peer,"That offer or task is no longer available")
		return
	var note := ""
	if action != "open":
		note = operate(peer,c,node,action)
	menu(peer,node,owner,note)


func operate(peer: int, c: Dictionary, node, action: String) -> String:
	var h: Dictionary = node.home
	var inv: Dictionary = c.inventory
	var count: int = h.get("count",0)
	var item: String = h.get("item",GOODS[0])
	var price: int = h.get("price",1)
	var stock: int = h.get("stock",0)
	var job := -1
	if action.begins_with("invite"):
		job = int(action.right(1))
		action = "invite"
	var cost: Dictionary = {"pair":{"Coins":30},"invite":{"Coins":25,"Cooked Meat":3},"breed":{"Squash":2}}.get(action,{})
	if not Items.can_afford(inv,cost):
		return "Missing supplies"
	match action:
		"cook","bake":
			var raw := "Raw Meat" if action == "cook" else "Squash"
			var n := mini(5,inv.get(raw,0))
			if n <= 0:
				return "Bring " + raw
			inv[raw] -= n
			world._grant(peer,"Cooked Meat" if action == "cook" else "Baked Squash",n)
			return "Prepared %d portions" % n
		"water":
			if not Items.has(inv,"Full Waterskin"):
				return "Bring a full waterskin"
			var watered := 0
			for plot in world.plots.values():
				if plot.position.distance_to(node.position) <= 7 and plot.wet < Balance.CROP_WET_SECONDS:
					plot.wet = Balance.CROP_WET_SECONDS
					world._tell_plot(plot)
					watered += 1
			if watered == 0:
				return "No plots need water within 7 m"
			inv["Full Waterskin"] -= 1
			world._grant(peer,"Waterskin",1)
			return "Watered %d plots" % watered
		"pair":
			h.count = 2
		"breed":
			h.due = world.day + 1
		"litter":
			if world.day < h.due:
				return "The litter is still growing"
			h.erase("due")
			h.count = mini(count+2,6)
		"harvest":
			h.count -= 1
			world._grant_all(peer,{"Raw Meat":2,"Leather":1})
		"invite","garden":
			var bed: int = h.get("bed",-1)
			if not world.structures.has(bed):
				bed = free_bed(node)
			if bed < 0:
				return "Build a free personal bed within 8 m"
			h.bed = bed
			if action == "invite":
				h.job = job
				h.count = 1
				h.harvest = world.day
			else:
				if h.get("harvest",-1) >= world.day:
					return "Come back tomorrow"
				h.harvest = world.day
				world._grant_all(peer,YIELD_BY_JOB[h.job].duplicate())
		"watch":
			return watch(node)
		"goods":
			h.item = GOODS[(GOODS.find(item)+1)%GOODS.size()]
		"price":
			h.price = PRICES[(PRICES.find(price)+1)%PRICES.size()]
		"stock":
			if not Items.has(inv,item) or stock >= 100:
				return "Bring the listed item • limit 100"
			inv[item] -= 1
			h.stock = stock+1
		"withdraw":
			h.stock = 0
			world._grant(peer,item,stock)
		"collect":
			var proceeds: int = h.coins
			h.coins = 0
			world._grant(peer,"Coins",proceeds)
		_:
			# The exact item and price were checked against the current offer.
			if not action.begins_with("buy ") or stock <= 0 or inv.get("Coins",0) < price:
				return "Not enough coins"
			inv["Coins"] -= price
			h.stock -= 1
			h.coins = h.get("coins",0) + price
			world._grant(peer,item,1)
	Items.pay(inv,cost)
	if cost.has("Coins"):
		world.count_coins("Settlement recruitment",-cost.Coins)
	if not cost.is_empty() or action == "stock":
		world._push_inventory(peer)
	if count != h.get("count",0):
		publish(node)
	return "Done"


# Each raid is indexed by its current target. No offline damage, no
# persistent attackers and no character may collect twice on the same day.
func watch(lodge) -> String:
	if lodge.home.get("watch",-1) >= world.day:
		return "Only one watch each day"
	var targets := []
	for site in world.structures.values():
		if site.kind in site.HOMES and site != lodge and site.owner_key == lodge.owner_key and site.position.distance_to(lodge.position) <= 24:
			targets.append(site.id)
	if targets.size() < 3:
		return "Build three more homestead stations nearby"
	for raid in raids.values():
		if raid.origin.distance_to(lodge.position) < 50:
			return "A watch is already underway nearby"
	targets.shuffle()
	targets.resize(3)
	lodge.home.watch = world.day
	var raid := {"origin":lodge.position,"targets":targets,"left":75.0,"helpers":{}}
	mark(raid)
	return "Watch begun • E at the purple shade, 1 Wood each"


func mark(raid: Dictionary) -> void:
	var site = world.structures.get(raid.targets.front())
	if site == null:
		return
	raids[site.id] = raid
	publish(site)
	for peer in world._peers_near(raid.origin,40):
		world._notice(peer,"Shade at the %s • E with 1 Wood • %ds left" % [site.PIECES[site.kind].name,ceili(raid.left)])


func repel(peer: int, node) -> void:
	var c = world._char(peer)
	if not Items.has(c.inventory,"Wood"):
		world._notice(peer,"Bring 1 Wood to mend the ward")
		return
	var raid: Dictionary = raids[node.id]
	c.inventory.Wood -= 1
	world._push_inventory(peer)
	raid.helpers[world.peer_key[peer]] = true
	raids.erase(node.id)
	publish(node)
	raid.targets.pop_front()
	if not raid.targets.is_empty():
		mark(raid)
		return
	for id in world.peer_key:
		var member = world._char(id)
		if raid.helpers.has(world.peer_key[id]) and member.get("watch_day",-1) < world.day:
			member.watch_day = world.day
			world._grant_all(id,{"Coins":25,"Glowcap":1})
			world.count_coins("Settlement defense",25)
			world._notice(id,"Settlement defended • 25 Coins and a Glowcap")


func tick(delta: float) -> void:
	if raids.is_empty():
		return
	for id in raids.keys():
		var raid: Dictionary = raids[id]
		raid.left -= delta
		if raid.left <= 0 or not world.structures.has(id):
			raids.erase(id)
			if world.structures.has(id):
				publish(world.structures[id])
			for peer in world._peers_near(raid.origin,40):
				world._notice(peer,"The settlement watch expired")
