"""Exercise the actual private PERF capture lifecycle with simulated Roblox services."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
overlay = (root / "src/client/PerfOverlay.client.luau").read_text()
sampler = (root / "src/shared/ClientFrameWindow.luau").read_text()
practice = (root / "src/shared/PracticeMode.luau").read_text().replace(
    'local WeaponConfig = if script then require(script.Parent:WaitForChild("WeaponConfig")) else require("./WeaponConfig")',
    'local WeaponConfig = { All = {} }',
)
source = "local FrameWindow=(function()\n" + sampler + "\nend)()\nlocal PracticeMode=(function()\n" + practice + "\nend)()\n" + r"""
local active,currentPreset,capture=true,"ECO",nil
local capturesByPreset, captureNotice, lastTransition={},nil,nil
local PRESETS={"ECO"}
local panel,toggle={},{}
local function clearFrameReadings() end
local function updateLabel() end
local Workspace={CurrentCamera={ViewportSize={X=800,Y=430}},NeonMatchPhase="LIVE"}
local serverNow = 10
function Workspace:GetServerTimeNow() return serverNow end
function Workspace:GetAttribute(key) return self[key] end
local playerGui={GetAttribute=Workspace.GetAttribute}
local player={GetAttribute=Workspace.GetAttribute}
local Players={GetPlayers=function() return {player} end}
local RunService={IsStudio=function() return true end}
local hooks={}
local function signal(name)
    return {Connect=function(_,fn) hooks[name]=fn end}
end
function Workspace:GetAttributeChangedSignal(key) return signal(key) end
Workspace.GetPropertyChangedSignal=Workspace.GetAttributeChangedSignal
Workspace.CurrentCamera.GetPropertyChangedSignal=Workspace.GetPropertyChangedSignal
player.GetAttributeChangedSignal=Workspace.GetAttributeChangedSignal
playerGui.GetAttributeChangedSignal=Workspace.GetAttributeChangedSignal
Players.PlayerAdded=signal("join")
Players.PlayerRemoving=signal("leave")
player.CharacterAdded=signal("respawn")
local report
local game={PlaceVersion=7,GetService=function()
    return {MenuOpened=signal("menu"),WindowFocusReleased=signal("focus"),JSONEncode=function(_,data) report=data return "simulated" end}
end}
"""
source += overlay[overlay.index("local previewCaptures"):overlay.index("local function updateLabel")]
source += overlay[overlay.index("local function practiceScenario"):overlay.index("measure.Activated:Connect")]
source += r"""
local w=FrameWindow.new()
for _=1,240 do FrameWindow.push(w,1/30) end
local stats=FrameWindow.snapshot(w)
beginCapture()
endCapture(stats)
assert(report.comparable and report.studio and report.version==7 and not report.changed)
assert(report.initial.width==800 and report.final.players==1)
assert(captureSummary():find("30.0 FPS",1,true))
assert(captureSummary():find("240 / 0",1,true))
for _,key in ipairs({"IronYardHub","IronYardSettingsOpen","IronYardDuelMenuOpen","menu","focus","join","leave","respawn","ViewportSize","CurrentCamera","IronYardDuelBout","IronYardRangeSession"}) do
    beginCapture()
    hooks[key]()
    hooks[key]()
    endCapture(table.clone(stats))
    assert(report.changed and not report.comparable and report.interruption and capturesByPreset.ECO==stats,key)
end
beginCapture()
Workspace.NeonMatchPhase="RESULTS"
endCapture(table.clone(stats))
assert(report.changed and captureNotice and capturesByPreset.ECO==stats)
playerGui.IronYardHub=true
beginCapture()
endCapture(table.clone(stats))
assert(captureNotice:find("menu") and capturesByPreset.ECO==stats)
for _, scene in ipairs({"HOME/AssaultRifle/0/1x","ARSENAL/AssaultRifle/0/1x","ARSENAL/Sniper/30/1.5x"}) do
    playerGui.IronYardPreviewScene = scene
    local sample = table.clone(stats)
    beginCapture()
    endCapture(sample)
    assert(report.comparable and report.initial.scene == scene)
    assert(previewCaptures[scene].ECO == sample and capturesByPreset.ECO == stats)
    assert(captureSummary():find(scene,1,true))
    beginCapture()
    hooks.IronYardPreviewScene()
    endCapture(table.clone(stats))
    assert(not report.comparable and previewCaptures[scene].ECO == sample)
    playerGui.IronYardSettingsOpen = true
    beginCapture()
    endCapture(table.clone(stats))
    assert(not report.comparable and previewCaptures[scene].ECO == sample)
    playerGui.IronYardSettingsOpen = nil
end
playerGui.IronYardPreviewScene = nil
beginCapture("QUALITY")
endCapture(stats)
assert(not report.comparable and lastTransition.stats==stats and report.fromPreset=="QUALITY")
playerGui.IronYardHub = nil
player.IronYardRangeSession = 1
player.IronYardRangeDrill = "1:1:11000:41000:0:0:0:0"
beginCapture()
serverNow = 12
endCapture(stats)
assert(not report.comparable and report.initial.practiceScenario == "1:COUNTDOWN")
assert(report.final.practiceScenario == "1:LIVE")
beginCapture()
player.IronYardRangeDrill = "1:1:11000:41000:1:1:1:0"
hooks.IronYardRangeDrill()
endCapture(stats)
assert(report.comparable)
beginCapture()
player.IronYardSpar = "ROOKIE · 100 HP"
hooks.IronYardSpar()
player.IronYardSpar = nil
hooks.IronYardSpar()
endCapture(stats)
assert(not report.comparable and report.interruption == "practice")
report=nil
beginCapture()
endCapture(nil,"interrupted")
assert(not report and captureNotice=="interrupted")
"""
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / "capture.luau"
    path.write_text(source)
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(path)], check=True)
