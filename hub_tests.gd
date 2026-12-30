extends SceneTree

# Loopback packets, actual ENet peers and the gameplay scene. Run with
# --headless --max-fps 120 --script hub_tests.gd. Requires UDP 35440..35448.
const PORT=35440
var hub=preload("res://hub.gd").new()
var client=PacketPeerUDP.new()
var clients=[]
var failures=0
var tests=0

func _initialize():
	root.add_child(hub)
	call_deferred("run")

func check(ok,label):
	tests+=1
	if ok: print("PASS ",label)
	else:
		failures+=1
		push_error(label)
	return ok

func query(body):
	client.put_packet(body.to_ascii_buffer())
	for _i in range(45):
		await process_frame
		if client.get_available_packet_count()>0:
			return client.get_packet().get_string_from_ascii()
	return ""

func connect_player(info,code):
	var branch=Node.new()
	branch.name="Visitor"+str(clients.size())
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(),branch.get_path())
	var game=load("res://main.tscn").instantiate()
	game.is_room=true
	branch.add_child(game)
	clients.append(game)
	game.net.join_server("127.0.0.1:"+str(info.port)+"#"+code)
	return game

func disconnect_players():
	for game in clients:
		var branch=game.get_parent()
		game.net.close()
		set_multiplayer(null,branch.get_path())
		branch.free()
	clients.clear()

func finish():
	disconnect_players()
	for code in hub.rooms.keys(): hub.retire(code)
	hub.free()
	client.close()
	print("Hub tests ",tests," failures ",failures)
	quit(failures)

func run():
	if not check(hub.setup(null,PORT,true),"Bind UDP directory"):
		finish()
		return
	client.set_dest_address("127.0.0.1",PORT)
	if not check(await query("FF3|x|JOIN|1|XXXXXX")=="FF3|x|ERR|Room not found","Reject unknown code over UDP"):
		finish()
		return
	var raw=await query("FF3|creator|CREATE|1|-")
	if not check(raw.begins_with("FF3|creator|OK|") and raw.get_slice("|",4).length()==6,"Six-character invite"):
		finish()
		return
	var code=raw.get_slice("|",4)
	var private_room=hub.rooms[code]
	check(await query("FF3|creator|CREATE|1|-")==raw and hub.rooms.size()==1,"Datagram retry returns the same invite")
	var joined=await query("FF3|guest|JOIN|3|"+code)
	check(joined=="FF3|guest|OK|"+str(private_room.port)+"|"+code,"Code selects creator's format")
	check(await query("FF3|third|JOIN|1|"+code)=="FF3|third|ERR|Room full","Do not overbook a duel during handshakes")
	var qa=await query("FF3|a|QUICK|1|-")
	var qb=await query("FF3|b|QUICK|1|-")
	var qc=await query("FF3|c|QUICK|1|-")
	var qd=await query("FF3|d|QUICK|3|-")
	if not check(qa.contains("|OK|") and qb.get_slice("|",4)==qa.get_slice("|",4) and qa.get_slice("|",4)!=code,"Two requests share a public match, separate from friends"):
		finish()
		return
	var first=hub.rooms[qa.get_slice("|",4)]
	check(qc.get_slice("|",4)!=first.code and qd.get_slice("|",4)!=qc.get_slice("|",4),"Separate formats and simultaneous pairs")
	check(first.game.net.multiplayer!=private_room.game.net.multiplayer and first.game.sim!=private_room.game.sim,"Isolated multiplayer and simulation state")
	var now=Time.get_ticks_msec()
	for body in ["FF3|x|CREATE|99|-","FF3|x|OTHER|1|-","FF3||CREATE|1|-","FF3|a|CREATE|1|extra|part"]:
		check(hub.request(body,"127.0.0.1",42,now)=="","Ignore invalid request "+body)
	for i in range(hub.ROOMS-hub.rooms.size()):
		await query("FF3|fill%d|CREATE|2|-"%i)
	check(await query("FF3|overflow|CREATE|1|-")=="FF3|overflow|ERR|Hub full","Room cap")
	hub.maintain(now+hub.RESERVATION_MS+200)
	check(hub.available(private_room),"Unused reservations released")
	for other in hub.rooms.keys():
		if other not in [code,first.code]:
			hub.rooms[other].last_used=now-hub.EMPTY_MS
	hub.maintain(now)
	check(hub.rooms.size()==2,"Empty rooms expire")
	var visitor=connect_player(private_room,code)
	var a=connect_player(first,first.code)
	var b=connect_player(first,first.code)
	for _i in range(360):
		await process_frame
		if a.net.latest_tick>0 and b.net.latest_tick>0 and visitor.net.token!="": break
	check(visitor.net.token!="" and private_room.game.net.seats.size()==1 and not private_room.game.net.live,"Friend lobby stays idle while another room plays")
	check(a.net.live and b.net.live and a.me!=b.me and first.game.net.seats.size()==2,"Two human seats start a quick fight")
	check(a.net.latest_tick>0 and b.net.latest_tick>0,"Server snapshots arrive on both clients")
	check(await query("FF3|late|JOIN|1|"+first.code)=="FF3|late|ERR|Fight in progress","No mid-round directory joins")
	a.pending="water"
	for _i in range(180):
		await process_frame
		if a.sim.fighters[b.me].hp<1000 and b.sim.fighters[b.me].hp<1000: break
	check(a.sim.fighters[b.me].hp<1000 and a.sim.fighters[b.me].hp==b.sim.fighters[b.me].hp,"Water hit simulated by host and replicated to both clients")
	check(private_room.game.sim.fighters[0].hp==1000 and private_room.game.sim.tick==0,"No damage or tick leakage into private fight")
	hub.maintain(Time.get_ticks_msec()+hub.EMPTY_MS+100)
	check(hub.rooms.size()==2,"Occupied rooms survive idle cleanup")
	disconnect_players()
	for _i in range(30): await process_frame
	for room in hub.rooms.values():
		room.game.net.expires.clear()
	hub.maintain(Time.get_ticks_msec()+hub.EMPTY_MS*3)
	check(hub.rooms.is_empty(),"Released rooms return to the pool")
	check((await query("FF3|reuse|CREATE|1|-")).get_slice("|",3)==str(PORT+1),"First port can be reused")
	finish()
