extends RefCounted

const INK=Color("111b29")
const TEXT=Color("37444c")
const PALE=Color("f8f0dc")
const MUTED=Color("766e61")
const RULE=Color("c8baa1")
const RED=Color("ae3822")
const GREEN=Color("006d68")
const WHITE=Color("fff5df")
const TITLES=["Fourfold","Silhouette & construction","Six ways to read the fight","Distance is a decision","One kick, five beats","Defense changes the next move","Fire","Water","Air","Earth","The five-hit exchange","Ash Lake","Elemental effects & sound","Interface & typography","Controls & practice","Research & direction","Pursuit in five hits"]
const TAGS=["ART DIRECTION","CHARACTER","MARTIAL ARTS","FOOTWORK","KEY POSES","COUNTERPLAY","ELEMENT  01","ELEMENT  02","ELEMENT  03","ELEMENT  04","COMBAT TIMING","LANDSCAPE","EFFECTS & SOUND","HUD SYSTEM","INPUT","REFERENCE NOTES","FANTASY COMBAT"]
const SUB=["","Ink leads with a long reach. Ember keeps a tighter guard. White wraps and bright eyes trace each change of direction.","Each drawing isolates one movement principle. The same fighter can borrow different ideas as the range changes.","Closing the gap changes which attacks can reach and which defenses are worth the risk.","The pivot and chamber tell the defender what is coming. A missed kick still has to come home.","Practice each exchange with the same opening. Change the reply, then watch who can act first.","Northern Shaolin influence   /   Project through the attacking limb. Keep the brightest edge at release.","Tai chi influence   /   Yield, collect and return. Let the trailing edge carry the motion past the hand.","Baguazhang influence   /   Arc around the opponent. In a side view, use height and a change of sides.","Hung Ga influence   /   Plant, compress and lift. Give a heavy commitment a visible recovery.","A worked example from the simulation. The defender is within range and does not spend an escape.","Set the fight against a quiet band of mist. Keep the brightest landmarks away from the contact line.","Use shape, timing and sound together. An attack must remain legible with color or audio disabled.","Keep the upper band for the match, the middle for silhouettes and the lower band for the player.","Default inputs are shown here. The Controls menu saves changes to one of three local profiles.","What informed the drawings, which decisions belong to the game and what to check in motion.","Dash toward your rival and hold Light after the launch. The first contact starts a 30 chi route. Timings include hitstop."]
const KEYS=["Q","E","R","F","1","2","3","4"]
const DESC=[
	["Drive down into knockdown.","Escape before the heel lands."],
	["Draw a rival into jab range.","Break the line with cover."],
	["Rise to extend a launch.","Save your escape for the climb."],
	["Launch and raise stone behind.","Jump clear of the fault."],
	["Release a burning projectile.","Parry to send it back."],
	["Heal allies within four units.","Pressure the nine-frame start."],
	["Push both sides. Return shots.","Wait beyond the outer edge."],
	["Throw stone through cover.","Interrupt with a heavy attack."],
	["Burst into close range.","Block and take the next turn."],
	["Sweep low from a distance.","Crouch guard or jump."],
	["Pass through the opponent.","Punish the landing."],
	["Absorb one light strike.","Break it with a heavy."],
	["Sustain a burning lane.","Retreat before ignition."],
	["Send a narrow, stunning shot.","Jump the release."],
	["Fire a quick pressure wave.","Guard before the ninth frame."],
	["Raise a temporary barrier.","Crack it with a heavy."],
	["Continue pressure with a palm.","Time a parry on contact."],
	["Slide beneath a high guard.","Hold a low block."],
	["Send the rival across the stage.","Block to reduce displacement."],
	["Commit to a guard break.","Step away during the windup."],
	["Clear space on either side.","Bait the short radius."],
	["Open a shot-reflection window.","Wait, then approach on foot."],
	["Disperse incoming shots.","Wait for the gust to pass."],
	["Carry a low strike forward.","Jump or crouch guard."]
]
var w
var rig
var sim
var body=SystemFont.new()
var heavy=SystemFont.new()
var serif=SystemFont.new()
var mono=SystemFont.new()
func _init(canvas):
	w=canvas
	rig=canvas.rig
	sim=canvas.sim
	body.font_names=["Segoe UI","Arial"]
	heavy.font_names=["Bahnschrift","Arial"]
	heavy.font_weight=800
	mono.font_names=["Consolas","Courier New"]
	serif.font_names=["Georgia","Cambria"]
	serif.font_italic=true

func rect(x,y,s,h,c): w.draw_rect(Rect2(x,y,s,h),c)
func line(x,y,b,v,c=RULE,width=1): w.draw_line(Vector2(x,y),Vector2(b,v),c,width,true)
func label(s,x,y,n=17,c=INK,style=0,limit=0):
	var font=[body,heavy,serif,mono][style]
	if limit>0:
		while n>11 and font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>limit: n-=1
	w.draw_string(font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func note(s,x,y,width=340,n=17,color=TEXT):
	for row in s.split("|"):
		label(row,x,y,n,color,0,width)
		y+=n+7

func person(x,y,s,a,side=0,face=1,t=1.0,prep=0.0):
	rig.figure(Vector2(x,y),s,side,a,t,0.52,face,1.0,prep)

func paint(i):
	if i==0:
		rect(0,0,1280,95,INK)
		label("F O U R F O L D     /     S T U D I O    N O T E S",54,57,19,WHITE,3)
		label("01   /   17",1102,57,17,WHITE,3)
		rect(44,126,502,194,Color("fff0cfe8"))
		rect(44,126,6,194,RED)
		label("Fourfold",65,246,107,INK,2)
		label("MARTIAL ARTS    ×    ELEMENTAL DUELS",70,296,22,RED,1)
		person(646,549,1.41,"kick")
		person(971,549,1.59,"parry",1,-1)
		rect(0,580,1280,140,INK)
		label("02   FORM        03   FIGHTING        07   ELEMENTS        12   WORLD        14   INTERFACE        17   PURSUIT",60,627,17,WHITE,3)
		label("2D DESIGN ATLAS      /      17 ILLUSTRATED SHEETS      /      GODOT 4.8",60,682,15,Color("ddad77"),3)
		return
	rect(0,0,1280,720,PALE)
	rect(48,37,18,18,RED)
	label("FOURFOLD    /    "+TAGS[i],82,52,16,INK,3)
	label("%02d    /    17"%(i+1),1104,52,16,RED,3)
	line(48,69,1232,69,INK,1.4)
	label(TITLES[i],48,126,48,INK,2)
	label(SUB[i],49,163,18,TEXT,0,1170)
	if i==1: construction()
	elif i==2: studies()
	elif i==3: distance()
	elif i==4: kick()
	elif i==5: defense()
	elif i<10: element(i-6)
	elif i==10: route()
	elif i==11: landscape()
	elif i==12: materials()
	elif i==13: interface_sheet()
	elif i==14: practice()
	elif i==15: sources()
	elif i==16: pursuit()
	line(48,664,1232,664,INK)
	label("ART & COMBAT    /    2D    +    60 HZ",49,693,14,MUTED,3)
	label("VERMILION PASS      •      FOURFOLD",920,693,14,MUTED,3)

func pursuit():
	var shots=[["rush",7,"Launch","07"],["chase",8,"Cross behind","20"],["flurry",4,"First strike","29"],["flurry",9,"Second strike","35"],["meteor",12,"Drive down","49"]]
	var home=preload("res://motion.gd").stance(0,0)
	for i in range(5):
		var x=49+i*239
		var item=shots[i]
		var q=preload("res://motion.gd").attack(item[0],item[1],sim.DATA[item[0]],home,home)
		var face=1 if i==0 else -1
		label("TICK  "+item[3],x,217,16,RED,3)
		line(x,230,x+222,230,RULE)
		var foot=Vector2(x+111-33*face,421)
		var victim=Vector2(foot.x+face*92,419 if i<4 else 448)
		person(victim.x,victim.y,0.75,"snap" if i!=4 else "sent",1,-face)
		rig.draw_pose(foot,0.78,0,q,item[0],0.2,face)
		label(item[2],x,455,21,INK,1)
	line(49,478,1230,478,RULE)
	label("Start the pursuit",49,521,24,INK,1)
	note("Hold toward the opponent and tap Dash.|Hold Light as the uppercut lands. Keep|holding to finish or release to branch.",49,553,358,17)
	label("Change the finish",447,521,24,INK,1)
	note("After the flying kick, choose Heavy to|skip the flurry. Press an elemental key|on contact to weave in a technique.",447,553,360,17)
	label("Reverse the pressure",843,521,24,INK,1)
	note("Parry a strike, then tap Light for a free|pursuit. Spend 45 chi on Escape to blink|out of a combo when the path is clear.",843,553,382,17)

func construction():
	for y in [231,270,360,460,610]: line(48,y,673,y,RULE)
	person(347,608,2.14,"ready")
	line(387,256,534,216,RED,1.4)
	label("EYE LINE",540,221,15,RED,3)
	line(463,322,540,287,RED,1.4)
	label("WRIST",546,288,15,RED,3)
	line(335,441,501,468,RED,1.4)
	label("HIP PIVOT",513,473,15,RED,3)
	line(232,599,159,560,RED,1.4)
	label("SUPPORT",66,556,15,RED,3)
	label("LOCAL DRAWING UNITS   /   96 PER WORLD UNIT",49,641,14,MUTED,3)
	person(830,373,0.93,"guard")
	person(1110,373,0.93,"wind",1,-1)
	label("01    INK",732,402,17,GREEN,1)
	label("02    EMBER",1000,402,17,RED,1)
	note("The head stays round through the turn. A darker red|or cooler grey separates the far limbs. The lead ankle|carries a white band to make the kick easy to follow.",731,445,485)
	var colors=[Color("090b12"),Color("303545"),Color("f52316"),Color("b3181a"),Color("fffdfa")]
	for j in range(5):
		rect(731+j*101,535,88,47,colors[j])
		label("#"+colors[j].to_html(false).to_upper(),731+j*101,608,15,INK,3)
	label("INK          FAR ARM     EMBER       FAR ARM     EYE",730,638,14,MUTED,3)

func studies():
	var data=[
	["Boxing","jab","Measure the gap with a quick lead.","Watch the return to guard."],
	["Karate","cross","Read the change from stillness to entry.","Show a clear stop after extension."],
	["Taekwondo","chamber","The lifted knee delays the final line.","The opponent reads the chamber."],
	["Muay Thai","kick","Draw the hip traveling with the kick.","Rebalance before the next step."],
	["Judo","throw","The other body must lose its base.","Show the tilt before the fall."],
	["Tai chi","turn","Move weight away from the pressure.","Return along a different arc."]]
	for j in range(6):
		var x=48+j%3*402
		var y=189+int(j/3)*231
		var a=data[j]
		line(x,y,x+376,y)
		label("0"+str(j+1),x,y+28,15,RED,3)
		label(a[0],x+39,y+30,23,INK,1)
		person(x+177,y+150,0.55,a[1])
		if j==4: person(x+256,y+142,0.61,"hurt",1,-1)
		note(a[2]+"|"+a[3],x,y+179,370,16)

func distance():
	var a=[
	["Outside","ready","ready",287,"A shot can reach. A jab cannot.","Step in behind a threat or wait."],
	["Kicking range","kick","guard",177,"The lead foot enters first.","Bait a miss. Close on recovery."],
	["Hand range","cross","parry",120,"A parry can interrupt a string.","Vary the beat with a feint."],
	["Inside","throw","hurt",72,"A guard alone loses to a throw.","Back away before contact."]]
	for j in range(4):
		var x=49+int(j%2)*606
		var y=188+int(j/2)*230
		var r=a[j]
		var mid=x+286
		var d=r[3]
		line(x,y,x+575,y)
		label(r[0],x,y+30,23,INK,1)
		person(mid-d/2,y+158,0.72,r[1])
		person(mid+d/2,y+158,0.72,r[2],1,-1)
		line(mid-d/2,y+164,mid+d/2,y+164,RED,2)
		for a1 in [-1,1]: line(mid+a1*d/2,y+160,mid+a1*d/2,y+169,RED,2)
		label(r[4],x,y+195,16,TEXT,0,285)
		label(r[5],x+287,y+195,16,GREEN,1,285)

func kick():
	var frames=[1,5,9,15,28]
	var names=["Read","Chamber","Contact","Retract","Reset"]
	var tips=["Hold the line.","Lift the knee.","Drive from the hip.","Recover the foot.","Regain the base."]
	for j in range(5):
		var x=49+j*239
		var n=frames[j]
		label("F%02d"%n,x,218,18,RED,3)
		var home=rig.Motion.stance(0,0.4)
		var pose=rig.Motion.attack("kick",n,sim.DATA.kick,home,home)
		rig.draw_pose(Vector2(x+99,411),0.97,0,pose,"kick",n/60.0)
		line(x,414,x+219,414)
		label(names[j],x,452,23,INK,1)
		label(tips[j],x,481,17,TEXT)
	for j in range(28):
		var col=RED if j>=8 and j<11 else (GREEN if j>=12 else Color("9d907e"))
		rect(49+j*42,520,39,25,col)
		label(str(j+1),58+j*42,539,15,WHITE,3)
	label("F01–08   STARTUP",49,578,17,INK,1)
	label("F09–11   ACTIVE",385,578,17,RED,1)
	label("F13+   CONTACT CANCEL",708,578,17,GREEN,1)
	note("The third light attack reaches its active pose on frame 9. A clean hit adds four frozen ticks. A miss leaves recovery exposed.",49,628,1177,18)

func defense():
	var data=[
	["High line","jab","duck","Crouch under a jab, cross or high kick.","The same crouch exposes you to a heavy."],
	["Low line","sweep","guard_low","Hold down and guard against a sweep.","A standing guard leaves the base open."],
	["Timing","cross","parry","Tap guard as contact arrives. The first four","ticks parry melee. Holding becomes a block."],
	["Inside pressure","throw","guard","A close throw beats guard and parry.","Step out, jump or interrupt the entry."]]
	for j in range(4):
		var x=50+int(j%2)*603
		var y=190+int(j/2)*231
		var r=data[j]
		line(x,y,x+573,y)
		label(r[0],x,y+32,22,INK,1)
		person(x+182,y+150,0.69,r[1])
		person(x+(263 if j==3 else 291),y+150,0.69,r[2],1,-1)
		note(r[3]+"|"+r[4],x,y+181,560,16)

func element(id):
	var color=[RED,Color("086596"),GREEN,Color("865121")][id]
	var cols=["NEUTRAL","HOLD DOWN","HOLD UP"]
	for j in range(6):
		var n=id+j*4
		var x=49+int(j/2)*400
		var y=198+j%2*228
		var key=sim.SKILLS[n]
		var d=sim.DATA[key]
		if j%2==0: label(cols[int(j/2)],x,y-8,14,color,3)
		line(x,y,x+376,y,color,1.5)
		label(sim.TITLES[n],x,y+29,23,INK,1)
		var chord=["","S + ","W + "][int(j/2)]+KEYS[n%8]
		label(chord,x+305,y+27,17,color,3)
		var p=Vector2(x+135,y+140)
		w.art(key,p+Vector2(32,-49),1,0.35,0.59)
		person(p.x,p.y,0.46 if key in ["air","wind","wall","turn","boulder","fire","ice","shear"] else 0.52,key)
		label("F%02d–%02d    %02d CHI    %03d DMG"%[d[0],d[1],d[10],d[6]],x,y+162,15,color,3)
		note(DESC[n][0]+"|"+DESC[n][1],x,y+186,370,15)


func route():
	var moves=["jab","cross","earth","air","fire"]
	var beats=[5,16,30,44,57]
	var dmg=[35,36,52,31,60]
	var cost=[0,0,25,20,30]
	var notes=["Find contact","Confirm the hit","Lift the base","Follow upward","End the route"]
	for i in range(5):
		var x=48+i*239
		var y=415-[0,0,0,32,58][i]
		var a=moves[i]
		label("TICK  %02d"%beats[i],x,212,16,RED,3)
		if i>=2: w.art(a,Vector2(x+108,y-53),1,0.3,0.47)
		person(x+76,y,0.59,a)
		person(x+155,415-[0,0,6,46,81][i],0.56,"hurt",1,-1)
		line(x,417,x+219,417)
		label(a.to_upper(),x,451,22,INK,1)
		label(notes[i],x,478,17,TEXT)
		label("%02d DMG    %02d CHI"%[dmg[i],cost[i]],x,513,15,GREEN,3)
	rect(48,546,1184,96,INK)
	label("214 damage",73,608,35,WHITE,2)
	label("75 chi spent",323,608,35,WHITE,2)
	note("Light → Light → Earth → Air → Fire. Buffer each follow-up on contact.|Measured in a fixed setup, before burn and away from resource zones.",590,585,612,16,WHITE)

func landscape():
	w.draw_texture_rect_region(w.backdrop.texture,Rect2(49,189,1183,304),Rect2(0,195,1672,430))
	var data=[["01   DISTANCE","Keep the spires at the outer edges.|Let far ridges dissolve into the mist."],["02   SILHOUETTE","Use a clear band of pale mist behind|the fighters to separate the two poses."],["03   GROUND","Shadows stay on the lake as bodies|rise. Reflections fade with height."]]
	for i in range(3):
		label(data[i][0],49+400*i,533,18,RED,1)
		note(data[i][1],49+400*i,562,381,16)
	for j in range(6):
		var c=["efcc9e","db4b2b","dca981","a27d70","756363","263640"][j]
		rect(49+198*j,614,190,29,Color(c))
		label("#"+c.to_upper(),64+198*j,635,15,INK if j in [0,2] else WHITE,3)

func materials():
	var data=[["fire","Flame","A sharp wedge and a hot core.","Noise over a low, rough pulse."],["water","Stream","Overlap curved bands. Keep a tail.","A rippling, pitched wash."],["air","Draft","Open arcs with room between them.","A soft swell with a fast release."],["earth","Fracture","Uneven shards and angular faces.","A low impact with a rough tail."],["impact","Contact","A short ivory burst marks the hit.","A dry transient with a falling pitch."],["parry","Parry","An expanding ring marks the reply.","A high, bright metallic interval."]]
	for j in range(6):
		var x=49+j%3*401
		var y=188+int(j/3)*229
		var a=data[j]
		rect(x,y,375,114,INK)
		w.art(a[0],Vector2(x+(136 if j<4 else 186),y+62),1,0.31,0.55)
		label(a[1],x,y+145,23,INK,1)
		note(a[2]+"|"+a[3],x,y+175,372,16)

func interface_sheet():
	rect(49,194,1182,115,Color("d7d8dc"))
	label("INK    /    YOU",75,229,17,INK,1)
	label("965",515,229,17,INK,1)
	label("EMBER    /    RIVAL",1042,229,17,INK,1)
	label("820",704,229,17,INK,1)
	for i in range(2):
		var x=75+i*628
		rect(x,244,494,17,Color("b9b7b7"))
		rect(x+89*i,244,477-72*i,17,Color("090b12") if i==0 else Color("f52316"))
		for j in range(1,10): rect(x+49.4*j,244,1,17,WHITE)
		rect(x+192*i,272,302,7,Color("ffc66e"))
		rect(x+313*(1-i),272,181,7,WHITE)
	rect(585,194,101,91,INK)
	label("83",611,245,43,WHITE,1)
	label("1 V 1",615,270,14,WHITE,1)
	label("Health",50,356,24,INK,1)
	note("The wide team-color bar and number|show health. Each division represents|a tenth of a full bar.",50,388,365,16)
	label("Chi & guard",450,356,24,INK,1)
	note("Gold is spendable chi. Ivory is guard.|Keep each on its own track so a block|never looks like an attack cost.",450,388,368,16)
	label("Space for the fight",850,356,24,INK,1)
	note("Reserve the center for body motion.|Put the timer above and the four|element prompts below.",850,388,378,16)
	line(49,464,1231,464)
	label("Fourfold",49,546,58,INK,2)
	label("HIT CONFIRMED",450,540,34,INK,1)
	label("F09   /   214 DMG",850,540,29,INK,3)
	label("Georgia italic  /  atlas titles",49,588,17,TEXT)
	label("Bahnschrift bold  /  game labels",450,588,17,TEXT)
	label("Consolas  /  timing & input",850,588,17,TEXT)
	label("Canvas 1280 × 720    •    16:9    •    Team identity repeats on the fighter, the HUD and the team marker.",49,636,17,RED,1)

func practice():
	var rows=[["Step / crouch","A D / S","Left stick"],["Light / heavy","LMB / RMB","Square / Triangle"],["Jump / dash","Space / Shift","Cross / Circle"],["Parry / guard","Tap / hold Ctrl","Tap / hold L2"],["Escape / focus","C / Tab","R1 / R3"],["Primary arts","Q E R F","R2 + face"],["Secondary arts","1 2 3 4","L1 + face"],["Low / sweep","S + light / heavy","Down + light / heavy"],["Feint / throw","W + light / heavy","Up + light / heavy"]]
	for i in range(3): label(["ACTION","KEYBOARD","PLAYSTATION"][i],49+218*i,216,16,RED,3)
	for i in range(rows.size()):
		line(49,232+i*44,725,232+i*44)
		for j in range(3): label(rows[i][j],49+218*j,260+i*44,17,INK,1 if j==0 else 0,212)
	rect(759,196,474,439,INK)
	label("Training room",787,246,35,WHITE,2)
	note("G    Cycle idle, guard, mash, replay and fight|T    Reset the arena and both fighters|V    Start or stop a dummy recording|B    Toggle playback of the recording|I     Toggle infinite chi|H    Show attack and body regions|J    Speed      K    Hold      L    Step",787,286,425,17,WHITE)
	line(787,459,1204,459,MUTED)
	note("On pad, combine R2 or L1 with Square for Fire,|Cross for Water, Circle for Air or Triangle for Earth.|Hold the stick down or up for alternate pairs.|On keyboard use S or W with Q E R F or 1 2 3 4.",787,479,423,16,WHITE)
	label("ESC    /    PAUSE OR RETURN",787,609,16,Color("ffc66e"),3)

func sources():
	var data=[
	["01     BOXING","England Boxing  /  Coaching Handbook, part 1","The position left by a defense shapes the reply. In the game, a parry creates a short opportunity to act."],
	["02     KICKING","Gavagan & Sayers  /  PLOS ONE, 2017","The comparison tracks pelvis, hip and knee motion. Give a kick a chamber, hip travel and recovery."],
	["03     DISTANCE","Maloney et al.  /  Frontiers in Psychology, 2018","Attack distance differed between training and competition. Test ranges against an active rival as well as a dummy."],
	["04     BALANCE","International Judo Federation  /  Tsuri-goshi","A throw involves both bodies. Use the defender’s loss of balance to communicate the result."],
	["05     ELEMENTS","Sifu Kisu interview  /  Netflix production interviews","Use the direction and quality of movement to distinguish disciplines. Elemental forces are fictional."],
	["06     CHECKS","Fourfold  /  implementation constraints","Times are game ticks, not measured human reaction times. The source notes include URLs and test limits."]]
	for j in range(data.size()):
		var y=193+75*j
		var r=data[j]
		line(49,y,1231,y)
		label(r[0],49,y+31,16,RED,3)
		label(r[1],315,y+28,19,INK,1)
		label(r[2],315,y+53,16,TEXT,0,910)

