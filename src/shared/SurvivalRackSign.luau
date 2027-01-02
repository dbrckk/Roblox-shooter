-- Original dock inventory marks, expressed in the sign's 64×64 coordinate grid.
-- Different outlines remain recognizable without color or premium imported meshes.
local Sign={}
local ORDER={"Revolver","VectorSMG","Shotgun","Marksman","Sniper"}
local DESIGNS={
	Revolver={color={255,192,109},marks={{32,32,31,31,45},{32,32,7,7,0,true}}},
	VectorSMG={color={108,229,210},marks={{19,32,9,30,22},{32,32,9,38,22},{45,32,9,46,22}}},
	Shotgun={color={255,154,124},marks={{32,24,44,8,0},{32,40,44,8,0}}},
	Marksman={color={202,179,255},marks={{32,32,26,26,45},{32,32,10,49,0},{32,32,49,10,0}}},
	Sniper={color={164,210,255},marks={{9,32,6,27,0},{55,32,6,27,0},{32,32,46,5,0},{32,32,8,8,0}}},
}
function Sign.get(id) return DESIGNS[id] end
function Sign.order() return table.clone(ORDER) end
return Sign
