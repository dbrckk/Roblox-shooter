#!/usr/bin/env python3
"""Static contract for local-only crosshair personalization.

Verifies the pure policy, the HUD wiring and the SET page rectangles without
running Roblox. Geometry is the same arithmetic the panel uses, evaluated for
the touch (380 px) and desktop (361 px) panel heights.
"""
from pathlib import Path

root = Path(__file__).resolve().parents[1]


def read(name):
    return (root / name).read_text(encoding="utf-8")


hud = read("src/client/HudController.luau")
policy = read("src/shared/CrosshairStylePolicy.luau")
test = read("scripts/test_crosshair_style_policy.luau")
workflow = read(".github/workflows/rojo-build.yml")

# --------------------------------------------------------------------------
# 1. Pure policy data: exact palette, gaps, branch lengths, dot, contour.
# --------------------------------------------------------------------------
for needle in (
    'name = "BONE"', "{ 247, 244, 235 }",
    'name = "AMBER"', "{ 240, 201, 120 }",
    'name = "MINT"', "{ 176, 232, 192 }",
    'name = "CYAN"', "{ 150, 218, 235 }",
    'name = "CRIMSON"', "{ 245, 140, 132 }",
    "local OUTLINE = { 31, 37, 36 }",
    'name = "TIGHT", gap = 9, length = 10',
    'name = "STANDARD", gap = 15, length = 12',
    'name = "WIDE", gap = 21, length = 14',
    "local THICKNESS = 2",
    "local DOT_SIZE = 3",
    "local LABELS = { color = \"COLOR\", gap = \"GAP\", dot = \"CENTER DOT\" }",
):
    assert needle in policy, f"Crosshair palette/geometry missing: {needle}"

for function in ("Policy.style(", "Policy.count(", "Policy.labels(",
                 "Policy.defaults(", "Policy.nextIndex("):
    assert "function " + function in policy, f"Policy API missing: {function}"

# The policy must not touch the engine, the network or gameplay state.
for forbidden in ("game:GetService", "Instance.new", "Color3", "UDim2",
                  "Vector2", "FireServer", "FireClient", "RemoteEvent",
                  "RunService", "GetAttribute", "SetAttribute", "require("):
    assert forbidden not in policy, (
        f"Crosshair policy must stay pure (found {forbidden!r})")

assert "colorIndex" in policy and "gapIndex" in policy and "dotIndex" in policy
print("CrosshairStylePolicy: palette, gaps, dot and pure API: OK")

# --------------------------------------------------------------------------
# 2. HUD wiring: policy-driven bars, attributes, signals, respawn repaint.
# --------------------------------------------------------------------------
for needle in (
    'WaitForChild("Shared"):WaitForChild("CrosshairStylePolicy")',
    'local CROSSHAIR_COLOR_ATTRIBUTE = "IronYardCrosshairColor"',
    'local CROSSHAIR_GAP_ATTRIBUTE = "IronYardCrosshairGap"',
    'local CROSSHAIR_DOT_ATTRIBUTE = "IronYardCrosshairDot"',
    "local CROSSHAIR_ATTRIBUTES = { CROSSHAIR_COLOR_ATTRIBUTE, CROSSHAIR_GAP_ATTRIBUTE, CROSSHAIR_DOT_ATTRIBUTE }",
    "for _, attribute in ipairs(CROSSHAIR_ATTRIBUTES) do",
    "GetAttributeChangedSignal(attribute):Connect(function()",
    "function HudController:_applyCrosshairStyle()",
    "CrosshairStyle.style(",
    "for _, spec in ipairs(style.lines) do",
    "line.Size = UDim2.fromOffset(spec.w, spec.h)",
    "for index, line in ipairs(self.crosshairLines) do",
    "self.crosshairDot.Visible = style.center.visible",
    "self.adsDot.BackgroundColor3 = color",
    "updateCrosshair(self.lastMoveAmount or 0, self.lastRunning == true)",
    "self.reticleBaseRadius = CrosshairFeedback.radius(weaponId, 0, false, 0)",
    "local radius = self.crosshairStyle.gap + motionRadius - baseline",
    "local motionRadius = CrosshairFeedback.radius(",
    "self.lastMoveAmount = moving",
    "self.lastRunning = running == true",
):
    assert needle in hud, f"Crosshair HUD wiring missing: {needle}"

# Defaults are normalized before the first paint, including invalid values.
for needle in (
    "local initialCrosshair = CrosshairStyle.style(",
    "player:SetAttribute(CROSSHAIR_COLOR_ATTRIBUTE, initialCrosshair.colorIndex)",
    "player:SetAttribute(CROSSHAIR_GAP_ATTRIBUTE, initialCrosshair.gapIndex)",
    "player:SetAttribute(CROSSHAIR_DOT_ATTRIBUTE, initialCrosshair.dotIndex)",
):
    assert needle in hud, f"Crosshair defaults missing: {needle}"

# Respawn repaint on the existing CharacterAdded connection.
respawn = hud.split("player.CharacterAdded:Connect(function(character)", 1)[1].split(
    "end)", 1)[0]
assert "self:_bindHealth(character)" in respawn
assert "self:_applyCrosshairStyle()" in respawn, (
    "Respawn must repaint the chosen crosshair")

# The four bars and the ADS point must not hardcode the old 15/12 geometry.
assert "UDim2.fromOffset(2, 12)" not in hud, "Legacy hardcoded crosshair bar"
assert "UDim2.fromOffset(12, 2)" not in hud, "Legacy hardcoded crosshair bar"
assert "UDim2.new(0.5, 0, 0.5, -15)" not in hud, "Legacy hardcoded gap"
assert "UDim2.new(0.5, -15, 0.5, 0)" not in hud, "Legacy hardcoded gap"
assert "line.BackgroundColor3 = Color3.fromRGB(247, 244, 235)" not in hud, (
    "Crosshair color must come from the policy")
print("HudController: attributes, signals, respawn and policy geometry: OK")

# --------------------------------------------------------------------------
# 3. SET entry point and sub-page.
# --------------------------------------------------------------------------
assert hud.count("self:_makeStepper(crosshairPage,") == 3, (
    "The CROSSHAIR page owns exactly three steppers")
for needle in (
    'local crosshairButton = makeButton(settingsPage, "CrosshairCustomization", "CROSSHAIR  ›",\n'
    '        UDim2.fromOffset(22, 40), UDim2.fromOffset(140, 28))',
    'self:_makeStepper(crosshairPage, "COLOR",\n        UDim2.fromOffset(22, 68)',
    'self:_makeStepper(crosshairPage, "GAP",\n        UDim2.fromOffset(22, 112)',
    'self:_makeStepper(crosshairPage, "CENTER DOT",\n        UDim2.fromOffset(22, 156)',
    'preview.Position = UDim2.fromOffset(22, 202)',
    'preview.Size = UDim2.fromOffset(296, 96)',
    'local crosshairBack = makeButton(crosshairPage, "Back", "BACK TO SETTINGS",',
    "local function setCrosshairOpen(open)",
    "crosshairPage.Visible = open",
    "settingsPage.Visible = not open",
    "collectionButton.Visible = not open",
    "GuiService.SelectedObject = open and crosshairBack or crosshairButton",
    "if self.settingsOpen and crosshairPage.Visible then setCrosshairOpen(false) end",
):
    assert needle in hud, f"CROSSHAIR page wiring missing: {needle}"

# COLLECTION must remain reachable and functional.
assert 'collectionButton.Text = open and "SETTINGS" or "COLLECTION"' in hud
assert 'self:_buildFinishCollection(collectionPage)' in hud

# No new frame loops, remotes or gameplay writes in the HUD.
assert "RenderStepped:Connect" not in hud and "BindToRenderStep" not in hud, (
    "Crosshair personalization must not add a frame loop")
assert "RunService" not in hud, "Crosshair personalization must not add a frame loop"
assert "RemoteEvent" not in hud and "FireClient" not in hud, (
    "Crosshair personalization stays local: no remote")
# The pre-existing Kit preference save is the only remote allowed in the HUD;
# crosshair attributes must never be routed through it.
remote_block = hud.split("local function saveSetting", 1)[1].split("function HudController", 1)[0]
assert "FireServer" in remote_block and 'FindFirstChild("IronYardKit")' in remote_block, (
    "Kit preference save remote missing")
assert "Crosshair" not in remote_block and "CROSSHAIR" not in remote_block, (
    "Crosshair personalization must never reach the Kit remote")
print("SET: CROSSHAIR entry, three steppers, preview and BACK: OK")

# --------------------------------------------------------------------------
# 4. Panels stay inside 340x380 (touch) and 340x361 (desktop).
# --------------------------------------------------------------------------
def rect(x, y, w, h):
    return (x, y, w, h)


def overlaps(a, b):
    return a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and \
        a[1] < b[1] + b[3] and b[1] < a[1] + a[3]


def contains(explanation, outer, inner):
    assert inner[0] >= 0 and inner[1] >= 0, f"{explanation}: negative origin"
    assert inner[0] + inner[2] <= outer[0], f"{explanation}: horizontal overflow"
    assert inner[1] + inner[3] <= outer[1], f"{explanation}: vertical overflow"


PANEL_W = 340
CROSSHAIR_BUTTON = rect(22, 40, 140, 28)
COLLECTION = rect(173, 12, 104, 32)
TITLE = rect(22, 14, 150, 24)
CLOSE = rect(PANEL_W - 56, 12, 42, 42)
# Tie the arithmetic above to the actual SET source rectangles.
for needle in (
    'local title = makeText(panel, "Title", "SETTINGS", UDim2.fromOffset(22, 14), UDim2.fromOffset(150, 24), 18)',
    'local closeButton = makeButton(panel, "Close", "X", UDim2.new(1, -56, 0, 12), UDim2.fromOffset(42, 42))',
    'local collectionButton = makeButton(panel, "Collection", "COLLECTION",\n'
    '        UDim2.fromOffset(173, 12), UDim2.fromOffset(104, 32))',
    "UDim2.fromOffset(22, 68), 60, 100, 5",
    "UDim2.fromOffset(22, 110), 1, #TouchLayout.PRESETS",
    "UDim2.fromOffset(22, 152), 1, 3, 1",
    "UDim2.fromOffset(22, 115), 0.3, 2.5, 0.1",
    "UDim2.fromOffset(22, touch and 194 or 163)",
    "UDim2.fromOffset(22, touch and 236 or 211)",
    "UDim2.fromOffset(22, touch and 278 or 259)",
):
    assert needle in hud, f"SET layout constant drifted: {needle}"
assert not overlaps(CROSSHAIR_BUTTON, COLLECTION), "CROSSHAIR collides with COLLECTION"
assert not overlaps(CROSSHAIR_BUTTON, CLOSE), "CROSSHAIR collides with the close button"
assert not overlaps(CROSSHAIR_BUTTON, TITLE), "CROSSHAIR collides with the title"

TOUCH_ROWS = [(68, "FOV"), (110, "BUTTON SIZE"), (152, "FIRE DRAG"),
              (194, "GRAPHICS"), (236, "HIT SOUND"), (278, "ENEMY STEP FX")]
DESKTOP_ROWS = [(68, "FOV"), (115, "MOUSE SENS"), (163, "GRAPHICS"),
                (211, "HIT SOUND"), (259, "ENEMY STEP FX")]
SUB_ROWS = [(68, "COLOR"), (112, "GAP"), (156, "CENTER DOT")]
PREVIEW = rect(22, 202, 296, 96)
CROSSHAIR_BACK = rect(22, 0, 296, 42)  # y depends on the panel height

for panel_h, rows in ((380, TOUCH_ROWS), (361, DESKTOP_ROWS)):
    panel = (PANEL_W, panel_h)
    bottom_y = panel_h - 53
    bottom = rect(22, bottom_y, 296, 42)
    assert bottom_y + 42 <= panel_h, f"{panel_h}px: PRACTICE RANGE overflows"
    contains(f"{panel_h}px PRACTICE RANGE", panel, bottom)
    contains(f"{panel_h}px CROSSHAIR button", panel, CROSSHAIR_BUTTON)
    for y, name in rows:
        row = rect(22, y, 296, 42)
        contains(f"{panel_h}px {name} row", panel, row)
        assert y + 42 <= bottom_y, f"{panel_h}px: {name} overlaps the bottom actions"
    assert rows[-1][0] + 42 <= bottom_y, (
        f"{panel_h}px: stepper stack overlaps PRACTICE RANGE")
    assert CROSSHAIR_BUTTON[1] + CROSSHAIR_BUTTON[3] <= rows[0][0], (
        f"{panel_h}px: CROSSHAIR overlaps FOV")

    # Crosshair sub-page: three rows, preview, then BACK on the bottom slot.
    for y, name in SUB_ROWS:
        row = rect(22, y, 296, 42)
        contains(f"{panel_h}px {name} sub-row", panel, row)
        assert y + 42 <= PREVIEW[1], f"{panel_h}px: {name} overlaps the preview"
    contains(f"{panel_h}px preview", panel, PREVIEW)
    assert PREVIEW[1] + PREVIEW[3] <= bottom_y, (
        f"{panel_h}px: preview overlaps BACK TO SETTINGS")
    back = (CROSSHAIR_BACK[0], bottom_y, CROSSHAIR_BACK[2], CROSSHAIR_BACK[3])
    contains(f"{panel_h}px crosshair BACK", panel, back)

assert "local panelHeight = touch and 380 or 361" in hud
print("SET layout: 340x380 and 340x361 rectangles do not overlap: OK")

# --------------------------------------------------------------------------
# 5. Executable Luau test registered in CI (workflow owned elsewhere).
# --------------------------------------------------------------------------
assert "IRON YARD crosshair style" in test
assert "P.style(" in test and "P.nextIndex(" in test and "P.count(" in test
assert "assert(P.style(0/0" in test, "NaN bounds are covered"
assert "./luau scripts/test_crosshair_style_policy.luau" in workflow, (
    "Add './luau scripts/test_crosshair_style_policy.luau' next to "
    "test_crosshair_feedback_policy.luau in .github/workflows/rojo-build.yml "
    "(the workflow is owned by the integrator and is intentionally not edited here)")

print("IRON YARD crosshair customization: pure policy, 3 steppers, "
      "SET 340x380/361 layout and local-only wiring: OK")
