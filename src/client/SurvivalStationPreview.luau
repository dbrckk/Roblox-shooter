-- Keep the native interaction and its existing price. Only personalize the
-- upper caption on the prompts shown to this client; no purchase input here.
local ProximityPromptService=game:GetService("ProximityPromptService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Offer=require(Shared.SurvivalStationOffer)
local Plan=require(Shared.SurvivalPlan)
local Rack=require(Shared.SurvivalRackOffer)

return function(gui,player)
	local fr=string.sub(string.lower(player.LocaleId),1,2)=="fr"
	local shown={}
	local function refresh(prompt,state)
		local c=player.Character
		local hum=c and c:FindFirstChildOfClass("Humanoid")
		local caption
		if hum and hum.Health>0 and player:GetAttribute("IYSurvivalMember")==true and not c:GetAttribute("IYSurvivalDowned") then
			local points=player:GetAttribute("IYSurvivalPoints")
			if state.kit then
				local quote=Rack.get(state.kit,player:GetAttribute(Plan.kitAttribute(state.kit))==true,points)
				if quote then caption=Rack.caption(quote,fr) end
			else
				local quote=Offer.get(state.kind,workspace:GetAttribute("IYSurvivalRelayMask"),hum.Health,hum.MaxHealth,
					player:GetAttribute("IYSurvivalArmor"),points)
				if quote then caption=Offer.caption(quote,fr) end
			end
		end
		local text=state.frozen or caption or state.original
		if prompt.ObjectText~=text then prompt.ObjectText=text end
	end
	local open=ProximityPromptService.PromptShown:Connect(function(prompt)
		local station=prompt.Parent
		local kind=station and station:GetAttribute("TZStationOfferKind")
		local kit=station and station:GetAttribute("TZRackOfferId")
		if kind=="AID" or kind=="ARMOR" or Rack.name(kit) then
			if not shown[prompt] then shown[prompt]={kind=kind,kit=kit,original=prompt.ObjectText} end
			refresh(prompt,shown[prompt])
		end
	end)
	local closed=ProximityPromptService.PromptHidden:Connect(function(prompt)
		local state=shown[prompt]
		if not state then return end
		shown[prompt]=nil
		if prompt.Parent then prompt.ObjectText=state.original end
	end)
	local hold=ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt,operator)
		local state=shown[prompt]
		if state and operator==player then
			refresh(prompt,state)
			state.frozen=prompt.ObjectText
		end
	end)
	local release=ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt,operator)
		local state=shown[prompt]
		if state and operator==player then state.frozen=nil; refresh(prompt,state) end
	end)
	task.spawn(function()
		while gui.Parent do
			for prompt,state in pairs(shown) do
				if prompt.Parent then refresh(prompt,state) else shown[prompt]=nil end
			end
			task.wait(next(shown) and .15 or .40)
		end
		for prompt,state in pairs(shown) do
			if prompt.Parent then prompt.ObjectText=state.original end
		end
		open:Disconnect(); closed:Disconnect(); hold:Disconnect(); release:Disconnect()
	end)
end
