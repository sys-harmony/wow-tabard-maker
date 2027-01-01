-- Tabard Maker tests - the window: layout in this language, the character, the mouse.
local T = ...
local S, seen, ns, check, click, Rect = T.S, T.seen, T.ns, T.check, T.click, T.Rect
local L = ns.L

T.section("opening")
T.typed("/tabardmaker")
local window = TabardMakerFrame
check(window and window:IsShown() and window.title == "Tabard Maker", "/tabardmaker opens the window")
check(T.last(seen.sounds) == "IG_CHARACTER_INFO_OPEN", "with a sound")
T.typed("/tmaker")
check(not window:IsShown(), "/tmaker closes it")
ns.OpenWindow()
ns.OpenWindow()
check(window:IsShown(), "opening it twice does not close it")
check(T.code() == "43.6.4.13.28", "the first time, it starts from the guild's tabard")

T.section("the character")
local stage = window.stage
local figure = stage.figures[1]
check(#T.models == 2 and figure.model and not stage.figures[2], "one character, until more are needed")
check(figure.model.state == nil and not stage.Message:IsShown(), "no message while it loads")
T.wait(5)
check(figure.model.state == "ready" and T.worn(figure.model) == T.code(), "it wears the tabard, from a blank border on")
check(#S.timers == 0, "and nothing keeps running")
ns.SetDesign(ns.FromCode("196.17.1.1.51"))
check(T.worn(figure.model) == "196.17.1.1.51", "a change shows at once")
figure.model.moves = 0
ns.SetDesign(ns.FromCode("1.17.1.1.51"))
check(figure.model.moves == 1, "in one move")
S.model = "steps"
ns.SetDesign(ns.FromCode("150.9.5.3.20"))
check(T.worn(figure.model) == "150.9.5.3.20", "or step by step when the game wants it")
S.model = "works"
T.fire("UNIT_MODEL_CHANGED", "target")
check(figure.model.loading == 0, "another player's clothes change nothing")
T.fire("UNIT_MODEL_CHANGED", "player")
check(figure.model.loading > 0, "the player's own clothes reload the character")
T.wait(5)
check(T.worn(figure.model) == T.code(), "which gets its tabard back")
ns.ToggleWindow()
T.fire("UNIT_MODEL_CHANGED", "player")
check(figure.model.loading == 0, "nothing to do while the window is closed")
ns.ToggleWindow()
T.wait(5)
check(figure.model.state == "ready" and T.worn(figure.model) == T.code(), "opened again, all is there")

T.section("the mouse")
T.drag(stage.Over, "LeftButton", 40, 0)
check(figure.model.facing > 0, "a drag turns the character")
T.drag(stage.Over, "LeftButton", -100, 0)
check(figure.model.facing > math.pi, "the other way too")
click(stage.Turn)
local first = figure.model.facing
click(stage.Turn)
check(math.abs(math.cos(first) - math.cos(figure.model.facing)) == 2, "a button shows its front, then its back")
ns.view.facing = 0
T.drag(stage.Over, "RightButton", 30, 20)
check(figure.model.at[2] > 0 and figure.model.at[3] > 0, "a right drag moves it")
T.drag(stage.Over, "RightButton", 9000, -9000)
check(figure.model.at[2] == 1 and figure.model.at[3] == -1.5, "but never out of sight")
local distance = figure.model.distance
T.run(stage.Over, "OnMouseWheel", 1)
check(figure.model.distance < distance, "the wheel comes closer")
for _ = 1, 40 do T.run(stage.Over, "OnMouseWheel", -1) end
check(figure.model.distance == 1.6, "and goes back, up to a point")
ns.view.distance, ns.view.x, ns.view.z = .9, 0, 0

T.section("layout")
local parts = {}
local function part(name, w) parts[#parts + 1] = { name = name, w = w } end
part("turn", stage.Turn); part("compare", stage.Compare); part("stage", stage)
for i, card in ipairs(stage.cards) do part("card " .. i, card) end
for _, tab in ipairs(window.tabs) do part("tab " .. tab.name, tab) end
for _, name in ipairs({ "Random", "Undo", "Redo", "Guild", "Save", "Share" }) do part(name, window[name]) end
local pickers, wardrobe = window.pickers, window.wardrobe
for i, lock in pairs(pickers.locks) do part("lock " .. i, lock) end
for i, theme in ipairs(pickers.themes) do part("theme " .. i, theme) end
for i, cell in ipairs(pickers.cells) do part("emblem " .. i, cell) end
for i, tile in ipairs(pickers.choices) do part("choice " .. i, tile) end
for _, child in ipairs(pickers.children) do if child.kind == "FontString" then part("title " .. child.text, child) end end
part("emblem bar", pickers.grid.bar); part("code box", wardrobe.Code); part("card bar", wardrobe.grid.bar)
for i, card in ipairs(wardrobe.cards) do part("tabard " .. i, card) end
local function checkLayout(what)
    local bad
    local drawn = {}
    for _, p in ipairs(parts) do
        if p.w:IsVisible() then
            local r = { Rect(p.w) }
            if r[1] < 8 or r[2] < 22 or r[3] > window.width - 8 or r[4] > window.height - 6 then bad = p.name .. " sticks out" end
            for _, o in ipairs(drawn) do
                if r[1] < o[3] and o[1] < r[3] and r[2] < o[4] and o[2] < r[4] then bad = p.name .. " covers " .. o.name end
            end
            r.name = p.name
            drawn[#drawn + 1] = r
        end
    end
    check(not bad, what .. " (" .. #drawn .. " parts)" .. (bad and ": " .. bad or ""))
end
checkLayout("the Create tab")
for i = 1, 14 do ns.db.saved[i] = { code = i .. ".1.1.1.1", name = "Tabard " .. i } end
click(window.tabs[2])
check(wardrobe:IsShown() and not pickers:IsShown(), "a click changes tabs")
checkLayout("My tabards, full")
wipe(ns.db.saved)
click(window.tabs[3])
checkLayout("Received, empty")
click(window.tabs[1])

T.section("texts in their place")
local function fits(w, text, size, room) check(T.TextWidth(text, size) <= room, text:sub(1, 40) .. " fits in its " .. room) end
for _, button in ipairs({ stage.Turn, stage.Compare, window.Random, window.Save, window.Share, stage.Vendor }) do
    fits(button, button.text, 12, button.width - 12)
end
fits(stage.Compare, L.ONE, 12, stage.Compare.width - 12)
for _, tab in ipairs(window.tabs) do fits(tab, tab.Name.text .. (tab.name == "received" and " (60)" or ""), 12, tab.width - 4) end
fits(stage.Hint, L.HINT_STAGE, 10, 2 * 340)
fits(stage.Message, L.REFUSED, 12, 3 * 320)
fits(wardrobe.Code, L.PASTE, 10, 350)
for _, key in ipairs({ "EMPTY_SAVED", "EMPTY_RECEIVED" }) do fits(wardrobe.Empty, L[key], 12, 4 * 300) end
for i = 1, 3 do fits(stage.cards[i], ("ABC"):sub(i, i), 12, 40) end

T.section("tooltips")
local tip = T.hover(pickers.cells[3])
check(tip[1] == L.PART_1 .. " 3", "an emblem tells its number")
for _, w in ipairs({ pickers.themes[1], pickers.themes[4], pickers.locks[2], window.Undo, window.Guild, window.Share, stage.cards[1] }) do
    check(T.hover(w)[1] ~= nil, T.hover(w)[1])
end
