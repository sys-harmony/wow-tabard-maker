-- Tabard Maker tests - at the tabard vendor: the design goes to the game's own window.
local T = ...
local S, seen, ns, check, click = T.S, T.seen, T.ns, T.check, T.click
local L = ns.L
local window, stage = TabardMakerFrame, TabardMakerFrame.stage

T.section("the vendor")
check(not stage.Vendor:IsShown() and stage.Hint:IsShown(), "no vendor button elsewhere")
TabardModel:SetUnit("player")
TabardModel:InitializeTabardColors()
TabardFrame:Show()
T.wait(3)
check(stage.Vendor:IsShown() and not stage.Hint:IsShown(), "it comes with the vendor's window")
ns.SetDesign(ns.FromCode("43.6.4.13.28"))
click(stage.Vendor)
check(T.worn(TabardModel) == "43.6.4.13.28" and seen.vendorDrawn == 1, "the vendor's character wears the design")
check(T.last(seen.chat):find(L.VENDOR_DONE, 1, true), "and the player knows what is next")
TabardModel.unit = nil
click(stage.Vendor)
check(T.last(seen.chat):find(L.VENDOR_FAILED, 1, true), "a failure is not hidden")
local open
for _, child in ipairs(TabardFrame.children) do if child.kind == "Button" then open = child end end
click(open)
check(not window:IsShown(), "a button under the vendor's window opens and closes ours")
click(open)
TabardFrame:Hide()
check(window:IsShown() and not stage.Vendor:IsShown(), "gone with the vendor")
T.wait(5)
