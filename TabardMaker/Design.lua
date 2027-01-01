-- Tabard Maker - Design: what a tabard is, its code, its textures, and drawing one at random
local ADDON, ns = ...

-- A design is five numbers from 0, in the order of the game's own tabard window.
local EMBLEM, EMBLEM_COLOR, BORDER, BORDER_COLOR, BACKGROUND = 1, 2, 3, 4, 5
ns.EMBLEM, ns.EMBLEM_COLOR, ns.BORDER, ns.BORDER_COLOR, ns.BACKGROUND = 1, 2, 3, 4, 5
local COUNTS = ns.COUNTS

function ns.SameDesign(a, b)
    for part = 1, 5 do
        if a[part] ~= b[part] then return false end
    end
    return true
end

------------------------------------------------------------------------
-- Codes: "43.6.4.13.28", the same five numbers counted from 1
------------------------------------------------------------------------
function ns.ToCode(design)
    local numbers = {}
    for part = 1, 5 do numbers[part] = design[part] + 1 end
    return table.concat(numbers, ".")
end

-- Finds a code anywhere in a text, such as a line copied from the chat. nil when there is none.
function ns.FromCode(text)
    local numbers = { tostring(text or ""):match("(%d+)%.(%d+)%.(%d+)%.(%d+)%.(%d+)") }
    if #numbers < 5 then return end
    local design = {}
    for part = 1, 5 do
        design[part] = tonumber(numbers[part]) - 1
        if design[part] < 0 or design[part] >= COUNTS[part] then return end
    end
    return design
end

------------------------------------------------------------------------
-- Textures: a part is drawn by two files, the lower and the upper half of the cloth
------------------------------------------------------------------------
local function FileOf(stretches, value, color)
    for _, s in ipairs(stretches) do
        if value >= s[1] and value < s[1] + s[4] then return s[2] + (value - s[1]) * s[3] + 2 * color end
    end
end

-- The other way round: which value and which color a file is.
local function ValueOf(stretches, file, colors)
    for _, s in ipairs(stretches) do
        local offset = file - s[2]
        local value, rest = math.floor(offset / s[3]), offset % s[3]
        if value >= 0 and value < s[4] and rest < 2 * colors then return s[1] + value, math.floor(rest / 2) end
    end
end

-- The lower halves. The upper one is always the next file.
function ns.EmblemFile(design) return FileOf(ns.EMBLEM_FILES, design[EMBLEM], design[EMBLEM_COLOR]) end
function ns.BorderFile(design) return FileOf(ns.BORDER_FILES, design[BORDER], design[BORDER_COLOR]) end
function ns.BackgroundFile(design) return ns.BACKGROUND_FILE + 2 * design[BACKGROUND] end

-- Puts in a design what a file of the game shows, if it is one of a tabard.
function ns.ReadFile(design, file)
    if type(file) ~= "number" then return end
    local background = math.floor((file - ns.BACKGROUND_FILE) / 2)
    if background >= 0 and background < COUNTS[BACKGROUND] then
        design[BACKGROUND] = background
        return
    end
    local border, borderColor = ValueOf(ns.BORDER_FILES, file, COUNTS[BORDER_COLOR])
    if border then
        design[BORDER], design[BORDER_COLOR] = border, borderColor
        return
    end
    local emblem, emblemColor = ValueOf(ns.EMBLEM_FILES, file, COUNTS[EMBLEM_COLOR])
    if emblem then design[EMBLEM], design[EMBLEM_COLOR] = emblem, emblemColor end
end

function ns.IsComplete(design)
    for part = 1, 5 do
        if not design[part] then return false end
    end
    return true
end

------------------------------------------------------------------------
-- Colors
------------------------------------------------------------------------
-- part: EMBLEM_COLOR, BORDER_COLOR or BACKGROUND
function ns.ColorOf(part, value)
    local hex = ns.COLORS[part][value + 1]
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

local function Brightness(part, value)
    local r, g, b = ns.ColorOf(part, value)
    return .3 * r + .59 * g + .11 * b
end

-- The color of a list that looks most like this one.
local function NearestColor(part, r, g, b)
    local best, distance
    for value = 0, COUNTS[part] - 1 do
        local r2, g2, b2 = ns.ColorOf(part, value)
        local d = (r - r2) ^ 2 + (g - g2) ^ 2 + (b - b2) ^ 2
        if not distance or d < distance then best, distance = value, d end
    end
    return best
end

------------------------------------------------------------------------
-- A tabard at random
------------------------------------------------------------------------
local CONTRAST, TRIES = .25, 40

-- Keeps the locked parts of a design and draws the others, until the emblem stands out on the cloth.
function ns.RandomDesign(design, locks)
    local new
    for _ = 1, TRIES do
        new = {}
        for part = 1, 5 do new[part] = locks[part] and design[part] or math.random(0, COUNTS[part] - 1) end
        local gap = math.abs(Brightness(EMBLEM_COLOR, new[EMBLEM_COLOR]) - Brightness(BACKGROUND, new[BACKGROUND]))
        if gap >= CONTRAST and not ns.SameDesign(new, design) then break end
    end
    return new
end

------------------------------------------------------------------------
-- The guild's tabard
------------------------------------------------------------------------
-- nil without a guild, or when it has no tabard yet.
function ns.GuildDesign()
    if not IsInGuild() then return end
    local design = {}
    if GetGuildTabardFiles then
        for _, file in ipairs({ GetGuildTabardFiles() }) do ns.ReadFile(design, file) end
    end
    if ns.IsComplete(design) then return design end
    -- The guild's crest says the same, but for the style of the border.
    local info = C_GuildInfo and C_GuildInfo.GetGuildTabardInfo and C_GuildInfo.GetGuildTabardInfo("player")
    if not (info and info.emblemStyle and info.emblemStyle >= 0 and info.emblemStyle < COUNTS[EMBLEM]) then return end
    return {
        info.emblemStyle, NearestColor(EMBLEM_COLOR, info.emblemColor:GetRGB()),
        design[BORDER] or 0, NearestColor(BORDER_COLOR, info.borderColor:GetRGB()),
        NearestColor(BACKGROUND, info.backgroundColor:GetRGB()),
    }
end
