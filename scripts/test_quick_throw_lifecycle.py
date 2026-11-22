"""Run the real quick throw, fire admission and equip callbacks in Luau."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
source = (ROOT / "src/client/init.client.luau").read_text(encoding="utf-8")


def section(start, end):
    first = source.index("local function " + start + "(")
    return source[first:source.index("local function " + end + "(", first)]


fixture = r"""
local currentWeaponId = "Pistol"
local ammoByWeapon, lastLocalFire = {}, {}
local nextLocalGlobalFireAt = 0
local pendingReadyAt, quickThrowReturn, resumeHeldAutomaticFire
local scoped = false
local applyTouchDrag
local now = 10
local os = {clock = function() return now end}
local player = {UserId = 1, Character = {}}
local playerGui = {GetAttribute = function() return true end}
local workspace = {attributes = {NeonMatchPhase = "LIVE", IronYardFireEpoch = 1}}
function workspace:GetAttribute(name) return self.attributes[name] end
local blocked, cameraAvailable = false, true
local function combatInputBlocked() return blocked end
local function getCharacterParts() return player.Character, {Health = 100} end
local function getAimRay()
    if cameraAvailable then return {Origin = {}, Direction = {Unit = {}}} end
end
local function refreshTouchSelection() end
local function requestReload() end
local function setScoped(value) scoped = value end
local PracticeMode = {active = function() return false end, drill = function() end,
    lockedDrillWeapon = function() end, session = function() return 0 end}
local ShotResponseMetrics = {cancelPose = function() end, start = function() end}
local FireEpochPolicy = {valid = function(value) return type(value) == "number" end}
local WeaponSpreadPolicy = {RESET_SECONDS = 0.38}
local AutomaticFireCadence = {isAutomatic = function(weapon) return weapon and weapon.automatic end}
local noop = function() end
local hud = {setWeapon = noop, setAmmo = noop, registerPredictedShot = noop}
local visuals = {setWeapon = noop, setReloading = noop, kick = noop, playFireSound = noop}
local movementAudio = {duckForShot = noop}
local sent, callbacks = {}, {}
local remotes = {
    EquipWeapon = {FireServer = function(_, id) table.insert(sent, "equip:" .. id) end},
    FireWeapon = {FireServer = function(_, message) table.insert(sent, "shot:" .. message.weaponId) end},
}
local task = {delay = function(_, callback) table.insert(callbacks, callback) end}
"""

checks = r"""
cameraAvailable = false
quickThrowKnife()
assert(currentWeaponId == "Pistol" and #sent == 0 and #callbacks == 0, "A throw without a camera cannot change weapons")
cameraAvailable = true
workspace.attributes.NeonMatchPhase = "DUEL_PREP"
quickThrowKnife()
assert(currentWeaponId == "Pistol" and #sent == 0, "A throw outside combat cannot change weapons")
workspace.attributes.NeonMatchPhase = "LIVE"
quickThrowKnife()
assert(table.concat(sent, ",") == "equip:Knife,shot:Knife")
assert(#callbacks == 1 and currentWeaponId == "Knife")
callbacks[1]()
assert(currentWeaponId == "Pistol" and sent[3] == "equip:Pistol")

now += 1
quickThrowKnife()
equipWeapon("Knife")
callbacks[2]()
assert(currentWeaponId == "Knife", "Explicitly selecting the knife cancels the automatic return")

equipWeapon("Pistol")
now += 1
quickThrowKnife()
equipWeapon("Sniper")
callbacks[3]()
assert(currentWeaponId == "Sniper", "An old callback cannot overwrite a new explicit selection")

now += 1
quickThrowKnife()
restoreQuickThrow(quickThrowReturn)
assert(currentWeaponId == "Sniper")
local count = #sent
callbacks[4]()
assert(#sent == count, "A context reset resolves the temporary slot just once")
print("IRON YARD quick throw: admitted only with a valid shot, manual selection and context cancellation OK")
"""

with TemporaryDirectory() as directory:
    path = Path(directory) / "quick-throw.luau"
    weapons = (ROOT / "src/shared/WeaponConfig.luau").read_text(encoding="utf-8")
    path.write_text("local WeaponConfig = (function()\n" + weapons + "\nend)()\n" + fixture
                    + section("equipWeapon", "syncDrillWeapon")
                    + section("fireWeapon", "applyAirControl") + checks, encoding="utf-8")
    subprocess.run([str(Path(sys.argv[1]).resolve()), str(path)], check=True)
