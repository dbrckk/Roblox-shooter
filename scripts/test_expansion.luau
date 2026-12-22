local Kit=require("../src/shared/OperatorKit")
local W=require("../src/shared/WeaponConfig")
local Feel=require("../src/shared/WeaponFeelProfile")
local Plan=require("../src/shared/DuelSpawnPlan")
local Exchange=require("../src/shared/QueueExchange")
local Queue=require("../src/shared/DuelQueue")
local League=require("../src/shared/League")
local O=require("../src/shared/SessionObjectives")
local Layout=require("../src/shared/TouchLayout")
local Practice=require("../src/shared/PracticeMode")
local Feedback=require("../src/shared/CrosshairFeedbackPolicy")
local mode=Practice.OPEN_DRILL
for _,id in ipairs(W.All) do
    mode=Practice.nextDrillMode(mode)
    assert(mode==id and Practice.validDrillMode(mode) and #Practice.drillLabel(mode)>0)
    assert(Feedback.kick(id,0,false)>0)
end
assert(Practice.nextDrillMode(mode)==Practice.OPEN_DRILL)
assert(#W.All==8 and #W.Order==5)
for _,id in ipairs(W.All) do
    local config=W.get(id)
    assert(config and Feel.get(id) and config.fireCooldown>0 and config.range>0)
    if id~="Knife" then
        assert(config.magazineSize and config.reloadSeconds>0 and #config.soundLayers>0)
        local shots=math.ceil(100/(config.damage*(config.pellets or 1)))
        local ttk=(shots-1)*config.fireCooldown
        assert((config.pellets and ttk==0) or (ttk>0.3 and ttk<=1.2))
        print(id,"body TTK (full damage, all pellets)",ttk)
    end
end
for key,v in pairs(Kit.defaults) do assert(Kit.valid(key,v)) end
for _,v in ipairs({0/0,math.huge,"3",false,{},-1,4}) do assert(not Kit.valid("Slot",v)) end
assert(not Kit.valid("XP",1234))
for i=1,3 do
    local p={GetAttribute=function(_,key) if key=="KitSlot" then return i end end}
    local seen={}
    for _,id in ipairs(W.Order) do
        local chosen=Kit.slot(p,id)
        assert(not seen[chosen] and W.isValid(chosen))
        seen[chosen]=true
    end
    assert(seen.Knife and seen[Kit.defaults["Main"..i]] and seen[Kit.defaults["Side"..i]])
end
local roles=require("../src/shared/WeaponPartMotionRole")
for _,name in ipairs({"Cylinder","Chamber","Flute"}) do
    assert(roles.classify("Revolver",name)==roles.REVOLVER_DRUM)
    assert(roles.classify("Marksman",name)==roles.STATIC)
end
assert(Kit.week(4*86400)==Kit.week(4*86400-1)+1)
local weekly=Kit.credit({}, {weekWins=3,weekAccurate=5},8)
assert(weekly.champion and weekly.sharpshooter)
Kit.credit(weekly,{},9)
Kit.credit(weekly,{weekWins=1,weekAccurate=1,Shots=10},8)
assert(weekly.weekWins==0 and weekly.weekAccurate==0 and weekly.Shots==10)
assert(weekly.champion and weekly.sharpshooter)
local s=Kit.credit({}, {weekKills=30,Best=4,Shots=2},8)
Kit.credit(s,{weekKills=1,Best=2,Shots=4},9)
Kit.credit(s,{weekKills=2,Best=6},8)
assert(s.badge and s.weekKills==1 and s.Best==6 and s.Shots==6)
local objectives=O.forDay(nil,15)
for _,id in ipairs(W.All) do objectives=O.eliminate(objectives,15,id) end
assert(O.decode(O.encode(objectives)).weapons==255 and O.weaponCount(255)==8)
for _,w in ipairs({260,320,480,740,1024}) do
    for _,h in ipairs({210,360,600}) do
        for _,preset in ipairs(Layout.PRESETS) do
            local buttons=Layout.compute(w,h,preset)
            local before=buttons.Fire
            Layout.swapAim(buttons)
            assert(buttons.Aim==before and Layout.check(w,h,buttons))
        end
    end
end
local all={}
for i=1,12 do all[i]=true end
for _,old in ipairs({"YARD","SORTING","FOUNDRY","SKY","DOCK"}) do
    local options=Plan.options(old,"job2",2)
    assert(#options==3 and not table.find(options,old))
    assert(Plan.winner(options,{},{1,2})==options[1])
    assert(Plan.winner(options,{[1]=options[2],[2]=options[3]},{1,2})==options[2])
    assert(Plan.winner(options,{[1]=options[3],[2]=options[3]},{1})==options[3])
    for _,arena in ipairs(options) do
        local a,b=Plan.select(all,1,arena)
        local x,y=Plan.select(all,2,arena)
        assert(a==y and b==x and Plan.padLabel(a,arena))
        local team,reverse=Plan.selectTeams(all,1,arena),Plan.selectTeams(all,2,arena)
        assert(team[1]==reverse[2] and team[3]==reverse[4])
        assert(not Plan.selectTeams({},3,arena))
    end
end
local function ticket(job,key,ids) return {job=job,key=key,ids=ids} end
for _,size in ipairs({1,2}) do
    local a=ticket("a","one",size==1 and {1} or {1,3})
    local b=ticket("b","two",size==1 and {2} or {2,4})
    local board=Exchange.step(nil,"a",{a},0)
    board=Exchange.step(board,"b",{b},1)
    assert(not Exchange.roster(board,"two",1),"Reservation requires two confirmations")
    board=Exchange.step(board,"a",{a},2)
    local ids=Exchange.roster(board,"two",2)
    assert(#ids==size*2)
    for i,id in ipairs(ids) do assert(i==id) end
    assert(not Exchange.roster(board,"one",2))
    board.one.offer,board.two.offer="reserved","reserved"
    local accepted={one=table.clone(board.one),two=table.clone(board.two)}
    accepted=Exchange.step(accepted,"b",{b},3)
    assert(not accepted.one.code and not accepted.two.code,"Leader cannot confirm its own room")
    accepted=Exchange.step(accepted,"a",{a},4)
    assert(accepted.one.code=="reserved" and accepted.two.code=="reserved")
    accepted=Exchange.step(accepted,"a",{},5)
    assert(accepted.two.code=="reserved","Second party must still see the accepted room")
    board=Exchange.step(board,"a",{},3)
    assert(not board.two.offer and not board.two.code,"Withdrawn party cannot authorize travel")
    assert(not Exchange.roster(board,"two",3))
    assert(not next(Exchange.step(board,"b",{},40)))
end
local a=ticket("a","a",{1})
local b=ticket("b","b",{1})
local board=Exchange.step(Exchange.step(nil,"a",{a},1),"b",{b},2)
assert(not board.b.peer,"Duplicate identity")
local entries={{rated=true},{},{rated=true}}
local first,second=Queue.pair(entries,{1,2,3},function() return true end)
assert(first==1 and second==3)
assert(League.change(1000,1000,1)==16 and League.change(1000,1000,0)==-16)
local data
for i=1,10 do
    local match={id=tostring(i),season=4,delta=16}
    data=League.apply(data,match)
    data=League.apply(data,match)
    assert(data.games==i)
end
assert(data.elo==1160 and League.division(1160,10)=="TITANE")
data=League.apply(data,{id="next",season=5,delta=-16})
assert(data.games==1 and data.title=="TITANE" and data.elo==984)
print("Expansion: weapons, kits, weekly progress, layouts, voting, cross-server queue and league passed")

local Language=require("../src/shared/MatchLanguage")
local reader={LocaleId="fr-fr",GetAttribute=function(self,key) return self[key] end}
for _,id in ipairs({"YARD","SORTING","DOCK","SKY","FOUNDRY"}) do
    local pads=Plan.small(id) and Plan.SortingBay.pads or Plan.PADS
    local clear={}
    for i,pad in ipairs(pads) do
        clear[i]=true
        local label=Plan.padLabel(i,id)
        reader.KitLanguage="FR"
        local fr=Language.text(reader,label)
        assert(fr~=label and utf8.len(fr)<=26,label)
        reader.KitLanguage="EN"
        assert(Language.text(reader,label)==label)
        if Plan.halls[id] then
            assert(fr:find(pad.z>0 and "SUD" or "NORD"))
            assert(fr:find(pad.x<0 and "01" or pad.x>0 and "02" or "CENTRE"))
        end
    end
    if Plan.halls[id] then
        for bout=1,5,2 do
            local team=Plan.selectTeams(clear,bout,id)
            local swapped=Plan.selectTeams(clear,bout+1,id)
            for i,index in ipairs(team) do
                local a,b=pads[index],pads[swapped[i]]
                assert(a.x==-b.x and a.z==-b.z)
                assert(Plan.padLabel(index,id)~=Plan.padLabel(swapped[i],id))
            end
        end
    end
end

local shell=W.get("Shotgun")
assert(W.shotCeiling(shell,0,false)==104 and W.shotCeiling(shell,0,true)==128)
assert(W.shotCeiling(shell,5,false)==102 and W.shotCeiling(shell,115,false)==47)
for _,id in ipairs(W.All) do
    local def=W.get(id)
    assert(W.shotCeiling(def,def.range+1,false)==0)
    local last=math.huge
    for d=0,def.range do
        local body=W.shotCeiling(def,d,false)
        assert(body>0 and body<=last and W.shotCeiling(def,d,true)>=body)
        last=body
    end
end

reader.KitLanguage="FR"
reader[Practice.ATTRIBUTE]=3
reader[Practice.STATS_ATTRIBUTE]="3:1:1:1:0"
local function localize(key) return Language.text(reader,key) end
local shot={weaponId="Sniper",rangeSession=3,rangeRevision=0,rangeDrill=0,rangePower=82,damage=10,distance=45.7}
local sample=Practice.packImpact(shot)
assert(Practice.impactLabel(reader,sample,localize)=="Sniper · 46 STUDS · 82 DÉG · −10 PV")
shot.weaponId,shot.rangePower,shot.damage,shot.rangeRemoved="Shotgun",55,80,40
sample=Practice.packImpact(shot)
assert(Practice.impactLabel(reader,sample,localize)=="B-8 · 46 STUDS · 55 DÉG · −40 PV")
reader[Practice.STATS_ATTRIBUTE]="3:0:0:0:1"
assert(not Practice.impactLabel(reader,sample,localize))
reader[Practice.ATTRIBUTE]=5
reader[Practice.STATS_ATTRIBUTE]="5:1:1:0:0"
assert(not Practice.impactLabel(reader,sample,localize))

-- A fresh timed drill replaces the target set without resetting session totals.
reader[Practice.ATTRIBUTE] = 3
reader[Practice.STATS_ATTRIBUTE] = "3:1:1:1:0"
reader[Practice.DRILL_ATTRIBUTE] = "3:2:1000:31000:0:0:0:0"
assert(not Practice.impactLabel(reader, sample, localize))
shot.rangeDrill = 2
assert(Practice.impactLabel(reader, Practice.packImpact(shot), localize))
reader[Practice.DRILL_ATTRIBUTE] = nil

local weekTime=9*86400
local progress={Recordweek=Kit.week(weekTime),RecordweekKills=14,RecordweekWins=1,RecordweekAccurate=4}
local weeklyPlayer={GetAttribute=function(_, key) return progress[key] end}
local upcoming,count=Kit.nextWeeklyGoal(weeklyPlayer,weekTime)
assert(upcoming.key=="weekAccurate" and count==4)
progress.Recordsharpshooter=true
assert(Kit.nextWeeklyGoal(weeklyPlayer,weekTime).key=="weekKills")
local expired,reset=Kit.nextWeeklyGoal(weeklyPlayer,weekTime+604800)
assert(expired.key=="weekKills" and reset==0)
