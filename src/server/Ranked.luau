-- Default off. Enable on the server only after validating live transfers and queue times.
local RS=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local League=require(RS.Shared.League)
local Room=require(script.Parent.DuelRoom)
local LeaderboardService=require(script.Parent.LeaderboardService)
local Http=game:GetService("HttpService")
local Ranked={}
local store
local function expose(p,data)
    if not p.Parent then return end
    local current=data and data.season==League.season(os.time())
    local rating,games=current and data.elo or 1000,current and data.games or 0
    p:SetAttribute("LeagueElo",rating)
    p:SetAttribute("LeagueDivision",League.division(rating,games))
    local history={}
    for i,match in ipairs(current and data.history or {}) do
        if i>5 then break end
        table.insert(history,string.format("%+d",match.delta))
    end
    p:SetAttribute("LeagueHistory",table.concat(history,"   "))
    p:SetAttribute("LeagueTitle",data and data.title)
end
local function load(p)
    local ok,data=pcall(store.GetAsync,store,tostring(p.UserId))
    if ok then expose(p,data) else p:SetAttribute("LeagueDivision","OFFLINE") end
end
local pending=0
function Ranked.finish(group,winner,reason)
    if not store or not Room.rated or #group~=2 or (reason~="SCORE_LIMIT" and reason~="BOUT_LIMIT"
        and reason~="FORFEIT") then return end
    local a,b=group[1]:GetAttribute("LeagueElo"),group[2]:GetAttribute("LeagueElo")
    if not a or not b then return end
    local id=Http:GenerateGUID(false)
    local delta=League.change(a,b,winner=="A" and 1 or winner=="B" and 0 or 0.5)
    for i,p in ipairs(group) do
        local match={id=id,season=League.season(os.time()),delta=i==1 and delta or -delta,
            opponent=group[3-i].UserId,reason=reason}
        pending+=1
        task.spawn(function()
            for attempt=1,4 do
                local ok,data=pcall(function()
                    return store:UpdateAsync(tostring(p.UserId),function(old) return League.apply(old,match) end)
                end)
                if ok then expose(p,data) LeaderboardService.publish(p.UserId,data) pending-=1 return end
                task.wait(attempt)
            end
            pending-=1
            warn("Ranked save pending review",id,p.UserId)
        end)
    end
end
function Ranked.start()
    if Room.isLocal or workspace:GetAttribute("IronYardRankedEnabled")~=true then return end
    store=game:GetService("DataStoreService"):GetDataStore("IronYardLeagueV1")
    LeaderboardService.start()
    Players.PlayerAdded:Connect(load)
    for _,p in ipairs(Players:GetPlayers()) do task.spawn(load,p) end
    Room.finishRated=Ranked.finish
    local remote=Instance.new("RemoteEvent")
    remote.Name="IronYardRanked"
    local throttle=setmetatable({},{__mode="k"})
    remote.OnServerEvent:Connect(function(p)
        if Room.isDedicated or not p:GetAttribute("LeagueElo") or p:GetAttribute("IronYardDuelReady")
            or workspace:GetAttribute("NeonMatchPhase")=="RESULTS" or os.clock()-(throttle[p] or -10)<2 then return end
        throttle[p]=os.clock()
        Room.request(p,true,nil,nil,nil,true)
    end)
    remote.Parent=RS
    game:BindToClose(function()
        local untilTime=os.clock()+20
        while pending>0 and os.clock()<untilTime do task.wait(0.1) end
    end)
end
return Ranked
