-- Tabard Maker tests - a fake WoW client, to run the addon outside the game.
-- tests/run.lua sets ADDON_DIR, TOC_FILES and LOCALE_UNDER_TEST, runs this file, which loads
-- the addon from its TOC as the game does, then hands the returned table to each scenario in
-- tests/scenarios/, in order, in one game.
--
-- The client is strict: a widget method it does not know is an error, so a typo or a method
-- of another widget shows up here. Widgets know where they stand (see Rect): the scenarios
-- check that nothing overlaps or sticks out of the window, in every language.
--
--   S     the game world the scenarios set: guild, group, target, cursor, how the 3D model behaves...
--   seen  what the client recorded: chat, sounds, menus, popups, tooltip lines...
local LOCALE = LOCALE_UNDER_TEST or "frFR"

local S = {
    chatLocked = false, cursorX = 0, cursorY = 0,
    guild = true, canSpeak = true, group = nil,   -- group: "party", "raid" or "instance"
    target = nil,                                 -- { name =, realm =, friend =, player = }
    crest = nil,                                  -- what C_GuildInfo tells of the guild's tabard
    model = "works",   -- the vendor's 3D model: "works" or "steps" (ignores jumps)
    worn = { 10, 3, 7, 1, 20 },                   -- what a new model wears; border 7 is a blank texture
    combat = false, addons = {},                  -- addons: [name] = true for the other ones that are loaded
    timers = {},
}
local seen = { said = {}, typed = {}, chat = {}, printed = {}, sounds = {}, tooltip = {}, menu = {}, settings = {} }

------------------------------------------------------------------------
-- Widgets
------------------------------------------------------------------------
local Widget = {}
local widgets = {}
local WidgetMeta = {
    __index = function(self, key)
        local method = Widget[key]
        if method then return method end
        -- Fields of the addon start with a capital letter or are plain data: absent is nil.
        -- A method call on an absent field fails by itself, with its name.
        return nil
    end,
}

local FONT_SIZE = { GameFontNormalSmall = 10, GameFontHighlightSmall = 10, GameFontHighlight = 12,
                    GameFontNormal = 12 }

local function New(kind, parent)
    local w = setmetatable({ kind = kind, parent = parent, children = {}, scripts = {}, events = {}, points = {},
                             shown = true, enabled = true, text = "", width = 0, height = 0, alpha = 1 }, WidgetMeta)
    if parent and parent.children then table.insert(parent.children, w) end
    table.insert(widgets, w)
    return w
end

local function run(self, script, ...)
    for _, fn in ipairs(self.scripts[script] or {}) do fn(self, ...) end
end

function Widget:SetScript(script, fn) self.scripts[script] = { fn } end
function Widget:HookScript(script, fn)
    self.scripts[script] = self.scripts[script] or {}
    table.insert(self.scripts[script], fn)
end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:UnregisterEvent(event) self.events[event] = nil end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Widget:Show() if not self.shown then self.shown = true; run(self, "OnShow") end end
function Widget:Hide() if self.shown then self.shown = false; run(self, "OnHide") end end
function Widget:SetShown(shown)
    assert(type(shown) == "boolean", "SetShown wants a boolean, got " .. type(shown))
    if shown then self:Show() else self:Hide() end
end
function Widget:SetSize(w, h) self.width, self.height = w, h end
function Widget:SetWidth(w) self.width = w end
function Widget:SetHeight(h) self.height = h end
function Widget:GetWidth() return self.width end
function Widget:GetHeight() return self.height end
function Widget:GetCenter() return 1000, 700 end
function Widget:GetEffectiveScale() return 1 end
function Widget:GetParent() return self.parent end
function Widget:SetParent(parent)
    for i, child in ipairs(self.parent.children) do if child == self then table.remove(self.parent.children, i) break end end
    self.parent = parent
    table.insert(parent.children, self)
end
function Widget:GetChildren()
    local frames = {}
    for _, child in ipairs(self.children) do if child.kind ~= "Texture" and child.kind ~= "FontString" and child.kind ~= "MaskTexture" then frames[#frames + 1] = child end end
    return unpack(frames)
end
function Widget:GetSize() return self.width, self.height end
function Widget:GetNumPoints() return #self.points end
function Widget:SetPoint(point, a, b, c, d)
    local relative, relativePoint, x, y = self.parent, point, 0, 0
    if type(a) == "table" then
        relative = a
        if type(b) == "string" then relativePoint, x, y = b, c or 0, d or 0 else x, y = b or 0, c or 0 end
    elseif type(a) == "number" then
        x, y = a, b
    end
    for i, p in ipairs(self.points) do if p[1] == point then table.remove(self.points, i) break end end
    table.insert(self.points, { point, relative, relativePoint, x, y })
end
function Widget:GetPoint(i) return unpack(self.points[i or 1]) end
function Widget:ClearAllPoints() self.points = {} end
function Widget:SetAllPoints(other)
    self.points = { { "TOPLEFT", other or self.parent, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", other or self.parent, "BOTTOMRIGHT", 0, 0 } }
end
function Widget:SetAlpha(a) self.alpha = a end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:SetFrameLevel(level) self.level = level end
function Widget:GetFrameLevel() return self.level or 1 end

local function Only(kinds, name, fn)
    Widget[name] = function(self, ...)
        assert((" " .. kinds .. " "):find(" " .. self.kind .. " ", 1, true), name .. " does not exist on a " .. self.kind)
        return fn(self, ...)
    end
end
local FRAMES = "Frame Button EditBox EventFrame TabardModel"
Only(FRAMES, "EnableMouse", function(self, on) assert(type(on) == "boolean"); self.mouse = on end)
Only(FRAMES, "IsMouseEnabled", function(self) if self.mouse == nil then return self.kind == "Button" end return self.mouse end)
for _, name in ipairs({ "SetToplevel", "SetClampedToScreen", "SetMovable", "EnableMouseWheel",
                        "RegisterForDrag", "StartMoving", "StopMovingOrSizing" }) do
    Only(FRAMES, name, function() end)
end
Only(FRAMES, "CreateTexture", function(self, name, layer, template, level)
    assert(layer and template == nil, "a texture wants a layer, and no template")
    local t = New("Texture", self)
    t.layer, t.level = layer, level or 0
    return t
end)
Only(FRAMES, "CreateFontString", function(self, name, layer, font)
    assert(FONT_SIZE[font], "unknown font " .. tostring(font))
    local t = New("FontString", self); t.font = font; return t
end)
Only("Button", "RegisterForClicks", function(self, ...) self.clicks = { ... } end)
for _, state in ipairs({ "Normal", "Pushed", "Disabled", "Highlight" }) do
    Only("Button", "Set" .. state .. "Texture", function(self, file, blend)
        assert(blend == nil or state == "Highlight", "only the highlight takes a blend mode")
        self[state:lower() .. "Texture"] = file
    end)
end
Only("Button EditBox", "SetEnabled", function(self, on)
    assert(type(on) == "boolean")
    if on == self.enabled then return end
    self.enabled = on
    run(self, on and "OnEnable" or "OnDisable")
end)
Only("Button EditBox", "IsEnabled", function(self) return self.enabled end)
Only("Button", "Click", function(self) if self.enabled then run(self, "OnClick", "LeftButton") end end)
Only("Button", "LockHighlight", function() end)
Only("Button", "UnlockHighlight", function() end)
Only("Texture MaskTexture", "SetTexture", function(self, file, wrapX, wrapY)
    assert(self.kind == "Texture" or wrapX and wrapX == wrapY, "a mask must not repeat itself")
    self.texture = file
end)
Only(FRAMES, "CreateMaskTexture", function(self) return New("MaskTexture", self) end)
Only("Texture", "AddMaskTexture", function(self, mask) assert(mask.kind == "MaskTexture"); self.mask = mask end)
Only("Texture", "SetColorTexture", function(self, r, g, b, a) self.color = { r, g, b, a } end)
Only("Texture", "SetVertexColor", function(self, r, g, b) self.vertex = { r, g, b } end)
function CreateColor(r, g, b, a) return { r, g, b, a } end
Only("Texture", "SetGradient", function(self, way, low, high)
    assert(way == "VERTICAL" or way == "HORIZONTAL")
    self.gradient = { low, high }
end)
-- Left, right, top, bottom; or the corners: upper left x and y, lower left, upper right, lower right.
Only("Texture", "SetTexCoord", function(self, ...)
    self.coords = { ... }
    assert(#self.coords == 4 or #self.coords == 8)
    for _, v in ipairs(self.coords) do assert(v >= 0 and v <= 1, "outside of the texture") end
end)
Only("FontString", "SetTextColor", function(self, r, g, b) self.color = { r, g, b } end)
Only("FontString", "SetJustifyH", function() end)
Only("FontString", "SetJustifyV", function() end)
Only("FontString", "SetWordWrap", function(self, on) assert(type(on) == "boolean"); self.oneLine = not on end)
Only("EditBox", "SetAutoFocus", function() end)
Only("EditBox", "HighlightText", function(self) self.selected = true end)
Only("EditBox", "SetFocus", function(self) self.focused = true end)
Only("EditBox", "ClearFocus", function(self) self.focused = false end)

-- TabardModel, which only the game makes: it takes a moment to load, tells its textures and moves them by steps.
local PARTS = { 196, 17, 10, 17, 51 }
local function Loaded(self) return self.unit == "player" end
local function Border(v)
    if v[3] < 6 then return 180162 + 34 * v[3] + 2 * v[4] end
    return v[4] < 4 and 180366 + 8 * (v[3] - 6) + 2 * v[4] or 0
end
local function ModelFile(name, lower)
    Only("TabardModel", name, function(self) return Loaded(self) and lower(self.values) + 1 or 0 end)
end
ModelFile("GetUpperBackgroundFileName", function(v) return 180060 + 2 * v[5] end)
ModelFile("GetUpperEmblemFile", function(v) return ns_EmblemFile(v) end)
ModelFile("GetUpperBorderFile", function(v) return Border(v) end)
Only("TabardModel", "IsGuildTabard", function() return true end)
Only("TabardModel", "SetUnit", function(self, unit)
    self.unit, self.painted = unit, table.concat(self.values, ".")
    run(self, "OnModelLoaded")
end)
Only("TabardModel", "InitializeTabardColors", function(self) self.values = { unpack(S.worn) } end)
Only("TabardModel", "CycleVariation", function(self, part, delta)
    assert(PARTS[part] and delta % 1 == 0, "bad variation")
    self.moves = (self.moves or 0) + 1
    if not Loaded(self) then return end
    if S.model == "steps" then delta = delta > 0 and 1 or -1 end
    self.values[part] = (self.values[part] + delta) % PARTS[part]
end)
Only("TabardModel", "SetRotation", function(self, angle, animate) assert(animate == false); self.facing = angle end)
Only("TabardModel", "Save", function(self) seen.bought = table.concat(self.values, ".") end)

-- Width of a text, close to the game's fonts: about half its size per letter, all of it for Asian signs.
local function TextWidth(text, size)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local width = 0
    for char in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        width = width + (#char >= 3 and size or #char == 2 and size * .6 or char:find("[%u%d]") and size * .62 or size * .5)
    end
    return width
end
function Widget:SetText(text)
    assert(self.kind ~= "Texture" and (type(text) == "string" or type(text) == "number"), "bad text")
    self.text = tostring(text)
    if self.kind == "EditBox" then run(self, "OnTextChanged") end
end
function Widget:GetText() return self.text end
function Widget:GetTextWidth() return TextWidth(self.text, 12) end

-- PortraitFrameTemplate
local Portrait = {}
function Portrait:SetTitle(text) self.title = text end
function Portrait:SetPortraitToAsset(file) self.portrait = file end

-- MinimalScrollBar: what the addon uses of the game's ScrollBarMixin
local ScrollBar = { visibleExtent = 0, pan = .1, percentage = 0 }
local function Saturate(v) return math.max(0, math.min(v, 1)) end
function ScrollBar:RegisterCallback(event, fn, owner)
    assert(event == "OnScroll" and owner, "unknown scroll bar event " .. tostring(event))
    self.onScroll, self.owner = fn, owner
end
function ScrollBar:SetVisibleExtentPercentage(v) self.visibleExtent = Saturate(v) end
function ScrollBar:SetPanExtentPercentage(v) self.pan = Saturate(v) end
function ScrollBar:HasScrollableExtent() return self.visibleExtent > 0 and self.visibleExtent < 1 end
function ScrollBar:GetScrollPercentage() return self.percentage end
function ScrollBar:SetScrollPercentage(v)
    self.percentage = Saturate(v)
    self.onScroll(self.owner, self.percentage)
end
function ScrollBar:ScrollStepInDirection(direction) self:SetScrollPercentage(self.percentage + direction * self.pan) end
function ScrollBar:OnMouseWheel(delta) self:SetScrollPercentage(self.percentage - delta * Saturate(self.pan * 2)) end

local TEMPLATES = { PortraitFrameTemplate = "Frame", InputBoxInstructionsTemplate = "EditBox",
                    UIPanelButtonTemplate = "Button", MinimalScrollBar = "EventFrame" }
function CreateFrame(kind, name, parent, template)
    assert((" " .. FRAMES .. " "):find(" " .. kind .. " ", 1, true), "unknown frame type " .. tostring(kind))
    assert(kind ~= "TabardModel", "two of them disturb each other, and they wear half a tabard away from the vendor")
    assert(not template or TEMPLATES[template] == kind, "wrong template " .. tostring(template))
    local f = New(kind, parent or false)
    f.template, f.name = template, name
    if template == "PortraitFrameTemplate" then for k, v in pairs(Portrait) do f[k] = v end end
    if template == "MinimalScrollBar" then for k, v in pairs(ScrollBar) do f[k] = v end; f.width = 8 end
    if template == "InputBoxInstructionsTemplate" then f.Instructions = New("FontString", f); f.Instructions.font = "GameFontHighlightSmall" end
    if name then _G[name] = f end
    return f
end

-- Where a widget stands, from the window's top left corner: left, top, right, bottom (y goes down).
local EDGE = { TOPLEFT = { 0, 0 }, TOP = { .5, 0 }, TOPRIGHT = { 1, 0 }, LEFT = { 0, .5 }, CENTER = { .5, .5 },
               RIGHT = { 1, .5 }, BOTTOMLEFT = { 0, 1 }, BOTTOM = { .5, 1 }, BOTTOMRIGHT = { 1, 1 } }
local function Rect(w)
    if w == TabardMakerFrame then return 0, 0, w.width, w.height end
    local x1, y1, x2, y2
    assert(#w.points > 0, "a widget without a place")
    for _, p in ipairs(w.points) do
        local l, t, r, b = Rect(p[2])
        local on, at = EDGE[p[1]], EDGE[p[3]]
        local x, y = l + (r - l) * at[1] + p[4], t + (b - t) * at[2] - p[5]
        if #w.points == 1 then
            local width = w.width > 0 and w.width or w.kind == "FontString" and TextWidth(w.text, FONT_SIZE[w.font]) or 0
            local height = w.height > 0 and w.height or w.kind == "FontString" and FONT_SIZE[w.font] + 2 or 0
            return x - width * on[1], y - height * on[2], x + width * (1 - on[1]), y + height * (1 - on[2])
        end
        if on[1] == 0 then x1 = x elseif on[1] == 1 then x2 = x end
        if on[2] == 0 then y1 = y elseif on[2] == 1 then y2 = y end
    end
    return x1, y1, x2 or x1 + w.width, y2 or y1 + w.height
end

------------------------------------------------------------------------
-- The mouse, and time
------------------------------------------------------------------------
local function click(w, button)
    assert(w:IsVisible(), "clicked a hidden widget")
    if w.enabled then run(w, "OnClick", button or "LeftButton") end
end
-- Presses a mouse button on a widget, moves the mouse and lets go.
local function drag(w, button, dx, dy)
    run(w, "OnMouseDown", button)
    S.cursorX, S.cursorY = S.cursorX + dx, S.cursorY + dy
    run(w, "OnUpdate", .1)
    run(w, "OnMouseUp", button)
end
-- Lets the timers run, this many times.
local function wait(rounds)
    for _ = 1, rounds or 5 do
        local due = S.timers
        S.timers = {}
        for _, fn in ipairs(due) do fn() end
    end
end
local function hover(w) run(w, "OnEnter") return seen.tooltip end

------------------------------------------------------------------------
-- The game's functions
------------------------------------------------------------------------
function GetLocale() return LOCALE end
function GetBuildInfo() return "1.60.1", "71619", "Dec 20 2026", 16001 end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
local SECRET = setmetatable({}, { __tostring = function() error("a secret was read") end, __concat = function() error("a secret was read") end })
function issecretvalue(v) return v == SECRET end
function PlaySound(kit) table.insert(seen.sounds, kit) end
SOUNDKIT = setmetatable({}, { __index = function(_, k) return k end })
UISpecialFrames, SlashCmdList, StaticPopupDialogs = {}, {}, {}
UIParent = New("Frame", false)
Minimap = New("Frame", false); Minimap.width, Minimap.height = 140, 140
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) table.insert(seen.chat, text) end }
YES, NO, OKAY, CANCEL = "Yes", "No", "Okay", "Cancel"
C_Timer = { After = function(_, fn) table.insert(S.timers, fn) end }
function GetCursorPosition() return S.cursorX, S.cursorY end

-- Players
LE_PARTY_CATEGORY_INSTANCE = 2
function IsInGuild() return S.guild end
function IsInRaid() return S.group == "raid" end
function IsInGroup(category) if category == 2 then return S.group == "instance" end return S.group ~= nil end
function UnitGUID(unit) assert(unit == "player"); return "Player-1-00000001" end
function UnitName(unit) assert(unit == "target"); if S.target then return S.target.name, S.target.realm end end
function UnitIsPlayer(unit) return S.target ~= nil and S.target.player ~= false end
function UnitIsFriend(a, b) return S.target ~= nil and S.target.friend ~= false end
function UnitIsUnit(a, b) return S.target ~= nil and S.target.self == true end
C_GuildInfo = {
    CanSpeakInGuildChat = function() return S.canSpeak end,
    GetGuildTabardInfo = function(unit) assert(unit == "player"); return S.crest end,
}

-- Chat
C_ChatInfo = {
    InChatMessagingLockdown = function() return S.chatLocked end,
    SendChatMessage = function(text, kind, language, target)
        assert(not S.chatLocked, "chat sent during a lockdown")
        assert(#text <= 255, "message too long")
        assert(not text:find("|", 1, true), "escape code in a chat message")
        assert((kind == "WHISPER") == (target ~= nil), "a whisper needs a player, and only a whisper")
        table.insert(seen.said, kind .. (target and " " .. target or "") .. ": " .. text)
    end,
}
local filters, callbacks = {}, {}
ChatFrameUtil = {
    AddMessageEventFilter = function(event, fn) assert(not filters[event]); filters[event] = fn end,
    OpenChat = function(text) table.insert(seen.typed, text) end,
}
EventRegistry = { RegisterCallback = function(_, event, fn, owner) callbacks[event] = function(...) fn(owner, ...) end end }
local fire
-- A line arrives in the chat. Returns what the chat window shows.
local function hear(kind, text, sender, guid)
    local event = "CHAT_MSG_" .. kind
    local shown = text
    if filters[event] then
        local hide, new = filters[event]({}, event, text, sender, "", "", "", "", 0, 0, "", 0, 1, guid)
        assert(not hide, "a filter hid a message")
        shown = new or text
    end
    fire(event, text, sender, "", "", "", "", 0, 0, "", 0, 1, guid or "Player-1-00000002")
    return shown
end
-- Clicks the first link of a chat line, as the game does with the links of addons.
local function clickLink(shown)
    local link, text = shown:match("|H(addon:.-)|h(.-)|h")
    callbacks.SetItemRef(assert(link, "no link in " .. shown), text, "LeftButton", {})
end

-- What the game does with a line typed in the chat.
local function typed(text)
    local command, rest = text:match("^(%S+)%s*(.-)$")
    for name, go in pairs(SlashCmdList) do
        local i = 1
        while _G["SLASH_" .. name .. i] do
            if _G["SLASH_" .. name .. i] == command:lower() then return go(rest) end
            i = i + 1
        end
    end
    error("unknown command " .. command)
end

-- The window of the tabard vendor. Hiding it ends the visit.
TabardFrame = New("Frame", false); TabardFrame.shown, TabardFrame.mouse = false, true
TabardFrame:SetScript("OnHide", function() seen.visitsEnded = (seen.visitsEnded or 0) + 1 end)
TabardModel = New("TabardModel", TabardFrame)
TabardModel.mouse, TabardModel.level = false, 5
TabardModel:SetSize(303, 317)
TabardModel:SetPoint("BOTTOM", TabardFrame, "BOTTOM", 0, 38)
TabardCharacterModelRotateLeftButton = New("Button", TabardModel)
TabardCharacterModelRotateRightButton = New("Button", TabardModel)
TabardFrameAcceptButton = New("Button", TabardFrame)
TabardFrameAcceptButton:SetScript("OnClick", function() TabardModel:Save() end)
TabardFrameGreetingText = New("FontString", TabardFrame)
TabardFrameGreetingText.text = "Welcome! Choose the symbol and the colors of your guild."
function TabardFrame_UpdateTextures() seen.vendorDrawn = (seen.vendorDrawn or 0) + 1 end
function GetTabardCreationCost() return 100000 end
function GetMoneyString(money) return money / 10000 .. "g" end
function InCombatLockdown() return S.combat or false end
function HideUIPanel(frame) assert(not S.combat, "an addon may not hide the game's windows in combat"); frame:Hide() end
C_AddOns = { IsAddOnLoaded = function(name) return S.addons[name] or false end }
-- The player talks to the vendor.
local function visit()
    TabardModel.unit = "player"
    TabardModel:InitializeTabardColors()
    TabardFrame:Show()
end

-- Tooltip, menus, popups
GameTooltip = {
    SetOwner = function(self, owner) self.owner = owner; seen.tooltip = {} end,
    IsShown = function(self) return self.owner ~= nil end,
    IsOwned = function(self, w) return self.owner == w end,
    Hide = function(self) self.owner = nil end,
    Show = function() end,
    SetText = function(_, text) assert(type(text) == "string"); table.insert(seen.tooltip, text) end,
    AddLine = function(_, text) assert(type(text) == "string"); table.insert(seen.tooltip, text) end,
    AddDoubleLine = function(_, a, b) table.insert(seen.tooltip, a .. "\t" .. b) end,
}
function GameTooltip_SetTitle(tip, text) tip:SetText(text) end
function GameTooltip_AddNormalLine(tip, text) tip:AddLine(text) end
function GameTooltip_AddInstructionLine(tip, text) tip:AddLine(text) end
function GameTooltip_AddBlankLineToTooltip(tip) tip:AddLine(" ") end
-- Menus: entries[i] = { text =, fn =, entries of its own menu }
local function MenuMethods(entries)
    function entries:CreateTitle(text) self.title = assert(text) end
    function entries:CreateButton(text, fn)
        assert(type(text) == "string" and not text:find("%%"), "bad menu text")
        local entry = MenuMethods({ text = text, fn = fn })
        table.insert(self, entry)
        return entry
    end
    return entries
end
MenuUtil = { CreateContextMenu = function(owner, build) seen.menu = MenuMethods({}); build(owner, seen.menu) end }
-- choose("Share", "To my guild") goes through the menus down to an entry.
local function find(...)
    local menu = seen.menu
    for _, text in ipairs({ ... }) do
        local found
        for _, entry in ipairs(menu) do if entry.text == text then found = entry end end
        if not found then return end
        menu = found
    end
    return menu
end
local function choose(...) return assert(find(...), "not in the menu: " .. table.concat({ ... }, " > ")).fn() end

-- Popups, with the edit box of the modern client
local popup
function StaticPopup_Show(which, text, _, data)
    local info = assert(StaticPopupDialogs[which])
    popup = New("Frame", false)
    popup.info, popup.text, popup.data = info, info.text:format(text), data
    local box = New("EditBox", popup)
    function popup:GetEditBox() assert(info.hasEditBox, "no edit box"); return box end
    if info.OnShow then info.OnShow(popup, data) end
    return popup
end
-- Types in the popup, then clicks its first button, or presses Enter.
local function answer(text, enter)
    local p = assert(popup, "no popup")
    if text then p:GetEditBox():SetText(text) end
    if enter then p.info.EditBoxOnEnterPressed(p:GetEditBox(), p.data) else
        if p.info.OnAccept then p.info.OnAccept(p, p.data) end
        p:Hide()
    end
    assert(not p:IsShown(), "the popup stays open")
    if popup == p then popup = nil end
end

-- Settings
Settings = {
    VarType = { Boolean = "boolean" },
    RegisterVerticalLayoutCategory = function(name) return { GetID = function() return 7 end }, { AddInitializer = function() end } end,
    RegisterAddOnSetting = function(_, variable, key, tbl, kind, name, default)
        assert(type(tbl[key]) == kind and type(name) == "string" and type(default) == kind, "bad setting " .. key)
        local setting = {}
        function setting:SetValueChangedCallback(fn) self.changed = fn end
        function setting:SetValue(v) tbl[key] = v; if self.changed then self.changed(self, v) end end
        seen.settings[key] = setting
        return setting
    end,
    CreateCheckbox = function(_, _, tooltip) assert(type(tooltip) == "string") end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function(id) seen.openedOptions = id end,
}
CreateSettingsButtonInitializer = function(name, text, fn) assert(name and text and fn); return {} end

------------------------------------------------------------------------
-- Load the addon as the client would, from the TOC.
------------------------------------------------------------------------
local ns = {}
function ns_EmblemFile(v) return ns.EmblemFile(v) end   -- 02_designs checks it against the game's table
for _, line in ipairs(TOC_FILES) do
    local path = line:gsub("\\", "/")
    assert(loadfile(ADDON_DIR .. path))("TabardMaker", ns)
end

function fire(event, ...)
    for _, w in ipairs(widgets) do if w.events[event] then run(w, "OnEvent", event, ...) end end
end

-- The addon prints its debug report: kept apart from the log.
local realPrint = print
function print(...)
    local words = { ... }
    for i = 1, select("#", ...) do words[i] = tostring(words[i]) end
    table.insert(seen.printed, table.concat(words, " "))
end
local T = { S = S, seen = seen, ns = ns, SECRET = SECRET, LOCALE = LOCALE, failures = 0, visit = visit,
            fire = fire, click = click, drag = drag, hover = hover, wait = wait, find = find, choose = choose, answer = answer,
            typed = typed, hear = hear, clickLink = clickLink, run = run, Rect = Rect, TextWidth = TextWidth }
function T.popup() return popup end
function T.section(name) realPrint("== " .. name) end
function T.check(condition, what)
    if condition then realPrint("ok   " .. what) else T.failures = T.failures + 1; realPrint("FAIL " .. what) end
end
function T.last(list) return list[#list] end
-- The code of the tabard being worked on, the one the vendor's character wears (nil until it is painted),
-- and the one a dummy wears.
function T.code() return ns.ToCode(ns.Current()) end
function T.worn(model) return model.painted == table.concat(model.values, ".") and ns.ToCode(model.values) or nil end
function T.wears(dummy)
    local design = {}
    for _, piece in ipairs(dummy.cloth) do ns.ReadFile(design, piece[1].texture) end
    return ns.ToCode(design)
end
return T
