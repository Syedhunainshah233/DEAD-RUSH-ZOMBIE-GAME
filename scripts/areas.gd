class_name Areas
extends RefCounted
## ILAQE: har level ke 5000 meter mein alag alag jagahein (level1.gd ... level5.gd). Har ek ki apni zameen, aasman, manzar, cheezein, pul, zombies aur awaaz.
## Mushkil (zombie ki taqat, inaam) is se alag hai: wo Game.zone_at() ke 4 hisson se aati hai.

# layers: [tasveer, raftaar, y (0..1), oopar neeche, rang]
static var LIST: Array = []          # is level ke ilaqe (Levels.use bharta hai)
const BLEND := 45.0                  # itne meter mein ek manzar doosre mein badalta hai
const HEAVY := ["ground_", "bg_", "sky", "roof_", "plane"]     # bari tasveerein: door ja kar memory se nikal jati hain


## Meter -> ilaqa ka number
static func at(m: float) -> int:
	var i := LIST.size() - 1
	while i > 0 and m < float(LIST[i].from):
		i -= 1
	return i


static func edge(i: int) -> float:
	return INF if i >= LIST.size() else (-INF if i <= 0 else float(LIST[i].from) * Game.M)


## Do ilaqon ke darmiyan: [ilaqa, agla, 0..1]
static func mix_at(m: float) -> Array:
	var i := at(m)
	if i + 1 < LIST.size() and m > float(LIST[i + 1].from) - BLEND:
		return [i, i + 1, 0.5 * smoothstep(0.0, 1.0, (m - float(LIST[i + 1].from) + BLEND) / BLEND)]
	if i > 0 and m < float(LIST[i].from) + BLEND:
		return [i - 1, i, 0.5 + 0.5 * smoothstep(0.0, 1.0, (m - float(LIST[i].from)) / BLEND)]
	return [i, i, 0.0]


## Is ilaqe ko kaun si tasveerein chahiye
static func needs(i: int) -> Array:
	var a: Dictionary = LIST[i]
	var out: Array = ["ground_" + str(a.ground), a.sky]
	for l: Array in a.layers:
		out.append(l[0])
	for d: String in a.decor:
		if not out.has(d):
			out.append(d)
	if a.deck != "":
		out.append_array(["deck" + str(a.deck), "end" + str(a.deck)])
	for k in Game.CHECKPOINTS.size():     # is ilaqe ka station, aur aakhir mein safe zone ka qila
		if at(Game.CHECKPOINTS[k] + 5.0) == i:
			out.append(Game.scene("station", k + 1))
	if i == LIST.size() - 1:
		out.append_array([Game.now.gate, Game.now.shutter])
	for r: Dictionary in Terrain.ROOMS:
		if at(float(r.from) + 5.0) == i:
			for k: String in ["wall", "roof", "pic", "post"]:
				if r.get(k, "") != "":
					out.append(r[k])
	return out


static var also := -1                 # home screen: agla manzar bhi pehle se load


## Agla ilaqa pehle se (alag dhaage par) load, bohat pichla memory se bahar
static func watch(m: float) -> void:
	var i := at(m)
	var keep := {}
	for k in range(maxi(i - 1, 0), mini(i + 2, LIST.size())):
		if k <= i or m > float(LIST[k].from) - 260.0:
			for n: String in needs(k):
				keep[n] = true
				Art.ask(n)
	if also >= 0:
		for n: String in needs(also):
			keep[n] = true
			Art.ask(n)
	Art.trim(keep, HEAVY)
