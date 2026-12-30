extends Node
const Codes=preload("res://room_codes.gd")
var lobby_until=0
var web_host=false
var http:HTTPRequest
var web_base=""
var web_retry_at=0
var web_attempt=0
var web_until=0
var ping_sent={}
var ping_delay={}
var ping_at=0
var configured_endpoint=""
var use_custom=false
var resolve_id=-1
var finder_nonce=""
var discovery_port=32847
var next_probe=0
var lan_budgets={}
var target_hosts=[]
var seen_codes={}
var local_host=false
var last_expiry_notice=0
var next_hello={}
func lobby_expired(now):
	return not live and start_at==0 and lobby_until>0 and now>=lobby_until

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
var live=false
var game
var reconnecting=false
var rejoin_until=0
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
	configured_endpoint=Codes.configured()
	if not game.is_room:
		load_profile()
		for arg in game.args:
			if arg.begins_with("--friends-endpoint="):
				configured_endpoint=arg.trim_prefix("--friends-endpoint=")
				use_custom=false
	multiplayer.peer_connected.connect(peer_joined)
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(lost)
	multiplayer.peer_disconnected.connect(left)

func close(clear=true):
	web_retry_at=0
	mode="offline"
	if http!=null:
		http.cancel_request()
		http.queue_free()
		http=null
	ping_sent.clear()
	ping_delay.clear()
	lobby_until=0
	local_host=false
	target_hosts.clear()
	if resolve_id>=0: IP.erase_resolve_item(resolve_id)
	resolve_id=-1
	live=false
	labels.clear()
	readies.clear()
	rematches.clear()
	unseated.clear()
	next_hello.clear()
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
	cfg.set_value("online","custom",use_custom)
	cfg.save(PROFILE)

func load_profile():
	var cfg=ConfigFile.new()
	if cfg.load(PROFILE)==OK:
		nickname=clean_name(str(cfg.get_value("online","name",nickname)))
		hub_address=str(cfg.get_value("online","hub","")).left(100)
		# Addresses saved by older clients are inert until explicitly enabled.
		use_custom=cfg.get_value("online","custom",false)==true and not hub_address.is_empty()

func service():
	return hub_address if use_custom else configured_endpoint

func new_code():
	var code=Codes.make_code(true)
	while code in seen_codes: code=Codes.make_code(true)
	return code

func create_friends(n,nearby_only=false):
	if not nearby_only and service()!="":
		request_room("CREATE",n,"-",service())
		return
	var key=new_code()
	# Check for an existing room on this Wi-Fi before displaying the code.
	search(n,key,true)

func join_friends(raw):
	var code=Codes.normalize(raw)
	if not Codes.valid(code):
		game.status="Enter six letters or numbers. Skip I, O, 0 and 1."
		return
	if Codes.nearby(code): search(game.teams,code)
	elif service()!="": request_room("JOIN",game.teams,code,service())
	else: game.status="Room unavailable. Ask your friend to create a room on the same Wi-Fi."

func finish_lobby(reason):
	close()
	game.screen="online"
	game.status=reason
	if game.hud!=null: game.hud.focus=0

func expire_room():
	for id in seats.keys():
		if id!=1 and id in multiplayer.get_peers(): reject.rpc_id(id,Codes.EXPIRED)
	if not game.is_room: finish_lobby(Codes.EXPIRED)

func host(n,headless=false,key="",auto_pair=false):
	close()
	var peer
	if web_host:
		if not headless or not game.is_room or not local_only: return
		peer=WebSocketMultiplayerPeer.new()
		peer.inbound_buffer_size=65536
		peer.outbound_buffer_size=131072
		peer.max_queued_packets=96
		if peer.create_server(port,"127.0.0.1")!=OK: return
	else:
		peer=ENetMultiplayerPeer.new()
	local_host=not headless
	if local_only and not web_host: peer.set_bind_ip("127.0.0.1")
	elif local_host:
		var ips=addresses()
		if ips==["127.0.0.1"]:
			game.status="Connect to Wi-Fi to create a nearby room."
			return
		peer.set_bind_ip(ips[0])
	if not web_host and peer.create_server(port,12,4)!=OK:
		game.status="Another game is hosting here. Join it or try again."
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
	if key!="": lobby_until=Time.get_ticks_msec()+Codes.TTL_MS
	if local_host:
		broadcast=PacketPeerUDP.new()
		if broadcast.bind(discovery_port,"127.0.0.1" if local_only else "0.0.0.0")!=OK:
			finish_lobby("Another room is already running here. Try again.")
			return
		if key!="":
			if seen_codes.size()>=128: seen_codes.erase(seen_codes.keys()[0])
			seen_codes[key]=true
	game.status=""
	print("HOST_READY ",port," size=",n)

func addresses():
	if local_only: return ["127.0.0.1"]
	var list=[]
	for ip in IP.get_local_addresses():
		if not Codes.private_ipv4(ip) or ip.begins_with("127."): continue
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

func request_room(action:String,n:int,key="-",destination=""):
	close()
	var host_name=hub_address if destination=="" else destination
	if host_name.begins_with("https://") or host_name.begins_with("http://"):
		request_web(host_name,action,n,key)
		return
	var dest=split_address(host_name,32845)
	if dest.is_empty():
		game.status="Room service unavailable. Try a nearby game."
		return
	hub_port=dest[1]
	hub_nonce=rnd.generate_random_bytes(8).hex_encode()
	hub_request="%s|%s|%s|%d|%s"%[Codes.PROTOCOL,hub_nonce,action,n,key]
	mode="hub"
	retry_at=0
	deadline=Time.get_ticks_msec()+5500
	game.status="Finding a rival…" if action=="QUICK" else ("Creating your room…" if action=="CREATE" else "Looking for your friend…")
	if dest[0].is_valid_ip_address():
		connect_directory(dest[0])
	else:
		resolve_id=IP.resolve_hostname_queue_item(dest[0],IP.TYPE_IPV4)
		if resolve_id<0: finish_lobby("Room service unavailable. Try again shortly.")

func valid_web(value:String):
	var target=value.trim_suffix("/")
	var tls=target.begins_with("https://")
	if not tls and not target.begins_with("http://"): return false
	var parts=split_address(target.get_slice("://",1),443 if tls else 80)
	if parts.is_empty() or target.count("://")!=1: return false
	return tls or parts[0] in ["127.0.0.1","localhost","10.0.2.2"]

func request_web(root_url,action,n,key):
	if not valid_web(root_url):
		finish_lobby("Room service unavailable. Try another room.")
		return
	web_base=root_url.trim_suffix("/")
	mode="web"
	hub_nonce=rnd.generate_random_bytes(8).hex_encode()
	hub_request="%s|%s|%s|%d|%s"%[Codes.PROTOCOL,hub_nonce,action,n,key]
	http=HTTPRequest.new()
	http.max_redirects=0
	http.body_size_limit=512
	http.accept_gzip=false
	add_child(http)
	http.request_completed.connect(web_answer.bind(hub_nonce))
	game.status="Creating your room…" if action=="CREATE" else "Looking for a room…"
	deadline=Time.get_ticks_msec()+4500
	web_attempt=0
	web_until=Time.get_ticks_msec()+90000
	send_web()

func send_web():
	web_retry_at=0
	web_attempt+=1
	http.timeout=maxf(0.1,(web_until-Time.get_ticks_msec())/1000.0)
	var result=http.request(web_base+"/rooms",["Content-Type: text/plain"],HTTPClient.METHOD_POST,hub_request)
	if result!=OK: finish_lobby("Room service unavailable. Try a nearby room.")

func web_answer(result,status_code,_headers,body,nonce):
	if mode!="web" or nonce!=hub_nonce: return
	# A sleeping edge may fail fast instead of holding the first request.
	# Reuse the exact nonce inside the directory's eight-second dedupe window.
	var now=Time.get_ticks_msec()
	var transient=status_code in [502,503,504] or (status_code==0 and result in [HTTPRequest.RESULT_CANT_CONNECT,HTTPRequest.RESULT_CONNECTION_ERROR,HTTPRequest.RESULT_NO_RESPONSE])
	if transient and web_attempt<4 and now+web_attempt*900 < web_until-83000:
		web_retry_at=now+web_attempt*900
		game.status="Waking up the arena…"
		return
	if result!=HTTPRequest.RESULT_SUCCESS or status_code!=200 or body.size()>260:
		finish_lobby("Too many tries. Wait a moment." if status_code==429 else "Room service unavailable. Try again or play nearby.")
		return
	var parts=body.get_string_from_ascii().split("|")
	if parts.size()<4 or parts[0]!=Codes.PROTOCOL or parts[1]!=hub_nonce:
		finish_lobby(Codes.UPDATE)
		return
	if parts[2]=="ERR":
		finish_lobby(parts[3].strip_edges().left(74))
		return
	if parts.size()!=5 or parts[2]!="OK" or parts[3].length()!=48 or not parts[3].is_valid_hex_number(false) or not Codes.valid(parts[4]) or (hub_request.get_slice("|",2)=="JOIN" and parts[4]!=hub_request.get_slice("|",4)):
		finish_lobby("Room unavailable. Please try again.")
		return
	var socket_url=web_base.replace("https://","wss://").replace("http://","ws://")
	join_server(socket_url+"/play/"+parts[3]+"#"+parts[4])

func connect_directory(ip):
	hub_ip=ip
	finder=PacketPeerUDP.new()
	if ip=="" or finder.connect_to_host(ip,hub_port)!=OK:
		finish_lobby("Room service unavailable. Try again shortly.")

func poll_hub(now):
	if now>deadline:
		finish_lobby("Room service unavailable. Try again or play nearby.")
		return
	if resolve_id>=0:
		var state=IP.get_resolve_item_status(resolve_id)
		if state==IP.RESOLVER_STATUS_WAITING: return
		var ip=IP.get_resolve_item_address(resolve_id) if state==IP.RESOLVER_STATUS_DONE else ""
		IP.erase_resolve_item(resolve_id)
		resolve_id=-1
		connect_directory(ip)
		return
	if now>=retry_at:
		finder.put_packet(hub_request.to_utf8_buffer())
		retry_at=now+650
	for i in range(mini(8,finder.get_available_packet_count())):
		var packet=finder.get_packet()
		if packet.size()>240: continue
		var parts=packet.get_string_from_ascii().split("|")
		if parts.size()<4 or parts[1]!=hub_nonce: continue
		if parts[0]!=Codes.PROTOCOL:
			finish_lobby(Codes.UPDATE)
			return
		if parts[2]=="ERR":
			finish_lobby(parts[3].strip_edges().left(79))
			return
		if parts.size()!=5 or parts[2]!="OK" or not parts[3].is_valid_int() or not Codes.valid(parts[4]): continue
		if int(parts[3])<=hub_port or int(parts[3])>hub_port+8: continue
		if hub_request.get_slice("|",2)=="JOIN" and parts[4]!=hub_request.get_slice("|",4): continue
		join_server("%s:%s#%s"%[hub_ip,parts[3],parts[4]])
		return

func search(n,key="",claim=false):
	close()
	desired=n
	lobby_key=key
	mode="claim" if claim else "search"
	finder=PacketPeerUDP.new()
	if finder.bind(0,"127.0.0.1" if local_only else "0.0.0.0")!=OK:
		finish_lobby("Nearby games are unavailable. Check your Wi-Fi.")
		return
	finder.set_broadcast_enabled(true)
	finder_nonce=rnd.generate_random_bytes(8).hex_encode()
	target_hosts=["127.0.0.1"] if local_only else ["255.255.255.255"]
	# The Android virtual router does not forward broadcast to the host.
	if OS.has_feature("android") and ("sdk" in OS.get_model_name().to_lower() or "emulator" in OS.get_model_name().to_lower()):
		target_hosts.append("10.0.2.2")
	next_probe=0
	deadline=Time.get_ticks_msec()+(440 if claim else 4200)
	game.status="Creating your room…" if claim else "Looking for your friend…"

func within_budget(ip,now):
	if not lan_budgets.has(ip) or lan_budgets[ip][0]<=now:
		if lan_budgets.size()>=128:
			for k in lan_budgets.keys():
				if lan_budgets[k][0]<=now: lan_budgets.erase(k)
			if lan_budgets.size()>=128: return false
		lan_budgets[ip]=[now+1000,12]
	lan_budgets[ip][1]-=1
	return lan_budgets[ip][1]>=0

func probe_tag(key,nonce):
	return "open" if key=="" else (nonce+"|"+key).sha256_text().left(20)

func respond_nearby(now):
	for i in range(mini(24,broadcast.get_available_packet_count())):
		var raw=broadcast.get_packet()
		var ip=broadcast.get_packet_ip()
		var reply_port=broadcast.get_packet_port()
		if raw.size()>64 or not Codes.private_ipv4(ip) or not within_budget(ip,now): continue
		var query=raw.get_string_from_ascii().split("|")
		if query.size()!=4 or query[0]!="FIND" or query[2].length()!=16 or not query[2].is_valid_hex_number(false): continue
		if query[3]!=probe_tag(room_code,query[2]): continue
		var answer="OK"
		if query[1]!=Codes.PROTOCOL: answer="UPDATE"
		elif live or start_at>0: answer="LIVE"
		elif lobby_expired(now): answer="EXPIRED"
		elif seats.size()>=game.sim.size*2: answer="FULL"
		if broadcast.set_dest_address(ip,reply_port)==OK:
			broadcast.put_packet(("%s|%s|%d|%d|%s"%[Codes.PROTOCOL,query[2],port,game.sim.size,answer]).to_ascii_buffer())

func poll_nearby(now):
	if now>=next_probe:
		var query=("FIND|%s|%s|%s"%[Codes.PROTOCOL,finder_nonce,probe_tag(lobby_key,finder_nonce)]).to_ascii_buffer()
		for ip in target_hosts:
			if finder.set_dest_address(ip,discovery_port)==OK: finder.put_packet(query)
		next_probe=now+(160 if mode=="claim" else 400)
	for i in range(mini(16,finder.get_available_packet_count())):
		var raw=finder.get_packet()
		var ip=finder.get_packet_ip()
		if raw.size()>80 or not Codes.private_ipv4(ip) or finder.get_packet_port()!=discovery_port: continue
		var msg=raw.get_string_from_ascii().split("|")
		if msg.size()!=5 or msg[1]!=finder_nonce or not msg[2].is_valid_int(): continue
		if mode=="claim":
			lobby_key=new_code()
			next_probe=0
			continue
		if lobby_key=="" and msg[3]!=str(desired): continue
		if msg[0]!=Codes.PROTOCOL or msg[4]=="UPDATE": finish_lobby(Codes.UPDATE)
		elif msg[4]=="EXPIRED": finish_lobby(Codes.EXPIRED)
		elif msg[4]=="FULL": finish_lobby("Room full. Ask your friend to open another seat.")
		elif msg[4]=="LIVE": finish_lobby("This fight has already started.")
		elif msg[4]=="OK": join_server(ip+":"+msg[2]+("#"+lobby_key if lobby_key!="" else ""))
		return
	if now>=deadline:
		if mode=="claim": host(desired,false,lobby_key)
		else: finish_lobby("Room not found. Check the code and use the same Wi-Fi.")

func join_server(address,resume=false):
	close(not resume)
	endpoint=address.strip_edges()
	room_code=endpoint.get_slice("#",1).to_upper() if "#" in endpoint else ""
	var address_part=endpoint.get_slice("#",0)
	var peer
	var err=ERR_INVALID_PARAMETER
	if address_part.begins_with("wss://") or address_part.begins_with("ws://"):
		var origin=address_part.get_slice("/play/",0).replace("wss://","https://").replace("ws://","http://")
		# Only join a grant returned by our own chosen service, never an
		# arbitrary pasted socket URL.
		if origin==web_base and valid_web(origin) and Codes.valid(room_code):
			peer=WebSocketMultiplayerPeer.new()
			peer.inbound_buffer_size=131072
			peer.outbound_buffer_size=65536
			peer.max_queued_packets=128
			err=peer.create_client(address_part)
	else:
		var dest=split_address(address_part,PORT)
		peer=ENetMultiplayerPeer.new()
		if not dest.is_empty() and room_code.length()<=6:
			err=peer.create_client(dest[0],dest[1],4)
	if err!=OK:
		if resume:
			mode="client"
			lost()
			return
		game.status="Room unavailable. Please try again."
		return
	multiplayer.multiplayer_peer=peer
	mode="client"
	deadline=Time.get_ticks_msec()+6500
	if resume and endpoint.begins_with("ws"): deadline=mini(deadline,rejoin_until)
	game.status="Rejoining the fight…" if resume else "Joining room…"
	game.screen="online"

func connected():
	hello.rpc_id(1,Codes.PROTOCOL+":"+token,room_code,nickname)

func failed():
	if mode!="client": return
	if reconnecting:
		lost()
	else:
		close()
		game.status="Room unavailable. Check the code or try again."
		game.screen="online"

func lost():
	if mode!="client": return
	if not live and lobby_until>0 and Time.get_ticks_msec()+850>=lobby_until:
		finish_lobby(Codes.EXPIRED)
		return
	close(false)
	game.screen="online"
	var now=Time.get_ticks_msec()
	var web=endpoint.begins_with("ws")
	if not reconnecting: rejoin_until=now+18500
	if token!="" and (now+1100<rejoin_until if web else retry<3):
		reconnecting=true
		retry+=1
		deadline=now+1100
		game.status="Reconnecting…" if web else "Reconnecting… %d/3"%retry
	else:
		close()
		game.status="Disconnected. Host ended or unavailable."

func peer_joined(id):
	if mode!="host": return
	var now=Time.get_ticks_msec()
	var peer=multiplayer.multiplayer_peer.get_peer(id)
	if peer==null: return
	if not within_budget("hello/"+("gateway" if web_host else peer.get_remote_address()),now):
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	unseated[id]=now+5000

func left(id):
	unseated.erase(id)
	ping_sent.erase(id)
	ping_delay.erase(id)
	next_hello.erase(id)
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
	if not unseated.has(id) or next_hello.get(id,0)>Time.get_ticks_msec(): return
	next_hello[id]=Time.get_ticks_msec()+1000
	if not ticket.begins_with(Codes.PROTOCOL+":"):
		reject.rpc_id(id,Codes.UPDATE)
		return
	ticket=ticket.trim_prefix(Codes.PROTOCOL+":")
	if lobby_expired(Time.get_ticks_msec()):
		reject.rpc_id(id,Codes.EXPIRED)
		return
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
	var grant=Codes.PROTOCOL+":"+str(maxi(0,lobby_until-Time.get_ticks_msec()))+":"+tokens[slot]
	accept_seat.rpc_id(id,slot,grant,game.sim.size,live,round_id,quick)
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
	if not key.begins_with(Codes.PROTOCOL+":"):
		finish_lobby(Codes.UPDATE)
		return
	round_id=rid
	var remaining=int(key.get_slice(":",1))
	lobby_until=Time.get_ticks_msec()+remaining if remaining>0 else 0
	token=key.get_slice(":",2)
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
	if not seats.has(id) or start_at>0 or lobby_expired(Time.get_ticks_msec()): return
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
	var trip=ping_delay.get(id,0) if web_host else peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	var lag=clampi(roundi(trip*0.03),0,6)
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

@rpc("authority","call_remote","unreliable",1)
func probe(stamp:int):
	if mode=="client" and multiplayer.multiplayer_peer is WebSocketMultiplayerPeer: echo_probe.rpc_id(1,stamp)

@rpc("any_peer","call_remote","unreliable",1)
func echo_probe(stamp:int):
	if not web_host or mode!="host": return
	var sender=multiplayer.get_remote_sender_id()
	if not seats.has(sender) or ping_sent.get(sender,-1)!=stamp: return
	var ms=clampi(Time.get_ticks_msec()-stamp,0,350)
	ping_sent.erase(sender)
	ping_delay[sender]=lerpf(float(ping_delay.get(sender,ms)),float(ms),0.35)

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
	# A reliable stream cannot drop old frames. Use 30 Hz for ordinary
	# movement, sending contact events immediately, and bound backpressure.
	if web_host and s.tick%2!=0 and s.events.is_empty() and s.winner<0: return
	var packed=[]
	for fighter in s.fighters:
		var fields=[]
		for field in FIELDS: fields.append(fighter[field])
		packed.append(fields)
	var raw=var_to_bytes([packed,s.rocks,s.shots,event_log,s.time_left,s.winner])
	var buf=raw.compress(FileAccess.COMPRESSION_ZSTD)
	for id in seats:
		if id!=1 and id in multiplayer.get_peers():
			if web_host and multiplayer.multiplayer_peer.get_peer(id).get_current_outbound_buffered_amount()>12288: continue
			snapshot.rpc_id(id,round_id,s.tick,seq.get(id,0),buf,raw.size(),seats.size())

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

func _process(_dt):
	var now=Time.get_ticks_msec()
	if mode=="host":
		if lobby_expired(now):
			if last_expiry_notice!=lobby_until:
				last_expiry_notice=lobby_until
				expire_room()
			return
		if web_host and now>=ping_at:
			ping_at=now+1500
			for id in seats.keys():
				if id in multiplayer.get_peers():
					ping_sent[id]=now
					probe.rpc_id(id,now)
		if broadcast!=null: respond_nearby(now)
		for id in unseated.keys():
			if unseated[id]<now:
				unseated.erase(id)
				multiplayer.multiplayer_peer.disconnect_peer(id)
		for i in expires.keys():
			if expires[i]<now:
				expires.erase(i)
				tokens.erase(i)
		if not live and start_at>0 and now>=start_at: begin()

		if dedicated and not game.is_room:
			if live and game.sim.winner>=0 and now>deadline: begin()
			elif game.sim.winner<0: deadline=now+6000
	elif mode=="web":
		if now>=web_until: finish_lobby("Room service unavailable. Try again or play nearby.")
		elif web_retry_at>0 and now>=web_retry_at: send_web()
		elif now>=deadline: game.status="Waking up the arena. This can take about a minute…"
	elif mode=="hub": poll_hub(now)
	elif mode in ["search","claim"]: poll_nearby(now)
	elif mode=="client" and (token=="" or reconnecting) and now>deadline: failed()
	elif mode=="offline" and reconnecting and now>deadline: join_server(endpoint,true)

