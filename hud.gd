extends Control
var game
var font=SystemFont.new()
var bold=SystemFont.new()
var entry=LineEdit.new()
var online
var focus=0
var buttons=[]
var controller=false
var listening=""
var page=0
var last_screen=""
var prev_mouse=Vector2.ZERO
const PAPER=Color("fff1d8")
const GOLD=Color("ffc66e")
const JADE=Color("56f1d1")
const RED=Color("ff7355")
const DARK=Color("101724")
const MID=Color("a6b6c9")
const GLASS=Color(0.035,0.065,0.115,0.91)
const ELEMENTS=["fire","water","air","earth"]
const TINT=[Color("ff7451"),Color("5acfec"),Color("8deabe"),Color("f6bc69")]

func build():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font.font_names=["Segoe UI","Arial","Roboto","sans-serif"]
	bold.font_names=["Bahnschrift","Arial","Roboto","sans-serif"]
	bold.font_weight=800
	add_child(entry)
	entry.position=Vector2(86,301)
	entry.size=Vector2(403,43)
	entry.placeholder_text="Host IP or IP:port"
	entry.text="127.0.0.1:32846"
	entry.add_theme_font_size_override("font_size",19)
	entry.visible=false
	online=preload("res://online.gd").new(self)
	entry.text_submitted.connect(func(_value): choose("net/join"))

func rect(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),color)

func txt(s,x,y,n=18,c=PAPER,heavy=false,align=0,width=-1):
	draw_string(bold if heavy else font,Vector2(x,y),str(s),align,width,n,c)

func center(s,x,y,n=18,c=PAPER,heavy=true):
	txt(s,x-160,y,n,c,heavy,HORIZONTAL_ALIGNMENT_CENTER,320)

func icon(i,p,r,c):
	var pts=PackedVector2Array()
	match i:
		0: pts=[Vector2(-0.65,0.22),Vector2(-0.38,-0.47),Vector2(-0.19,0.05),Vector2(0.14,-0.89),Vector2(0.63,0.14),Vector2(0.4,0.62),Vector2(0,0.79),Vector2(-0.47,0.59),Vector2(-0.65,0.22)]
		1: pts=[Vector2(0,-0.89),Vector2(0.57,0.04),Vector2(0.59,0.35),Vector2(0.36,0.64),Vector2(0,0.75),Vector2(-0.36,0.64),Vector2(-0.59,0.35),Vector2(-0.57,0.04),Vector2(0,-0.89)]
		2:
			draw_arc(p,r*0.67,-2.4,2.4,24,c,2.4,true)
			draw_arc(p,r*0.33,0.5,5.7,20,c,2.4,true)
			draw_line(p-Vector2(r,0),p+Vector2(0,0),c,2.5,true)
			return
		3: pts=[Vector2(-0.82,0.56),Vector2(-0.19,-0.68),Vector2(0.21,-0.68),Vector2(0.82,0.56),Vector2(-0.82,0.56)]
	for j in range(pts.size()): pts[j]=p+pts[j]*r
	draw_polyline(pts,c,2.5,true)
	if i==3: draw_line(p+Vector2(-r*0.5,0),p+Vector2(r*0.5,0),c,2.4)
	if i==1: draw_arc(p+Vector2(0,0.2*r),r*0.29,0,2.4,12,c,2.1,true)

func button(id,label,x,y,w=380,h=44):
	var hot=buttons.size()==focus
	buttons.append([Rect2(x,y,w,h),id])
	rect(x,y,w,h,GOLD if hot else Color(0.11,0.155,0.21,0.93))
	if not hot: rect(x,y,3,h,Color("485564"))
	txt(label,x+17,y+h*0.5+6,18,DARK if hot else PAPER,true)
	if hot: txt("›",x+w-28,y+h*0.5+8,26,DARK,true)

func hover():
	var p=get_local_mouse_position()
	if p==prev_mouse: return
	prev_mouse=p
	for i in range(buttons.size()):
		if buttons[i][0].has_point(p): focus=i

func handle(e):
	if listening!="":
		if controller!=(e is InputEventJoypadButton): return
		if game.controls.bind(listening,e,controller): listening=""
		return
	if online.edit_active() and e is InputEventKey: return
	if e is InputEventMouseButton and e.button_index==1:
		for i in range(buttons.size()):
			if buttons[i][0].has_point(get_local_mouse_position()):
				focus=i
				choose(buttons[i][1])
				return
	if buttons.is_empty(): return
	var b=e.button_index if e is InputEventJoypadButton else -1
	var k=e.keycode if e is InputEventKey else -1
	if b==1 or k==KEY_BACKSPACE: game.back()
	elif b in [11,13] or k in [KEY_UP,KEY_LEFT,KEY_W]: focus=posmod(focus-1,buttons.size())
	elif b in [12,14] or k in [KEY_DOWN,KEY_RIGHT,KEY_S]: focus=(focus+1)%buttons.size()
	elif b==0 or k in [KEY_ENTER,KEY_SPACE]: choose(buttons[clampi(focus,0,buttons.size()-1)][1])

func choose(id):
	var g=game
	var c=g.controls
	g.feedback()
	if online.action(id): return
	match id:
		"fight": g.start(g.teams,false)
		"team": g.teams=g.teams%3+1
		"lab": g.start(1,true)
		"watch": g.watch_duel()
		"guide","settings","online":
			g.previous=g.screen
			g.screen=id
			if id=="online":
				online.reset_view()
				g.status=""
			c.message=""
		"drill":
			g.lab("coach")
			g.back()
		"home": g.home()
		"exit": get_tree().quit()
		"resume","back": g.back()
		"again":
			if g.net.mode=="host": g.net.begin()
			else: g.start(g.sim.size,g.sim.training)
		"profile": c.load_profile(c.profile%3+1)
		"device": controller=not controller; page=0
		"default": c.reset(); c.save(); c.message="Defaults restored"
		"page": page=1-page
		"dead": c.dead=0.10 if c.dead>=0.34 else c.dead+0.04; c.save()
		"curve": c.curve=0.75 if c.curve>=2 else c.curve+0.25; c.save()
		"rumble": c.rumble=not c.rumble; c.save(); c.buzz(0.7)
		"shake": c.shake=not c.shake; c.save()
		"stick": c.move_stick=2-c.move_stick; c.save()
		"invert": c.invert_y=not c.invert_y; c.save()
		_:
			if id.begins_with("bind/"):
				listening=id.trim_prefix("bind/")
				c.message="Press a new input for "+listening.to_upper()+"   ·   Esc cancels"
			elif id.begins_with("lab/"): g.lab(id.trim_prefix("lab/"))
	if last_screen!=g.screen: focus=0

func _draw():
	var g=game
	buttons=[]
	if last_screen!=g.screen:
		focus=0
		last_screen=g.screen
	online.visible_fields(g.screen=="online")
	if g.screen!="lobby": online.cached_address=""
	if g.screen=="guide":
		if g.touch!=null:
			var pos=Vector2(g.touch.safe.end.x-103,g.touch.safe.position.y+8)-g.touch.offset
			rect(pos.x,pos.y,94,61,GLASS)
			center("BACK",pos.x+47,pos.y+38,18,PAPER)
			return
		if not g.atlas:
			rect(491,671,298,35,GLASS)
			center("←   /   →    BROWSE       ESC   BACK",640,694,14,PAPER)
		return
	if g.screen=="play" and g.sim.winner<0:
		if g.demo:
			rect(0,0,1280,41,DARK)
			rect(0,659,1280,61,DARK)
			rect(0,659,g.sim.tick*1280.0/480.0,3,RED)
			txt("ASH LAKE    /    PURSUIT",46,27,14,PAPER,true)
			if g.mobile:
				var corner=Vector2(g.touch.safe.end.x-125,g.touch.safe.position.y+9)-g.touch.offset
				rect(corner.x,corner.y,114,60,GLASS)
				center("BACK",corner.x+57,corner.y+38,18,PAPER)
			else: txt("ESC    RETURN",1124,27,14,MID,true)
			center("TAP TO TAKE OVER AS INK" if g.mobile else "PRESS A FIGHT CONTROL TO TAKE OVER AS INK",640,697,16,PAPER)
			return
		if g.touch!=null: g.touch.draw()
		else: combat()
		return
	if g.screen=="home" and g.mobile:
		mobile_home(g)
		return
	if g.screen=="home":
		for i in range(150):
			rect(i*5,0,5,720,Color(0.956,0.946,0.923,0.93*(1.0-smoothstep(0.26,0.85,i/150.0))))
		var oxide=Color("d5281a")
		rect(68,65,29,29,oxide)
		for j in [0,1,2]: rect(74,72+6*j,17-j*3,2,Color.WHITE)
		txt("V E R M I L I O N    P A S S",114,86,16,DARK,true)
		txt("FOURFOLD",60,184,92,DARK,true)
		for i in range(4): icon(i,Vector2(84+i*48,222),16,oxide if i==0 else DARK)
		var titles=["FIGHT", "FORMAT", "TRAINING", "WATCH DUEL", "PLAY WITH FRIENDS", "STYLE BOOK", "CONTROLS", "QUIT"]
		var ids=["fight","team","lab","watch","online","guide","settings","exit"]
		for i in range(titles.size()):
			var y=261+i*45
			var hot=focus==i
			buttons.append([Rect2(67,y,340,43),ids[i]])
			if hot:
				draw_colored_polygon([Vector2(67,y),Vector2(415,y),Vector2(398,y+43),Vector2(67,y+43)],DARK)
				rect(67,y,5,43,oxide)
			txt("%02d"%(i+1),83,y+27,13,Color("ff7966") if hot else oxide,true)
			txt(titles[i],124,y+29,21,Color.WHITE if hot else DARK,true)
			var detail=["VS CPU","%d V %d"%[g.teams,g.teams],"","JUMP IN","", "17 SHEETS","",""][i]
			txt(detail,286,y+27,14,Color.WHITE if hot else DARK,true)
			if hot: txt("›",380,y+29,23,Color.WHITE,true)
		txt("↑ ↓   SELECT        ENTER   CONFIRM",68,669,14,DARK,true)
		txt("01     /     ASH LAKE",1060,671,16,Color.WHITE,true)
		return
	rect(-position.x,-position.y,1280+2*position.x,720+2*position.y,Color(0.027,0.045,0.083,0.81))
	if g.mobile and g.screen=="settings":
		mobile_help(g)
		return
	if g.screen=="settings": settings(); return
	if g.screen=="online":
		online.menu()
		return
	if g.screen=="lobby":
		online.lobby()
		return
	if g.net.live and g.sim.winner>=0:
		online.results()
		return
	if g.screen=="pause":
		center("PAUSED" if not g.net.live else "MATCH LIVE",640,145,37)
		button("resume","RESUME",450,192)
		button("settings","TOUCH GUIDE" if g.mobile else "CONTROLS",450,246)
		button("guide","STYLE BOOK",450,570)
		if g.sim.training:
			button("drill","STOP DRILLS" if g.practice.lesson>=0 else "GUIDED DRILLS",450,300)
			button("lab/boxes","TOGGLE HITBOXES",450,354)
			button("lab/infinite","TOGGLE INFINITE CHI",450,408)
		if g.net.live:
			if g.sim.size==1: button("net/concede","CONCEDE ROUND",450,408)
			button("net/leave","LEAVE MATCH",450,516)
		else:
			button("again","RESTART",450,462)
			button("home","MAIN MENU",450,516)
		return
	var won=g.sim.winner
	center("DRAW" if won==2 else ("VICTORY" if won==g.me%2 else "DEFEAT"),640,268,60,GOLD)
	if g.net.mode!="client": button("again","REMATCH",450,348)
	else: center("Waiting for the host",640,374)
	button("home","MAIN MENU",450,407)

func mobile_home(g):
	var start=maxf(g.touch.safe.position.x-position.x+36,45)
	var edge=start+399
	rect(-position.x,-position.y,edge+position.x,g.touch.extent.y,Color(0.958,0.952,0.929,0.955))
	for i in range(80):
		rect(edge+i*2,-position.y,2,g.touch.extent.y,Color(0.958,0.952,0.929,0.955*(1.0-smoothstep(0.0,1.0,i/80.0))))
	rect(start,35,30,4,RED)
	txt("A S H    L A K E",start+44,44,17,DARK,true)
	txt("FOURFOLD",start-5,122,74,DARK,true)
	var menu=[["fight","FIGHT","VS CPU"],["team","FORMAT","%d V %d"%[g.teams,g.teams]],["lab","TRAINING",""],["watch","WATCH DUEL","JUMP IN"],["online","PLAY WITH FRIENDS",""],["settings","TOUCH GUIDE",""],["guide","STYLE BOOK","17 SHEETS"]]
	for i in range(menu.size()):
		var y=153+i*74
		var col=Color.WHITE if i==0 else DARK
		buttons.append([Rect2(start,y,392,66),menu[i][0]])
		rect(start,y,392,66,DARK if i==0 else Color("ffffff86"))
		if i==0: rect(start,y,6,66,RED)
		txt(menu[i][1],start+20,y+43,25,col,true)
		txt(menu[i][2],start+274,y+41,17,col,true)

func mobile_help(g):
	txt("TOUCH GUIDE",100,96,45,PAPER,true)
	var strips=[["MOVE  /  AIM","Drag on the left to move. Down crouches.","Tap the crosshair to switch targets or toggle facing."],["ATTACK","Tap Light or Heavy. Hold down for low attacks.","Hold up for a feint or throw."],["PURSUIT","Move toward the rival and slide Dash to Light.","Keep holding Light to carry the combo into the air."],["ELEMENTS","Tap for the main art. Swipe up for the alternate.","Use the stick up or down for four more per element."],["DEFEND","Hold Guard to block. Tap just before impact to parry.","Tap Break during a hit to spend 45 chi and escape."],["CHARGE","Swipe Fire or Earth up and hold with the stick neutral.","Release to cast. Pause clears held inputs."]]
	for i in range(6):
		var x=100+(i%2)*560
		var y=160+int(i/2)*148
		txt(strips[i][0],x,y,22,JADE,true)
		txt(strips[i][1],x,y+36,19,PAPER)
		txt(strips[i][2],x,y+65,19,PAPER)
	button("rumble","FEEDBACK    "+("ON" if g.controls.rumble else "OFF"),100,574,310,66)
	button("shake","SHAKE    "+("ON" if g.controls.shake else "OFF"),430,574,310,66)
	button("back","BACK",810,574,300,66)

func settings():
	var c=game.controls
	txt("CONTROLS",65,78,44,PAPER,true)
	button("profile","PROFILE  "+str(c.profile),567,41,164)
	button("device","GAMEPAD" if controller else "KEYBOARD",744,41,176)
	button("default","DEFAULTS",934,41,151)
	button("back","BACK",1098,41,115)
	var map=c.pad if controller else c.keys
	var list=map.keys().slice(page*16,page*16+16)
	for i in range(list.size()):
		var x=66+int(i/8)*392
		var y=120+(i%8)*56
		var a=list[i]
		button("bind/"+a,a.to_upper(),x,y,372)
		txt(c.label(a,controller),x+185,y+29,17,JADE if buttons.size()-1!=focus else DARK,true)
	if map.size()>16: button("page","NEXT PAGE    %d / 2"%(page+1),66,585,372)
	var lines=[["dead","DEADZONE     %.2f"%c.dead],["curve","AXIS CURVE    %.2f"%c.curve],["rumble","RUMBLE      "+("ON" if c.rumble else "OFF")],["shake","SHAKE        "+("ON" if c.shake else "OFF")],["stick","MOVE STICK     "+("L" if c.move_stick==0 else "R")],["invert","INVERT Y     "+("ON" if c.invert_y else "OFF")]]
	for i in range(lines.size()): button(lines[i][0],lines[i][1],860,120+56*i,350)
	txt("Charge Blast or Boulder by holding.",861,502,17,MID)
	txt("Release to cast. Bending and arts",861,531,17,MID)
	txt("use a modifier + a face button.",861,560,17,MID)
	txt(c.message if c.message!="" else "Choose an action to rebind it. Changes save automatically.",66,679,19,GOLD,true)

func timeline(f,s):
	var g=game
	var c=g.controls
	var d=s.DATA.get(f.move,[])
	var showing="HOLD" if g.held_frame else ("1×" if g.slow==1 else "1/%d×"%g.slow)
	var cue="HITSTOP" if f.freeze>0 else f.state.to_upper()
	if not d.is_empty() and f.freeze==0:
		cue="STARTUP" if f.frame<d[0] else ("ACTIVE" if f.frame<=d[1] else "RECOVERY")
	if f.move=="flurry" and f.frame in [5,6,7,8] and f.freeze==0: cue="BETWEEN HITS"
	rect(956,636,288,72,GLASS)
	txt(c.label("speed",false)+" SPEED     "+c.label("freeze",false)+" HOLD     "+c.label("step",false)+" STEP",970,663,14,PAPER,true)
	txt(showing+"    /    "+cue,970,692,16,JADE if g.held_frame else GOLD,true)
	if d.is_empty() or (g.slow==1 and not g.held_frame): return
	rect(357,119,566,64,GLASS)
	txt(f.move.to_upper()+"   /   %02d OF %02d"%[f.frame,d[2]],372,142,15,PAPER,true)
	txt("CANCEL  "+("OPEN" if f.contact and f.frame>=d[3] and f.freeze==0 else "CLOSED"),765,142,14,GOLD,true)
	var width=536.0/d[2]
	for i in range(d[2]):
		var tone=GOLD if i<d[0]-1 else (RED if i<d[1] else JADE)
		if f.move=="flurry" and i in [4,5,6,7]: tone=GOLD
		rect(372+i*width,154,width-2,12,Color(tone,1.0 if i<f.frame else 0.32))
	rect(372+(f.frame-1)*width,151,width-2,18,PAPER)

func cue(f,j):
	if f.reversal>0: return "FREE BREAK" if j==0 else "BREAK AVAILABLE"
	if f.weave>0: return "WEAVE   +18 GUARD"
	if f.stale>0:
		var move={"rush":"DASH","jab":"LIGHT"}.get(f.pattern,f.pattern.to_upper())
		if j==1: return "GUARD NEXT   /   "+move
		return ("READ   /   " if f.stale>1 else "REPEAT   /   ")+move
	return ""

func combat():
	var g=game
	var s=g.sim
	var c=g.controls
	var f=s.fighters[g.me]
	var b=s.fighters[g.target]
	var cam=g.world
	for j in range(2):
		var u=f if j==0 else b
		var x=48+j*664
		var ink=u.side==0
		var col=Color("121622") if ink else Color("ea2b1c")
		var label=("INK" if ink else "EMBER")+"    /    "+("YOU" if j==0 else ("DUMMY" if s.training else "RIVAL"))
		if g.net.live: label=("INK" if ink else "EMBER")+"    /    "+g.net.labels.get(u.id,"CPU").to_upper()+"   ·   "+str(g.net.wins[u.side])
		var align=HORIZONTAL_ALIGNMENT_LEFT if j==0 else HORIZONTAL_ALIGNMENT_RIGHT
		txt(label,x,43,21,DARK,true,align,520)
		txt("%d"%u.hp,x,43,19,DARK,true,2-align,520)
		rect(x-2,51,524,17,Color("fffaf0dc"))
		rect(x,53,520,13,Color("a4a2a2"))
		var hp=520*u.hp/1000.0
		rect(x+(520-hp)*j,53,hp,13,col)
		for k in range(1,10): rect(x+k*52,53,1,13,Color("ffffff5a"))
		rect(x,74,520,6,Color("34364488"))
		var chi=308*u.chi/100.0
		var guard=206*u.guard/100.0
		rect(x+(520-chi)*j,74,chi,6,Color("ffce67"))
		rect(x+(520-guard)*(1-j),74,guard,6,Color.WHITE)
		var line=cue(u,j)
		if line!="":
			var edge=x+j*284
			rect(edge,86,236,27,GLASS)
			center(line,edge+118,105,15,JADE if u.weave>0 or u.reversal>0 else GOLD)
	draw_colored_polygon([Vector2(578,0),Vector2(702,0),Vector2(687,83),Vector2(640,94),Vector2(593,83)],Color("131623f5"))
	center("∞" if s.training else str(ceili(s.time_left/60.0)),640,55,42,Color.WHITE)
	center("TRAINING" if s.training else "%d V %d"%[s.size,s.size],640,76,12,GOLD)
	for u in s.fighters:
		if u.id==g.me or u.hp<=0: continue
		var p=u.p+Vector2.DOWN*2.14
		var point=cam.screen(p)
		if u.id==g.target and g.locked and s.size>1:
			draw_colored_polygon([point+Vector2(-8,-9),point+Vector2(8,-9),point+Vector2(0,2)],GOLD)
		if s.size>1:
			rect(point.x-32,point.y-20,64,5,DARK)
			rect(point.x-32,point.y-20,64*u.hp/1000.0,5,JADE if u.side==0 else RED)
	if s.training:
		for item in g.stars:
			var p=cam.screen(item[0])
			center(str(item[1]),p.x+43,p.y-60-(0.7-item[2])*100,25,DARK)
	if b.chain>0 and f.combo>1:
		rect(47,138,4,71,Color("da271c"))
		txt("%d HIT"%f.combo,63,181,49,DARK,true)
		txt("%d DAMAGE"%f.damage,66,208,16,DARK,true)
	if s.training:
		rect(945,119,300,212,GLASS)
		txt("LAB    /    "+g.names[g.dummy].to_upper(),961,156,18,JADE,true)
		txt(f.state+"   ·   F"+str(f.frame),961,186,16)
		var data=s.DATA.get(f.last,[])
		if not data.is_empty(): txt("%s   %d–%d / %df   −%d"%[f.last.to_upper(),data[0],data[1],data[2],f.last_damage],961,212,15,GOLD,true)
		var actions=["dummy","reset","boxes","infinite","record","play"]
		var titles=["AI","Reset","Hitboxes","Chi "+("∞" if s.endless else "finite"),"Rec "+str(g.tape.size()),"Playback"]
		for i in range(6):
			txt(c.label(actions[i],c.using_pad)+"   "+titles[i],961+(i%2)*137,246+int(i/2)*32,15,RED if i==4 and g.recording else PAPER,true)
	for i in range(38):
		rect(0,606+i*3,1280,3,Color(0.031,0.04,0.07,0.88*smoothstep(0,31,i)))
	for i in range(4):
		var x=346+i*153
		var row=1 if c.direction()==1 else (2 if c.direction()==-1 else 0)
		var a=ELEMENTS[i]
		var selected=f.move in [s.SKILLS[i+row*8],s.SKILLS[4+i+row*8]]
		if selected: rect(x-6,640,146,2,TINT[i])
		icon(i,Vector2(x+10,668),14,TINT[i])
		txt(c.label(a,c.using_pad)+"   "+c.label(s.SKILLS[i+4],c.using_pad),x+32,668,16,TINT[i],true)
		txt(s.TITLES[i+row*8],x+32,686,14,Color.WHITE,true)
		txt(s.TITLES[4+i+row*8],x+32,704,13,Color("d9d9df"))
	txt("CHI   %03d      GUARD   %03d"%[f.chi,f.guard],48,671,16,Color.WHITE,true)
	txt("FREE BREAK   "+c.label("escape",c.using_pad) if f.reversal>0 else "BREAK   "+(c.label("escape",c.using_pad) if f.escape==0 else "%.1fs"%(f.escape/60.0)),48,695,14,JADE if f.reversal>0 else GOLD,true)
	if s.training: timeline(f,s)
	else:
		txt("FOCUS   "+("ON" if g.locked else "OFF")+"    /    "+c.label("lock",c.using_pad),1004,671,16,Color.WHITE,true)
		txt("ESC   MENU     ·     "+c.label("guard",c.using_pad)+"   GUARD",1004,695,14,GOLD,true)
	if g.practice.lesson>=0:
		g.practice.draw(self,387,544,506)
	elif f.counter>0:
		rect(460,560,360,34,GLASS)
		center(c.label("light",c.using_pad)+"   /   PARRY COUNTER",640,583,17,GOLD)
	elif s.training and f.state in ["Idle","Move"] and s.tick<300 and f.last=="":
		rect(392,558,496,34,GLASS)
		center("PAUSE   /   GUIDED DRILLS" if c.using_pad else c.label("coach",false)+"    /    GUIDED DRILLS",640,581,17,PAPER)
	elif g.charging!="":
		center(g.charging.to_upper(),640,585,18)
		rect(560,589,160*g.held/42.0,6,GOLD)
	elif f.zone!="": center(f.zone.to_upper()+"    /    −10 CHI",640,581,18,GOLD)
	if f.burn>0: txt("BURN",53,134,17,RED,true)

