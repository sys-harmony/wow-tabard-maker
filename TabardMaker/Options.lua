-- Tabard Maker - Options: the options panel, the add-ons menu entry and the key binding
local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------
-- Options panel (Game Menu > Options > AddOns > Tabard Maker)
------------------------------------------------------------------------
local category
local settings = {}   -- registered settings, by saved key

local OPTIONS = {
    { key = "replace",     label = "OPT_REPLACE", default = true },
    { key = "collect",     label = "OPT_COLLECT", default = true },
    { key = "sound",       label = "OPT_SOUND",   default = true },
    { key = "showMinimap", label = "OPT_MINIMAP", default = true, onChange = function() ns.UpdateMinimapButton() end },
}

function ns.InitOptions()
    if category or not (Settings and Settings.RegisterVerticalLayoutCategory) then return end
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory(L.ADDON_NAME)
    if CreateSettingsButtonInitializer then
        layout:AddInitializer(CreateSettingsButtonInitializer(L.OPT_WINDOW, L.OPT_OPEN, ns.OpenWindow, nil, true))
    end
    for _, option in ipairs(OPTIONS) do
        local setting = Settings.RegisterAddOnSetting(category, "TabardMaker_" .. option.key, option.key,
            ns.db, Settings.VarType.Boolean, L[option.label], option.default)
        if option.onChange then setting:SetValueChangedCallback(option.onChange) end
        Settings.CreateCheckbox(category, setting, L[option.label .. "_TT"])
        settings[option.key] = setting
    end
    Settings.RegisterAddOnCategory(category)
end

-- Changes an option from code (a slash command) so the options panel stays in step.
function ns.SetOption(key, value)
    if settings[key] then settings[key]:SetValue(value) else ns.db[key] = value end
end

function ns.OpenOptions()
    if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID()) end
end

------------------------------------------------------------------------
-- Add-on compartment (the add-ons menu next to the minimap)
------------------------------------------------------------------------
function TabardMaker_OnAddonCompartmentClick(addonName, mouseButton)
    if mouseButton == "RightButton" then ns.OpenOptions() else ns.ToggleWindow() end
end

-- Shared by the add-on compartment and the minimap button.
function ns.ShowSummaryTooltip(owner, anchor)
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_LEFT")
    GameTooltip_SetTitle(GameTooltip, L.ADDON_NAME)
    GameTooltip_AddNormalLine(GameTooltip, L.SUMMARY_SAVED:format(#ns.db.saved))
    if ns.db.unseen > 0 then GameTooltip_AddNormalLine(GameTooltip, L.SUMMARY_NEW:format(ns.db.unseen)) end
    GameTooltip_AddBlankLineToTooltip(GameTooltip)
    GameTooltip_AddInstructionLine(GameTooltip, L.MINIMAP_LEFT)
    GameTooltip_AddInstructionLine(GameTooltip, L.MINIMAP_RIGHT)
    GameTooltip:Show()
end

function TabardMaker_OnAddonCompartmentEnter(addonName, menuButtonFrame)
    ns.ShowSummaryTooltip(menuButtonFrame, "ANCHOR_LEFT")
end

function TabardMaker_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end

------------------------------------------------------------------------
-- Key binding (Options > Keybindings > AddOns)
------------------------------------------------------------------------
BINDING_HEADER_TABARDMAKER = L.ADDON_NAME
BINDING_NAME_TABARDMAKER_TOGGLE = L.OPT_WINDOW

function TabardMaker_Toggle() ns.ToggleWindow() end
