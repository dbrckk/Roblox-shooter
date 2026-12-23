-- Optional sidecar. Career XP and the original rank lease are never overwritten.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Kit = require(RS.Shared.OperatorKit)
local ProfileService = require(script.Parent:WaitForChild("ProfileService"))
local Http = game:GetService("HttpService")
local studio = game:GetService("RunService"):IsStudio()
local store = not studio and game:GetService("DataStoreService"):GetDataStore("IronYardKitV1")
local Profile = {}
local sessions = {}
-- Newest first. Incoming entries take precedence on equal timestamps.
local function mergeMatches(saved,incoming)
    local result={}
    local seen={}
    for _,list in ipairs({incoming,saved or {}}) do
        for _,entry in ipairs(list) do
            if not seen[entry.id] then
                seen[entry.id]=true
                local index=1
                while result[index] and result[index].at>=entry.at do index+=1 end
                table.insert(result,index,entry)
                if #result>5 then table.remove(result) end
            end
        end
    end
    return result
end
local function publishMatches(p,s)
    local rows={}
    for _,entry in ipairs(s.matches) do table.insert(rows,entry.row) end
    p:SetAttribute("RecordHistory",table.concat(rows,"|"))
end
local function publish(p,s)
    for k,v in pairs(s.stats) do
        if p:GetAttribute("Record"..k)~=v then p:SetAttribute("Record"..k,v) end
    end
    p:SetAttribute("KitStatus",studio and "STUDIO" or not s.loaded and "LOADING" or s.dirty and "PENDING" or "SAVED")
end
local function flush(p,s)
    if not store or (not s.loaded and not s.leaving) or s.busy or not s.dirty then return end
    s.busy = true
    local batch = s.batch or {matches=s.pending,delta=s.delta,changes=s.changes,week=s.week,id=Http:GenerateGUID(false)}
    if not s.batch then s.batch,s.delta,s.changes,s.pending = batch,{},{},{} end
    local ok = pcall(function()
        store:UpdateAsync(tostring(p.UserId),function(old)
            local data = old or {stats={},prefs={},recent={}}
            if table.find(data.recent,batch.id) then return data end
            data.matches=mergeMatches(data.matches,batch.matches)
            Kit.credit(data.stats,batch.delta,batch.week)
            for key,entry in pairs(batch.changes) do
                if not data.prefs[key] or data.prefs[key].time <= entry.time then data.prefs[key] = entry end
            end
            table.insert(data.recent,batch.id)
            if #data.recent > 32 then table.remove(data.recent,1) end
            return data
        end)
    end)
    s.busy = false
    if ok then s.batch=nil end
    s.dirty = not ok or #s.pending>0 or next(s.delta) ~= nil or next(s.changes) ~= nil
    if p.Parent then
        publish(p,s)
        if not ok then p:SetAttribute("KitStatus","RETRY") end
    end
end
-- Start saving during the result screen. A teleport can otherwise finish
-- before PlayerRemoving commits the match on the source server.
local function scheduleResults(p,s)
    if s.scheduled or not store or #s.pending==0 then return end
    s.scheduled=true
    task.spawn(function()
        task.wait(0.25)
        local deadline=os.clock()+10
        local failures=0
        while sessions[p]==s and not s.leaving and os.clock()<deadline do
            if s.busy then
                task.wait(0.1)
            elseif #s.pending==0 and not s.batch then
                break
            else
                flush(p,s)
                if s.batch then
                    failures+=1
                    if failures>=3 then break end
                    task.wait(failures)
                end
            end
        end
        s.scheduled=false
    end)
end
function Profile.beginMatch(p)
    local s = sessions[p]
    if s then
        s.matchShots, s.matchHits = 0, 0
        p:SetAttribute("IronYardMatchAccuracy", nil)
    end
end

function Profile.publishMatchAccuracy(p, round)
    local s = sessions[p]
    if not s or s.leaving then return end
    p:SetAttribute("IronYardMatchAccuracy",
        string.format("%d,%d,%d", round, s.matchHits or 0, s.matchShots or 0))
end

function Profile.recordMatch(p,mode,arena,own,other,outcome,reason)
    local s=sessions[p]
    if not s or s.leaving then return end
    local fields = {mode, arena, own, other, outcome, reason}
    local shots, hits = s.matchShots or 0, s.matchHits or 0
    if shots > 0 then
        table.insert(fields, hits)
        table.insert(fields, shots)
    end
    s.matchShots, s.matchHits = 0, 0
    ProfileService.track(p, "match", 1)
    if outcome == "W" and reason ~= "FORFEIT" then ProfileService.track(p, "victory", 1) end
    if reason ~= "FORFEIT" then
        if outcome == "W" then Profile.add(p, "weekWins") end
        if shots >= 10 and hits * 2 >= shots then Profile.add(p, "weekAccurate") end
    end
    local entry={id=Http:GenerateGUID(false),at=DateTime.now().UnixTimestampMillis,
        row=table.concat(fields,",")}
    s.matches=mergeMatches(s.matches,{entry})
    s.pending=mergeMatches(s.pending,{entry})
    s.dirty=true
    publishMatches(p,s)
    if store and s.loaded then
        p:SetAttribute("KitStatus","PENDING")
        scheduleResults(p,s)
    end
end
local function load(p,s)
    if not store then s.loaded=true publish(p,s) return end
    local ok,data = pcall(store.GetAsync,store,tostring(p.UserId))
    if s.leaving then return end
    if not ok then p:SetAttribute("KitStatus","RETRY") return end
    if data then
        for key,entry in pairs(data.prefs) do
            if not s.changes[key] and Kit.valid(key,entry.value) then p:SetAttribute("Kit"..key,entry.value) end
        end
        s.matches=mergeMatches(data.matches,s.matches)
        s.stats=Kit.credit(data.stats,s.delta,s.week)
    end
    publishMatches(p,s)
    s.loaded=true
    publish(p,s)
    scheduleResults(p,s)
end
local function join(p)
    if sessions[p] then return end
    local s={matches={},pending={},week=Kit.week(os.time()),stats={},delta={},changes={},last=0}
    sessions[p]=s
    p:SetAttribute("KitStatus","LOADING")
    task.spawn(function()
        while sessions[p] == s and not s.leaving do
            if not s.loaded then load(p,s) else flush(p,s) end
            task.wait(30)
        end
    end)
end
function Profile.add(p,key,amount,firearm)
    local s=sessions[p]
    if not s then return end
    local week=Kit.week(os.time())
    if firearm and (key == "Shots" or key == "Hits") then
        local counter = "match"..key
        s[counter] = (s[counter] or 0) + (amount or 1)
    end
    if week ~= s.week then
        s.week = week
        s.delta.weekKills, s.delta.weekWins, s.delta.weekAccurate = nil, nil, nil
    end
    local change={[key]=amount or 1}
    Kit.credit(s.stats,change,week)
    if key == "Best" then s.delta.Best=math.max(s.delta.Best or 0,amount)
    else s.delta[key]=(s.delta[key] or 0)+(amount or 1) end
    s.dirty=true
    publish(p,s)
end
local function leave(p)
    local s=sessions[p]
    if not s or s.leaving then return end
    s.leaving=true
    -- Wait for the current transaction without consuming retry attempts.
    -- UpdateAsync merges deltas even when the initial read never succeeded.
    local deadline=os.clock()+19
    local failures=0
    while store and s.dirty and os.clock()<deadline do
        if s.busy then
            task.wait(0.1)
        else
            flush(p,s)
            if s.batch then
                failures+=1
                if failures>=4 then break end
                task.wait(math.min(failures,math.max(0,deadline-os.clock())))
            else
                failures=0
            end
        end
    end
    if store and s.dirty then warn("[IRON YARD] Operator profile save incomplete",p.UserId) end
    sessions[p]=nil
end
function Profile.start()
    local remote=Instance.new("RemoteEvent")
    remote.Name="IronYardKit"
    remote.OnServerEvent:Connect(function(p,key,value)
        local s=sessions[p]
        if not s or s.leaving or not Kit.valid(key,value) then return end
        if key:sub(1,4) == "Skin" and value > (s.stats["Master"..key:sub(5)] or 0) then return end
        local now=os.clock()
        s.tokens=math.min(12,(s.tokens or 12)+(now-s.last)*10)
        s.last=now
        if s.tokens<1 then return end
        s.tokens-=1
        s.changes[key]={time=DateTime.now().UnixTimestampMillis,value=value}
        s.dirty=true
        p:SetAttribute("Kit"..key,value)
        publish(p,s)
    end)
    remote.Parent=RS
    Players.PlayerAdded:Connect(join)
    Players.PlayerRemoving:Connect(leave)
    for _,p in ipairs(Players:GetPlayers()) do join(p) end
    game:BindToClose(function()
        for p in pairs(sessions) do task.spawn(leave,p) end
        local finish=os.clock()+20
        while next(sessions) and os.clock()<finish do task.wait(0.1) end
    end)
end
return Profile
