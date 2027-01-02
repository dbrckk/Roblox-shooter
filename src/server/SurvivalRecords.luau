-- Monotonic survival-only records, separate from the PvP profile.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalPlan)

local View = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SurvivalRecordView)

local Records = {}
local states = {}
local started = false
local nativeStore = nil
if not RunService:IsStudio() then
	local ok, store = pcall(function() return DataStoreService:GetDataStore("IronYardSurvivalRecords_v1") end)
	if ok then nativeStore = store end
end

local function publish(s)
	if s.gone or s.player.Parent ~= Players then return end
	local p = s.player
	p:SetAttribute("IYSurvivalBestCleared",s.value.cleared)
	p:SetAttribute("IYSurvivalBestExtraction",s.value.extracted)
	local status
	if not s.key then status = "LOCAL"
	elseif s.writing then status = "SAVING"
	elseif s.offline then status = "OFFLINE"
	elseif s.loading then status = "LOADING"
	elseif Plan.recordDirty(s.value,s.saved) then status = "PENDING"
	else status = "SAVED" end
	p:SetAttribute("IYSurvivalRecordStatus",status)
	local base=s.runBase and Plan.mergeRecord(s.runBase,s.initial)
	p:SetAttribute(View.ATTRIBUTE,View.encode(View.pick(s.run,base,s.value,s.saved,status,s.loaded==true)))
end

local function initialize(p)
	local old = states[p]
	if old then return old end
	local key = nativeStore and p.UserId > 0 and ("survivor:" .. p.UserId) or nil
	local s = {player=p,key=key,value=Plan.mergeRecord(nil,nil),saved=Plan.mergeRecord(nil,nil),
		loading=key ~= nil,offline=false}
	states[p] = s
	publish(s)
	if key then
		task.spawn(function()
			local ok, data = pcall(function() return nativeStore:GetAsync(key) end)
			s.loading = false
			if ok then
				s.loaded=true
				s.initial=Plan.mergeRecord(nil,data)
				s.saved = Plan.mergeRecord(s.saved,data)
				s.value = Plan.mergeRecord(s.value,s.saved)
			elseif not s.writing and s.saved.cleared == 0 then s.offline = true end
			publish(s)
		end)
	end
	return s
end

local function flush(s)
	if s.writing then s.writeAgain=true; return end
	if not s.key or not Plan.recordDirty(s.value,s.saved) then
		if s.gone then states[s.player] = nil end
		return
	end
	s.writing = true
	publish(s)
	local snapshot = Plan.mergeRecord(nil,s.value)
	task.spawn(function()
		local success, data = false,nil
		for attempt = 1,2 do
			success,data = pcall(function()
				return nativeStore:UpdateAsync(s.key,function(current)
					-- No side effects in the callback. A stale server can only increase the record.
					return Plan.mergeRecord(current,snapshot)
				end)
			end)
			if success then
				-- An acknowledged request alone is not proof that the returned record covers the write.
				success=type(data)=="table" and not Plan.recordDirty(snapshot,Plan.mergeRecord(nil,data))
			end
			if success then break end
			if attempt == 1 then task.wait(1.25) end
		end
		if success then
			s.saved = Plan.mergeRecord(s.saved,data)
			s.value = Plan.mergeRecord(s.value,s.saved)
		end
		s.writing,s.offline = false,not success
		local again = s.writeAgain
		s.writeAgain = false
		publish(s)
		if success and (again or s.gone) and Plan.recordDirty(s.value,s.saved) then
			flush(s)
		elseif s.gone then
			states[s.player] = nil
		end
	end)
end

function Records.beginRound()
	for _,s in pairs(states) do
		s.run,s.runBase=nil,nil
		publish(s)
	end
end

function Records.note(player,wave,extracted)
	local s = initialize(player)
	if not s.runBase then s.runBase=Plan.mergeRecord(nil,s.value) end
	local achievement={cleared=wave,extracted=extracted and wave or 0}
	s.run=Plan.mergeRecord(s.run,achievement)
	s.value=Plan.mergeRecord(s.value,achievement)
	publish(s)
	-- Checkpoints only, not a network request on every wave or elimination.
	if extracted or wave % 5 == 0 then flush(s) end
end

function Records.flushRound()
	for _, s in pairs(states) do flush(s) end
end

function Records.start()
	if started then return end
	started = true
	Players.PlayerAdded:Connect(initialize)
	Players.PlayerRemoving:Connect(function(player)
		local s = states[player]
		if not s then return end
		s.gone = true
		flush(s)
	end)
	for _, p in ipairs(Players:GetPlayers()) do initialize(p) end
	game:BindToClose(function()
		Records.flushRound()
		local deadline = os.clock()+6
		repeat
			local pending = false
			for _, s in pairs(states) do if s.writing then pending = true; break end end
			if not pending then break end
			task.wait(.15)
		until os.clock() >= deadline
	end)
end

return Records
