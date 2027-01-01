-- luacheck configuration (https://luacheck.readthedocs.io).
-- WoW: Forever runs Lua 5.1 (in game: /run print(_VERSION)).
std = "lua51"
max_line_length = false
-- Event handlers and callbacks receive arguments they do not always need.
unused_args = false

include_files = { "TabardMaker/**/*.lua" }

ignore = {
    "211/ADDON", -- local ADDON, ns = ...: not every file needs the addon name
}

-- Globals the addon defines: saved variables, slash commands, key bindings
-- and functions named in the TOC or in Bindings.xml.
globals = {
    "BINDING_HEADER_TABARDMAKER", "BINDING_NAME_TABARDMAKER_TOGGLE",
    "SLASH_TABARDMAKER1", "SLASH_TABARDMAKER2", "SlashCmdList", "StaticPopupDialogs",
    "TabardMaker_OnAddonCompartmentClick", "TabardMaker_OnAddonCompartmentEnter",
    "TabardMaker_OnAddonCompartmentLeave", "TabardMaker_Toggle", "TabardMakerDB",
}

-- The WoW API the addon reads. A name missing here is either new API to add,
-- or a typo.
read_globals = {
    "CANCEL", "C_AddOns", "C_ChatInfo", "C_GuildInfo", "ChatFrameUtil", "CreateColor", "CreateFrame", "CreateSettingsButtonInitializer",
    "C_Timer", "DEFAULT_CHAT_FRAME", "EventRegistry", "GameTooltip", "GameTooltip_AddBlankLineToTooltip",
    "GameTooltip_AddInstructionLine", "GameTooltip_AddNormalLine", "GameTooltip_SetTitle", "GetBuildInfo",
    "GetCursorPosition", "GetGuildTabardFiles", "GetLocale", "GetMinimapShape", "GetMoneyString",
    "GetTabardCreationCost", "HideUIPanel", "InCombatLockdown", "IsInGroup", "IsInGuild",
    "IsInRaid", "issecretvalue", "LE_PARTY_CATEGORY_INSTANCE", "MenuUtil", "Minimap", "NO", "OKAY",
    "PlaySound", "Settings", "SOUNDKIT", "StaticPopup_Show", "strtrim",
    "TabardCharacterModelRotateLeftButton", "TabardCharacterModelRotateRightButton", "TabardFrame",
    "TabardFrameAcceptButton", "TabardFrameGreetingText",
    "TabardFrame_UpdateTextures", "TabardMakerFrame", "TabardModel", "UIParent", "UISpecialFrames",
    "UnitGUID", "UnitIsFriend", "UnitIsPlayer", "UnitIsUnit", "UnitName", "wipe", "YES",
}
