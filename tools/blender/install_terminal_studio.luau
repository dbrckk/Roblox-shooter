local batch=require(game:GetService("ServerScriptService").Server.SurvivalBatchInstall)
local rows=batch.install(game:GetService("Selection"):Get())
local success=0
for _,row in ipairs(rows) do
	if row.ok then success+=1; print("OK",row.model,row.message)
	else warn("ÉCHEC",row.model,row.message) end
end
print(("TERMINAL ZÉRO : %d / %d modèles préparés"):format(success,#rows))
