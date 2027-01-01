-- Tabard Maker - Share: proposing a tabard to other players in the chat, and keeping the ones they propose
local ADDON, ns = ...
local L = ns.L

-- A proposal is a plain chat line, "[Tabard Maker: 43.6.4.13.28 Red dragon]": everyone can read its
-- code, and it becomes a link for those who have the addon. The same words in every language.
local LINE = "%[Tabard Maker: ([%d%.]+) ?([^%]|]*)%]"
local LINK = "|cffffd100|Haddon:TabardMaker:%s|h[Tabard Maker: %s]|h|r"
local KEPT = 60   -- proposals

function ns.ShareText(design)
    local name = ns.NameOf(design)
    return ("[Tabard Maker: %s%s]"):format(ns.ToCode(design), name and " " .. name or "")
end

------------------------------------------------------------------------
-- Sending
------------------------------------------------------------------------
local function Send(design, channel, player)
    if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
        return ns.Print(L.CHAT_LOCKED)
    end
    C_ChatInfo.SendChatMessage(ns.ShareText(design), channel, nil, player)
end

local function GroupChannel()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
end

-- The targeted player, as the game wants it in a whisper. nil when it is not someone to talk to.
local function TargetName()
    if not UnitIsPlayer("target") or not UnitIsFriend("player", "target") or UnitIsUnit("target", "player") then return end
    local name, realm = UnitName("target")
    if ns.IsSecret(name) or not name then return end
    return realm and realm ~= "" and name .. "-" .. realm or name
end

-- Adds to a menu the ways to share a design.
function ns.AddShareMenu(menu, design)
    if IsInGuild() and C_GuildInfo.CanSpeakInGuildChat() then
        menu:CreateButton(L.SHARE_GUILD, function() Send(design, "GUILD") end)
    end
    local group, target = GroupChannel(), TargetName()
    if group then menu:CreateButton(L.SHARE_GROUP, function() Send(design, group) end) end
    if target then menu:CreateButton(L.SHARE_TARGET:format(target), function() Send(design, "WHISPER", target) end) end
    menu:CreateButton(L.SHARE_PLAYER, function()
        ns.Ask(L.ASK_PLAYER, "", function(name) if name ~= "" then Send(design, "WHISPER", name) end end)
    end)
    menu:CreateButton(L.SHARE_CHAT, function() ChatFrameUtil.OpenChat(ns.ShareText(design)) end)
    menu:CreateButton(L.SHARE_CODE, function() ns.Ask(L.ASK_COPY, ns.ToCode(design)) end)
end

function ns.ShowShareMenu(button)
    MenuUtil.CreateContextMenu(button, function(_, menu)
        menu:CreateTitle(L.SHARE)
        ns.AddShareMenu(menu, ns.Current())
    end)
end

------------------------------------------------------------------------
-- Links in the chat
------------------------------------------------------------------------
local LINKED = { "SAY", "YELL", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "INSTANCE_CHAT",
                 "INSTANCE_CHAT_LEADER", "WHISPER", "WHISPER_INFORM", "BN_WHISPER", "BN_WHISPER_INFORM", "CHANNEL",
                 "COMMUNITIES_CHANNEL" }
-- Only people the player knows: a stranger in a public channel must not fill the list.
local RECEIVED = { "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "INSTANCE_CHAT",
                   "INSTANCE_CHAT_LEADER", "WHISPER" }

local function ToLink(code, name)
    if ns.FromCode(code) then return LINK:format(code, name ~= "" and name or code) end
end

local function AddLinks(_, _, text, ...)
    if ns.IsSecret(text) then return end
    local linked, found = text:gsub(LINE, ToLink)
    if found > 0 then return false, linked, ... end
end

local function OnLink(_, link)
    local code = link:match("^addon:TabardMaker:([%d%.]+)")
    local design = code and ns.FromCode(code)
    if not design then return end
    ns.OpenWindow()
    ns.SetDesign(design)
end

------------------------------------------------------------------------
-- The list of proposals, newest first
------------------------------------------------------------------------
local function Receive(text, sender, guid)
    if not ns.db.collect or ns.IsSecret(text) or ns.IsSecret(sender) or ns.IsSecret(guid) then return end
    if guid == UnitGUID("player") then return end
    for code, name in text:gmatch(LINE) do
        local list = ns.db.received
        if ns.FromCode(code) then
            local new = true
            for i = #list, 1, -1 do   -- proposed again: back to the top
                if list[i].code == code and list[i].from == sender then
                    table.remove(list, i)
                    new = false
                end
            end
            table.insert(list, 1, { code = code, name = ns.CleanName(name), from = sender })
            while #list > KEPT do table.remove(list) end
            if new then ns.db.unseen = math.min(ns.db.unseen + 1, #list) end
            ns.Refresh()
        end
    end
end

function ns.InitSharing()
    for _, kind in ipairs(LINKED) do ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_" .. kind, AddLinks) end
    EventRegistry:RegisterCallback("SetItemRef", OnLink, ns)
    local frame = CreateFrame("Frame")
    for _, kind in ipairs(RECEIVED) do frame:RegisterEvent("CHAT_MSG_" .. kind) end
    frame:SetScript("OnEvent", function(_, _, text, sender, ...) Receive(text, sender, (select(10, ...))) end)
end
