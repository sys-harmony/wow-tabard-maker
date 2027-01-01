-- Tabard Maker - Widgets: what the window is made of
local ADDON, ns = ...

function ns.Tip(widget, text, more)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(type(text) == "function" and text() or text, 1, .82, 0, 1, true)
        if more then GameTooltip:AddLine(more, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function ns.CreateLabel(parent, text, x, y)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("TOPLEFT", x, y)
    label:SetText(text)
    return label
end

function ns.CreateTextButton(parent, text, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

-- A square to click, with a golden frame around the chosen one.
function ns.CreateTile(parent, width, height, onClick)
    local tile = CreateFrame("Button", nil, parent)
    tile:SetSize(width, height)
    tile.Chosen = tile:CreateTexture(nil, "BACKGROUND", nil, 0)
    tile.Chosen:SetColorTexture(1, .82, 0)
    tile.Chosen:SetPoint("TOPLEFT", -2, 2)
    tile.Chosen:SetPoint("BOTTOMRIGHT", 2, -2)
    tile.Chosen:Hide()
    tile.Back = tile:CreateTexture(nil, "BACKGROUND", nil, 1)
    tile.Back:SetColorTexture(.11, .11, .13)
    tile.Back:SetAllPoints()
    tile:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    tile:SetScript("OnClick", onClick)
    return tile
end

-- A button that is only a picture of the game.
function ns.CreatePictureButton(parent, size, file, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    button.Icon = button:CreateTexture(nil, "ARTWORK")
    if file then button.Icon:SetTexture(file) end
    button.Icon:SetAllPoints()
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:SetScript("OnClick", onClick)
    return button
end

-- One of the tabs at the top of the right side.
function ns.CreateTab(parent, width, onClick)
    local tab = CreateFrame("Button", nil, parent)
    tab:SetSize(width, 22)
    tab.Name = tab:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    tab.Name:SetPoint("CENTER", 0, 1)
    tab.Chosen = tab:CreateTexture(nil, "ARTWORK")
    tab.Chosen:SetColorTexture(1, .82, 0)
    tab.Chosen:SetSize(width, 2)
    tab.Chosen:SetPoint("BOTTOM")
    tab:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    tab:SetScript("OnClick", onClick)
    return tab
end

-- An emblem in white, from the game's sheet of guild crests: 16 to a row. To be tinted.
function ns.SetEmblem(texture, emblem)
    local column, row = emblem % 16, math.floor(emblem / 16)
    texture:SetTexture("Interface\\GuildFrame\\GuildEmblemsLG_01")
    texture:SetTexCoord(column / 16, (column + 1) / 16, row / 16, (row + 1) / 16)
end

------------------------------------------------------------------------
-- A tabard laid flat. Each file shows half of the front, drawn twice: as it is, and in a mirror.
------------------------------------------------------------------------
local UPPER = 119 / 193   -- of the height, as in the game's tabard window

local Flat = {}

function Flat:SetDesign(design)
    local lower = {
        ns.BackgroundFile(design), ns.BorderFile(design), not self.noEmblem and ns.EmblemFile(design) or nil,
    }
    for i, file in pairs(lower) do
        local four = self.layers[i]
        four[1]:SetTexture(file + 1)
        four[2]:SetTexture(file + 1)
        four[3]:SetTexture(file)
        four[4]:SetTexture(file)
    end
end

function Flat:Resize(width, height)
    self:SetSize(width, height)
    for _, four in pairs(self.layers) do
        for j, quarter in ipairs(four) do
            local upper, left = j <= 2, j % 2 == 1
            quarter:SetSize(width / 2, height * (upper and UPPER or 1 - UPPER))
            quarter:SetPoint("TOPLEFT", left and 0 or width / 2, upper and 0 or -height * UPPER)
        end
    end
end

function ns.CreateFlat(parent, width, height, noEmblem)
    local flat = CreateFrame("Frame", nil, parent)
    flat.noEmblem, flat.layers = noEmblem, {}
    for i = 1, noEmblem and 2 or 3 do
        local four = {}
        for j = 1, 4 do
            local left = j % 2 == 1
            four[j] = flat:CreateTexture(nil, "ARTWORK", nil, i)
            four[j]:SetTexCoord(left and .5 or 0, left and 0 or .5, 0, 1)
        end
        flat.layers[i] = four
    end
    for name, method in pairs(Flat) do flat[name] = method end
    flat:Resize(width, height)
    return flat
end

------------------------------------------------------------------------
-- A grid that scrolls by whole rows
------------------------------------------------------------------------
-- cells: the visible ones, row by row. fill(cell, item) draws one; item is nil past the end.
function ns.CreateGrid(panel, cells, columns, rows, x, y, height, fill)
    local grid = { items = {}, top = 0, last = 0 }
    local bar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
    bar:SetHeight(height)
    bar:SetPoint("TOPLEFT", x, y)
    grid.bar = bar

    function grid:Draw()
        for i, cell in ipairs(cells) do fill(cell, self.items[self.top * columns + i]) end
    end
    function grid:SetItems(items)
        self.items = items
        local all = math.ceil(#items / columns)
        self.last = math.max(0, all - rows)
        self.top = math.min(self.top, self.last)
        local scrolls = self.last > 0
        bar:SetVisibleExtentPercentage(scrolls and rows / all or 1)
        bar:SetPanExtentPercentage(scrolls and 1 / self.last or 0)   -- an arrow moves one row
        bar:SetScrollPercentage(scrolls and self.top / self.last or 0)
        bar:SetShown(scrolls)
        self:Draw()
    end
    bar:RegisterCallback("OnScroll", function(_, percentage)
        local row = math.floor(percentage * grid.last + .5)
        if row == grid.top then return end
        grid.top = row
        grid:Draw()
    end, panel)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, delta) if grid.last > 0 then bar:OnMouseWheel(delta) end end)
    return grid
end

------------------------------------------------------------------------
-- Questions
------------------------------------------------------------------------
-- A question with a text to type, or to copy when there is nothing to answer.
function ns.Ask(question, value, answer)
    local function Finish(box)
        if answer then answer(strtrim(box:GetText())) end
    end
    StaticPopupDialogs.TABARDMAKER_ASK = {
        text = "%s", button1 = OKAY, button2 = answer and CANCEL or nil,
        hasEditBox = true, editBoxWidth = 220, maxLetters = answer and 48 or 0,
        OnShow = function(self)
            local box = self:GetEditBox()
            box:SetText(value)
            box:HighlightText()
            box:SetFocus()
        end,
        OnAccept = function(self) Finish(self:GetEditBox()) end,
        EditBoxOnEnterPressed = function(box)
            Finish(box)
            box:GetParent():Hide()
        end,
        EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
    StaticPopup_Show("TABARDMAKER_ASK", question)
end

function ns.Confirm(question, accept)
    StaticPopupDialogs.TABARDMAKER_CONFIRM = {
        text = "%s", button1 = YES, button2 = NO, OnAccept = accept,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
    StaticPopup_Show("TABARDMAKER_CONFIRM", question)
end
