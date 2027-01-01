-- Tabard Maker tests - creating: choices, themes, locks, random, undo, and the three tabards.
local T = ...
local S, seen, ns, check, click = T.S, T.seen, T.ns, T.check, T.click
local L = ns.L
local window, stage = TabardMakerFrame, TabardMakerFrame.stage
local pickers, dummy = window.pickers, stage.figures[1]

local function choice(part, value)
    for _, tile in ipairs(pickers.choices) do if tile.part == part and tile.value == value then return tile end end
end
local function chosen(list) local n = 0; for _, tile in ipairs(list) do if tile.Chosen:IsShown() and tile:IsShown() then n = n + 1 end end return n end

T.section("choosing")
ns.SetDesign(ns.FromCode("1.1.1.1.1"))
click(pickers.cells[6])
click(choice(2, 14)); click(choice(3, 2)); click(choice(4, 16)); click(choice(5, 45))
check(T.code() == "6.15.3.17.46" and T.wears(dummy) == T.code(), "five clicks make a tabard, worn at once")
check(ns.db.looks[1] == T.code(), "and it is saved")
check(chosen(pickers.cells) == 1 and chosen(pickers.choices) == 4, "the chosen ones have a frame")
local r, g, b = ns.ColorOf(2, 14)
local tint = pickers.cells[1].Icon.vertex
check(tint[1] == r and tint[2] == g and tint[3] == b, "the emblems take the chosen color")
check(choice(3, 0).Flat.layers[2][3].texture == ns.BorderFile({ 0, 0, 0, 16, 0 }), "and the borders theirs")
local coords = pickers.cells[18].Icon.coords
check(coords[1] == 1 / 16 and coords[3] == 1 / 16, "emblem 17 is the second of the second row of the game's sheet")

T.section("all the emblems, by theme")
local function reach()
    local found, n = {}, 0
    pickers.grid.bar:SetScrollPercentage(0)
    for _ = 1, 60 do
        for _, cell in ipairs(pickers.cells) do
            if cell:IsShown() and not found[cell.value] then found[cell.value], n = true, n + 1 end
        end
        T.run(pickers, "OnMouseWheel", -1)
    end
    return n
end
check(reach() == 196, "the wheel reaches all 196")
local total = 0
for i, theme in ipairs(ns.THEMES) do
    click(pickers.themes[i + 1])
    local n = reach()
    total = total + n
    check(n == #theme[3], L["THEME_" .. theme[1]] .. ": " .. n)
end
check(total == 196 and chosen(pickers.themes) == 1, "no emblem is left out")
click(pickers.themes[1])
check(pickers.cells[1].value == 0, "back to all of them, from the top")

T.section("undo")
ns.SetDesign(ns.FromCode("10.1.1.1.1"))
ns.SetDesign(ns.FromCode("11.1.1.1.1"))
ns.SetDesign(ns.FromCode("11.1.1.1.1"))
check(not window.Redo.enabled and window.Undo.enabled, "nothing to redo yet")
click(window.Undo)
check(T.code() == "10.1.1.1.1" and T.wears(dummy) == T.code(), "one step back, the same tabard twice counts once")
click(window.Redo)
check(T.code() == "11.1.1.1.1" and not window.Redo.enabled, "and forwards")
click(window.Undo)
ns.SetPart(1, 20)
check(not ns.CanRedo(), "a new choice starts a new path")
for i = 1, 150 do ns.SetPart(1, i % 196) end
local steps = 0
while ns.CanUndo() do ns.Undo(); steps = steps + 1 end
check(steps == 100 and not window.Undo.enabled, "a hundred steps are kept")
ns.Undo()

T.section("random and locks")
ns.SetDesign(ns.FromCode("43.6.4.13.28"))
click(pickers.locks[1]); click(pickers.locks[5])
check(ns.db.locks[1] and ns.db.locks[5] and pickers.locks[1].Icon.vertex[1] == 1, "two locks are closed")
click(window.Random)
local now = ns.Current()
check(now[1] == 42 and now[5] == 27 and T.code() ~= "43.6.4.13.28", "random keeps them and draws the others")
click(pickers.locks[1]); click(pickers.locks[5])
check(next(ns.db.locks) == nil and pickers.locks[1].Icon.vertex[1] < 1, "and open again")
click(window.Undo)
check(T.code() == "43.6.4.13.28", "a random tabard can be undone")

T.section("my guild's tabard")
ns.SetDesign(ns.FromCode("1.1.1.1.1"))
click(window.Guild)
check(T.code() == "43.6.4.13.28", "one click wears it")
S.guild = false
click(window.Guild)
check(T.last(seen.chat):find(L.NO_GUILD_TABARD, 1, true), "without a guild, the addon says so")
S.guild = true

T.section("three tabards")
click(stage.cards[2])
ns.SetDesign(ns.FromCode("50.2.2.2.2"))
check(ns.db.look == 2 and ns.db.looks[1] == "43.6.4.13.28" and T.wears(dummy) == "50.2.2.2.2", "the second one leaves the first alone")
check(stage.cards[2].Chosen:IsShown() and not stage.cards[1].Chosen:IsShown(), "its card is framed")
click(stage.cards[3], "RightButton")
T.choose(L.COPY_HERE:format(L.LOOK:format("A")))
check(ns.db.looks[3] == "43.6.4.13.28" and ns.db.look == 2, "one can be copied onto another")
click(stage.Compare)
local figures = stage.figures
check(ns.db.compare and figures[1]:IsShown() and figures[2]:IsShown() and figures[3]:IsShown(), "side by side, there are three dummies")
check(T.wears(figures[1]) == ns.db.looks[1] and T.wears(figures[2]) == ns.db.looks[2]
    and T.wears(figures[3]) == ns.db.looks[3], "each in its own tabard")
local edge = T.Rect(stage)
for i, figure in ipairs(figures) do
    local left, _, right = T.Rect(figure)
    local cardLeft, _, cardRight = T.Rect(stage.cards[i])
    check(left >= edge and (left + right) / 2 == (cardLeft + cardRight) / 2, "above its own card, without covering the last one")
    edge = right
end
click(stage.Turn)
check(figures[1].cloth[1][2].coords[1] > .99 and figures[3].cloth[1][2].coords[1] > .99, "they turn together")
click(stage.Turn)
stage.Over.GetLeft = function() return 100 end
S.cursorX = 100 + 384 / 2 + 131
T.drag(stage.Over, "LeftButton", 0, 0)
check(ns.db.look == 3, "a click on a dummy chooses its tabard")
click(stage.Compare)
check(figures[1]:IsShown() and not figures[2]:IsShown() and not figures[3]:IsShown(), "and back to one")
check(T.wears(figures[1]) == ns.db.looks[3], "the chosen one")
click(stage.cards[1])
