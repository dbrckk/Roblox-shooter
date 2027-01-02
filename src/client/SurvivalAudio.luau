-- Client-only telemetry voices. Visual warnings and server rules do not depend on audio.
local SoundService=game:GetService("SoundService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan=require(Shared.SurvivalAudioPlan)
local Mix=require(script.Parent.CombatMix)

local function makeSlot(spatial)
	local anchor
	if spatial then
		anchor=Instance.new("Attachment")
		anchor.Name="TerminalZeroWarningAudio"
		anchor.Parent=workspace.Terrain
	end
	return {anchor=anchor,voices={}}
end

local function play(pool,kind,pos,distance)
	local cue=Plan.cue(kind,distance)
	if not cue then return end
	pool.cursor=pool.cursor%pool.limit+1
	local slot=pool[pool.cursor] or makeSlot(pos~=nil)
	pool[pool.cursor]=slot
	for _,sound in ipairs(slot.voices) do sound:Stop() end
	if slot.anchor then slot.anchor.WorldPosition=pos end
	for i,layer in ipairs(cue.layers) do
		local voice=slot.voices[i]
		if not voice then
			voice=Instance.new("Sound")
			voice.Name="TerminalZeroCue"
			voice.SoundGroup=Mix.Effects
			voice.Parent=slot.anchor or SoundService
			slot.voices[i]=voice
		end
		voice.SoundId="rbxasset://sounds/"..layer[1]
		voice.Volume,voice.PlaybackSpeed=layer[2],layer[3]
		if slot.anchor then
			voice.RollOffMode=Enum.RollOffMode.InverseTapered
			voice.RollOffMinDistance,voice.RollOffMaxDistance=cue.near,cue.range
		end
		voice:Play()
	end
end

local function quiet(pool)
	for _,slot in ipairs(pool) do
		for _,voice in ipairs(slot.voices) do voice:Stop() end
	end
end

return function(player)
	local world={limit=3,cursor=0}
	local ui={limit=2,cursor=0}
	local observed=setmetatable({}, {__mode="k"})
	local lastSupply,lastExtract
	local wasActive=false
	task.spawn(function()
		while player.Parent do
			local now=workspace:GetServerTimeNow()
			local stage=workspace:GetAttribute("IYSurvivalStage")
			local character=player.Character
			local root=character and character:FindFirstChild("HumanoidRootPart")
			local human=character and character:FindFirstChildOfClass("Humanoid")
			local active=(stage=="WAVE" or stage=="PREPARE" or stage=="EXTRACT")
				and root~=nil and human~=nil and human.Health>0 and player:GetAttribute("IYSurvivalMember")==true
				and character:GetAttribute("IYSurvivalDowned")~=true and Mix.Effects.Volume>0
			if not active and wasActive then quiet(world);quiet(ui) end
			wasActive=active
			local supply=player:GetAttribute("TZSupplyUntil")
			local sfx
			lastSupply,sfx=Plan.take(type(supply)=="number" and supply-Plan.SUPPLY_NOTICE_SECONDS or nil,lastSupply,now,active)
			local kind=player:GetAttribute("TZSupplyKind")
			if sfx and (kind=="AID" or kind=="ARMOR") then play(ui,kind) end

			lastExtract,sfx=Plan.take(workspace:GetAttribute("TZExtractArmedAt"),lastExtract,now,active and stage=="EXTRACT")
			if sfx then play(ui,"EXTRACT") end

			local enemies=stage=="WAVE" and workspace:FindFirstChild("IronYardSurvivalEnemies")
			if enemies then
				for _,model in ipairs(enemies:GetChildren()) do
					local boss=model:GetAttribute("IYSurvivalKind")
					if boss~="BREAKER" and boss~="PHASER" then continue end
					local position=model:FindFirstChild("HumanoidRootPart")
					local distance=root and position and position:IsA("BasePart") and (root.Position-position.Position).Magnitude
					local stamp,current=Plan.take(model:GetAttribute("TZBossCueAt"),observed[model],now,
						active and Plan.cue(boss,distance)~=nil)
					observed[model]=stamp
					if current then play(world,boss,position.Position,distance) end
				end
			end
			task.wait(.10)
		end
		quiet(world);quiet(ui)
		for _,slot in ipairs(world) do slot.anchor:Destroy() end
		for _,slot in ipairs(ui) do for _,voice in ipairs(slot.voices) do voice:Destroy() end end
	end)
end
