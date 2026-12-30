extends Node
var practice=preload("res://practice.gd").new(self)
var sim=preload("res://sim.gd").new()
var controls=preload("res://controls.gd").new()
var net=preload("res://net.gd").new()
var world
var hud
var sound
var me=0
var target=1
var screen="home"
var touch
var mobile=false
var last_screen_size=Vector2.ZERO
var previous="home"
var status=""
var teams=1
var locked=true
var boxes=false
var dummy=0
var recording=false
var tape=[]
var index=0
var pending=""
var charging=""
var held=0
var charged=false
var capture=""
var atlas=false
var page_number=0
var elapsed=0
var proof=false
var room_proof=false
var proof_state=""
var proof_wait=0
var reel=false
var demo=false
var cinema=false
var slow=1
var held_frame=false
var stepping=false
var frame_clock=0
var lab_ticks=0
var auto_test=false
var headless=false
var is_room=false
var hub
var names=["Idle","Guard","Mash","Playback","Fight"]
var stars=[]
var args=[]
var auto_ticks=0
var timed_out=false

func _ready():
	args=OS.get_cmdline_user_args()
	headless=DisplayServer.get_name()=="headless"
	mobile=OS.has_feature("mobile") or "--touch" in args
	if mobile:
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
		get_tree().quit_on_go_back=false
	net.name="Network"
	add_child(net)
	net.setup(self)
	sim.reset()
	if is_room: return
	controls.load_profile()
	Input.joy_connection_changed.connect(func(_id,_on): controls.refresh())
	if "--hub" in args:
		if not headless:
			push_error("Use --headless with --hub.")
			get_tree().quit(1)
			return
		var hub_port=32845
		for arg in args:
			if arg.begins_with("--port="): hub_port=int(arg.get_slice("=",1))
		hub=load("res://hub.gd").new()
		add_child(hub)
		hub.web_rooms="--web-rooms" in args
		if not hub.setup(self,hub_port,"--local" in args): get_tree().quit(1)
		return
	net.local_only="--local" in args
	if not headless:
		world=preload("res://world.gd").new()
		add_child(world)
		world.build(sim)
		sound=preload("res://audio.gd").new()
		add_child(sound)
		hud=preload("res://hud.gd").new()
		hud.game=self
		add_child(hud)
		hud.build()
		if mobile:
			touch=preload("res://touch.gd").new(self)
			get_viewport().size_changed.connect(fit_mobile)
			fit_mobile()
	for arg in args:
		if arg.begins_with("--teams="): teams=clampi(int(arg.get_slice("=",1)),1,3)
		if arg.begins_with("--port="): net.port=int(arg.get_slice("=",1))
		if arg.begins_with("--capture="): capture=arg.get_slice("=",1)
		if arg=="--test": auto_test=true
		if arg.begins_with("--name="):
			net.nickname=net.clean_name(arg.trim_prefix("--name="))
			if hud!=null: hud.online.player.text=net.nickname
		if arg=="--atlas":
			atlas=true
			screen="guide"
	cinema="--cinema" in args
	if "--reel" in args:
		reel=true
		start(1,false)
	if "--watch" in args: watch_duel()
	room_proof="--room-proof" in args and OS.has_feature("windows")
	if "--online" in args: screen="online"
	if "--proof" in args:
		proof=true
	if "--server" in args: net.host(teams,true)
	elif "--host" in args:
		net.host(teams)
		if auto_test: net.begin()
	elif "--training" in args: start(1,true)
	elif "--fight" in args: start(teams,false)
	for arg in args:
		if arg.begins_with("--join="): net.join_server(arg.trim_prefix("--join="))
	if headless and args.is_empty(): print("Use -- --server to start a match server.")

func fit_mobile():
	if touch==null or world==null: return
	var area=get_viewport().get_visible_rect().size
	if area.x<1 or area.y<1: return
	var usable=Rect2(Vector2.ZERO,area)
	if OS.has_feature("mobile"):
		var physical=Vector2(DisplayServer.screen_get_size())
		var insets=Rect2(DisplayServer.get_display_safe_area())
		if physical.x>0 and physical.y>0 and insets.has_area():
			var ratio=area/physical
			usable=usable.intersection(Rect2(insets.position*ratio,insets.size*ratio))
	if "--notch" in args: usable=Rect2(Vector2(87,18),area-Vector2(123,42))
	touch.layout(area,usable)
	hud.position=touch.offset
	world.position=touch.offset
	world.extent=area
	world.pad_clearance=clampf(114.0-touch.offset.y+area.y-usable.end.y,0,136)
	last_screen_size=area

func _notification(what):
	if touch==null: return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen=="home": get_tree().quit()
		else: back()
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		touch.release_all()
		if screen=="play" and sim.winner<0: back()
	if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
		touch.release_all()
		call_deferred("fit_mobile")

func watch_duel():
	start(1,false)
	demo=true

func start(n,lab):
	practice.stop()
	demo=false
	sim.reset(n,lab)
	if touch!=null: touch.release_all()
	slow=1
	held_frame=false
	stepping=false
	frame_clock=0
	lab_ticks=0
	screen="play"
	if net.mode!="client": me=0
	target=me^1
	locked=true
	boxes=false
	recording=false
	index=0
	pending=""
	charging=""
	stars.clear()
	if world!=null:
		world.players.clear()
		world.effects.clear()
		world.focus_x=0.0
		world.lift=0.0
		world.hit_push=0.0
		world.shake=0.0
	if hud!=null: hud.focus=0

func home():
	practice.stop()
	if touch!=null: touch.release_all()
	demo=false
	net.close()
	me=0
	target=1
	sim.reset()
	screen="home"
	status=""
	pending=""
	charging=""
	hud.focus=0
	hud.entry.release_focus()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func feedback():
	if sound!=null: sound.play("menu")

func react(e):
	if world==null: return
	world.show_event(e)
	var tone=sim.DATA.get(e[1],[""]).back()
	sound.play(tone if tone!="" else e[1],(world.screen(e[2]).x-640.0)/520.0)
	if e[4]>0: stars.append([e[2],e[4],0.7])
	if e[1] in ["impact","parry","shatter","meteor","launch","crater"] and sim.fighters[me].p.distance_to(e[2])<3.0:
		controls.buzz(0.85)

func lab(a):
	if practice.lesson>=0 and a in ["record","dummy","play","infinite"]: practice.stop()
	match a:
		"coach":
			practice.toggle()
		"reset":
			var keep_boxes=boxes
			start(1,true)
			boxes=keep_boxes
		"speed":
			slow=1 if slow==4 else slow*2
			frame_clock=0
		"freeze":
			held_frame=not held_frame
			stepping=false
			frame_clock=0
		"step":
			held_frame=true
			stepping=true
		"dummy": dummy=(dummy+1)%names.size()
		"infinite": sim.endless=not sim.endless
		"boxes": boxes=not boxes
		"record":
			recording=not recording
			if recording:
				tape.clear()
				dummy=0
			else:
				index=0
				dummy=3
		"play":
			recording=false
			index=0
			dummy=3 if dummy!=3 else 0

func back():
	if touch!=null: touch.release_all()
	if demo:
		home()
		return
	if screen=="online" and hud.online.edit_active():
		hud.online.blur()
		return
	if screen=="online" and (net.mode!="offline" or net.reconnecting):
		hud.online.action("net/cancel")
		return
	if screen=="online" and hud.online.advanced:
		hud.online.action("net/simple")
		return
	if screen=="guide":
		screen=previous
		page_number=0
	elif screen=="settings":
		if hud.listening!="":
			hud.listening=""
			controls.message=""
			return
		screen=previous
	elif screen=="play" and sim.winner<0:
		screen="pause"
		pending=""
		charging=""
	elif screen=="pause": screen="play"
	elif screen!="home": home()
	hud.focus=0

func _input(e):
	if headless or hud==null: return
	if touch!=null:
		if e is InputEventScreenTouch or e is InputEventScreenDrag:
			touch.handle(e)
			get_viewport().set_input_as_handled()
			return
		if e is InputEventMouse and e.device==-1: return
	if e is InputEventMouseMotion:
		if screen=="play" and sim.winner<0:
			if e.relative.length()>2: controls.using_pad=false
		else: hud.hover()
		return
	if e is InputEventJoypadMotion:
		if screen=="settings" and hud.listening!="" and hud.controller and e.axis>=4 and e.axis_value>0.6:
			if controls.bind(hud.listening,e,true): hud.listening=""
		return
	if not (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton): return
	if not e.pressed or e.is_echo(): return
	if (e is InputEventKey and e.keycode==KEY_ESCAPE) or (e is InputEventJoypadButton and e.button_index==6):
		back()
		return
	if screen=="guide":
		var step=0
		if e is InputEventMouseButton: step=-1 if e.button_index in [2,4] or (e.button_index==1 and hud.get_local_mouse_position().x<320) else 1
		if e is InputEventKey:
			if e.keycode in [KEY_RIGHT,KEY_D,KEY_SPACE,KEY_ENTER]: step=1
			if e.keycode in [KEY_LEFT,KEY_A,KEY_BACKSPACE]: step=-1
		if e is InputEventJoypadButton:
			if e.button_index==1: back(); return
			step=-1 if e.button_index in [9,13] else 1
		page_number=posmod(page_number+step,17)
		return
	if screen!="play" or sim.winner>=0:
		hud.handle(e)
		return
	var a=controls.action(e)
	if demo:
		if a=="" and not (e is InputEventKey and e.keycode==KEY_ENTER): return
		demo=false
		feedback()
	var vertical=controls.direction()
	if vertical!=0:
		if a=="heavy": a="sweep" if vertical==1 else "throw"
		elif a=="light": a="low" if vertical==1 else "feint"
		elif a in sim.SKILLS: a=sim.SKILLS[sim.SKILLS.find(a)+(8 if vertical==1 else 16)]
	use_action(a)

func use_action(a):
	if sim.training and a in ["reset","dummy","infinite","boxes","record","play","speed","freeze","step","coach"]:
		lab(a)
	elif a=="cycle":
		for i in range(1,sim.fighters.size()+1):
			var candidate=sim.fighters[(target+i)%sim.fighters.size()]
			if candidate.side!=sim.fighters[me].side and candidate.hp>0:
				target=candidate.id
				break
		locked=true
	elif a=="lock": locked=not locked
	elif a in ["blast","boulder"]:
		charging=a
		held=0
	elif a in sim.SKILLS+sim.BASIC+["jump","dash","escape","light","heavy"]:
		pending=a

func command():
	if screen!="play": return {"a":"","m":Vector2.ZERO,"g":false,"lock":true,"target":target,"charged":false}
	if charging!="":
		held+=1
		var button=controls.BASE[controls.ART.find(charging)]
		if held>=42 or not ((touch!=null and touch.alt_charging) or controls.active(charging) or (controls.active("art") and controls.active(button))):
			pending=charging
			charged=held>=26
			charging=""
	var c={"m":controls.movement(),"jump_hold":controls.active("jump") and not controls.active("bend") and not controls.active("art"),"low":controls.direction()==1,"follow":controls.active("light") and not controls.active("art") and not controls.active("bend") and controls.direction()==0,"a":pending,"g":controls.active("guard"),"target":target,"lock":locked,"charged":charged}
	if touch!=null:
		if touch.pressed("stick"):
			c.m=Vector2(touch.stick.x,0)
			c.low=touch.direction>0
		c.jump_hold=c.jump_hold or touch.pressed("jump")
		c.g=c.g or touch.pressed("guard") or touch.guard_tap
		touch.guard_tap=false
		c.follow=c.follow or (touch.pressed("light") and touch.direction==0)
	pending=""
	charged=false
	if proof:
		if sim.training and sim.tick==12: c.a="water"
		if not sim.training:
			if sim.tick==1: c.a="blast"
			if sim.tick>23: c.m=Vector2.RIGHT
			if sim.tick%17==0 and sim.tick>27: c.a="light"
	if auto_test:
		c.m=Vector2.RIGHT if me%2==0 else Vector2.LEFT
		if auto_ticks%24==0: c.a="light"
	return c

func _physics_process(_dt):
	auto_ticks+=1
	if proof and auto_ticks==12: start(1,true)
	if proof and auto_ticks==51: start(1,false)
	if auto_test and auto_ticks%120==0: print("TEST ",net.mode," ",sim.tick," slot ",me," hp ",sim.fighters[0].hp," ",sim.fighters[1].hp)
	if screen!="play" and not net.live: return
	if sim.winner>=0:
		if net.live and screen!="play": screen="play"
		if net.mode=="host" and auto_ticks%15==0:
			sim.events=[]
			net.push()
		return
	if sim.training:
		if held_frame and not stepping: return
		if not stepping:
			frame_clock=(frame_clock+1)%slow
			if frame_clock!=0: return
		stepping=false
		lab_ticks+=1
	if demo and controls.using_pad and absf(controls.movement().x)>0.6: demo=false
	if sim.fighters[target].hp<=0: target=sim.enemy(sim.fighters[me])
	var c=command()
	if net.mode=="client":
		if net.live: net.send(c)
		return
	var data={}
	if not net.dedicated: data[me]=c
	if sim.training:
		if recording:
			var recorded=c.duplicate()
			recorded.target=0
			recorded.m=-c.m
			tape.append(recorded)
			if tape.size()>=600: lab("record")
		if practice.lesson>=0: data[1]=practice.rival()
		elif dummy==3 and not tape.is_empty():
			data[1]=tape[index%tape.size()]
			index+=1
		else: data[1]=sim.ai(sim.fighters[1],names[dummy].to_lower())
	else:
		for f in sim.fighters:
			if data.has(f.id): continue
			data[f.id]=net.remote(f.id) if f.id in net.seats.values() else sim.ai(f)
	if reel or demo: data=preload("res://reel.gd").frame(sim.tick)
	sim.step(data)
	if practice.lesson>=0: practice.observe()
	if world!=null: world.sample_poses()
	if reel and sim.tick>=480: get_tree().quit()
	if demo and sim.tick>=480:
		home()
		return
	for e in sim.events: react(e)
	if net.mode=="host": net.push()

func _process(dt):
	if headless: return
	elapsed+=1
	var playing=screen=="play" and sim.winner<0
	if touch!=null: touch.tick(dt)
	var mouse=Input.MOUSE_MODE_CAPTURED if not mobile and playing and not proof and not reel and capture=="" else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode!=mouse: Input.mouse_mode=mouse
	world.strength=0.85 if controls.shake else 0
	world.sheet=page_number if screen=="guide" else -1
	var visual_delta=minf(dt,0.1)
	if sim.training:
		visual_delta=lab_ticks/60.0
		lab_ticks=0
	world.sync(visual_delta,me,locked,screen in ["home","online","guide","lobby"] or (screen=="settings" and previous=="home"),boxes)
	for s in stars.duplicate():
		s[2]-=visual_delta
		if s[2]<=0: stars.erase(s)
	hud.visible=not (cinema and screen=="play" and sim.winner<0)
	hud.queue_redraw()
	if room_proof:
		var stage=screen
		if screen=="lobby":
			stage="ready" if net.can_start() else ("joined" if net.labels.size()>1 else "room")
		elif screen=="online":
			if net.mode!="offline": stage=""
			elif status!="": stage="notice"
		elif screen=="play":
			stage="result" if sim.winner>=0 else ("round"+str(net.round_id))
		if proof_state!=stage:
			proof_state=stage
			proof_wait=4
		elif proof_wait>0 and stage!="":
			proof_wait-=1
			if proof_wait==0:
				var file=OS.get_executable_path().get_base_dir().path_join("proof-"+stage+".png")
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(file)
	if proof and auto_ticks in [9,36,65,105]:
		var num=auto_ticks
		await RenderingServer.frame_post_draw
		var path=OS.get_executable_path().get_base_dir().path_join("check-%d.png"%num)
		print("CHECK ",num," ",get_viewport().get_texture().get_image().save_png(path))
		if num==105: get_tree().quit()
	elif atlas and elapsed>6 and elapsed%2==0:
		await RenderingServer.frame_post_draw
		var output=ProjectSettings.globalize_path("res://docs/sheets/%02d.png"%(page_number+1))
		print("SHEET ",page_number+1," err=",get_viewport().get_texture().get_image().save_png(output))
		page_number+=1
		if page_number>=17:
			page_number=0
			get_tree().quit()
	elif capture!="" and elapsed==38:
		await RenderingServer.frame_post_draw
		var err=get_viewport().get_texture().get_image().save_png(capture)
		print("CAPTURE ",err)
		get_tree().quit()

