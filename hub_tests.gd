extends SceneTree

# Loopback packets, actual ENet peers and the gameplay scene. Run with
# --headless --max-fps 120 --script hub_tests.gd. Requires UDP 35440..35448.
const PORT=35440
const Codes=preload("res://room_codes.gd")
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

func check_limits():
	var now=Time.get_ticks_msec()+hub.EMPTY_MS*5
	var lookup="FF4|lookup|JOIN|1|XXXXXX"
	for i in range(hub.IP_LIMIT):
		hub.request(lookup,"127.0.0.3",i,now)
	check(hub.request(lookup,"127.0.0.3",20,now).ends_with(hub.THROTTLED),"Per-address throttle")
	check(hub.request(lookup,"127.0.0.4",20,now).ends_with(hub.NOT_FOUND),"Separate client can still look up rooms")
	for i in range(hub.REQUEST_LIMIT):
		hub.request(lookup,"127.0.0."+str(i+5),i,now)
	check(hub.request(lookup,"127.0.0.2",21,now).ends_with(hub.THROTTLED),"Global throttle")
	check(hub.request(lookup,"127.0.0.3",22,now+1000).ends_with(hub.NOT_FOUND),"Throttle recovers")

func run():
	if not check(hub.setup(null,PORT,true),"Bind UDP directory"):
		finish()
		return
	client.set_dest_address("127.0.0.1",PORT)
	if not check(await query("FF4|x|JOIN|1|XXXXXX")=="FF4|x|ERR|"+hub.NOT_FOUND,"Reject unknown code over UDP"):
		finish()
		return
	check(await query("FF3|old|CREATE|1|-")=="FF3|old|ERR|"+Codes.UPDATE and hub.rooms.is_empty(),"Old client gets an upgrade notice")
	check(await query("FF4|bad|JOIN|1|A1")=="FF4|bad|ERR|"+hub.BAD_CODE,"Reject malformed code")
	check(await query("FF4|local|JOIN|1|2ABCDF")=="FF4|local|ERR|"+hub.BAD_CODE,"Nearby code cannot use remote lookup")
	var raw=await query("FF4|creator|CREATE|1|-")
	if not check(raw.begins_with("FF4|creator|OK|") and Codes.valid(raw.get_slice("|",4)) and not Codes.nearby(raw.get_slice("|",4)),"Six-character remote invite"):
		finish()
		return
	var code=raw.get_slice("|",4)
	var private_room=hub.rooms[code]
	check(await query("FF4|creator|CREATE|1|-")==raw and hub.rooms.size()==1,"Datagram retry returns the same invite")
	var joined=await query("FF4|guest|JOIN|3|"+code.to_lower())
	check(joined=="FF4|guest|OK|"+str(private_room.port)+"|"+code,"Code selects creator's format")
	check(await query("FF4|third|JOIN|1|"+code)=="FF4|third|ERR|"+hub.FULL,"Do not overbook a duel during handshakes")
	var qa=await query("FF4|a|QUICK|1|-")
	var qb=await query("FF4|b|QUICK|1|-")
	var qc=await query("FF4|c|QUICK|1|-")
	var qd=await query("FF4|d|QUICK|3|-")
	if not check(qa.contains("|OK|") and qb.get_slice("|",4)==qa.get_slice("|",4) and qa.get_slice("|",4)!=code,"Two requests share a public match, separate from friends"):
		finish()
		return
	var first=hub.rooms[qa.get_slice("|",4)]
	check(await query("FF4|secret|JOIN|1|"+first.code)=="FF4|secret|ERR|"+hub.NOT_FOUND,"Quick match token is not a friend invite")
	check(qc.get_slice("|",4)!=first.code and qd.get_slice("|",4)!=qc.get_slice("|",4),"Separate formats and simultaneous pairs")
	check(first.game.net.multiplayer!=private_room.game.net.multiplayer and first.game.sim!=private_room.game.sim,"Isolated multiplayer and simulation state")
	var now=Time.get_ticks_msec()
	for body in ["FF4|x|CREATE|99|-","FF4|x|OTHER|1|-","FF4||CREATE|1|-","FF4|a|CREATE|1|extra|part"]:
		check(hub.request(body,"127.0.0.1",42,now)=="","Ignore invalid request "+body)
	check((await query("FF4|idle|CREATE|2|-")).ends_with(hub.TOO_MANY_ROOMS),"A single address cannot reserve all empty rooms")
	for i in range(hub.ROOMS-hub.rooms.size()):
		hub.request("FF4|fill%d|CREATE|2|-"%i,"127.0.0.2",42,now)
	check(await query("FF4|overflow|CREATE|1|-")=="FF4|overflow|ERR|"+hub.BUSY,"Room cap")
	check(hub.rooms.keys().size()==hub.ROOMS,"Concurrent codes are unique")
	hub.maintain(now+hub.RESERVATION_MS+200)
	check(hub.available(private_room),"Unused reservations released")
	check(hub.request("FF4|stale|JOIN|1|"+code,"127.0.0.2",25,now+hub.EMPTY_MS-100).ends_with(Codes.EXPIRED),"Do not start handshakes that would outlive the room")
	for other in hub.rooms.keys():
		if other not in [code,first.code]:
			hub.rooms[other].last_used=now-hub.EMPTY_MS
	hub.maintain(now)
	check(hub.rooms.size()==2,"Empty rooms expire")
	var gone=qc.get_slice("|",4)
	check(hub.request("FF4|late|JOIN|1|"+gone,"127.0.0.2",21,now).ends_with(Codes.EXPIRED),"Recently retired codes have an explicit expiry")
	private_room.game.net.mode="offline"
	check(hub.request("FF4|busy|JOIN|1|"+code,"127.0.0.2",22,now).ends_with(hub.NO_ROOM),"Unavailable host never returns an endpoint")
	private_room.game.net.mode="host"
	await query("FF4|visitor|JOIN|1|"+code)
	var visitor=connect_player(private_room,code)
	var a=connect_player(first,first.code)
	var b=connect_player(first,first.code)
	for _i in range(360):
		await process_frame
		if a.net.latest_tick>0 and b.net.latest_tick>0 and visitor.net.token!="": break
	check(visitor.net.token!="" and private_room.game.net.seats.size()==1 and not private_room.game.net.live,"Friend lobby stays idle while another room plays")
	check(private_room.holds.is_empty() and hub.available(private_room),"Connected player releases the corresponding pending reservation")
	check(a.net.live and b.net.live and a.me!=b.me and first.game.net.seats.size()==2,"Two human seats start a quick fight")
	check(a.net.latest_tick>0 and b.net.latest_tick>0,"Server snapshots arrive on both clients")
	private_room.game.net.start_at=Time.get_ticks_msec()+2000
	check(hub.request("FF4|countdown|JOIN|1|"+code,"127.0.0.2",23,Time.get_ticks_msec()).ends_with(hub.STARTED),"No join during the fight countdown")
	private_room.game.net.start_at=0
	var fresh=await query("FF4|fresh|QUICK|1|-")
	check(fresh.contains("|OK|") and fresh.get_slice("|",4)!=first.code,"No new pair enters the live fight")
	if fresh.contains("|OK|"): hub.retire(fresh.get_slice("|",4))
	a.pending="water"
	for _i in range(180):
		await process_frame
		if a.sim.fighters[b.me].hp<1000 and b.sim.fighters[b.me].hp<1000: break
	check(a.sim.fighters[b.me].hp<1000 and a.sim.fighters[b.me].hp==b.sim.fighters[b.me].hp,"Water hit simulated by host and replicated to both clients")
	check(private_room.game.sim.fighters[0].hp==1000 and private_room.game.sim.tick==0,"No damage or tick leakage into private fight")
	now=Time.get_ticks_msec()+hub.EMPTY_MS+100
	hub.maintain(now)
	check(hub.rooms.size()==2,"Occupied rooms survive idle cleanup")
	private_room.game.net.lobby_until=now
	check(hub.request("FF4|elapsed|JOIN|1|"+code,"127.0.0.2",24,now).ends_with(Codes.EXPIRED),"Expired lobby refuses new joins immediately")
	hub.maintain(now)
	hub.maintain(now+hub.NOTICE_MS-1)
	check(hub.rooms.has(code),"Grace period allows the expiration notice to reach players")
	hub.maintain(now+hub.NOTICE_MS)
	check(not hub.rooms.has(code) and hub.retired.has(code),"Expired lobby releases the port and retires the code")
	disconnect_players()
	for _i in range(30): await process_frame
	for room in hub.rooms.values():
		room.game.net.expires.clear()
	hub.maintain(Time.get_ticks_msec()+hub.EMPTY_MS*3)
	check(hub.rooms.is_empty(),"Released rooms return to the pool")
	var replacement=await query("FF4|reuse|CREATE|1|-")
	check(replacement.get_slice("|",3)==str(PORT+1) and replacement.get_slice("|",4)!=code,"First port is reused with a fresh code")
	check_limits()
	hub.maintain(now+hub.RETIRED_MS+1000)
	check(not hub.retired.has(code),"Old code history is pruned")
	finish()
