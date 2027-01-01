-- Tabard Maker - Stage: the fitting room, with one dummy or three, or the player's character at the vendor
local ADDON, ns = ...
local L = ns.L

local WIDTH, HEIGHT, CARD = 384, 404, 122
local ALONE, TOGETHER = 394, 2 * CARD   -- height of a dummy, twice its width
local SPACING = CARD + 9                -- side by side, each one stands above its card

local stage
local figures = {}
local facing = 0   -- 0 shows the front, half a turn shows the back
local model        -- the vendor's, while the game lends it

-- Side by side shows the three tabards, otherwise the one being worked on.
local function Shown()
    if ns.db.compare then return { 1, 2, 3 } end
    return { ns.db.look }
end

------------------------------------------------------------------------
-- The character. Only the game's own model wears a whole tabard, and only at the vendor.
------------------------------------------------------------------------
function ns.TurnModel() model:SetRotation(facing, false) end

-- The game draws the character a little to the left and low, to leave room for its arrows.
function ns.StageModel(vendorModel)
    model = vendorModel
    model:SetParent(stage)
    model:SetFrameLevel(stage:GetFrameLevel() + 2)
    model:SetSize(WIDTH, HEIGHT)
    model:ClearAllPoints()
    model:SetPoint("CENTER", WIDTH * .11, HEIGHT * .05)
    ns.TurnModel()
end

------------------------------------------------------------------------
-- Drawing it all
------------------------------------------------------------------------
function ns.RefreshVendor()
    if not stage then return end
    local lent = ns.IsModelLent()
    stage.Vendor:SetShown(ns.AtVendor() and not lent)
    stage.Buy:SetShown(lent)
    stage.Game:SetShown(lent)
    stage.Words:SetShown(lent)
    if not lent then return end
    stage.Words:SetText(ns.VendorWords() or "")
    stage.Buy:SetText(L.BUY:format(ns.Price()))
    stage.Buy:SetEnabled(ns.CanBuy())
end

function ns.RefreshStage()
    local shown, lent = Shown(), ns.IsModelLent()
    local alive = lent and not ns.db.compare
    for i, look in ipairs(shown) do
        figures[i] = figures[i] or ns.CreateMannequin(stage, ALONE)
        figures[i]:Resize(#shown > 1 and TOGETHER or ALONE)
        figures[i]:SetPoint("CENTER", #shown > 1 and (i - 2) * SPACING or 0, 0)
        figures[i]:SetBehind(math.cos(facing) < 0)
        figures[i]:SetDesign(ns.LookDesign(look))
    end
    for i, figure in ipairs(figures) do figure:SetShown(shown[i] ~= nil and not alive) end
    if lent then
        model:SetShown(alive)
        ns.DressModel()
    end
    for i, card in ipairs(stage.cards) do
        card.Flat:SetDesign(ns.LookDesign(i))
        card.Chosen:SetShown(i == ns.db.look)
    end
    stage.Compare:SetText(ns.db.compare and L.ONE or L.COMPARE)
    ns.RefreshVendor()
end

------------------------------------------------------------------------
-- The mouse: a drag turns the character, a click on a dummy chooses its tabard
------------------------------------------------------------------------
local function CursorX(over) return GetCursorPosition() / over:GetEffectiveScale() end

local function Follow(over)
    if not ns.IsModelLent() then return over:SetScript("OnUpdate", nil) end
    local x = CursorX(over)
    facing = (facing + (x - over.x) / 80) % (2 * math.pi)
    over.x = x
    ns.TurnModel()
end

local function CreateOverlay()
    local over = CreateFrame("Frame", nil, stage)
    over:SetAllPoints()
    over:SetFrameLevel(stage:GetFrameLevel() + 20)
    over:EnableMouse(true)
    over:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" or ns.db.compare or not ns.IsModelLent() then return end
        self.x = CursorX(self)
        self:SetScript("OnUpdate", Follow)
    end)
    over:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    over:SetScript("OnMouseUp", function(self, button)
        self:SetScript("OnUpdate", nil)
        if button ~= "LeftButton" or not ns.db.compare then return end
        local x = (CursorX(self) - self:GetLeft() - WIDTH / 2) / SPACING
        ns.PlayKit("IG_CHARACTER_INFO_TAB")
        ns.SelectLook(math.max(1, math.min(math.floor(x + .5) + 2, ns.LOOKS)))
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
    stage.Vendor = ns.CreateTextButton(stage.Over, L.VENDOR_TRY, WIDTH - 60, ns.TryAtVendor)
    stage.Vendor:SetPoint("BOTTOM", 0, 8)
    ns.Tip(stage.Vendor, L.VENDOR_TRY, L.VENDOR_TRY_TT)
    stage.Buy = ns.CreateTextButton(stage.Over, "", 184, ns.Buy)
    stage.Buy:SetPoint("BOTTOMLEFT", 6, 8)
    stage.Game = ns.CreateTextButton(stage.Over, L.GAME_WINDOW, 184, ns.ShowGameWindow)
    stage.Game:SetPoint("BOTTOMRIGHT", -6, 8)
    stage.Words = stage.Over:CreateFontString(nil, "ARTWORK", "GameFontHighlight")   -- what the vendor says
    stage.Words:SetPoint("TOP", 0, -10)
    stage.Words:SetWidth(WIDTH - 24)

    stage.Turn = ns.CreateTextButton(window, L.TURN, 150, function()
        facing = math.cos(facing) < 0 and 0 or math.pi
        if ns.IsModelLent() then ns.TurnModel() end
        ns.RefreshStage()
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
