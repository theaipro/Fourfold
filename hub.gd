extends Node

# The directory only hands out room addresses. Every room owns a real
# ENet server, a SceneMultiplayer branch and its own copy of the simulation.
const ROOMS=8
const Codes=preload("res://room_codes.gd")
const RESERVATION_MS=8000
const EMPTY_MS=30000
const RETIRED_MS=Codes.TTL_MS
const NOTICE_MS=500
const IP_LIMIT=18
const EMPTY_PER_ADDRESS=4
const REQUEST_LIMIT=96
const NO_ROOM="Room unavailable. Try again shortly."
const BAD_CODE="Enter a valid six-character code."
const CODE_EXPIRED=Codes.EXPIRED
const NOT_FOUND="Code not found. Check all six characters."
const FULL="That room is full."
const STARTED="That fight has already started."
const BUSY="All rooms are in use. Try again shortly."
const TOO_MANY_ROOMS="Too many empty rooms. Try again in 30 seconds."
const THROTTLED="Too many tries. Wait a moment and try again."
const UPDATE=Codes.UPDATE
const REQUEST_CHARS="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"
var port=32845
var local_only=false
var web_rooms=false
var directory=PacketPeerUDP.new()
var rooms={}
var retired={}
var recent={}
var budgets={}
var window_end=0
var requests=0
var next_cleanup=0
var main_scene

func setup(_game,listen_port=32845,local=false):
	local_only=local
	if web_rooms and not local: return false
	if DisplayServer.get_name()!="headless" or listen_port<1 or listen_port>65535-ROOMS:
		printerr("The hub requires --headless and a free range of nine UDP ports.")
		return false
	if directory.bind(listen_port,"127.0.0.1" if local_only else "0.0.0.0")!=OK:
		printerr("Unable to bind directory UDP ",listen_port)
		return false
	port=listen_port
	main_scene=load("res://main.tscn")
	print("HUB_READY UDP ",port," rooms ",port+1,"-",port+ROOMS)
	return true

func new_code():
	# Never let an old invite drop someone into a different fight.
	for _i in range(32):
		var code=Codes.make_code()
		if not rooms.has(code) and not retired.has(code): return code
	return ""

func allocate(n,quick,now,owner):
	if rooms.size()>=ROOMS: return null
	var code=new_code()
	if code.is_empty(): return null
	var busy=[]
	for room in rooms.values(): busy.append(room.port)
	for i in range(1,ROOMS+1):
		if port+i in busy: continue
		var branch=Node.new()
		branch.name="Room"+str(i)
		add_child(branch)
		# Each client resolves its RPCs relative to /root. Make the child
		# scene's Fourfold/Network path relative to this room in the same way.
		var api=SceneMultiplayer.new()
		var path=branch.get_path()
		get_tree().set_multiplayer(api,path)
		var child=main_scene.instantiate()
		child.is_room=true
		branch.add_child(child)
		child.net.port=port+i
		child.net.local_only=local_only
		child.net.web_host=web_rooms
		child.net.host(n,true,code,quick)
		if child.net.mode!="host":
			get_tree().set_multiplayer(null,path)
			branch.free()
			continue
		var info={"game":child,"branch":branch,"api":api,"path":path,"port":port+i,
			"code":code,"quick":quick,"owner":owner,"holds":{},"seen":{},"last_used":now,"expired_at":-1}
		rooms[code]=info
		return info
	return null

func retire(code,now=Time.get_ticks_msec()):
	var room=rooms[code]
	rooms.erase(code)
	retired[code]=now+RETIRED_MS
	for key in recent.keys():
		if recent[key].code==code: recent.erase(key)
	room.game.net.close()
	get_tree().set_multiplayer(null,room.path)
	room.branch.free()
	print("ROOM_CLOSED ",room.port)

func maintain(now):
	for code in rooms.keys():
		var room=rooms[code]
		var net=room.game.net
		var count=net.seats.size()
		if room.expired_at<0 and net.lobby_expired(now):
			room.expired_at=now
		if room.expired_at>=0:
			# Stop accepting joins immediately, but give the room server time
			# to deliver the expiry notice before closing the connection.
			if count==0 or now-room.expired_at>=NOTICE_MS: retire(code,now)
			continue
		if net.mode!="host":
			retire(code,now)
			continue
		# Track the actual peer changes, including simultaneous leaves and
		# joins. A reservation is only consumed by a peer at that address.
		for key in room.holds.keys():
			if room.holds[key].until<=now: room.holds.erase(key)
		for peer in net.seats:
			if room.seen.has(peer) or room.holds.is_empty(): continue
			if peer not in room.api.get_peers(): continue
			var remote="127.0.0.1" if web_rooms else room.api.multiplayer_peer.get_peer(peer).get_remote_address()
			for key in room.holds.keys():
				if room.holds[key].ip==remote:
					room.holds.erase(key)
					break
		room.seen=net.seats.duplicate()
		if count>0 or not net.expires.is_empty():
			room.last_used=now
		elif now-room.last_used>=EMPTY_MS:
			retire(code,now)
	if now<next_cleanup: return
	next_cleanup=now+500
	for code in retired.keys():
		if retired[code]<=now: retired.erase(code)
	for key in recent.keys():
		if recent[key].until<=now: recent.erase(key)
	for ip in budgets.keys():
		if budgets[ip].until<=now: budgets.erase(ip)

func available(room):
	var net=room.game.net
	var capacity=2 if room.quick else room.game.sim.size*2
	if room.expired_at>=0 or net.mode!="host" or net.live or net.start_at>0: return false
	return net.seats.size()+net.expires.size()+room.holds.size()<capacity

func match_room(n,now):
	for room in rooms.values():
		if room.quick and room.game.sim.size==n and available(room) and unavailable(room,now)=="":
			return room
	return null

func within_budget(ip,now):
	if now>=window_end:
		window_end=now+1000
		requests=0
	if requests>=REQUEST_LIMIT: return false
	if not budgets.has(ip) or budgets[ip].until<=now:
		if not budgets.has(ip) and budgets.size()>=256: return false
		budgets[ip]={"until":now+1000,"left":IP_LIMIT}
	if budgets[ip].left<=0: return false
	budgets[ip].left-=1
	requests+=1
	return true

func unavailable(room,now):
	var net=room.game.net
	if room.expired_at>=0 or net.lobby_expired(now): return CODE_EXPIRED
	if net.mode!="host": return NO_ROOM
	if net.live or net.start_at>0: return STARTED
	# Don't hand out an empty room about to be collected mid-handshake.
	if net.seats.is_empty() and now+RESERVATION_MS>=room.last_used+EMPTY_MS: return CODE_EXPIRED
	return ""

func request(body,ip,source,now):
	var fields=body.split("|")
	if fields.size()!=5 or fields[0] not in [Codes.PROTOCOL,"FF3"]: return ""
	var nonce=fields[1]
	if nonce.is_empty() or nonce.length()>32: return ""
	for c in nonce:
		if not REQUEST_CHARS.contains(c): return ""
	var op=fields[2]
	if fields[3] not in ["1","2","3"] or op not in ["CREATE","QUICK","JOIN"]: return ""
	var n=int(fields[3])
	var code=fields[4].to_upper()
	if op!="JOIN" and code!="-": return ""
	var header=fields[0]+"|"+nonce+"|"
	if not within_budget(ip,now): return header+"ERR|"+THROTTLED
	if fields[0]!=Codes.PROTOCOL: return header+"ERR|"+UPDATE
	var id=ip+"|"+str(source)+"|"+nonce
	if recent.has(id) and recent[id].until>now:
		var cached=recent[id]
		if cached.body!=body: return ""
		var reason=unavailable(rooms[cached.code],now)
		return cached.reply if reason=="" else header+"ERR|"+reason
	var room
	match op:
		"JOIN":
			if not Codes.valid(code) or Codes.nearby(code): return header+"ERR|"+BAD_CODE
			if retired.get(code,0)>now: return header+"ERR|"+CODE_EXPIRED
			if not rooms.has(code) or rooms[code].quick: return header+"ERR|"+NOT_FOUND
			room=rooms[code]
			var reason=unavailable(room,now)
			if reason!="": return header+"ERR|"+reason
			if not available(room): return header+"ERR|"+FULL
		"QUICK": room=match_room(n,now)
	if room==null:
		if rooms.size()>=ROOMS: return header+"ERR|"+BUSY
		var unattended=0
		for pending in rooms.values():
			if pending.owner==ip and pending.game.net.seats.is_empty(): unattended+=1
		if unattended>=EMPTY_PER_ADDRESS: return header+"ERR|"+TOO_MANY_ROOMS
		room=allocate(n,op=="QUICK",now,ip)
		if room==null: return header+"ERR|"+NO_ROOM
	room.holds[id]={"ip":ip,"until":now+RESERVATION_MS}
	var reply=header+"OK|"+str(room.port)+"|"+room.code
	recent[id]={"body":body,"reply":reply,"code":room.code,"until":now+RESERVATION_MS}
	return reply

func _process(_dt):
	if not directory.is_bound(): return
	var now=Time.get_ticks_msec()
	maintain(now)
	for _i in range(mini(32,directory.get_available_packet_count())):
		var data=directory.get_packet()
		if data.size()>64 or data.size()<13: continue
		var clean=true
		for value in data:
			if value<33 or value>126:
				clean=false
				break
		if not clean: continue
		var ip=directory.get_packet_ip()
		var source=directory.get_packet_port()
		var reply=request(data.get_string_from_ascii(),ip,source,now)
		if reply!="" and directory.set_dest_address(ip,source)==OK:
			directory.put_packet(reply.to_ascii_buffer())

func _exit_tree():
	directory.close()
	for room in rooms.values():
		if room.api.multiplayer_peer!=null: room.api.multiplayer_peer.close()
		get_tree().set_multiplayer(null,room.path)
	rooms.clear()
