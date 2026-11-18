class_name BaghChal extends RefCounted
## The rules of bagh-chal, tigers and goats, and somebody to play it with. No pictures here: see scripts/village/board_game.gd.
## 25 points, five rows of five. Goats begin and come one by one; tigers jump over them. A move is (from, to); from is -1 for a new goat.

const TIGER := 1
const GOAT := 2
const ENOUGH := 5          ## goats for the tigers to win
const QUIET := 50          ## turns without a new or a taken goat: a draw

static var NEAR: Array[PackedInt32Array] = _near()
static var JUMP: Array[PackedInt32Array] = _jump()        ## over, to, over, to ...

var board := PackedByteArray()
var goats_turn := true
var to_place := 20
var taken := 0
var quiet := 0

func _init() -> void:
	board.resize(25)
	for corner: int in [0, 4, 20, 24]: board[corner] = TIGER

## Straight lines everywhere, slanting ones only from every second point.
static func _ways(from: int) -> Array[Vector2i]:
	var ways: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	if from % 2 == 0: ways.append_array([Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)])
	return ways

static func _point(from: int, by: Vector2i) -> int:
	var p := Vector2i(from % 5, from / 5) + by
	return p.y * 5 + p.x if Rect2i(0, 0, 5, 5).has_point(p) else -1

static func _near() -> Array[PackedInt32Array]:
	var all: Array[PackedInt32Array] = []
	for i in 25: all.append(PackedInt32Array(_ways(i).map(func(way: Vector2i) -> int: return _point(i, way)).filter(func(p: int) -> bool: return p >= 0)))
	return all

static func _jump() -> Array[PackedInt32Array]:
	var all: Array[PackedInt32Array] = []
	for i in 25:
		var jumps := PackedInt32Array()
		for way in _ways(i): if _point(i, way * 2) >= 0: jumps.append_array([_point(i, way), _point(i, way * 2)])
		all.append(jumps)
	return all

## every line between two neighbours, once
static func lines() -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	for i in 25: for j in NEAR[i]: if j > i: all.append(Vector2i(i, j))
	return all

func moves() -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	if goats_turn and to_place:
		for i in 25: if board[i] == 0: all.append(Vector2i(-1, i))
		return all
	var mine := GOAT if goats_turn else TIGER
	for i in 25:
		if board[i] != mine: continue
		if not goats_turn:          # jumps first: the search finds the good moves sooner
			var jumps := JUMP[i]
			for k in range(0, jumps.size(), 2): if board[jumps[k]] == GOAT and board[jumps[k + 1]] == 0: all.append(Vector2i(i, jumps[k + 1]))
		for j in NEAR[i]: if board[j] == 0: all.append(Vector2i(i, j))
	return all

## Plays the move and says from which point a goat was taken, or -1.
func play(move: Vector2i) -> int:
	var over := -1
	quiet += 1
	if move.x < 0: to_place -= 1; quiet = 0
	else:
		board[move.x] = 0
		if not goats_turn and move.y not in NEAR[move.x]: over = (move.x + move.y) / 2; board[over] = 0; taken += 1; quiet = 0
	board[move.y] = GOAT if goats_turn else TIGER
	goats_turn = not goats_turn
	return over

## "tigers", "goats", "nobody", or "" while the game goes on
func winner() -> String:
	if taken >= ENOUGH: return "tigers"
	if moves().is_empty(): return "tigers" if goats_turn else "goats"
	return "nobody" if quiet >= QUIET else ""

func stuck_tigers() -> int:
	var stuck := 0
	for i in 25: if board[i] == TIGER and not _can_move(i): stuck += 1
	return stuck

func _can_move(i: int) -> bool:
	for j in NEAR[i]: if board[j] == 0: return true
	var jumps := JUMP[i]
	for k in range(0, jumps.size(), 2): if board[jumps[k]] == GOAT and board[jumps[k + 1]] == 0: return true
	return false

## The best move he sees when he looks this many turns ahead. Of equally good ones he takes any.
func think(ahead: int) -> Vector2i:
	var best := -INF; var choice := Vector2i(-1, -1); var all := moves(); all.shuffle()
	for move in all:
		var worth := -_after(move, ahead - 1, -INF, -best)
		if worth > best: best = worth; choice = move
	return choice

func _after(move: Vector2i, ahead: int, low: float, high: float) -> float:
	var was_quiet := quiet; var over := play(move)
	var worth := _worth(ahead, low, high)
	goats_turn = not goats_turn; quiet = was_quiet
	board[move.y] = 0
	if move.x < 0: to_place += 1
	else: board[move.x] = GOAT if goats_turn else TIGER
	if over >= 0: board[over] = GOAT; taken -= 1
	return worth

## How good this is for whoever moves next.
func _worth(ahead: int, low: float, high: float) -> float:
	var side := -1.0 if goats_turn else 1.0
	if taken >= ENOUGH: return side * (1000.0 + ahead)
	if ahead <= 0: return side * _for_tigers()
	var all := moves()
	if all.is_empty(): return -1000.0 - ahead
	for move in all:
		low = maxf(low, -_after(move, ahead - 1, -high, -low))
		if low >= high: break
	return low

func _for_tigers() -> float:
	var worth := taken * 100.0
	for i in 25:
		if board[i] != TIGER: continue
		var free := 0
		for j in NEAR[i]: if board[j] == 0: free += 1
		var jumps := JUMP[i]; var bites := 0
		for k in range(0, jumps.size(), 2): if board[jumps[k]] == GOAT and board[jumps[k + 1]] == 0: bites += 1
		worth += free * 2.0 + bites * (12.0 if goats_turn else 60.0) - (35.0 if free + bites == 0 else 0.0)
	return worth
