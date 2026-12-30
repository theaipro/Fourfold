extends Node
const PORT=32846
const DISCOVERY=32847
var mode="offline"
var dedicated=false
var seats={}
var tokens={}
var expires={}
var commands={}
var queues={}
var seq={}
var local_seq=0
var pending=[]
var latest_tick=-1
var event_log=[]
var last_seen=0
var endpoint=""
var token=""
var broadcast
var finder
var elapsed=0.0
var live=false
var game
var reconnecting=false
var retry=0
var deadline=0
var desired=1
var port=PORT
var local_only=false
var round_id=0
var charging_at={}
var sent_charge=""
var sent_guard=false
var guard_edges={}
const FIELDS=["turn","low","v","armor","reflect","evade","id","side","p","dir","state","frame","move","hp","chi","guard","target","ward","escape","burn","zone","combo","damage","chain","freeze","received","struck","counter","pattern","stale","reversal","weave","drive","jump_age","diving","dash_cd","air_dash","grace","last_damage"]

var rnd=Crypto.new()

func setup(root):
	game=root
	if not game.is_room: load_profile()
	multiplayer.peer_connected.connect(peer_joined)
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(lost)
	multiplayer.peer_disconnected.connect(left)

func close(clear=true):
	mode="offline"
	live=false
	labels.clear()
	readies.clear()
	rematches.clear()
	unseated.clear()
	quick=false
	start_at=0
	scored=-1
	wins=[0,0]
	leader=0
	address_index=0
	room_code=""
	if multiplayer.multiplayer_peer!=null: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	if broadcast!=null: broadcast.close()
	if finder!=null: finder.close()
	broadcast=null
	finder=null
	seats.clear()
	tokens.clear()
	expires.clear()
	commands.clear()
	seq.clear()
	charging_at.clear()
	sent_charge=""
	sent_guard=false
	guard_edges.clear()
	queues.clear()
	pending.clear()
	local_seq=0
	latest_tick=-1
	last_seen=0
	event_log.clear()
	if clear:
		token=""
		reconnecting=false
		retry=0
	dedicated=false

var nickname="Fighter"
var hub_address=""
var room_code=""
var quick=false
var labels={}
var readies={}
var rematches={}
var leader=0
var wins=[0,0]
var scored=-1
var start_at=0
var lobby_key=""
var hub_nonce=""
var hub_request=""
var hub_ip=""
var hub_port=32845
var retry_at=0
var unseated={}
const ALPHABET="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const NAME_CHARS=" ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-"
const PROFILE="user://friends.cfg"

func clean_name(raw:String):
	var result=""
	for ch in raw.left(32):
		if ch in NAME_CHARS: result+=ch
	result=result.strip_edges().left(14)
	return result if not result.is_empty() else "Fighter"

func save_profile(raw_name:String,address:String):
	nickname=clean_name(raw_name)
	hub_address=address.strip_edges().left(100)
	var cfg=ConfigFile.new()
	cfg.set_value("online","name",nickname)
	cfg.set_value("online","hub",hub_address)
	cfg.save(PROFILE)

func load_profile():
	var cfg=ConfigFile.new()
	if cfg.load(PROFILE)==OK:
		nickname=clean_name(str(cfg.get_value("online","name",nickname)))
		hub_address=str(cfg.get_value("online","hub","")).left(100)

func new_code():
	var code=""
	for v in rnd.generate_random_bytes(6): code+=ALPHABET[v%32]
	return code

func host(n,headless=false,key="",auto_pair=false):
	close()
	var peer=ENetMultiplayerPeer.new()
	if local_only: peer.set_bind_ip("127.0.0.1")
	if peer.create_server(port,12,4)!=OK:
		game.status="Port busy. Join a match or change the host port."
		return
	multiplayer.server_relay=false
	multiplayer.multiplayer_peer=peer
	mode="host"
	dedicated=headless
	quick=auto_pair
	room_code=key
	game.start(n,false)
	if not dedicated:
		seats[1]=0
		labels[0]=nickname
		readies[0]=true
	game.screen="lobby"
	if not game.is_room and not local_only:
		broadcast=PacketPeerUDP.new()
		broadcast.set_broadcast_enabled(true)
		broadcast.set_dest_address("255.255.255.255",DISCOVERY)
	game.status=""
	print("HOST_READY ",port," size=",n)

func addresses():
	if local_only: return ["127.0.0.1"]
	var list=[]
	for ip in IP.get_local_addresses():
		if not "." in ip or ":" in ip or ip.begins_with("127.") or ip.begins_with("169.254."): continue
		if ip.begins_with("192.168."): list.push_front(ip)
		else: list.append(ip)
	return list if not list.is_empty() else ["127.0.0.1"]

var address_index=0
func invite():
	if mode=="client": return endpoint
	var ips=addresses()
	return ips[address_index%ips.size()]+":"+str(port)+("#"+room_code if room_code!="" else "")

func split_address(value:String,default_port:int):
	var text=value.strip_edges()
	var parts=text.split(":")
	if text.length()>120 or parts.size()>2 or parts[0].is_empty(): return []
	for ch in parts[0]:
		if not ch in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-.": return []
	if parts.size()==2 and not parts[1].is_valid_int(): return []
	var number=int(parts[1]) if parts.size()==2 else default_port
	return [parts[0],number] if number>=1 and number<=65535 else []

func join_invite(text:String,use_hub:bool):
	var address=text.strip_edges()
	if address.length()==6 and not (":" in address or "." in address or "#" in address):
		if use_hub: request_room("JOIN",game.teams,address.to_upper())
		else: search(game.teams,address.to_upper())
		return
	if address=="":
		game.status="Enter an invite or a six-character code."
		return
	join_server(address)

func request_room(action:String,n:int,key="-"):
	close()
	var dest=split_address(hub_address,32845)
	if dest.is_empty():
		game.status="Enter the hub address first."
		return
	hub_ip=dest[0] if dest[0].is_valid_ip_address() else IP.resolve_hostname(dest[0],IP.TYPE_IPV4)
	if hub_ip=="":
		game.status="Hub address not found."
		return
	hub_port=dest[1]
	finder=PacketPeerUDP.new()
	if finder.connect_to_host(hub_ip,hub_port)!=OK:
		close()
		game.status="Could not open the hub connection."
		return
	hub_nonce=rnd.generate_random_bytes(8).hex_encode()
	hub_request="FF3|%s|%s|%d|%s"%[hub_nonce,action,n,key]
	mode="hub"
	retry_at=0
	deadline=Time.get_ticks_msec()+6500
	game.status="Looking for a rival…" if action=="QUICK" else "Contacting the hub…"

func poll_hub(now):
	if now>deadline:
		close()
		game.status="Hub did not reply. Check the server address."
		return
	if now>=retry_at:
		finder.put_packet(hub_request.to_utf8_buffer())
		retry_at=now+850
	for i in range(mini(8,finder.get_available_packet_count())):
		var packet=finder.get_packet()
		if packet.size()>250: continue
		var parts=packet.get_string_from_ascii().split("|")
		if parts.size()<4 or parts[0]!="FF3" or parts[1]!=hub_nonce: continue
		if parts[2]=="ERR":
			close()
			game.status="Hub · "+parts[3].replace("_"," ").left(52)
			return
		if parts.size()!=5 or parts[2]!="OK" or not parts[3].is_valid_int() or parts[4].length()!=6: continue
		join_server("%s:%s#%s"%[hub_ip,parts[3],parts[4]])
		return

func search(n,key=""):
	close()
	desired=n
	lobby_key=key
	mode="search"
	finder=PacketPeerUDP.new()
	if finder.bind(DISCOVERY,"0.0.0.0")!=OK:
		close()
		game.status="Discovery busy. Paste the full invite."
		return
	deadline=Time.get_ticks_msec()+6000
	game.status="Looking for a room on this network…"

func join_server(address,resume=false):
	close(not resume)
	endpoint=address.strip_edges()
	room_code=endpoint.get_slice("#",1).to_upper() if "#" in endpoint else ""
	var dest=split_address(endpoint.get_slice("#",0),PORT)
	var peer=ENetMultiplayerPeer.new()
	if dest.is_empty() or room_code.length()>6 or peer.create_client(dest[0],dest[1],4)!=OK:
		game.status="Check the host address and port."
		return
	multiplayer.multiplayer_peer=peer
	mode="client"
	deadline=Time.get_ticks_msec()+6500
	game.status="Connecting to "+dest[0]
	game.screen="online"

func connected():
	hello.rpc_id(1,token,room_code,nickname)

func failed():
	if mode!="client": return
	if reconnecting:
		lost()
	else:
		close()
		game.status="Could not connect. Check the invite."
		game.screen="online"

func lost():
	if mode!="client": return
	close(false)
	game.screen="online"
	if token!="" and retry<3:
		reconnecting=true
		retry+=1
		deadline=Time.get_ticks_msec()+1100
		game.status="Reconnecting… %d/3"%retry
	else:
		close()
		game.status="Disconnected. Host ended or unavailable."

func peer_joined(id):
	if mode=="host": unseated[id]=Time.get_ticks_msec()+8000

func left(id):
	unseated.erase(id)
	if mode!="host" or not seats.has(id): return
	var slot=seats[id]
	seats.erase(id)
	commands.erase(slot)
	guard_edges.erase(slot)
	queues.erase(slot)
	seq.erase(id)
	charging_at.erase(id)
	rematches.erase(slot)
	readies.erase(slot)
	labels.erase(slot)
	if live: expires[slot]=Time.get_ticks_msec()+20000
	else:
		tokens.erase(slot)
		start_at=0
	if slot==leader and not labels.is_empty():
		leader=labels.keys().min()
		readies[leader]=true
	call_deferred("publish")

@rpc("any_peer","call_remote","reliable",0)
func hello(ticket:String,key:String,display_name:String):
	if mode!="host": return
	var id=multiplayer.get_remote_sender_id()
	if seats.has(id): return
	if key!=room_code:
		reject.rpc_id(id,"Wrong room code.")
		return
	var slot=-1
	for i in range(game.sim.size*2):
		if i in seats.values(): continue
		if expires.has(i):
			if tokens.get(i,"")==ticket:
				slot=i
				break
			continue
		if slot<0 and not (live and (game.is_room or room_code!="")) and start_at==0: slot=i
	if slot<0:
		reject.rpc_id(id,"Round in progress." if live or start_at>0 else "Room full.")
		return
	unseated.erase(id)
	if labels.is_empty(): leader=slot
	seats[id]=slot
	labels[slot]=clean_name(display_name)
	readies[slot]=(slot==leader or quick or live or (dedicated and not game.is_room))
	expires.erase(slot)
	tokens[slot]=rnd.generate_random_bytes(18).hex_encode()
	accept_seat.rpc_id(id,slot,tokens[slot],game.sim.size,live,round_id,quick)
	print("SEATED ",slot)
	if dedicated and not live and seats.size()>=2 and (quick or not game.is_room):
		if quick: start_at=Time.get_ticks_msec()+2200
		else: begin()
	publish()

@rpc("authority","call_remote","reliable",0)
func reject(reason:String):
	close()
	game.screen="online"
	game.status=reason

@rpc("authority","call_remote","reliable",0)
func accept_seat(slot:int,key:String,n:int,running:bool,rid:int,paired:bool):
	round_id=rid
	token=key
	retry=0
	reconnecting=false
	game.start(n,false)
	game.me=slot
	game.target=slot^1
	quick=paired
	live=running
	game.screen="play" if live else "lobby"
	game.status=""
	print("CLIENT_SEAT ",slot)

func publish():
	if mode!="host": return
	var delay=maxi(0,start_at-Time.get_ticks_msec())
	for id in seats:
		if id!=1 and id in multiplayer.get_peers(): roster.rpc_id(id,labels,readies,leader,rematches,wins,seats[id],delay)

@rpc("authority","call_remote","reliable",0)
func roster(players:Dictionary,ready_map:Dictionary,captain:int,votes:Dictionary,score:Array,mine:int,delay:int):
	if mode!="client" or token=="": return
	labels=players
	readies=ready_map
	leader=captain
	rematches=votes
	wins=score
	if game.me!=mine:
		game.me=mine
		game.target=mine^1
	start_at=Time.get_ticks_msec()+delay if delay>0 else 0
	game.status=""

func can_start():
	return labels.size()>=2 and not false in readies.values() and not live and start_at==0

func choose(action):
	if mode=="client": lobby_action.rpc_id(1,action)
	elif mode=="host": apply_choice(1,action)

@rpc("any_peer","call_remote","reliable",0)
func lobby_action(action:String):
	if mode=="host": apply_choice(multiplayer.get_remote_sender_id(),action)

func apply_choice(id,action):
	if not seats.has(id) or start_at>0: return
	var slot=seats[id]
	if live:
		if action=="concede" and game.sim.size==1 and game.sim.winner<0:
			game.sim.winner=1-slot%2
			game.sim.events=[]
			push()
			return
		if action!="rematch" or game.sim.winner<0: return
		rematches[slot]=not rematches.get(slot,false)
		if labels.size()>=2 and rematches.values().count(true)==labels.size():
			begin()
			return
	elif quick: return
	elif action=="ready" and slot!=leader:
		readies[slot]=not readies.get(slot,false)
	elif action=="start" and slot==leader and can_start():
		start_at=Time.get_ticks_msec()+2000
	elif action=="side" and game.sim.size>1:
		var next=-1
		for i in range(1-slot%2,game.sim.size*2,2):
			if not labels.has(i):
				next=i
				break
		if next==-1: return
		seats[id]=next
		labels[next]=labels[slot]
		labels.erase(slot)
		if tokens.has(slot): tokens[next]=tokens[slot]
		tokens.erase(slot)
		readies.erase(slot)
		if leader==slot: leader=next
		readies[next]=next==leader
		if id==1:
			game.me=next
			game.target=next^1
	else: return
	publish()

func begin():
	if mode!="host": return
	var mine=seats.get(1,0)
	game.start(game.sim.size,false)
	game.me=mine
	game.target=mine^1
	live=true
	start_at=0
	round_id+=1
	rematches.clear()
	guard_edges.clear()
	charging_at.clear()
	event_log.clear()
	commands.clear()
	queues.clear()
	for id in seats:
		if id!=1: restart.rpc_id(id,game.sim.size,round_id)
	publish()
	print("ROUND_STARTED ",round_id)

@rpc("authority","call_remote","reliable",0)
func restart(n:int,rid:int):
	round_id=rid
	game.start(n,false)
	game.me=game.me if game.me<n*2 else 0
	game.target=game.me^1
	live=true
	start_at=0
	latest_tick=-1
	pending.clear()
	sent_charge=""
	sent_guard=false
	print("ROUND_JOINED ",round_id)

func send(c):
	local_seq+=1
	pending.append([local_seq,c.m.x,c.get("low",false)])
	if pending.size()>45: pending.pop_front()
	motion.rpc_id(1,round_id,local_seq,c.m,c.g,c.target,c.lock,c.get("low",false),c.get("follow",false),c.get("jump_hold",false))
	if sent_guard!=c.g:
		sent_guard=c.g
		guard_edge.rpc_id(1,round_id,local_seq,c.g)
	if game.charging!="" and sent_charge!=game.charging:
		sent_charge=game.charging
		begin_charge.rpc_id(1,round_id,game.charging)
	if c.a!="":
		button.rpc_id(1,round_id,c.a,c.charged,c.m,c.target,c.lock,c.get("low",false),c.get("jump_hold",false))
		sent_charge=""
	var f=game.sim.fighters[game.me]
	predict(f,pending[-1])

func predict(f,item):
	if f.state not in ["Idle","Move"] or f.freeze>0: return
	var s=game.sim
	var in_air=f.p.y>s.ground(f.p)+0.01
	f.drive=s.steer(f.drive,item[1],in_air,item[2] and not in_air)
	f.p=s.legal(f.p+Vector2(f.drive/60.0,0))

@rpc("any_peer","call_remote","unreliable_ordered",1)
func motion(rid:int,t:int,m:Vector2,g:bool,target:int,lock:bool,low:bool,follow:bool,jump_hold:bool):
	var id=multiplayer.get_remote_sender_id()
	if mode!="host" or not seats.has(id) or not live or rid!=round_id or not m.is_finite() or t<=seq.get(id,0): return
	seq[id]=t
	var peer=multiplayer.multiplayer_peer.get_peer(id)
	var lag=clampi(roundi(peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)*0.03),0,6)
	commands[seats[id]]={"m":game.sim.flat(m).limit_length(1),"target":target,"g":g,"low":low,"jump_hold":jump_hold,"follow":follow,"lock":lock,"lag":lag,"at":game.sim.tick}

@rpc("any_peer","call_remote","reliable",2)
func guard_edge(rid:int,t:int,guard:bool):
	var id=multiplayer.get_remote_sender_id()
	if mode!="host" or rid!=round_id or not live or not seats.has(id): return
	if t<=seq.get(id,0): return
	var slot=seats[id]
	guard_edges[slot]=[t,guard,game.sim.tick]

@rpc("any_peer","call_remote","reliable",2)
func begin_charge(rid:int,a:String):
	var id=multiplayer.get_remote_sender_id()
	if mode=="host" and rid==round_id and live and seats.has(id) and a in ["blast","boulder"]:
		charging_at[id]=[a,game.sim.tick]

@rpc("any_peer","call_remote","reliable",2)
func button(rid:int,a:String,charged:bool,m:Vector2,target:int,lock:bool,low:bool,jump_hold:bool):
	var id=multiplayer.get_remote_sender_id()
	if mode!="host" or rid!=round_id or not live or not seats.has(id) or not m.is_finite(): return
	if not a in game.sim.SKILLS+["low","sweep","throw","feint","light","heavy","dash","jump","escape"]: return
	var slot=seats[id]
	var mark=charging_at.get(id,["",0])
	charged=charged and mark[0]==a and game.sim.tick-mark[1]>=24 and game.sim.tick-mark[1]<=60
	charging_at.erase(id)
	if not queues.has(slot): queues[slot]=[]
	if queues[slot].size()<3: queues[slot].append([a,charged,game.sim.flat(m).limit_length(1),target,lock,low,jump_hold])

func remote(slot):
	var c=commands.get(slot,{}).duplicate()
	if game.sim.tick-c.get("at",0)>15: c={}
	if guard_edges.has(slot):
		var edge=guard_edges[slot]
		if edge[0]>seq.get(seats.find_key(slot),0) and game.sim.tick-edge[2]<15: c.g=edge[1]
		else: guard_edges.erase(slot)
	if queues.has(slot) and not queues[slot].is_empty():
		var act=queues[slot].pop_front()
		c.a=act[0]
		c.charged=act[1]
		c.m=act[2]
		c.target=act[3]
		c.lock=act[4]
		c.low=act[5]
		c.jump_hold=act[6]
	return c

func push():
	var s=game.sim
	if s.winner>=0 and scored!=round_id:
		scored=round_id
		if s.winner<2: wins[s.winner]+=1
		publish()
	event_log.append_array(s.events)
	while event_log.size()>14: event_log.pop_front()
	# Preserve short-range contact and crossover frames. Keep the lower
	# idle rate when everyone is standing still.
	if s.tick%3!=0 and s.winner<0 and s.events.is_empty():
		var moving=false
		for fighter in s.fighters:
			if fighter.state!="Idle" or fighter.v.length_squared()>0.01:
				moving=true
				break
		if not moving and s.shots.is_empty(): return
	var packed=[]
	for fighter in s.fighters:
		var fields=[]
		for field in FIELDS: fields.append(fighter[field])
		packed.append(fields)
	var raw=var_to_bytes([packed,s.rocks,s.shots,event_log,s.time_left,s.winner])
	var buf=raw.compress(FileAccess.COMPRESSION_ZSTD)
	for id in seats:
		if id!=1 and id in multiplayer.get_peers(): snapshot.rpc_id(id,round_id,s.tick,seq.get(id,0),buf,raw.size(),seats.size())

@rpc("authority","call_remote","unreliable_ordered",3)
func snapshot(rid:int,t:int,ack:int,buf:PackedByteArray,length:int,occupied:int):
	if mode!="client" or round_id!=rid or t<latest_tick or token=="" or length<1 or length>65536: return
	if not live:
		game.status="%d players connected · waiting for host"%occupied
		return
	var packet=bytes_to_var(buf.decompress(length,FileAccess.COMPRESSION_ZSTD))
	var s=game.sim
	if typeof(packet)!=TYPE_ARRAY or packet.size()!=6 or packet[0].size()!=s.fighters.size(): return
	for values in packet[0]:
		if typeof(values)!=TYPE_ARRAY or values.size()!=FIELDS.size(): return
	latest_tick=t
	s.tick=t
	var f=s.fighters
	for i in range(f.size()):
		for j in range(FIELDS.size()): f[i][FIELDS[j]]=packet[0][i][j]
	s.rocks=packet[1]
	s.shots=packet[2]
	var events=packet[3]
	s.time_left=packet[4]
	s.winner=packet[5]
	while not pending.is_empty() and pending[0][0]<=ack: pending.pop_front()
	var own=f[game.me]
	for item in pending: predict(own,item)
	for e in events:
		if e[0]>last_seen:
			game.react(e)
			last_seen=e[0]
	if t%120==0: print("SNAPSHOT ",t," fighters=",f.size()," bytes=",buf.size()," hp=",f[0].hp,"/",f[1].hp)

func _process(dt):
	var now=Time.get_ticks_msec()
	if mode=="host":
		for id in unseated.keys():
			if unseated[id]<now:
				unseated.erase(id)
				multiplayer.multiplayer_peer.disconnect_peer(id)
		for i in expires.keys():
			if expires[i]<now:
				expires.erase(i)
				tokens.erase(i)
		if not live and start_at>0 and now>=start_at: begin()
		elapsed+=dt
		if elapsed>0.65:
			elapsed=0
			if broadcast!=null and not live and seats.size()<game.sim.size*2:
				var tag="open" if room_code=="" else room_code.sha256_text().left(16)
				broadcast.put_packet(("FOURFOLD3|%d|%d|%s"%[game.sim.size,port,tag]).to_utf8_buffer())
		if dedicated and not game.is_room:
			if live and game.sim.winner>=0 and now>deadline: begin()
			elif game.sim.winner<0: deadline=now+6000
	elif mode=="hub": poll_hub(now)
	elif mode=="search":
		for i in range(mini(16,finder.get_available_packet_count())):
			var msg=finder.get_packet().get_string_from_ascii().split("|")
			if msg.size()!=4 or msg[0]!="FOURFOLD3" or not msg[2].is_valid_int(): continue
			if lobby_key=="" and (msg[1]!=str(desired) or msg[3]!="open"): continue
			if lobby_key!="" and lobby_key.sha256_text().left(16)!=msg[3]: continue
			join_server(finder.get_packet_ip()+":"+msg[2]+("#"+lobby_key if lobby_key!="" else ""))
			return
		if now>deadline:
			close()
			game.status="No room found on this Wi-Fi. Paste the full invite."
	elif mode=="client" and (token=="" or reconnecting) and now>deadline: failed()
	elif mode=="offline" and reconnecting and now>deadline: join_server(endpoint,true)

