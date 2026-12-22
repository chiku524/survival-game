extends RefCounted
## World-scoped trade and renown. Letters and cargo live on the recipient
## or courier, while queue entries and party goals last only this session.
const Balance := preload("res://src/balance.gd")
const Items := preload("res://src/items.gd")
const GOODS := ["Wood","Stone","Fiber","Squash","Leather"]
const BASE := [3,3,2,5,7]
const TABS := ["Party","Post","Trade","Season"]
var world
var ledger := {}
var queue := {}
var goals := {}
var marker := {}
var mailed := {}
var goal_timer := 0.0


func season_id() -> int:
	return floori(world.cal_day() / float(Balance.SEASON_DAYS))


func refresh() -> void:
	if ledger.get("season",-999) != season_id():
		ledger = {"season":season_id(),"scores":{}}
	if ledger.get("day",-999) != world.day:
		ledger.day = world.day
		ledger.markets = {}


func award(peer: int, category: String, value: int) -> void:
	refresh()
	var key: String = world.peer_key[peer]
	var scores: Dictionary = ledger.scores
	if not scores.has(key):
		scores[key] = {"total":0}
	var row: Dictionary = scores[key]
	row[category] = int(row.get(category,0)) + value
	row.total += value


func standings() -> Array:
	var rows := []
	for key in ledger.scores:
		var entry: Dictionary = ledger.scores[key]
		rows.append([world._owner_name(key),entry.total,entry.get("build",0),entry.get("hunt",0),entry.get("route",0)])
	rows.sort_custom(func(a,b): return a[1] > b[1] if a[1] != b[1] else a[0] < b[0])
	return rows.slice(0,10)


func send(peer: int, packet: Dictionary) -> void:
	if world._is_local(peer):
		receive(packet)
	else:
		world.cl_world_state.rpc_id(peer,{"commons":packet})


func receive(data: Dictionary) -> void:
	if data.has("marker"):
		marker = data.marker
		world.hud.civ.map_view.queue_redraw()
		world.hud.social.refresh_party.call_deferred()
	else:
		world.hud.social.display(data)


func sync_goal(id: int) -> void:
	var team: Array = world.social.parties.get(id,[])
	if team.is_empty():
		goals.erase(id)
		return
	var goal: Dictionary = goals.get(id,{})
	var data := {}
	if not goal.is_empty():
		var n := 0
		for member in team:
			if goal.done.has(member):
				n += 1
		data = {"point":goal.point,"name":goal.name,"progress":"%d/%d" % [n,team.size()]}
	for key in team:
		var peer: int = world.social.peer_of(key)
		if peer:
			send(peer,{"marker":data})


func rally(peer: int, index: int) -> void:
	var key: String = world.peer_key[peer]
	var id: int = world.social.party_of.get(key,0)
	if id == 0:
		return
	var point: Vector3 = world.player_position(peer)
	var title: String = "Rally at " + world._owner_name(key)
	if index >= 0:
		var vault = world.vaults[index]
		point = vault.hollow.position
		title = "Clear " + vault.title
	elif world.vault_at(point) != null or world.terrain.realm_at(point.x,point.z) != 0:
		return
	goals[id] = {"point":point,"name":title,"index":index,"done":{}}
	sync_goal(id)
	world.social.tell(id,title + " • follow the cyan marker on N")


func completed(peer: int, index: int) -> void:
	var key: String = world.peer_key[peer]
	var id: int = world.social.party_of.get(key,0)
	var goal: Dictionary = goals.get(id,{})
	if goal.is_empty() or goal.index != index or goal.done.has(key):
		return
	goal.done[key] = true
	sync_goal(id)
	if world.social.parties[id].all(func(k): return goal.done.has(k)):
		world.social.tell(id,"Together • " + goal.name + " complete")
		goals.erase(id)
		sync_goal(id)


func match_vault(peer: int, index: int) -> String:
	var social = world.social
	var key: String = world.peer_key[peer]
	if social.party_of.has(key):
		return "Leave your existing party before queuing"
	queue.erase(peer)
	for other in queue.keys():
		var partner: String = world.peer_key.get(other,"")
		if partner == "" or social.party_of.has(partner) or world._char(other).health <= 0:
			queue.erase(other)
			continue
		if queue[other] != index or partner in world._char(peer).get("muted",[]) or key in world._char(other).get("muted",[]):
			continue
		queue.erase(other)
		social.invites.erase(partner)
		social.invites[key] = partner
		social.join(peer,world._char(peer))
		rally(peer,index)
		for member in [peer,other]:
			social.show(member,false)
		return "Matched • search the strongbox and enter together"
	queue[peer] = index
	return "Looking for a second explorer"


func tick(delta: float) -> void:
	if goals.is_empty():
		return
	goal_timer -= delta
	if goal_timer > 0:
		return
	goal_timer = 0.5
	for id in goals.keys():
		if not goals.has(id) or goals[id].index != -1:
			continue
		for key in world.social.parties.get(id,[]):
			var peer: int = world.social.peer_of(key)
			if peer and goals.has(id) and world._peer_within(peer, goals[id].point,8.0):
				completed(peer,-1)


func depart(peer: int) -> void:
	queue.erase(peer)
	mailed.erase(peer)


func boss(who: Array) -> void:
	for peer in who:
		award(peer,"hunt",5)
		if who.size() >= 2:
			world._grant_all(peer,{"Lumen Crystal":1,"Star Filament":1})
			world._notice(peer,"Cooperative hunt • your own crystal and filament")
			award(peer,"hunt",3)


func letter(peer: int, c: Dictionary, name: String, body: String) -> String:
	var key: String = world.peer_key[peer]
	var now := Time.get_ticks_msec()
	if world.admin.silenced.has(key) or mailed.get(peer,0) > now:
		return "Mail unavailable • wait before writing again"
	var text: String = world.admin.hush(world.clean_words(body,160))
	var wanted: String = world.clean_words(name,40).to_lower()
	if text.is_empty() or wanted.is_empty():
		return "Enter a name and message"
	var recipient := ""
	var known: Array = world.social.friends_of(c).duplicate()
	for online in world.peer_key.values():
		if online not in known:
			known.append(online)
	for other in known:
		if other != key and world.characters.has(other) and world._owner_name(other).to_lower() == wanted:
			if recipient != "":
				return "More than one player uses that name"
			recipient = other
	if recipient.is_empty():
		return "Choose an online player or an existing friend"
	mailed[peer] = now + 4000
	var target: Dictionary = world.characters[recipient]
	if key in target.get("muted",[]):
		return "Letter posted"
	var inbox: Array = target.get("inbox",[])
	if inbox.size() >= 20:
		return "That mailbox is full"
	target.mail_number = target.get("mail_number",0)+1
	inbox.push_front([target.mail_number,c.name,text,world.day])
	target.inbox = inbox
	world.saving.soon(world.saving.char_part(recipient))
	var id: int = world.social.peer_of(recipient)
	if id:
		world._notice(id,"New letter from %s • Commons → Post" % c.name)
	return "Letter posted"


func location(at: Vector3) -> int:
	var event = world.events
	if event.active() and event.kind == event.CARAVAN and at.distance_to(event.point) < 7:
		return world.towns.size()
	for i in world.towns.size():
		var town = world.towns[i]
		if at.distance_to(town.position) < 26:
			return i
	return -1


func market_name(i: int) -> String:
	return "Travelling caravan" if i == world.towns.size() else world.towns[i].town_name


func stock_at(i: int) -> Array:
	if not ledger.markets.has(i):
		var stock := []
		var tier: int = world.TOWNS[i][2] if i < world.towns.size() else 5
		for g in GOODS.size():
			stock.append(4 + posmod(i*7 + tier*11 + g*13 + world.day*3,23))
		ledger.markets[i] = stock
	return ledger.markets[i]


func price(i: int, g: int, buy: bool) -> int:
	var stock: int = stock_at(i)[g]
	return maxi(1,BASE[g] + floori((16-stock)/4.0)) + (2 if buy else 0)


func offer(i: int) -> Dictionary:
	var dest: int = (i+1+posmod(world.day,world.towns.size()-1)) % world.towns.size()
	var good := 0
	for g in GOODS.size():
		if stock_at(dest)[g] < stock_at(dest)[good]:
			good = g
	return {"start":i,"end":dest,"item":GOODS[good],"pay":15+3*BASE[good],"day":world.day}


func deal(peer: int, c: Dictionary, i: int, args: Array) -> String:
	var inv: Dictionary = c.inventory
	var route: Dictionary = c.get("cargo",{})
	var action: String = args[0]
	if action == "deliver":
		if route.get("end",-1) != i or i < 0:
			return "Take the sealed parcel to the destination"
		c.erase("cargo")
		c.delivered = world.day
		var g := GOODS.find(route.item)
		var stock := stock_at(i)
		stock[g] = mini(32,stock[g]+3)
		world._grant(peer,"Coins",route.pay)
		world.count_coins("Courier contracts",route.pay)
		award(peer,"route",6)
		return "Delivered • %d Coins and 6 renown" % route.pay
	if i < 0 or args.size() < 2 or not args[1] is int or args[1] != i:
		return "Move to the market and refresh prices"
	if action == "accept":
		if i >= world.towns.size() or not route.is_empty() or c.get("delivered",-1) >= world.day:
			return "One delivery per game day"
		var job := offer(i)
		if args != ["accept",i,job.end,job.item,world.day]:
			return "The contract changed • check the new offer"
		if inv.get(job.item,0) < 3:
			return "Bring three " + job.item
		inv[job.item] -= 3
		c.cargo = job
		world._push_inventory(peer)
		return "Sealed parcel • deliver at " + market_name(job.end)
	if args.size() != 5 or not args[2] is int or args[2] < 0 or args[2] >= GOODS.size():
		return "Invalid offer"
	var g: int = args[2]
	var buy := action == "buy"
	var amount := price(i,g,buy)
	var stock := stock_at(i)
	if not args[3] is int or not args[4] is int or args[3] != amount or args[4] != world.day:
		return "The quote changed • review the new price"
	var item: String = GOODS[g]
	if buy:
		if stock[g] <= 0 or inv.get("Coins",0) < amount:
			return "Sold out or short of coins"
		stock[g] -= 1
		inv.Coins -= amount
		world._grant(peer,item,1)
	else:
		if stock[g] >= 32 or inv.get(item,0) <= 0:
			return "No more demand or no goods carried"
		stock[g] += 1
		inv[item] -= 1
		world._grant(peer,"Coins",amount)
	world.count_coins("Regional markets",-amount if buy else amount)
	return "Bought " + item if buy else "Sold " + item


func use(peer: int,c: Dictionary,at: Vector3,args: Variant) -> void:
	if not args is Array or args.is_empty() or args.size() > 5 or not args[0] is String:
		return
	refresh()
	var key: String = world.peer_key[peer]
	var place := location(at)
	var action: String = args[0]
	var social = world.social
	var id: int = social.party_of.get(key,0)
	var note := ""
	var tab := 0
	match action:
		"tab":
			if args.size() != 2 or not args[1] is int or args[1] < 0 or args[1] >= TABS.size():
				return
			tab = args[1]
		"match":
			if args.size() != 2 or not args[1] is int or args[1] < 0 or args[1] >= world.vaults.size() or c.health <= 0:
				return
			note = match_vault(peer,args[1])
		"cancel":
			queue.erase(peer)
		"vault":
			if id and social.parties[id][0] == key and args.size() == 2 and args[1] is int and args[1] >= 0 and args[1] < world.vaults.size():
				rally(peer,args[1])
		"rally":
			if id and social.parties[id][0] == key:
				rally(peer,-1)
		"clear":
			if id and social.parties[id][0] == key:
				goals.erase(id)
				sync_goal(id)
		"send":
			if args.size() != 3 or not args[1] is String or not args[2] is String:
				return
			tab = 1
			note = letter(peer,c,args[1],args[2])
		"discard":
			if args.size() != 2 or not args[1] is int:
				return
			tab = 1
			for entry in c.get("inbox",[]):
				if entry[0] == args[1]:
					c.inbox.erase(entry)
					world.saving.soon(world.saving.char_part(key))
					break
		"accept","deliver","buy","sell":
			if c.health <= 0:
				return
			tab = 2
			note = deal(peer,c,place,args)
			world.saving.soon(world.saving.char_part(key))
		_:
			return
	var data := {"tab":tab,"note":note}
	match tab:
		0:
			data.party = social.party(key).size()
			data.lead = data.party > 0 and social.party(key)[0] == key
			data.waiting = queue.get(peer,-1)
			data.online = world.peer_key.size()
		1:
			data.inbox = c.get("inbox",[]).duplicate(true)
		2:
			data.place = place
			data.day = world.day
			if place >= 0:
				data.market = market_name(place)
				data.quotes = []
				for g in GOODS.size():
					data.quotes.append([GOODS[g],stock_at(place)[g],price(place,g,true),price(place,g,false)])
			if c.has("cargo"):
				data.cargo = c.cargo
			elif place >= 0 and place < world.towns.size() and c.get("delivered",-1) < world.day:
				data.offer = offer(place)
		3:
			data.rows = standings()
			data.points = ledger.scores.get(key,{}).get("total",0)
			data.season = Balance.SEASONS[world.season()]
	send(peer,data)
