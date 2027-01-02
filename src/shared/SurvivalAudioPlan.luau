-- Isolated sound-effect cues made from Roblox's bundled game samples.
local Plan={}
Plan.FRESH=.72
Plan.SUPPLY_NOTICE_SECONDS=2.6
Plan.PROFILES=table.freeze({
	BREAKER={range=70,near=12,layers={{"bass.wav",.34,.72},{"metalstone.mp3",.16,.83}}},
	PHASER={range=77,near=13,layers={{"icemetal.mp3",.24,1.30},{"snap.wav",.14,1.58}}},
	AID={layers={{"electronicpingshort.wav",.14,1.28},{"snap.wav",.08,1.27}}},
	ARMOR={layers={{"metal.mp3",.18,1.35},{"electronicpingshort.wav",.10,.96}}},
	EXTRACT={layers={{"electronicpingshort.wav",.21,.81},{"plasticice.mp3",.10,.84}}},
})

function Plan.take(stamp,observed,now,enabled)
	-- Record fresh and stale events alike; unmuting or joining range never replays one.
	if type(stamp)~="number" or stamp~=stamp or stamp==math.huge or stamp==-math.huge
		or (observed and stamp<=observed) then return observed,false end
	local age=now-stamp
	-- Replication and clocks may differ by a fraction of a tick.
	if age<-.15 then return observed,false end
	return stamp, enabled==true and age<=Plan.FRESH
end

function Plan.cue(kind,distance)
	local cue=Plan.PROFILES[kind]
	if not cue then return nil end
	if cue.range and (type(distance)~="number" or distance<0 or distance>=cue.range) then return nil end
	return cue
end
return Plan
