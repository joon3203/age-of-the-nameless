extends RefCounted
class_name RavenGame
## "까마귀 길" (Raven's Road) — a tavern race game anyone learns in a minute.
## Each player has two pawns. Roll one die, move one pawn that many squares along the loop.
##  - stop exactly on a lone enemy pawn: it goes back to the start (unless it sits under a World Tree)
##  - World Tree squares are safe and grant another roll; so does rolling a 6
##  - Raven squares push you back three
##  - both pawns past the last square = win (overshooting is fine)
const TRACK := 26
const HOME := 26
const SPECIAL := {4: "tree", 12: "tree", 20: "tree", 8: "raven", 16: "raven", 23: "raven"}
var pos := [[-1, -1], [-1, -1]]   # -1 = waiting at the start, HOME = finished
var turn := 0
var roll := 0
var over := false
var winner := -1
var last := ""                     # what happened on the last move (for the log)

func copy() -> RavenGame:
	var g := RavenGame.new()
	g.pos = [pos[0].duplicate(), pos[1].duplicate()]; g.turn = turn; g.roll = roll; g.over = over; g.winner = winner
	return g

func throw_die(v := 0) -> int:
	roll = v if v > 0 else randi_range(1, 6)
	return roll

func legal() -> Array:
	var out := []
	if roll <= 0 or over: return out
	for k in 2:
		if pos[turn][k] < HOME: out.append(k)
	# two pawns on the same square are the same move
	if out.size() == 2 and pos[turn][0] == pos[turn][1]: out = [0]
	return out

func target(k: int) -> int:
	var t: int = pos[turn][k] + roll
	return HOME if t >= TRACK else t

func kind(sq: int) -> String: return SPECIAL.get(sq, "")

## Moves pawn k by the current roll. Returns true if the same player rolls again.
func move(k: int) -> bool:
	if over or not (k in legal()): return false
	var me := turn; var foe := 1 - turn
	var t := target(k)
	last = ""
	if t < HOME and kind(t) == "raven":
		last = "raven"
		t = max(0, t - 3)
	if t < HOME and kind(t) != "tree":
		var hit := 0
		for j in 2:
			if pos[foe][j] == t: hit += 1
		if hit == 1:
			for j in 2:
				if pos[foe][j] == t: pos[foe][j] = -1
			last = "capture" if last == "" else last + "+capture"
	pos[me][k] = t
	if t == HOME and last == "": last = "home"
	if t < HOME and kind(t) == "tree": last = "tree"
	if pos[me][0] >= HOME and pos[me][1] >= HOME:
		over = true; winner = me
		roll = 0
		return false
	var again := roll == 6 or (t < HOME and kind(t) == "tree")
	roll = 0
	if not again: turn = foe
	return again

## No legal move (can't happen with these rules, but keep the turn flowing)
func pass_turn() -> void:
	roll = 0; turn = 1 - turn

func progress(side: int) -> int:
	var p := 0
	for v in pos[side]: p += (v + 1) if v < HOME else TRACK + 1
	return p

# ---------------------------------------------------------------- AI
## Personality weights: aggression (likes captures), caution (avoids squares an enemy can hit), noise (random).
static func choose(g: RavenGame, aggression := 1.0, caution := 1.0, noise := 0.0) -> int:
	var moves := g.legal()
	if moves.is_empty(): return -1
	if noise > 0.0 and randf() < noise: return moves[randi() % moves.size()]
	var best: int = moves[0]; var bv := -INF
	for k in moves:
		var h := g.copy(); h.move(k)
		var me := g.turn
		var t: int = h.pos[me][k]
		var v := float(h.progress(me) - g.progress(me)) * 0.6
		if "capture" in h.last: v += 30.0 * aggression
		if h.last == "home": v += 14.0
		if h.last == "tree": v += 10.0
		if "raven" in h.last: v -= 6.0
		if t < HOME and g.kind(t) != "tree":
			for j in 2:
				var e: int = h.pos[1 - me][j]
				var d: int = t - e if e >= 0 else t + 1
				if d >= 1 and d <= 6: v -= 7.0 * caution
		if v > bv: bv = v; best = k
	return best
