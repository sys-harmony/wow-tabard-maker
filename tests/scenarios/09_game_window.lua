-- Tabard Maker tests - at the tabard vendor, when the game's window stays: by choice, for another addon, in combat.
local T = ...
local S, seen, ns, check, click = T.S, T.seen, T.ns, T.check, T.click
local L = ns.L
local window, stage = TabardMakerFrame, TabardMakerFrame.stage

T.section("the option is off")
ns.SetOption("replace", false)
ns.OpenWindow()
ns.SetDesign(ns.FromCode("43.6.4.13.28"))
T.visit()
check(TabardFrame.alpha == 1 and TabardModel.parent == TabardFrame and stage.figures[1]:IsShown(), "both windows are there")
check(stage.Vendor:IsShown() and not stage.Buy:IsShown(), "ours has a button to try the tabard on")
local drawn = seen.vendorDrawn or 0
click(stage.Vendor)
check(T.worn(TabardModel) == "43.6.4.13.28" and seen.vendorDrawn == drawn + 1, "the vendor's character wears it")
check(T.last(seen.chat):find(L.VENDOR_DONE, 1, true), "and the player knows what is next")
TabardModel.unit = nil
click(stage.Vendor)
check(T.last(seen.chat):find(L.VENDOR_FAILED, 1, true), "a failure is not hidden")
TabardFrame:Hide()
check(window:IsShown() and not stage.Vendor:IsShown(), "gone with the vendor")
ns.SetOption("replace", true)

T.section("Tabard Studio is there")
S.addons.TabardStudio = true
T.visit()
check(TabardFrame.alpha == 1 and TabardModel.parent == TabardFrame, "one addon at a time in the vendor's window")
TabardFrame:Hide()
S.addons.TabardStudio = nil
TabardModel:SetParent(UIParent)
T.visit()
check(TabardFrame.alpha == 1 and TabardModel.parent == UIParent, "nor is the model taken from any other one")
TabardFrame:Hide()
TabardModel:SetParent(TabardFrame)

T.section("in combat")
T.visit()
check(TabardModel.parent == stage, "the visit starts as usual")
S.combat = true
window:Hide()
check(TabardFrame:IsShown() and TabardFrame.alpha == 1 and TabardModel.parent == TabardFrame, "the game's window shows again, for the player to close")
S.combat = false
TabardFrame:Hide()
