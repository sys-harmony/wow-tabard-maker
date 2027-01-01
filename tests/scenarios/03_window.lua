-- Tabard Maker tests - the window: the dummy, and the layout in this language.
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

T.section("the dummy")
local stage = window.stage
local dummy = stage.figures[1]
check(dummy:IsShown() and not stage.figures[2], "one dummy, until more are needed")
check(T.wears(dummy) == T.code(), "it wears the tabard")
ns.SetDesign(ns.FromCode("196.17.1.1.51"))
check(T.wears(dummy) == "196.17.1.1.51", "a change shows at once")
local masked, upper, lower = true, 0, 0
for _, piece in ipairs(dummy.cloth) do
    for _, texture in ipairs(piece) do
        masked = masked and texture.mask ~= nil
        if texture.texture % 2 == piece[1].texture % 2 then upper = upper + 1 else lower = lower + 1 end
    end
end
check(masked and upper == 16 and lower == 0, "eight pieces of cloth, the same on both sides, all cut out")
local function mirrored()   -- the left corners of one side are the right corners of the other
    for _, piece in ipairs(dummy.cloth) do
        local l, r = piece[1].coords, piece[2].coords
        if l[1] ~= r[5] or l[3] ~= r[7] or l[5] ~= r[1] or l[7] ~= r[3] or l[2] ~= r[2] or l[4] ~= r[4] then return false end
    end
    return true
end
local function middle() return dummy.cloth[1][2].coords[1] end
check(mirrored() and middle() < .01 and dummy.Buckle:IsShown(), "the front: the left part of the game's files")
click(stage.Turn)
check(mirrored() and middle() > .99 and not dummy.Buckle:IsShown(), "a button shows the back: the right part")
click(stage.Turn)
check(middle() < .01, "and the front again")
local left, top, right, bottom = Rect(dummy)
local x1, y1, x2, y2 = Rect(stage)
check(left >= x1 and top >= y1 and right <= x2 and bottom <= y2, "it stands inside the stage")
T.drag(stage.Over, "LeftButton", 60, 0)
check(middle() < .01 and not stage.Over.scripts.OnUpdate[1], "a drag does nothing to a dummy")
ns.ToggleWindow()
ns.ToggleWindow()
check(dummy:IsShown() and T.wears(dummy) == T.code(), "closed and opened again, all is there")
ns.SetDesign(ns.FromCode("150.9.5.3.20"))
check(#S.timers == 0, "and nothing runs on its own")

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
for _, button in ipairs({ stage.Turn, stage.Compare, window.Random, window.Save, window.Share, stage.Vendor, stage.Game }) do
    fits(button, button.text, 12, button.width - 12)
end
fits(stage.Compare, L.ONE, 12, stage.Compare.width - 12)
for _, tab in ipairs(window.tabs) do fits(tab, tab.Name.text .. (tab.name == "received" and " (60)" or ""), 12, tab.width - 4) end
fits(stage.Buy, L.BUY:format("999g 99s"), 12, stage.Buy.width - 12)
fits(wardrobe.Code, L.PASTE, 10, 350)
for _, key in ipairs({ "EMPTY_SAVED", "EMPTY_RECEIVED" }) do fits(wardrobe.Empty, L[key], 12, 4 * 300) end
for i = 1, 3 do fits(stage.cards[i], ("ABC"):sub(i, i), 12, 40) end

T.section("tooltips")
local tip = T.hover(pickers.cells[3])
check(tip[1] == L.PART_1 .. " 3", "an emblem tells its number")
for _, w in ipairs({ pickers.themes[1], pickers.themes[4], pickers.locks[2], window.Undo, window.Guild, window.Share, stage.cards[1] }) do
    check(T.hover(w)[1] ~= nil, T.hover(w)[1])
end
