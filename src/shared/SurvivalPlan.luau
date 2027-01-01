-- Pure difficulty rules shared by the survival director and offline checks.
local Plan = {}
Plan.ENABLED = true -- active only on the dedicated survival development branch
Plan.MAX_PLAYERS = 8
Plan.INTERMISSION = 9
Plan.RESTART = 10
Plan.TIME_LIMIT = 180

function Plan.forWave(wave, players)
	wave = math.clamp(math.floor(wave), 1, 200)
	players = math.clamp(math.floor(players), 1, Plan.MAX_PLAYERS)
	return {
		enemies = math.min(42, 4 + 2 * wave + 2 * (players - 1)),
		activeCap = math.min(12, 4 + players + math.floor(wave / 3)),
		health = math.min(240, 54 + 10 * wave),
		speed = math.min(16, 8 + .55 * wave),
		damage = math.min(35, 11 + 2 * wave),
		spawnDelay = math.max(.50, 1.30 - .04 * wave),
	}
end
return Plan
