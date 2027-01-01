-- Tabard Maker - Stage: the fitting room, with the player's character wearing the tabards
local ADDON, ns = ...
local L = ns.L

local WIDTH, HEIGHT, CARD = 384, 404, 122
local NEAREST, FARTHEST, NORMAL = .35, 1.6, .9
local SPACING, SLIM = 112, 160   -- side by side

ns.view = { facing = 0, distance = NORMAL, x = 0, z = 0 }   -- how we look at the characters

local stage
local figures = {}   -- [1-3] = { model =, flat = }: where a tabard is shown

-- Side by side shows the three tabards, otherwise the one being worked on.
local function Shown()
    if ns.db.compare then return { 1, 2, 3 } end
    return { ns.db.look }
end

------------------------------------------------------------------------
-- Figures: a mannequin, or a flat tabard when the game refuses
------------------------------------------------------------------------
local function ShowState()
    local refused, shown = false, Shown()
    for i, look in ipairs(shown) do
        local figure = figures[i]
        local worn = figure.model and figure.model.state ~= "refused"
        if not worn then
            refused = true
            local width = #shown > 1 and 108 or 290
            figure.flat = figure.flat or ns.CreateFlat(stage, width, width)
            figure.flat:Resize(width, width * .965)
            figure.flat:ClearAllPoints()
            figure.flat:SetPoint("CENTER", figure.x, 0)
            figure.flat:SetDesign(ns.LookDesign(look))
        end
        if figure.flat then figure.flat:SetShown(not worn) end
    end
    stage.Message:SetShown(refused)
end

local function Dress(figure, look, slim)
    local model = figure.model
    if not model then return end
    model.far = slim and 1.3 or 1
    model:SetSize(slim and SLIM or WIDTH - 8, HEIGHT - 8)
    model:ClearAllPoints()
    model:SetPoint("CENTER", figure.x, 0)
    model.design = ns.LookDesign(look)
    if model:IsShown() then model:Wear(model.design) else model:Show() end
    model:Place()
end

function ns.RefreshStage()
    local shown = Shown()
    for i in ipairs(shown) do   -- all of them exist before the first one is dressed
        figures[i] = figures[i] or { model = ns.CreateMannequin(stage, ShowState) }
        figures[i].x = #shown > 1 and (i - 2) * SPACING or 0
    end
    for i, figure in ipairs(figures) do
        if shown[i] then
            Dress(figure, shown[i], #shown > 1)
        else
            if figure.model then figure.model:Hide() end
            if figure.flat then figure.flat:Hide() end
        end
    end
    ShowState()
    for i, card in ipairs(stage.cards) do
        card.Flat:SetDesign(ns.LookDesign(i))
        card.Chosen:SetShown(i == ns.db.look)
    end
    stage.Compare:SetText(ns.db.compare and L.ONE or L.COMPARE)
    stage.Vendor:SetShown(ns.AtVendor())
    stage.Hint:SetShown(not ns.AtVendor())
end

local function PlaceAll()
    for i = 1, #Shown() do
        if figures[i].model then figures[i].model:Place() end
    end
end

------------------------------------------------------------------------
-- The mouse: left button turns, right button moves, wheel zooms
------------------------------------------------------------------------
local function Cursor()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    return x / scale, y / scale
end

local function Follow(over)
    local x, y = Cursor()
    local dx, dy = x - over.x, y - over.y
    if math.abs(dx) + math.abs(dy) < 1 then return end
    over.x, over.y, over.moved = x, y, true
    if over.button == "LeftButton" then
        ns.view.facing = (ns.view.facing + dx / 80) % (2 * math.pi)
    else
        local yards = ns.view.distance / 180
        ns.view.x = math.max(-1, math.min(ns.view.x + dx * yards, 1))
        ns.view.z = math.max(-1.5, math.min(ns.view.z + dy * yards, 1.5))
    end
    PlaceAll()
end

local function CreateOverlay()
    local over = CreateFrame("Frame", nil, stage)
    over:SetAllPoints()
    over:SetFrameLevel(stage:GetFrameLevel() + 20)
    over:EnableMouse(true)
    over:EnableMouseWheel(true)
    over:SetScript("OnMouseDown", function(self, button)
        self.button, self.moved = button, false
        self.x, self.y = Cursor()
        self:SetScript("OnUpdate", Follow)
    end)
    over:SetScript("OnMouseUp", function(self, button)
        self:SetScript("OnUpdate", nil)
        if self.moved or button ~= "LeftButton" or not ns.db.compare then return end
        local x = (Cursor() - self:GetLeft() - WIDTH / 2) / SPACING   -- a click chooses a tabard
        ns.SelectLook(math.max(1, math.min(math.floor(x + .5) + 2, ns.LOOKS)))
    end)
    over:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    over:SetScript("OnMouseWheel", function(_, delta)
        ns.view.distance = math.max(NEAREST, math.min(ns.view.distance * (delta > 0 and .88 or 1 / .88), FARTHEST))
        PlaceAll()
    end)
    return over
end

------------------------------------------------------------------------
-- The three tabards, under the stage
------------------------------------------------------------------------
local function ShowLookMenu(card)
    GameTooltip:Hide()
    MenuUtil.CreateContextMenu(card, function(_, menu)
        menu:CreateTitle(ns.LookName(card.index))
        for other = 1, ns.LOOKS do
            if other ~= card.index then
                menu:CreateButton(L.COPY_HERE:format(ns.LookName(other)), function()
                    ns.SetDesign(ns.LookDesign(other), card.index)
                end)
            end
        end
        ns.AddShareMenu(menu:CreateButton(L.SHARE), ns.LookDesign(card.index))
    end)
end

local function CreateCard(parent, index)
    local card = ns.CreateTile(parent, CARD, 66, function(self, button)
        if button == "RightButton" then return ShowLookMenu(self) end
        ns.PlayKit("IG_CHARACTER_INFO_TAB")
        ns.SelectLook(index)
    end)
    card:SetPoint("TOPLEFT", stage, "BOTTOMLEFT", (index - 1) * (CARD + 9), -10)
    card.index = index
    card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    card.Flat = ns.CreateFlat(card, 60, 58)
    card.Flat:SetPoint("LEFT", 4, 0)
    card.Name = card:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    card.Name:SetPoint("LEFT", 70, 0)
    card.Name:SetText(("ABC"):sub(index, index))
    ns.Tip(card, ns.LookName(index), L.LOOK_TT)
    return card
end

function ns.CreateStage(window)
    stage = CreateFrame("Frame", nil, window)
    stage:SetSize(WIDTH, HEIGHT)
    stage:SetPoint("TOPLEFT", 14, -62)
    local back = stage:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(1, 1, 1)
    back:SetGradient("VERTICAL", CreateColor(.23, .21, .28, 1), CreateColor(.05, .05, .08, 1))
    back:SetAllPoints()
    window.stage, stage.figures = stage, figures

    stage.Over = CreateOverlay()
    stage.Message = stage.Over:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    stage.Message:SetPoint("TOP", 0, -16)
    stage.Message:SetWidth(WIDTH - 40)
    stage.Message:SetText(L.REFUSED)
    stage.Hint = stage.Over:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    stage.Hint:SetPoint("BOTTOM", 0, 8)
    stage.Hint:SetWidth(WIDTH - 20)
    stage.Hint:SetAlpha(.6)
    stage.Hint:SetText(L.HINT_STAGE)
    stage.Vendor = ns.CreateTextButton(stage.Over, L.VENDOR_TRY, WIDTH - 60, ns.TryAtVendor)
    stage.Vendor:SetPoint("BOTTOM", 0, 8)
    ns.Tip(stage.Vendor, L.VENDOR_TRY, L.VENDOR_TRY_TT)

    stage.Turn = ns.CreateTextButton(window, L.TURN, 150, function()
        local behind = math.cos(ns.view.facing) < 0
        ns.view.facing = behind and 0 or math.pi
        PlaceAll()
    end)
    stage.Turn:SetPoint("TOPLEFT", 88, -32)
    stage.Compare = ns.CreateTextButton(window, L.COMPARE, 150, function()
        ns.db.compare = not ns.db.compare
        ns.RefreshStage()
    end)
    stage.Compare:SetPoint("TOPLEFT", 248, -32)

    stage.cards = {}
    for i = 1, ns.LOOKS do stage.cards[i] = CreateCard(window, i) end
end
