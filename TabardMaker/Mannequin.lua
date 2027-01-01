-- Tabard Maker - Mannequin: the player's character in 3D, wearing any tabard
local ADDON, ns = ...

-- The game has a model made for this, TabardModel, which its own window uses at the tabard vendor.
-- It has no "set": CycleVariation(part, steps) moves a part forwards or backwards, and the files of
-- the cloth tell where it stands.
local COUNTS = ns.COUNTS
local TRIES, PAUSE = 30, .1   -- the character takes a moment to load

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

-- Puts a design on a tabard model, ours or the vendor's. Returns whether all of it is there.
function ns.PutOn(model, design)
    local now = ns.ReadModel(model)
    if not (now[ns.EMBLEM] and now[ns.BACKGROUND]) then return false end   -- still loading
    local done = true
    for part = 1, 5 do done = Steer(model, part, design[part]) and done end
    return done
end

------------------------------------------------------------------------
-- Our own models
------------------------------------------------------------------------
local Mannequin = {}

function Mannequin:Place()
    self:SetRotation(ns.view.facing, false)
    self:SetCamDistanceScale(ns.view.distance * (self.far or 1))
    self:SetPosition(0, ns.view.x, ns.view.z)
end

-- self.state: nil while the character loads, then "ready" or "refused".
local function Try(self)
    self.waiting = false
    if not (self.design and self:IsVisible()) then return end
    if ns.PutOn(self, self.design) then
        self.state, self.tries = "ready", 0
        self:Place()
    elseif self.tries < TRIES then
        self.tries, self.waiting = self.tries + 1, true
        C_Timer.After(PAUSE, function() Try(self) end)
        return
    else
        -- An emblem is there, if not all of the tabard: better than no character at all.
        self.state = ns.ReadModel(self)[ns.EMBLEM] and "ready" or "refused"
    end
    if self.onState then self.onState() end
end

function Mannequin:Wear(design)
    self.design = design
    if not self.waiting then
        self.tries = 0
        Try(self)
    end
end

-- The player changed clothes or shape, or this is the first time.
function Mannequin:Reload()
    self:SetUnit("player")
    self:InitializeTabardColors()
    if self.design then self:Wear(self.design) end
end

-- nil when this game has no such model.
function ns.CreateMannequin(parent, onState)
    local made, model = pcall(CreateFrame, "TabardModel", nil, parent)
    if not (made and model and model.CycleVariation) then return end
    for name, method in pairs(Mannequin) do model[name] = method end
    model.tries, model.onState = 0, onState
    model:Hide()   -- until it has a tabard to wear
    model:RegisterEvent("UNIT_MODEL_CHANGED")
    model:RegisterEvent("DISPLAY_SIZE_CHANGED")
    model:RegisterEvent("UI_SCALE_CHANGED")
    model:SetScript("OnEvent", function(self, event, unit)
        if self:IsVisible() and (event ~= "UNIT_MODEL_CHANGED" or unit == "player") then self:Reload() end
    end)
    model:SetScript("OnShow", model.Reload)
    return model
end
