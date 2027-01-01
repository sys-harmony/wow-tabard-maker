-- Tabard Maker - Core: saved data, small helpers, commands, startup
local ADDON, ns = ...
local L = ns.L

------------------------------------------------------------------------
-- Saved data (TabardMakerDB, for the whole account)
------------------------------------------------------------------------
-- Tabards are saved as codes, see Design.lua.
local SCHEMA = 1
local DEFAULTS = {
    showMinimap = true, minimapAngle = 160,
    sound = true,
    collect = true,    -- keep the tabards proposed in the chat
    looks = {},        -- [1-3] = code: the three tabards being worked on
    look = 1,          -- the one the choices apply to
    compare = false,   -- the three side by side
    locks = {},        -- [part] = true: kept by the random button
    saved = {},        -- { code =, name = }, newest first
    received = {},     -- { code =, name =, from = }, newest first
    unseen = 0,        -- how many of them are new
}
-- [n] upgrades data from schema n to n + 1. Never edit a published one: add the next.
local MIGRATIONS = {}

local function copyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            copyDefaults(v, dst[k])
        elseif type(dst[k]) ~= type(v) then
            dst[k] = v
        end
    end
end

-- Drops what is not a tabard, so that the rest of the addon can trust the lists.
local function Clean(list)
    for i = #list, 1, -1 do
        if type(list[i]) ~= "table" or not ns.FromCode(list[i].code) then table.remove(list, i) end
    end
end

function ns.LoadData()
    if type(TabardMakerDB) ~= "table" then TabardMakerDB = { schema = SCHEMA } end
    local db = TabardMakerDB
    if type(db.schema) ~= "number" then db.schema = SCHEMA end
    while db.schema < SCHEMA and MIGRATIONS[db.schema] do
        MIGRATIONS[db.schema](db)
        db.schema = db.schema + 1
    end
    copyDefaults(DEFAULTS, db)
    Clean(db.saved)
    Clean(db.received)
    ns.db = db
end

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------
function ns.IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100" .. L.ADDON_NAME .. "|r " .. msg)
end

function ns.PlayKit(name)
    if ns.db.sound and SOUNDKIT and SOUNDKIT[name] then PlaySound(SOUNDKIT[name]) end
end

-- At most this many bytes, without cutting a character in two.
function ns.Cut(text, bytes)
    if #text <= bytes then return text end
    while bytes > 0 and text:byte(bytes + 1) >= 128 and text:byte(bytes + 1) < 192 do bytes = bytes - 1 end
    return text:sub(1, bytes)
end

------------------------------------------------------------------------
-- Commands
------------------------------------------------------------------------
-- For bug reports, in English whatever the client.
local function Debug()
    local version, build, _, interface = GetBuildInfo()
    print(("Tabard Maker debug: %s.%s (%s) %s"):format(version, build, interface, GetLocale()))
    local figure = TabardMakerFrame and TabardMakerFrame.stage.figures[1]
    local model = figure and figure.model
    if not model then return print("  no model:", figure and "this client refused to create it" or "open the window first") end
    print("  state:", model.state or "loading", "tries:", model.tries, "visible:", model:IsVisible())
    print("  wanted:", ns.ToCode(model.design))
    local worn = ns.ReadModel(model)
    for part = 1, 5 do worn[part] = worn[part] and worn[part] + 1 or "?" end
    print("  worn:", table.concat(worn, "."))
    for _, method in ipairs({ "GetUpperBackgroundFileName", "GetLowerBackgroundFileName", "GetUpperEmblemFile",
                              "GetLowerEmblemFile", "GetUpperBorderFile", "GetLowerBorderFile", "IsGuildTabard" }) do
        print("  " .. method .. ":", tostring(model[method] and model[method](model)))
    end
    local guild = ns.GuildDesign()
    print("  guild:", guild and ns.ToCode(guild) or "none")
end

local function OnCommand(input)
    input = strtrim(input or "")
    local word = input:lower()
    local design = ns.FromCode(input)
    if design then
        ns.OpenWindow()
        ns.SetDesign(design)
    elseif word == "" then
        ns.ToggleWindow()
    elseif word == "random" then
        ns.OpenWindow()
        ns.WearRandom()
    elseif word == "options" or word == "config" then
        ns.OpenOptions()
    elseif word == "minimap" then
        ns.SetOption("showMinimap", not ns.db.showMinimap)
    elseif word == "debug" then
        Debug()
    else
        ns.Print(L.HELP_OPEN)
        ns.Print(L.HELP_CODE)
        ns.Print(L.HELP_RANDOM)
        ns.Print(L.HELP_OPTIONS)
        ns.Print(L.HELP_MINIMAP)
    end
end

SLASH_TABARDMAKER1, SLASH_TABARDMAKER2 = "/tabardmaker", "/tmaker"
SlashCmdList.TABARDMAKER = OnCommand

------------------------------------------------------------------------
-- Startup
------------------------------------------------------------------------
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON then return end
        self:UnregisterEvent("ADDON_LOADED")
        ns.LoadData()
    elseif event == "PLAYER_LOGIN" then
        ns.InitSharing()
        ns.InitVendor()
        ns.InitOptions()
        ns.UpdateMinimapButton()
    end
end)
