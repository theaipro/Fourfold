extends RefCounted
# The same lobby controls use gamepad focus, mouse clicks and touch contacts.
const INK=Color("101623")
const PAPER=Color("fff6e9")
const SUB=Color("c0c9d5")
const TEAL=Color("79efdc")
const GOLD=Color("ffcd77")
const RED=Color("ff785e")
const PANEL=Color("111c2adb")
const RULE=Color("63718288")
var h
var g
var n
var player=LineEdit.new()
var hub=LineEdit.new()
var advanced=false
var direct=LineEdit.new()
const Codes=preload("res://room_codes.gd")
var fields=[]
var cached_address=""
var copy_until=0
var multiple=false

func _init(hud):
	h=hud
	g=h.game
	n=g.net
	h.add_child(player)
	h.add_child(hub)
	h.add_child(direct)
	fields=[player,hub,h.entry,direct]
	field(player,Vector2(883,74),296,14,"Fighter name",n.nickname)
	field(hub,Vector2(100,260),480,100,"Custom server address",n.hub_address)
	field(direct,Vector2(684,260),496,120,"Direct invite or IP:port","")
	field(h.entry,Vector2(687,290),349,12,"Room code","")
	h.entry.add_theme_font_size_override("font_size",30)
	h.entry.alignment=HORIZONTAL_ALIGNMENT_CENTER
	h.entry.text_changed.connect(func(_value):
		if g.screen=="online" and n.mode=="offline": g.status="")
	player.text_submitted.connect(func(_value): blur())
	hub.text_submitted.connect(func(_value): action("net/apply"))
	direct.text_submitted.connect(func(_value): action("net/connect"))

func reset_view():
	blur()
	cached_address=""
	copy_until=0
	advanced=false
	h.entry.text=""
	hub.text=n.hub_address
	player.text=n.nickname
	direct.text=""

func wants_service():
	return n.service()!=""

func field(node,p,w,limit,hint,value):
	node.position=p
	node.size=Vector2(w,60)
	node.max_length=limit
	node.text=value
	node.placeholder_text=hint
	node.clear_button_enabled=true
	node.add_theme_font_size_override("font_size",21)
	node.add_theme_color_override("font_color",PAPER)
	node.add_theme_color_override("font_placeholder_color",SUB)
	for style in ["normal","focus"]:
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color("111c2a")
		bg.content_margin_left=16
		bg.content_margin_right=12
		bg.border_width_bottom=3
		bg.border_color=TEAL if style=="focus" else Color("637182")
		node.add_theme_stylebox_override(style,bg)
	node.visible=false

func blur():
	for edit in fields:
		if edit.has_focus(): edit.release_focus()
	if g.mobile and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()

func edit_active():
	for edit in fields:
		if edit.visible and edit.has_focus(): return true
	return false

func touch_field(p):
	for edit in fields:
		if edit.visible and edit.get_global_rect().has_point(p):
			if p.x>edit.get_global_rect().end.x-39: edit.clear()
			edit.grab_focus()
			edit.caret_column=edit.text.length()
			if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
				DisplayServer.virtual_keyboard_show(edit.text,edit.get_global_rect(),DisplayServer.KEYBOARD_TYPE_DEFAULT,edit.max_length,edit.caret_column,edit.caret_column)
			return true
	return false

func visible_fields(active):
	active=active and n.mode=="offline" and not n.reconnecting
	player.visible=active
	hub.visible=active and advanced
	direct.visible=active and advanced
	h.entry.visible=active and not advanced

func action(id):
	if not id.begins_with("net/"): return false
	var a=id.trim_prefix("net/")
	blur()
	if g.screen=="online":
		if a!="cancel" and (n.mode!="offline" or n.reconnecting): return true
		if a not in ["cancel","paste","format"]:
			n.save_profile(player.text,n.hub_address)
			player.text=n.nickname
	match a:
		"advanced","simple":
			advanced=a=="advanced"
			hub.text=n.hub_address
			g.status=""
		"apply":
			if n.split_address(hub.text,32845).is_empty() and not n.valid_web(hub.text):
				g.status="Enter a server address or select Reset."
				return true
			n.use_custom=true
			n.save_profile(player.text,hub.text)
			advanced=false
			g.status=""
		"clear":
			n.use_custom=false
			n.save_profile(player.text,"")
			hub.text=""
			advanced=false
			g.status=""
		"format": g.teams=g.teams%3+1
		"paste":
			if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
				var key=Codes.normalize(DisplayServer.clipboard_get())
				if Codes.valid(key):
					h.entry.text=key
					g.status=""
				else: g.status="Copy a six-character room code first."
			else: g.status="Type the six characters from your friend."
		"join":
			h.entry.text=Codes.normalize(h.entry.text)
			if h.entry.text.is_empty(): h.entry.grab_focus()
			n.join_friends(h.entry.text)
		"private": n.create_friends(g.teams)
		"local": n.create_friends(g.teams,true)
		"connect": n.join_invite(direct.text,false)
		"open": n.host(g.teams)
		"find": n.search(g.teams)
		"quick": n.request_room("QUICK",g.teams,"-",n.service())
		"cancel":
			n.close()
			g.status=""
		"copy":
			var value=n.room_code if n.room_code!="" else n.invite()
			if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
				DisplayServer.clipboard_set(value)
				copy_until=Time.get_ticks_msec()+2000
			else: g.status="Share the six characters above."
		"address":
			n.address_index+=1
			cached_address=n.invite()
		"start":
			if n.can_start(): n.choose("start")
			else: g.status="Wait for your friend to ready up."
		"ready","side","rematch","concede":
			n.choose(a)
			if a=="concede": g.screen="play"
		"leave":
			g.home()
			g.screen="online"
			reset_view()
	h.focus=0
	return true

func option(key,label,x,y,w,primary=false,selected=false):
	var hot=h.buttons.size()==h.focus
	h.buttons.append([Rect2(x,y,w,60),"net/"+key if key!="home" else key])
	var accent=TEAL if primary else GOLD
	var tab=key in ["friends","hub"]
	var active=selected if tab else hot
	h.rect(x,y,w,60,accent if active else (Color("19554e") if primary else PANEL))
	if not active: h.rect(x,y,4,60,accent if primary else RULE)
	h.txt(label,x+19,y+38,20,INK if active else PAPER,true)
	if hot and (not g.mobile or not tab): h.txt("›",x+w-30,y+39,27,INK if active else PAPER,true)

func menu():
	var busy=n.mode!="offline" or n.reconnecting
	h.rect(100,53,28,4,RED)
	h.txt("FOURFOLD     /     ASH LAKE",143,62,16,TEAL,true)
	h.txt("ADVANCED" if advanced else "PLAY WITH FRIENDS",97,137,53,PAPER,true)
	h.rect(100,165,1080,2,RULE)
	if busy:
		h.txt(g.status,135,343,32,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER,1010)
		option("cancel","CANCEL",500,420,280)
		return
	h.txt("YOUR NAME",884,60,16,SUB,true)
	h.rect(633,217,1,236,RULE)
	if advanced:
		h.txt("CUSTOM SERVER",100,229,23,TEAL,true)
		h.txt("DIRECT CONNECT",684,229,23,GOLD,true)
		option("apply","USE SERVER",100,338,315,true)
		option("clear","RESET",428,338,152)
		option("connect","CONNECT",684,338,496,true)
		option("open","OPEN LAN",684,414,233)
		option("find","FIND LAN",935,414,245)
		h.txt("Optional. Both players must use the same server.",100,450,18,SUB)
		option("simple","BACK",100,605,204)
	else:
		h.txt("HOST A FIGHT",100,237,26,TEAL,true)
		h.txt("JOIN A FRIEND",687,237,26,GOLD,true)
		h.txt("Choose sides after your friend joins.",100,273,18,SUB)
		h.txt("Enter the six characters they shared.",687,273,18,SUB)
		option("private","CREATE ROOM",100,375,480,true)
		option("join","JOIN ROOM",687,375,493,true)
		option("format","%d   V   %d       /       CHANGE FORMAT"%[g.teams,g.teams],100,290,480)
		option("paste","PASTE",1048,290,132)
		option("home","BACK",100,605,176)
		option("advanced","ADVANCED",980,605,200)
		if wants_service():
			option("quick","QUICK MATCH",295,605,234)
			option("local","NEARBY ONLY",546,605,224)
	h.rect(100,570,1080,1,RULE)
	if g.status!="":
		h.txt(g.status,100,531,21,GOLD,true,HORIZONTAL_ALIGNMENT_CENTER,1080)
	elif not advanced:
		var help="Create a room, then send your friend the code." if wants_service() else "Nearby play    /    Connect both devices to the same Wi-Fi."
		h.txt(help,100,531,21,SUB,false,HORIZONTAL_ALIGNMENT_CENTER,1080)


func lobby():
	var captain=g.me==n.leader
	var key=n.room_code
	var who=n.labels
	var copied=Time.get_ticks_msec()<copy_until
	if key=="" and cached_address=="":
		cached_address=n.invite()
		multiple=n.mode=="host" and n.addresses().size()>1
	h.txt("FOURFOLD    /    %d V %d"%[g.sim.size,g.sim.size],101,67,18,TEAL,true)
	h.txt("QUICK MATCH" if n.quick else ("FRIEND ROOM" if key!="" else "OPEN ROOM"),97,135,53,PAPER,true)
	if not n.quick:
		var caption="ROOM CODE"
		if n.lobby_until>0 and n.start_at==0:
			var sec=maxi(0,ceili((n.lobby_until-Time.get_ticks_msec())/1000.0))
			caption+="    /    %d:%02d"%[int(sec/60),sec%60]
		h.txt(caption if key!="" else "LAN ADDRESS",677,59,16,SUB,true)
		h.txt(key if key!="" else cached_address,674,127,56 if key!="" else 20,GOLD,true)
		option("copy","COPIED" if copied else ("COPY CODE" if key!="" else "COPY INVITE"),940,72,241,true)

	h.rect(100,170,1081,2,RULE)
	for team in [0,1]:
		var x=100+team*560
		var col=TEAL if team==0 else RED
		h.rect(x,207,7,29,col)
		h.txt("INK" if team==0 else "EMBER",x+19,230,25,col,true)
		for j in range(g.sim.size):
			var slot=2*j+team
			var y=255+j*68
			var mine=slot==g.me
			h.rect(x,y,521,59,PANEL)
			h.txt("%02d"%(slot+1),x+15,y+37,16,col,true)
			h.txt(who.get(slot,"Open seat")+("   /   YOU" if mine else ""),x+62,y+37,20,PAPER if who.has(slot) else SUB,true)
			var state="CPU" if not who.has(slot) else ("HOST" if n.leader==slot and not n.quick else ("READY" if n.readies.get(slot,false) else "WAITING"))
			h.txt(state,x+375,y+37,16,SUB if state in ["WAITING","CPU"] else col,true,HORIZONTAL_ALIGNMENT_RIGHT,124)
	var message="Open seats go to CPU fighters."
	if n.quick: message="Searching for an opponent…"
	elif who.size()<2: message="Send your friend the room code."
	elif not n.can_start(): message="Waiting for every guest to ready up."
	elif captain: message="Everyone is ready. Start when you like."
	else: message="Ready. Waiting for the host to start."
	if key=="" and who.size()<2: message="Waiting for a second fighter."
	if copied: message="Code copied. Send it to your friend." if key!="" else "Invite copied."
	elif g.status!="" and who.size()<2: message=g.status
	if n.start_at>0: message="Fight in %d…"%maxi(1,ceili((n.start_at-Time.get_ticks_msec())/1000.0))
	h.txt(message,100,510,22,GOLD,true)
	h.rect(100,546,1081,1,RULE)
	if not n.quick and n.start_at==0:
		if captain: option("start","START FIGHT",100,586,280,true)
		else: option("ready","UNREADY" if n.readies.get(g.me,false) else "READY UP",100,586,280,true)
		if g.sim.size>1: option("side","SWITCH SIDE",398,586,230)
		if key=="" and multiple: option("address","CHANGE IP",644,586,235)
	option("leave","LEAVE ROOM",933,586,248)

func results():
	var winner=g.sim.winner
	h.center("DRAW" if winner==2 else ("VICTORY" if winner==g.me%2 else "DEFEAT"),640,193,60,GOLD)
	h.center("INK      %d    –    %d      EMBER"%[n.wins[0],n.wins[1]],640,261,26,PAPER)
	var votes=n.rematches.values().count(true)
	var mine=n.rematches.get(g.me,false)
	var text="CANCEL VOTE" if mine else "REMATCH"
	if n.labels.size()>1: option("rematch",text+"     %d / %d"%[votes,n.labels.size()],436,322,408,true)
	else: h.center("Rival disconnected",640,361,20,SUB)
	option("leave","LEAVE ROOM",436,402,408)
	h.center("All players must agree to a rematch.",640,516,16,SUB)

