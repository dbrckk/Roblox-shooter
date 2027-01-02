-- Optional first-session coaching only. No inputs, rewards, or persistent writes.
local Hints={}
Hints.FIRE_TIME=9
Hints.RELOAD_TIME=5
Hints.LOW_AMMO=.30

function Hints.new()
	return {eligible=false,done=false}
end

function Hints.step(state,ctx)
	if state.done then return nil end
	local stage,wave,now=ctx.stage,ctx.wave,ctx.now
	if ctx.scenario or (state.eligible and (wave>=3 or stage=="DEFEAT" or stage=="EXTRACTED")) then
		state.done=true
		return nil
	end
	if not state.eligible then
		if type(ctx.best)=="number" and ctx.best>0 then state.done=true; return nil end
		if not ctx.playing or wave~=1 or (stage~="PREPARE" and stage~="WAVE") then return nil end
		if ctx.best~=0 or (ctx.records~="LOCAL" and ctx.records~="SAVED") then return nil end
		state.eligible=true
	end
	if not ctx.playing then return nil end
	if stage=="PREPARE" and wave==1 then return "MOVE" end
	if stage=="PREPARE" and wave==2 and ctx.cleared==1 and ctx.bonus>0 then
		return ctx.freeModule and "CHOOSE_MODULE" or "FIRST_PAYOUT"
	end
	if stage~="WAVE" then return nil end
	if wave~=1 then state.done=true; return nil end

	state.liveAt=state.liveAt or now
	if ctx.hit then state.hit=true end
	if ctx.reloading then state.sawReload=true end
	if ctx.suppressed then return nil end
	if not state.sawReload and type(ctx.loaded)=="number" and type(ctx.capacity)=="number"
		and ctx.capacity>0 and ctx.loaded>0 and ctx.loaded/ctx.capacity<=Hints.LOW_AMMO then
		state.reloadAt=state.reloadAt or now
		if now-state.reloadAt<Hints.RELOAD_TIME then return "RELOAD" end
	end
	if not state.hit and not state.sawReload and now-state.liveAt<Hints.FIRE_TIME then return "FIRE" end
	return nil
end

function Hints.input(last,touchOnly)
	if type(last)=="string" and string.match(last,"^Gamepad[1-8]$") then return "PAD" end
	if last=="Touch" or (touchOnly and (last==nil or last=="None" or last=="Focus")) then return "TOUCH" end
	return "MOUSE"
end

local TEXT={
	MOVE={"Bougez et gardez de l’espace", "Move and keep space"},
	FIRE={
		TOUCH={"FIRE · Tirez sur les infectés","FIRE · Shoot the infected"},
		PAD={"RT / R2 · Tirez sur les infectés","RT / R2 · Shoot the infected"},
		MOUSE={"Clic gauche · Tirez sur les infectés","Left click · Shoot the infected"},
	},
	RELOAD={
		TOUCH={"Chargeur bas · Touchez RLD","Low magazine · Tap RLD"},
		PAD={"Chargeur bas · X / Carré","Low magazine · X / Square"},
		MOUSE={"Chargeur bas · R pour recharger","Low magazine · R to reload"},
	},
	CHOOSE_MODULE={"+%d PTS · Module gratuit, au choix","+%d PTS · Free module, optional"},
	FIRST_PAYOUT={"+%d PTS · Soins, armure ou équipement","+%d PTS · Aid, armor or gear"},
}

function Hints.text(hint,input,fr,bonus)
	local selected=TEXT[hint]
	if not selected then return nil end
	if hint=="FIRE" or hint=="RELOAD" then selected=selected[input] or selected.MOUSE end
	local line=selected[fr and 1 or 2]
	if hint=="FIRST_PAYOUT" or hint=="CHOOSE_MODULE" then return line:format(bonus) end
	return line
end
return Hints
