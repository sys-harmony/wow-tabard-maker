-- Tabard Maker tests - login: saved data, commands, minimap button.
local T = ...
local S, seen, ns, check = T.S, T.seen, T.ns, T.check

T.section("damaged saved data")
TabardMakerDB = { sound = "loud", saved = { { code = "1.1.1.1.1", name = "Kept" }, { code = "999.1.1.1.1" }, "junk" }, received = 12, looks = { "nonsense" } }
T.fire("ADDON_LOADED", "SomeOtherAddon")
check(ns.db == nil, "another addon's loading changes nothing")
T.fire("ADDON_LOADED", "TabardMaker")
local db = TabardMakerDB
check(ns.db == db and db.schema == 1, "the data is loaded")
check(db.sound == true and type(db.received) == "table" and db.look == 1, "bad values go back to normal")
check(#db.saved == 1 and db.saved[1].name == "Kept", "what is not a tabard leaves the list")
db.saved[1] = nil
T.fire("PLAYER_LOGIN")

T.section("login")
check(#seen.chat == 0 and #seen.sounds == 0, "logging in is silent")
check(TabardMakerMinimapButton and TabardMakerMinimapButton:IsShown(), "the minimap button is there")
check(TabardMakerFrame == nil, "the window waits for the player")
check(SlashCmdList.TABARDMAKER and not SLASH_TABARDMAKER3, "the addon has its commands")
for i = 1, 2 do
    local command = _G["SLASH_TABARDMAKER" .. i]
    check(command ~= "/tabard" and command ~= "/tabardstudio", command .. " belongs to no other tabard addon")
end
