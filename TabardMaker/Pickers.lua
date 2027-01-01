-- Tabard Maker - Pickers: the "Create" tab, with every emblem, border and color in sight
local ADDON, ns = ...
local L = ns.L

local WIDTH = 394
local CELL, CELL_GAP, COLUMNS, ROWS = 44, 3, 8, 4
local SWATCH, SWATCH_GAP, PER_ROW = 20, 3, 17
local THEME, THEME_GAP = 22, 2

local panel
local theme = 0   -- 0 shows all the emblems
local all = {}
for emblem = 0, ns.COUNTS[ns.EMBLEM] - 1 do all[#all + 1] = emblem end

local function Pick(part, value)
    ns.PlayKit("GS_CHARACTER_CREATION_LOOK")
    ns.SetPart(part, value)
end

-- "Emblem 43": numbers count from 1, as in the codes.
local function NumberTip(tile, part)
    ns.Tip(tile, function() return L["PART_" .. part] .. " " .. (tile.value + 1) end)
end

------------------------------------------------------------------------
-- Title of a part, with its lock: a locked part is kept by the random button
------------------------------------------------------------------------
local PADLOCK = 53   -- an emblem too

local function DrawLock(lock)
    if ns.db.locks[lock.part] then
        lock.Icon:SetVertexColor(1, .82, 0)
    else
        lock.Icon:SetVertexColor(.45, .45, .5)
    end
end

local function CreateTitle(part, y)
    local lock = ns.CreatePictureButton(panel, 18, nil, function(self)
        ns.PlayKit("IG_MAINMENU_OPTION_CHECKBOX_ON")
        ns.db.locks[part] = not ns.db.locks[part] or nil
        DrawLock(self)
    end)
    lock:SetPoint("TOPLEFT", 0, y + 3)
    lock.part = part
    ns.SetEmblem(lock.Icon, PADLOCK)
    ns.Tip(lock, L.LOCK, L.LOCK_TT)
    ns.CreateLabel(panel, L["PART_" .. part], 22, y)
    panel.locks[part] = lock
end

------------------------------------------------------------------------
-- The emblems, by theme
------------------------------------------------------------------------
local function FillCell(cell, emblem)
    cell.value = emblem
    cell:SetShown(emblem ~= nil)
    if not emblem then return end
    local design = ns.Current()
    ns.SetEmblem(cell.Icon, emblem)
    cell.Icon:SetVertexColor(ns.ColorOf(ns.EMBLEM_COLOR, design[ns.EMBLEM_COLOR]))
    cell.Back:SetColorTexture(ns.ColorOf(ns.BACKGROUND, design[ns.BACKGROUND]))
    cell.Chosen:SetShown(emblem == design[ns.EMBLEM])
end

local function ShowTheme(index)
    theme = index
    panel.grid.top = 0
    panel.grid:SetItems(index > 0 and ns.THEMES[index][3] or all)
    for _, button in ipairs(panel.themes) do button.Chosen:SetShown(button.index == index) end
end

local function CreateThemes()
    local count = #ns.THEMES + 1
    for i = 1, count do
        local index = i - 1
        local button = ns.CreateTile(panel, THEME, THEME, function()
            ns.PlayKit("IG_CHARACTER_INFO_TAB")
            ShowTheme(index)
        end)
        button:SetPoint("TOPLEFT", WIDTH - count * (THEME + THEME_GAP) + THEME_GAP + index * (THEME + THEME_GAP), 4)
        button.index = index
        button.Icon = button:CreateTexture(nil, "ARTWORK")
        button.Icon:SetAllPoints()
        button.Icon:SetVertexColor(1, .82, 0)
        if index == 0 then
            ns.SetEmblem(button.Icon, 0)
            button.Icon:SetTexCoord(0, 2 / 16, 0, 2 / 16)   -- four emblems at once
        else
            ns.SetEmblem(button.Icon, ns.THEMES[index][2])
        end
        ns.Tip(button, index == 0 and L.THEME_ALL or L["THEME_" .. ns.THEMES[index][1]])
        panel.themes[i] = button
    end
end

local function CreateEmblems(y)
    for i = 1, COLUMNS * ROWS do
        local cell = ns.CreateTile(panel, CELL, CELL, function(self) Pick(ns.EMBLEM, self.value) end)
        local column, row = (i - 1) % COLUMNS, math.floor((i - 1) / COLUMNS)
        cell:SetPoint("TOPLEFT", column * (CELL + CELL_GAP), y - row * (CELL + CELL_GAP))
        cell.Icon = cell:CreateTexture(nil, "ARTWORK")
        cell.Icon:SetPoint("TOPLEFT", 2, -2)
        cell.Icon:SetPoint("BOTTOMRIGHT", -2, 2)
        NumberTip(cell, ns.EMBLEM)
        panel.cells[i] = cell
    end
    local height = ROWS * (CELL + CELL_GAP) - CELL_GAP
    panel.grid = ns.CreateGrid(panel, panel.cells, COLUMNS, ROWS, COLUMNS * (CELL + CELL_GAP) + 6, y, height, FillCell)
end

------------------------------------------------------------------------
-- Colors and borders
------------------------------------------------------------------------
local function CreateSwatches(part, y)
    for value = 0, ns.COUNTS[part] - 1 do
        local tile = ns.CreateTile(panel, SWATCH, SWATCH, function(self) Pick(part, self.value) end)
        tile:SetPoint("TOPLEFT", value % PER_ROW * (SWATCH + SWATCH_GAP), y - math.floor(value / PER_ROW) * (SWATCH + SWATCH_GAP))
        tile.Back:SetColorTexture(ns.ColorOf(part, value))
        tile.part, tile.value = part, value
        NumberTip(tile, part)
        table.insert(panel.choices, tile)
    end
end

local function CreateBorders(y)
    for value = 0, ns.COUNTS[ns.BORDER] - 1 do
        local tile = ns.CreateTile(panel, 50, 44, function(self) Pick(ns.BORDER, self.value) end)
        tile:SetPoint("TOPLEFT", value * 56, y)
        tile.part, tile.value = ns.BORDER, value
        tile.Flat = ns.CreateFlat(tile, 42, 40, true)
        tile.Flat:SetPoint("CENTER")
        NumberTip(tile, ns.BORDER)
        table.insert(panel.choices, tile)
    end
end

function ns.RefreshPickers()
    local design = ns.Current()
    panel.grid:Draw()
    for _, tile in ipairs(panel.choices) do
        tile.Chosen:SetShown(tile.value == design[tile.part])
        if tile.Flat then tile.Flat:SetDesign({ 0, 0, tile.value, design[ns.BORDER_COLOR], design[ns.BACKGROUND] }) end
    end
    for _, lock in pairs(panel.locks) do DrawLock(lock) end
end

-- From top to bottom, each title 15 above its choices.
function ns.CreatePickers(parent)
    panel = CreateFrame("Frame", nil, parent)
    panel.locks, panel.themes, panel.cells, panel.choices = {}, {}, {}, {}
    CreateTitle(ns.EMBLEM, 0)
    CreateThemes()
    CreateEmblems(-26)
    CreateTitle(ns.EMBLEM_COLOR, -220)
    CreateSwatches(ns.EMBLEM_COLOR, -235)
    CreateTitle(ns.BORDER, -263)
    CreateBorders(-278)
    CreateTitle(ns.BORDER_COLOR, -330)
    CreateSwatches(ns.BORDER_COLOR, -345)
    CreateTitle(ns.BACKGROUND, -373)
    CreateSwatches(ns.BACKGROUND, -388)
    ShowTheme(theme)
    return panel
end
