extends SceneTree
# Offline matchup probe. Both sides can use their whole melee kit and
# one element. The quicker policy watches for defensive and escape cues.
const Sim=preload("res://sim.gd")
const ARTS={
	"fire":["fire","blast","jet","palm"],
	"water":["water","ice","ride","undertow"],
	"air":["air","shear","vortex","push"],
	"earth":["earth","boulder","brace","quarry"]
}
var phase_bias=0
var errors=0
var s=Sim.new()
func policy(f,key,quick):
	var other=s.fighters[f.id^1]
	var distance=absf(other.p.x-f.p.x)
	var x=signf(other.p.x-f.p.x)
	var period=17 if quick else 25
	var clock=s.tick+(f.id^phase_bias)*7
	var phase=int(clock/period)
	var moves=ARTS[key]
	var m=Vector2.RIGHT*x if distance>1.18 else Vector2.ZERO
	var guard=quick and distance<3 and clock%130<16
	var a=""
	if clock%period==0 and not guard:
		if distance>4: a=moves[1] if phase%2==0 else "dash"
		elif distance>2: a=moves[2] if phase%2==0 else moves[0]
		else: a=[moves[0],"low","light",moves[3],"heavy","throw"][phase%6]
	if quick and f.contact and f.queue=="":
		if f.move=="jab": a=moves[0]
		elif f.move==moves[0]: a="light"
	if quick and f.reversal>0: a="escape"
	return {"a":a,"m":m,"g":guard,"low":guard and other.move in s.LOW,"target":other.id,"follow":true}

func _initialize():
	var wins={}
	var cases=0
	for key in ARTS: wins[key]=0
	for bias in [0,1]:
		phase_bias=bias
		for left in ARTS:
			for right in ARTS:
				for quick in [[true,true],[false,true],[true,false]]:
					s.reset(1,false)
					var peak=0
					var count=0
					for t in 1800:
						var a=s.fighters[0]
						var b=s.fighters[1]
						s.step({0:policy(a,left,quick[0]),1:policy(b,right,quick[1])})
						for f in s.fighters:
							peak=maxi(peak,f.damage)
							count=maxi(count,f.received)
							if not f.p.is_finite() or f.chi<0 or f.hp<0 or f.received>7: errors+=1
						if s.winner>=0: break
					if s.winner==0: wins[left]+=1
					if s.winner==1: wins[right]+=1
					print("offset=",phase_bias," ",left,"/",right," quick=",quick," hp=",s.fighters[0].hp,"/",s.fighters[1].hp," longest=",count," peak=",peak," winner=",s.winner)
					cases+=1
	print("Matchup probes ",cases," completed wins ",wins," failures ",errors)
	quit(errors)
