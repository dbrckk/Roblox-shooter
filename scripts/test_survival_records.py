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
local queued,writes = {},0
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
assert(p.attrs.IYSurvivalBestCleared==3 and writes==0)
step()
assert(p.attrs.IYSurvivalBestCleared==7 and p.attrs.IYSurvivalBestExtraction==5)
Records.note(p,10,false)
Records.note(p,10,true)
data={cleared=12,extracted=5}
step()
assert(writes==1 and data.cleared==12 and data.extracted==5)
step()
assert(writes==2 and data.cleared==12 and data.extracted==10)
Records.note(p,5,false)
assert(#queued==0 and writes==2)
Records.note(p,13,false)
Players.PlayerRemoving.fire(p)
step()
assert(writes==3 and data.cleared==13 and data.extracted==10)
assert(#queued==0)
print("PASS: stale reads, concurrent records, queued extraction and departing player")
'''
with tempfile.TemporaryDirectory(dir=root) as tmp:
    script = Path(tmp) / "records.luau"
    script.write_text(program, encoding="utf-8")
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(script)], check=True)
