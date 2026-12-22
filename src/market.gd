extends RefCounted
## The exchange, bank boxes, chests, and trade from hand to hand, on the server.
##
## What is held stays on the world (offers, trades, prices, characters, so
## that saving and the tests find it where it always was); what is done with
## it is here. Split out of world.gd, which was over 6,000 lines.

const Balance := preload("res://src/balance.gd")
const Items := preload("res://src/items.gd")
const Wear := preload("res://src/wear.gd")

var world

## Server: the chest or bank box a player is using, as {items, wear, limit,
## title}, or null if they are not beside it. Id -1 is the player's own bank
## box, which is the same at every town.
func _container(peer: int, id: int) -> Variant:
	var c = world._char(peer)
	var at = world.player_position(peer)
	if c == null or at == null:
		return null
	if id == -1:
		if not world._at_service(at, "bank"):
			return null
		return {"items": c["bank"], "wear": c["bank_wear"], "limit": _bank_room(c), "title": "Your bank box"}
	var hall = world.structures.get(id)
	if hall != null and hall.kind == "guildhall":
		var guild: Dictionary = world.civ.civs.get(hall.civ, {})
		if at.distance_to(hall.position) > 7.0 or guild.is_empty() or c.civ != hall.civ or not guild.members.has(world.peer_key[peer]):
			world._notice(peer,"Only members at their guild hall can use its stores")
			return null
		return {"items":hall.items, "wear":hall.wear, "limit":world.CHEST_LIMIT * 4, "title":guild.name + " • Guild stores"}
	if not world.structures.has(id) or world.structures[id].kind != "chest" or at.distance_to(world.structures[id].position) > 7.0:
		return null
	# A chest on a civilization's land is for its members only.
	var land: Dictionary = world.claim_at(world.structures[id].position)
	if not land.is_empty() and land["id"] != c["civ"]:
		world._notice(peer, "This chest belongs to %s" % land["name"])
		return null
	# And one kept for its officers is for them and the leader.
	if not land.is_empty() and world.structures[id].locked and world.civ.rank(peer) < 1:
		world._notice(peer, "This chest is kept for the officers of %s" % land["name"])
		return null
	# Anywhere else it is for whoever built it, and their civilization.
	var chest = world.structures[id]
	var title: String = "Chest of %s" % land["name"] if not land.is_empty() else "Chest"
	if land.is_empty() and chest.owner_key != "":
		if not world._chest_opens(chest, world.peer_key[peer], c):
			world._notice(peer, "This chest belongs to %s" % world._owner_name(chest.owner_key))
			return null
		title = "Your chest" if chest.owner_key == world.peer_key[peer] else "%s's chest" % world._owner_name(chest.owner_key)
	return {"items": chest.items, "wear": chest.wear, "limit": world.CHEST_LIMIT, "title": title}


## Server: send a player what is in a chest or bank box they are using.
## `refresh` is for news (a balance read, a wallet linked) that should change
## the window if it is open, and not open it if it is not.
func _show_chest(peer: int, id: int, refresh := false) -> void:
	var box = _container(peer, id)
	if box == null:
		return
	var more: Dictionary = _bank_terms(world._char(peer)) if id == -1 else {}
	if id == -1:
		more["wallets"] = world.boing.bank_words(world.peer_key.get(peer, ""), world._char(peer))
		more["refresh"] = refresh
		world.boing.freshen(peer, world._char(peer))
	if world._is_local(peer):
		world.hud.show_chest(id, box["items"], box["title"], more)
	else:
		world.cl_chest.rpc_id(peer, id, box["items"], box["title"], more)


# --- Things to spend coins on (server) ----------------------------------------


## How much weight a character's bank box holds today: more while the rent on
## a second box is paid.
func _bank_room(c: Dictionary) -> float:
	return world.BANK_LIMIT + (Balance.BANK_RENT_ROOM if world.cal_day() < int(c.get("bank_rent", 0)) else 0.0)


## What the bank says about a second box, and what its button offers.
func _bank_terms(c: Dictionary) -> Dictionary:
	var days: int = int(c.get("bank_rent", 0)) - world.cal_day()
	var held: float = Items.weight(c["bank"])
	var room: String = "In it: %d of %d by weight. " % [roundi(held), roundi(_bank_room(c))]
	if days > 0:
		return {"text": room + "The second box is paid for %d more day%s." % [days, "" if days == 1 else "s"], "button": "Pay %d more days" % Balance.BANK_RENT_DAYS}
	if held > world.BANK_LIMIT:
		return {"text": room + "The rent on the second box has run out. Take out what you like; nothing more goes in.", "button": "Rent it again"}
	return {"text": room + "A second box doubles the room: %d coins for %d days." % [Balance.BANK_RENT_COINS, Balance.BANK_RENT_DAYS], "button": "Rent"}


## Server: a player pays for a second bank box, or for more days of one.
func _bank_rent(peer: int, c: Dictionary) -> void:
	var paid_to: int = maxi(int(c.get("bank_rent", 0)), world.cal_day())
	if paid_to - world.cal_day() + Balance.BANK_RENT_DAYS > Balance.BANK_RENT_AHEAD:
		world._notice(peer, "The second box is paid for %d days already" % (paid_to - world.cal_day()))
		return
	if world._charge(peer, c, Balance.BANK_RENT_COINS, "A second box"):
		c["bank_rent"] = paid_to + Balance.BANK_RENT_DAYS
		world._push_inventory(peer)
		world._notice(peer, "The second box is yours for %d days" % (c["bank_rent"] - world.cal_day()))


## What a player sees at the exchange: for each item the last price and the
## best offers either way, their own offers, and what is waiting for them.
func _show_exchange(peer: int) -> void:
	var c = world._char(peer)
	var book := {}
	for item in world.last_price:
		book[item] = {"last": world.last_price[item]}
		var trend: int = _price_trend(item)
		if trend != 0:
			book[item]["trend"] = trend
	var own: Array = []
	for offer in world.offers.values():
		if offer["key"] == world.peer_key[peer]:
			own.append([offer["id"], offer["kind"], offer["item"], offer["amount"], offer["price"]])
			continue
		if not book.has(offer["item"]):
			book[offer["item"]] = {}
		var entry: Dictionary = book[offer["item"]]
		var kind: String = offer["kind"]
		# The cheapest seller and the highest buyer are the ones that matter.
		var better: bool = not entry.has(kind) or (offer["price"] < entry[kind][0] if kind == "sell" else offer["price"] > entry[kind][0])
		if better:
			entry[kind] = [offer["price"], offer["amount"]]
	var state := {"book": book, "mine": own, "collect": c["collect"]}
	if world._is_local(peer):
		world.hud.market.show_exchange(state)
	else:
		world.cl_exchange.rpc_id(peer, state)


## Write a sale into the day's line of the price log, and forget the lines
## that are too old.
func _log_price(item: String, price: int, count: int) -> void:
	var today: int = world.cal_day()
	var days: Array = world.price_log.get(item, [])
	while not days.is_empty() and (today - int(days[0][0]) >= Balance.PRICE_DAYS or int(days[0][0]) > today):
		days.pop_front()
	if days.is_empty() or int(days[-1][0]) != today:
		days.append([today, price, price, 0, 0])
	var line: Array = days[-1]
	line[1] = mini(line[1], price)
	line[2] = maxi(line[2], price)
	line[3] += price * count
	line[4] += count
	world.price_log[item] = days


## The price log of one thing as a player is shown it: for each day with a
## sale, [days ago, lowest, highest, average, how many], oldest first.
func price_days(item: String) -> Array:
	var today: int = world.cal_day()
	var rows: Array = []
	for line in world.price_log.get(item, []):
		var ago: int = today - int(line[0])
		if ago >= 0 and ago < Balance.PRICE_DAYS and int(line[4]) > 0:
			rows.append([ago, line[1], line[2], roundi(float(line[3]) / line[4]), line[4]])
	return rows


## Whether a thing sold for more (1) or less (-1) on the last day it sold
## than on the day it sold before that, or 0 if it did not or cannot be said.
func _price_trend(item: String) -> int:
	var rows: Array = price_days(item)
	if rows.size() < 2:
		return 0
	return signi(int(rows[-1][3]) - int(rows[-2][3]))


func _show_prices(peer: int, item: String) -> void:
	if world._is_local(peer):
		world.hud.market.show_prices(item, price_days(item))
	else:
		world.cl_prices.rpc_id(peer, item, price_days(item))


## Post an offer. Whatever it promises is set aside at once. It is matched
## against waiting offers, best price first, and whatever is left waits.
func _post_offer(peer: int, kind: String, item: String, amount: int, price: int) -> void:
	var c = world._char(peer)
	var inv: Dictionary = c["inventory"]
	var key: String = world.peer_key[peer]
	if kind not in ["sell", "buy"] or not Items.on_exchange(item) or amount < 1 or amount > 9999 or price < 1 or price > 100000:
		return
	var mine: int = 0
	for offer in world.offers.values():
		if offer["key"] == key:
			mine += 1
	if mine >= world.MAX_OFFERS:
		world._notice(peer, "You already have %d offers" % world.MAX_OFFERS)
		return
	if kind == "sell" and int(inv.get(item, 0)) < amount:
		world._notice(peer, "You do not have that many")
		return
	# Something that wears out is sold only unused: the worn one stays.
	if kind == "sell" and int(inv.get(item, 0)) - amount < Wear.worn_count(c["wear"], item):
		world._notice(peer, "Only an unused one can be sold here. Mend it first")
		return
	if kind == "buy" and int(inv.get("Coins", 0)) < amount * price:
		world._notice(peer, "You do not have enough coins")
		return
	inv[item if kind == "sell" else "Coins"] -= amount if kind == "sell" else amount * price

	var left: int = amount
	var gained := {}
	while left > 0:
		var best = null
		for offer in world.offers.values():
			if offer["item"] != item or offer["kind"] == kind or offer["key"] == key:
				continue
			if (offer["price"] < price) if kind == "sell" else (offer["price"] > price):
				continue
			if best == null or ((offer["price"] > best["price"]) if kind == "sell" else (offer["price"] < best["price"])):
				best = offer
		if best == null:
			break
		# The deal is done at the price of the offer that was waiting.
		var count: int = mini(left, best["amount"])
		var coins: int = count * best["price"]
		var paid: int = coins - int(ceil(coins * world.EXCHANGE_FEE))
		world.count_coins("Exchange fee", paid - coins)
		var other: Dictionary = world.characters[best["key"]]
		if kind == "sell":
			gained["Coins"] = int(gained.get("Coins", 0)) + paid
			other["collect"][item] = int(other["collect"].get(item, 0)) + count
		else:
			# The buyer set aside their own price; give back the difference.
			gained[item] = int(gained.get(item, 0)) + count
			gained["Coins"] = int(gained.get("Coins", 0)) + count * (price - best["price"])
			other["collect"]["Coins"] = int(other["collect"].get("Coins", 0)) + paid
		world.last_price[item] = best["price"]
		_log_price(item, best["price"], count)
		best["amount"] -= count
		if best["amount"] <= 0:
			world.offers.erase(best["id"])
		left -= count
		for id in world.peer_key:
			if world.peer_key[id] == best["key"]:
				world._notice(id, "Your offer for %s was taken up. Collect at an exchange" % item.to_lower())
	if int(gained.get("Coins", 1)) == 0:
		gained.erase("Coins")
	if left > 0:
		world.offers[world.next_offer_id] = {"id": world.next_offer_id, "key": key, "kind": kind, "item": item, "amount": left, "price": price}
		world.next_offer_id += 1
	world._push_inventory(peer)
	world._grant_all(peer, gained)


# --- Trading between two players (server) -----------------------------------


## A player has pressed the trade key. If the player beside them has already
## asked, the trade begins; otherwise that player is asked.
func _trade_ask(peer: int, pos: Vector3) -> void:
	if world.trades.has(peer):
		return
	var other: int = 0
	var nearest: float = 6.0
	for id in world.peer_key:
		var at = world.player_position(id)
		if id != peer and at != null and not world.trades.has(id) and pos.distance_to(at) < nearest:
			nearest = pos.distance_to(at)
			other = id
	if other == 0:
		world._notice(peer, "Nobody is close enough to trade with")
		return
	var asked: Dictionary = world.trade_asks.get(other, {})
	if asked.get("to", 0) == peer and Time.get_ticks_msec() - asked["at"] < 30000:
		world.trade_asks.erase(other)
		world.trade_asks.erase(peer)
		world.trades[peer] = {"with": other, "offer": {}, "ok": false}
		world.trades[other] = {"with": peer, "offer": {}, "ok": false}
		_show_trade(peer)
		return
	world.trade_asks[peer] = {"to": other, "at": Time.get_ticks_msec()}
	world._notice(peer, "You ask %s to trade" % world.player_names.get(other, "them"))
	world._notice(other, "%s wants to trade. Press T beside them to agree" % world.player_names.get(peer, "Someone"))


## Send both sides of a trade how it stands.
func _show_trade(peer: int) -> void:
	for id in [peer, world.trades[peer]["with"]]:
		var deal: Dictionary = world.trades[id]
		var theirs: Dictionary = world.trades[deal["with"]]
		var state := {"with": world.player_names.get(deal["with"], "They"), "mine": deal["offer"], "theirs": theirs["offer"], "ok_mine": deal["ok"], "ok_theirs": theirs["ok"]}
		if world._is_local(id):
			world.hud.market.show_trade(state)
		else:
			world.cl_trade.rpc_id(id, state)


func _end_trade(peer: int, text: String) -> void:
	var other: int = world.trades[peer]["with"]
	world.trades.erase(peer)
	world.trades.erase(other)
	for id in [peer, other]:
		if world._is_local(id):
			world.hud.market.end_trade()
			world.player.show_message(text)
		elif world.peer_key.has(id):
			world.cl_trade_end.rpc_id(id, text)


## Both have confirmed: check each still has what they offered, then swap.
func _finish_trade(peer: int) -> void:
	var other: int = world.trades[peer]["with"]
	for id in [peer, other]:
		var has: Dictionary = world._char(id)["inventory"]
		for item in world.trades[id]["offer"]:
			if int(has.get(item, 0)) < int(world.trades[id]["offer"][item]):
				_end_trade(peer, "The trade fell through: something offered was no longer there")
				return
	for id in [peer, other]:
		var giver: Dictionary = world._char(id)
		var taker: Dictionary = world._char(world.trades[id]["with"])
		for item in world.trades[id]["offer"]:
			var amount: int = world.trades[id]["offer"][item]
			if amount <= 0:
				continue
			# A tool's wear goes with it: new ones first, then the least worn.
			Wear.move(item, amount, int(giver["inventory"][item]), giver["wear"], taker["wear"])
			giver["inventory"][item] -= amount
			taker["inventory"][item] = int(taker["inventory"].get(item, 0)) + amount
	world._push_inventory(peer)
	world._push_inventory(other)
	_end_trade(peer, "The trade is done")
