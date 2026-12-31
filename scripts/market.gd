class_name Market
## Buying and selling. Prices change a little every day; each day somebody badly wants one thing.

static var goods: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/market.json"))

static func open() -> bool:
	return Game.hour >= 7.0 and Game.hour < 18.0

static func wanted() -> String:
	var grows: Array = goods.sell.keys().filter(func(crop: String) -> bool: return not goods.sell[crop].has("fish") and Farm.can(crop))        # not everybody has a rod
	var luck := func(crop: String) -> int: return rand_from_seed(hash("%s%d" % [crop, Game.day]))[0]          # its own number for each: it stays the same when you sell something else
	return grows.reduce(func(best: String, crop: String) -> String: return crop if luck.call(crop) > luck.call(best) else best)

static func price(crop: String) -> int:
	var today: float = goods.sell[crop].price * (0.85 + (hash("%s%d" % [crop, Game.day]) % 40) / 100.0)
	return roundi(today * (1.6 if crop == wanted() else 1.0))

static func sell(crop: String, amount: int) -> bool:
	var pays := price(crop) * amount          # before it is gone: some things are wished for only while you have them
	if not Game.take(crop, amount):
		return false
	Farm.earn(pays)
	Game.set_flag("sold_" + crop, Game.day)
	return true

static func buy(item: String) -> bool:
	var stall: Dictionary = [goods.animals, goods.timber, goods.farm, goods.buy, home()].filter(func(shelf: Dictionary) -> bool: return item in shelf)[0]
	var cost: int = stall[item].price
	if not Game.take("rupees", cost):
		if item not in ["rice", "lentils", "seed_radish"] or Game.count(item) > 0:
			return false
		Story.toast.emit("\"Pay me when the pumpkins come,\" says Suntali.")      # dinner is never out of reach, nor a new beginning: without money and without a seed nothing would ever grow again
	if stall == goods.farm: Game.set_flag(item); Story.toast.emit(Farm.data.words.bought)
	else: Game.give(item, stall[item].get("amount", 1))
	return true

## "a red dhaka rug" on a price list
static func short(words: String) -> String: var bare := words.trim_prefix("a ").trim_prefix("an "); return bare[0].to_upper() + bare.substr(1)

## What Suntali has for the house: name and price are in data/home.json.
static func home() -> Dictionary:
	var shelf := {}
	for what: String in Home.for_sale(): shelf["decor_" + what] = Home.thing(what)
	return shelf

## The answers to choose from at a stall, in the same form as any other talk.
static func talk(about: String) -> Dictionary:
	var answers := []; var more := []; var stall := about.get_slice(":", 0); var from := int(about.get_slice(":", 1)) if ":" in about else 0
	match stall:
		"sell":
			for crop: String in goods.sell:
				var have := Game.count(crop)
				if have:
					var it: Dictionary = goods.sell[crop]
					answers.append({"text": "%d %s" % [have, it.one if have == 1 else it.many], "item": crop, "price": have * price(crop), "do": ["sell:%s:%d" % [crop, have]], "go": "market_sell"})
		"buy", "animals", "timber", "farm", "home":
			var shelf: Dictionary = home() if stall == "home" else goods[stall]
			for item: String in shelf:
				if Game.has_flag(item) or Game.count(item) >= shelf[item].get("most", 1e9): continue
				answers.append({"text": short(shelf[item].name), "item": item, "price": int(shelf[item].price), "do": ["buy:" + item]})
			if from >= answers.size(): from = 0          # that was the last one on its page
			for answer: Dictionary in answers: answer.go = "market_%s:%d" % [stall, from]          # and you stay on it
			if stall == "buy": more = [{"text": "To build", "go": "market_timber"}, {"text": "For the house", "go": "market_home"}, {"text": "For the farm", "go": "market_farm"}]
		"board":
			return {"lines": [["note", "Wanted today: %s, at a very good price. %s." % [goods.sell[wanted()].many, goods.wishes[Game.day % goods.wishes.size()]]],
				["note", goods.news[goods.news.keys().filter(func(lamps: String) -> bool: return Game.lamps.size() >= int(lamps)).back()]]]}        # the last thing that changed, see scripts/village/shown.gd
	var line := "%d rupees" % Game.count("rupees")
	if stall == "sell" and answers.is_empty():
		return {"lines": [["market", "Nothing to sell? Then sit. Sitting is free."]]}
	return {"lines": [["market", line]], "choose": Farm.page(answers, "market_" + stall, from, Farm.many() + (2 - more.size() if more else 0)) + more + [{"text": "Done"}]}
