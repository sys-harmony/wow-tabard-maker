-- Tabard Maker tests - sharing: sending, links in the chat, the received list.
local T = ...
local S, seen, ns, check, click = T.S, T.seen, T.ns, T.check, T.click
local L = ns.L
local window = TabardMakerFrame
local wardrobe = window.wardrobe

T.section("sending")
ns.SetDesign(ns.FromCode("43.6.4.13.28"))
S.guild, S.target = false, nil
click(window.Share)
check(not T.find(L.SHARE_GUILD) and not T.find(L.SHARE_GROUP) and #seen.menu == 3, "alone: only what makes sense is offered")
S.guild, S.group, S.target = true, "party", { name = "Mira", realm = "Brumelune" }
click(window.Share)
T.choose(L.SHARE_GUILD)
check(T.last(seen.said) == "GUILD: [Tabard Maker: 43.6.4.13.28 Dragon]", "to the guild, with its name")
T.choose(L.SHARE_GROUP)
check(T.last(seen.said):find("^PARTY: "), "to the party")
T.choose(L.SHARE_TARGET:format("Mira-Brumelune"))
check(T.last(seen.said):find("^WHISPER Mira%-Brumelune: "), "to the target")
for group, channel in pairs({ raid = "RAID", instance = "INSTANCE_CHAT" }) do
    S.group = group
    click(window.Share)
    T.choose(L.SHARE_GROUP)
    check(T.last(seen.said):find("^" .. channel .. ": "), "to the " .. group)
end
S.canSpeak, S.group = false, nil
for _, target in ipairs({ { name = "Wolf", player = false }, { name = "Foe", friend = false }, { name = "Me", self = true }, { name = T.SECRET } }) do
    S.target = target
    click(window.Share)
    check(#seen.menu == 3, "neither a mute rank, nor someone one cannot talk to")
end
S.canSpeak, S.target = true, nil
T.choose(L.SHARE_PLAYER)
T.answer("Tom", true)
check(T.last(seen.said) == "WHISPER Tom: [Tabard Maker: 43.6.4.13.28 Dragon]", "to a player by name")
local sent = #seen.said
T.choose(L.SHARE_PLAYER)
T.answer("  ")
check(#seen.said == sent, "but not to nobody")
T.choose(L.SHARE_CHAT)
check(T.last(seen.typed) == "[Tabard Maker: 43.6.4.13.28 Dragon]", "or written in the chat box")
T.choose(L.SHARE_CODE)
check(T.popup():GetEditBox().text == "43.6.4.13.28" and T.popup():GetEditBox().selected, "the code is ready to copy")
T.answer()
S.chatLocked = true
click(window.Share)
T.choose(L.SHARE_GUILD)
check(#seen.said == sent and T.last(seen.chat):find(L.CHAT_LOCKED, 1, true), "a locked chat is explained")
S.chatLocked = false
click(wardrobe.cards[1], "RightButton")
T.choose(L.SHARE, L.SHARE_GUILD)
check(T.last(seen.said) == "GUILD: [Tabard Maker: 2.2.2.2.2]", "a saved tabard is shared from its menu, here without a name")
click(window.stage.cards[2], "RightButton")
T.choose(L.SHARE, L.SHARE_GUILD)
check(T.last(seen.said):find(ns.db.looks[2], 1, true), "so is one of the three")

T.section("links")
local shown = T.hear("GUILD", "look [Tabard Maker: 5.6.1.2.3 Sea wolves] !", "Ana-Clairval")
check(shown == "look |cffffd100|Haddon:TabardMaker:5.6.1.2.3|h[Tabard Maker: Sea wolves]|h|r !", "a proposal becomes a link")
check(T.hear("CHANNEL", "[Tabard Maker: 5.6.1.2.3]", "Bob"):find("|h[Tabard Maker: 5.6.1.2.3]|h", 1, true), "without a name, the code shows")
check(T.hear("GUILD", "hello 1.2.3.4.5", "Ana") == "hello 1.2.3.4.5", "other lines are left alone")
check(T.hear("GUILD", "[Tabard Maker: 999.6.1.2.3 No]", "Ana") == "[Tabard Maker: 999.6.1.2.3 No]", "so is a wrong code")
T.hear("GUILD", T.SECRET, "Ana")
check(true, "a secret line is never read")
ns.ToggleWindow()
T.clickLink(shown)
check(window:IsShown() and T.code() == "5.6.1.2.3", "a click opens the window and tries it on")
ns.Undo()
check(T.code() == "43.6.4.13.28", "which can be undone")
local before = T.code()
T.fire("NOTHING")
T.clickLink("|Haddon:AnotherAddon:1.1.1.1.1|h[x]|h")
check(T.code() == before, "another addon's link is not ours")

T.section("received")
check(#ns.db.received == 1 and ns.db.received[1].from == "Ana-Clairval" and ns.db.received[1].name == "Sea wolves", "the guild's proposal is kept, the stranger's is not")
check(ns.db.unseen == 1 and window.tabs[3].Name.text == L.TAB_RECEIVED .. " (1)", "the tab counts the new ones")
T.hear("PARTY", "[Tabard Maker: 7.7.1.7.7] or [Tabard Maker: 8.8.1.8.8]", "Tom")
T.hear("WHISPER", "[Tabard Maker: 5.6.1.2.3 Sea wolves]", "Ana-Clairval")
T.hear("GUILD", "[Tabard Maker: 9.9.1.9.9]", "Me", "Player-1-00000001")
check(#ns.db.received == 3 and ns.db.received[1].from == "Ana-Clairval" and ns.db.unseen == 3, "twice the same goes back to the top, one's own are not kept")
T.hear("GUILD", "[Tabard Maker: 9.9.1.9.9]", T.SECRET)
check(#ns.db.received == 3, "nor the ones of a secret player")
local tip = T.hover(TabardMakerMinimapButton)
check(table.concat(tip, "\n"):find(L.SUMMARY_NEW:format(3), 1, true), "the minimap button tells")
click(window.tabs[3])
check(ns.db.unseen == 0 and window.tabs[3].Name.text == L.TAB_RECEIVED, "once seen, they are no longer new")
check(wardrobe.cards[1].From.text == "Ana" and wardrobe.cards[1].Name.text == "Sea wolves", "a card tells who proposed it")
click(wardrobe.cards[2])
check(T.code() == "8.8.1.8.8", "a click tries it on")
click(wardrobe.cards[1], "RightButton")
T.choose(L.SAVE)
check(T.popup():GetEditBox().text == "Sea wolves", "saving it keeps its name")
T.answer()
check(ns.db.saved[1].code == "5.6.1.2.3" and ns.db.saved[1].from == nil, "in the player's own tabards")
T.choose(L.MENU_REPLY:format("Ana-Clairval"))
check(T.last(seen.typed) == "/w Ana-Clairval ", "its author can be answered")
T.choose(L.MENU_DELETE)
check(#ns.db.received == 2, "one can go")
for i = 1, 80 do T.hear("GUILD", "[Tabard Maker: " .. i .. ".1.1.1.1]", "Ana") end
check(#ns.db.received == 60, "the list keeps the last 60")
click(wardrobe.cards[1], "RightButton")
T.choose(L.MENU_CLEAR)
T.answer()
check(#ns.db.received == 0 and wardrobe.Empty.text == L.EMPTY_RECEIVED and wardrobe.Empty:IsShown(), "or all of them, after a question")
ns.SetOption("collect", false)
T.hear("GUILD", "[Tabard Maker: 7.7.1.7.7]", "Tom")
check(#ns.db.received == 0, "an option stops keeping them")
ns.SetOption("collect", true)
click(window.tabs[1])
