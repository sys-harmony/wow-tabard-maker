-- Tabard Maker - Window: the fitting room on the left, the choices on the right
local ADDON, ns = ...
local L = ns.L

local WIDTH, HEIGHT, RIGHT, RIGHT_WIDTH = 820, 560, 412, 394
local TABS = { "create", "saved", "received" }

local window
local tab = "create"

local function DrawTabs()
    for _, button in ipairs(window.tabs) do
        local name = L["TAB_" .. button.name:upper()]
        if button.name == "received" and ns.db.unseen > 0 then name = name .. " (" .. ns.db.unseen .. ")" end
        button.Name:SetText(name)
        button.Chosen:SetShown(button.name == tab)
        button:SetAlpha(button.name == tab and 1 or .7)
    end
end

-- Draws everything again after any change. Nothing to do while the window is closed.
function ns.Refresh()
    if not (window and window:IsShown()) then return end
    if tab == "received" then ns.db.unseen = 0 end
    DrawTabs()
    window.pickers:SetShown(tab == "create")
    window.wardrobe:SetShown(tab ~= "create")
    ns.RefreshStage()
    if tab == "create" then ns.RefreshPickers() else ns.RefreshWardrobe() end
    for button, usable in pairs({ [window.Undo] = ns.CanUndo(), [window.Redo] = ns.CanRedo() }) do
        button:SetEnabled(usable)
        button:SetAlpha(usable and 1 or .35)
    end
end

function ns.ShowTab(name)
    tab = name
    if name ~= "create" then ns.ShowList(name) end
    ns.Refresh()
end

------------------------------------------------------------------------
-- Buttons under the choices, whatever the tab
------------------------------------------------------------------------
function ns.WearRandom()
    ns.PlayKit("GS_CHARACTER_CREATION_LOOK")
    ns.SetDesign(ns.RandomDesign(ns.Current(), ns.db.locks))
end

local function WearGuild()
    local design = ns.GuildDesign()
    if not design then return ns.Print(L.NO_GUILD_TABARD) end
    ns.PlayKit("GS_CHARACTER_CREATION_LOOK")
    ns.SetDesign(design)
end

local function CreateButtons(f)
    f.Random = ns.CreateTextButton(f, L.RANDOM, 100, ns.WearRandom)
    f.Undo = ns.CreatePictureButton(f, 24, "Interface\\Buttons\\UI-RotationLeft-Button-Up", ns.Undo)
    f.Redo = ns.CreatePictureButton(f, 24, "Interface\\Buttons\\UI-RotationRight-Button-Up", ns.Redo)
    f.Guild = ns.CreatePictureButton(f, 22, "Interface\\Icons\\INV_Shirt_GuildTabard_01", WearGuild)
    f.Save = ns.CreateTextButton(f, L.SAVE, 100, function() ns.SaveDesign(ns.Current()) end)
    f.Share = ns.CreateTextButton(f, L.SHARE, 100, ns.ShowShareMenu)
    ns.Tip(f.Random, L.RANDOM, L.RANDOM_TT)
    ns.Tip(f.Undo, L.UNDO)
    ns.Tip(f.Redo, L.REDO)
    ns.Tip(f.Guild, L.GUILD_TABARD)
    ns.Tip(f.Save, L.SAVE, L.SAVE_TT)
    ns.Tip(f.Share, L.SHARE, L.SHARE_TT)
    local x = RIGHT
    for _, button in ipairs({ f.Random, f.Undo, f.Redo, f.Guild, f.Save, f.Share }) do
        button:SetPoint("TOPLEFT", x, -526)
        x = x + button:GetWidth() + 4
    end
end

------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------
local function SavePosition(self)
    self:StopMovingOrSizing()
    local point, _, relativePoint, x, y = self:GetPoint(1)
    ns.db.position = { point, relativePoint, x, y }
end

local function CreateWindow()
    local f = CreateFrame("Frame", "TabardMakerFrame", UIParent, "PortraitFrameTemplate")
    f:Hide()
    f:SetSize(WIDTH, HEIGHT)
    f:SetTitle(L.ADDON_NAME)
    f:SetPortraitToAsset("Interface\\AddOns\\TabardMaker\\Media\\icon")
    f:SetFrameStrata("MEDIUM")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", SavePosition)
    f:SetScript("OnShow", function()
        ns.PlayKit("IG_CHARACTER_INFO_OPEN")
        ns.Refresh()
    end)
    f:SetScript("OnHide", function()
        ns.PlayKit("IG_CHARACTER_INFO_CLOSE")
        ns.LeaveVendor()
    end)
    local at = ns.db.position
    if type(at) == "table" and at[1] then
        f:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    else
        f:SetPoint("CENTER")
    end
    table.insert(UISpecialFrames, "TabardMakerFrame")   -- closes with Escape

    ns.CreateStage(f)
    f.tabs = {}
    for i, name in ipairs(TABS) do
        local button = ns.CreateTab(f, 128, function()
            ns.PlayKit("IG_CHARACTER_INFO_TAB")
            ns.ShowTab(name)
        end)
        button:SetPoint("TOPLEFT", RIGHT + (i - 1) * 133, -30)
        button.name = name
        f.tabs[i] = button
    end
    f.pickers, f.wardrobe = ns.CreatePickers(f), ns.CreateWardrobe(f)
    for _, panel in ipairs({ f.pickers, f.wardrobe }) do
        panel:SetSize(RIGHT_WIDTH, 456)
        panel:SetPoint("TOPLEFT", RIGHT, -62)
    end
    CreateButtons(f)
    return f
end

function ns.ToggleWindow()
    if not window then
        ns.LoadLooks()
        window = CreateWindow()
    end
    window:SetShown(not window:IsShown())
end

function ns.OpenWindow()
    if not (window and window:IsShown()) then ns.ToggleWindow() end
end
