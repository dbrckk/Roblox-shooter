-- IRON YARD / pure trust and LOD policy for owner-imported weapon meshes.
-- Imported Roblox assets are optional. Never weaken the playable fallback.
local P={}
P.Required={
    VectorSMG={"IRONYARD_VectorSMG_Static","IRONYARD_VectorSMG_Magazine","IRONYARD_VectorSMG_BoltInset"},
    Pistol={"IRONYARD_Pistol_Static","IRONYARD_Pistol_Slide"},
    Knife={"IRONYARD_Knife_Static"},
    AssaultRifle={"IRONYARD_AssaultRifle_Static",
        "IRONYARD_AssaultRifle_ChargingHandle","IRONYARD_AssaultRifle_Magazine"},
    Shotgun={"IRONYARD_Shotgun_Static","IRONYARD_Shotgun_PumpAction"},
    Sniper={"IRONYARD_Sniper_Static","IRONYARD_Sniper_Bolt"},
}
-- Preserve existing approved two-piece PBR pistols; newer kits carry
-- an independently animated third magazine component, strictly validated.
P.Optional={Pistol={"IRONYARD_Pistol_Magazine"}}
local COMPONENTS={}
for weapon,required in pairs(P.Required) do
    local names={}
    for _,name in ipairs(required) do table.insert(names,name) end
    for _,name in ipairs(P.Optional[weapon] or {}) do table.insert(names,name) end
    COMPONENTS[weapon]=names
end
function P.components(weapon)
    return COMPONENTS[weapon]
end
P.Maps={"ColorMap","NormalMap","RoughnessMap","MetalnessMap"}

local RUNTIME_NAMES={
    IRONYARD_VectorSMG_Magazine="Magazine",
    IRONYARD_VectorSMG_BoltInset="BoltInset",
    IRONYARD_Pistol_Slide="Slide",
    IRONYARD_Pistol_Magazine="Magazine",
    IRONYARD_AssaultRifle_ChargingHandle="ChargingHandle",
    IRONYARD_AssaultRifle_Magazine="Magazine",
    IRONYARD_Shotgun_PumpAction="PumpAction",
    IRONYARD_Sniper_Bolt="Bolt",
}
-- Known source names only: no client-authored data or executable descendants.
function P.runtimeName(meshName)
    return RUNTIME_NAMES[meshName] or "WeaponBody"
end

function P.lod(preset,touch)
    return (preset=="ECO" or (touch==true and preset~="QUALITY"))
        and "LOD1" or "LOD0"
end

-- A desktop/high-quality profile may still use the validated mobile mesh.
-- Keep a mobile profile on its own budget if only the high-cost LOD exists.
function P.alternateLod(requested)
    if requested == "LOD0" then return "LOD1" end
    return nil
end

function P.mapsReady(m)
    if type(m)~="table" then return false end
    for _,k in ipairs(P.Maps) do
        local value=m[k]
        if type(value)~="string" then return false end
        local normalized=string.lower(value):gsub("%s+","")
        if normalized=="" or normalized=="0" or normalized=="rbxassetid://0"
            or normalized=="null" then return false end
    end
    return true
end

-- Blender-authored PBR color maps and the imported MeshPart's base color
-- are a single artist-approved appearance. Career finishes may recolor
-- first-person gloves, sleeves and procedural detail, but must not recolor
-- imported mesh primitives (especially Overlay/transparent map areas).
function P.canRetint(entry)
    return type(entry)=="table" and entry.isPbrMesh~=true
end

function P.namesComplete(weapon,names)
    local required=P.Required[weapon]
    if not required or type(names)~="table" then return false end
    for _,name in ipairs(required) do
        if names[name]~=true then return false end
    end
    return true
end

return P
