-- Keep the native interaction and its existing price. Only personalize the
-- upper caption on the prompts shown to this client; no purchase input here.
local ProximityPromptService=game:GetService("ProximityPromptService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Offer=require(Shared.SurvivalStationOffer)

return function(gui,player)
	local fr=string.sub(string.lower(player.LocaleId),1,2)=="fr"
	local shown={}
	local function refresh(prompt,state)
		local c=player.Character
		local hum=c and c:FindFirstChildOfClass("Humanoid")
		local action=hum and player:GetAttribute("IYSurvivalMember")==true and not c:GetAttribute("IYSurvivalDowned")
			and Offer.get(state.kind,workspace:GetAttribute("IYSurvivalRelayMask"),hum.Health,hum.MaxHealth,
				player:GetAttribute("IYSurvivalArmor"),player:GetAttribute("IYSurvivalPoints"))
		local text=state.frozen or (action and Offer.caption(action,fr) or state.original)
		if prompt.ObjectText~=text then prompt.ObjectText=text end
	end
	local open=ProximityPromptService.PromptShown:Connect(function(prompt)
		local station=prompt.Parent
		local kind=station and station:GetAttribute("TZStationOfferKind")
		if kind=="AID" or kind=="ARMOR" then
			if not shown[prompt] then shown[prompt]={kind=kind,original=prompt.ObjectText} end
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
