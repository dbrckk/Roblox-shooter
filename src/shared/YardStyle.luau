-- Local visual choices. No gameplay values or replicated poses.
local Style = {}
local palettes = {
    YARD = {grade={255,251,244}, sky={204,227,239}, sun={21,12,3}, metal=0.46},
    SORTING = {grade={246,252,255}, sky={202,222,230}, sun={7,15,20}, metal=0.38},
    FOUNDRY = {grade={255,244,233}, sky={234,211,198}, sun={28,11,2}, metal=0.52},
    SKY = {grade={246,251,255}, sky={187,222,252}, sun={10,16,25}, metal=0.43},
    DOCK = {grade={244,255,249}, sky={193,228,222}, sun={9,21,17}, metal=0.48},
}
function Style.palette(arena) return palettes[arena] or palettes.YARD end

-- Local SoundService.AmbientReverb per arena: a cheap audio identity without
-- any new sound asset, network call or gameplay change.
local reverbs = {
    YARD = "ParkingLot",
    SORTING = "StoneRoom",
    FOUNDRY = "Hangar",
    SKY = "Mountains",
    DOCK = "Quarry",
}
function Style.reverb(arena) return reverbs[arena] or reverbs.YARD end

local finishes = {
    {25,"Copper","Cuivre",228,132,72},
    {100,"Black steel","Acier noir",58,74,89},
    {250,"Gold","Or",244,187,59},
    {500,"Prestige","Prestige",53,225,209},
}
function Style.finish(count)
    local current
    for _,tier in ipairs(finishes) do
        if count<tier[1] then return current,tier[1] end
        current=tier
    end
    return current,nil
end

-- Ease into a side view, pause, then settle without affecting the camera.
function Style.inspect(age)
    if age<0 or age>=1.8 then return 0 end
    local x=math.min(1,age/0.55,(1.8-age)/0.48)
    return x*x*(3-2*x)
end
return Style
