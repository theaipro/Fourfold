extends SceneTree
var g
var t=0
var last=0
var times=[]
func _initialize():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
func key(code,down):
	var e=InputEventKey.new()
	e.pressed=down
	e.keycode=code
	e.physical_keycode=code
	Input.parse_input_event(e)
func snap(label):
	await RenderingServer.frame_post_draw
	print("CAPTURE ",label," ",root.get_texture().get_image().save_png("docs/"+("Before-" if "--baseline" in g.args else "After-")+label+".png"))
func _process(_dt):
	t+=1
	var now=Time.get_ticks_usec()
	if t>15: times.append(now-last)
	last=now
	if t==4: g.hud.choose("online")
	if t==9: snap("Rooms")
	if t==12: g.hud.choose("lab")
	if t==18: key(KEY_D,true)
	if t==26: key(KEY_SPACE,true)
	if t==29: key(KEY_SPACE,false)
	if t==34: key(KEY_D,false)
	if t==42:
		print("GAME position ",g.sim.fighters[0].p)
		snap("Hop")
	if t==47: key(KEY_S,true)
	if t==54: key(KEY_S,false)
	if t==59: key(KEY_A,true)
	if t==62: key(KEY_SHIFT,true)
	if t==64: key(KEY_SHIFT,false)
	if t==69: key(KEY_SPACE,true)
	if t==73: key(KEY_A,false)
	if t==77: key(KEY_SPACE,false)
	if t==84: snap("Lab")
	if t==93: key(KEY_E,true)
	if t==95: key(KEY_E,false)
	if t==115:
		times.sort()
		print("FRAME micros median=",times[50]," p95=",times[94])
		quit()
	return false
