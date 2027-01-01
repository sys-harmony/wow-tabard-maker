-- Tabard Maker - Looks: the three tabards on the drawing board, and their undo lists
local ADDON, ns = ...

ns.LOOKS = 3
local LONGEST = 100   -- changes remembered for each
local looks = {}      -- [1-3] = { design =, past = {}, future = {} }

-- Saved as codes: a broken one is replaced by a tabard at random.
function ns.LoadLooks()
    for i = 1, ns.LOOKS do
        local design = ns.FromCode(ns.db.looks[i]) or i == 1 and ns.GuildDesign() or ns.RandomDesign({}, {})
        looks[i] = { design = design, past = {}, future = {} }
        ns.db.looks[i] = ns.ToCode(design)
    end
    if not looks[ns.db.look] then ns.db.look = 1 end
end

function ns.LookDesign(index) return looks[index].design end
function ns.Current() return looks[ns.db.look].design end

local function Show(index, design)
    looks[index].design = design
    ns.db.looks[index] = ns.ToCode(design)
    ns.Refresh()
end

-- The only way in for a new design, so that everything can be undone.
function ns.SetDesign(design, index)
    index = index or ns.db.look
    local look = looks[index]
    if ns.SameDesign(look.design, design) then return end
    table.insert(look.past, look.design)
    if #look.past > LONGEST then table.remove(look.past, 1) end
    look.future = {}
    Show(index, design)
end

function ns.SetPart(part, value)
    local design = { unpack(ns.Current()) }
    design[part] = value
    ns.SetDesign(design)
end

local function Travel(from, to)
    local look = looks[ns.db.look]
    local design = table.remove(look[from])
    if not design then return end
    table.insert(look[to], look.design)
    Show(ns.db.look, design)
end
function ns.Undo() Travel("past", "future") end
function ns.Redo() Travel("future", "past") end
function ns.CanUndo() return #looks[ns.db.look].past > 0 end
function ns.CanRedo() return #looks[ns.db.look].future > 0 end

function ns.SelectLook(index)
    if index == ns.db.look then return end
    ns.db.look = index
    ns.Refresh()
end

function ns.LookName(index) return ns.L.LOOK:format(("ABC"):sub(index, index)) end
