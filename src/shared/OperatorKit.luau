local Kit = {}
Kit.choices = {
    Fov = {60,65,70,75,80,85,90,95,100}, Speed = {}, Size = {1,2,3}, Drag = {1,2,3},
    Graphics = {1,2,3}, Hit = {1,2,3}, Foot = {0,25,50,75,100},
    Slot = {1,2,3}, Language = {"EN","FR"}, Reticle = {"Ivory","Lime","Cyan","Rose"},
    ADS = {0.5,0.65,0.8,1,1.15}, Hand = {"Right","Left"},
    Finish = {"Copper","Standard"},
    Training = {"Rookie","Regular","Veteran"},
}
for n=3,25 do table.insert(Kit.choices.Speed,n/10) end
Kit.defaults = {Finish="Copper", Slot=1, Reticle="Ivory", ADS=1, Hand="Right", Training="Regular"}
for i,id in ipairs({"AssaultRifle","VectorSMG","Marksman"}) do
    Kit.choices["Main"..i] = {"AssaultRifle","VectorSMG","Marksman","Sniper","Shotgun"}
    Kit.choices["Side"..i] = {"Pistol","Revolver"}
    Kit.choices["Utility"..i] = {"Smoke","Frag"}
    Kit.defaults["Main"..i], Kit.defaults["Side"..i] = id, i == 3 and "Revolver" or "Pistol"
    Kit.defaults["Utility"..i] = i == 2 and "Frag" or "Smoke"
end
-- A zero override follows the account setting. -1 selects the base finish.
for _, id in ipairs({"AssaultRifle","VectorSMG","Marksman","Sniper","Shotgun","Pistol","Revolver","Knife"}) do
    Kit.choices["Skin"..id] = {0, -1, 25, 100, 250, 500}
    Kit.defaults["Skin"..id] = 0
end
for _, key in ipairs({"Guns","Effects"}) do
    Kit.choices[key] = {0,25,50,75,100}
    Kit.defaults[key] = 100
end
-- Store both positions atomically in thousandths of the safe viewport.
-- 0,0 retains the computed default for that slot.
Kit.defaults.Placement="0,0,0,0"
function Kit.decodePlacement(value)
    if type(value)~="string" or #value>19 then return nil end
    local a,b,c,d=value:match("^(%d+),(%d+),(%d+),(%d+)$")
    if not a then return nil end
    local values={tonumber(a),tonumber(b),tonumber(c),tonumber(d)}
    for i=1,3,2 do
        local x,y=values[i],values[i+1]
        if (x==0)~=(y==0) or x>1000 or y>1000 then return nil end
    end
    return values
end
function Kit.valid(key,value)
    if key=="Placement" then return Kit.decodePlacement(value)~=nil end
    return type(key) == "string" and Kit.choices[key] ~= nil and table.find(Kit.choices[key],value) ~= nil
end
function Kit.read(player,key)
    local value = player:GetAttribute("Kit"..key)
    return Kit.valid(key,value) and value or Kit.defaults[key]
end
function Kit.slot(player,id)
    local slot = Kit.read(player,"Slot")
    local main = Kit.read(player,"Main"..slot)
    if id == "AssaultRifle" then return main end
    if id == "Pistol" then return Kit.read(player,"Side"..slot) end
    if id == main then return "AssaultRifle" end
    return id
end
function Kit.week(now) return math.floor((now + 3*86400)/604800) end
function Kit.credit(record,delta,week)
    if (record.week or -1) < week then
        record.week, record.weekKills, record.weekWins, record.weekAccurate = week, 0, 0, 0
    end
    for key,n in pairs(delta) do
        if key == "Best" then record.Best = math.max(record.Best or 0,n)
        elseif key:sub(1,4) ~= "week" or record.week == week then record[key] = (record[key] or 0)+n end
    end
    if (record.weekKills or 0) >= 30 then record.badge = true end
    if (record.weekWins or 0) >= 3 then record.champion = true end
    if (record.weekAccurate or 0) >= 5 then record.sharpshooter = true end
    return record
end
return Kit
