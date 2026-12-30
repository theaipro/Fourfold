extends RefCounted
# Teaching uses real player commands, damage and parry events.
var game
var lesson=-1
var elapsed=0
var passed=0
var peak=0.0
var fell=false
var old_dummy=0
var old_endless=true

func _init(g): game=g

func toggle():
	if lesson>=0:
		stop()
		return
	old_dummy=game.dummy
	old_endless=game.sim.endless
	game.recording=false
	game.held_frame=false
	game.slow=1
	game.dummy=0
	game.boxes=false
	lesson=0
	reset_stage()

func stop():
	if lesson<0: return
	lesson=-1
	game.dummy=old_dummy
	game.sim.endless=old_endless

func reset_stage():
	var sim=game.sim
	sim.reset(1,true)
	sim.endless=true
	elapsed=0
	passed=0
	peak=0
	fell=false
	game.pending=""
	game.charging=""
	game.stars.clear()
	if game.touch!=null:
		game.touch.release_all()
		game.touch.lab_open=false
	if game.world!=null:
		game.world.players.clear()
		game.world.effects.clear()
		game.world.lift=0.0
	if lesson==3:
		sim.fighters[0].p.x=-0.7
		sim.fighters[1].p.x=0.7
		sim.fighters[0].guard=40

func rival():
	if lesson==2 and passed==0:
		return {"a":"dash" if elapsed==74 else "","m":Vector2.LEFT if elapsed==74 else Vector2.ZERO}
	return {}

func observe():
	if lesson<0: return
	var sim=game.sim
	var f=sim.fighters[0]
	var foe=sim.fighters[1]
	elapsed+=1
	if passed>0:
		passed-=1
		if passed==0:
			if lesson==3: stop()
			else:
				lesson+=1
				reset_stage()
		return
	peak=maxf(peak,f.p.y)
	fell=fell or f.diving
	var done=false
	match lesson:
		0,1:
			if peak>0.25 and f.p.y<=sim.ground(f.p)+0.01:
				done=peak<1.65 and not fell if lesson==0 else fell and peak>1.8
				peak=0.0
				fell=false
		2:
			done=foe.contact and f.hp==1000 and f.guard<100 or f.counter>0
		3:
			done=f.weave>0 and foe.struck=="air" and f.pattern=="earth"
	if done:
		passed=52
		game.feedback()
	elif (lesson==2 and elapsed>=124) or (lesson==3 and elapsed>=270) or (lesson<2 and elapsed>=600):
		reset_stage()

func message():
	if passed>0: return ["Clean hop","Fast landing","Rush stopped","Guard restored   +18"][lesson]
	match lesson:
		0: return "Tap Jump, then release early"
		1: return "Hold Jump, then press down at the top"
		2:
			if elapsed<52: return "Block the incoming dash"
			return "Hold Guard now" if elapsed<84 else "Try again"
		3: return "Earth, then Air on contact" if game.sim.fighters[0].move!="earth" else "Air now"
	return ""

func draw(h,left,y,w):
	var fill=Color("111c2aeb")
	var c=h.JADE if passed>0 else h.GOLD
	h.rect(left,y,w,50,fill)
	h.rect(left,y,5,50,c)
	h.txt("%02d / 04"%(lesson+1),left+16,y+32,17,c,true)
	h.txt(message(),left+102,y+32,18,h.PAPER,true)
	if lesson==2 and passed==0:
		h.rect(left,y+48,w*minf(elapsed/81.0,1),3,c)

