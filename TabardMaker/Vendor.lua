-- Tabard Maker - Vendor: at the tabard vendor, hands the design over to the game's own window
local ADDON, ns = ...
local L = ns.L

function ns.AtVendor() return TabardFrame ~= nil and TabardFrame:IsShown() end

-- Only the game's Accept button can buy, and the player presses it.
function ns.TryAtVendor()
    local done = ns.PutOn(TabardModel, ns.Current())
    TabardFrame_UpdateTextures()
    ns.PlayKit("GS_CHARACTER_CREATION_LOOK")
    ns.Print(done and L.VENDOR_DONE or L.VENDOR_FAILED)
end

function ns.InitVendor()
    if not TabardFrame then return end
    local button = ns.CreateTextButton(TabardFrame, L.ADDON_NAME, 140, ns.ToggleWindow)
    button:SetPoint("TOP", TabardFrame, "BOTTOM", 0, -4)
    TabardFrame:HookScript("OnShow", ns.Refresh)
    TabardFrame:HookScript("OnHide", ns.Refresh)
end
