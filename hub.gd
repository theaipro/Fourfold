extends Node

# The directory only hands out room addresses. Every room owns a real
# ENet server, a SceneMultiplayer branch and its own copy of the simulation.
const ROOMS=8
const RESERVATION_MS=10000
const EMPTY_MS=30000
const ALPHABET="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const REQUEST_CHARS="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"
var port=32845
var local_only=false
var directory=PacketPeerUDP.new()
var rooms={}
var recent={}
var budgets={}
var random=Crypto.new()
var main_scene

func setup(_game,listen_port=32845,local=false):
	local_only=local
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
	var code=""
	for b in random.generate_random_bytes(6):
		code+=ALPHABET[b%32]
	return code

func allocate(n,quick,now):
	if rooms.size()>=ROOMS: return null
	var code=new_code()
	while rooms.has(code): code=new_code()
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
		child.net.host(n,true,code,quick)
		if child.net.mode!="host":
			get_tree().set_multiplayer(null,path)
			branch.free()
			continue
		var info={"game":child,"branch":branch,"api":api,"path":path,"port":port+i,
			"code":code,"quick":quick,"holds":[],"count":0,"last_used":now}
		rooms[code]=info
		return info
	return null

func retire(code):
	var room=rooms[code]
	rooms.erase(code)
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
		# Account for clients in transit before ENet has accepted their seat.
		# A lost reply must not permanently reserve capacity.
		for _i in range(mini(count-room.count,room.holds.size())):
			room.holds.pop_front()
		room.count=count
		while not room.holds.is_empty() and room.holds.front()<=now:
			room.holds.pop_front()
		if count>0 or not net.expires.is_empty():
			room.last_used=now
		elif now-room.last_used>=EMPTY_MS and room.holds.is_empty():
			retire(code)
	for key in recent.keys():
		if recent[key].until<=now: recent.erase(key)
	for ip in budgets.keys():
		if budgets[ip].until<=now: budgets.erase(ip)

func available(room):
	var net=room.game.net
	var capacity=2 if room.quick else room.game.sim.size*2
	return not net.live and net.seats.size()+net.expires.size()+room.holds.size()<capacity

func match_room(n,now):
	for room in rooms.values():
		if room.quick and room.game.sim.size==n and available(room):
			return room
	return allocate(n,true,now)

func request(body,ip,source,now):
	var fields=body.split("|")
	if fields.size()!=5 or fields[0]!="FF3": return ""
	var nonce=fields[1]
	if nonce.is_empty() or nonce.length()>32: return ""
	for c in nonce:
		if not REQUEST_CHARS.contains(c): return ""
	var op=fields[2]
	if fields[3] not in ["1","2","3"] or op not in ["CREATE","QUICK","JOIN"]: return ""
	var n=int(fields[3])
	var code=fields[4].to_upper()
	if op!="JOIN" and code!="-": return ""
	var header="FF3|"+nonce+"|"
	# Bound both the work and the state associated with untrusted datagrams.
	if not budgets.has(ip):
		if budgets.size()>=256: return ""
		budgets[ip]={"until":now+1000,"left":24}
	if budgets[ip].left<=0: return ""
	budgets[ip].left-=1
	var id=ip+"|"+str(source)+"|"+nonce
	if recent.has(id):
		return recent[id].reply if recent[id].body==body else ""
	var room
	match op:
		"JOIN":
			if code.length()!=6 or not rooms.has(code): return header+"ERR|Room not found"
			room=rooms[code]
			if room.game.net.live: return header+"ERR|Fight in progress"
			if not available(room): return header+"ERR|Room full"
		"CREATE": room=allocate(n,false,now)
		"QUICK": room=match_room(n,now)
	if room==null: return header+"ERR|Hub full"
	room.holds.append(now+RESERVATION_MS)
	room.last_used=now
	var reply=header+"OK|"+str(room.port)+"|"+room.code
	recent[id]={"body":body,"reply":reply,"code":room.code,"until":now+RESERVATION_MS}
	return reply

func _process(_dt):
	if not directory.is_bound(): return
	var now=Time.get_ticks_msec()
	maintain(now)
	for _i in range(mini(32,directory.get_available_packet_count())):
		var data=directory.get_packet()
		if data.size()>64 or data.size()<15: continue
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
