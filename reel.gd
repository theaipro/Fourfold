extends RefCounted

# No pose or damage overrides. Both fighters send ordinary match commands.
const LEFT={18:"dash",116:"heavy",135:"escape",149:"light",160:"light",173:"light",188:"light",201:"heavy",242:"dash",409:"light"}
const RIGHT={22:"heavy",115:"dash",266:"water",278:"light",291:"light",301:"earth",316:"air",332:"fire",398:"dash"}
static func frame(t):
	var a={"m":Vector2.ZERO,"a":LEFT.get(t,""),"g":false}
	var b={"m":Vector2.ZERO,"a":RIGHT.get(t,""),"g":false}
	if t>=11 and t<23: a.m=Vector2.RIGHT
	if t>=20 and t<79: a.follow=true
	if t>=105 and t<109: a.m=Vector2.RIGHT
	if t>=114 and t<119: b.m=Vector2.RIGHT
	if t>=116 and t<139: b.follow=true
	if t>=142 and t<151: a.m=Vector2.LEFT
	if t>=383 and t<=402: a.m=Vector2.LEFT
	if t>=398 and t<405: b.m=Vector2.LEFT
	if t>=403 and t<407: a.g=true
	if t>=410 and t<456: a.follow=true
	return {0:a,1:b}
