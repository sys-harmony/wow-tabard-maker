-- Tabard Maker tests - the player's own tabards: saving, naming, wearing, pasting, deleting.
local T = ...
local S, seen, ns, check, click = T.S, T.seen, T.ns, T.check, T.click
local L = ns.L
local window = TabardMakerFrame
local wardrobe = window.wardrobe

T.section("saving")
click(window.tabs[2])
check(wardrobe.Empty:IsShown() and wardrobe.Empty.text == L.EMPTY_SAVED, "the empty list says what to do")
ns.SetDesign(ns.FromCode("43.6.4.13.28"))
click(window.Save)
check(T.popup():GetEditBox().text == L.DEFAULT_NAME:format(1), "a name is proposed")
T.answer("  Red | dragon [x]  ")
check(#ns.db.saved == 1 and ns.db.saved[1].name == "Red  dragon x" and ns.db.saved[1].code == "43.6.4.13.28", "the name is cleaned")
check(wardrobe.cards[1]:IsShown() and wardrobe.cards[1].Chosen:IsShown() and not wardrobe.Empty:IsShown(), "its card shows, framed")
click(window.Save)
check(T.popup() == nil and T.last(seen.chat):find("Red  dragon x", 1, true), "the same tabard is not saved twice")
ns.SetDesign(ns.FromCode("2.2.2.2.2"))
click(window.Save)
T.answer("", true)
check(#ns.db.saved == 2 and ns.db.saved[1].name == nil and wardrobe.cards[1].Name.text == "2.2.2.2.2", "without a name, its code serves")
ns.SetDesign(ns.FromCode("3.2.2.2.2"))
click(window.Save)
T.answer(("휘"):rep(40), true)
check(#ns.db.saved[1].name == 60, "a long name is cut between two letters")

T.section("cards")
click(wardrobe.cards[3])
check(T.code() == "43.6.4.13.28" and wardrobe.cards[3].Chosen:IsShown(), "a click wears it")
check(wardrobe.cards[3].Flat.layers[3][1].texture == 184217 and wardrobe.cards[3].Flat.layers[3][3].texture == 184216, "its picture is the right one")
click(wardrobe.cards[3], "RightButton")
T.choose(L.MENU_RENAME)
check(T.popup():GetEditBox().text == "Red  dragon x", "renaming starts from the name")
T.answer("Dragon")
check(wardrobe.cards[3].Name.text == "Dragon", "and shows at once")
click(wardrobe.cards[1], "RightButton")
T.choose(L.MENU_DELETE)
check(#ns.db.saved == 3, "deleting asks first")
T.answer()
check(#ns.db.saved == 2 and wardrobe.cards[1].entry.code == "2.2.2.2.2" and not wardrobe.cards[3]:IsShown(), "then deletes")

T.section("pasting a code")
wardrobe.Code:SetText("TS1:10.2.3.4.5:From another addon")
check(T.code() == "10.2.3.4.5" and wardrobe.Code.text == "", "it is worn as soon as it is there")
local lines = #seen.chat
wardrobe.Code:SetText("99.99")
T.run(wardrobe.Code, "OnEnterPressed")
check(#seen.chat == lines + 1 and T.last(seen.chat):find(L.BAD_CODE, 1, true), "a bad one is explained, on Enter")
wardrobe.Code:SetText("")

T.section("a long list")
for i = 1, 40 do table.insert(ns.db.saved, { code = i .. ".3.3.3.3", name = "Number " .. i }) end
ns.Refresh()
local found, n = {}, 0
for _ = 1, 40 do
    for _, card in ipairs(wardrobe.cards) do
        if card:IsShown() and not found[card.entry] then found[card.entry], n = true, n + 1 end
    end
    T.run(wardrobe, "OnMouseWheel", -1)
end
check(n == 42, "the wheel reaches them all")
while #ns.db.saved > 2 do table.remove(ns.db.saved) end
ns.Refresh()
check(wardrobe.cards[1]:IsShown() and wardrobe.grid.top == 0, "a shorter list comes back to its top")
