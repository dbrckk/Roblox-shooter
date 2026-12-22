local League={}
League.names={"FER","ACIER","TITANE","PLATINE","ÉLITE","VANGUARD"}
function League.season(time) return math.floor(time/(90*86400)) end
function League.division(elo,games)
    if games<10 then return string.format("PLACEMENT %d/10",games) end
    return League.names[math.clamp(2+math.floor((elo-900)/200),1,6)]
end
function League.change(a,b,result)
    return math.round(32*(result-1/(1+10^((b-a)/400))))
end
function League.apply(old,match)
    local data=old or {season=match.season,elo=1000,history={},games=0}
    if data.season>match.season then return data end
    if data.season<match.season then
        data={season=match.season,elo=1000,history={},games=0,
            title=data.games>=10 and League.division(data.elo,data.games) or data.title}
    end
    for _,row in ipairs(data.history) do if row.id==match.id then return data end end
    data.games+=1
    data.elo=math.max(0,data.elo+match.delta)
    table.insert(data.history,1,match)
    if #data.history>20 then table.remove(data.history) end
    return data
end
return League
