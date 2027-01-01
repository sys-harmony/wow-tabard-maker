-- Tabard Maker tests - options, commands, minimap button, add-ons menu.
local T = ...
local S, seen, ns, check, click = T.S, T.seen, T.ns, T.check, T.click
local L = ns.L
local button = TabardMakerMinimapButton

T.section("commands")
T.typed("/tabardmaker 12.3.4.5.6")
check(T.code() == "12.3.4.5.6", "a code can be typed")
T.typed("/tabardmaker random")
check(T.code() ~= "12.3.4.5.6", "so can a random tabard")
local lines = #seen.chat
T.typed("/tabardmaker help")
check(#seen.chat == lines + 5, "help lists the commands")
T.typed("/tabardmaker debug")
local report = table.concat(seen.printed, "\n")
check(report:find("design: " .. T.code(), 1, true) and report:find("vendor: false", 1, true), "debug tells what is on the dummy")
T.visit()
T.typed("/tabardmaker debug")
report = table.concat(seen.printed, "\n")
check(report:find("worn: " .. T.code(), 1, true) and report:find("IsGuildTabard: true", 1, true), "and on the character, at the vendor")
TabardFrame:Hide()

T.section("minimap button")
T.typed("/tabardmaker minimap")
check(not button:IsShown() and not ns.db.showMinimap, "a command hides it")
T.typed("/tabardmaker minimap")
check(button:IsShown(), "and shows it again")
T.run(button, "OnClick", "RightButton")
check(seen.openedOptions == 7, "right-click: options")
T.run(button, "OnClick", "LeftButton")
check(not TabardMakerFrame:IsShown(), "left-click: the window")
T.run(button, "OnDragStart")
S.cursorX, S.cursorY = 900, 700
T.run(button, "OnUpdate")
T.run(button, "OnDragStop")
check(ns.db.minimapAngle == 180, "it can be dragged around")
TabardMaker_OnAddonCompartmentClick("TabardMaker", "LeftButton")
check(TabardMakerFrame:IsShown(), "the add-ons menu opens the window too")
TabardMaker_OnAddonCompartmentEnter("TabardMaker", button)
check(seen.tooltip[2] == L.SUMMARY_SAVED:format(#ns.db.saved), "with a summary")
TabardMaker_OnAddonCompartmentLeave()
TabardMaker_Toggle()
TabardMaker_Toggle()
check(TabardMakerFrame:IsShown() and BINDING_NAME_TABARDMAKER_TOGGLE == L.OPT_WINDOW, "and so does a key")

T.section("sounds")
ns.SetOption("sound", false)
local sounds = #seen.sounds
click(TabardMakerFrame.Random)
check(#seen.sounds == sounds, "an option silences them")
ns.SetOption("sound", true)

T.section("position")
TabardMakerFrame:ClearAllPoints()
TabardMakerFrame:SetPoint("CENTER", UIParent, "CENTER", 12, 34)
T.run(TabardMakerFrame, "OnDragStop")
check(ns.db.position[3] == 12 and ns.db.position[4] == 34, "the window stays where it is dropped")
