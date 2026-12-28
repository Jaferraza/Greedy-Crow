extends RefCounted

const STEP := 164
const LAST := 210
const WIDTHS := [1.18, 1.0, 0.90]
const TRICKS := ["fade", "drop", "switch", "bounce"]

static func zone(n: int, endless := false) -> int:
	if n >= 200 and not endless:
		return 3
	if n > 100:
		return 2
	return 1 if n > 50 else 0

static func tier(n: int, endless: bool) -> int:
	return maxi(0, floori((n - 200) / 50.0)) if endless else 0

static func roll(map_seed: int, index: int) -> float:
	var value := sin(map_seed + index * 736.37) * 43211.0
	return value - floor(value)

# Entry order is center X, width, behavior, route, guarded slot.
static func row(n: int, map_seed: int, difficulty := 1, endless := false) -> Array:
	if n % 25 == 0 or (n == LAST and not endless):
		return [[480, 444, "solid", "shelf", false]]
	var stage := tier(n, endless)
	var factor: float = WIDTHS[difficulty] * maxf(0.88, 1.0 - 0.02 * stage)
	if n <= 15:
		factor *= 1.1
	var section := floori((n - 1) / 5.0)
	var turn := n % 5
	var side := 1 if section % 2 else -1
	if roll(map_seed, 10001) < 0.5:
		side *= -1
	var outer: int = 480 + side * [301, 220, 433, 203, 418][turn]
	if turn == 0:
		return [[outer, roundi(138 * factor), "solid", "turn", false]]
	var span := 98.0 + minf(32, n * 0.22) + floori(roll(map_seed, n + 900) * 17)
	var x := 480 + side * (-1 if turn % 2 else 1) * span
	var z := zone(n, endless)
	var kind := "solid"
	if z in [1, 3] or (z == 0 and n > 10 and roll(map_seed, n + 72) < 0.23):
		kind = "crack"
	if z == 2 and turn in [2, 3] and absf(x - outer) >= 225:
		kind = "move"
	if n > 25 and n % 25 in [16, 17, 18]:
		kind = "crack"
	var width := 140 if n < 51 else (130 if n < 101 else 120)
	var odds := 0.035 if n <= 10 else (0.25 if n <= 25 else 0.35)
	if n > 50:
		odds = 0.45 if n <= 100 else (0.55 if n <= 150 else 0.65)
	odds += stage * 0.04 + (0.13 if difficulty == 2 else 0.0)
	var guard := n == 2 or (n > 2 and roll(map_seed, n + 511) < minf(0.93, odds))
	var result := [[x, roundi(width * factor), kind, "main", guard],
		[outer, roundi(112 * factor), "solid", "outer", false]]
	if n > 6 and turn in [2, 3]:
		if section % 3 == 1:
			var edge := -side if turn == 2 else side
			result.append([480 + edge * 459, mini(148, roundi(104 * factor)), "solid", "rim", false])
		elif roll(map_seed, n + 101) < 0.38:
			var trick: String = TRICKS[floori(roll(map_seed, n + 2) * 4)]
			result.append([480 - side * 347, roundi(110 * factor), trick, "extra", false])
	return result
