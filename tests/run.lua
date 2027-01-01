-- Runs the test scenarios once per client language, each language in its own Lua 5.1
-- process (WoW: Forever embeds Lua 5.1, so the tests run on the same language version).
-- tests/harness.lua is the fake client; tests/scenarios/ holds the scenarios, which run
-- in the order below, in one game: each one starts where the one before left off.
--   lua5.1 tests/run.lua           all 10 client languages
--   lua5.1 tests/run.lua frFR      one language, with the full log
local LOCALES = { "enUS", "frFR", "deDE", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhTW" }
local SCENARIOS = { "01_login", "02_designs", "03_window", "04_create", "05_wardrobe", "06_share", "07_vendor", "08_options", "09_game_window" }
local print = print   -- the harness replaces the global one
local here = arg[0]:match("^(.*)[/\\]") or "."
local addonDir = here .. "/../TabardMaker/"

-- Child: one language, in a fresh Lua state. The scenarios print the log.
if arg[1] == "--child" then
    local toc = {}
    for line in io.lines(addonDir .. "TabardMaker.toc") do
        line = line:match("^%s*(.-)%s*$")
        if line ~= "" and line:sub(1, 1) ~= "#" then toc[#toc + 1] = line end
    end
    ADDON_DIR = addonDir
    LOCALE_UNDER_TEST = arg[2]
    TOC_FILES = toc
    local ok, err = xpcall(function()
        local T = dofile(here .. "/harness.lua")
        for _, name in ipairs(SCENARIOS) do
            assert(loadfile(here .. "/scenarios/" .. name .. ".lua"))(T)
        end
        print(T.failures == 0 and "ALL CHECKS PASSED" or (T.failures .. " FAILURE(S)"))
    end, function(message) return debug and debug.traceback(message, 2) or message end)
    if not ok then print("LUA ERROR: " .. tostring(err)) end
    return
end

-- Parent: runs each language as a child and reads its log.
local lua = arg[-1] or "lua5.1"
local function run(locale, verbose)
    local h = assert(io.popen(('"%s" "%s" --child %s 2>&1'):format(lua, arg[0], locale)))
    local lines = {}
    for line in h:read("*a"):gmatch("[^\n]+") do lines[#lines + 1] = line end
    h:close()
    local passed = lines[#lines] == "ALL CHECKS PASSED"
    if verbose then
        print(table.concat(lines, "\n"))
        return passed
    end
    local problems = {}
    for _, line in ipairs(lines) do
        if line:find("FAIL") or line:find("LUA ERROR") then problems[#problems + 1] = "  " .. line end
    end
    if not passed and #problems == 0 then problems[1] = "  " .. (lines[#lines] or "no output") end
    print(locale .. ": " .. (passed and "ok" or "FAILED\n" .. table.concat(problems, "\n")))
    -- On GitHub, failures also become annotations, readable without access to the log.
    if os.getenv("GITHUB_ACTIONS") == "true" then
        for _, problem in ipairs(problems) do
            print(("::error title=Tests (%s)::%s"):format(locale, (problem:gsub("^%s+", ""))))
        end
    end
    return passed
end

local allPassed = true
if arg[1] then
    allPassed = run(arg[1], true)
else
    for _, locale in ipairs(LOCALES) do
        if not run(locale, false) then allPassed = false end
    end
end
os.exit(allPassed and 0 or 1)
