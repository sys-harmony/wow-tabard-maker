-- Tabard Maker tests - designs: the game's files, codes, themes, random, the guild's tabard.
local T = ...
local S, ns, check = T.S, T.ns, T.check

T.section("files, against the game's own tables (build 1.60.1.71619)")
local function emblem(e, c) return ns.EmblemFile({ e, c, 0, 0, 0 }) end
check(emblem(0, 0) == 180398 and emblem(42, 5) == 184216 and emblem(99, 16) == 186176, "emblems 0, 42 and 99")
check(emblem(100, 3) == 180744 and emblem(169, 7) == 183302, "emblems 100 and 169")
check(emblem(170, 0) == 465224 and emblem(195, 16) == 467549, "emblems 170 and 195")
check(ns.BorderFile({ 0, 0, 3, 12, 0 }) == 180288 and ns.BorderFile({ 0, 0, 5, 16, 0 }) == 180364, "borders")
check(ns.BackgroundFile({ 0, 0, 0, 0, 27 }) == 180114 and ns.BackgroundFile({ 0, 0, 0, 0, 50 }) == 180160, "backgrounds")

local wrong, files = 0, {}
for e = 0, 195 do
    for c = 0, 16 do
        for half = 0, 1 do
            local design = {}
            local file = emblem(e, c) + half
            ns.ReadFile(design, file)
            if design[1] ~= e or design[2] ~= c or files[file] then wrong = wrong + 1 end
            files[file] = true
        end
    end
end
for b = 0, 5 do
    for c = 0, 16 do
        local design, file = {}, ns.BorderFile({ 0, 0, b, c, 0 })
        ns.ReadFile(design, file + 1)
        if design[3] ~= b or design[4] ~= c or design[1] or files[file] then wrong = wrong + 1 end
    end
end
for c = 0, 50 do
    local design = {}
    ns.ReadFile(design, ns.BackgroundFile({ 0, 0, 0, 0, c }))
    if design[5] ~= c or design[1] or design[3] then wrong = wrong + 1 end
end
check(wrong == 0, "every file is read back as the emblem, border or background it draws")
local nothing = {}
for _, file in ipairs({ 0, 1, 180366, 180397, 999999999 }) do ns.ReadFile(nothing, file) end
ns.ReadFile(nothing, nil)
check(next(nothing) == nil, "other files are nobody's")

T.section("codes")
local design = { 42, 5, 3, 12, 27 }
check(ns.ToCode(design) == "43.6.4.13.28", "a code counts from 1")
local function same(text) local d = ns.FromCode(text); return d ~= nil and ns.SameDesign(d, design) end
check(same("43.6.4.13.28"), "and is read back")
check(same("  look: 43.6.4.13.28 nice?") and same("TS1:43.6.4.13.28:Dragon"), "inside a text, or written by another addon")
check(ns.FromCode("196.17.6.17.51") ~= nil, "the last one of each")
for _, bad in ipairs({ "", "hello", "1.2.3.4", "197.1.1.1.1", "1.18.1.1.1", "1.1.7.1.1", "1.1.1.18.1", "1.1.1.1.52", "0.1.1.1.1" }) do
    check(ns.FromCode(bad) == nil, "no tabard in \"" .. bad .. "\"")
end
check(ns.FromCode(nil) == nil, "nor in nothing")

T.section("themes")
local count, seenIn = 0, {}
for _, theme in ipairs(ns.THEMES) do
    for _, e in ipairs(theme[3]) do
        count = count + 1
        seenIn[e] = true
    end
end
check(count == 196 and seenIn[0] and seenIn[195], "every emblem has one theme")

T.section("random")
math.randomseed(7)
local varied, dull = {}, 0
local function light(part, value) local r, g, b = ns.ColorOf(part, value); return .3 * r + .59 * g + .11 * b end
for _ = 1, 500 do
    local new = ns.RandomDesign(design, {})
    if not ns.FromCode(ns.ToCode(new)) then wrong = wrong + 1 end
    if math.abs(light(2, new[2]) - light(5, new[5])) < .25 then dull = dull + 1 end
    varied[new[1]] = true
end
local kinds = 0
for _ in pairs(varied) do kinds = kinds + 1 end
check(wrong == 0 and kinds > 120, "500 valid tabards, with " .. kinds .. " emblems")
check(dull == 0, "whose emblem can always be seen")
local kept = true
for _ = 1, 50 do
    local new = ns.RandomDesign(design, { [1] = true, [5] = true })
    kept = kept and new[1] == 42 and new[5] == 27
end
check(kept, "locked parts stay")
check(ns.SameDesign(ns.RandomDesign(design, { true, true, true, true, true }), design), "all locked: nothing moves")

T.section("the guild's tabard")
check(ns.GuildDesign() == nil, "a guild without a tabard")
local function color(part, value) return { GetRGB = function() return ns.ColorOf(part, value) end } end
S.crest = { emblemStyle = 42, emblemColor = color(2, 5), borderColor = color(4, 12), backgroundColor = color(5, 27) }
check(ns.ToCode(ns.GuildDesign()) == "43.6.1.13.28", "read from its crest, with the first border")
GetGuildTabardFiles = function() return 180115, 180114, 184217, 184216, 180289, 180288 end
check(ns.ToCode(ns.GuildDesign()) == "43.6.4.13.28", "or from its files when the game tells them")
S.guild = false
check(ns.GuildDesign() == nil, "nobody's without a guild")
S.guild = true
