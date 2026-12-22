local Layout=require("../src/shared/TouchLayout")
local Kit=require("../src/shared/OperatorKit")
for _,bad in ipairs({"","1,0,0,0","0,100,0,0","1,-3,4,5","1,2,3,1001","1,2,3,4,5",1,true,{}}) do
    assert(not Kit.valid("Placement",bad))
end
local w,h=900,480
local jump={x=792,y=360,w=82,h=82}
local p=Layout.compute(w,h,"STANDARD",jump)
local function place(value)
    assert(Kit.valid("Placement",value))
    return Layout.place(w,h,p,jump,Kit.decodePlacement(value))
end
assert(place("660,820,830,615"))
assert(p.Fire.x==math.floor(w*.66-p.Fire.w/2+.5))
local fire,aim=p.Fire,p.Aim
for _,blocked in ipairs({"100,700,0,0","920,840,0,0","500,500,0,0","660,820,660,820","660,820,800,250","660,820,980,990"}) do
    assert(not place(blocked),blocked)
    assert(p.Fire==fire and p.Aim==aim,"failed placement changed a pad")
end
Layout.swapAim(p)
assert(p.Fire==aim and p.Aim==fire)
local attempts,accepted=0,0
for _,size in ipairs({{390,260},{568,320},{640,320},{844,390},{960,540},{1280,720},{768,1024}}) do
    local x,y=table.unpack(size)
    for _,preset in ipairs(Layout.PRESETS) do
        local native={x=x-94,y=y-94,w=78,h=78}
        local base=Layout.compute(x,y,preset,native)
        for i=1,1000,27 do
            for j=1,1000,39 do
                local test=table.clone(base)
                attempts+=1
                if Layout.place(x,y,test,native,{i,j,0,0}) then
                    accepted+=1
                    local r=test.Fire
                    assert(Layout.check(x,y,test) and r.x>=x/2)
                    assert(r.x+r.w<=native.x-6 or r.y+r.h<=native.y-6)
                    Layout.swapAim(test)
                    assert(Layout.check(x,y,test))
                else
                    assert(test.Fire==base.Fire and test.Aim==base.Aim)
                end
            end
        end
    end
end
assert(accepted>300)
print("Safe touch placement: ",accepted,"accepted of",attempts,"including resize, jump exclusion and swap")
