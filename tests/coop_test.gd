extends SceneTree
## Headless check, co-op: a friend joins a host, cooks a batch and serves a kid.
## Start a host first:  godot --headless -- --host --autostart --fast --calm
## Then:                godot --headless -s res://tests/coop_test.gd -- --join=127.0.0.1

var failures := 0
var main

const TIME_LIMIT := 60.0  # a stuck test stops here instead of hanging


func _initialize() -> void:
	create_timer(TIME_LIMIT, true, false, true).timeout.connect(func():
		print("FAIL test took longer than %d s, stopped" % TIME_LIMIT)
		quit(2))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)  # reads --join and connects

	await _wait_for(func(): return main.in_game, 10.0)
	_check(main.in_game, "joined the host")
	var me: int = main.network.my_id()
	var st: Dictionary = main.stations
	_check(main.network.players.has(1), "host's cook is visible")

	await _wait_for(func(): return main.service.started, 10.0)
	_check(main.service.started, "host started the service")
	await _wait_for(func(): return main.kids.mirrors.size() > 0, 16.0)
	_check(main.kids.mirrors.size() > 0, "kids show up on the friend's game")

	main.service.request_order({"raw_steak": 1})
	await _wait_for(func(): return not st.dolly.crates.is_empty(), 15.0)
	main.hands.request_interact("dolly")
	await _wait_for(func(): return main.hands.pushes_cart(me), 3.0)
	main.hands.request_interact("fridge")
	await _wait_for(func(): return main.service.stock.raw_steak > 0, 3.0)
	main.hands.request_let_go()
	await _wait_for(func(): return main.hands.of(me) == null, 3.0)
	_check(main.service.stock.raw_steak == 24, "friend ordered a stack of steaks and put it away")
	main.hands.request_interact("fridge")
	await _wait_for(func(): return main.hands.of(me) != null, 3.0)
	_check(main.hands.of(me) != null and main.hands.of(me).t == "raw_steak", "friend took raw steaks")
	main.hands.request_interact("grill")
	main.hands.request_interact("grill")
	await _wait_for(func(): return st.grill.state == "ready", 12.0)
	_check(st.grill.state == "ready", "grill batch cooked on the host, seen by the friend")
	main.hands.request_interact("grill")
	await _wait_for(func(): return main.hands.of(me) != null, 3.0)
	main.hands.request_interact("dish_0")
	await _wait_for(func(): return st.dish_0.count == 12, 3.0)
	_check(st.dish_0.count == 12, "friend refilled the steak dish")

	# Wait for a kid with a glass at the pass, then fill a plate for them.
	await _wait_for(func(): return main.kids.mirrors.values().any(func(kid): return kid.glass_no > 0 and not kid.wants.is_empty()), 15.0)
	var kid = main.kids.mirrors.values().filter(func(k): return k.glass_no > 0 and not k.wants.is_empty()).front()
	_check(kid != null, "a kid waits at the pass, seen by the friend")
	main.hands.request_interact("plates")
	for food: String in kid.wants:
		main.hands.request_interact("dish_%d" % main.service.foods().find(food))
	await _wait_for(func(): var h = main.hands.of(me); return h != null and h.t == "plate" and h.on.size() == kid.wants.size(), 3.0)
	_check(st.dish_0.count == 11, "friend filled a plate with what the kid asked for")

	main.hands.request_put(main.hands.spots.keys()[0])
	await _wait_for(func(): return main.hands.drops.size() == 1 and main.hands.drop_nodes.size() == 1, 3.0)
	_check(main.hands.drops.size() == 1 and main.hands.of(me) == null, "friend put the plate down, seen on their game")
	main.hands.request_pick(main.hands.drops.keys()[0])
	await _wait_for(func(): return main.hands.of(me) != null, 3.0)
	_check(main.hands.of(me) != null and main.hands.drops.is_empty(), "friend picked it back up")

	main.hands.request_interact("pass")
	await _wait_for(func(): return main.service.served >= 1, 3.0)
	_check(main.service.served == 1 and main.hands.of(me) == null, "friend gave the plate")

	await _wait_for(func(): return main.kids.mirrors.values().any(func(kid): return kid.has_food), 3.0)
	_check(main.kids.mirrors.values().any(func(kid): return kid.has_food), "the served kid carries the meal, seen by the friend")
	_check(st.fridge._uses_seen == 1 and main.network.players[1]._body != null, "the fridge opened on the friend's game too")

	print("ALL OK" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


func _wait_for(cond: Callable, seconds: float) -> void:
	var waited := 0.0
	while not cond.call() and waited < seconds:
		await create_timer(0.1).timeout
		waited += 0.1


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1
