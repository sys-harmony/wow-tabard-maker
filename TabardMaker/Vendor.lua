-- Tabard Maker - Vendor: at the tabard vendor, our window stands in for the game's
local ADDON, ns = ...
local L = ns.L

local COUNTS = ns.COUNTS

function ns.AtVendor() return TabardFrame ~= nil and TabardFrame:IsShown() end

------------------------------------------------------------------------
-- The game's model. It has no "set": CycleVariation(part, steps) moves a part forwards or backwards,
-- and the files of the cloth tell where it stands.
------------------------------------------------------------------------
-- What the model wears now. Parts it does not tell are missing.
function ns.ReadModel(model)
    local design = {}
    for _, method in ipairs({ "GetUpperBackgroundFileName", "GetUpperEmblemFile", "GetUpperBorderFile" }) do
        if model[method] then ns.ReadFile(design, model[method](model)) end
    end
    return design
end

-- Moves one part to a value. First in one jump, then step by step for a game that only knows steps.
-- A part may not tell where it stands: some of the game's borders are blank.
local function Steer(model, part, target)
    local now = ns.ReadModel(model)[part]
    if now and now ~= target then model:CycleVariation(part, target - now) end
    for _ = 1, COUNTS[part] + 10 do
        if ns.ReadModel(model)[part] == target then return true end
        model:CycleVariation(part, 1)
    end
    return false
end

-- Puts a design on the model. Returns whether all of it is there.
local function PutOn(model, design)
    local now = ns.ReadModel(model)
    if not (now[ns.EMBLEM] and now[ns.BACKGROUND]) then return false end   -- still loading
    if ns.IsComplete(now) and ns.SameDesign(now, design) then return true end
    local done = true
    for part = 1, 5 do done = Steer(model, part, design[part]) and done end
    model:SetUnit("player")   -- the character is painted when it loads
    return done
end

------------------------------------------------------------------------
-- Standing in for the game's window. Hiding it would end the visit, so it stays there, invisible and
-- out of the mouse's way, and lends its model to our stage.
------------------------------------------------------------------------
local lent   -- what to put back afterwards; nil when the game's window is itself

function ns.IsModelLent() return lent ~= nil end

local function Quiet(frame, quieted)
    if frame:IsMouseEnabled() then
        frame:EnableMouse(false)
        quieted[#quieted + 1] = frame
    end
    for _, child in ipairs({ frame:GetChildren() }) do Quiet(child, quieted) end
end

local function ShowRotateButtons(shown)
    TabardCharacterModelRotateLeftButton:SetShown(shown)
    TabardCharacterModelRotateRightButton:SetShown(shown)
end

local function StandIn()
    local model = TabardModel
    if lent or not ns.AtVendor() or model:GetParent() ~= TabardFrame then return end   -- or another addon has it
    local opened = not (TabardMakerFrame and TabardMakerFrame:IsShown())
    ns.OpenWindow()
    lent = { points = {}, quieted = {}, level = model:GetFrameLevel(), opened = opened }
    lent.width, lent.height = model:GetSize()
    for i = 1, model:GetNumPoints() do lent.points[i] = { model:GetPoint(i) } end
    ShowRotateButtons(false)
    ns.StageModel(model)
    TabardFrame:SetAlpha(0)
    Quiet(TabardFrame, lent.quieted)
    ns.Refresh()
end

-- Returns whether our window only opened for the visit.
local function StepAside()
    if not lent then return end
    local back, model = lent, TabardModel
    lent = nil
    model:SetParent(TabardFrame)
    model:SetFrameLevel(back.level)
    model:SetSize(back.width, back.height)
    model:ClearAllPoints()
    for _, point in ipairs(back.points) do model:SetPoint(unpack(point)) end
    model:SetRotation(0, false)
    model:Show()
    ShowRotateButtons(true)
    for _, frame in ipairs(back.quieted) do frame:EnableMouse(true) end
    TabardFrame:SetAlpha(1)
    TabardFrame_UpdateTextures()
    return back.opened
end

------------------------------------------------------------------------
-- The visit
------------------------------------------------------------------------
-- Dresses the character on our stage. Returns whether the game took the whole tabard.
function ns.DressModel() return PutOn(TabardModel, ns.Current()) end

-- The game decides who may buy, and when: its own button knows.
function ns.CanBuy() return TabardFrameAcceptButton:IsEnabled() end
function ns.VendorWords() return TabardFrameGreetingText:GetText() end
function ns.Price() return GetMoneyString(GetTabardCreationCost(), true) end

-- Buys what the character wears, once the player has seen the price and agreed.
function ns.Buy()
    ns.Confirm(L.BUY_ASK:format(ns.Price()), function()
        if not (lent and ns.CanBuy()) then return end
        if ns.DressModel() then TabardFrameAcceptButton:Click() else ns.Print(L.VENDOR_FAILED) end
    end)
end

-- Back to the game's window, without leaving the vendor.
function ns.ShowGameWindow()
    StepAside()
    TabardMakerFrame:Hide()
end

-- For a visit where the game's window stays: hands the design over to it.
function ns.TryAtVendor()
    local done = PutOn(TabardModel, ns.Current())
    TabardFrame_UpdateTextures()
    ns.PlayKit("GS_CHARACTER_CREATION_LOOK")
    ns.Print(done and L.VENDOR_DONE or L.VENDOR_FAILED)
end

-- Our window closes: so does the visit. In combat the game keeps its windows to itself: it shows its own again.
function ns.LeaveVendor()
    if not lent then return end
    StepAside()
    if not InCombatLockdown() then HideUIPanel(TabardFrame) end
end

function ns.InitVendor()
    if not TabardFrame then return end
    local button = ns.CreateTextButton(TabardFrame, L.ADDON_NAME, 140, StandIn)
    button:SetPoint("TOP", TabardFrame, "BOTTOM", 0, -4)
    TabardFrame:HookScript("OnShow", function()
        -- Tabard Studio stands in for the same window: one at a time.
        if ns.db.replace and not C_AddOns.IsAddOnLoaded("TabardStudio") then StandIn() else ns.Refresh() end
    end)
    TabardFrame:HookScript("OnHide", function()
        if StepAside() then TabardMakerFrame:Hide() else ns.Refresh() end
    end)
    for _, script in ipairs({ "OnEnable", "OnDisable" }) do TabardFrameAcceptButton:HookScript(script, ns.RefreshVendor) end
    TabardModel:HookScript("OnModelLoaded", function() if lent then ns.TurnModel() end end)
end
