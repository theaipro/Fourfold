extends "res://room_tests.gd"
const Codes=preload("res://room_codes.gd")

func check_flow():
	var host=branch()
	var guest=branch()
	var other=branch()
	var net=host.net
	for device in rooms:
		device.net.configured_endpoint=""
		device.net.use_custom=false
		device.net.discovery_port=35549
		device.net.hub_address="127.0.0.1:35540"
	net.port=35539
	check(net.service().is_empty(),"Saved address stays inactive until selected")
	guest.net.join_friends("ABC0IO")
	check(guest.net.mode=="offline" and "six" in guest.status,"Reject malformed code before connecting")
	guest.net.join_friends("ABCDEF")
	check("unavailable" in guest.status and guest.net.mode=="offline","No external calls for service codes without an endpoint")
	net.create_friends(1)
	if not check(await until(func():return net.mode=="host"),"Create nearby room without directory"):
		finish()
		return
	var code=net.room_code
	check(Codes.valid(code) and Codes.nearby(code),"Six-character nearby code")
	guest.net.join_friends(code.to_lower().insert(3,"-"))
	if not check(await until(func():return guest.net.labels.size()==2),"UDP code search discovers host and joins over ENet"):
		finish()
		return
	other.net.join_friends(code)
	check(await until(func():return "full" in other.status),"Full nearby room has a specific message")
	guest.net.close()
	check(await until(func():return net.labels.size()==1),"Guest departure releases lobby seat")
	guest.net.join_friends(code)
	check(await until(func():return guest.net.labels.size()==2),"Reuse active code after a guest leaves")
	net.lobby_until=Time.get_ticks_msec()-1
	check(await until(func():return net.mode=="offline" and host.status==Codes.EXPIRED),"Inactive nearby room expires")
	guest.net.close()
	if not check(hub.setup(null,35540,true),"Launch test directory on loopback"):
		finish()
		return
	for device in rooms:
		device.net.configured_endpoint="localhost:35540"
	net.create_friends(2)
	if not check(await until(func():return net.labels.size()==1,4000),"Default service selected using asynchronous hostname lookup"):
		finish()
		return
	var key=net.room_code
	check(Codes.valid(key) and not Codes.nearby(key),"Separate service code namespace")
	guest.net.join_friends("AAAAAA" if key!="AAAAAA" else "AAAAAB")
	check(await until(func():return "not found" in guest.status),"Unknown service code tells player to check it")
	guest.net.join_friends(key.to_lower().insert(3," "))
	check(await until(func():return guest.net.labels.size()==2 and guest.sim.size==2),"Guest needs only code, including in a team room")
	hub.rooms[key].game.net.lobby_until=Time.get_ticks_msec()-1
	check(await until(func():return guest.status==Codes.EXPIRED and host.status==Codes.EXPIRED),"Expiry informs both waiting clients")
	check(await until(func():return not hub.rooms.has(key)),"Reclaim expired room")
	other.net.join_friends(key)
	check(await until(func():return other.status==Codes.EXPIRED),"Retired code cannot open another room")
	net.create_friends(1)
	check(await until(func():return net.labels.size()==1 and net.room_code!=key),"Fresh code after expiry")
	guest.net.configured_endpoint="127.0.0.1:35535"
	guest.net.create_friends(1)
	guest.net.deadline=Time.get_ticks_msec()-1
	check(await until(func():return "unavailable" in guest.status),"Unavailable service offers nearby play")
	print("Code-only flow checks ",checks," failures ",fails)
	finish()
