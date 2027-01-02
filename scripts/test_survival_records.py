"""Exercise monotonic survival persistence with controlled save ordering."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "src/server/SurvivalRecords.luau").read_text(encoding="utf-8")
body = src[src.index("local Records = {}"):]
program = r'''
local Plan = require("../src/shared/SurvivalPlan")
local View = require("../src/shared/SurvivalRecordView")
local function card(p) return View.decode(p.attrs[View.ATTRIBUTE]) end
local queued,writes = {},0
local blank=false
local data={cleared=7,extracted=5}
local task={spawn=function(f) table.insert(queued,f) end,wait=function() end}
local function step()
    local f=table.remove(queued,1)
    assert(f,"expected pending request")
    f()
end
local Players={PlayerAdded={},PlayerRemoving={}}
function Players.PlayerAdded:Connect(f) self.fire=f end
function Players.PlayerRemoving:Connect(f) self.fire=f end
function Players:GetPlayers() return {} end
local RunService={IsStudio=function() return false end}
local store={}
local DataStoreService={GetDataStore=function(_,name) assert(name=="IronYardSurvivalRecords_v1");return store end}
function store:GetAsync(key) assert(key=="survivor:4");return data end
function store:UpdateAsync(key,callback)
    assert(key=="survivor:4")
    writes+=1
    if blank then return nil end
    data=callback(data)
    return data
end
local game={BindToClose=function() end}
local p={UserId=4, Parent=Players, attrs={}}
function p:SetAttribute(k,v) self.attrs[k]=v end
''' + "local Records = (function()\n" + body + "\nend)()\n" + r'''
Records.start()
Players.PlayerAdded.fire(p)
Records.note(p,3,false)
assert(p.attrs.IYSurvivalBestCleared==3 and writes==0 and card(p).status=="LOADING" and not card(p).known)
step()
assert(p.attrs.IYSurvivalBestCleared==7 and p.attrs.IYSurvivalBestExtraction==5 and not card(p))
Records.note(p,10,false)
Records.note(p,10,true)
assert(card(p).kind=="EXTRACTION" and card(p).status=="SAVING")
data={cleared=12,extracted=5}
step()
assert(writes==1 and data.cleared==12 and data.extracted==5)
step()
assert(writes==2 and data.cleared==12 and data.extracted==10)
assert(card(p).status=="SAVED" and card(p).value==10 and card(p).known)
assert(View.caption(card(p),true)=="Extraction 10 · Record sauvegardé")
Records.beginRound()
assert(not card(p))
Records.note(p,5,false)
assert(#queued==0 and writes==2)
Records.note(p,13,false)
assert(card(p).kind=="WAVE" and card(p).status=="PENDING")
blank=true
Records.flushRound()
step()
assert(writes==4 and p.attrs.IYSurvivalRecordStatus=="OFFLINE" and data.cleared==12)
assert(card(p).status=="OFFLINE" and View.caption(card(p),true)=="Vague 13 · Non sauvegardé")
blank=false
Players.PlayerRemoving.fire(p)
step()
assert(writes==5 and data.cleared==13 and data.extracted==10)
assert(#queued==0)
local localCard=View.pick({cleared=3,extracted=0},{cleared=1,extracted=0},{cleared=3,extracted=0},
    {cleared=0,extracted=0},"LOCAL",false)
assert(View.caption(localCard,true)=="Vague 3 · Record de session")
assert(not View.decode("WAVE,10001,SAVED,1"))
print("PASS: late loads, concurrent records, saved extraction, round reset, write without confirmation and recovery")
'''
with tempfile.TemporaryDirectory(dir=root) as tmp:
    script = Path(tmp) / "records.luau"
    script.write_text(program, encoding="utf-8")
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(script)], check=True)
