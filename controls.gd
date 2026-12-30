extends RefCounted
const KEYS={"up":KEY_W,"down":KEY_S,"left":KEY_A,"right":KEY_D,"light":-1,"heavy":-2,"jump":KEY_SPACE,"dash":KEY_SHIFT,"guard":KEY_CTRL,"escape":KEY_C,"lock":KEY_TAB,"cycle":-3,"fire":KEY_Q,"water":KEY_E,"air":KEY_R,"earth":KEY_F,"blast":KEY_1,"ward":KEY_2,"vortex":KEY_3,"boulder":KEY_4,"reset":KEY_T,"dummy":KEY_G,"record":KEY_V,"play":KEY_B,"infinite":KEY_I,"boxes":KEY_H,"speed":KEY_J,"freeze":KEY_K,"step":KEY_L,"coach":KEY_Y}
const PAD={"light":2,"heavy":3,"jump":0,"dash":1,"guard":20,"escape":10,"lock":8,"cycle":7,"bend":21,"art":9,"reset":11,"dummy":12,"record":13,"play":14,"infinite":4,"boxes":15}
const PS=["×","○","□","△","SHARE","HOME","OPTIONS","L3","R3","L1","R1","↑","↓","←","→","PAD","16","17","18","19","L2","R2"]
const XB=["A","B","X","Y","VIEW","HOME","MENU","LS","RS","LB","RB","↑","↓","←","→","MISC","16","17","18","19","LT","RT"]
const BASE=["light","heavy","jump","dash"]
const ELEMENT=["fire","earth","water","air"]
const ART=["blast","boulder","ward","vortex"]
var keys=KEYS.duplicate()
var pad=PAD.duplicate()
var device=-1
var using_pad=false
var sony=false
var dead=0.18
var curve=1.25
var rumble=true
var shake=true
var profile=1
var pending=""
var message=""
var charging=""
var held=0
var down={}
var move_stick=0
var invert_x=false
var invert_y=false

func refresh(id=-1):
	var ids=Input.get_connected_joypads()
	device=id if id in ids else (-1 if ids.is_empty() else ids[0])
	var name=Input.get_joy_name(device).to_lower() if device>=0 else ""
	sony="ps4" in name or "ps5" in name or "dualsense" in name or "dualshock" in name or "playstation" in name or "wireless controller" in name
	if device<0: using_pad=false

func save():
	var cfg=ConfigFile.new()
	for k in ["keys","pad","dead","curve","rumble","shake","move_stick","invert_x","invert_y"]:
		cfg.set_value("input",k,get(k))
	cfg.save("user://profile%d.cfg"%profile)
	var active=ConfigFile.new()
	active.set_value("ui","profile",profile)
	active.save("user://active.cfg")

func load_profile(n=0):
	var cfg=ConfigFile.new()
	if n==0:
		cfg.load("user://active.cfg")
		n=cfg.get_value("ui","profile",1)
	profile=n
	reset()
	cfg=ConfigFile.new()
	if cfg.load("user://profile%d.cfg"%profile)==OK:
		for k in ["keys","pad","dead","curve","rumble","shake","move_stick","invert_x","invert_y"]:
			set(k,cfg.get_value("input",k,get(k)))
	# Older profiles may already use one of the new training keys.
	for action_name in KEYS:
		if not keys.has(action_name) and not keys.values().has(KEYS[action_name]):
			keys[action_name]=KEYS[action_name]
	refresh()

func reset():
	keys=KEYS.duplicate()
	pad=PAD.duplicate()
	dead=0.18
	curve=1.25
	rumble=true
	shake=true
	move_stick=0
	invert_x=false
	invert_y=false

func label(a,controller):
	if controller:
		var i=ELEMENT.find(a)
		if i>=0: return label("bend",true)+"+"+label(BASE[i],true)
		i=ART.find(a)
		if i>=0: return label("art",true)+"+"+label(BASE[i],true)
		if not pad.has(a): return "STICK"
		return (PS if sony else XB)[pad[a]]
	if not keys.has(a): return "—"
	var k=keys[a]
	if k<0: return ["","LMB","RMB","MMB","MW↑","MW↓","M4","M5","M6","M7"][-k]
	return OS.get_keycode_string(k).to_upper()

func code(e):
	if e is InputEventKey: return e.physical_keycode
	if e is InputEventMouseButton: return -e.button_index
	if e is InputEventJoypadButton: return e.button_index
	if e is InputEventJoypadMotion and e.axis>=4 and pow(maxf(0,e.axis_value),curve)>0.42: return e.axis+16
	return -999

func bind(action,e,controller):
	var map=pad if controller else keys
	var k=code(e)
	if k==-999 or k==KEY_ESCAPE or (controller and (k<0 or k>21 or k==6)): return false
	if not controller and k in [-4,-5] and action in ["guard","up","down","left","right"]: return false
	var old=map.find_key(k)
	if old!=null and old!=action:
		message="Conflict with %s. Choose a different input."%old.to_upper()
		return false
	map[action]=k
	save()
	message="Saved to profile %d"%profile
	return true

func active(a):
	var k=keys.get(a,0)
	if k>0 and Input.is_physical_key_pressed(k): return true
	if k<0 and Input.is_mouse_button_pressed(-k): return true
	if device<0 or not pad.has(a): return false
	var b=pad[a]
	if b>=20: return pow(maxf(0,Input.get_joy_axis(device,b-16)),curve)>0.42
	return Input.is_joy_button_pressed(device,b)

func action(e):
	var joy=e is InputEventJoypadButton or e is InputEventJoypadMotion
	var k=code(e)
	if k==-999: return ""
	if joy:
		if device!=e.device: refresh(e.device)
		using_pad=true
	else: using_pad=false
	var a=(pad if joy else keys).find_key(k)
	if a==null: return ""
	if joy and a in BASE:
		if active("bend"): return ELEMENT[BASE.find(a)]
		if active("art"): return ART[BASE.find(a)]
	return a

func stick(axis):
	if device<0: return Vector2.ZERO
	var v=Vector2(Input.get_joy_axis(device,axis),Input.get_joy_axis(device,axis+1))
	if v.length()<dead: return Vector2.ZERO
	using_pad=true
	return v.normalized()*pow(clampf((v.length()-dead)/(1-dead),0,1),curve)

func movement():
	var v=Vector2(int(active("right"))-int(active("left")),int(active("down"))-int(active("up")))+stick(move_stick)
	return Vector2(clampf(v.x,-1,1),0)

func direction():
	var axis=stick(move_stick).y*(-1 if invert_y else 1)
	if active("down") or axis>0.5: return 1
	if active("up") or axis< -0.5: return -1
	return 0

func buzz(scale):
	if rumble and device>=0 and Input.has_joy_vibration(device):
		Input.start_joy_vibration(device,scale,scale*0.62,0.115)

