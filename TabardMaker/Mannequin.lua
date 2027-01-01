-- Tabard Maker - Mannequin: a tailor's dummy that wears any tabard
local ADDON, ns = ...

-- The game puts a chosen design on a character at the tabard vendor only. The dummy is our own drawing,
-- 256 wide and 512 high, and wears the game's own textures, cut out by a mask.
local MEDIA = "Interface\\AddOns\\TabardMaker\\Media\\"
local WIDE, HIGH = 256, 512

-- A file of the game goes around the body: the front in its left half, from the middle of the chest to the
-- side, then the back, from the side to the spine. Each half of the dummy shows the same in a mirror.
local FILE = 512
local BACKGROUND, BORDER, EMBLEM = 1, 2, 3
-- left, top, width, height on the right half of the dummy, and what is seen there in the file:
-- inner and outer distance from the middle at the top, the same at the bottom, top and bottom (0 to 1).
local FRONT = {
    upper = { 0, 66, 118, 140, 1, 256, 1, 256, 0, 1 },
    lower = { 0, 206, 118, 70, 1, 256, 1, 256, 0, 1 },
    skirt = { 0, 270, 86, 160, 1, 169, 1, 169, .56, .98 },
    hem = { 38, 270, 48, 160, 175, 278, 111, 214, .33, 1 },   -- the side stripe, slanted like the skirt
}
local BACK = {
    upper = { 0, 66, 118, 140, 1, 233, 1, 233, 0, 1 },
    lower = { 0, 206, 118, 70, 1, 233, 1, 233, 0, 1 },
    skirt = { 0, 270, 86, 160, 1, 169, 1, 169, .56, .98 },
    hem = { 38, 270, 48, 160, 162, 265, 101, 204, .33, 1 },
}
-- Each piece shows the upper file of a layer (number + 1) or the lower one.
local PIECES = {
    { "upper", BACKGROUND, 1 }, { "lower", BACKGROUND, 0 }, { "skirt", BACKGROUND, 1 },
    { "upper", BORDER, 1 }, { "lower", BORDER, 0 }, { "hem", BORDER, 1 },
    { "upper", EMBLEM, 1 }, { "lower", EMBLEM, 0 },
}

local Mannequin = {}

function Mannequin:SetDesign(design)
    local files = { ns.BackgroundFile(design), ns.BorderFile(design), ns.EmblemFile(design) }
    for i, piece in ipairs(PIECES) do
        for _, texture in ipairs(self.cloth[i]) do texture:SetTexture(files[piece[2]] + piece[3]) end
    end
end

function Mannequin:SetBehind(behind)
    local function X(distance) return behind and 1 - distance / FILE or distance / FILE end
    for i, piece in ipairs(PIECES) do
        local p = (behind and BACK or FRONT)[piece[1]]
        local inTop, outTop, inLow, outLow = X(p[5]), X(p[6]), X(p[7]), X(p[8])
        local left, right = self.cloth[i][1], self.cloth[i][2]
        left:SetTexCoord(outTop, p[9], outLow, p[10], inTop, p[9], inLow, p[10])
        right:SetTexCoord(inTop, p[9], inLow, p[10], outTop, p[9], outLow, p[10])
    end
    self.Buckle:SetShown(not behind)
end

function Mannequin:Resize(height)
    local scale = height / HIGH
    self:SetSize(WIDE * scale, height)
    for i, piece in ipairs(PIECES) do
        local p = FRONT[piece[1]]
        for side, texture in ipairs(self.cloth[i]) do
            texture:SetSize(p[3] * scale, p[4] * scale)
            if side == 1 then
                texture:SetPoint("TOPRIGHT", self, "TOP", -p[1] * scale, -p[2] * scale)
            else
                texture:SetPoint("TOPLEFT", self, "TOP", p[1] * scale, -p[2] * scale)
            end
        end
    end
    self.Buckle:SetSize(38 * scale, 38 * scale)
    self.Buckle:SetPoint("CENTER", self, "TOP", 0, -285 * scale)
end

local function Picture(self, file, level)
    local texture = self:CreateTexture(nil, "ARTWORK", nil, level)
    texture:SetTexture(MEDIA .. file)
    return texture
end

function ns.CreateMannequin(parent, height)
    local self = CreateFrame("Frame", nil, parent)
    for name, method in pairs(Mannequin) do self[name] = method end
    Picture(self, "dummy-back", 0):SetAllPoints()
    local mask = self:CreateMaskTexture()
    mask:SetTexture(MEDIA .. "dummy-mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints()
    self.cloth = {}
    for i, piece in ipairs(PIECES) do
        self.cloth[i] = {}
        for side = 1, 2 do
            local texture = self:CreateTexture(nil, "ARTWORK", nil, piece[2])
            texture:AddMaskTexture(mask)
            self.cloth[i][side] = texture
        end
    end
    Picture(self, "dummy-front", 4):SetAllPoints()
    self.Buckle = Picture(self, "dummy-buckle", 5)
    self:Resize(height)
    self:SetBehind(false)
    return self
end
