-- Tabard Maker - Wardrobe: the tabards the player saved, and the ones other players proposed
local ADDON, ns = ...
local L = ns.L

local COLUMNS, ROWS, CARD_WIDTH, CARD_HEIGHT, GAP = 3, 4, 122, 102, 5
local GRID_Y = -32

local panel
local shown = "saved"   -- the list on display: "saved" or "received" in the saved data

------------------------------------------------------------------------
-- The lists: { code =, name =, from = the player who proposed it }
------------------------------------------------------------------------
-- A name must fit in a chat line, without what the game or a proposal uses there.
function ns.CleanName(name)
    name = strtrim((name:gsub("[|%[%]%c]", "")))
    name = strtrim(ns.Cut(name, 60))
    if name ~= "" then return name end
end

local function FindSaved(design)
    local code = ns.ToCode(design)
    for _, entry in ipairs(ns.db.saved) do
        if entry.code == code then return entry end
    end
end

function ns.NameOf(design)
    local entry = FindSaved(design)
    return entry and entry.name
end

function ns.SaveDesign(design, name)
    local entry = FindSaved(design)
    if entry then return ns.Print(L.ALREADY_SAVED:format(entry.name or entry.code)) end
    ns.Ask(L.ASK_NAME, name or L.DEFAULT_NAME:format(#ns.db.saved + 1), function(answer)
        table.insert(ns.db.saved, 1, { code = ns.ToCode(design), name = ns.CleanName(answer) })
        ns.PlayKit("IG_ABILITY_ICON_DROP")
        ns.Refresh()
    end)
end

local function Remove(list, entry)
    for i, other in ipairs(list) do
        if other == entry then table.remove(list, i) break end
    end
    ns.Refresh()
end

------------------------------------------------------------------------
-- Cards
------------------------------------------------------------------------
local function ShowMenu(card)
    local entry, design = card.entry, ns.FromCode(card.entry.code)
    GameTooltip:Hide()
    MenuUtil.CreateContextMenu(card, function(_, menu)
        menu:CreateTitle(entry.name or entry.code)
        if entry.from then
            menu:CreateButton(L.SAVE, function() ns.SaveDesign(design, entry.name) end)
            menu:CreateButton(L.MENU_REPLY:format(entry.from), function()
                ChatFrameUtil.OpenChat("/w " .. entry.from .. " ")
            end)
        else
            menu:CreateButton(L.MENU_RENAME, function()
                ns.Ask(L.ASK_NAME, entry.name or "", function(answer)
                    entry.name = ns.CleanName(answer)
                    ns.Refresh()
                end)
            end)
        end
        ns.AddShareMenu(menu:CreateButton(L.SHARE), design)
        menu:CreateButton(L.MENU_DELETE, function()
            if entry.from then return Remove(ns.db.received, entry) end
            ns.Confirm(L.DELETE_CONFIRM:format(entry.name or entry.code), function() Remove(ns.db.saved, entry) end)
        end)
        if entry.from then
            menu:CreateButton(L.MENU_CLEAR, function()
                ns.Confirm(L.CLEAR_CONFIRM, function()
                    wipe(ns.db.received)
                    ns.Refresh()
                end)
            end)
        end
    end)
end

local function FillCard(card, entry)
    card.entry = entry
    card:SetShown(entry ~= nil)
    if not entry then return end
    card.Flat:SetDesign(ns.FromCode(entry.code))
    card.Name:SetText(entry.name or entry.code)
    card.From:SetText(entry.from and entry.from:match("^[^-]+") or "")
    card.Chosen:SetShown(entry.code == ns.ToCode(ns.Current()))
end

local function CreateCard(index)
    local card = ns.CreateTile(panel, CARD_WIDTH, CARD_HEIGHT, function(self, button)
        if button == "RightButton" then return ShowMenu(self) end
        ns.PlayKit("GS_CHARACTER_CREATION_LOOK")
        ns.SetDesign(ns.FromCode(self.entry.code))
    end)
    card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local column, row = (index - 1) % COLUMNS, math.floor((index - 1) / COLUMNS)
    card:SetPoint("TOPLEFT", column * (CARD_WIDTH + GAP), GRID_Y - row * (CARD_HEIGHT + GAP))
    card.Flat = ns.CreateFlat(card, 70, 68)
    card.Flat:SetPoint("TOP", 0, -4)
    for i, part in ipairs({ "Name", "From" }) do
        local line = card:CreateFontString(nil, "ARTWORK", i == 1 and "GameFontHighlightSmall" or "GameFontNormalSmall")
        line:SetPoint("TOPLEFT", 4, -62 - i * 13)
        line:SetPoint("TOPRIGHT", -4, -62 - i * 13)
        line:SetWordWrap(false)   -- a long name ends with "..."
        card[part] = line
    end
    ns.Tip(card, function() return card.entry.name or card.entry.code end, L.CARD_TT)
    return card
end

------------------------------------------------------------------------
-- The tab
------------------------------------------------------------------------
-- A code is worn as soon as it is pasted.
local function OnCode(box)
    local design = ns.FromCode(box:GetText())
    if not design then return end
    box:SetText("")
    box:ClearFocus()
    ns.SetDesign(design)
end

function ns.RefreshWardrobe()
    panel.grid:SetItems(ns.db[shown])
    panel.Empty:SetShown(#ns.db[shown] == 0)
    panel.Empty:SetText(shown == "saved" and L.EMPTY_SAVED or L.EMPTY_RECEIVED)
end

function ns.ShowList(name)
    shown = name
    panel.grid.top = 0
end

function ns.CreateWardrobe(parent)
    panel = CreateFrame("Frame", nil, parent)
    panel.cards = {}
    panel.Code = CreateFrame("EditBox", nil, panel, "InputBoxInstructionsTemplate")
    panel.Code:SetSize(368, 20)
    panel.Code:SetPoint("TOPLEFT", 6, 0)
    panel.Code:SetAutoFocus(false)
    panel.Code.Instructions:SetText(L.PASTE)
    panel.Code:HookScript("OnTextChanged", OnCode)
    panel.Code:SetScript("OnEscapePressed", panel.Code.ClearFocus)
    panel.Code:SetScript("OnEnterPressed", function(box)
        if strtrim(box:GetText()) ~= "" then ns.Print(L.BAD_CODE) end   -- a good one is already gone
        box:ClearFocus()
    end)
    for i = 1, COLUMNS * ROWS do panel.cards[i] = CreateCard(i) end
    local height = ROWS * (CARD_HEIGHT + GAP) - GAP
    panel.grid = ns.CreateGrid(panel, panel.cards, COLUMNS, ROWS, COLUMNS * (CARD_WIDTH + GAP) + 4, GRID_Y, height, FillCard)
    panel.Empty = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    panel.Empty:SetPoint("TOP", 0, -180)
    panel.Empty:SetWidth(320)
    return panel
end
