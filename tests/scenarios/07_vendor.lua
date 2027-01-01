-- Tabard Maker tests - at the tabard vendor: our window stands in for the game's, with the player's character.
local T = ...
local S, seen, ns, check, click = T.S, T.seen, T.ns, T.check, T.click
local L = ns.L
local window, stage = TabardMakerFrame, TabardMakerFrame.stage
local dummy, model = stage.figures[1], TabardModel

T.section("the vendor")
check(not stage.Vendor:IsVisible() and not stage.Buy:IsVisible() and not stage.Game:IsVisible(), "no vendor button elsewhere")
ns.SetDesign(ns.FromCode("43.6.4.13.28"))
window:Hide()
T.visit()
check(window:IsShown() and TabardFrame.alpha == 0 and TabardFrame:IsShown(), "our window opens, the game's stays there unseen")
check(not TabardFrame:IsMouseEnabled() and not TabardFrameAcceptButton:IsMouseEnabled(), "and lets the mouse through")
check(model.parent == stage and model:IsVisible() and not dummy:IsShown(), "the character takes the place of the dummy")
check(not TabardCharacterModelRotateLeftButton:IsShown(), "without the game's arrows")
check(T.worn(model) == "43.6.4.13.28", "and wears the tabard")
check(stage.Words.text == TabardFrameGreetingText.text and not stage.Vendor:IsShown(), "the vendor's words are there")
model.moves = 0
ns.SetDesign(ns.FromCode("150.6.4.13.28"))
check(model.moves == 1 and T.worn(model) == "150.6.4.13.28", "a change takes one move")
ns.Refresh()
check(model.moves == 1, "no change, no move")
S.model = "steps"
ns.SetDesign(ns.FromCode("12.9.5.3.20"))
check(T.worn(model) == "12.9.5.3.20", "or step by step when the game wants it")
S.model = "works"

T.section("turning the character")
T.drag(stage.Over, "LeftButton", 40, 0)
check(model.facing > 0, "a drag turns it")
T.drag(stage.Over, "LeftButton", -100, 0)
check(model.facing > math.pi, "the other way too")
click(stage.Turn)
local first = model.facing
click(stage.Turn)
check(math.abs(math.cos(first) - math.cos(model.facing)) == 2, "a button shows its front, then its back")
if math.cos(model.facing) < 0 then click(stage.Turn) end
click(stage.Compare)
check(not model:IsShown() and dummy:IsShown() and stage.figures[3]:IsShown(), "side by side, the dummies come back")
click(stage.Compare)
check(model:IsShown() and not dummy:IsShown(), "and the character after them")

T.section("buying")
check(stage.Buy:IsShown() and stage.Buy.text == L.BUY:format("10g"), "the button tells the price")
TabardFrameAcceptButton:SetEnabled(false)
check(not stage.Buy:IsEnabled(), "who may not buy cannot click it")
TabardFrameAcceptButton:SetEnabled(true)
click(stage.Buy)
check(T.popup().text == L.BUY_ASK:format("10g") and not seen.bought, "the addon asks first")
T.popup().info.OnAccept()
check(seen.bought == "11.8.4.2.19", "then the game's own button buys what is shown")
seen.bought = nil
model.CycleVariation = function() end   -- the game refuses a part
ns.SetDesign(ns.FromCode("13.9.5.3.20"))
click(stage.Buy)
T.popup().info.OnAccept()
check(not seen.bought and T.last(seen.chat):find(L.VENDOR_FAILED, 1, true), "nothing is bought that the game did not take")
model.CycleVariation = nil

T.section("leaving")
local function back()
    local point, relative, _, x, y = model:GetPoint(1)
    return model.parent == TabardFrame and model:IsShown() and #model.points == 1 and point == "BOTTOM" and relative == TabardFrame
        and x == 0 and y == 38 and model.width == 303 and model.height == 317 and model.level == 5 and model.facing == 0
        and TabardFrame.alpha == 1 and TabardFrame:IsMouseEnabled() and TabardFrameAcceptButton:IsMouseEnabled()
        and not model:IsMouseEnabled() and TabardCharacterModelRotateRightButton:IsShown()
end
click(stage.Game)
check(TabardFrame:IsShown() and not window:IsShown() and back(), "the game's window comes back as it was")
local open
for _, child in ipairs(TabardFrame.children) do if child.text == L.ADDON_NAME then open = child end end
click(open)
check(window:IsShown() and TabardFrame.alpha == 0 and model.parent == stage, "a button under it brings ours again")
local ended = seen.visitsEnded or 0
window:Hide()
check(not TabardFrame:IsShown() and seen.visitsEnded == ended + 1 and back(), "closing our window ends the visit")
T.visit()
TabardFrame:Hide()
check(not window:IsShown() and back(), "walking away closes our window")
ns.OpenWindow()
T.visit()
TabardFrame:Hide()
check(window:IsShown() and back() and dummy:IsShown() and not stage.Buy:IsShown(), "unless it was open before: the dummy is back")
