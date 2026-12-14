r"""Smoke-tests Wildring against a stubbed game.

Checks, in order:
- the filled action slots are ranked by how often their spell is cast; the two most cast sit level with your eyes
  (180 and 0 degrees), strongest and largest; each proxy clicks its own Blizzard button, on release;
- switching on parks Blizzard's bars and the rest in a hidden frame; switching off puts each back where it was;
- at rest the branch lies at the screen's edges, in a fight it closes round you; the secure combat snippet puts
  every button exactly where the glide ends, and nothing insecure moves a secure button in combat;
- auras: a fresh long buff is an open leaf, past half it curls, in its last seconds it's gold, a known one that's
  missing is a bud scar; Clearcasting opens a flower; a curse and an untyped debuff grow their own thorns; other buffs
  show only while you hover;
- casting counts by spell name; the ring opens again only after a few calm seconds, not if the fight resumes;
- switching in a fight waits for the fight to end; the health beads light up to the share left.

  uv run --no-project --with lupa python tests/smoke_wildring.py
"""
import math
from pathlib import Path

import lupa.lua51 as lupa

ROOT = Path(__file__).resolve().parents[1]

STUBS = r"""
now, combat, affecting = 100, false, false
timers = {}
function GetTime() return now end
function InCombatLockdown() return combat end
function GetCursorInfo() end  -- nothing held (the pocket checks redefine it)
function UnitAffectingCombat() return affecting end
C_Timer = {
  After = function(s, fn) timers[#timers + 1] = { at = now + s, fn = fn } end,
  NewTicker = function() return {} end,
}
function advance(s)
  now = now + s
  local due = {}
  for i = #timers, 1, -1 do if timers[i].at <= now then due[#due + 1] = timers[i].fn table.remove(timers, i) end end
  for i = #due, 1, -1 do due[i]() end
end
date = os.date
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function hooksecurefunc(t, k, fn)
  if type(t) ~= "table" then return end
  local old = t[k]
  t[k] = function(...) local r = { old(...) } fn(...) return unpack(r) end
end
printed = {}
function print(s) printed[#printed + 1] = s end
SlashCmdList = {}
UISpecialFrames = {}

local function region(name)
  local r = { name = name or false, protected = false, look = false, slotted = false, aura = false, cancel = false, frac = false, shown = true, alpha = 1, attrs = {}, refs = {}, scripts = {}, points = {}, moves = 0 }
  setmetatable(r, { __index = function(_, k) if type(k) == "string" and k:match("^%u") then return function() end end end })
  function r:Show() self.shown = true end
  function r:Hide() self.shown = false end
  function r:SetShown(v) self.shown = v and true or false end
  function r:IsShown() return self.shown end
  function r:SetAlpha(a) self.alpha = a end
  function r:GetAlpha() return self.alpha end
  function r:SetSize(w, h) self.w, self.h = w, h end
  function r:SetTexture(p) self.path = p end
  function r:SetVertexColor(r_, g, b) self.rgb = { r_, g, b } end
  function r:ClearAllPoints() self.points = {} end
  function r:SetPoint(p, rel, rp, x, y)
    self.points[#self.points + 1] = { p, rel, rp, x, y }
    self.x, self.y = x, y
    self.moves = self.moves + 1
    if combat and self.protected then error("moved a secure frame in combat: " .. tostring(self.name)) end
  end
  function r:SetAttribute(k, v) self.attrs[k] = v end
  function r:SetValue(v) self.value = v if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end end
  function r:IsMouseOver() return self.over == true end
  function r:IsVisible() return self.shown and (self.parent == nil or self.parent == false or self.parent.IsVisible == nil or self.parent:IsVisible()) end
  function r:GetScript(k) return self.scripts[k] end
  function r:GetNumPoints() return #self.points end
  function r:StartMoving() self.moving = true end
  function r:StopMovingOrSizing() self.moving = false end
  function r:GetCenter() return (self.x or 0) + 960, (self.y or 0) + 540 end
  function r:IsShown() return self.shown end

  function r:GetPoint(i) return unpack(self.points[i]) end
  function r:GetAttribute(k) return self.attrs[k] end
  function r:SetFrameRef(k, v) self.refs[k] = v end
  function r:GetFrameRef(k) return self.refs[k] end
  function r:SetParent(p) self.parent = p end
  function r:GetParent() return self.parent end
  function r:SetScript(k, fn) self.scripts[k] = fn end
  function r:HookScript(k, fn) self.scripts["hook" .. k] = fn end
  function r:CreateTexture() local x = region() x.parent = self textures[#textures + 1] = x return x end
  function r:CreateMaskTexture() return region() end
  function r:CreateFontString() local x = region() function x:SetText(v) self.text = v end function x:GetText() return self.text end function x:SetFormattedText(f, ...) self.text = f:format(...) end return x end
  function r:SetFrameLevel(l) self.level = l end
  function r:GetFrameLevel() return self.level or 1 end
  function r:GetWidth() return self.w or 1920 end
  function r:GetHeight() return self.h or 1080 end
  return r
end
textures = {}
UIParent = region("UIParent")
UIParent.w, UIParent.h = 1920, 1080
GameTooltip = region("GameTooltip")
frames = {}
function CreateFrame(kind, name, parent, template)
  local f = region(name)
  f.kind, f.parent, f.template = kind, parent, template
  f.protected = template ~= nil and (template:find("Secure") ~= nil)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
function SecureHandlerSetFrameRef(f, k, v) f.refs[k] = v end
function SecureHandlerWrapScript() end
drivers = {}
function RegisterStateDriver(f, s, v) drivers[s] = v end
function UnregisterStateDriver(f, s) drivers[s] = nil end

-- the action slots: what each holds, and the spells' names
slots = {}
spells = { [5176] = "Wrath", [8921] = "Moonfire", [2912] = "Starfire", [774] = "Rejuvenation", [8936] = "Regrowth",
           [5185] = "Healing Touch", [339] = "Entangling Roots", [1126] = "Mark of the Wild", [467] = "Thorns", [5177] = "Wrath", [5178] = "Wrath", [1082] = "Claw", [1822] = "Rake", [5215] = "Prowl" }
C_ActionBar = {
  HasAction = function(a) return slots[a] ~= nil end,
  GetActionTexture = function(a) return "icon" .. a end,
  IsUsableAction = function() return true, false end,
  GetActionCooldown = function() return { startTime = 0, duration = 0 } end,
}
function GetActionInfo(a) if slots[a] then return "spell", slots[a] end end
C_Spell = { GetSpellName = function(id) return spells[id] end,
            GetSpellSubtext = function(id) return ({ [5176] = "Rank 3", [5177] = "Rank 2", [5178] = "Rank 1" })[id] end }
bonus = 0
function GetBonusBarOffset() return bonus end
known = {}
function IsPlayerSpell(id) return known[id] == true end
binds = { ACTIONBUTTON1 = "1", ACTIONBUTTON2 = "SHIFT-2", MULTIACTIONBAR1BUTTON1 = "CTRL-Q" }
function GetBindingKey(c) return binds[c] end
-- Blizzard's buttons: the main bar holds slots 1-12, bottom-left 61-72
for i = 1, 12 do
  local b = CreateFrame("CheckButton", "ActionButton" .. i) b.action = i
  local m = CreateFrame("CheckButton", "MultiBarBottomLeftButton" .. i) m.action = 60 + i
end
for _, n in ipairs({ "MainActionBar", "MultiBarBottomLeft", "BuffFrame", "DebuffFrame", "MinimapCluster", "MicroMenuContainer",
                     "BagsBar", "CharacterMicroButton", "QuestLogMicroButton", "MainMenuMicroButton",
                     "SpellbookMicroButton", "MainMenuBarBackpackButton", "MainStatusTrackingBarContainer", "ObjectiveTrackerFrame",
                     "TargetFrame", "PlayerFrame", "ContainerFrameCombinedBags" }) do
  local f = CreateFrame("Frame", n) f.parent = UIParent
end
-- auras
buffs, debuffs = {}, {}
AuraUtil = { ForEachAura = function(unit, filter, max, fn)
  for _, a in ipairs(filter == "HELPFUL" and buffs or debuffs) do if fn(a) then return end end
end }
health, healthMax = 50, 100
function UnitHealth() return health end
function UnitHealthMax() return healthMax end
function UnitPower() return 80 end
function UnitPowerMax() return 100 end
function UnitPowerType() return 0 end
function UnitLevel() return 26 end
shift = false
function IsShiftKeyDown() return shift end
-- curves, as Forever's C_CurveUtil: a step holds the value of the last point at or before x; linear interpolates
Enum = { LuaCurveType = { Linear = 0, Step = 1 } }
C_CurveUtil = { CreateCurve = function()
  local c = { pts = {}, kind = 0 }
  function c:SetType(k) self.kind = k end
  function c:AddPoint(x, y) self.pts[#self.pts + 1] = { x, y } table.sort(self.pts, function(a, b) return a[1] < b[1] end) end
  function c:Evaluate(x)
    local p = self.pts
    if x <= p[1][1] then return p[1][2] end
    for i = #p, 1, -1 do
      if x >= p[i][1] then
        if self.kind == 1 or i == #p then return p[i][2] end
        local a, b = p[i], p[i + 1]
        return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
      end
    end
  end
  return c
end }
CurveConstants = { ScaleTo100 = C_CurveUtil.CreateCurve() }
CurveConstants.ScaleTo100:AddPoint(0, 0) CurveConstants.ScaleTo100:AddPoint(1, 100)
function UnitHealthPercent(_, _, c) local x = health / healthMax return c and c:Evaluate(x) or x end
function UnitPowerPercent(_, _, _, c) local x = 80 / 100 return c and c:Evaluate(x) or x end
"""


def main():
    lua = lupa.LuaRuntime()
    lua.execute(STUBS)
    G = lua.globals()
    same = lua.eval("function(a, b) return a == b end")
    ns = lua.eval("{}")
    load = lua.eval("function(code, ns) return assert(loadstring(code, '@Wildring.lua'))('Wildring', ns) end")
    load((ROOT / "Wildring.lua").read_text(encoding="utf-8"), ns)
    ev = lua.eval("function() for _, f in ipairs(frames) do if f.scripts.OnEvent and f.kind == 'Frame' "
                  "and f.name == nil then return f end end end")
    fire = lua.eval("function(f, ...) f.scripts.OnEvent(f, ...) end")
    events = [f for f in lua.eval("frames").values() if f.scripts.OnEvent and not same(f, ns.castEvents)
              and not same(f, ns.goldBell) and not same(f, ns.langEvents)]
    assert len(events) == 1, len(events)
    E = events[0]

    # a druid's bars: Wrath, Moonfire, Starfire on the main bar; heals and roots on the bottom-left
    lua.execute("slots[1], slots[2], slots[3], slots[4] = 5176, 8921, 2912, 339 "
                "slots[61], slots[62], slots[63] = 774, 8936, 5185 slots[5], slots[6] = 5177, 5178")
    G.BuffFrame.SetPoint(G.BuffFrame, "TOPRIGHT", G.UIParent, "TOPRIGHT", -205, -13)       # where Edit Mode had it
    fire(E, "ADDON_LOADED", "Wildring")
    # Moonfire cast most, then Wrath: they take the two places at eye level
    for spell, n in ((8921, 30), (5176, 20), (774, 9), (2912, 5)):
        for _ in range(n):
            fire(E, "UNIT_SPELLCAST_SUCCEEDED", "player", "guid", spell)
    assert G.WildringChar.uses["Moonfire"] == 30 and G.WildringChar.uses["Wrath"] == 20
    fire(E, "PLAYER_ENTERING_WORLD")
    lua.execute("advance(1.1)")
    assert G.WildringHeader.shown and G.drivers["combat"] == ns.COMBAT_STATES and "[bonusbar:1] cat" in ns.COMBAT_STATES
    prox = {int(k): v for k, v in lua.eval("{}").items()}
    btn = [G["WildringButton" + str(i)] for i in range(1, 10)]
    wraths = [b for b in btn if G.C_Spell.GetSpellName(G.slots[b.attrs["clickbutton"].action]) == "Wrath"]
    assert len(wraths) == 3 and sorted(b.entry.tier for b in wraths) == [1, 4, 4], "one place per spell; other ranks faintest"
    sats = sorted((b for b in wraths if b.entry.extra), key=lambda b: -b.entry.dr)
    main_w = [b for b in wraths if not b.entry.extra][0]
    assert all(b.entry.ang == main_w.entry.ang for b in sats), "in line with their spell"
    assert [round(b.entry.dr, 3) for b in sats] == [-0.14, -0.19], [b.entry.dr for b in sats]
    assert all(b.entry.dr < -0.08 - 0.03 for b in sats), "clear of the beads (at -0.08)"
    assert all(b.entry.rank == main_w.entry.rank for b in sats)
    # ranks as medals: the top rank gold, the next silver, the lowest bronze
    medal = {G.C_Spell.GetSpellSubtext(G.slots[b.delegate.action]): b.entry.medal for b in wraths}
    assert medal == {"Rank 3": "gold", "Rank 2": "silver", "Rank 1": "bronze"}, medal
    assert all(b.alpha == 0 and b.key.alpha == 0 for b in sats), "lower ranks hidden until you hover"
    moon_b = [b for b in btn if not any(same(b, w) for w in wraths)][0]
    moon_b.scripts.OnEnter(moon_b)
    assert all(b.alpha == 0 for b in sats), "hovering another spell leaves Wrath's ranks hidden"
    main_w.scripts.OnEnter(main_w)
    assert all(b.alpha == 1 for b in sats), "hovering Wrath shows its ranks"
    main_w.scripts.OnLeave(main_w)
    lua.execute("advance(0.4)")
    assert all(b.alpha == 0 for b in sats)
    # a macro the game can't name: read from its own /cast line, conditions and rank stripped
    lua.execute("""
      local realInfo = GetActionInfo
      function GetActionInfo(a) if a == 140 then return "macro", 7 end return realInfo(a) end
      function GetActionText(a) return a == 140 and "MW Regrowth" or nil end
      function GetMacroIndexByName(n) return n == "MW Regrowth" and 7 or 0 end
      function GetMacroBody(i) return i == 7 and "#showtooltip\\n/cast [@mouseover,help,nodead] Regrowth(Rank 3); Regrowth(Rank 3)" or nil end
    """)
    assert ns.ActionSpell(140) == "Regrowth" and ns.RankOf(140) == "3", (ns.ActionSpell(140), ns.RankOf(140))
    # rank numbers, read from the spell's own rank text
    assert [b.rankText.text for b in sorted(wraths, key=lambda b: b.delegate.action)] == ["R3", "R2", "R1"], [b.rankText.text for b in wraths]
    by_name = {}
    for b in btn:
        assert b.attrs["type"] == "click" and b.attrs["useOnKeyDown"] is False
        d = b.attrs["clickbutton"]
        if not b.entry.extra:
            by_name[G.C_Spell.GetSpellName(G.slots[d.action])] = b
    assert by_name["Moonfire"].entry.ang == 180 and by_name["Wrath"].entry.ang == 0, "the two most cast at eye level"
    assert by_name["Rejuvenation"].entry.rank == 3 and by_name["Starfire"].entry.rank == 4
    assert by_name["Moonfire"].face.w > by_name["Rejuvenation"].face.w >= by_name["Healing Touch"].face.w
    assert by_name["Moonfire"].w == by_name["Healing Touch"].w, "the secure buttons are one size; their faces differ"
    assert same(by_name["Moonfire"].attrs["clickbutton"], G.ActionButton2)
    assert by_name["Moonfire"].key.text == "s2" and by_name["Wrath"].key.text == "1" and by_name["Rejuvenation"].key.text == "cQ"
    assert by_name["Starfire"].key.text == ""
    # cooldowns (the global one too) go to Blizzard's own ActionButton_ApplyCooldown, info whole, never tested here
    lua.execute("applied = {} function ActionButton_ApplyCooldown(cd, info, charge) applied[#applied + 1] = { cd = cd, info = info, charge = charge } end "
                "C_ActionBar.GetActionCooldown = function() return { startTime = now, duration = 1.5, isActive = true } end")
    ns.UpdateButtons()
    assert len(G.applied) == len(btn) and all(a.info.duration == 1.5 and a.charge for a in G.applied.values())
    assert same(G.applied[1].cd, btn[0].cd)
    lua.execute("C_ActionBar.GetActionCooldown = function() error('attempt to compare a secret value') end")
    ns.UpdateButtons()                                    # one failing button never stops the others
    lua.execute("C_ActionBar.GetActionCooldown = function() return { startTime = 0, duration = 0 } end")
    # in a fight the times are sealed: the swipe takes a duration object instead, which carries them untouched
    lua.execute("C_ActionBar.GetActionCooldownDuration = function(a) return { slot = a } end")
    ns.UpdateButtons()
    assert all(b.cdVia == "duration" for b in btn), [b.cdVia for b in btn]
    lua.execute("C_ActionBar.GetActionCooldownDuration = nil")
    # the spell you last used wears the yellow ring, the rest don't
    ns.Pressed(2)
    assert [b.press.shown for b in btn if same(b.delegate, G.ActionButton2)] == [True]
    assert not any(b.press.shown for b in btn if not same(b.delegate, G.ActionButton2))
    print("ranked: one place per spell, the two most cast at eye level, each with its key; proxies click on release")

    # parked: Blizzard's bars, buffs, minimap and menu sit in a hidden frame
    parked = G.MainActionBar.parent
    assert not same(parked, G.UIParent) and not parked.shown
    for n in ("MultiBarBottomLeft", "MinimapCluster", "MicroMenuContainer", "BagsBar"):
        assert same(G[n].parent, parked), n
    # Blizzard's buff frame stays (it can read auras in combat; addons can't): under you, inside the ring
    bf = G.BuffFrame
    unit_xy = ((-0.20 + 0.12) * 1080, (-0.06 - 0.035) * 1080)            # under your head, the row ending past your numbers
    assert same(bf.parent, G.UIParent) and abs(bf.x - unit_xy[0]) < 1e-6 and abs(bf.y - unit_xy[1]) < 1e-6, (bf.x, bf.y)
    bf.SetPoint(bf, "TOPRIGHT", G.UIParent, "TOPRIGHT", -205, -13)       # Edit Mode puts it back: held
    assert abs(bf.x - unit_xy[0]) < 1e-6 and abs(bf.y - unit_xy[1]) < 1e-6, (bf.x, bf.y)
    # but a frame you move yourself in Edit Mode stays where you put it, from then on
    tf = G.TargetFrame
    lua.execute("EditModeManagerFrame = { IsShown = function() return true end }")
    tf.SetPoint(tf, "CENTER", G.UIParent, "CENTER", 300, 200)
    lua.execute("EditModeManagerFrame.IsShown = function() return false end")
    assert tf.x == 300 and tf.y == 200 and G.WildringChar.auraFree.TargetFrame is True
    tf.SetPoint(tf, "CENTER", G.UIParent, "CENTER", 310, 210)                # a later layout move isn't fought
    assert tf.x == 310
    lua.execute("EditModeManagerFrame = nil")

    # at rest: Moonfire (180) at the left edge, Wrath (0) at the right; the moon at the top of the right crescent
    H, W = 1080, 1920
    left_edge = -(W / 2 - 0.04 * H)
    assert abs(by_name["Moonfire"].x - left_edge) < 1 and abs(by_name["Wrath"].x + left_edge) < 1
    # the secure snippet: in a fight every button lands exactly where the glide ends
    snippet = G.WildringHeader.attrs["_onstate-combat"]
    run = lua.eval("function(body, self, ns) local f = assert(loadstring('local self, newstate = ...\\n' .. body)) "
                   "f(self, 'caster') end")
    lua.execute("combat = true")
    G.WildringButton1.protected = False                  # the snippet runs in the secure environment
    for b in btn:
        b.protected = False
    G.WildringMoon.protected = False
    run(snippet, G.WildringHeader, ns)
    for b in btn:
        fx, fy = ns.At(b.entry.ang, ns.Closing(), b.entry.dr)          # half closed in a fight by default
        assert abs(b.x - fx) < 1e-6 and abs(b.y - fy) < 1e-6, (b.entry.ang, b.x, fx)
    assert abs(ns.Closing() - 0.5) < 1e-9
    assert G.WildringHeader.attrs["_onstate-combat"].find("moon") < 0, "the cog is off the ring: the fight never moves it"
    # the height slider moves the ring, the secure places with it
    G.SlashCmdList.WILDRING("options")
    lua.execute("combat = false")
    G.WildringPanel.liftSlider.SetValue(G.WildringPanel.liftSlider, -0.1)
    assert abs(G.WildringChar.lift + 0.1) < 1e-9
    G.WildringPanel.liftSlider.SetValue(G.WildringPanel.liftSlider, -0.06)
    G.SlashCmdList.WILDRING("options")
    lua.execute("combat = true")
    # and nothing insecure moves them in a fight
    for b in btn:
        b.protected = True
    G.WildringMoon.protected = True
    affecting = True
    fire(E, "PLAYER_REGEN_DISABLED")
    for _ in range(12):
        lua.eval("function() for _, f in ipairs(frames) do if f.scripts.OnUpdate and f.shown then "
                 "f.scripts.OnUpdate(f, 0.05) end end end")()
    assert ns.char and lua.eval("true")
    print("rest at the edges, a fight round you: the snippet and the glide agree; no secure move in combat")

    # cat form: its own ring. The main bar pages to 73-84 (Claw on ActionButton1, Rake on 2); casts in cat count for cat
    lua.execute("combat = false slots[73], slots[74], slots[75] = 1082, 1822, 5215 bonus = 1")
    for _ in range(5):
        fire(E, "UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 1822)
    assert G.WildringChar.formUses.cat["Rake"] == 5 and G.WildringChar.formUses.caster["Moonfire"] == 30
    G.SlashCmdList.WILDRING("relayout")
    btn = [G["WildringButton" + str(i)] for i in range(1, 10)]
    ab1 = [b for b in btn if same(b.delegate, G.ActionButton1)][0]
    ab2 = [b for b in btn if same(b.delegate, G.ActionButton2)][0]
    assert ab2.places.cat.name == "Rake" and ab2.places.cat.ang == 180, "Rake, cast most in cat, at eye level"
    assert ab2.places.cat.dr == ns.INNER_DR and ab1.places.cat.dr == ns.INNER_DR, "cat's own: the inner ring"
    assert ab1.places.cat.name == "Claw" and ab1.places.cat.ang == 156, "damage on the left: Rake first, Claw next"
    ab3 = [b for b in btn if same(b.delegate, G.ActionButton3)][0]
    assert ab3.places.cat.name == "Prowl" and ab3.places.cat.ang == 0, "speed and defence on the right"
    assert ab1.places.caster.name == "Wrath" and ab2.places.caster.name == "Moonfire"
    rejuv = [b for b in btn if b.places and b.places.caster and b.places.caster.name == "Rejuvenation"][0]
    assert rejuv.places.cat.tier == 4 and rejuv.places.cat.rank > ab1.places.cat.rank, "caster spells: last and faintest in cat"
    fire(E, "UPDATE_SHAPESHIFT_FORM")
    lua.execute("advance(0)")
    assert ab2.entry.name == "Rake" and rejuv.entry.tier == 4
    # caster spells keep their caster places in cat, as readable ghosts; cat's own sit on the inner ring
    for b in btn:
        if b.places and b.places.caster and b.places.cat and not b.places.cat.extra:
            if b.delegate.GetName and str(b.delegate.name).startswith("ActionButton"):
                assert b.places.cat.dr == ns.INNER_DR, b.places.cat.name
            else:
                assert b.places.cat.ang == b.places.caster.ang and b.places.cat.dr == 0, b.places.cat.name
    assert rejuv.entry.ghost and rejuv.alpha >= 0.35 - 1e-9, rejuv.alpha
    assert rejuv.x != 99999, "it keeps a (faint) place in cat"
    # the caster spells of the main bar echo in their caster places in cat: icon from the caster page's slot
    echo = [f for f in ns.echoes.values() if f.slot == 2][0]                      # Moonfire, slot 2
    assert echo.shown and echo.ang == ab2.places.caster.ang and echo.icon.path == "icon2", (echo.shown, echo.icon.path)
    # shifting in a fight: the secure snippet uses the form's places
    lua.execute("combat = true")
    for b in btn:
        b.protected = False
    G.WildringMoon.protected = False
    run_in = lua.eval("function(body, self, state) local f = assert(loadstring('local self, newstate = ...\\n' .. body)) "
                      "f(self, state) end")
    run_in(snippet, G.WildringHeader, "caster")
    assert abs(ab2.x - ns.At(180, ns.Closing())[0]) < 1e-6 and ab2.places.caster.ang == 180
    run_in(snippet, G.WildringHeader, "cat")
    assert abs(ab2.x - ns.At(180, ns.Closing(), ns.INNER_DR)[0]) < 1e-6
    assert abs(ab1.x - ns.At(156, ns.Closing(), ns.INNER_DR)[0]) < 1e-6
    for b in btn:
        b.protected = True
    G.WildringMoon.protected = True
    lua.execute("combat = false bonus = 0")
    fire(E, "UPDATE_SHAPESHIFT_FORM")
    lua.execute("advance(0)")
    assert ab2.entry.name == "Moonfire" and rejuv.entry.name == "Rejuvenation"
    print("forms: each its own ring, by its own casts; the snippet moves to the form's places in a fight")

    # the fight ends: the ring waits for calm, and stays shut if the fight comes back
    lua.execute("combat = false")
    fire(E, "PLAYER_REGEN_ENABLED")
    lua.execute("advance(1)")
    lua.execute("combat = true")
    fire(E, "PLAYER_REGEN_DISABLED")
    lua.execute("advance(3)")
    step = lua.eval("function() for _, f in ipairs(frames) do if f.scripts.OnUpdate and f.shown then "
                    "f.scripts.OnUpdate(f, 0.05) end end end")
    for _ in range(12):
        step()
    assert abs(by_name["Moonfire"].x - ns.At(180, ns.Closing())[0]) < 1e-6, "the fight came back: the ring stays in"
    lua.execute("combat = false")
    fire(E, "PLAYER_REGEN_ENABLED")
    lua.execute("advance(3.1)")
    for _ in range(12):
        step()
    assert abs(by_name["Moonfire"].x - left_edge) < 1, by_name["Moonfire"].x
    print("after a fight: opens only after calm seconds, not when the fight comes back")

    # auras
    lua.execute("""
      known[1126], known[467] = true, true
      buffs = {
        { name = 'Mark of the Wild', duration = 3600, expirationTime = now + 3000, auraInstanceID = 1 },
        { name = 'Clearcasting', duration = 15, expirationTime = now + 10, auraInstanceID = 2 },
        { name = 'Well Fed', duration = 3600, expirationTime = now + 3000, auraInstanceID = 3, icon = 'food' },
      }
      debuffs = {
        { name = 'Curse of Weakness', dispelName = 'Curse', duration = 120, expirationTime = now + 100, auraInstanceID = 4 },
        { name = 'Rend', duration = 15, expirationTime = now + 9, auraInstanceID = 5 },
      }""")
    got = ns.ScanAuras()
    assert got is not None, G.WildringChar.diag.auraError
    leaf_of, flower_of, harm, other = got
    parts = lambda: [f for f in lua.eval("frames").values() if f.look and f.shown]
    by_look = {}
    for f in parts():
        by_look.setdefault(f.look, []).append(f)
    assert "leaf_open_w" in by_look and "bud_scar" in by_look, sorted(by_look)        # MotW fresh; Thorns missing
    motw = by_look["leaf_open_w"][0]
    fresh_g = motw.tex.rgb[2]
    assert fresh_g > 0.8, ("fresh: bright green", fresh_g)
    assert by_look["flower_clearcasting"][0].ang == 188
    assert "thorn_curse" in by_look and "thorn_plain" in by_look
    assert len(other) == 1 and other[1].name == "Well Fed"
    food = [f for f in lua.eval("frames").values() if f.slotted is True]
    assert len(food) == 1 and not food[0].shown, "other buffs only on hover"
    # right-click removes a buff: each buff part has a secure twin set to cancel it by name; none for debuffs
    tw = motw.cancel
    assert tw.shown and tw.attrs["type2"] == "cancelaura" and tw.attrs["spell"] == "Mark of the Wild"
    assert abs(tw.x - motw.x) < 1e-6 and abs(tw.y - motw.y) < 1e-6
    assert by_look["flower_clearcasting"][0].cancel.attrs["spell"] == "Clearcasting"
    assert not food[0].cancel.shown, "the hover-only buffs' twins show only while they do"
    assert all(not f.cancel for f in by_look["thorn_curse"])
    # Mark of the Wild past half: curled and browner; in its last seconds: curled, dark brown
    lua.execute("buffs[1].expirationTime = now + 1500")
    ns.ScanAuras()
    half = [f for f in parts() if f.look == "leaf_curl_w"][0]
    assert half.tex.rgb[2] < fresh_g and half.tex.rgb[1] > 0.93, list(half.tex.rgb.values())   # gold into orange
    lua.execute("buffs[1].expirationTime = now + 12")
    ns.ScanAuras()
    end = [f for f in parts() if f.look == "leaf_curl_w"][0]
    assert [round(v, 3) for v in end.tex.rgb.values()] == [0.36, 0.21, 0.09], list(end.tex.rgb.values())
    # in a fight the game may seal the auras: the scan fails quietly and the parts stay as they were
    lua.execute("realEach = AuraUtil.ForEachAura AuraUtil.ForEachAura = function() error('Auras cannot be accessed when secret') end")
    assert ns.ScanAuras() is None and end.shown and end.look == "leaf_curl_w"
    lua.execute("AuraUtil.ForEachAura = realEach")
    print("auras: leaves curl and go green to dark brown, bud scar; flowers; thorns by type; right-click removes a buff")

    # health and mana: the game evaluates each bead's step curve on the sealed share; the addon never divides
    lua.execute("UnitHealth = function() error('attempt to perform arithmetic on a secret number value') end "
                "UnitPower = UnitHealth")
    ns.UpdateArcs()
    for arc, full, text in (("health", 10, "50%"), ("power", 16, "80%")):
        solid = [x.alpha for x in ns.arcs[arc].beads.values()]
        hollow = [x.alpha for x in ns.arcs[arc].hollow.values()]
        assert sum(1 for a in solid if a > 0) == full and all(a == 0 for a in solid[full:]), (arc, solid)
        assert sum(1 for a in hollow if a > 0) == 20 - full and all(a >= 0.5 for a in hollow[full:]), (arc, hollow)
        assert ns.arcs[arc].text.text == text and ns.arcs[arc].text.alpha > 0.5, ns.arcs[arc].text.text
    lua.execute("health = 100")
    ns.UpdateArcs()
    assert ns.arcs.health.text.alpha == 0, "no readout when full"
    lua.execute("health = 7")
    ns.UpdateArcs()
    assert sum(1 for x in ns.arcs.health.beads.values() if x.alpha > 0) == 1, "7%: one bead (the first is yours at 2.5%)"
    # the quest tracker: hidden with the ring, kept hidden when Blizzard shows it again; the Quests token brings it back
    tr = G.ObjectiveTrackerFrame
    assert not tr.shown
    tr.Show(tr)
    assert not tr.shown, "Blizzard showed it again: still hidden"
    G.Wildring_Quests()
    assert tr.shown
    G.Wildring_Quests()
    assert not tr.shown
    print("health and power beads light up to the share left")

    # rage and energy: lit beads glow dim below the main spell's cost and full once it's affordable (80% in the stub)
    lua.execute("realPowerType, realForm = UnitPowerType, Wildring_ns_form")
    lua.execute("UnitPowerType = function() return 1 end")
    ns.form = "bear"
    def lit():
        return [x.alpha for x in ns.arcs.power.beads.values() if x.alpha > 0]
    ns.gate.bear = lua.eval("{ name = 'Maul', cost = 90, share = 0.9 }")
    ns.UpdateArcs()
    dim = lit()
    ns.gate.bear = lua.eval("{ name = 'Maul', cost = 15, share = 0.15 }")
    ns.UpdateArcs()
    full = lit()
    assert len(dim) == len(full) == 16, (len(dim), len(full))
    assert max(dim) < 0.5 * min(full), (dim[:3], full[:3])
    ns.gate.bear = None
    ns.UpdateArcs()
    assert lit() == full, "no known cost: the beads as before"
    # caster form and mana never dim
    lua.execute("UnitPowerType = function() return 0 end")
    ns.gate.bear = lua.eval("{ share = 0.9 }")
    assert ns.GateShare(0) is None
    ns.gate.bear = None
    lua.execute("UnitPowerType = realPowerType")
    ns.ApplyForm()
    ns.UpdateArcs()
    print("rage and energy beads glow dim until the main spell's cost is there, then full; mana unchanged")

    # the real numbers by the beads, your own frame parked, your head at the bottom inside the ring
    # (the earlier check made UnitHealth throw to stand in for sealed values; real ones pass into text untouched)
    lua.execute("UnitHealth = function() return health end UnitPower = function() return 80 end")
    ns.UpdateArcs()
    assert ns.arcs.health.value.text == "7 / 100" and ns.arcs.power.value.text == "80 / 100", \
        (ns.arcs.health.value.text, ns.arcs.power.value.text)
    assert same(G.PlayerFrame.parent, parked) and G.WildringHead.shown
    assert G.WildringHead.level.text == 26
    # health: red, amber, yellow, light green, dark green by what's left; mana sky blue full, rose when low
    ra = lambda ramp, share: [round(v, 2) for v in ns.RampAt(ramp, share).values()]
    assert ra(ns.HEALTH_RAMP, 1) == [0.12, 0.58, 0.18] and ra(ns.HEALTH_RAMP, 0.5) == [1.0, 0.88, 0.2]
    assert ra(ns.HEALTH_RAMP, 0) == [0.86, 0.14, 0.1] and ra(ns.HEALTH_RAMP, 0.25) == [1.0, 0.55, 0.1]
    low, high = ra(ns.MANA_RAMP, 0.05), ra(ns.MANA_RAMP, 0.95)
    assert high[2] > high[0] and low[0] > low[2], "sky blue when full, rose when low"
    for i in range(11):                     # readable on a dark scene all the way down (29 Nov: the deep blue wasn't)
        r, g, b = ra(ns.MANA_RAMP, i / 10)
        assert 0.2126 * r + 0.7152 * g + 0.0722 * b >= 0.45, ("mana too dark at", i / 10, (r, g, b))
    # the ring in a fight: 42% of the height by default, and its slider
    assert abs(ns.RFight() - 0.28) < 1e-9 and abs(ns.Closing() - 0.5) < 1e-9
    G.SlashCmdList.WILDRING("options")
    lua.execute("combat = false")
    G.WildringPanel.fightSlider.SetValue(G.WildringPanel.fightSlider, 1)              # all the way: the circle
    assert abs(ns.Closing() - 1) < 1e-9
    G.WildringPanel.fightSlider.SetValue(G.WildringPanel.fightSlider, 0.5)
    G.SlashCmdList.WILDRING("options")
    # a buff leaf turns through autumn: green, gold, orange, rust, dark brown
    lc = lambda share: [round(v, 2) for v in ns.LeafColour(share)]
    assert lc(1) == [0.55, 0.95, 0.38] and lc(0.6) == [1.0, 0.76, 0.22] and lc(0.35) == [0.93, 0.4, 0.08]
    assert lc(0.15) == [0.62, 0.1, 0.06] and lc(0) == [0.36, 0.21, 0.09]
    assert lc(0.8)[1] < 0.95 and lc(0.8)[0] > 0.55, "between green and gold"

    # no label shows for a button you can't see (the hidden lower ranks' keys floated mid-screen); every one you
    # can see shows its key on a plate, at least 75%, however faint the button
    ns.Refresh()
    ns.UpdateButtons()
    for b in lua.eval("frames").values():
        if b.key and b.alpha is not None and b.alpha > 0.01 and b.shown and b.key.text:
            assert b.key.shown and b.key.alpha >= 0.75 and b.plate.shown, (b.key.text, b.key.alpha)
    for b in lua.eval("frames").values():
        if b.key and b.alpha is not None and b.alpha <= 0.01:
            assert not b.key.shown and not b.rankText.shown, b.key.text
    # Shift-drag your head: your unit moves, numbers at once, buffs when you let go; a plain drag does nothing
    hd = G.WildringHead
    hd.scripts.OnDragStart(hd)
    assert not hd.moving, "no Shift, no move"
    lua.execute("shift = true combat = false")
    hd.scripts.OnDragStart(hd)
    assert hd.moving
    hd.x, hd.y = -300, 50
    hd.scripts.OnDragStop(hd)
    lua.execute("shift = false")
    assert abs(G.WildringChar.unitPos[1] * 1080 + 300) < 1e-6 and abs(G.WildringChar.unitPos[2] * 1080 - 50) < 1e-6
    assert abs(G.BuffFrame.x - (-300 + 0.12 * 1080)) < 1e-6 and abs(G.BuffFrame.y - (50 - 0.035 * 1080)) < 1e-6
    # Edit Mode: Wildring steps aside (parked frames back, held ones let go), and tucks them away again after
    ns.StepAside(True)
    assert same(G.MainActionBar.parent, G.UIParent) and same(G.PlayerFrame.parent, G.UIParent)
    ns.StepAside(False)
    assert not same(G.MainActionBar.parent, G.UIParent) and not same(G.PlayerFrame.parent, G.UIParent)
    assert abs(G.BuffFrame.x - (-300 + 0.12 * 1080)) < 1e-6
    lua.execute("WildringChar.unitPos = nil")
    ns.AuraFrames(True)
    # the head is a secure unit button for you: click targets you, right-click your menu, [@mouseover] lands on you;
    # in a fight nothing moves it and a Shift-drag does nothing
    assert hd.attrs["unit"] == "player" and hd.attrs["type1"] == "target" and hd.attrs["type2"] == "togglemenu"
    hd.x = 999
    lua.execute("combat = true shift = true")
    ns.Place(0)
    assert hd.x == 999, "the head moved in a fight"
    hd.scripts.OnDragStart(hd)
    assert not hd.dragging, "dragged in a fight"
    lua.execute("combat = false shift = false")
    ns.Place(0)
    assert hd.x != 999
    # the game menu token opens and closes the menu itself (Blizzard's button only acts with the mouse over it)
    lua.execute("""
      menuShown = false
      GameMenuFrame = { IsShown = function() return menuShown end }
      function ShowUIPanel(f) if f == GameMenuFrame then menuShown = true end end
      function HideUIPanel(f) if f == GameMenuFrame then menuShown = false end end
      function CloseMenus() end function CloseAllWindows() end function PlaySound() end
      SOUNDKIT = { IG_MAINMENU_OPEN = 1, IG_MAINMENU_QUIT = 2 }
    """)
    names = [t[1] for t in ns.TOKENS.values()]
    assert "game_menu" not in names, "the cog is the game menu now (its right-click)"
    tal = [t for t in ns.TOKENS.values() if t[1] == "talents"][0]
    assert tal[3] == "TalentMicroButton", "talents: Forever's own micro button (Blizzard_MicroMenu, Camelot)"
    G.WildringMoon.scripts.hookOnClick(G.WildringMoon, "RightButton")
    assert G.menuShown, "a right-click on the cog opens the game menu"
    G.Wildring_GameMenu()
    assert not G.menuShown
    G.Wildring_GameMenu()
    assert G.menuShown
    G.Wildring_GameMenu()
    assert not G.menuShown

    # the XP bar stays, faint at rest and full under the mouse; the ring's opacity slider scales the resting ring
    xp = G.MainStatusTrackingBarContainer
    assert same(xp.parent, G.UIParent), "the XP bar isn't parked"
    tick = lua.eval("function(n) for i = 1, n do for _, f in ipairs(frames) do if f.scripts.OnUpdate and f.shown then "
                    "f.scripts.OnUpdate(f, 0.05) end end end end")
    tick(40)
    assert abs(xp.alpha - 0.2) < 1e-6, xp.alpha
    xp.over = True
    tick(40)
    assert abs(xp.alpha - 1) < 1e-6, xp.alpha
    xp.over = False
    G.SlashCmdList.WILDRING("options")
    assert G.WildringPanel.shown
    P = G.WildringPanel
    mf = lambda: by_name["Moonfire"].alpha
    # two opacity sliders, out of combat and in combat, each 10% to 100% (100% = the moused-over look); both 50%
    # by default, Wildring's own look for that state
    assert abs(ns.OpSetting("rest") - 0.5) < 1e-9 and abs(ns.OpSetting("fight") - 0.5) < 1e-9
    assert abs(mf() - 0.8 * 0.55) < 1e-6, mf()
    P.restSlider.SetValue(P.restSlider, 0.25)
    assert abs(G.WildringChar.opRest - 0.25) < 1e-9 and G.WildringChar.opFight is None, "one state at a time"
    assert abs(mf() - 0.8 * 0.55 * 0.5) < 1e-6, mf()
    P.restSlider.SetValue(P.restSlider, 1)
    assert mf() == 1 and by_name["Healing Touch"].alpha == 1, "100%: everything vivid"
    P.restSlider.SetValue(P.restSlider, 0.5)
    lua.execute("advance(2.1)")
    # In combat, moved out of a fight: the combat look for two seconds (opacity only, nothing moves), then rest's
    x0 = by_name["Moonfire"].x
    P.combatSlider.SetValue(P.combatSlider, 0.2)
    assert abs(G.WildringChar.opFight - 0.2) < 1e-9 and abs(G.WildringChar.opRest - 0.5) < 1e-9
    assert abs(mf() - 0.8 * 0.4) < 1e-6, ("the combat look while it moves", mf())
    assert by_name["Moonfire"].x == x0, "a preview moves nothing"
    lua.execute("advance(2.1)")
    assert abs(mf() - 0.8 * 0.55) < 1e-6, ("back to the resting look", mf())
    # a real fight uses the In combat setting, and the end of it the Out of combat one again
    P.Hide(P)
    lua.execute("combat = true")
    fire(E, "PLAYER_REGEN_DISABLED")
    tick(12)
    assert abs(mf() - 0.8 * 0.4) < 1e-6, ("in a fight: In combat's 20%", mf())
    lua.execute("combat = false")
    fire(E, "PLAYER_REGEN_ENABLED")
    lua.execute("advance(3.1)")
    tick(12)
    assert abs(mf() - 0.8 * 0.55) < 1e-6, ("after it: Out of combat's 50%", mf())
    lua.execute("WildringChar.opFight = nil")
    ns.Refresh()
    # older saves: the one "ring's opacity" (a scale to 200%) becomes both sliders at half, so nothing jumps
    old = lua.eval("{ opacity = 1.4 }")
    ns.Migrate(old)
    assert old.opacity is None and abs(old.opRest - 0.7) < 1e-9 and abs(old.opFight - 0.7) < 1e-9
    old = lua.eval("{ opacity = 0.2, opFight = 0.9 }")
    ns.Migrate(old)
    assert abs(old.opRest - 0.1) < 1e-9 and old.opFight == 0.9, "a new setting already there is kept"
    G.SlashCmdList.WILDRING("options")
    assert P.shown
    # the minimap: parked by default; switched on in the panel it comes back translucent, full under the mouse
    mm = G.MinimapCluster
    assert same(mm.parent, parked)
    G.WildringPanel.minimap.scripts.OnClick(G.WildringPanel.minimap)
    assert G.WildringChar.minimap is True and same(mm.parent, G.UIParent)
    tick(40)
    assert abs(mm.alpha - 0.6) < 1e-6, mm.alpha
    G.WildringPanel.mapSlider.SetValue(G.WildringPanel.mapSlider, 0.3)
    tick(40)
    assert abs(mm.alpha - 0.3) < 1e-6, mm.alpha
    mm.over = True
    tick(40)
    assert abs(mm.alpha - 1) < 1e-6
    mm.over = False
    G.SlashCmdList.WILDRING("minimap")
    assert G.WildringChar.minimap is False and same(mm.parent, parked), (G.WildringChar.minimap, lua.eval("combat"), list(G.printed.values())[-2:])
    G.SlashCmdList.WILDRING("minimap")
    assert same(mm.parent, G.UIParent)    # the bellflower opens the same panel; the target frame sits at the top inside the ring
    G.WildringPanel.Hide(G.WildringPanel)
    bell = G.WildringBell
    assert bell.shown and G.WildringWisp is None
    # it hangs off the branch beside the moon: its top (the stem's end) on the branch, its own crescent at rest
    pt = bell.points[1]
    bx, by = ns.At(ns.BellAng(0), 0)
    assert pt[1] == "TOP" and abs(pt[4] - bx) < 1e-6 and abs(pt[5] - by) < 1e-6, (pt[4], bx, pt[5], by)
    assert ns.BellAng(0) < 88 < 90 < ns.BellAng(1), "right of the moon at rest, left of it once closed"
    assert bell.tex.path.endswith("bellflower") and bell.halo.path.endswith("bell_glow")
    assert (ROOT / "art" / "bellflower.tga").exists() and (ROOT / "art" / "bell_glow.tga").exists()
    # a soft blue-green glow, added light, pulsing slowly
    r_, g_, b_ = bell.halo.rgb[1], bell.halo.rgb[2], bell.halo.rgb[3]
    assert g_ > r_ and b_ > r_, bell.halo.rgb
    glows = []
    for _ in range(80):                                   # 4 s
        bell.scripts.OnUpdate(bell, 0.05)
        glows.append(bell.halo.alpha)
    assert 0.2 < min(glows) < max(glows) < 0.9, (min(glows), max(glows))
    assert 0.2 < bell.alpha < 0.8, ("quiet at rest", bell.alpha)
    bell.scripts.OnClick(bell)
    assert G.WildringPanel.shown
    bell.scripts.OnClick(bell)
    assert not G.WildringPanel.shown
    assert G.TargetFrame.x == 310, "the target frame stays where it was moved by hand"

    # the cog: alone and faint by the minimap, off the ring; under the mouse its tokens orbit it
    lua.execute("Minimap = Minimap or CreateFrame('Frame', 'Minimap')")
    mm = G.Minimap
    mm.x, mm.y, mm.w, mm.h = -813, 385, 200, 200                         # top left, as in Luke's 29 Nov shot
    lua.execute("Minimap.GetEffectiveScale = function() return 1 end UIParent.GetEffectiveScale = function() return 1 end")
    hx, hy = ns.HubPos()
    assert abs(hx - (-813 + 0.38 * 1080)) < 1e-6 and abs(hy - (540 - (ns.orbitR + 0.028) * 1080)) < 1e-6, (hx, hy)
    lua.execute("combat = false")
    # what the game's own menu bar doesn't carry stays off the cog
    ns.SetupTokens()
    byname = {t[1]: G["WildringToken%d" % i] for i, t in ns.TOKENS.items()}
    assert not byname["finder"].shown and not byname["keyring"].shown and byname["map"].shown
    # on it, they join, and the orbit widens so none touch
    lua.execute("""
      for i, n in ipairs({ "Legacy", "LFD", "Guild", "Collections", "EJ", "Housing", "Store" }) do
        local f = CreateFrame("Frame", n .. "MicroButton") f.layoutIndex = i
      end
      HousingMicroButton.layoutIndex = nil              -- off by the game's rules
      CreateFrame("Frame", "KeyRingButton")
      C_ActionBar = C_ActionBar or {}
      C_ActionBar.ShouldShowKeyring = function() return true end
    """)
    ns.SetupTokens()
    hx, hy = ns.HubPos()
    assert byname["keyring"].shown and byname["finder"].shown and not byname["housing"].shown
    assert byname["finder"].attrs["type"] == "click"
    assert byname["finder"].attrs["clickbutton"].name == "LFDMicroButton", "the finder clicks the game's own button"
    for t in ns.TOKENS.values():
        assert (Path(__file__).resolve().parents[1] / "art" / f"{t[1]}.tga").exists(), t[1]
    toks = [b for b in byname.values() if b.shown]
    assert len(toks) == 16, len(toks)          # with the action-bar token (12 Dec)
    pts = [(hx + tk.x, hy + tk.y) for tk in toks]
    sz = 0.034 * 1080
    for i, p in enumerate(pts):
        assert abs(((p[0] - hx) ** 2 + (p[1] - hy) ** 2) ** 0.5 / 1080 - (ns.orbitR if same(toks[i].parent, G.WildringTokensOuter) else 0.06)) < 1e-6, "on its ring"
        assert abs(p[0]) + sz / 2 < 960 and abs(p[1]) + sz / 2 < 540, "on screen"
        for q in pts[i + 1:]:
            assert ((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2) ** 0.5 > sz, "no token on another"
    mm.x = 813                                                            # moved to the top right: it follows
    assert abs(ns.HubPos()[0] - (813 - 0.38 * 1080)) < 1e-6
    mm.x = -813
    ns.Place(0)
    assert abs(G.WildringMoon.x - hx) < 1e-6 and abs(G.WildringMoon.y - hy) < 1e-6
    # hover: the secure enter snippet opens the orbit, the leave snippet closes it once the mouse is off both
    moon, tk = G.WildringMoon, G.WildringTokens
    snip = lua.eval("function(body, self) assert(loadstring('local self = ...\\n' .. body))(self) end")
    tk.shown = False
    moon.over = False
    ns.CogAlpha()
    assert abs(moon.alpha - 0.2) < 1e-9, "faint at rest"
    snip(moon.attrs["_onenter"], moon)
    assert tk.shown
    ns.CogAlpha()
    assert moon.alpha == 1, "full while open"
    lua.execute("function WildringMoon:IsUnderMouse() return self.under == true end "
                "function WildringTokens:IsUnderMouse() return self.under == true end")
    tk.under = True
    snip(moon.attrs["_onleave"], moon)
    assert tk.shown, "the mouse went onto the orbit: stays open"
    # hover opens the inner ring only; a click on the cog adds the outer, another takes it away
    out = G.WildringTokensOuter
    assert same(out.parent, tk) and out.level < tk.level, "closes with the inner ring, never over it"
    assert same(byname["guild"].parent, out) and same(byname["finder"].parent, tk)
    click = lua.eval("function(body, self, button) assert(loadstring('local self, button = ...\\n' .. body))(self, button) end")
    out.shown = False
    click(moon.attrs["_onclick"], moon, "LeftButton")
    assert tk.shown and out.shown
    click(moon.attrs["_onclick"], moon, "LeftButton")
    assert tk.shown and not out.shown
    out.shown, tk.shown = True, False
    snip(moon.attrs["_onenter"], moon)
    assert tk.shown and not out.shown, "the next hover starts with the inner ring"
    # the fan's moon: a left-click shuts the open fan, another opens it
    fm, fn = G.WildringFanMoon, G.WildringFan
    fn.shown = True
    click(fm.attrs["_onclick"], fm, "LeftButton")
    assert not fn.shown, "a click on the moon shuts its fan"
    click(fm.attrs["_onclick"], fm, "LeftButton")
    assert fn.shown, "another click opens it again"
    click(fm.attrs["_onclick"], fm, "RightButton")
    assert fn.shown, "a right-click doesn't touch the fan"
    fn.shown = False
    tk.under = False
    snip(tk.attrs["_onleave"], tk)
    assert not tk.shown, "off the cog and the orbit: closes"
    # the cog: a right-click opens the game menu, never the tokens
    body = G.WildringMoon.attrs["_onclick"]
    clicked = lua.eval("function(body, self, button) assert(loadstring('local self, button = ...\\n' .. body))(self, button) end")
    G.WildringTokens.shown = False
    clicked(body, G.WildringMoon, "RightButton")
    assert not G.WildringTokens.shown
    clicked(body, G.WildringMoon, "LeftButton")
    assert G.WildringTokens.shown
    print("the XP bar fades and comes up under the mouse; out of and in combat each its own opacity, previewed as it moves; the bellflower opens the panel; the cog is faint until hovered, then its tokens orbit it")

    # the top rank is the spell's button, wherever it sits (Luke: ranks 1 and 2 on 1 and 2, the top rank on 3)
    lua.execute("combat = false slots[1], slots[6] = slots[6], slots[1]")       # rank 1 now on key 1, rank 3 on 6
    G.SlashCmdList.WILDRING("relayout")
    btn = [G["WildringButton" + str(i)] for i in range(1, 12) if G["WildringButton" + str(i)]]
    wrath_main = [b for b in btn if b.entry and b.entry.name == "Wrath" and not b.entry.extra][0]
    assert wrath_main.delegate.action == 6, wrath_main.delegate.action
    # any rank lights the spell's own button: rank 1 on key 1 lights Wrath (top rank, slot 6)
    ns.Pressed(1)
    assert wrath_main.press.shown and wrath_main.pressGlow.shown
    # the pressed slot is a hidden lower rank: it doesn't wear the ring itself (one floated mid-screen)
    assert not any(b.press.shown for b in btn if b.entry and b.entry.extra)
    assert not any(b.press.shown for b in btn if b.entry and b.entry.name not in (None, "Wrath"))
    lua.execute("slots[1], slots[6] = slots[6], slots[1]")
    # dropping Wrath on the button bound to 3: its top rank there; rank 1 on key 1 (already Wrath), key 2 left
    # alone (Moonfire's there)
    lua.execute("""
      binds.ACTIONBUTTON3 = "3"
      function GetBindingAction(k) for c, v in pairs(binds) do if v == k then return c end end return "" end
      cursor = nil
      function GetCursorInfo() if cursor then return "spell", 0, "spell", cursor end end
      function PickupSpell(id) cursor = id end
      function PlaceAction(s) slots[s] = cursor end
      function ClearCursor() cursor = nil end
    """)
    lua.eval("function(ns) ns.Book = function() return { Wrath = { top = 3, ids = { [1] = 5178, [2] = 5177, [3] = 5176 } } } end end")(ns)
    G.SlashCmdList.WILDRING("relayout")
    btn = [G["WildringButton" + str(i)] for i in range(1, 12) if G["WildringButton" + str(i)]]
    on3 = [b for b in btn if same(b.delegate, G.ActionButton3)][0]
    lua.execute("cursor = 5177")                                             # rank 2 picked up from the spellbook
    ns.Drop(on3)
    assert G.slots[3] == 5176 and G.slots[1] == 5178 and G.slots[2] == 8921, (G.slots[3], G.slots[1], G.slots[2])
    lua.execute("slots[3], slots[1] = 2912, 5176 binds.ACTIONBUTTON3 = nil")
    lua.execute("advance(0)")
    G.SlashCmdList.WILDRING("relayout")
    print("ranks: the top rank is the button; any rank lights it; a dropped spell brings ranks 1 and 2 along")

    # a full caster ring (main bar and two side bars) still leaves every bear ability a place
    lua.execute("""
      saved = {} for k, v in pairs(slots) do saved[k] = v end
      for i = 1, 12 do
        spells[9000 + i], spells[9100 + i], spells[9200 + i], spells[9300 + i] = "C" .. i, "L" .. i, "R" .. i, "B" .. i
        slots[i], slots[60 + i], slots[48 + i], slots[96 + i] = 9000 + i, 9100 + i, 9200 + i, 9300 + i
      end
      for i = 1, 12 do local m = CreateFrame("CheckButton", "MultiBarBottomRightButton" .. i) m.action = 48 + i end
    """)
    G.SlashCmdList.WILDRING("relayout")
    allb = [b for b in lua.eval("frames").values() if b.places]
    bear_named = sorted(b.places.bear.name for b in allb if b.places.bear and b.places.bear.name
                        and b.places.bear.name.startswith("B"))
    assert len(bear_named) == 12, bear_named
    angs = [(b.places.bear.ang, b.places.bear.dr) for b in allb if b.places.bear and not b.places.bear.extra]   # place = angle + ring
    assert len(angs) == len(set(angs)), "no two spells share a place"
    lua.execute("slots = saved")
    # Moonwater's forms are on the wheel through hidden buttons: the ring shows that key on the form's button
    lua.execute("""
      local k = CreateFrame("Button", "MoonwaterKey2") k.attrs.macrotext = "/cast Bear Form"
      local t = CreateFrame("Button", "MoonwaterKey3") t.attrs.macrotext = "/cast [swimming] Aquatic Form; Travel Form"
      binds["CLICK MoonwaterKey2:LeftButton"] = "ALT-MOUSEWHEELDOWN"
      binds["CLICK MoonwaterKey3:LeftButton"] = "CTRL-MOUSEWHEELUP"
    """)
    keys = ns.ClickKeys()
    assert keys["Bear Form"] == "ALT-MOUSEWHEELDOWN" and keys["Travel Form"] == "CTRL-MOUSEWHEELUP"
    assert keys["Aquatic Form"] == "CTRL-MOUSEWHEELUP" and ns.Short(keys["Bear Form"]) == "aWd"
    G.SlashCmdList.WILDRING("relayout")
    print("forms: a full ring still leaves the bear page room; the wheel keys of Moonwater's forms show")

    # keys follow the top rank: Thorns' rank 3 on an unbound slot, its rank 1 on Ctrl-E: they swap
    lua.execute("""
      combat = false
      spells[7001], spells[7002] = "Thorns", "Thorns"
      local sub = C_Spell.GetSpellSubtext
      C_Spell.GetSpellSubtext = function(id) if id == 7001 then return "Rank 3" elseif id == 7002 then return "Rank 1" end return sub(id) end
      slots[64], slots[65] = 7001, 7002
      binds.MULTIACTIONBAR1BUTTON5 = "CTRL-E"
      cursor = nil
      function PickupAction(s) cursor, slots[s] = slots[s], nil end
      function PlaceAction(s) local old = slots[s] slots[s] = cursor cursor = old end
      function ClearCursor() cursor = nil end
      for i = 4, 5 do local b = _G["MultiBarBottomLeftButton" .. i] if b then b.action = 60 + i end end
    """)
    moved = ns.KeysToTopRanks()
    assert G.slots[65] == 7001 and G.slots[64] == 7002, (G.slots[64], G.slots[65])
    assert len(moved) == 1 and "Thorns rank 3 on cE" in moved[1], list(moved.values())
    assert len(ns.KeysToTopRanks()) == 0, "already right: nothing moves"
    lua.execute("slots[64], slots[65], binds.MULTIACTIONBAR1BUTTON5 = nil, nil, nil")
    print("keys follow the top rank; caster spells echo in bear and cat")

    # arrange mode: hover a spell and press a key; drag to swap; the tray; the suggested set; undo; a fight ends it
    lua.execute("""
      combat = false shift = false
      function SetBinding(k, c) for cmd, v in pairs(binds) do if v == k then binds[cmd] = nil end end if c then binds[c] = k end end
      saves = 0 function SaveBindings(w) saves = saves + 1 savedTo = w end
      function GetBindingAction(k) for c, v in pairs(binds) do if v == k then return c end end return "" end
      function UnitClass() return "Druid", "DRUID" end
      spells[16914] = "Hurricane"
    """)
    lua.eval("function(ns) ns.Book = function() return { Wrath = { top = 3, ids = { [1] = 5178, [2] = 5177, [3] = 5176 } },"
             " Hurricane = { top = 1, ids = { [1] = 16914 } } } end end")(ns)
    G.SlashCmdList.WILDRING("relayout")
    G.SlashCmdList.WILDRING("keys")
    catcher = G.WildringKeyCatcher
    assert G.WildringTray.shown and catcher.shown and ns.arranging
    ring = [b for b in lua.eval("frames").values() if b.entry]
    assert all(b.attrs["type"] is None for b in lua.eval("frames").values() if b.places is not None), "clicks cast nothing"
    assert all(abs(b.alpha - 1) < 1e-6 for b in ring), "every spell, lower ranks too, at full strength"
    mf = [b for b in ring if b.entry.name == "Moonfire" and not b.entry.extra][0]
    wr = [b for b in ring if b.entry.name == "Wrath" and not b.entry.extra][0]
    assert mf.command == "ACTIONBUTTON2" and G.binds.ACTIONBUTTON2 == "SHIFT-2"
    key = lambda k: catcher.scripts.OnKeyDown(catcher, k)
    key("W")                                                  # not over a spell: nothing binds
    assert G.binds.ACTIONBUTTON2 == "SHIFT-2"
    ns.arrangeHover = mf
    key("LSHIFT")                                             # a modifier alone binds nothing
    key("Q")
    assert G.binds.ACTIONBUTTON2 == "Q" and G.savedTo == 2, (G.binds.ACTIONBUTTON2, G.savedTo)
    key("1")                                                  # 1 was Wrath's: Moonfire takes it, Wrath has none
    assert G.binds.ACTIONBUTTON2 == "1" and G.binds.ACTIONBUTTON1 is None
    last = G.printed[len(G.printed)]
    assert "1 now casts Moonfire" in last and "Wrath, which now has no key" in last, last
    lua.execute("shift = true")
    key("E")
    assert G.binds.ACTIONBUTTON2 == "SHIFT-E"
    lua.execute("shift = false")
    ns.UndoLast()
    assert G.binds.ACTIONBUTTON2 == "1"
    ns.UndoLast()
    assert G.binds.ACTIONBUTTON2 == "Q" and G.binds.ACTIONBUTTON1 == "1", (G.binds.ACTIONBUTTON2, G.binds.ACTIONBUTTON1)
    ns.UndoLast()
    assert G.binds.ACTIONBUTTON2 == "SHIFT-2" and G.GetBindingAction("Q") == ""
    key("DELETE")
    assert G.binds.ACTIONBUTTON2 is None
    ns.UndoLast()
    assert G.binds.ACTIONBUTTON2 == "SHIFT-2"
    ns.ArrangeMouse(mf, "Button4")
    assert G.binds.ACTIONBUTTON2 == "BUTTON4"
    ns.UndoLast()
    assert G.binds.ACTIONBUTTON2 == "SHIFT-2"
    # drag Wrath onto Moonfire: they swap slots (and so keys); undo swaps back
    ns.DragFrom(wr)
    ns.Drop(mf)
    assert G.slots[1] == 8921 and G.slots[2] == 5176 and ns.dragSlot is None, (G.slots[1], G.slots[2])
    ns.UndoLast()
    assert G.slots[1] == 5176 and G.slots[2] == 8921
    # a drag that lands nowhere puts the spell back
    ns.DragFrom(wr)
    ns.DragDone()
    lua.execute("advance(0)")
    assert G.slots[1] == 5176 and G.cursor is None
    # the tray: Hurricane is known and on no bar; R presses an empty slot; drop Hurricane there, undo takes it off
    lua.execute("binds.ACTIONBUTTON7 = 'R' slots[7] = nil")
    spells_t, open_t = ns.TrayContents()
    assert [s.name for s in spells_t.values()] == ["Hurricane"], [s.name for s in spells_t.values()]
    assert any(o.key == "R" and o.slot == 7 for o in open_t.values())
    lua.execute("cursor = 16914")
    ns.PlaceIn(7)
    assert G.slots[7] == 16914
    ns.UndoLast()
    assert G.slots[7] is None
    # the suggested set fills empty slots only and gives free keys only; undo takes it all back
    before = {s: G.slots[s] for s in range(1, 121) if G.slots[s] is not None}
    keys_before = dict(G.binds.items())
    placed, given = ns.Suggest()
    assert G.slots[56] == 16914, "Hurricane into the bottom-right's 8th (V)"
    assert all(G.slots[s] == v for s, v in before.items()), "nothing replaced"
    assert all(G.binds[c] == k for c, k in keys_before.items()), "no key taken from anything"
    assert placed == 1 and given > 0 and G.binds.ACTIONBUTTON3 == "3", (placed, given, G.binds.ACTIONBUTTON3)
    assert G.WildringChar.keysOwn is True, "Moonwater is told to leave the keys alone"
    for _ in range(40):
        ns.UndoLast()
    assert G.slots[56] is None and G.binds.ACTIONBUTTON3 is None
    assert dict(G.binds.items()) == keys_before
    # a fight ends arrange mode, and the buttons cast again
    fire(E, "PLAYER_REGEN_DISABLED")
    assert not ns.arranging and not G.WildringTray.shown and not catcher.shown
    assert all(b.attrs["type"] == "click" for b in lua.eval("frames").values() if b.places is not None)
    fire(E, "PLAYER_REGEN_ENABLED")
    lua.execute("advance(5) binds.ACTIONBUTTON7 = nil")
    print("arrange: a key binds to the spell under the mouse; drag swaps; the tray and the suggested set fill only "
          "what's empty; undo takes it all back; a fight ends it")

    # Travel and Aquatic Form go on the bottom-right bar (57, 58) by themselves once known: empty slots only,
    # never twice, never in a fight
    lua.execute("spells[783] = 'Travel Form' spells[1066] = 'Aquatic Form' slots[57], slots[58] = nil, nil")
    real_book = ns.Book
    lua.eval("function(ns) ns.Book = function() return { ['Travel Form'] = { top = 0, ids = { [0] = 783 } },"
             " ['Aquatic Form'] = { top = 0, ids = { [0] = 1066 } } } end end")(ns)
    lua.execute("combat = true")
    assert ns.PlaceAuto() == 0 and G.slots[57] is None, "not in a fight"
    lua.execute("combat = false")
    assert ns.PlaceAuto() == 2 and G.slots[57] == 783 and G.slots[58] == 1066, (G.slots[57], G.slots[58])
    assert ns.PlaceAuto() == 0, "already on a bar: not placed again"
    lua.execute("slots[57], slots[58] = 5176, nil slots[30] = 1066")
    assert ns.PlaceAuto() == 0 and G.slots[57] == 5176 and G.slots[58] is None, "nothing replaced; Aquatic is on a bar"
    lua.execute("slots[57], slots[58], slots[30] = nil, nil, nil")
    # Fishing leaves the main caster bar for the first empty bottom-left slot; its casts never count
    lua.execute("spells[7620] = 'Fishing' slots[9] = 7620 slots[61] = nil")
    ns.PlaceAuto()
    assert G.slots[9] is None and G.slots[61] == 7620, (G.slots[9], G.slots[61])
    before = G.WildringChar.uses["Fishing"]
    fire(E, "UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 7620)
    assert G.WildringChar.uses["Fishing"] == before, "a Fishing cast doesn't count"
    lua.execute("slots[61] = nil slots[57], slots[58] = nil, nil")
    ns.Book = real_book
    print("Travel and Aquatic Form go on the bottom-right bar once known, into empty slots only; Fishing leaves the main bar and never counts")

    # switching off puts everything back; switching in a fight waits
    lua.execute("combat = true")
    G.SlashCmdList.WILDRING("off")
    assert G.WildringHeader.shown and "after this fight" in G.printed[len(G.printed)], (G.WildringHeader.shown, list(G.printed.values()), lua.eval("combat"))
    lua.execute("combat = false")
    fire(E, "PLAYER_REGEN_ENABLED")
    assert not G.WildringHeader.shown
    for n in ("MainActionBar", "MultiBarBottomLeft", "MinimapCluster", "MicroMenuContainer", "BagsBar"):
        assert same(G[n].parent, G.UIParent), n
    assert G.drivers["combat"] is None and G.WildringChar.off is True
    assert abs(xp.alpha - 1) < 1e-6, "off: the XP bar back to full"
    assert G.ObjectiveTrackerFrame.shown, "off: the tracker back"
    assert G.BuffFrame.x == -205 and G.BuffFrame.y == -13 and G.BuffFrame.GetNumPoints(G.BuffFrame) == 1, "off: the buff frame back"
    assert not motw.cancel.shown, "off: no invisible buff twins left to click"
    G.SlashCmdList.WILDRING("")
    assert G.WildringHeader.shown and same(G.MainActionBar.parent, parked)
    print("off waits for the fight to end and puts every frame back; on parks them again")

    # the session error log: any addon's errors by message with counts, blocked actions too, most frequent first
    for _ in range(3):
        ns.LogError("Interface/AddOns/Firefly/Firefly.lua:400: attempt to perform arithmetic on a secret value")
    ns.LogError("TargetFrame.lua:12: GetAuraSlots(): secret")
    fire(E, "ADDON_ACTION_BLOCKED", "Wildring", "WildringHead:SetPoint()")
    log = G.WildringChar.diag.errors
    rows = {k: v.n for k, v in log.items()}
    assert rows["Interface/AddOns/Firefly/Firefly.lua:400: attempt to perform arithmetic on a secret value"] == 3, rows
    assert any("ADDON_ACTION_BLOCKED: Wildring tried WildringHead:SetPoint()" == k for k in rows), rows
    before = len(G.printed)
    G.SlashCmdList.WILDRING("debug")
    out = [G.printed[i] for i in range(before + 1, len(G.printed) + 1)]
    i = [n for n, line in enumerate(out) if "errors this session: 3 kinds" in line]
    assert i and "3x" in out[i[0] + 1] and "Firefly.lua:400" in out[i[0] + 1], out
    print("the session error log counts each error by message, blocked actions too, and /wildring debug lists them")

    # the caster ring by meaning (29 Nov): the left is the fight, the right keeps you alive; groups in stretches
    pure = lua.eval("""function(ns)
      local list = { { name = "Rejuvenation" }, { name = "Wrath" }, { name = "Entangling Roots" }, { name = "Moonfire" },
                     { name = "Regrowth" }, { name = "Thorns" }, { name = "Travel Form" }, { name = "Fishing", faint = true },
                     { name = "Insect Swarm" }, { name = "Mystery Spell" } }
      local a = ns.GroupAngles(list, "DRUID")
      local out = {} for i, x in ipairs(list) do out[x.name] = a[i] end
      return out, ns.GroupAngles(list, "MAGE")
    end""")
    angs, mage = pure(ns)
    assert mage is None, "a class with no table keeps the use order"
    assert angs["Wrath"] == 180 and angs["Moonfire"] == 196, "direct damage at eye level on the left, most used first"
    assert angs["Insect Swarm"] == 212, "damage over time next"
    assert angs["Mystery Spell"] == 32, "unnamed spells (racials, items) after cleanse and protect, on the right"
    assert angs["Entangling Roots"] == 164, "control above eye level on the left"
    assert angs["Regrowth"] == 0 and angs["Rejuvenation"] == 344, "direct heals at eye level on the right, then over time"
    assert angs["Thorns"] == 16, "cleanse and protect above eye level on the right"
    assert angs["Travel Form"] == 280, "forms at the bottom of the right"
    assert angs["Fishing"] == 260, "out-of-fight spells faint at the bottom of the left"
    vals = list(angs.values())
    assert len(set(vals)) == len(vals) == 10, ("one place each", vals)
    G.SlashCmdList.WILDRING("relayout")
    ring = {b.entry.name: b.entry.ang for b in lua.eval("frames").values()
            if b.entry and not b.entry.extra and b.entry.name}
    left = set(ns.SIDE_SLOTS.L.below.values()) | set(ns.SIDE_SLOTS.L.above.values())
    for n in ("Wrath", "Moonfire", "Starfire", "Entangling Roots"):
        if n in ring:
            assert ring[n] in left, (n, ring[n])
    for n in ("Regrowth", "Rejuvenation", "Healing Touch", "Mark of the Wild", "Thorns"):
        if n in ring:
            assert ring[n] not in left, (n, ring[n])
    print("the caster ring by meaning: damage and control left, heals and protection right, each group in its stretch")

    # debuffs on the fight's side of your head, buffs on the other
    db = G.DebuffFrame
    ux, _ = lua.eval("function(ns) return ns.UnitPos() end")(ns)
    assert db.points[1][1] == "TOPRIGHT" and db.points[1][4] < ux * 1080, (db.points[1][4], ux)
    assert G.BuffFrame.points[1][4] > ux * 1080
    # incoming heals: handed to the bars as they come, each anchored after the last
    lua.execute("health, healthMax = 500, 1000 function UnitGetIncomingHeals(u, h) return h == 'player' and 120 or 200 end")
    ns.UpdateHealBar()
    hb = ns.healBar
    assert hb.ok and hb.value == 500 and hb.mine.value == 120, (hb.ok, hb.value, hb.mine.value)
    assert hb.others.value == 0, "without the calculator, others' heals can't be split off a sealed total"
    print("debuffs left of your head, buffs right; incoming heals on a bar under your numbers")

    # mana under it, in every form; while casting, the spell's cost as a paler stretch at the end
    lua.execute("""
      UnitPower = function(u, k) return k == 0 and 700 or 30 end
      UnitPowerMax = function(u, k) return k == 0 and 1200 or 100 end
      C_Spell.GetSpellPowerCost = function(id) return id == 8936 and { { type = 0, cost = 230 } } or {} end
    """)
    mb = ns.manaBar
    ns.UpdateManaBar()
    assert mb.ok and mb.value == 700 and mb.cost.value == 0, (mb.ok, mb.value, mb.cost.value)
    ce = ns.castEvents
    ce.scripts.OnEvent(ce, "UNIT_SPELLCAST_START", "player", "cast-guid", 8936)
    assert mb.cost.value == 230, "Regrowth's cost shows while it's cast"
    ce.scripts.OnEvent(ce, "UNIT_SPELLCAST_START", "target", "cast-guid", 8936)
    assert mb.cost.value == 230, "another unit's cast changes nothing"
    ce.scripts.OnEvent(ce, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", 8936)
    assert mb.cost.value == 0, "the cost goes when the cast ends"
    print("mana bar under the health bar, the cast's cost at its end while casting")

    # the golden bellflower: left-click herbs, right-click minerals, lit while either is on
    lua.execute("""
      tracking = { { name = "Find Herbs", active = false }, { name = "Track Humanoids", active = false } }
      C_Minimap = { GetNumTrackingTypes = function() return #tracking end,
                    GetTrackingInfo = function(i) return tracking[i] end,
                    SetTracking = function(i, on) tracking[i].active = on end }
    """)
    gb = ns.goldBell
    assert gb.shown, "shown with the ring"
    gb.scripts.OnClick(gb, "LeftButton")
    assert G.tracking[1].active is True and gb.lit is True and gb.herbs is True
    gb.scripts.OnClick(gb, "LeftButton")
    assert G.tracking[1].active is False and gb.lit is False
    before = len(G.printed)
    gb.scripts.OnClick(gb, "RightButton")
    assert "don't know Find Minerals" in G.printed[len(G.printed)], "minerals unknown: it says so"
    assert gb.points[1][1] == "TOP"
    print("golden bellflower: left-click herbs, right-click minerals, glowing while either is on")

    # each click turns a bell to its next colour, remembered: gold yellow -> orange; blue (its own art) -> white -> yellow
    lua.execute("tracking[1].active = false")
    colours = lambda w: G.WildringChar.bellColour[w]
    gb.scripts.OnClick(gb, "LeftButton")                       # the last check left it at 2 clicks' worth: read the state
    n = colours("gold")
    assert gb.tex.rgb[2] == ({1: 0.86, 2: 0.6}[n]), (n, gb.tex.rgb[2])
    blue = G.WildringBell
    lua.execute("ns_toggled = 0") ; lua.eval("function(ns) ns.TogglePanel = function() ns_toggled = ns_toggled + 1 end end")(ns)
    G.WildringChar.bellColour.blue = None                      # earlier checks clicked it too: start fresh
    blue.scripts.OnClick(blue)
    assert colours("blue") == 2 and abs(blue.tex.rgb[3] - 0.35) < 1e-9 and G.ns_toggled == 1, "yellow; the panel still opens"
    blue.scripts.OnClick(blue)
    assert colours("blue") == 1 and blue.tex.rgb[3] == 1, "back to white"
    print("bells cycle colour on each click: gold yellow and orange, blue white and yellow")

    # the branch's 48 leaves and moonflowers stay, each moved clear of every icon, key circle and rank label
    lua.execute("combat = false")
    ns.Place(0)
    R = 0.28 * 1080
    shown = [f for f in ns.sprigs.values() if f.room]
    assert len(ns.sprigs) == 48 and len(shown) >= 36, ("most beats keep their sprig", len(shown))
    for i, f in enumerate(shown):
        for g in shown[i + 1:]:
            assert ((f.x - g.x) ** 2 + (f.y - g.y) ** 2) ** 0.5 >= (f.w + g.w) / 2 - 0.5, "two sprigs overlap"
    for f in shown:
        for b in btn:
            if b.entry and b.shown:
                w = b.face.w
                for (ox, oy, r, what) in ((b.x, b.y, w / 2, "face"), (b.x, b.y - w / 2 + 1, 0.013 * 1080, "key plate"),
                                          (b.x + w / 2 - 2, b.y + w / 2 - 2, 0.011 * 1080, "rank")):
                    d = ((f.x - ox) ** 2 + (f.y - oy) ** 2) ** 0.5
                    assert d >= f.w / 2 + r + 0.004 * 1080 - 0.5, ("a sprig over or touching a " + what, b.entry.name, d)
    print("leaves and moonflowers sit between the icons; the cog sits by the minimap with talents in its orbit")

    # Shift + a main-bar key casts that key's caster slot in any form; only free Shift keys, as overrides
    lua.execute("""
      overrides = {}
      function SetOverrideBindingClick(owner, prio, key, name, mouse) overrides[key] = name end
      function ClearOverrideBindings(owner) overrides = {} end
      binds.ACTIONBUTTON1, binds.ACTIONBUTTON5, binds.ACTIONBUTTON6, binds.MULTIACTIONBAR1BUTTON4 = "1", "Q", "E", "SHIFT-E"
      binds.MULTIACTIONBAR1BUTTON1, binds.ACTIONBUTTON2 = nil, "SHIFT-2"
      slots[1], slots[5], slots[6] = 5176, 8921, 774
      function GetBindingAction(k) for c, v in pairs(binds) do if v == k then return c end end return "" end
      combat = false
    """)
    lua.eval('function(ns) ns.ShiftCasters() end')(ns)
    ov = G.overrides
    assert ov["SHIFT-1"] == "WildringCaster1" and ov["SHIFT-Q"] == "WildringCaster5", dict(ov)
    assert ov["SHIFT-E"] is None, "Shift-E is yours (bound on the bottom bar): left alone"
    assert ov["SHIFT-SHIFT-2"] is None, "a key that already has a modifier gets none"
    b = G.WildringCaster5
    assert b.attrs["type"] == "action" and b.attrs["action"] == 5, "the caster page's own slot, whatever the form"
    assert ns.shiftKey[5] == "SHIFT-Q"
    print("Shift + a main-bar key casts its caster spell from any form, on free Shift keys only")

    # out of range, as the default bars show it: the key turns red; a slot with no key shows a dot while checked
    lua.execute("""
      enabled = {}
      C_ActionBar.EnableActionRangeCheck = function(a, on) enabled[a] = on end
      function issecretvalue(v) return type(v) == "table" and v.sealed end
    """)
    paint = lua.eval("function(k) k.rgb = {1, 1, 1} function k:SetTextColor(r, g, b) self.rgb = {r, g, b} end end")
    for b in btn:
        paint(b.key)
    ns.UpdateButtons()
    wb, sb = by_name["Wrath"], by_name["Starfire"]
    wa, sa = wb.delegate.action, sb.delegate.action
    assert G.enabled[wa] and G.enabled[sa], "the ring asks for range news on its slots"
    fire(E, "ACTION_RANGE_CHECK_UPDATE", wa, False, True)
    assert tuple(wb.key.rgb.values()) == (1, 0.1, 0.1) and wb.key.text == "1", "out of range: the key is red"
    fire(E, "ACTION_RANGE_CHECK_UPDATE", wa, True, True)
    assert tuple(wb.key.rgb.values()) == (1, 1, 1), "back in range: white again"
    fire(E, "ACTION_RANGE_CHECK_UPDATE", sa, False, True)
    assert sb.key.text == "●" and tuple(sb.key.rgb.values()) == (1, 0.1, 0.1), "no key: a red dot"
    fire(E, "ACTION_RANGE_CHECK_UPDATE", sa, False, False)
    assert sb.key.text == "", "no range check (no target): the dot goes"
    ns.UpdateButtons()
    assert sb.key.text == "" and wb.key.text == "1", "an update keeps keys and clears no-check dots"
    sealed = lua.eval("{ sealed = true }")
    fire(E, "ACTION_RANGE_CHECK_UPDATE", wa, sealed, True)
    assert tuple(wb.key.rgb.values()) == (1, 1, 1) and G.WildringChar.diag.range.sealed == 1, "sealed: left as it was, counted"
    # the request may answer at once (a synchronous event): each slot is asked once, and no answer asks again
    G.ev_frame = E
    lua.execute("""
      asks = 0
      C_ActionBar.EnableActionRangeCheck = function(a, on)
        asks = asks + 1
        if asks > 500 then error("range asks looping") end
        ev_frame.scripts.OnEvent(ev_frame, "ACTION_RANGE_CHECK_UPDATE", a, asks % 2 == 0, true)
      end
    """)
    fire(E, "ACTIONBAR_SLOT_CHANGED", 0)
    for _ in range(5):
        ns.UpdateButtons()
    slots_shown = {b.delegate.action for b in btn if b.delegate}
    assert G.asks <= len(slots_shown) + 8, ("asked once per slot, not on every update", G.asks, len(slots_shown))
    print("out of range: the key turns red, a keyless slot shows a red dot, as on the default bars")

    # speaking language: one toggle between Darnassian and the faction's own, on every chat box, kept per character
    lua.execute("""
      langs = { { "Common", 7 }, { "Darnassian", 2 } }
      function GetNumLanguages() return #langs end
      function GetLanguageByIndex(i) return langs[i][1], langs[i][2] end
      function GetDefaultLanguage() return "Common", 7 end
      C_ChatInfo = { CanPlayerSpeakLanguage = function(id) return id == 7 or id == 2 end }
      NUM_CHAT_WINDOWS = 2
      local function Box() return { SetGameLanguage = function(self, n, id) self.language, self.languageID = n, id end } end
      ChatFrame1EditBox, ChatFrame2EditBox = Box(), Box()
      DEFAULT_CHAT_FRAME = { editBox = ChatFrame1EditBox }
    """)
    G.Wildring_ToggleLanguage()
    assert G.ChatFrame1EditBox.languageID == 2 and G.ChatFrame2EditBox.languageID == 2, "Darnassian on every box"
    assert G.WildringChar.language == 2, "kept for this character"
    G.Wildring_ToggleLanguage()
    assert G.ChatFrame1EditBox.languageID == 7 and G.WildringChar.language is None, "back to Common, nothing kept"
    lua.execute("C_ChatInfo.CanPlayerSpeakLanguage = function(id) return id == 7 end")
    G.Wildring_ToggleLanguage()
    assert G.ChatFrame1EditBox.languageID == 7, "a character who can't speak Darnassian stays in Common"
    print("speaking language: one toggle between Darnassian and Common, on every chat box, kept per character")

    # the priest: its own buffs as roses and flowers; a look per spec by talent points, Shadowform's black lace over
    # them, a fixed look by command; the skin's sound when a fight starts, none at login, none with sounds off
    lua.execute("""
      played = {}
      function PlaySoundFile(p) played[#played + 1] = p end
      function UnitClass() return "Priest", "PRIEST" end
      tabs, form = { 0, 0, 0 }, 0
      function GetTalentTabInfo(i) return "Tree " .. i, 0, tabs[i] end
      function GetShapeshiftForm() return form end
    """)
    ns.ApplyClass("PRIEST")
    assert ns.LEAVES[1][1] == "Power Word: Fortitude" and len(ns.LEAVES) == 4, "the priest's long buffs"
    assert ns.FLOWERS["Inner Focus"] and ns.FLOWERS["Clearcasting"] is None, "the priest's short buffs, not the druid's"
    fire(E, "PLAYER_ENTERING_WORLD")
    assert ns.skin.name == "holy" and ns.Art("branch").endswith("priest_holy\\branch"), "no points yet: Holy's white"
    assert G.WildringMoon.tex.path.endswith("art\\game_menu"), "every look keeps the druid's cog (5 Dec)"
    assert len(G.played) == 0, "no sound at login"
    lua.execute("tabs = { 0, 5, 21 }")
    fire(E, "CHARACTER_POINTS_CHANGED")
    assert ns.skin.name == "shadow" and ns.Art("branch").endswith("priest_shadow\\branch"), "most points in Shadow"
    assert G.WildringMoon.tex.path.endswith("art\\game_menu"), "the cog stays the cog in Shadow too"
    assert G.played[1].endswith("priest_shadow_close.ogg"), G.played[1]
    lua.execute("tabs = { 31, 5, 0 }")
    fire(E, "CHARACTER_POINTS_CHANGED")
    assert ns.skin.name == "discipline", "most points in Discipline"
    assert ns.Art("branch").endswith("priest_discipline\\branch") and ns.Art("rim").endswith("art\\rim"), \
        "the skin replaces the branch, never the rims that carry state"
    lua.execute("form = 1")
    fire(E, "UPDATE_SHAPESHIFT_FORM")
    lua.execute("advance(0)")
    assert ns.skin.name == "shadow", "Shadowform wears the black lace whatever the talents"
    G.SlashCmdList.WILDRING("look holy")
    assert ns.skin.name == "holy" and G.WildringChar.look == "holy", "a fixed look wins"
    G.SlashCmdList.WILDRING("look auto")
    assert ns.skin.name == "shadow" and G.WildringChar.look is None, "auto again"

    # the orc mage (12 Dec 2026): its buffs and procs, one armour leaf for three armours, a look per talent tree
    lua.execute("""
      function UnitClass() return "Mage", "MAGE" end
      tabs, form = { 0, 0, 0 }, 0
    """)
    ns.ApplyClass("MAGE")
    assert ns.LEAVES[1][1] == "Arcane Intellect" and ns.LEAVES[2].alts["Mage Armor"], "the mage's long buffs"
    assert ns.FLOWERS["Hot Streak"] and ns.FLOWERS["Inner Focus"] is None, "the mage's procs, not the priest's"
    fire(E, "CHARACTER_POINTS_CHANGED")
    assert ns.skin.name == "fire" and ns.Art("branch").endswith("mage_fire\\branch"), ns.Art("branch")
    lua.execute("tabs = { 0, 2, 9 }")
    fire(E, "CHARACTER_POINTS_CHANGED")
    assert ns.skin.name == "frost", "most points in Frost"
    assert lua.eval("played[#played]").endswith("mage_frost_close.ogg"), lua.eval("played[#played]")
    lua.execute("tabs = { 12, 2, 9 }")
    fire(E, "CHARACTER_POINTS_CHANGED")
    assert ns.skin.name == "arcane" and ns.Art("leaf_open_w").endswith("mage_arcane\\leaf_open_w")
    lua.execute("""
      function UnitClass() return "Priest", "PRIEST" end
      tabs = { 0, 5, 21 }
    """)
    ns.ApplyClass("PRIEST")
    fire(E, "CHARACTER_POINTS_CHANGED")
    assert ns.skin.name == "shadow", "back to the priest for the checks after"
    print("the orc mage: its buffs and procs, and a look per talent tree")

    # the lining under lace (2 Dec): a band beneath Shadow's cloth at the cloth's opacity, blended to half, fading in
    # a fight, or off; a look without lace has none
    def tex_ending(suffix):
        return [x for x in G.textures.values() if isinstance(x.path, str) and x.path.endswith(suffix)]
    ns.Refresh()
    lining, cloth = tex_ending("priest_shadow\\lining"), tex_ending("priest_shadow\\branch")
    assert len(lining) == 2 and all(x.shown for x in lining), "Shadow's lace has its lining, both halves"
    assert abs(lining[0].alpha - cloth[0].alpha) < 1e-6, ("full by default: the cloth's own opacity",
                                                          lining[0].alpha, cloth[0].alpha)
    G.SlashCmdList.WILDRING("lining blend")
    assert G.WildringChar.lining == "blend" and abs(lining[0].alpha - 0.5 * cloth[0].alpha) < 1e-6, "blend: half"
    G.SlashCmdList.WILDRING("lining shift")
    assert ns.LiningShare(0) == 1 and abs(ns.LiningShare(1) - 0.25) < 1e-6, "shift: full at rest, a quarter closed"
    G.SlashCmdList.WILDRING("lining off")
    assert not any(x.shown for x in lining), "off: no lining"
    G.SlashCmdList.WILDRING("lining full")
    G.SlashCmdList.WILDRING("look discipline")
    assert not any(x.shown for x in lining), "Discipline's cotton has no lining"
    G.SlashCmdList.WILDRING("look corset")
    assert ns.skin.name == "corset" and all(x.shown for x in lining) and \
        lining[0].path.endswith("priest_shadow\\lining"), "the corset test look is lined too, with Shadow's lining"
    # a test look carries only its own ribbon; the rest is the look it stands in for
    assert ns.Art("branch").endswith("priest_corset\\branch") and ns.Art("bud_scar").endswith("priest_shadow\\bud_scar"), \
        "corset: its own branch, Shadow's stitches"
    G.SlashCmdList.WILDRING("look laceda")
    assert ns.Art("branch").endswith("priest_laceda\\branch") and \
        ns.Art("leaf_open_w").endswith("priest_discipline\\leaf_open_w"), "laceda: its own branch, Discipline's roses"
    G.SlashCmdList.WILDRING("look auto")
    assert ns.skin.name == "shadow", "auto again"
    print("lining: under lace at the cloth's opacity; blend, fading in a fight, or off; none under solid cloth")
    n = len(G.played)
    lua.execute("combat = true")
    fire(E, "PLAYER_REGEN_DISABLED")
    assert len(G.played) == n + 1 and G.played[n + 1].endswith("priest_shadow_close.ogg"), "a fight: the close sound"
    G.SlashCmdList.WILDRING("sound")
    lua.execute("combat = false")
    fire(E, "PLAYER_REGEN_ENABLED")
    lua.execute("advance(3.1)")
    assert len(G.played) == n + 1, "sounds off: the calm is silent"
    print("priest: roses and flowers for its buffs; Shadow, Discipline or Holy by talents, Shadowform, or a fixed look")

    # the moon's fan: families over the moon, their kin on a wider arc, a member's lower ranks in a line beyond it
    lua.execute("""
      function UnitClass() return "Druid", "DRUID" end
      C_Item = { GetItemCount = function(id) return id == 6948 and 1 or 0 end }
      WildringChar.fan = true                    -- off unless asked for since 14 Dec; /wildring fan
    """)
    book = lua.eval("""{
      ["Teleport: Moonglade"] = { ids = { [0] = 18960 } },
      ["Travel Form"] = { ids = { [0] = 783 } },
      ["Rebirth"] = { ids = { [1] = 20484, [2] = 20739 }, top = 2 },
      ["Mark of the Wild"] = { ids = { [1] = 1126, [2] = 5232, [3] = 6756 }, top = 3 },
      ["Thorns"] = { ids = { [1] = 467 }, top = 1 },
    }""")
    ns.Book = lua.eval("function(b) return function() return b end end")(book)
    lua.execute("combat = true")
    assert ns.SetupFan() is False, "not in a fight"
    lua.execute("combat = false")
    assert ns.SetupFan() is True
    tree = ns.fanTree
    heads = [tree[i].head for i in range(1, len(tree) + 1)]
    assert [h.label for h in heads] == ["Teleport: Moonglade", "Travel Form", "Rebirth", "Mark of the Wild"], \
        "families you know nothing of (cleansing) are left out; Hearthstone joins Moonglade's"
    assert heads[0].x < 0 < heads[-1].x and all(h.y > 0 for h in heads), "an arc over the moon, left to right"
    moonglade = tree[1].members
    assert [moonglade[j].button.label for j in range(1, len(moonglade) + 1)] == ["Teleport: Moonglade", "Hearthstone"]
    hs = moonglade[2].button
    assert hs.attrs["type"] == "item" and hs.attrs["item"] == "item:6948"
    mark = tree[4]
    m1 = mark.members[1]
    assert m1.button.attrs["spell"] == "Mark of the Wild" and m1.button.rank.text == "R3", "a member at its best rank"
    ranks = [m1.ranks[q] for q in range(1, len(m1.ranks) + 1)]
    assert [r.attrs["spell"] for r in ranks] == ["Mark of the Wild(Rank 2)", "Mark of the Wild(Rank 1)"]
    d = [math.hypot(b.x, b.y) for b in [m1.button] + ranks]
    assert d == sorted(d) and all(abs(math.atan2(r.y, r.x) - math.atan2(m1.button.y, m1.button.x)) < 1e-9 for r in ranks), \
        "ranks in a line outward from their member"
    assert mark.members[2].group is None, "Thorns has one rank: nothing to open"
    assert heads[3].attrs["haskids"] and same(heads[3].refs["kids"], mark.group), "a family opens its kin"
    assert heads[0].attrs["nsib"] == 4 and m1.button.attrs["nsib"] == 1, "hovering hides the siblings' levels"
    assert not mark.group.shown and not m1.group.shown, "every level hidden until hovered"
    assert same(m1.group.parent, mark.group), "a member's ranks close with its family"
    for b in [m1.button] + ranks:
        bx0, by0, bx1, by1 = (m1.group.box[i] for i in range(1, 5))
        assert bx0 <= b.x <= bx1 and by0 <= b.y <= by1, "a level's frame covers its buttons, so gaps keep it open"
    for k in ("_onenter", "_onleave"):
        v = G.WildringFanMoon.attrs[k]
        assert lua.eval("function(s) return loadstring(s) ~= nil end")(v), k
    assert G.WildringFan.attrs["ng"] >= 2
    # off unless asked for: /wildring fan switches it off and on
    G.SlashCmdList.WILDRING("fan")
    assert not G.WildringChar.fan and not ns.fanMoon.shown, "the fan is off"
    assert not ns.pocket[1].shown, "the pocket bar goes with the moon (14 Dec: its empty slots showed on hover)"
    G.SlashCmdList.WILDRING("fan")
    assert G.WildringChar.fan and ns.fanMoon.shown, "and back on"
    assert ns.pocket[1].shown, "and the pocket comes back with it"
    print("the moon's fan: families over the moon, kin on hover, lower ranks beyond; only what you know; not in a fight")

    # dragging: a fan icon onto the cursor at the rank it shows; the ring keeps that lower rank
    lua.execute("""
      spells[5232], spells[6756], spells[20484] = "Mark of the Wild", "Mark of the Wild", "Rebirth"
      shift = false
    """)
    rank2 = ranks[0]
    assert ns.FanPickup(rank2) and G.cursor == 5232 and ns.fanPick.lower, "a lower rank onto the cursor"
    target = by_name["Starfire"]
    ns.Drop(target)
    assert G.slots[target.delegate.action] == 5232, "the ring keeps the rank you dragged"
    lua.execute("cursor = nil")
    assert ns.FanPickup(m1.button) and G.cursor == 6756 and not ns.fanPick.lower
    lua.execute("cursor = nil")
    # the lock: Shift still drags
    ns.ToggleLock()
    assert ns.FanLocked() and not ns.FanPickup(rank2) and G.cursor is None, "locked: no drag"
    lua.execute("shift = true")
    assert ns.FanPickup(rank2) and G.cursor == 5232, "locked: Shift-drag still works"
    lua.execute("shift = false")
    # the pocket bar: a drop fills a slot at the rank dragged; a drop on a full slot swaps
    assert ns.PocketDrop(1) and G.cursor is None
    p1 = G.WildringPocket1
    assert p1.attrs["type"] == "spell" and p1.attrs["spell"] == "Mark of the Wild(Rank 2)" and p1.rank.text == "R2"
    lua.execute("cursor = 467")
    ns.PocketAlpha()
    assert G.WildringPocket2.alpha == 0.6, "holding something: the empty slots show"
    assert ns.PocketDrop(1) and G.cursor == 5232 and p1.attrs["spell"] == "Thorns", "a full slot swaps"
    lua.execute("cursor = nil")
    ns.PocketAlpha()
    assert G.WildringPocket2.alpha == 0 and 0 < p1.alpha < 0.5, "at rest: filled faint, empty gone"
    rest = p1.alpha
    p1.scripts.OnEnter(p1)
    tick(4)                                    # 0.2 s: a mouse passing over
    assert p1.alpha == rest, "passing over doesn't stir it"
    tick(36)                                   # 2 s in all: the wait, then the climb
    assert p1.alpha == 1, "full once the mouse has rested on it"
    p1.scripts.OnLeave(p1)
    tick(4)
    assert rest < p1.alpha < 1, "settling back, not snapping"
    tick(10)
    assert p1.alpha == rest, "back at rest half a second later"
    assert not ns.PocketPickup(1), "locked: stays"
    ns.ToggleLock()
    assert ns.PocketPickup(1) and G.cursor == 467 and not p1.attrs["type"], "unlocked: drag it off"
    lua.execute("cursor = 467 combat = true")
    assert not ns.PocketDrop(2), "no changes in a fight"
    lua.execute("combat = false cursor = nil")
    assert G.WildringChar.pocket[1] is None
    print("fan and pocket: drag icons out (the ring keeps a lower rank), lockable with Shift-drag, the pocket fills, swaps and fades")

    # moveable: drag the moon; its place saves, the fan opens toward the middle, the pocket follows
    moonf = G.WildringFanMoon
    fanf = G.WildringFan
    assert not same(fanf.parent, moonf) and moonf.level > fanf.level, "the fan's disc lies under the moon, not over it"
    assert all(b.level < moonf.level for b in [m1.button] + ranks), "nothing in the fan covers the moon"
    moonf.scripts.OnDragStart(moonf)
    assert moonf.moving
    moonf.x, moonf.y = 0.3 * 1080, 0.35 * 1080                 # dropped up and to the right
    moonf.scripts.OnDragStop(moonf)
    assert [round(v, 3) for v in G.WildringChar.fanPos.values()] == [0.3, 0.35]
    assert moonf.x == 0.3 * 1080 and moonf.y == 0.35 * 1080
    heads = [ns.fanTree[i].head for i in range(1, len(ns.fanTree) + 1)]
    assert all(h.y < 0 for h in heads), "in the top half the fan opens downward"
    p1 = G.WildringPocket1
    assert same(p1.points[1][2], moonf) and p1.x < 0, "the pocket hangs off the moon, toward the middle"
    ns.ToggleLock()
    moonf.dragging = None
    moonf.scripts.OnDragStart(moonf)
    assert not moonf.dragging, "locked: it stays"
    ns.ToggleLock()
    assert ns.FanHome() and G.WildringChar.fanPos is None and round(moonf.y / 1080, 2) == -0.43
    print("the moon moves: dragged, saved, the fan facing the middle, the pocket with it; /wildring moon home")

    # the cog drags too; its orbit lies under it
    cog, orbit = G.WildringMoon, G.WildringTokens
    assert not same(orbit.parent, cog) and cog.level > orbit.level, "the open orbit doesn't cover the cog"
    cog.scripts.OnDragStart(cog)
    assert cog.moving
    cog.x, cog.y = -0.5 * 1080, 0.2 * 1080
    cog.scripts.OnDragStop(cog)
    assert [round(v, 3) for v in G.WildringChar.cogPos.values()] == [-0.5, 0.2]
    ns.Place(0)
    assert round(cog.x / 1080, 3) == -0.5 and round(cog.y / 1080, 3) == 0.2, "it stays where you put it"
    ns.ToggleLock()
    cog.dragging = None
    cog.scripts.OnDragStart(cog)
    assert not cog.dragging, "locked: it stays"
    ns.ToggleLock()
    assert ns.CogHome() and G.WildringChar.cogPos is None
    print("the cog drags, stays where it's put, locks with the moon; /wildring cog home")

    # the bag slots: back while a bag is open (to put a new bag in), parked again when the bags close
    bags, bar = G.ContainerFrameCombinedBags, G.BagsBar
    parked = G.MainActionBar.parent
    assert same(bar.parent, parked), "parked with the bars"
    bags.shown = True
    bags.scripts.hookOnShow(bags)
    assert same(bar.parent, G.UIParent), "bags open: the bag slots are back"
    bags.shown = False
    bags.scripts.hookOnHide(bags)
    assert same(bar.parent, parked), "bags closed: parked again"
    lua.execute("combat = true")
    bags.shown = True
    bags.scripts.hookOnShow(bags)
    assert same(bar.parent, parked), "not in a fight"
    lua.execute("combat = false")
    ns.BagSlots()
    assert same(bar.parent, G.UIParent), "after the fight"
    bags.shown = False
    ns.BagSlots()
    assert same(bar.parent, parked)
    print("bags: the bag slots come back while a bag is open, out of combat, to put a new bag in")

    # Blizzard's first action bar: out beside the ring (with Homeland's dressing), the other bars stay parked
    G.SlashCmdList.WILDRING("bar")
    assert G.WildringChar.blizzBar and same(G.MainActionBar.parent, G.UIParent), "bar 1 is out"
    assert same(G.MultiBarBottomLeft.parent, parked) and same(G.PlayerFrame.parent, parked), "the rest stay parked"
    ns.Set(False)
    ns.Set(True)
    assert same(G.MainActionBar.parent, G.UIParent), "stays out after off and on"
    lua.execute("combat = true")
    assert ns.SetBlizzBar(False) is False and G.WildringChar.blizzBar, "not in a fight"
    lua.execute("combat = false")
    G.SlashCmdList.WILDRING("bar")
    assert G.WildringChar.blizzBar is None and same(G.MainActionBar.parent, parked), "parked again"
    print("/wildring bar: Blizzard's first action bar comes out beside the ring, and goes back")

    # the second bar by its own switch; the cog's token steps none, the first, the first two, none
    G.SlashCmdList.WILDRING("bar2")
    assert G.WildringChar.blizzBar2 and same(G.MultiBarBottomLeft.parent, G.UIParent), "bar 2 is out"
    assert same(G.MainActionBar.parent, parked) and same(G.PlayerFrame.parent, parked), "only bar 2"
    G.SlashCmdList.WILDRING("bar2")
    assert same(G.MultiBarBottomLeft.parent, parked)
    seen = []
    for _ in range(4):
        G.SlashCmdList.WILDRING("bars")
        seen.append((same(G.MainActionBar.parent, G.UIParent), same(G.MultiBarBottomLeft.parent, G.UIParent)))
    assert seen == [(True, False), (True, True), (False, False), (True, False)], seen
    G.SlashCmdList.WILDRING("bars")
    G.SlashCmdList.WILDRING("bars")
    assert not G.WildringChar.blizzBar and not G.WildringChar.blizzBar2
    print("/wildring bar2 and the cog's bars token: the second bar too, stepping none, first, first two")

    # hover by dwelling: a mouse passing over the XP bar barely stirs it; resting on it brings it up slowly
    xp = G.MainStatusTrackingBarContainer
    xp.shown, xp.over = True, False
    tick(20)
    assert abs(xp.alpha - 0.2) < 1e-6, xp.alpha
    xp.over = True
    tick(5)                                    # 0.25 s, inside the wait
    assert abs(xp.alpha - 0.2) < 1e-6, "passing over: no change"
    tick(16)                                   # 1.05 s: part way up
    assert 0.3 < xp.alpha < 0.9, xp.alpha
    tick(20)                                   # 2.05 s: full
    assert xp.alpha == 1, xp.alpha
    xp.over = False
    tick(5)
    assert 0.2 < xp.alpha < 1, "settling, not snapping"
    tick(6)
    assert abs(xp.alpha - 0.2) < 1e-6, "back at rest after half a second"
    print("dwell: resting the mouse on a faded part brings it up slowly; passing over leaves it; it settles back")

    # the XP bar's glint: about once a minute out of a fight, sliding along it; the bar stays at its faint rest
    glint = G.WildringGlint
    starts, was, peak = [], False, 0
    for i in range(2600):                      # 130 s
        tick(1)
        if glint.shown and not was:
            starts.append(i)
        was = glint.shown
        peak = max(peak, glint.alpha if glint.shown else 0)
        assert abs(xp.alpha - 0.2) < 1e-6, "the glint never brightens the bar itself"
    assert len(starts) == 2 and 1200 <= starts[1] - starts[0] <= 1230, starts
    assert 0.5 < peak <= 0.8, peak
    assert not glint.shown or glint.points, "it rides along the bar"
    lua.execute("combat = true")
    for _ in range(1300):
        tick(1)
        assert not glint.shown or glint.t, "no new glint in a fight"
    lua.execute("combat = false")
    print("the XP bar's glint: about once a minute, out of a fight; the bar stays faint")

    # Blizzard's bars 1 and 2, when out: faint at rest, up by dwelling, full in Edit Mode, full again when tucked away
    bar1 = G.MainActionBar
    G.SlashCmdList.WILDRING("bar")
    bar1.over = False
    tick(20)
    assert abs(bar1.alpha - 0.4) < 1e-6, ("faint at rest", bar1.alpha)
    bar1.over = True
    tick(5)
    assert abs(bar1.alpha - 0.4) < 1e-6, "passing over: no change"
    tick(40)
    assert bar1.alpha == 1, ("resting on it: full", bar1.alpha)
    bar1.over = False
    tick(20)
    assert abs(bar1.alpha - 0.4) < 1e-6, "and back"
    G.WildringChar.blizzAlpha = 0.25
    tick(2)
    assert abs(bar1.alpha - 0.25) < 1e-6, "its own setting"
    G.WildringChar.blizzAlpha = None
    ns.editing = True
    tick(2)
    assert bar1.alpha == 1, "full while Edit Mode is open"
    ns.editing = None
    tick(2)
    G.SlashCmdList.WILDRING("bar")
    assert not G.WildringChar.blizzBar and bar1.alpha == 1, "tucked away: full again"
    G.SlashCmdList.WILDRING("bar")
    tick(20)
    assert abs(bar1.alpha - 0.4) < 1e-6
    print("Blizzard's bars: faint at rest, up by dwelling, full in Edit Mode, full again when tucked away")

    # the bellflower: from login it sheds pollen at half strength until you point at it; the first touch stops it
    # and glows up everything faded, the Blizzard bars too, once a login
    bell = G.WildringBell
    bell.shown = True
    ns.bellTouched = None
    lua.execute("combat = true")
    tick(60)                                   # the motes already falling finish; none start
    assert not any(m.shown for m in bell.motes.values()), "no pollen starts in a fight"
    lua.execute("combat = false")
    peak, most = 0, 0
    for _ in range(200):                       # 10 s
        tick(1)
        live = [m for m in bell.motes.values() if m.shown]
        most = max(most, len(live))
        for m in live:
            peak = max(peak, m.alpha)
            assert m.alpha <= 0.5 + 1e-9, "half strength at most"
    assert most >= 3 and len(bell.motes) <= 8 and peak > 0.3, (most, len(bell.motes), peak)
    assert lua.eval("function(b) for _, m in ipairs(b.motes) do if m.parent ~= b.pollen then return false end end return true end")(bell), "the pollen isn't dimmed by the bell's own faintness"
    assert bell.pollen.shown, "the pollen layer shows with the bell"
    ring_rest = ns.Op(0.3)
    cog = G.WildringMoon
    G.WildringTokens.shown, cog.over = False, False
    tick(20)
    assert abs(cog.alpha - 0.2) < 1e-6 and abs(xp.alpha - 0.2) < 1e-6
    bell.scripts.hookOnEnter(bell)
    assert ns.bellTouched and not any(m.shown for m in bell.motes.values()), "the first touch stops the pollen"
    tick(20)                                   # 1 s: half way up
    assert 0.4 < cog.alpha < 0.8 and 0.4 < xp.alpha < 0.8 and 0.5 < bar1.alpha < 0.9, (cog.alpha, xp.alpha, bar1.alpha)
    tick(40)                                   # 3 s: held full
    assert cog.alpha == 1 and xp.alpha == 1 and bar1.alpha == 1, (cog.alpha, xp.alpha, bar1.alpha)
    assert ring_rest < 1 and ns.Op(0.3) == 1, "the ring itself glows up too"
    tick(60)                                   # 6 s: back down
    assert abs(cog.alpha - 0.2) < 1e-6 and abs(xp.alpha - 0.2) < 1e-6 and abs(bar1.alpha - 0.4) < 1e-6
    for _ in range(400):
        tick(1)
        assert not any(m.shown for m in bell.motes.values()), "no more pollen once it's been touched"
    bell.scripts.hookOnEnter(bell)
    tick(20)
    assert abs(cog.alpha - 0.2) < 1e-6, "the glow-up happens once a login"
    G.SlashCmdList.WILDRING("bar")
    print("the bellflower: pollen at half strength until touched; the first touch glows everything up, bars too, once")

    # bars 1 and 2 are yours: once per character the ring's spells and keys move to bars 3 and 4 (a druid keeps bar 1,
    # which pages with the form); a taken slot is never overwritten; with no room nothing moves off the ring
    lua.execute("""
      combat = false cursor = nil
      function UnitClass() return "Mage", "MAGE" end
      for i = 1, 12 do
        local a = CreateFrame("CheckButton", "MultiBarBottomRightButton" .. i) a.action = 48 + i
        local r = CreateFrame("CheckButton", "MultiBarRightButton" .. i) r.action = 24 + i
        _G["MultiBarBottomLeftButton" .. i].action = 60 + i
      end
      function Reset()
        for s = 1, 120 do slots[s] = nil end
        binds = {}
        WildringChar.barsMoved, WildringChar.off, printed = nil, nil, {}
      end
      Reset()
      slots[1], slots[2], slots[61] = 5176, 8921, 774
      slots[50] = 2912                                   -- bar 3's second slot is taken: Moonfire can't go there
      binds.ACTIONBUTTON1, binds.ACTIONBUTTON2, binds.MULTIACTIONBAR1BUTTON1 = "1", "2", "SHIFT-1"
    """)
    char = G.WildringChar
    assert not ns.OwnBar(1) and not ns.OwnBar(2), "until the move, the ring reads bars 1 and 2"
    assert ns.MoveBars() == 3
    slots, binds = G.slots, G.binds
    assert slots[1] is None and slots[2] is None and slots[61] is None, "bars 1 and 2 are empty now"
    assert slots[49] == 5176 and binds["MULTIACTIONBAR2BUTTON1"] == "1", "bar 1's slot 1 and its key: bar 3's slot 1"
    assert slots[25] == 774 and binds["MULTIACTIONBAR3BUTTON1"] == "SHIFT-1", "bar 2's slot 1 and its key: bar 4's slot 1"
    assert slots[50] == 2912, "a taken slot is never overwritten"
    moon = [k for k in range(51, 61) if slots[k] == 8921]
    assert len(moon) == 1 and binds["MULTIACTIONBAR2BUTTON" + str(moon[0] - 48)] == "2", "Moonfire and its key went to the next empty slot"
    assert char.barsMoved == 1 and ns.OwnBar(1) and ns.OwnBar(2) and ns.OwnSlot(1) and ns.OwnSlot(61) and not ns.OwnSlot(49)
    assert "bars 1 and 2 are yours now" in G.printed[len(G.printed)]
    lua.execute("slots[3] = 8936")                      # your own spell on your own bar
    assert ns.MoveBars() == 0 and slots[3] == 8936 and slots[49] == 5176, "the move runs once"
    G.SlashCmdList.WILDRING("relayout")
    ring = set()
    i = 1
    while G["WildringButton" + str(i)] is not None:
        d = G["WildringButton" + str(i)].attrs["clickbutton"]
        if d is not None and G["WildringButton" + str(i)].entry is not None:
            ring.add(d.name)
        i += 1
    assert "MultiBarBottomRightButton1" in ring and "MultiBarRightButton1" in ring, ring
    assert not any(n.startswith("ActionButton") or n.startswith("MultiBarBottomLeftButton") for n in ring), ring
    # a druid keeps bar 1: only bar 2 moves
    lua.execute("""
      Reset()
      function UnitClass() return "Druid", "DRUID" end
      slots[1], slots[61] = 5176, 774
      binds.ACTIONBUTTON1, binds.MULTIACTIONBAR1BUTTON1 = "1", "SHIFT-1"
    """)
    assert ns.MoveBars() == 1
    binds = G.binds
    assert slots[1] == 5176 and binds["ACTIONBUTTON1"] == "1" and slots[25] == 774 and binds["MULTIACTIONBAR3BUTTON1"] == "SHIFT-1"
    assert not ns.OwnBar(1) and ns.OwnBar(2), "a druid's bar 1 still pages with the form"
    # in a fight it waits; with no empty slot nothing moves off the ring
    lua.execute("Reset() function UnitClass() return \"Mage\", \"MAGE\" end slots[1] = 5176 combat = true")
    assert ns.MoveBars() == 0 and ns.moveBarsDue and not char.barsMoved and slots[1] == 5176
    lua.execute("combat = false for s = 25, 36 do slots[s] = 2912 end for s = 49, 60 do slots[s] = 2912 end")
    assert ns.MoveBars() == 0 and slots[1] == 5176 and not char.barsMoved and not ns.OwnBar(1)
    assert "no empty slot" in G.printed[len(G.printed)]
    # /wildring fill: a mage's own bars get the utility set in fixed places, empty slots only, both bars out
    lua.execute("""
      Reset() function UnitClass() return "Mage", "MAGE" end
      WildringChar.barsMoved = 1 WildringChar.blizzBar, WildringChar.blizzBar2 = nil, nil
      function PickupItem() cursor = nil end
      slots[5] = 8936                                    -- your own spell where Arcane Intellect would go
    """)
    lua.eval("function(ns) ns.Book = function() return {"
             " ['Fireball'] = { top = 2, ids = { [1] = 133, [2] = 143 } },"
             " ['Frost Armor'] = { top = 0, ids = { [0] = 168 } },"
             " ['Arcane Intellect'] = { top = 0, ids = { [0] = 1459 } },"
             " ['Conjure Water'] = { top = 0, ids = { [0] = 5504 } } } end end")(ns)
    lua.execute("combat = true")
    assert ns.FillOwn() == 0 and G.slots[1] is None, "not in a fight"
    lua.execute("combat = false")
    assert ns.FillOwn() == 3, "Fireball 1, Frost Armor, Conjure Water; Arcane Intellect's place is taken, so it waits"
    assert G.slots[1] == 133, "Fireball's lowest rank"
    assert G.slots[5] == 8936, "a taken slot is never overwritten"
    assert G.slots[6] == 168 and G.slots[9] == 5504
    assert G.WildringChar.blizzBar and G.WildringChar.blizzBar2, "both bars out"
    assert ns.FillOwn() == 0, "already there: nothing placed twice"
    # the arrange tray lists lower ranks on no bar too, after the top rank; /wildring ranks switches them off and on
    lua.eval("function(ns) ns.Book = function() return {"
             " ['Frostbolt'] = { top = 3, ids = { [1] = 116, [2] = 205, [3] = 837 } } } end end")(ns)
    t = [(e.name, e.rank) for e in ns.TrayContents()[0].values()]
    assert t == [("Frostbolt", None), ("Frostbolt", 2), ("Frostbolt", 1)], t
    G.SlashCmdList.WILDRING("ranks")
    t = [(e.name, e.rank) for e in ns.TrayContents()[0].values()]
    assert t == [("Frostbolt", None)] and G.WildringChar.trayRanks is False, t
    G.SlashCmdList.WILDRING("ranks")
    assert len(ns.TrayContents()[0]) == 3, "back on"
    ns.Book = real_book
    lua.execute("Reset()")
    print("bars 1 and 2 are yours: the ring's spells and keys move to bars 3 and 4 once; a druid keeps bar 1; "
          "/wildring fill puts a mage's utility set on them, empty slots only")


if __name__ == "__main__":
    main()
