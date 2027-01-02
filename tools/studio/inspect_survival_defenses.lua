-- Read-only. Run from the server Command Bar in a local Studio playtest.
local RunService=game:GetService("RunService")
assert(RunService:IsStudio() and RunService:IsRunning() and RunService:IsServer(),
	"Use the server Command Bar during a local Studio playtest.")
local HttpService=game:GetService("HttpService")
local Players=game:GetService("Players")
local arena=workspace:FindFirstChild("NeonStrikeArena")
local group=arena and arena:FindFirstChild("TERMINAL ZÉRO / frost defenses")
assert(group,"Start the survival place and wait for the arena.")
local expected={
	["G-01"]="FrostDefense",["G-02"]="FrostDefense",
	["L-01"]="LureDefense",["S-01"]="ArmorDefense",
}
local report={
	scenario=workspace:GetAttribute("IYStudioScenarioActive") or "NORMAL",
	wave=workspace:GetAttribute("IYSurvivalWave"),
	stage=workspace:GetAttribute("IYSurvivalStage"),
	relays=workspace:GetAttribute("IYSurvivalPowerCount"),
	stations={}, anomalies={}, players={},
	fieldSlowed=0, distracted=0, bossesWithFieldEffect=0,
}
local function flag(code,reason)
	table.insert(report.anomalies,code..": "..reason)
end
local seen={}
for _,station in ipairs(group:GetChildren()) do
	local code=station.Name:match("^(%u%-%d%d)")
	if code and expected[code] then
		if seen[code] then flag(code,"duplicate") end
		seen[code]=true
		local plinth=station:FindFirstChild("Defense plinth")
		local prompt=station:FindFirstChild(expected[code],true)
		local state=station:GetAttribute("TZDefenseState")
		local item={code=code,state=state,duration=station:GetAttribute("TZDefenseDuration"),
			approaches=station:GetAttribute("TZDefenseApproaches")}
		if plinth and plinth:IsA("BasePart") then
			item.x,item.z=plinth.Position.X,plinth.Position.Z
		else flag(code,"missing plinth") end
		if prompt and prompt:IsA("ProximityPrompt") then
			item.promptEnabled=prompt.Enabled
			if prompt.Enabled~=(state=="READY") then flag(code,"prompt/state mismatch") end
		else flag(code,"missing prompt") end
		for _,part in ipairs(station:GetDescendants()) do
			if part:IsA("BasePart") and (not part.Anchored or part.CanCollide or part.CanQuery or part.CanTouch) then
				flag(code,"unexpected physical part: "..part.Name)
			end
		end
		table.insert(report.stations,item)
	end
end
for code in pairs(expected) do if not seen[code] then flag(code,"not mounted") end end
table.sort(report.stations,function(a,b) return a.code<b.code end)
local now=workspace:GetServerTimeNow()
local enemies=workspace:FindFirstChild("IronYardSurvivalEnemies")
for _,model in ipairs(enemies and enemies:GetChildren() or {}) do
	local frozen=(model:GetAttribute("TZFieldFrostUntil") or 0)>now
	local lured=(model:GetAttribute("TZLuredUntil") or 0)>now
	if frozen then report.fieldSlowed+=1 end
	if lured then report.distracted+=1 end
	local kind=model:GetAttribute("IYSurvivalKind")
	if (frozen or lured) and (kind=="BREAKER" or kind=="PHASER") then
		report.bossesWithFieldEffect+=1
	end
end
if report.bossesWithFieldEffect>0 then flag("BOSSES","unexpected defense effect") end
local players=Players:GetPlayers()
table.sort(players,function(a,b) return a.UserId<b.UserId end)
for seat,player in ipairs(players) do
	if player:GetAttribute("IYSurvivalMember")==true then
		table.insert(report.players,{
			seat=seat,armor=player:GetAttribute("IYSurvivalArmor"),
			receipt=player:GetAttribute("TZDefenseReceipt"),
			down=player.Character and player.Character:GetAttribute("IYSurvivalDowned")==true,
		})
	end
end
print("[TZ DEFENSES] "..HttpService:JSONEncode(report))
