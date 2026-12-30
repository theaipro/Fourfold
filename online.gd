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
var use_hub=false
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
	fields=[player,hub,h.entry]
	field(player,Vector2(100,217),445,14,"Fighter name",n.nickname)
	field(hub,Vector2(681,217),500,100,"Hub address or host:port",n.hub_address)
	field(h.entry,Vector2(681,342),367,120,"Room code or full invite","")
	player.text_submitted.connect(func(_value): blur())
	hub.text_submitted.connect(func(_value): blur())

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
	player.visible=active
	hub.visible=active and use_hub
	h.entry.visible=active

func action(id):
	if not id.begins_with("net/"): return false
	var a=id.trim_prefix("net/")
	blur()
	if g.screen=="online":
		n.save_profile(player.text,hub.text)
		player.text=n.nickname
		if a!="cancel" and (n.mode!="offline" or n.reconnecting): return true
	match a:
		"friends","hub":
			use_hub=a=="hub"
			g.status=""
		"format": g.teams=g.teams%3+1
		"paste":
			if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
				h.entry.text=DisplayServer.clipboard_get().strip_edges().left(120)
				g.status="Invite pasted." if not h.entry.text.is_empty() else "Clipboard is empty."
		"join": n.join_invite(h.entry.text,use_hub)
		"private":
			if use_hub: n.request_room("CREATE",g.teams)
			else: n.host(g.teams,false,n.new_code())
		"open": n.host(g.teams)
		"find": n.search(g.teams)
		"quick": n.request_room("QUICK",g.teams)
		"cancel":
			n.close()
			g.status="Search canceled."
		"copy":
			DisplayServer.clipboard_set(n.invite())
			g.status="Full invite copied."
			copy_until=Time.get_ticks_msec()+1700
		"address":
			n.address_index+=1
			cached_address=n.invite()
		"start":
			if n.can_start(): n.choose("start")
			else: g.status="Wait for another fighter to join and ready up."
		"ready","side","rematch","concede":
			n.choose(a)
			if a=="concede": g.screen="play"
		"leave":
			n.close()
			g.home()
			g.screen="online"
			h.entry.text=""
			cached_address=""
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
	h.txt("FOURFOLD    /    ONLINE",101,68,17,TEAL,true)
	h.txt("FIGHT FRIENDS",97,138,55,PAPER,true)
	h.rect(100,163,1081,2,RULE)
	if busy:
		visible_fields(false)
		h.center("CONNECTING",640,301,34,PAPER)
		h.txt(g.status,214,364,21,TEAL,true,HORIZONTAL_ALIGNMENT_CENTER,852)
		option("cancel","CANCEL",485,435,310)
		return
	option("friends","DIRECT",681,78,242,false,not use_hub)
	option("hub","SERVER",938,78,243,false,use_hub)
	h.txt("YOUR NAME",100,202,17,SUB,true)
	h.txt("MATCH FORMAT",100,323,17,SUB,true)
	option("format","%d   V   %d      /      CHANGE"%[g.teams,g.teams],100,342,445)
	option("private","CREATE FRIEND ROOM",100,429,445,true)
	if use_hub: option("quick","QUICK MATCH",100,502,445)
	else:
		option("open","OPEN LAN",100,502,215)
		option("find","FIND LAN",330,502,215)
	h.rect(609,194,1,368,RULE)
	if use_hub: h.txt("SHARED HUB",681,202,17,SUB,true)
	else:
		h.txt("PLAY ON THE SAME WI-FI",681,210,21,TEAL,true)
		h.txt("Create a room and share its six-character code.",681,246,19,PAPER)
		h.txt("A full invite also works with a reachable host.",681,275,19,SUB)
	h.txt("JOIN A FRIEND",681,323,17,SUB,true)
	option("paste","PASTE",1061,342,120)
	option("join","JOIN ROOM",681,429,500,true)
	if use_hub:
		h.txt("Use the same hub address as your friend.",681,532,19,SUB)
		h.txt("Quick Match pairs two players by format.",681,558,19,SUB)
	else:
		h.txt("Playing from different networks?",681,532,19,GOLD,true)
		h.txt("Select Server to use a shared hub.",681,558,19,SUB)
	h.rect(100,587,1081,1,RULE)
	option("home","BACK",100,609,185)
	h.txt(g.status,315,647,19,GOLD,true)

func lobby():
	var captain=g.me==n.leader
	var key=n.room_code
	var who=n.labels
	if g.status=="Full invite copied." and Time.get_ticks_msec()>copy_until: g.status=""
	if cached_address=="":
		cached_address=n.invite()
		multiple=n.mode=="host" and n.addresses().size()>1
	h.txt("FOURFOLD    /    %d V %d"%[g.sim.size,g.sim.size],101,67,18,TEAL,true)
	h.txt("QUICK MATCH" if n.quick else ("FRIEND ROOM" if key!="" else "OPEN ROOM"),97,135,53,PAPER,true)
	if not n.quick:
		h.txt("ROOM CODE" if key!="" else "LAN ADDRESS",690,62,16,SUB,true)
		h.txt(key if key!="" else cached_address,687,110,39 if key!="" else 22,GOLD,true)
		h.txt(cached_address.get_slice("#",0) if key!="" else "",690,141,17,SUB)
		option("copy","COPY INVITE",965,69,216,true)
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
	elif who.size()<2: message="Share your invite to bring in a second fighter."
	elif not n.can_start(): message="Waiting for every guest to ready up."
	elif captain: message="Everyone is ready. Start when you like."
	else: message="Ready. Waiting for the host to start."
	if g.status!="" and (who.size()<2 or g.status=="Full invite copied."): message=g.status
	if n.start_at>0: message="Fight in %d…"%maxi(1,ceili((n.start_at-Time.get_ticks_msec())/1000.0))
	h.txt(message,100,510,22,GOLD,true)
	h.rect(100,546,1081,1,RULE)
	if not n.quick and n.start_at==0:
		if captain: option("start","START FIGHT",100,586,280,true)
		else: option("ready","UNREADY" if n.readies.get(g.me,false) else "READY UP",100,586,280,true)
		if g.sim.size>1: option("side","SWITCH SIDE",398,586,230)
		if multiple: option("address","CHANGE IP",644,586,235)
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

