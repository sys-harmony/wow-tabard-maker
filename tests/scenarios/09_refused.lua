-- Tabard Maker tests - a client that does not show the character: the tabard is laid flat instead.
local T = ...
local S, seen, ns, check, click = T.S, T.seen, T.ns, T.check, T.click
local window, stage = TabardMakerFrame, TabardMakerFrame.stage
local figures = stage.figures

T.section("the character never comes")
ns.SetDesign(ns.FromCode("43.6.4.13.28"))
S.model = "refuses"
ns.ToggleWindow()
ns.ToggleWindow()
check(not stage.Message:IsShown(), "it gets its chance first")
T.wait(40)
check(figures[1].model.state == "refused" and stage.Message:IsShown(), "then the addon says so")
check(figures[1].flat:IsShown() and figures[1].flat.layers[3][3].texture == 184216, "and shows the tabard flat")
check(#S.timers == 0, "without trying forever")
ns.SetDesign(ns.FromCode("1.1.1.1.1"))
check(figures[1].flat.layers[3][3].texture == 180398, "which follows every change")
T.wait(40)
click(stage.Compare)
T.wait(40)
check(figures[3].flat:IsShown() and figures[2].flat:IsShown(), "three of them side by side")
local _, _, right = T.Rect(figures[1].flat)
local left = T.Rect(figures[2].flat)
check(right <= left, "without covering each other")
click(stage.Compare)
check(not figures[2].flat:IsShown(), "and one again")

T.section("the character comes back")
S.model = "works"
ns.ToggleWindow()
ns.ToggleWindow()
T.wait(40)
check(figures[1].model.state == "ready" and not figures[1].flat:IsShown() and not stage.Message:IsShown(), "the flat one leaves")

T.section("no such model in this client")
S.model = "missing"
check(ns.CreateMannequin(stage) == nil, "nothing is made, and nothing breaks")
S.model = "works"
