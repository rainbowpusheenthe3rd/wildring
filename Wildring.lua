-- Wildring: your spells on one living ring round your character, in place of the default action bars (grown for
-- druids and priests; any class can wear it).
--
-- The idea (27 Nov 2026): keep the middle of the screen as a window onto the world and summon only what you need.
-- At rest the branch lies as two crescents at the screen's edges, in flower; when a fight starts it closes into one
-- wide bare ring round you. The spells you cast most sit level with your eyes and strongest; the rest are faint, and
-- the rarely used almost gone, until you mouse over. Long buffs are leaves on the branch (open, curling as they run
-- down, gold at the end; a bud scar where one is missing), short buffs that matter open as flowers by the spells,
-- and debuffs grow as thorns on the inner edge. Map, quests, bags, character, spellbook and the game menu come from
-- the moon at the top. /wildring switches between this and the default interface.
--
-- How (Forever's UI, wow-ui-source "forever" branch):
-- - Every key you've bound still presses Blizzard's own action buttons (ActionButtonDown -> TryUseActionButton
--   in Blizzard_ActionBar/Shared/ActionButton.lua checks no visibility), so their bars are only parked in a hidden
--   frame. The ring's buttons are secure proxies (type "click") that click those same buttons, so form paging and
--   every binding behave exactly as before.
-- - A secure state driver on [combat] places the ring's buttons in combat, when nothing else may move them; at
--   rest they glide back once you've been out of combat for a few calm seconds.
-- - Blizzard's action button acts on the release when it's clicked from code (ActionBarActionButtonMixin:
--   TriggerSecureClick, isSecureAction), so the proxies act on release too ("useOnKeyDown" false).
local _, ns = ...
local DIR = "Interface\\AddOns\\Wildring\\art\\"
local SOUND = "Interface\\AddOns\\Wildring\\sound\\"

-- Skins: a class's looks, each a folder of art/ that replaces some of the druid's files by name, with its own
-- leaf colours, branch strength and sounds. The priest's three (1 Dec 2026, Luke: "shadow is sensual ... black lace,
-- forbidden knowledge, twilight, voodoo, edge of madness; discipline is chastity, purity, punishment, minimalism,
-- transcendence and shielding; holy is white light searing, order over entropy"; silk, cotton, satin; black, grey,
-- white; floral lace, grey silhouette, embroidered rose, read in that order). tools/priest_art.py draws them.
-- A leaf's colours run from fresh (1) to spent (0); a priest's rose ends in crimson thread whatever its spec.
-- (the rims, glows and beads stay the druid's: they carry state, and read the same in every skin)
-- (not game_menu: every look keeps the druid's cog, 5 Dec: Luke, on a priest, "Does not show cog with bags": a look's
-- white sunburst at the cog's resting opacity was lost against the world, and didn't read as the menu)
local PRIEST_FILES = { "branch", "sprig_leaf", "moonflower", "leaf_open_w", "leaf_curl_w", "bud_scar" }
local SKINS = {
    -- band: how far inside the buttons' path the cloth runs, in shares of the screen's height (1 Dec, Luke's
    -- screenshot: "move the icons off it"): a button's radius plus the band's half-width plus a small gap
    shadow = { dir = "priest_shadow\\", label = "Shadow: black silk lace", branch = 2.5, ring = 430 / 1024, band = -0.05,
               lining = true,
               autumn = { { 1.00, { 0.78, 0.62, 1.00 } }, { 0.50, { 0.52, 0.30, 0.86 } }, { 0.15, { 0.62, 0.08, 0.30 } },
                          { 0.00, { 0.45, 0.02, 0.10 } } } },
    discipline = { dir = "priest_discipline\\", label = "Discipline: grey cotton", branch = 2.5, band = -0.04,
                   autumn = { { 1.00, { 0.96, 0.96, 0.98 } }, { 0.50, { 0.70, 0.71, 0.75 } }, { 0.15, { 0.66, 0.12, 0.16 } },
                              { 0.00, { 0.45, 0.04, 0.08 } } } },
    -- ring: its texture's ring is drawn smaller than the druid's (470), to leave the rays room (priest_art.py "ring")
    holy = { dir = "priest_holy\\", label = "Holy: white satin", branch = 2.5, ring = 400 / 1024, band = -0.046,
             autumn = { { 1.00, { 1.00, 1.00, 1.00 } }, { 0.50, { 1.00, 0.90, 0.62 } }, { 0.15, { 0.80, 0.14, 0.16 } },
                        { 0.00, { 0.50, 0.04, 0.08 } } } },
}
-- A test look, chosen only by hand (/wildring look corset; 2 Dec): Shadow's laced corset lace with its blacks
-- lifted, to compare in game. It wears Shadow's sounds (like) and rose colours; auto never picks it.
SKINS.corset = { dir = "priest_corset\\", label = "Shadow, test: laced black lace", branch = 2.5, ring = 430 / 1024,
                 band = -0.05, like = "shadow", lining = true, autumn = SKINS.shadow.autumn }
-- Blind tests of how a strip is shrunk onto the ring (2 Dec; /wildring look laceda | lacedb | pearla | pearlb): each
-- pair is the same design drawn twice, identical but for the shrink. Which is which is kept out of the game.
for _, ab in ipairs({ "a", "b" }) do
    SKINS["laced" .. ab] = { dir = "priest_laced" .. ab .. "\\", label = "Discipline, test " .. ab:upper() ..
        ": grey silk, laced tight", branch = 2.5, band = -0.04, like = "discipline", autumn = SKINS.discipline.autumn }
    SKINS["pearl" .. ab] = { dir = "priest_pearl" .. ab .. "\\", label = "Holy, test " .. ab:upper() ..
        ": ivory satin and pearls", branch = 2.5, ring = 400 / 1024, band = -0.046, like = "holy",
        autumn = SKINS.holy.autumn }
end
-- s.files: each file the look replaces, and the folder it comes from. A test look (like) draws only its own ribbon
-- (branch.tga) and takes the rest from the look it stands in for, so its folder holds one file, not a copy of each.
for name, s in pairs(SKINS) do
    s.name, s.files = name, {}
    if not s.like then
        for _, f in ipairs(PRIEST_FILES) do s.files[f] = s.dir end
        if s.lining then s.files.lining = s.dir end  -- lining.tga: a plain band under lace (WildringChar.lining)
    end
end
for _, s in pairs(SKINS) do
    if s.like then
        for f, dir in pairs(SKINS[s.like].files) do s.files[f] = dir end
        s.files.branch = s.dir
    end
end
-- An orc mage's looks (12 Dec 2026, Luke: "Wildring (orc mage)"), one a talent tree, agreed in chat: Fire is blackened
-- iron and leather stitched with embers, Frost frost-rimed wolf hide and bone, Arcane carved bone with violet
-- war-paint runes. tools/mage_art.py draws them; each wears the priest looks' files, from its own folder. autumn: a
-- buff's medallion from fresh to spent, ending in ash.
do  -- a block, so these names don't count towards the file's 200 locals
local MAGE_LOOKS = {
    fire = { label = "Fire: iron, leather and embers",
             autumn = { { 1.00, { 1.00, 0.72, 0.30 } }, { 0.50, { 0.95, 0.40, 0.10 } }, { 0.15, { 0.50, 0.16, 0.06 } },
                        { 0.00, { 0.30, 0.28, 0.27 } } } },
    frost = { label = "Frost: wolf hide, bone and rime",
              autumn = { { 1.00, { 0.92, 0.97, 1.00 } }, { 0.50, { 0.62, 0.80, 0.98 } }, { 0.15, { 0.36, 0.46, 0.60 } },
                         { 0.00, { 0.24, 0.27, 0.32 } } } },
    arcane = { label = "Arcane: bone and violet runes",
               autumn = { { 1.00, { 0.90, 0.78, 1.00 } }, { 0.50, { 0.66, 0.40, 0.96 } }, { 0.15, { 0.36, 0.16, 0.56 } },
                          { 0.00, { 0.22, 0.16, 0.28 } } } },
}
for name, l in pairs(MAGE_LOOKS) do
    SKINS[name] = { name = name, dir = "mage_" .. name .. "\\", label = l.label, branch = 2.5, ring = 430 / 1024, band = -0.05,
                    autumn = l.autumn, mage = true, files = {} }
    for _, f in ipairs(PRIEST_FILES) do SKINS[name].files[f] = SKINS[name].dir end
end
end
ns.SKINS = SKINS
local skin                    -- the skin in force, or nil for the druid's own art

--- A texture's path: the skin's own file if it has one, otherwise the druid's.
-- Args:
--   file: the texture's name in art/, without extension.
local function Art(file)
    if skin and skin.files[file] then return DIR .. skin.files[file] .. file end
    return DIR .. file
end
ns.Art = Art

-- the textures set once when they're made, and their files, so a new skin can dress them again
local skinned = setmetatable({}, { __mode = "k" })

--- Sets a texture that's made once to its file in the skin in force, and remembers it for the next skin.
-- Args:
--   x: the texture.
--   file: its name in art/.
local function Skin(x, file)
    skinned[x] = file
    x:SetTexture(Art(file))
end

--- Dresses the made-once textures in the skin in force; the living parts take it at their next update.
local function Redress()
    for x, file in pairs(skinned) do x:SetTexture(Art(file)) end
end

-- Blizzard's buttons the ring can carry, bar by bar; and the frames it parks while it's on.
-- Each bar's binding command (Bindings.xml in Blizzard_ActionBar), so a button can show the key that presses it.
local BARS = { { "ActionButton", 12, "ACTIONBUTTON" }, { "MultiBarBottomLeftButton", 12, "MULTIACTIONBAR1BUTTON" },
               { "MultiBarBottomRightButton", 12, "MULTIACTIONBAR2BUTTON" },
               { "MultiBarRightButton", 12, "MULTIACTIONBAR3BUTTON" }, { "MultiBarLeftButton", 12, "MULTIACTIONBAR4BUTTON" },
               { "MultiBar5Button", 12, "MULTIACTIONBAR5BUTTON" }, { "MultiBar6Button", 12, "MULTIACTIONBAR6BUTTON" },
               { "MultiBar7Button", 12, "MULTIACTIONBAR7BUTTON" } }
local PARK = { "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight",
               "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "MicroMenuContainer",
               "BagsBar", "PlayerFrame" }  -- the minimap: ns.Minimap; the buff and debuff frames: ns.AuraFrames
-- (your own frame: its portrait comes back as the head at the bottom of the ring, its numbers by the beads)
-- The XP and reputation bars stay, faint until the mouse is over them.
local XPBARS = { "StatusTrackingBarManager", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }
local XP_REST = 0.2
ns.FADED = { "StatusTrackingBarManager", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer",
             "MinimapCluster" }

-- Hover by dwelling (12 Dec, Luke: "WHILE THE MOUSE IS RESTING OVER THE ITEM it slowly brings it back to full
-- strength"). A faded part (the XP bars, the minimap, the pocket bar, the cog, the fan's moon) waits a moment under
-- the mouse, then climbs slowly to full; a mouse passing over barely stirs it. Away, it settles back. Parts that
-- open something on touch (the cog's tokens, the fan) are full while it's open. Seconds throughout.
ns.DWELL = {
    delay = 0.3, rise = 1.5, fall = 0.5,                    -- the wait under the mouse, the climb to full, the settle
    revealRise = 2, revealHold = 2, revealFall = 2,         -- the bellflower's glow-up of everything faded
    glintEvery = 60, glintTime = 1.2,                       -- the XP bar's glint: how often, how long it takes
    -- the bellflower's pollen, from login until you first point at it (13 Dec, Luke: "On login it should drop 50%
    -- pollen-fae-sparkle glitters until you do a hover"): a mote every glitterEvery seconds, each drifting down
    -- glitterDrop pixels over glitterLife seconds at up to glitterAlpha, at most glitterMax at once
    glitterEvery = 0.35, glitterLife = 2.4, glitterAlpha = 0.5, glitterDrop = 40, glitterMax = 8,
    barRest = 0.4,                                          -- Blizzard's bars 1 and 2 at rest, until set per character
}
ns.dwell = {}                       -- part -> { over = seconds under the mouse, k = 0 at rest .. 1 full }
ns.reveal = { k = 0 }               -- the glow-up: t counts through it while it plays, k how far up it is

--- Moves one part's dwell on by dt seconds.
-- @param key the part's name
-- @param over whether the mouse is on it
-- @param dt seconds since the last step
-- @param forced true while it's held full (its menu open): it's full, and settles from there
-- @return k, 0 at rest to 1 full
function ns.DwellStep(key, over, dt, forced)
    local st = ns.dwell[key]
    if not st then st = { over = 0, k = 0 } ns.dwell[key] = st end
    local D = ns.DWELL
    if forced then
        st.over, st.k = 0, 1
    elseif over then
        st.over = st.over + dt
        if st.over > D.delay then st.k = math.min(1, st.k + dt / D.rise) end
    else
        st.over = 0
        st.k = math.max(0, st.k - dt / D.fall)
    end
    return st.k
end

--- A part's opacity: its resting opacity raised by its dwell, or by the bellflower's glow-up if that's higher.
-- @param key the part's name
-- @param rest its opacity with the mouse away
function ns.DwellAlpha(key, rest)
    local st = ns.dwell[key]
    local k = math.max(st and st.k or 0, ns.reveal.k)
    if k >= 1 then return 1 end
    return rest + (1 - rest) * k
end

--- Moves the glow-up on by dt: up over revealRise, held for revealHold, down over revealFall.
function ns.RevealStep(dt)
    local r, D = ns.reveal, ns.DWELL
    if not r.t then r.k = 0 return end
    r.t = r.t + dt
    local t = r.t
    if t < D.revealRise then r.k = t / D.revealRise
    elseif t < D.revealRise + D.revealHold then r.k = 1
    elseif t < D.revealRise + D.revealHold + D.revealFall then
        r.k = 1 - (t - D.revealRise - D.revealHold) / D.revealFall
    else r.k, r.t = 0, nil end
end

--- A key as a short label: SHIFT-1 -> s1, CTRL-Q -> cQ, ALT-MOUSEWHEELUP -> aWu.
local function Short(key)
    if not key then return "" end
    key = key:gsub("SHIFT%-", "s"):gsub("CTRL%-", "c"):gsub("ALT%-", "a")
    key = key:gsub("MOUSEWHEELUP", "Wu"):gsub("MOUSEWHEELDOWN", "Wd"):gsub("BUTTON", "M")
    key = key:gsub("NUMPAD", "n"):gsub("SPACE", "Sp")
    return key
end
ns.Short = Short

-- Where the spells sit by rank: the two most cast level with your eyes, either side; then outward in pairs.
local ANGLES = { 180, 0 }
-- 22 places, 16 degrees apart: the caster's ring (28 Nov: 30 at 12 apart crowded the crescents; cat and bear
-- now have an inner ring of their own, INNER_ANGLES)
for _, d in ipairs({ 16, -16, 32, -32, 48, -48, 64, -64, 80, -80 }) do
    ANGLES[#ANGLES + 1] = 180 + d
    ANGLES[#ANGLES + 1] = (360 - d) % 360
end
ns.ANGLES = ANGLES
local MAX = #ANGLES
-- Cat and bear: their own inner ring, inside the health and power beads (at -0.08), 24 degrees apart because
-- it's smaller; their most-used abilities level with your eyes. The caster ring stays outside as ghosts.
-- (28 Nov: "caster as the default, and bear/cat forms need their own inner rings")
local INNER_DR = -0.135
local INNER_ANGLES = { 180, 0 }
for _, d in ipairs({ 24, -24, 48, -48, 72, -72 }) do
    INNER_ANGLES[#INNER_ANGLES + 1] = 180 + d
    INNER_ANGLES[#INNER_ANGLES + 1] = (360 - d) % 360
end
ns.INNER_ANGLES, ns.INNER_DR = INNER_ANGLES, INNER_DR
-- The inner ring splits by role (28 Nov: "defensive/speed on one side, damage on the other"): damage on the
-- left (Wrath's side), defence, control and speed on the right; each side's most used level with your eyes. A
-- side that's full spills onto the other. Spells not named here count as damage.
local INNER_LEFT = { 180, 156, 204, 132, 228, 108, 252 }
local INNER_RIGHT = { 0, 24, 336, 48, 312, 72, 288 }
local UTILITY = {
    ["Prowl"] = true, ["Dash"] = true, ["Pounce"] = true, ["Cower"] = true, ["Faerie Fire (Feral)"] = true,
    ["Demoralizing Roar"] = true, ["Bash"] = true, ["Growl"] = true, ["Enrage"] = true,
    ["Challenging Roar"] = true, ["Feral Charge"] = true, ["Frenzied Regeneration"] = true,
}
ns.UTILITY = UTILITY
-- The caster ring by meaning (29 Nov: "apply a similar sort of thinking to both the sides and the groups within
-- them", as the inner rings do). Each side has a job: the left is the fight, the right keeps you alive. Within a
-- side each group has a stretch of the ring: the main group at eye level and down, the next group below it, the
-- third above eye level; forms at the very bottom. Use orders the spells inside a group (most used nearest eye
-- level) and sets their brightness, so a spell's place stops shuffling as your habits change. A full stretch
-- spills onto the rest of its side, then the other side. Spells not named (racials, items) join the right's
-- utility stretch, after cleanse and protect; out-of-fight spells
-- (Fishing, Hearthstone...) sit faint at the bottom of the left. A class without a table keeps the use order.
local GROUPS = {
    DRUID = {
        { side = "L", at = "below", spells = { "Wrath", "Starfire", "Moonfire" } },                  -- direct damage
        { side = "L", at = "below", spells = { "Insect Swarm", "Hurricane" } },                     -- over time, area
        { side = "L", at = "above", spells = { "Entangling Roots", "Hibernate", "Faerie Fire", "Soothe Animal",
                                               "Nature's Grasp" } },                                 -- control
        { side = "R", at = "below", spells = { "Regrowth", "Healing Touch", "Swiftmend" } },        -- direct heals
        { side = "R", at = "below", spells = { "Rejuvenation", "Tranquility", "Lifebloom" } },       -- heals over time
        { side = "R", at = "above", spells = { "Remove Curse", "Cure Poison", "Abolish Poison", "Barkskin", "Innervate",
                                               "Thorns", "Mark of the Wild", "Gift of the Wild", "Rebirth",
                                               "Nature's Swiftness", "Omen of Clarity" } },          -- cleanse, protect
        { side = "R", at = "bottom", spells = { "Travel Form", "Aquatic Form", "Bear Form", "Dire Bear Form",
                                                "Cat Form", "Moonkin Form", "Dash", "Teleport: Moonglade",
                                                "Furbolg Form", "Shadowmeld" } },                     -- go
    },
    -- the priest's Classic spells by school (warcraft.wiki.gg, Priest abilities (Classic), read 1 Dec 2026) and
    -- its talents, sorted by the same jobs: the fight on the left, keeping people alive on the right
    PRIEST = {
        { side = "L", at = "below", spells = { "Smite", "Mind Blast", "Holy Fire", "Mana Burn", "Starshards" } },
        { side = "L", at = "below", spells = { "Shadow Word: Pain", "Mind Flay", "Devouring Plague", "Vampiric Embrace",
                                               "Hex of Weakness", "Holy Nova" } },
        { side = "L", at = "above", spells = { "Psychic Scream", "Silence", "Mind Control", "Shackle Undead",
                                               "Mind Soothe", "Feedback" } },
        { side = "R", at = "below", spells = { "Flash Heal", "Heal", "Greater Heal", "Lesser Heal", "Prayer of Healing",
                                               "Desperate Prayer" } },
        { side = "R", at = "below", spells = { "Power Word: Shield", "Renew", "Lightwell" } },
        { side = "R", at = "above", spells = { "Dispel Magic", "Cure Disease", "Abolish Disease", "Fade", "Fear Ward",
                                               "Inner Focus", "Power Infusion", "Power Word: Fortitude",
                                               "Prayer of Fortitude", "Inner Fire", "Divine Spirit", "Prayer of Spirit",
                                               "Shadow Protection", "Prayer of Shadow Protection", "Resurrection",
                                               "Elune's Grace", "Shadowguard", "Touch of Weakness" } },
        { side = "R", at = "bottom", spells = { "Shadowform", "Levitate", "Mind Vision", "Shadowmeld" } },
    },
}
ns.GROUPS = GROUPS
-- each side's stretches, nearest eye level first (180 is level on the left, 0 on the right; lower is further down)
local SIDE_SLOTS = {
    L = { below = { 180, 196, 212, 228, 244, 260 }, above = { 164, 148, 132, 116, 100 } },
    R = { below = { 0, 344, 328, 312, 296, 280 }, above = { 16, 32, 48, 64, 80 } },
}
ns.SIDE_SLOTS = SIDE_SLOTS

--- The caster ring's angles by group.
-- Args:
--   list: the ring's spells in rank order (most used first), each { name = , faint = }.
--   class: the class token ("DRUID").
-- Returns:
--   a list of angles in the same order, or nil for a class with no groups.
function ns.GroupAngles(list, class)
    local groups = GROUPS[class or ""]
    if not groups then return nil end
    local gi, specs = {}, {}
    for g, spec in ipairs(groups) do
        specs[g] = spec
        for _, n in ipairs(spec.spells) do gi[n] = g end
    end
    local OTHER, OUT = #groups + 1, #groups + 2
    specs[OTHER] = { side = "R", at = "above" }       -- racials, items: utility, after cleanse and protect
    specs[OUT] = { side = "L", at = "bottom" }
    local order = {}
    for i, x in ipairs(list) do order[i] = { i = i, g = x.faint and OUT or gi[x.name or ""] or OTHER } end
    table.sort(order, function(a, b)
        if a.g ~= b.g then return a.g < b.g end
        return a.i < b.i
    end)
    local used, out = {}, {}
    local function take(side, at)
        local s = SIDE_SLOTS[side]
        local seq = s[at]
        if at == "bottom" then
            seq = {}
            for k = #s.below, 1, -1 do seq[#seq + 1] = s.below[k] end
        end
        for _, a in ipairs(seq) do if not used[a] then return a end end
    end
    for _, o in ipairs(order) do
        local sp = specs[o.g]
        local other = sp.side == "L" and "R" or "L"
        local rest = sp.at == "above" and "below" or "above"
        local a = take(sp.side, sp.at) or take(sp.side, rest) or take(other, sp.at) or take(other, rest)
        if a then used[a] = true end
        out[o.i] = a
    end
    return out
end
-- Rank tiers: opacity in a fight, and size as a share of the screen's height.
local function Tier(rank) return rank <= 2 and 1 or rank <= 6 and 2 or rank <= 10 and 3 or 4 end
local OPACITY = { 0.8, 0.34, 0.2, 0.07 }
-- Nearly one size for all (28 Nov: the top two at twice the size of the rest made the ring lumpy and "less than
-- helpful"); brightness carries what matters, size only a small step for the top two.
local SIZE = { 0.058, 0.052, 0.05, 0.048 }
local REST = 0.55             -- at rest everything is a little fainter still
local CALM = 3                -- seconds out of combat before the ring opens again
local GLIDE = 0.4             -- seconds to close or open

-- The ring's shape, as shares of the screen's height: one ring in a fight, two crescents at rest.
-- In a fight the crescents only slide inward (Closing()); they keep their resting size (28 Nov: "the ring gets much
-- bigger in combat... I do just want the slide"). A saved WildringChar.fightR from before is ignored.
local R_REST, EDGE = 0.28, 0.04
local R_FIGHT = R_REST
-- The ring's height: its centre above (+) or below (-) the screen's, as a share of the height. A little below by
-- default (28 Nov: with the minimap on, it and Homeland's wreath sat over the top of the right crescent); the
-- bellflower's panel has a slider (WildringChar.lift).
local LIFT_DEFAULT = -0.06
-- Your unit (head, numbers, buffs) sits this far left of centre, as a share of the height (28 Nov: "inline and
-- not a million miles away from the healthbar"; in a fight the health beads are at about -0.27).
local UNIT_X = -0.20
ns.SHAPE = { fight = R_FIGHT, rest = R_REST, edge = EDGE }

local FLOWERS = { ["Clearcasting"] = { "flower_clearcasting", 188 }, ["Nature's Grace"] = { "flower_natures_grace", 352 },
                  ["Innervate"] = { "flower_innervate", 170 } }
-- Long buffs worth a leaf, and the spell that would give each (for the bud scar when you know it but lack it).
local LEAVES = { { "Mark of the Wild", 1126, 72, alt = "Gift of the Wild" }, { "Thorns", 467, 62 },
                 { "Omen of Clarity", 16864, 52 } }
local THORN = { Curse = "thorn_curse", Poison = "thorn_poison", Magic = "thorn_magic", Disease = "thorn_disease" }
local THORN_AT = { 262, 278, 246, 294, 230, 310 }
local GOLD_AT = 15            -- seconds left when a leaf turns gold
local POWER_RGB = { [0] = { 0.4, 0.55, 1.0 }, [1] = { 0.9, 0.3, 0.3 }, [3] = { 0.95, 0.85, 0.35 } }

ns.FLOWERS, ns.LEAVES, ns.THORN = FLOWERS, LEAVES, THORN
-- other classes' buffs, put in place of the druid's at login (ns.ApplyClass). The priest's long buffs are roses on
-- the branch and its short ones flowers by the spells (spell ids: warcraft.wiki.gg's Classic links, 1 Dec 2026).
local CLASS_AURAS = {
    -- 12 Dec 2026, from Wowhead's Forever spell pages: Arcane Intellect lasts an hour on Forever. A mage wears one
    -- armour at a time, so the three are one leaf (alts). The flowers are matched by name, Forever's own procs among
    -- them (Hot Streak, Fingers of Frost, Missile Barrage); a tree's flowers share a place, as one tree's come at once.
    MAGE = {
        flowers = { ["Clearcasting"] = { "flower_clearcasting", 188 }, ["Presence of Mind"] = { "flower_presence_of_mind", 170 },
                    ["Arcane Power"] = { "flower_arcane_power", 352 }, ["Missile Barrage"] = { "flower_missile_barrage", 206 },
                    ["Combustion"] = { "flower_combustion", 352 }, ["Hot Streak"] = { "flower_hot_streak", 170 },
                    ["Fingers of Frost"] = { "flower_fingers_of_frost", 206 }, ["Ice Block"] = { "flower_ice_block", 334 } },
        leaves = { { "Arcane Intellect", 1459, 72, alt = "Arcane Brilliance" },
                   { "Frost Armor", 168, 62, alts = { ["Ice Armor"] = true, ["Mage Armor"] = true } },
                   { "Dampen Magic", 604, 52, alts = { ["Amplify Magic"] = true } } },
    },
    PRIEST = {
        flowers = { ["Inner Focus"] = { "flower_inner_focus", 170 }, ["Spirit Tap"] = { "flower_spirit_tap", 188 },
                    ["Power Infusion"] = { "flower_power_infusion", 352 } },
        leaves = { { "Power Word: Fortitude", 1243, 72, alt = "Prayer of Fortitude" }, { "Inner Fire", 588, 62 },
                   { "Divine Spirit", 14752, 52, alt = "Prayer of Spirit" },
                   { "Shadow Protection", 976, 42, alt = "Prayer of Shadow Protection" } },
    },
}

--- Puts a class's buffs in place of the druid's, in the same tables, so everything that holds them sees the change.
-- Args:
--   class: the class token ("PRIEST"); a class without its own keeps the druid's.
function ns.ApplyClass(class)
    local c = CLASS_AURAS[class or ""]
    if not c then return end
    for k in pairs(FLOWERS) do FLOWERS[k] = nil end
    for k, v in pairs(c.flowers) do FLOWERS[k] = v end
    for i = #LEAVES, 1, -1 do LEAVES[i] = nil end
    for i, v in ipairs(c.leaves) do LEAVES[i] = v end
end

local char                    -- WildringChar: on/off and how often you cast each spell, by name
local function Lift() return (char and char.lift) or LIFT_DEFAULT end
local function RFight() return R_FIGHT end
-- How far the crescents close in a fight: 0 stays at the edges, 1 is the full circle. Half by default (28 Nov:
-- "move the ring in about half way; the circle is nice but too claustrophobic"); slider in the bellflower's panel.
local CLOSING_DEFAULT = 0.5
local function Closing() return (char and char.closing) or CLOSING_DEFAULT end
ns.Closing = Closing
-- How strongly the resting ring shows, one setting out of combat and one in combat (WildringChar.opRest and
-- .opFight, 10% to 100%; 28 Nov: Luke wanted fight and rest opacity "more clearly" controlled). 100% is the
-- moused-over look all the time; 50% is Wildring's own look for that state. The mouse always brings it to full.
local OP_DEFAULT, OP_MIN = 0.5, 0.1
--- The opacity setting for a state, 0.1 to 1.
-- Args:
--   state: "fight" or "rest".
local function OpSetting(state)
    local v = char and (state == "fight" and char.opFight or char.opRest)
    return v or OP_DEFAULT
end
ns.OpSetting = OpSetting
local opNow = 1               -- the opacity scale in force now (0.2 to 2): the two settings blended by the glide
--- Where your unit (head, numbers, buffs) sits: from the screen's centre, in shares of the height. Shift-drag
-- the head to move it (WildringChar.unitPos); by default just left of you at the ring's height.
function ns.UnitPos()
    local p = char and char.unitPos
    if p then return p[1], p[2] end
    return UNIT_X, Lift()
end
ns.RFight = RFight
local W, H = 1920, 1080
local t, goal = 0, 0          -- 0 at rest, 1 in a fight; where the ring is and where it's going
local hovering, bloomOpen = false, false
local proxies, entries = {}, {}

-------------------------------------------------------------------------------------------------- geometry
local function lerp(a, b, k) return a + (b - a) * k end

--- Where a point at `ang` degrees on the branch sits for blend k (0 rest, 1 fight), `dr` off the branch.
-- Args:
--   ang: Degrees round the ring, 0 to the right, counter-clockwise.
--   k: 0 at rest (two crescents at the edges), 1 in a fight (one ring round you).
--   dr: Offset from the branch in shares of the screen's height (+ outward).
-- Returns:
--   x, y offsets from the screen's centre, in UI units.
local function At(ang, k, dr)
    local a = ang % 360
    local left = a > 90 and a <= 270
    local rRest, rFight = R_REST * H, RFight() * H
    local cxRest = (W / 2 - EDGE * H - rRest) * (left and -1 or 1)
    local cx, r = lerp(cxRest, 0, k), lerp(rRest, rFight, k) + (dr or 0) * H
    local rad = math.rad(ang)
    return cx + r * math.cos(rad), Lift() * H + r * math.sin(rad)
end
ns.At = At

--------------------------------------------------------------------------------------------------- frames
local parked = CreateFrame("Frame")
parked:Hide()
local header = CreateFrame("Frame", "WildringHeader", UIParent, "SecureHandlerStateTemplate")
header:SetAllPoints()
-- the whole ring draws under the game's windows (quest text, gossip, bags, character): 28 Nov, the labels lay
-- over a quest's text
header:SetFrameStrata("LOW")
header:Hide()
local art = CreateFrame("Frame", nil, UIParent)            -- the branch and its living parts: never clickable
art:SetAllPoints()
art:SetFrameStrata("BACKGROUND")
art:EnableMouse(false)
art:Hide()

local function Tex(parent, file, layer)
    local x = parent:CreateTexture(nil, layer or "ARTWORK")
    Skin(x, file)
    return x
end

-- The branch: two halves of one circle, so at rest each half is a crescent at its own edge.
local halves = {}
for i, side in ipairs({ { 0, 0.5 }, { 0.5, 1 } }) do
    halves[i] = Tex(art, "branch", "BORDER")
    halves[i]:SetTexCoord(side[1], side[2], 0, 1)
end
-- The lining: a plain pale band under a lace look's cloth (skin.lining), so the lace's holes show lining, not grass
-- (2 Dec, Luke: the strips read pure because the lace sits on clean ground). Shown only for a lined skin.
local linings = {}
for i, side in ipairs({ { 0, 0.5 }, { 0.5, 1 } }) do
    linings[i] = Tex(art, "lining", "BACKGROUND")
    linings[i]:SetTexCoord(side[1], side[2], 0, 1)
    linings[i]:Hide()
end

-- How the lining shows (WildringChar.lining): "full", "blend" (half, the world shows through), "shift" (full at
-- rest, easing down as the ring closes for a fight so the world stays readable), or "off". Its share of the cloth's
-- own opacity.
local LINING_MODES = { "full", "blend", "shift", "off" }
local LINING_LABEL = { full = "Full", blend = "Blend", shift = "Fades in a fight", off = "Off" }
local function LiningShare(fight)
    local m = char and char.lining or "full"
    if m == "off" then return 0 end
    if m == "blend" then return 0.5 end
    if m == "shift" then return 1 - 0.75 * fight end
    return 1
end
ns.LiningShare = LiningShare
-- The branch's leaves and moonflowers: 48 beats round the whole branch, leaf and flower in turn, as they were baked
-- into the branch until 29 Nov. Each sits on its beat when that's clear, otherwise at the nearest clear spot, so none
-- covers an icon, a key circle or a rank label (29 Nov: Luke, "position the white flowers and leaves so they're fully
-- visible", and "I just wanted them positioned", not thinned out). The flowers open only out of combat.
local sprigs = {}
local BEATS = 48
local LEAF_SIZE, FLOWER_SIZE = 0.026, 0.024    -- as a share of the height: the size they were on the branch
local SPRIG_MIN = 0.6                          -- a crowded sprig may shrink to this share of its size, then it's left out
local SPRIG_GAP = 0.004                        -- the clear space a sprig keeps from icons, key circles and labels
local SIDE = 0.008                             -- a leaf's home is this far in or out of the branch, alternating
-- the moves a crowded sprig tries, nearest first: along the branch up to just over a beat, and in or out a little
local MOVES = {}
for da = -10, 10 do
    for _, dr in ipairs({ 0, -0.006, 0.006, -0.012, 0.012, -0.018, 0.018 }) do
        MOVES[#MOVES + 1] = { da = da, dr = dr, cost = math.abs(da) + math.abs(dr) * 250 }
    end
end
table.sort(MOVES, function(x, y) return x.cost < y.cost end)

local ART_RING = 470 / 1024    -- the branch's radius in its texture, as a share of the texture

-- Health (left, by your strongest spell) and power (right): beads just inside the branch.
local ARC_N = 20
local arcs = { health = { from = 214, to = 146, beads = {}, hollow = {} },
               power = { from = 326, to = 394, beads = {}, hollow = {} } }
for _, arc in pairs(arcs) do
    for i = 1, ARC_N do
        arc.beads[i] = Tex(art, "dot", "OVERLAY")          -- a twentieth you have
        arc.hollow[i] = Tex(art, "rim", "OVERLAY")         -- a twentieth still to come back
    end
    arc.text = art:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")       -- the share left, when not full
    -- the real numbers (1450 / 1500): beside your head, in the unit left of you (Place puts them there)
    arc.value = art:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    -- a 1 px black shadow, as the keys have, so the numbers read on any scene (29 Nov: Luke, low mana's numbers)
    for _, fs in ipairs({ arc.text, arc.value }) do
        fs:SetShadowColor(0, 0, 0, 1)
        fs:SetShadowOffset(1, -1)
    end
end
ns.arcs = arcs

-- Your health and mana reach addons sealed ("secret"): the game's own widgets can show them, addon arithmetic
-- can't touch them (Forever's API docs: UnitHealth SecretReturns; UnitPower SecretWhenUnitPowerRestricted; in game
-- 27 Nov the beads never moved). So each bead gets a step curve, and the game evaluates it on the sealed share:
-- UnitHealthPercent / UnitPowerPercent(..., curve) hands back the bead's opacity, which SetAlpha accepts sealed.
-- The addon never sees the number. Rebuilt when the opacity in force changes (a slider, or going into a fight).
local curves, curvesAt

-- Health by how much is left: red when nearly gone, amber, yellow, light green, dark green when full (28 Nov:
-- Luke). Mana is sky blue when full, turning violet then rose as it empties, every stop bright enough to read on
-- a dark scene (29 Nov: the deep blue it used to sink to was hardest to read when mana mattered most). Stops: share
-- left, colour.
local HEALTH_RAMP = {
    { 0.00, { 0.86, 0.14, 0.10 } },     -- red
    { 0.25, { 1.00, 0.55, 0.10 } },     -- amber
    { 0.50, { 1.00, 0.88, 0.20 } },     -- yellow
    { 0.75, { 0.55, 0.90, 0.35 } },     -- light green
    { 1.00, { 0.12, 0.58, 0.18 } },     -- dark green
}
local MANA_RAMP = {
    { 0.00, { 1.00, 0.45, 0.80 } },     -- rose
    { 0.30, { 0.82, 0.52, 1.00 } },     -- violet
    { 0.60, { 0.55, 0.65, 1.00 } },     -- periwinkle
    { 1.00, { 0.45, 0.78, 1.00 } },     -- sky blue
}
ns.HEALTH_RAMP, ns.MANA_RAMP = HEALTH_RAMP, MANA_RAMP

--- A ramp's colour at a share (plain numbers: a client without curves, and the tests).
local function RampAt(ramp, share)
    share = math.max(0, math.min(1, share))
    for i = 1, #ramp - 1 do
        local lo, hi = ramp[i], ramp[i + 1]
        if share <= hi[1] then
            local k = (share - lo[1]) / (hi[1] - lo[1])
            return { lo[2][1] + (hi[2][1] - lo[2][1]) * k, lo[2][2] + (hi[2][2] - lo[2][2]) * k,
                     lo[2][3] + (hi[2][3] - lo[2][3]) * k }
        end
    end
    return ramp[#ramp][2]
end
ns.RampAt = RampAt

local function Step(at, below, above)
    local c = C_CurveUtil.CreateCurve()
    c:SetType(Enum.LuaCurveType.Step)
    c:AddPoint(0, below)
    c:AddPoint(math.max(0, at - 0.0001), below)
    c:AddPoint(at, above)
    c:AddPoint(1, above)
    return c
end
local function Curves()
    local op = math.floor(opNow * 20 + 0.5) / 20          -- in steps of 5%, so a glide rebuilds them only a few times
    if curves and curvesAt == op then return curves end
    curves, curvesAt = { solid = {}, hollow = {} }, op
    for i = 1, ARC_N do
        local at = (i - 0.5) / ARC_N                       -- bead i is yours once you have most of its twentieth
        curves.solid[i] = Step(at, 0, math.min(1, 0.85 * op))
        curves.hollow[i] = Step(at, math.min(1, 0.6 * op), 0)
    end
    curves.text = Step(0.995, math.min(1, 0.9 * op), 0)    -- the number only when you're not full
    -- colour by how much is left, worked out by the game from the sealed share (a colour curve)
    if C_CurveUtil.CreateColorCurve and CreateColor then
        for key, ramp in pairs({ health = HEALTH_RAMP, mana = MANA_RAMP }) do
            local c = C_CurveUtil.CreateColorCurve()
            if c.SetType then c:SetType(Enum.LuaCurveType.Linear) end
            for _, p in ipairs(ramp) do c:AddPoint(p[1], CreateColor(p[2][1], p[2][2], p[2][3], 1)) end
            curves[key] = c
        end
    end
    return curves
end

-- Rage and energy: the lit beads glow dim until you have enough for your main spell in this form, then full
-- (28 Nov: "the user can clearly see when the main energy component for their next maul or rake is available").
-- The colour stays rage red or energy yellow; only the strength changes. In a fight the share is sealed, so each
-- bead's curve carries three levels (dark, dim, full) and the game picks one; the addon never sees the number.
local GATE_DIM = 0.35         -- a lit bead's strength while the main spell is out of reach, as a share of full
local gateCurves, gateAt = {}, nil

--- A step curve with up to three levels: 0 below `at`, `dim` from `at` to `thr`, `full` from `thr` on.
local function Step3(at, thr, dim, full)
    local c = C_CurveUtil.CreateCurve()
    c:SetType(Enum.LuaCurveType.Step)
    c:AddPoint(0, 0)
    c:AddPoint(math.max(0, at - 0.0001), 0)
    if at < thr then
        c:AddPoint(at, dim)
        c:AddPoint(math.max(at, thr - 0.0001), dim)
    end
    c:AddPoint(math.max(at, thr), full)
    c:AddPoint(1, full)
    return c
end

--- The solid beads' curves for a cost threshold (a share of the bar), cached by opacity and threshold.
function ns.GateCurves(thr)
    local op = math.floor(opNow * 20 + 0.5) / 20
    local key = math.floor(thr * 100 + 0.5)
    if gateAt ~= op then gateCurves, gateAt = {}, op end
    if gateCurves[key] then return gateCurves[key] end
    local full = math.min(1, 0.85 * op)
    local list = {}
    for i = 1, ARC_N do list[i] = Step3((i - 0.5) / ARC_N, key / 100, full * GATE_DIM, full) end
    gateCurves[key] = list
    return list
end

--- The power cost of your main spell in a form, as a share of the bar, or nil (caster form, mana, or unknown).
--- The main spell is the form's most-cast spell on the ring that costs this power. Read out of a fight (the cost
--- tables may be sealed in one) and kept per form, so a fight uses the last known cost.
ns.gate = {}
function ns.UpdateGate()
    local f = ns.form
    if (f ~= "bear" and f ~= "cat") or InCombatLockdown() then return end
    local kind = UnitPowerType("player")
    if kind ~= 1 and kind ~= 3 then return end
    local best, bestRank
    for _, b in ipairs(proxies) do
        local pl = b.places and b.places[f]
        if pl and not pl.extra and pl.name and (not bestRank or (pl.rank or 99) < bestRank) then
            local costs = C_Spell and C_Spell.GetSpellPowerCost and C_Spell.GetSpellPowerCost(pl.name)
            for _, c in ipairs(costs or {}) do
                local cost = c.cost or c.minCost
                if c.type == kind and cost and not (issecretvalue and issecretvalue(cost)) and cost > 0 then best, bestRank = { name = pl.name, cost = cost }, pl.rank or 99 end
            end
        end
    end
    if not best then ns.gate[f] = nil return end
    local max = UnitPowerMax("player", kind)
    if not max or (issecretvalue and issecretvalue(max)) or max <= 0 then max = 100 end
    best.share = math.min(1, best.cost / max)
    ns.gate[f] = best
end

--- The threshold in force now: a share of the bar, or nil.
function ns.GateShare(kind)
    if kind ~= 1 and kind ~= 3 then return nil end
    local g = ns.gate[ns.form]
    return g and g.share
end

--- Tooltips for the ring's spells and living parts open in one fixed reading spot, just above your head and
-- numbers, left of you at eye level (28 Nov: opened beside the button, they covered the hovered spell's lower
-- ranks, which fan out inward); never on the ring or its satellites.
function ns.TooltipAt(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    if ns.head and ns.head:IsShown() then
        GameTooltip:SetPoint("BOTTOMLEFT", ns.head, "TOPLEFT", 0, 10)
    else
        GameTooltip:SetPoint("BOTTOM", UIParent, "CENTER", -0.2 * UIParent:GetHeight(), 0.08 * UIParent:GetHeight())
    end
end

--- A living part under the mouse: its halo brightens and it grows a third; back again when the mouse leaves.
function ns.PartHover(f, on)
    if on and not f.aura then return end
    f.halo:SetAlpha(on and 0.95 or 0.35)
    if on then
        local w = f:GetWidth() or 0
        if w > 0 and not f.grown then f.grown = w f:SetSize(w * 1.3, w * 1.3) end
    elseif f.grown then
        f:SetSize(f.grown, f.grown)
        f.grown = nil
    end
end

-- A clickable living part (a leaf, flower or thorn) that shows its aura's tooltip.
local function Part(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetAllPoints()
    -- a faint silver halo says "mouse over me"; under the mouse it brightens and the part grows a third
    -- (28 Nov: "make it more obvious you can mouse over it")
    f.halo = f:CreateTexture(nil, "BACKGROUND")
    Skin(f.halo, "glow")
    f.halo:SetBlendMode("ADD")
    f.halo:SetVertexColor(0.85, 0.9, 1.0)
    f.halo:SetPoint("TOPLEFT", -6, 6)
    f.halo:SetPoint("BOTTOMRIGHT", 6, -6)
    f.halo:SetAlpha(0.35)
    if f.SetMouseMotionEnabled then f:SetMouseMotionEnabled(true) else f:EnableMouse(true) end
    f:SetScript("OnEnter", function(self)
        if not self.aura then return end
        ns.Hover()
        ns.TooltipAt(self)
        local id, filter = self.aura.auraInstanceID, self.harmful and "HARMFUL" or "HELPFUL"
        local fn = self.harmful and GameTooltip.SetUnitDebuffByAuraInstanceID or GameTooltip.SetUnitBuffByAuraInstanceID
        if fn and id then fn(GameTooltip, "player", id, filter)
        elseif self.index then GameTooltip:SetUnitAura("player", self.index, filter) end
        if self.cancel and self.cancel:IsShown() then GameTooltip:AddLine("Right-click to remove", 0.7, 0.7, 0.7) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() ns.Unhover() end)
    f:HookScript("OnEnter", function(self) ns.PartHover(self, true) end)   -- after SetScript, which drops hooks
    f:HookScript("OnLeave", function(self) ns.PartHover(self, false) end)
    f:Hide()
    return f
end

-- Removing a buff is protected, so a buff's part gets a secure twin over it that cancels it on a right-click.
-- The twin can only be set up, moved, shown or hidden out of combat; ns.SyncCancels does that.
local function Canceller(part)
    local c = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    c:SetFrameStrata("LOW")
    c:RegisterForClicks("RightButtonUp")
    c:SetAttribute("type2", "cancelaura")
    c:SetScript("OnEnter", function() part:GetScript("OnEnter")(part) ns.PartHover(part, true) end)
    c:SetScript("OnLeave", function() part:GetScript("OnLeave")(part) ns.PartHover(part, false) end)
    c:Hide()
    part.cancel = c
end
local living = CreateFrame("Frame", nil, UIParent)          -- leaves, flowers, thorns: hoverable, not secure
living:SetAllPoints()
living:SetFrameStrata("LOW")
living:Hide()
local leaves, flowers, thorns, extras = {}, {}, {}, {}
ns.keyf = CreateFrame("Frame", nil, UIParent)                -- the key labels
ns.keyf:SetAllPoints()
ns.keyf:SetFrameStrata("LOW")                               -- under the game's windows, like the ring
ns.keyf:SetFrameLevel((header:GetFrameLevel() or 1) + 30)   -- but over the ring's own buttons
ns.keyf:Hide()

----------------------------------------------------------------------------------------------- the spells
local function SpellName(id)
    if not id then return nil end
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    if GetSpellInfo then return (GetSpellInfo(id)) end
end

--- The spell an action slot casts, by name (a macro counts as the spell it casts).
--- What a macro on an action slot casts, read from its own text: the first option of its first /cast line, without
-- conditions or rank ("/cast [@mouseover] Regrowth(Rank 3)" -> "Regrowth", "3"). For macros the game can't name
-- (28 Nov: Moonwater's macros showed the red question mark and couldn't be ranked).
--- Every spell a macro's text casts, by name, in order: all options of its /cast lines, conditions and ranks
-- stripped ("/cast [swimming] Aquatic Form; Travel Form" -> Aquatic Form, Travel Form).
local function CastNames(body)
    local out = {}
    for line in (body or ""):gmatch("[^\n]+") do
        local rest = line:match("^%s*/cast%s+(.+)")
        if rest then
            for opt in rest:gmatch("[^;]+") do
                local name = opt:gsub("%b[]", ""):gsub("%(.-%)", ""):gsub("^%s+", ""):gsub("%s+$", "")
                if name ~= "" then out[#out + 1] = name end
            end
        end
    end
    return out
end
ns.CastNames = CastNames

--- Keys bound to hidden buttons that cast a spell (Moonwater's forms on the mouse wheel: "CLICK MoonwaterKeyN"),
-- as spell name -> key (28 Nov: Bear Form showed no key, because its key isn't on any action bar).
function ns.ClickKeys()
    local out = {}
    for i = 1, 12 do
        local btn = _G["MoonwaterKey" .. i]
        if btn and btn.GetAttribute then
            local key = GetBindingKey("CLICK MoonwaterKey" .. i .. ":LeftButton")
            if key then
                for _, name in ipairs(CastNames(btn:GetAttribute("macrotext"))) do
                    if not out[name] then out[name] = key end
                end
            end
        end
    end
    return out
end

local function MacroCast(action)
    local mname = GetActionText and GetActionText(action)
    local idx = mname and GetMacroIndexByName and GetMacroIndexByName(mname)
    local body = idx and idx > 0 and GetMacroBody and GetMacroBody(idx)
    if not body then return nil end
    for line in body:gmatch("[^\n]+") do
        local rest = line:match("^%s*/cast%s+(.+)") or line:match("^%s*/castsequence%s+(.+)")
        if rest then
            local first = rest:gsub("%b[]", ""):match("^%s*([^;,]+)")
            if first then
                local rank = first:match("%(%s*[Rr]ank%s*(%d+)%s*%)")
                first = first:gsub("%(.-%)", ""):gsub("^%s+", ""):gsub("%s+$", "")
                if first ~= "" then return first, rank end
            end
        end
    end
end
ns.MacroCast = MacroCast

local function ActionSpell(action)
    if not action then return nil end
    local kind, id = GetActionInfo(action)
    if kind == "spell" then return SpellName(id) end
    if kind == "macro" then
        local spell = GetMacroSpell and GetMacroSpell(id)
        return (spell and SpellName(spell)) or (MacroCast(action)) or SpellName(id)
    end
end
ns.ActionSpell = ActionSpell

--- The rank an action slot casts, as a number in text ("Rank 4" -> "4"); nil for a spell without ranks. In a
-- fight the game may seal spell IDs (Manabloom, 9 Nov): then nil, and the label keeps what it showed.
function ns.RankOf(action)
    local ok, r = pcall(function()
        local kind, id = GetActionInfo(action)
        if kind == "macro" then                          -- a rank macro says its rank in its own text
            local _, mr = MacroCast(action)
            if mr then return mr end
        end
        local spell = kind == "spell" and id or (kind == "macro" and GetMacroSpell and GetMacroSpell(id)) or nil
        local sub = spell and ((C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(spell))
            or (GetSpellSubtext and GetSpellSubtext(spell)))
        return sub and sub:match("(%d+)")
    end)
    return ok and r or nil
end

local OldHasAction = HasAction
local function Filled(action)
    if not action then return false end
    if C_ActionBar and C_ActionBar.HasAction then return C_ActionBar.HasAction(action) end
    return OldHasAction ~= nil and OldHasAction(action)
end

--- A frame reference a secure snippet can read (the global helper where the client has it).
local function Ref(frame, label, target)
    if SecureHandlerSetFrameRef then SecureHandlerSetFrameRef(frame, label, target)
    else frame:SetFrameRef(label, target) end
end

--- One proxy button: secure, clicking a Blizzard button. The button is one size (the largest tier) because the
-- game won't let a secure button be resized in a fight; what you see (icon, rim, cooldown, glow) sits on a face
-- inside it, sized for the spell's tier in the form you're in.
local function Proxy(i)
    local b = CreateFrame("Button", "WildringButton" .. i, header, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp")
    b:SetAttribute("type", "click")
    b:SetAttribute("useOnKeyDown", false)
    b.face = CreateFrame("Frame", nil, b)
    b.face:SetPoint("CENTER")
    b.icon = b.face:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)     -- crop the icon art's own dark border (28 Nov: a gap inside the rim)
    if b.face.CreateMaskTexture then
        local m = b.face:CreateMaskTexture()
        m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        m:SetAllPoints()
        b.icon:AddMaskTexture(m)
    end
    b.rim = b.face:CreateTexture(nil, "OVERLAY")
    Skin(b.rim, "rim")
    b.rim:SetPoint("TOPLEFT", 1, -1)              -- flush on the icon's edge, no gap between
    b.rim:SetPoint("BOTTOMRIGHT", -1, 1)
    b.glow = b.face:CreateTexture(nil, "OVERLAY", nil, 2)
    Skin(b.glow, "glow")
    b.glow:SetBlendMode("ADD")
    b.glow:SetPoint("TOPLEFT", -10, 10)
    b.glow:SetPoint("BOTTOMRIGHT", 10, -10)
    b.glow:Hide()
    -- The cooldown swipes sit on a plain frame laid over the face, not inside the secure button (28 Nov, the log:
    -- in a fight SetCooldown, protected and given sealed times from addon code, failed 15,365 times). Fed by a
    -- duration object (C_ActionBar.GetActionCooldownDuration), which carries the sealed times without us reading
    -- them. The same frame holds the yellow ring of the spell you last used.
    b.cdHost = CreateFrame("Frame", nil, ns.keyf)
    b.cdHost:SetAllPoints(b.face)
    b.cd = CreateFrame("Cooldown", nil, b.cdHost, "CooldownFrameTemplate")
    b.cd:SetAllPoints()
    b.press = b.cdHost:CreateTexture(nil, "OVERLAY", nil, 3)
    Skin(b.press, "rim")
    b.press:SetVertexColor(1.0, 0.82, 0.22)
    b.press:SetPoint("TOPLEFT", -3, 3)
    b.press:SetPoint("BOTTOMRIGHT", 3, -3)
    b.press:Hide()
    -- a warm glow behind the ring, flashing on each press then settling (28 Nov: the ring alone was too faint in
    -- a fight)
    b.pressGlow = b.cdHost:CreateTexture(nil, "OVERLAY", nil, 2)
    Skin(b.pressGlow, "glow")
    b.pressGlow:SetBlendMode("ADD")
    b.pressGlow:SetVertexColor(1.0, 0.78, 0.15)
    b.pressGlow:SetPoint("TOPLEFT", -12, 12)
    b.pressGlow:SetPoint("BOTTOMRIGHT", 12, -12)
    b.pressGlow:Hide()
    b.chargeCd = CreateFrame("Cooldown", nil, b.cdHost, "CooldownFrameTemplate")   -- charges, as Blizzard's buttons have
    b.chargeCd:SetAllPoints()
    if b.chargeCd.SetDrawSwipe then b.chargeCd:SetDrawSwipe(false) end
    if b.cd.SetUseCircularEdge then b.cd:SetUseCircularEdge(true) end
    if b.cd.SetSwipeTexture then b.cd:SetSwipeTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask") end
    b:SetScript("OnEnter", function(self)
        ns.hoverName = self.entry and self.entry.name           -- its lower ranks come out
        ns.Hover()
        ns.Refresh()
        ns.arrangeHover = self                                  -- arrange mode: a key pressed now binds to it
        local d = self.delegate
        if d and d.action then
            ns.TooltipAt(self)
            GameTooltip:SetAction(d.action)
            if ns.arranging and ns.ArrangeTip then ns.ArrangeTip(self) end
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        if ns.arrangeHover == self then ns.arrangeHover = nil end
        GameTooltip:Hide() ns.Unhover()
    end)
    b:SetScript("OnReceiveDrag", function(self) ns.Drop(self) end)     -- drop a spell on the ring
    -- arrange mode: drag one spell onto another to swap them; Mouse 3, 4 and 5 bind like keys
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self) if ns.arranging and ns.DragFrom then ns.DragFrom(self) end end)
    b:SetScript("OnDragStop", function() if ns.DragDone then ns.DragDone() end end)
    b:HookScript("OnMouseDown", function(self, button) if ns.arranging and ns.ArrangeMouse then ns.ArrangeMouse(self, button) end end)
    -- the key that presses it, just under its face; on a plain frame so it stays readable when the button is faint
    b.key = ns.keyf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    -- (28 Nov: the rank number at the corner read as a key, so the key sits on the circle's bottom edge and the
    -- rank is coloured gold, silver, bronze; both with a 1 px black shadow)
    b.key:SetPoint("CENTER", b.face, "BOTTOM", 0, 1)
    b.key:SetShadowColor(0, 0, 0, 1)
    b.key:SetShadowOffset(1, -1)
    b.key:SetFontObject("GameFontHighlight")
    -- the key's plate: a small dark disc with a silver rim, notched into the wreath at the bottom of every circle,
    -- so each button shows where its key is (28 Nov: "half don't look like they have keybinds")
    b.plate = ns.keyf:CreateTexture(nil, "ARTWORK")
    Skin(b.plate, "dot")
    b.plate:SetVertexColor(0.05, 0.05, 0.11)
    b.plate:SetPoint("CENTER", b.key, "CENTER", 0, 0)
    b.plateRim = ns.keyf:CreateTexture(nil, "ARTWORK", nil, 1)
    Skin(b.plateRim, "rim")
    b.plateRim:SetPoint("TOPLEFT", b.plate, "TOPLEFT", 0, 0)
    b.plateRim:SetPoint("BOTTOMRIGHT", b.plate, "BOTTOMRIGHT", 0, 0)
    -- its rank, small, at the face's upper right: a spell's lower ranks sit beside it as satellites, each numbered
    b.rankText = ns.keyf:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.rankText:SetPoint("CENTER", b.face, "TOPRIGHT", -2, -2)
    b.rankText:SetShadowColor(0, 0, 0, 1)
    b.rankText:SetShadowOffset(1, -1)
    b:HookScript("OnShow", function(self) self.key:Show() self.rankText:Show() end)
    -- the overlay isn't the button's child, so it goes with it by hand (28 Nov: a yellow ring stayed mid-screen)
    b:HookScript("OnHide", function(self)
        self.key:Hide() self.rankText:Hide() self.cdHost:Hide()
        if self.plate then self.plate:Hide() self.plateRim:Hide() end
    end)
    b:Hide()
    return b
end

-- Each form has its own ring (27 Nov: in cat form the caster spells kept the best places, greyed out, and Claw
-- and Rake sat where the caster ranking had put them). Moonwater pages the main bar with the form: cat 73-84,
-- prowl 85-96 (the same spells), bear 97-108, moonkin 109-120; the other bars don't page.
local FORM_OFFSET = { caster = 0, cat = 72, bear = 96, moonkin = 108 }
local FORM_OF_BONUS = { [0] = "caster", [1] = "cat", [2] = "cat", [3] = "bear", [4] = "moonkin" }
ns.FORM_OFFSET = FORM_OFFSET
local AWAY = 99999                                       -- where a button with no place in this form waits
local SIDE_IF_USED = { cat = true, bear = true }         -- forms whose side-bar spells must earn a place
-- a rank number's colour by its place among the spell's ranks on your bars: highest, next, the rest
local MEDAL = { gold = { 1.00, 0.82, 0.22 }, silver = { 0.86, 0.88, 0.94 }, bronze = { 0.80, 0.50, 0.26 } }
ns.MEDAL = MEDAL
-- The combat state driver: "rest" out of combat, else the form (bonus bar 1 cat, 2 prowl, 3 bear, 4 moonkin).
local COMBAT_STATES = "[nocombat] rest; [bonusbar:1] cat; [bonusbar:2] cat; [bonusbar:3] bear; [bonusbar:4] moonkin; caster"
ns.COMBAT_STATES = COMBAT_STATES

--- The form you're in, as the ring knows it.
function ns.Form()
    if UnitClass and select(2, UnitClass("player")) ~= "DRUID" then return "caster" end  -- (Shadowform keeps the caster's ring)
    return FORM_OF_BONUS[GetBonusBarOffset and GetBonusBarOffset() or 0] or "caster"
end

--- Casts of each spell in this form (the old single count is the caster's, from before forms were counted).
-- Spells for out of a fight: their casts don't count and they rank last, faint, so a fishing trip can't push Fishing
-- to eye level (28 Nov: "maybe not have fishing on the main caster bar ffs").
local OUT_OF_FIGHT = { ["Fishing"] = true, ["Find Herbs"] = true, ["Find Minerals"] = true, ["Hearthstone"] = true,
                  ["Cooking"] = true, ["First Aid"] = true, ["Basic Campfire"] = true }
ns.OUT_OF_FIGHT = OUT_OF_FIGHT

local function FormUses(form)
    char.formUses = char.formUses or {}
    if not char.formUses.caster then char.formUses.caster = char.uses end
    char.formUses[form] = char.formUses[form] or {}
    return char.formUses[form]
end
ns.FormUses = FormUses

--- For every form: ranks the filled slots by how often you cast their spell in that form, and gives each a place.
-- Runs out of combat only: it sets up secure buttons. Their places in every form go into attributes, so the
-- secure combat snippet can move them when you shift in a fight.
local function Layout()
    if InCombatLockdown() then return false end
    W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local dels, order = {}, 0
    for bi, bar in ipairs(BARS) do
        for n = 1, bar[2] do
            local d = _G[bar[1] .. n]
            if d and not ns.OwnBar(bi) then
                order = order + 1
                local slots = {}
                for f, off in pairs(FORM_OFFSET) do slots[f] = bi == 1 and (n + off) or d.action end
                dels[#dels + 1] = { delegate = d, command = bar[3] .. n, order = order, slots = slots, main = bi == 1 }
            end
        end
    end
    local placed = {}
    -- Places never move between forms (28 Nov: shifting out of bear to heal moved everything; Moonwater's "one
    -- hand shape for every form" puts Maul on Wrath's key): the caster ranking sets each button's place, and in
    -- another form a button keeps it, holding that form's spell. Only a button with no caster place takes the
    -- next free one. What changes per form is prominence: each form's own ranking sets the tiers, and caster
    -- spells on the side bars stay as ghosts in cat and bear, dim but readable, so you see what's ready to heal.
    local casterAng, taken = {}, {}
    for _, f in ipairs({ "caster", "cat", "bear", "moonkin" }) do
        local uses, found = FormUses(f), {}
        local free = {}
        for a in pairs(taken) do free[a] = true end      -- every caster place stays reserved in other forms
        for _, e in ipairs(dels) do
            local a = e.slots[f]
            if Filled(a) then
                local name = ActionSpell(a)
                local n = name and uses[name] or 0
                -- in cat and bear the side bars still hold caster spells: the ones you've cast in that form rank
                -- as usual; the rest still take a place, after everything else and faintest, so on hover you can
                -- see all that's bound (28 Nov: hiding them left bear with no way to see what was available)
                local faint = (SIDE_IF_USED[f] and not e.main and n == 0) or (name and OUT_OF_FIGHT[name]) or false
                found[#found + 1] = { e = e, name = name, uses = faint and -0.5 or n, order = e.order, faint = faint }
            end
        end
        -- one place per spell: the slot with its highest rank (28 Nov: Luke keeps rank 1 and 2 on 1 and 2 and the
        -- top rank on 3, so the first slot was the lowest rank); its other ranks become satellites
        local best = {}
        for _, x in ipairs(found) do
            x.rankNum = tonumber(ns.RankOf(x.e.slots[f]) or "") or 0
            local b = x.name and best[x.name]
            if x.name and (not b or x.rankNum > b.rankNum) then best[x.name] = x end
        end
        for _, x in ipairs(found) do
            if x.name and best[x.name] ~= x then x.uses, x.extra = -1, true end
        end
        table.sort(found, function(a, b)
            if a.uses ~= b.uses then return a.uses > b.uses end
            return a.order < b.order
        end)
        -- the spells on the ring, by rank; then each lower rank as a small satellite just outside its spell
        local rank, main, sats = 0, {}, {}
        local casterList = {}
        local inner, iL, iR = f == "cat" or f == "bear", 0, 0
        for _, x in ipairs(found) do
            if not x.extra and rank < MAX then
                rank = rank + 1
                local ang, dr, tier = nil, 0, x.faint and 4 or Tier(rank)
                if inner and x.e.main then               -- the form's own abilities: the inner ring, by role
                    local util = UTILITY[x.name] == true
                    if (util and iR >= #INNER_RIGHT) or (not util and iL >= #INNER_LEFT) then util = not util end
                    local n
                    if util then iR = iR + 1 n = iR else iL = iL + 1 n = iL end
                    ang = (util and INNER_RIGHT or INNER_LEFT)[n]
                    dr, tier = INNER_DR, Tier(2 * n - 1)  -- each side's top is a top-two spell
                else
                    ang = f ~= "caster" and casterAng[x.e] or nil
                    if ang == nil then                   -- the caster's own place, or the next free one
                        if f == "caster" then ang = ANGLES[rank]
                        else for _, a in ipairs(ANGLES) do if not free[a] then ang = a break end end end
                    end
                    if ang ~= nil then free[ang] = true end
                end
                if ang ~= nil then
                    if f == "caster" then casterAng[x.e], taken[ang] = ang, true end
                    placed[x.e] = placed[x.e] or {}
                    local pl = { rank = rank, tier = tier, ang = ang, dr = dr, name = x.name,
                                 command = x.e.command, ghost = x.faint, medal = "gold" }
                    placed[x.e][f] = pl
                    if x.name then main[x.name] = pl end
                    if f == "caster" then casterList[#casterList + 1] = { e = x.e, pl = pl, name = x.name, faint = x.faint } end
                end
            end
        end
        -- the caster ring by meaning: each spell's place from its group (ns.GroupAngles); the rank above still sets
        -- its tier. Other forms read these places through casterAng, so their ghosts sit where the caster's do.
        if f == "caster" then
            local angs = ns.GroupAngles(casterList, UnitClass and select(2, UnitClass("player")) or nil)
            if angs then
                wipe(taken)
                for k, c in ipairs(casterList) do
                    local a = angs[k]
                    if a then c.pl.ang, casterAng[c.e], taken[a] = a, a, true end
                end
            end
        end
        -- each spell's ranks as medals: its highest gold (the button on the ring), the next silver, the rest
        -- bronze (28 Nov: Luke's three keys per spell, top rank, rank 2, rank 1)
        local second = {}
        for _, x in ipairs(found) do
            if x.extra and x.name and (not second[x.name] or x.rankNum > second[x.name]) then second[x.name] = x.rankNum end
        end
        for _, x in ipairs(found) do
            local m = x.extra and main[x.name]
            if m then
                sats[x.name] = (sats[x.name] or 0) + 1
                local k = sats[x.name]
                -- in a short line inward from its spell, past the health and power beads (at -0.08), a button
                -- apart (28 Nov, 00:17: side by side they sat on the beads and on each other)
                placed[x.e] = placed[x.e] or {}
                placed[x.e][f] = { rank = m.rank, tier = 4, ang = m.ang, dr = (m.dr or 0) - 0.14 - 0.05 * (k - 1),
                                   extra = true, name = x.name, command = x.e.command,
                                   medal = x.rankNum == second[x.name] and "silver" or "bronze" }
            end
        end
    end
    wipe(entries)
    local i, big = 0, SIZE[1] * H
    for _, e in ipairs(dels) do
        if placed[e] then
            i = i + 1
            local b = proxies[i] or Proxy(i)
            proxies[i] = b
            b.delegate, b.places, b.command = e.delegate, placed[e], e.command
            b:SetAttribute("clickbutton", e.delegate)
            b:SetSize(big, big)
            for f in pairs(FORM_OFFSET) do
                local pl = b.places[f]
                local fx, fy = AWAY, AWAY
                if pl then fx, fy = At(pl.ang, Closing(), pl.dr) end
                b:SetAttribute("fx-" .. f, fx)
                b:SetAttribute("fy-" .. f, fy)
            end
            Ref(header, "b" .. i, b)
            b:Show()
            entries[#entries + 1] = b
        end
    end
    for j = i + 1, #proxies do proxies[j]:Hide() proxies[j].places, proxies[j].entry = nil, nil end
    header:SetAttribute("n", i)
    -- the caster spells on the main bar, echoed in their caster places while you're in bear or cat
    local echoList = {}
    for _, e in ipairs(dels) do
        local pc = e.main and placed[e] and placed[e].caster
        if pc and not pc.extra then
            echoList[#echoList + 1] = { slot = e.slots.caster, ang = pc.ang, tier = pc.tier, command = e.command }
        end
    end
    ns.BuildEchoes(echoList)
    pcall(ns.ShiftCasters)
    ns.ApplyForm()
    return true
end
ns.Layout = Layout

--- Points each button at its place in the form you're in: its tier, its face's size. A button with no place in
-- this form goes clear (it can't be hidden in a fight).
function ns.ApplyForm()
    local f = ns.Form()
    ns.form = f
    for _, b in ipairs(proxies) do
        if b.places then
            b.entry = b.places[f]
            local s = (b.entry and SIZE[b.entry.tier] or SIZE[4]) * H
            b.face:SetSize(s, s)
        end
    end
    if ns.PlaceEchoes then ns.PlaceEchoes(t) end
    pcall(ns.UpdateGate)
end

------------------------------------------------------------------------------------------------- the moon
-- The moonstone cog, off the ring near the minimap (29 Nov: Luke, "1 cog. Fades out until moused over. Then the
-- other icons, that orbit it."). Alone and faint at rest; under the mouse it comes up and its tokens open in an
-- orbit round it, shown and hidden by secure snippets so it works in a fight too; they close once the mouse has
-- left the cog and the orbit. A right-click opens the game menu. It keeps its old name, the moon, in the code.
local COG_REST = 0.2                  -- the cog's opacity with the mouse away
local moon = CreateFrame("Button", "WildringMoon", header, "SecureHandlerClickTemplate, SecureHandlerEnterLeaveTemplate")
moon:SetSize(0.05 * 1080, 0.05 * 1080)
moon.tex = Tex(moon, "game_menu")
moon.tex:SetAllPoints()
moon:RegisterForClicks("AnyUp")
-- the orbit's area: catches the mouse between tokens, so the orbit stays open while you move across it
-- a sibling of the cog drawn under it, so the open orbit never covers the cog (3 Dec: as its child it took the
-- mouse, and the cog couldn't be dragged)
local tokens = CreateFrame("Frame", "WildringTokens", header, "SecureHandlerEnterLeaveTemplate")
tokens:SetPoint("CENTER", moon, "CENTER")
tokens:SetFrameStrata(moon:GetFrameStrata() or "LOW")
moon:SetFrameLevel((header:GetFrameLevel() or 0) + 20)
tokens:SetFrameLevel((header:GetFrameLevel() or 0) + 2)
Ref(tokens, "cog", moon)
tokens:EnableMouse(true)
tokens:Hide()
Ref(moon, "tokens", tokens)
-- the outer ring (10 Dec: Luke, "might be better with an inner and out ring when you click it"): pointing at the cog
-- opens the everyday tokens, a click on it the rest round them. A child of the inner orbit, so it closes with it, but
-- drawn under it, so it never takes the mouse from the inner tokens.
local outer = CreateFrame("Frame", "WildringTokensOuter", tokens, "SecureHandlerEnterLeaveTemplate")
outer:SetPoint("CENTER", moon, "CENTER")
outer:SetFrameLevel((header:GetFrameLevel() or 0) + 1)
outer:EnableMouse(true)
outer:Hide()
Ref(moon, "outer", outer)
Ref(outer, "tokens", tokens)
ns.outerTokens = outer
moon:SetAttribute("_onenter", [[
    local f = self:GetFrameRef("tokens")
    if not f:IsShown() then
        self:GetFrameRef("outer"):Hide()
        f:Show()
    end
]])
-- closes unless the mouse is still over the cog or the orbit (moving onto a token leaves the frame under it)
local CLOSE = [[
    local m = owner or self
    local f = m:GetFrameRef("tokens")
    if not (m:IsUnderMouse(true) or f:IsUnderMouse(true)) then f:Hide() end
]]
moon:SetAttribute("_onleave", CLOSE)
Ref(tokens, "tokens", tokens)
tokens:SetAttribute("_onleave", CLOSE)
outer:SetAttribute("_onleave", CLOSE)
moon:SetAttribute("_onclick", [[
    if button ~= "LeftButton" then return end
    local f, o = self:GetFrameRef("tokens"), self:GetFrameRef("outer")
    if f:IsShown() and o:IsShown() then o:Hide() else f:Show() o:Show() end
]])
moon:HookScript("OnClick", function(_, button)
    if button == "RightButton" then Wildring_GameMenu() end
end)

--- The cog: full while its orbit is open; otherwise faint, rising while the mouse rests on it (ns.DwellStep).
function ns.CogAlpha()
    moon:SetAlpha(tokens:IsShown() and 1 or ns.DwellAlpha("cog", COG_REST))
end
moon:HookScript("OnEnter", function(self)
    ns.CogAlpha()
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText("Game menu")
    GameTooltip:AddLine("Click: the rest of the menu. Right-click: game menu", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Drag to move (/wildring cog home puts it back)", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
moon:HookScript("OnLeave", function() GameTooltip:Hide() ns.CogAlpha() end)
tokens:HookScript("OnShow", function() ns.CogAlpha() end)

-- Draggable (3 Dec: "make the cog draggable"): unlocked or with Shift (the moon's lock), out of combat. Its place is
-- saved as shares of the screen's height from the centre (WildringChar.cogPos); `/wildring cog home` puts it back
-- beside the minimap.
moon:SetMovable(true)
moon:SetClampedToScreen(true)
moon:RegisterForDrag("LeftButton")
moon:SetScript("OnDragStart", function(self)
    if InCombatLockdown() or (ns.FanLocked and ns.FanLocked() and not IsShiftKeyDown()) then return end
    self.dragging = true
    self:StartMoving()
end)
moon:SetScript("OnDragStop", function(self)
    if not self.dragging then return end
    self:StopMovingOrSizing()
    self.dragging = nil
    local cx, cy = self:GetCenter()
    local px, py = UIParent:GetCenter()
    if char and cx and px then char.cogPos = { (cx - px) / H, (cy - py) / H } end
    ns.Place(t)
end)
--- Puts the cog back beside the minimap.
function ns.CogHome()
    if InCombatLockdown() or not char then return false end
    char.cogPos = nil
    ns.Place(t)
    return true
end
tokens:HookScript("OnHide", function() ns.CogAlpha() end)

-- The bellflower beside the moon: the ring's own settings (opacity, the minimap). A nodding bell hanging off the
-- branch on a short stem, its mouth glowing a soft blue-green like foxfire (28 Nov: Luke, "a bellflower hanging off
-- the wreath glowing with bioluminescence"; it was a floating fae-light wisp). The texture's top centre is the
-- stem's end, pinned to the branch. Not secure: it only opens a panel, so it can move and glow in a fight too.
local bell = CreateFrame("Button", "WildringBell", UIParent)
bell:SetFrameStrata("MEDIUM")
bell.halo = Tex(bell, "bell_glow", "BACKGROUND")          -- the light, on the same canvas as the bell
bell.halo:SetAllPoints()
bell.halo:SetBlendMode("ADD")
bell.halo:SetVertexColor(0.45, 0.95, 0.85)
bell.tex = Tex(bell, "bellflower", "ARTWORK")
bell.tex:SetAllPoints()
bell:RegisterForClicks("AnyUp")
bell:SetScript("OnClick", function()
    ns.CycleBell("blue")
    ns.TogglePanel()
end)
bell:SetScript("OnEnter", function(self)
    ns.Hover()
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Bellflower")
    GameTooltip:AddLine("The ring's opacity in and out of combat, and the minimap", 1, 1, 1)
    GameTooltip:Show()
end)
bell:SetScript("OnLeave", function() GameTooltip:Hide() ns.Unhover() end)
bell:SetScript("OnUpdate", function(self, dt)                -- a slow glow, about seven seconds a breath
    self.phase = (self.phase or 0) + dt
    self.halo:SetAlpha(0.55 + 0.3 * math.sin(self.phase * 0.9))
end)
bell.motes = {}                                          -- the pollen that asks to be touched (ns.Pollen)
-- its own layer over the bell: as the bell's children the motes took the bell's resting faintness too (13 Dec, Luke:
-- "it doesn't do the sparkle"), so at rest they showed at a fraction of the half strength asked for
bell.pollen = CreateFrame("Frame", nil, UIParent)
bell.pollen:SetFrameStrata("HIGH")
bell.pollen:EnableMouse(false)
bell.pollen:SetAllPoints(bell)
-- The first touch each login glows everything faded up and back (12 Dec, Luke: "every minute do a little sparkle
-- that entices you to mouse over it and thereafter slowly glow up everything and do this once per login").
bell:HookScript("OnEnter", function()
    if ns.bellTouched then return end
    ns.bellTouched = true
    ns.reveal.t = 0
    for _, m in ipairs(bell.motes) do m.t = nil m:Hide() end
end)
bell:Hide()
ns.bell = bell
--- Where on the branch the bell's stem starts, in degrees, for blend k: 10 degrees right of the moon on its
-- crescent at rest, 10 left of it once the ring has closed (the moon sits at 88 and 90).
function ns.BellAng(k) return k > 0.5 and 100 or 78 end

-- The yellow bellflower, on the moon's other side (29 Nov: "a little bellflower other side with herbing/mining
-- that's clickable? Make this one yellow"): left-click Find Herbs, right-click Find Minerals. It glows while
-- either is on and is dim when both are off. The same bell, desaturated and tinted (a new image would need a client
-- restart). Not secure, like the blue one, so it moves with the ring in a fight; it switches tracking through
-- C_Minimap.SetTracking, which isn't protected, instead of casting the spells.
local gold = CreateFrame("Button", "WildringGoldBell", UIParent)
gold:SetFrameStrata("MEDIUM")
gold.halo = Tex(gold, "bell_glow", "BACKGROUND")
gold.halo:SetAllPoints()
gold.halo:SetBlendMode("ADD")
gold.halo:SetVertexColor(1, 0.82, 0.25)
gold.tex = Tex(gold, "bellflower", "ARTWORK")
gold.tex:SetAllPoints()
if gold.tex.SetDesaturated then gold.tex:SetDesaturated(true) end
gold.tex:SetVertexColor(1, 0.86, 0.35)
gold:RegisterForClicks("AnyUp")
local GATHER = { LeftButton = "Find Herbs", RightButton = "Find Minerals" }

--- The tracking entry with this name: its index and whether it's on, or nil when you don't know it.
function ns.Tracking(name)
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes) then return nil end
    for i = 1, C_Minimap.GetNumTrackingTypes() or 0 do
        local t = C_Minimap.GetTrackingInfo(i)
        if t and t.name == name then return i, t.active == true end
    end
    return nil
end

--- Herbs or minerals on or off; says so when you don't know it, or when the game refuses.
function ns.ToggleGather(name)
    local i, on = ns.Tracking(name)
    if not i then
        print(("|cff8fd18fWildring:|r you don't know %s yet."):format(name))
        return false
    end
    local ok = pcall(C_Minimap.SetTracking, i, not on)
    if not ok then print(("|cff8fd18fWildring:|r the game wouldn't switch %s; try its spell."):format(name)) end
    ns.UpdateGoldBell()
    return ok
end

function ns.UpdateGoldBell()
    local _, herbs = ns.Tracking("Find Herbs")
    local _, ore = ns.Tracking("Find Minerals")
    gold.lit = herbs or ore or false
    gold.herbs, gold.ore = herbs or false, ore or false
end
gold:SetScript("OnClick", function(_, button)
    ns.CycleBell("gold")
    ns.ToggleGather(GATHER[button] or GATHER.LeftButton)
end)

-- Each click also turns a bell to its next colour, remembered (29 Nov, relayed: "clicking the left bellflower
-- cycle between orange and yellow ... the right bellflower cycle between white and yellow"). At rest the golden
-- bell hangs left of the moon and the blue one right. Each colour: the petals' tint, then the glow's.
local BELL_COLOURS = {
    gold = { { { 1, 0.86, 0.35 }, { 1, 0.82, 0.25 } }, { { 1, 0.6, 0.2 }, { 1, 0.5, 0.15 } } },          -- yellow, orange
    blue = { { { 0.96, 0.96, 1 }, { 0.9, 0.92, 1 } }, { { 1, 0.86, 0.35 }, { 1, 0.82, 0.25 } } },         -- white, yellow
}
ns.BELL_COLOURS = BELL_COLOURS

--- Shows a bell in its remembered colour ("gold" or "blue").
function ns.PaintBell(which)
    local f = which == "gold" and gold or bell
    local n = char and char.bellColour and char.bellColour[which] or 1
    local c = BELL_COLOURS[which][n] or BELL_COLOURS[which][1]
    if f.tex.SetDesaturated then f.tex:SetDesaturated(true) end
    f.tex:SetVertexColor(c[1][1], c[1][2], c[1][3])
    f.halo:SetVertexColor(c[2][1], c[2][2], c[2][3])
end

--- The bell's next colour.
function ns.CycleBell(which)
    if not char then return end
    char.bellColour = char.bellColour or {}
    local n = (char.bellColour[which] or 1) % #BELL_COLOURS[which] + 1
    char.bellColour[which] = n
    ns.PaintBell(which)
end
gold:SetScript("OnEnter", function(self)
    ns.Hover()
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Golden bellflower")
    GameTooltip:AddLine(("Left-click: Find Herbs (%s)"):format(gold.herbs and "on" or "off"), 1, 1, 1)
    GameTooltip:AddLine(("Right-click: Find Minerals (%s)"):format(gold.ore and "on" or "off"), 1, 1, 1)
    GameTooltip:Show()
end)
gold:SetScript("OnLeave", function() GameTooltip:Hide() ns.Unhover() end)
gold:SetScript("OnUpdate", function(self, dt)                -- breathes when tracking, a faint ember when not
    self.phase = (self.phase or 0) + dt
    self.halo:SetAlpha(self.lit and (0.55 + 0.3 * math.sin(self.phase * 0.9)) or 0.12)
end)
gold:SetScript("OnEvent", function() ns.UpdateGoldBell() end)
pcall(gold.RegisterEvent, gold, "MINIMAP_UPDATE_TRACKING")
gold:Hide()
ns.goldBell = gold
--- The golden bell's place: the blue bell's mirror across the moon.
function ns.GoldBellAng(k) return k > 0.5 and 80 or 98 end

-- Your head: the portrait from your own frame (which is parked), round, with your level, at the bottom inside the
-- ring (28 Nov: "keep the doll head somewhere"). Mouse over it for your tooltip.
-- A secure unit button for "player" (28 Nov: "clicking the doll head should target self"): left-click targets you,
-- right-click opens your unit menu, and while the mouse is over it, [@mouseover] macros (a mouseover Regrowth) land
-- on you, as on any unit frame. Being secure, it is sized, placed, shown and dragged only out of a fight.
local head = CreateFrame("Button", "WildringHead", UIParent, "SecureUnitButtonTemplate")
head:SetFrameStrata("LOW")
head:SetAttribute("unit", "player")
head:SetAttribute("type1", "target")
head:SetAttribute("type2", "togglemenu")
head:RegisterForClicks("AnyUp")
head.portrait = head:CreateTexture(nil, "ARTWORK")
head.portrait:SetAllPoints()
if head.CreateMaskTexture then
    local m = head:CreateMaskTexture()
    m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints()
    head.portrait:AddMaskTexture(m)
end
head.rim = Tex(head, "rim", "OVERLAY")
head.rim:SetAllPoints()
head.level = head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
head.level:SetPoint("CENTER", head, "BOTTOMRIGHT", -4, 4)

-- Incoming heals, as the default player frame shows them (29 Nov: "bring back the different-colour estimated
-- amount"): a slim health bar under your numbers, your own heals on the way in pale green after it, others' in
-- teal. The beads can't carry it: the amounts come sealed in a fight (UnitGetIncomingHeals: SecretReturns), and
-- addon code may not add sealed numbers. A status bar takes them as they are (SetValue, SetMinMaxValues:
-- SecretArguments AllowedWhenTainted, Forever's API docs), so each bar is anchored to the end of the one before
-- (as Blizzard's UnitFrameHealPredictionBars_Update does) and the game does the adding. Heals past full are clipped.
local WHITE = "Interface\\Buttons\\WHITE8X8"
local function Bar(parent, r, g, b, a)
    local s = CreateFrame("StatusBar", nil, parent)
    s:SetStatusBarTexture(WHITE)
    s:SetStatusBarColor(r, g, b, a or 1)
    s:SetMinMaxValues(0, 1)
    s:SetValue(0)
    return s
end
local healBar = Bar(head, 0.35, 0.75, 0.3)
if healBar.SetClipsChildren then healBar:SetClipsChildren(true) end
healBar.bg = healBar:CreateTexture(nil, "BACKGROUND")
healBar.bg:SetAllPoints()
healBar.bg:SetColorTexture(0, 0, 0, 0.45)
healBar.mine = Bar(healBar, 0.65, 1, 0.55, 0.9)
healBar.others = Bar(healBar, 0.3, 0.85, 0.75, 0.8)
ns.healBar = healBar
local healCalc = CreateUnitHealPredictionCalculator and CreateUnitHealPredictionCalculator() or nil

--- Your health and the heals on their way to you: values handed to the bars untouched.
function ns.UpdateHealBar()
    local ok, err = pcall(function()
        local max = UnitHealthMax("player")
        local w, h = healBar:GetWidth(), healBar:GetHeight()
        healBar:SetMinMaxValues(0, max)
        healBar:SetValue(UnitHealth("player"))
        local mine, others = 0, 0
        if healCalc and UnitGetDetailedHealPrediction then
            UnitGetDetailedHealPrediction("player", "player", healCalc)
            local _, fromMe, fromOthers = healCalc:GetIncomingHeals()
            mine, others = fromMe, fromOthers
        elseif UnitGetIncomingHeals then
            mine = UnitGetIncomingHeals("player", "player") or 0      -- others' would need a sealed subtraction
        end
        local after = healBar:GetStatusBarTexture()
        for _, part in ipairs({ { healBar.mine, mine }, { healBar.others, others } }) do
            local s = part[1]
            s:ClearAllPoints()
            s:SetPoint("TOPLEFT", after, "TOPRIGHT", 0, 0)
            s:SetSize(w, h)
            s:SetMinMaxValues(0, max)
            s:SetValue(part[2])
            after = s:GetStatusBarTexture()
        end
    end)
    if not ok and char and char.diag then char.diag.healBarError = tostring(err) end
    healBar.ok = ok
end

-- Mana, the same way (29 Nov: "can we get the mana bar too?"), under the health bar and in every form, so in cat
-- and bear you still see what's left to heal with. While you cast, what the spell will cost shows as a paler
-- stretch at the end of the bar, as the default player frame's mana cost prediction does: a reverse-filled bar
-- anchored to the end of your mana, holding the cost.
local manaBar = Bar(head, 0.25, 0.5, 1)
if manaBar.SetClipsChildren then manaBar:SetClipsChildren(true) end
manaBar.bg = manaBar:CreateTexture(nil, "BACKGROUND")
manaBar.bg:SetAllPoints()
manaBar.bg:SetColorTexture(0, 0, 0, 0.45)
manaBar.cost = Bar(manaBar, 0.75, 0.88, 1, 0.9)
if manaBar.cost.SetReverseFill then manaBar.cost:SetReverseFill(true) end
ns.manaBar = manaBar
local MANA = (Enum and Enum.PowerType and Enum.PowerType.Mana) or 0

--- A spell's mana cost, or 0.
function ns.ManaCost(spellID)
    local ok, costs = pcall(C_Spell.GetSpellPowerCost, spellID)
    if not ok or type(costs) ~= "table" then return 0 end
    for _, c in ipairs(costs) do
        if c.type == MANA then return c.cost or 0 end
    end
    return 0
end

--- Your mana and, while casting, the cost of the cast: values handed to the bars untouched.
function ns.UpdateManaBar()
    local ok, err = pcall(function()
        local max = UnitPowerMax("player", MANA)
        manaBar:SetMinMaxValues(0, max)
        manaBar:SetValue(UnitPower("player", MANA))
        local c = manaBar.cost
        c:ClearAllPoints()
        c:SetPoint("TOPRIGHT", manaBar:GetStatusBarTexture(), "TOPRIGHT", 0, 0)
        c:SetSize(manaBar:GetWidth(), manaBar:GetHeight())
        c:SetMinMaxValues(0, max)
        c:SetValue(ns.castCost or 0)
    end)
    if not ok and char and char.diag then char.diag.manaBarError = tostring(err) end
    manaBar.ok = ok
end
local castEvents = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
                     "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED" }) do
    pcall(castEvents.RegisterEvent, castEvents, e)
end
castEvents:SetScript("OnEvent", function(_, e, unit, _, spellID)
    if unit ~= "player" then return end
    ns.castCost = e == "UNIT_SPELLCAST_START" and ns.ManaCost(spellID) or nil
    ns.UpdateManaBar()
end)
ns.castEvents = castEvents
if head.SetMouseMotionEnabled then head:SetMouseMotionEnabled(true) else head:EnableMouse(true) end
head:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetUnit("player")
    GameTooltip:AddLine("Click: target yourself. Right-click: your menu", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Shift-drag to move (your numbers and buffs come too)", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
head:SetScript("OnLeave", function() GameTooltip:Hide() end)
-- Shift-drag to move your unit; the numbers follow at once, your buffs when you let go (out of combat: the buff
-- frame can't move in a fight)
head:SetMovable(true)
head:EnableMouse(true)
head:RegisterForDrag("LeftButton")
head:SetScript("OnDragStart", function(self)
    if not IsShiftKeyDown() or InCombatLockdown() then return end
    self.dragging = true
    self:StartMoving()
end)
head:SetScript("OnDragStop", function(self)
    if not self.dragging then return end
    self:StopMovingOrSizing()
    self.dragging = nil
    local cx, cy = self:GetCenter()
    local px, py = UIParent:GetCenter()
    char.unitPos = { (cx - px) / H, (cy - py) / H }
    ns.Place(t)
    ns.AuraFrames(true)
end)
head:Hide()
ns.head = head

--- Draws your portrait and level into the head.
function ns.UpdateHead()
    if SetPortraitTexture then SetPortraitTexture(head.portrait, "player") end
    head.level:SetText(UnitLevel("player") or "")
end

-- Each token clicks Blizzard's own button where there is one (they work while parked), or runs a line. Those with the
-- sixth field set sit on the outer ring. The ones with a
-- fifth field show only where it says so (10 Dec: Luke, "add any default UI functions not in the cog to the cog e.g.
-- the finder"): "menu" when the game has put the button on its own menu bar (MicroMenuMixin:AddButton gives it a
-- layoutIndex; which ones it adds depends on the game's rules), "keyring" when it has a key ring.
local TOKENS = {
    { "map", "Map", nil, "/run ToggleWorldMap()" },
    { "quests", "Quests", nil, "/run Wildring_Quests()" },
    { "bags", "Bags", "MainMenuBarBackpackButton", "/run ToggleAllBags()" },
    { "keyring", "Key ring", "KeyRingButton", nil, "keyring", true },
    { "character", "Character", "CharacterMicroButton", "/run ToggleCharacter('PaperDollFrame')" },
    { "spellbook", "Spellbook", "SpellbookMicroButton", nil },
    { "talents", "Talents", "TalentMicroButton", "/run if ToggleTalentFrame then ToggleTalentFrame() end" },
    { "professions", "Professions", "ProfessionMicroButton", "/run if ToggleProfessionsBook then ToggleProfessionsBook() end" },
    -- Blizzard's first action bar out beside the ring, or away again (12 Dec: "not obvious where to click")
    { "actionbar", "Blizzard's action bars: none, the first, the first two", nil, "/wildring bars" },
    { "legacy", "Legacy", "LegacyMicroButton", nil, "menu", true },
    { "finder", "Group finder", "LFDMicroButton", nil, "menu" },
    { "guild", "Guild", "GuildMicroButton", nil, "menu", true },
    { "friends", "Friends", nil, "/run ToggleFriendsFrame()", nil, true },
    { "collections", "Collections", "CollectionsMicroButton", nil, "menu", true },
    { "journal", "Adventure guide", "EJMicroButton", nil, "menu", true },
    { "housing", "Housing", "HousingMicroButton", nil, "menu", true },
    { "shop", "Shop", "StoreMicroButton", nil, "menu", true },
}
ns.TOKENS = TOKENS

--- Opens or closes the game menu, as Blizzard's micro button does. The token can't click that button: its OnClick
--- acts only "if self:IsMouseOver()" (Blizzard_MicroMenu, MainMenuBarMicroButtons.lua), and it is parked off screen.
function Wildring_GameMenu()
    if GameMenuFrame:IsShown() then
        PlaySound(SOUNDKIT.IG_MAINMENU_QUIT)
        HideUIPanel(GameMenuFrame)
    elseif not (AreAllPanelsDisallowed and AreAllPanelsDisallowed()) then
        if SettingsPanel and SettingsPanel:IsShown() then SettingsPanel:Close() end
        CloseMenus()
        CloseAllWindows()
        PlaySound(SOUNDKIT.IG_MAINMENU_OPEN)
        ShowUIPanel(GameMenuFrame)
    end
end
local tokenButtons = {}
for i, tk in ipairs(TOKENS) do
    local b = CreateFrame("Button", "WildringToken" .. i, tk[6] and outer or tokens, "SecureActionButtonTemplate")
    if tk[6] then b:SetFrameLevel((header:GetFrameLevel() or 0) + 3) end
    b:SetSize(0.05 * 1080, 0.05 * 1080)
    b:RegisterForClicks("AnyUp")
    b:SetAttribute("useOnKeyDown", false)
    b.tex = Tex(b, tk[1])
    b.tex:SetAllPoints()
    b.label = tk[2]
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText(self.label)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- after a token is used, or the mouse leaves it for somewhere off the orbit, the orbit closes (securely, so it
    -- works in a fight)
    SecureHandlerWrapScript(b, "OnClick", tokens, "", [[ owner:Hide() ]])
    SecureHandlerWrapScript(b, "OnLeave", tokens, "", [[
        if not (owner:IsUnderMouse(true) or owner:GetFrameRef("cog"):IsUnderMouse(true)) then owner:Hide() end
    ]])
    tokenButtons[i] = b
end

local ORBIT_R, ORBIT_TOKEN = 0.06, 0.034       -- the tokens' orbit round the cog and their size, shares of the height
local ORBIT_STEP = 1.2                         -- the least gap between tokens' centres, in token sizes: more tokens, wider orbit

--- Whether this game has what a token opens.
local function HasToken(tk)
    if not tk[5] then return true end
    local f = _G[tk[3]]
    if not f then return false end
    if tk[5] == "keyring" then
        return (C_ActionBar and C_ActionBar.ShouldShowKeyring and C_ActionBar.ShouldShowKeyring()) and true or false
    end
    return f.layoutIndex ~= nil
end

--- Where the cog sits: in the open sky beside the minimap, on the side facing the screen's centre, low enough that
-- its whole orbit stays on screen and clear of the minimap's top bar. Placed on Luke's 29 Nov 15:09 screen so the
-- open orbit touches nothing: not the wreath, Wayfinder's panel, the coordinates or the ring (the two tries before,
-- under the minimap and in a row on the top edge, overlapped). It follows the minimap (Edit Mode moves it), even
-- while the minimap is parked; the top-left corner if the game can't say.
-- Returns:
--   x, y offsets from the screen's centre, in UI units.
function ns.HubPos()
    local mx, my
    pcall(function()
        local x, y = Minimap:GetCenter()
        local s = Minimap:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if x and y then mx, my = x * s, y * s end
    end)
    if not mx then mx, my = 0.14 * H, UIParent:GetHeight() - 0.14 * H end
    local dir = mx < UIParent:GetWidth() / 2 and 1 or -1
    local x = mx + dir * 0.38 * H
    local y = UIParent:GetHeight() - ((ns.orbitR or ORBIT_R) + 0.028) * H
    return x - UIParent:GetWidth() / 2, y - UIParent:GetHeight() / 2
end

--- Points each token at its button or its line (out of combat), and sets them in a row beside the cog.
local function SetupTokens()
    -- the inner ring's tokens, then the outer's; each ring wide enough that none of its tokens touch
    local rings, radius = { {}, {} }, {}
    for i, b in ipairs(tokenButtons) do
        local has = HasToken(TOKENS[i])
        b:SetShown(has)
        local ring = rings[TOKENS[i][6] and 2 or 1]
        if has then ring[#ring + 1] = i end
    end
    for k, ring in ipairs(rings) do
        local least = k == 1 and ORBIT_R or radius[1] + ORBIT_STEP * ORBIT_TOKEN
        radius[k] = math.max(least, #ring > 1 and ORBIT_STEP * ORBIT_TOKEN / (2 * math.sin(math.pi / #ring)) or 0)
    end
    ns.orbitR = radius[2]                          -- the whole menu's reach, for where the cog sits
    for k, shown in ipairs(rings) do
        local r = radius[k] * H
        for n, i in ipairs(shown) do
            local b, tk = tokenButtons[i], TOKENS[i]
            local target = tk[3] and _G[tk[3]]
            if target then
                b:SetAttribute("type", "click")
                b:SetAttribute("clickbutton", target)
            else
                b:SetAttribute("type", "macro")
                b:SetAttribute("macrotext", tk[4] or "")
            end
            local a = math.rad(90 - (n - 1) * 360 / #shown)   -- round the cog, the map at the top
            b:SetSize(ORBIT_TOKEN * H, ORBIT_TOKEN * H)
            b:ClearAllPoints()
            b:SetPoint("CENTER", moon, "CENTER", r * math.cos(a), r * math.sin(a))
        end
        local area = k == 1 and tokens or outer
        area:SetSize(2 * (r + ORBIT_TOKEN * H / 2), 2 * (r + ORBIT_TOKEN * H / 2))
    end
    moon:SetSize(0.04 * H, 0.04 * H)
end
ns.SetupTokens = SetupTokens

------------------------------------------------------------------------------------------- the moon's fan
do -- in a block of its own: the main chunk is near Lua's 200-local limit
-- The spells you want now and then, a hover away (3 Dec: Luke, "a moon icon and hovering over it give the spells
-- and hovering over those gives the semantically related one ... easy to get to the spells and their different
-- ranks and related ones but also keep it minimalist"). One faint moon at the bottom centre. Hover it: one button
-- per family fans out above it. Hover a family: its members on a wider arc. Hover a member: its lower ranks in a
-- line beyond it. Click anything to cast it; the fan closes, as it does once the mouse is off every open level.
-- All shown and hidden by secure snippets, so it works in a fight (Rebirth). Built out of combat from what you
-- know; a family you know nothing of is left out.
local HEARTH = 6948                                      -- the Hearthstone item
local FAMILIES = {
    DRUID = {
        { "Teleport: Moonglade", "Hearthstone" },                                   -- far travel
        { "Travel Form", "Aquatic Form", "Dash" },                                  -- getting about
        { "Rebirth" },                                                              -- bringing back
        { "Mark of the Wild", "Gift of the Wild", "Thorns", "Omen of Clarity" },    -- buffs
        { "Remove Curse", "Cure Poison", "Abolish Poison" },                        -- cleansing
    },
    PRIEST = {
        { "Resurrection" },
        { "Power Word: Fortitude", "Prayer of Fortitude", "Divine Spirit", "Prayer of Spirit",
          "Shadow Protection", "Prayer of Shadow Protection" },
        { "Inner Fire", "Fear Ward", "Elune's Grace", "Shadowguard", "Touch of Weakness" },
        { "Levitate", "Mind Vision" },
        { "Dispel Magic", "Cure Disease", "Abolish Disease" },
        { "Hearthstone" },
    },
    OTHER = { { "Hearthstone" } },
}
ns.FAMILIES = FAMILIES
-- radii and steps as shares of the screen's height: families at r1, members at r2, ranks step3 apart beyond them
local FAN = { r1 = 0.075, r2 = 0.125, step2 = 0.042, step3 = 0.03, size1 = 0.036, size2 = 0.034, size3 = 0.026 }
ns.FAN = FAN
local FAN_REST, POCKET_REST = 0.2, 0.1                 -- default opacities with the mouse away (the panel sets them)
--- The moon's opacity with the mouse away (WildringChar.fanAlpha).
function ns.FanRest() return char and char.fanAlpha or FAN_REST end
--- The pocket bar's opacity with the mouse away (WildringChar.pocketAlpha).
function ns.PocketRest() return char and char.pocketAlpha or POCKET_REST end
--- Locked: the fan's and the pocket's icons stay put unless you hold Shift (as the game's own bars).
function ns.FanLocked() return char and char.fanLocked == true end

local fanMoon = CreateFrame("Button", "WildringFanMoon", header, "SecureHandlerClickTemplate, SecureHandlerEnterLeaveTemplate")
fanMoon:SetFrameStrata("MEDIUM")
fanMoon.tex = Tex(fanMoon, "moon")
fanMoon.tex:SetAllPoints()
fanMoon:SetAlpha(FAN_REST)
fanMoon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
-- the families' disc round the moon: catches the mouse between them while the fan is open
-- A sibling of the moon, drawn under it (3 Dec: as the moon's child its disc lay over the moon and took the mouse,
-- so the moon couldn't be dragged)
local fan = CreateFrame("Frame", "WildringFan", header, "SecureHandlerEnterLeaveTemplate")
fan:SetFrameStrata("MEDIUM")
fan:SetPoint("CENTER", fanMoon, "CENTER")
fanMoon:SetFrameLevel((header:GetFrameLevel() or 0) + 20)    -- over the fan and everything in it
fan:SetFrameLevel((header:GetFrameLevel() or 0) + 2)
fan:EnableMouse(true)
fan:Hide()
-- closes the fan and every open level unless the mouse is on the moon, the families' disc or an open level
local FAN_CLOSE = [[
    local f = self:GetFrameRef("fan")
    local over = f:GetFrameRef("moon"):IsUnderMouse() or f:IsUnderMouse()
    local n = f:GetAttribute("ng") or 0
    for j = 1, n do
        local g = f:GetFrameRef("g" .. j)
        if g and g:IsVisible() and g:IsUnderMouse() then over = true end
    end
    if not over then
        for j = 1, n do
            local g = f:GetFrameRef("g" .. j)
            if g then g:Hide() end
        end
        f:Hide()
    end
]]
local FAN_SHUT = [[
    local f = self:GetFrameRef("fan")
    for j = 1, f:GetAttribute("ng") or 0 do
        local g = f:GetFrameRef("g" .. j)
        if g then g:Hide() end
    end
    f:Hide()
]]
Ref(fanMoon, "fan", fan)
Ref(fan, "fan", fan)
Ref(fan, "moon", fanMoon)
fanMoon:SetAttribute("_onenter", [[ self:GetFrameRef("fan"):Show() ]])
fanMoon:SetAttribute("_onleave", FAN_CLOSE)
fan:SetAttribute("_onleave", FAN_CLOSE)
fan:HookScript("OnShow", function() fanMoon:SetAlpha(1) end)
fan:HookScript("OnHide", function() ns.FanAlpha() end)
fanMoon:HookScript("OnEnter", function(self)
    self:SetAlpha(1)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Now and then")
    GameTooltip:AddLine("Hover a spell for its kin, and those for their ranks", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Click: close the fan (click again to open it)", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Drag a spell to the ring or the pocket bar beside me", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Drag me to move me (/wildring moon home puts me back)", 0.7, 0.7, 0.7)
    GameTooltip:AddLine(("Right-click: %s"):format(ns.FanLocked() and "unlock (locked: Shift-drag still works)"
        or "lock the icons"), 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
fanMoon:HookScript("OnLeave", function(self)
    GameTooltip:Hide()
    ns.FanAlpha()
end)
-- a left-click shuts the open fan, and another opens it again (12 Dec: Luke, "moon should shut down on repeat
-- clicks"); secure, so it works in a fight. Right-click locks, as before (hooked: the template owns OnClick).
fanMoon:SetAttribute("_onclick", [[
    if button ~= "LeftButton" then return end
    local f = self:GetFrameRef("fan")
    if f:IsShown() then
        for j = 1, f:GetAttribute("ng") or 0 do
            local g = f:GetFrameRef("g" .. j)
            if g then g:Hide() end
        end
        f:Hide()
    else
        f:Show()
    end
]])
fanMoon:HookScript("OnClick", function(_, button) if button == "RightButton" then ns.ToggleLock() end end)

-- Moveable (3 Dec: "Make it moveable"): drag the moon, unlocked or with Shift, out of combat; the fan and the
-- pocket bar come with it. Its place is saved as shares of the screen's height from the centre (WildringChar.fanPos).
local FAN_HOME = { 0, -0.43 }
--- The moon's place: x, y as shares of the screen's height from its centre.
function ns.FanPos()
    local p = char and char.fanPos
    return (p and p[1]) or FAN_HOME[1], (p and p[2]) or FAN_HOME[2]
end
fanMoon:SetMovable(true)
fanMoon:SetClampedToScreen(true)
fanMoon:RegisterForDrag("LeftButton")
fanMoon:SetScript("OnDragStart", function(self)
    if InCombatLockdown() or (ns.FanLocked() and not IsShiftKeyDown()) then return end
    self.dragging = true
    self:StartMoving()
end)
fanMoon:SetScript("OnDragStop", function(self)
    if not self.dragging then return end
    self:StopMovingOrSizing()
    self.dragging = nil
    local cx, cy = self:GetCenter()
    local px, py = UIParent:GetCenter()
    if char and cx and px then char.fanPos = { (cx - px) / H, (cy - py) / H } end
    ns.SetupFan()                                        -- re-anchored, and the fan faces the screen's middle
    ns.SetupPocket()
end)

--- Puts the moon back at the bottom centre.
function ns.FanHome()
    if InCombatLockdown() or not char then return false end
    char.fanPos = nil
    ns.SetupFan()
    ns.SetupPocket()
    return true
end

--- Locks or unlocks the fan's and the pocket's icons, and says which.
function ns.ToggleLock()
    if not char then return end
    char.fanLocked = not ns.FanLocked() or nil
    print(("|cffa8d39fWildring|r: the moon and pocket are %s"):format(ns.FanLocked()
        and "locked (Shift-drag still moves an icon)" or "unlocked: drag their icons"))
end

--- Puts a spell (by spell ID, any rank) on the cursor.
local function PickSpell(id) if C_Spell and C_Spell.PickupSpell then C_Spell.PickupSpell(id) else PickupSpell(id) end end
local function PickItem(id) if C_Item and C_Item.PickupItem then C_Item.PickupItem(id) else PickupItem(id) end end
ns.PickSpell, ns.PickItem = PickSpell, PickItem

--- A fan icon dragged off: its spell, at the rank it shows, or the Hearthstone onto the cursor. The fan keeps it.
-- Out of combat, and while unlocked or with Shift held. A lower rank is remembered, so the ring keeps that rank
-- when it's dropped there instead of raising it to your best.
function ns.FanPickup(b)
    if InCombatLockdown() or (ns.FanLocked() and not IsShiftKeyDown()) then return false end
    if b.item then PickItem(b.item) ns.fanPick = nil return true end
    if not b.spellID then return false end
    PickSpell(b.spellID)
    ns.fanPick = { id = b.spellID, lower = b.cast ~= b.label }
    return true
end
ns.fanMoon, ns.fan = fanMoon, fan

local fanButtons, fanGroups = {}, {}
--- One hover level (a family's members, or a member's ranks): a frame over just the area its buttons cover, with
-- the button that opens it, so moving between them keeps it open. Hidden until that button is hovered.
local function FanGroup(i)
    local g = fanGroups[i]
    if not g then
        g = CreateFrame("Frame", "WildringFanGroup" .. i, fan, "SecureHandlerEnterLeaveTemplate")
        g:EnableMouse(true)
        Ref(g, "fan", fan)
        g:SetAttribute("_onleave", FAN_CLOSE)
        Ref(fan, "g" .. i, g)
        fanGroups[i] = g
    end
    g:Hide()
    return g
end

--- A casting button of the fan.
local function FanButton(i)
    local b = fanButtons[i]
    if b then return b end
    b = CreateFrame("Button", "WildringFanButton" .. i, fan, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp")
    b:SetAttribute("useOnKeyDown", false)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.rank = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.rank:SetPoint("BOTTOMRIGHT", 2, -2)
    Ref(b, "fan", fan)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.item and GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.item)
        elseif self.spellID and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(self.spellID)
        else GameTooltip:SetText(self.label or "") end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self) ns.FanPickup(self) end)
    -- hovering shows this button's own level (its kin or its ranks) and hides its siblings' levels
    SecureHandlerWrapScript(b, "OnEnter", fan, [[
        for j = 1, self:GetAttribute("nsib") or 0 do
            local s = self:GetFrameRef("sib" .. j)
            if s then s:Hide() end
        end
        if self:GetAttribute("haskids") then self:GetFrameRef("kids"):Show() end
    ]])
    SecureHandlerWrapScript(b, "OnClick", fan, "", FAN_SHUT)
    SecureHandlerWrapScript(b, "OnLeave", fan, "", FAN_CLOSE)
    fanButtons[i] = b
    return b
end

local function SpellIcon(id)
    if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
    if GetSpellTexture then return GetSpellTexture(id) end
end

--- What you can cast of a name: { name =, ranks = { highest first: { r =, id = } } }, { name =, item = } for the
-- Hearthstone, or nil when you know none of it.
local function Known(name, book)
    if name == "Hearthstone" then
        local n = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(HEARTH))
            or (GetItemCount and GetItemCount(HEARTH)) or 0
        return n > 0 and { name = name, item = HEARTH } or nil
    end
    local b = book[name]
    if not b then return nil end
    local ranks = {}
    for r, id in pairs(b.ids) do ranks[#ranks + 1] = { r = r, id = id } end
    table.sort(ranks, function(a, c) return a.r > c.r end)
    return { name = name, ranks = ranks }
end
ns.FanKnown = Known

--- The fan's families for your class, kept to what you know.
-- Args:
--   book: ns.Book()'s spellbook.
-- Returns:
--   a list of families, each a list of Known entries, the family's first known spell first.
function ns.FanFamilies(book)
    local class = UnitClass and select(2, UnitClass("player"))
    local out = {}
    for _, fam in ipairs(FAMILIES[class or ""] or FAMILIES.OTHER) do
        local kin = {}
        for _, n in ipairs(fam) do
            local k = Known(n, book)
            if k then kin[#kin + 1] = k end
        end
        if #kin > 0 then out[#out + 1] = kin end
    end
    return out
end

--- Points a button at one rank of a spell (or the Hearthstone), sized and placed at (x, y) off the moon.
local function Aim(b, k, rk, size, x, y, parent)
    b:SetParent(parent)
    b:SetFrameLevel((parent:GetFrameLevel() or 0) + 5)       -- over the level frames that share its area
    b:SetSize(size * H, size * H)
    b:ClearAllPoints()
    b:SetPoint("CENTER", fanMoon, "CENTER", x, y)
    b.label, b.item, b.spellID, b.cast = k.name, nil, nil, nil
    if k.item then
        b:SetAttribute("type", "item")
        b:SetAttribute("item", "item:" .. k.item)
        b.item = k.item
        b.icon:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(k.item))
            or (GetItemIcon and GetItemIcon(k.item)) or 134414)
        b.rank:SetText("")
    else
        -- the top rank by bare name (the game casts your best); a lower one by its rank
        b.cast = (rk == k.ranks[1] or rk.r == 0) and k.name or ("%s(Rank %d)"):format(k.name, rk.r)
        b:SetAttribute("type", "spell")
        b:SetAttribute("spell", b.cast)
        b.spellID = rk.id
        b.icon:SetTexture(SpellIcon(rk.id) or 134400)
        b.rank:SetText(rk.r > 0 and #k.ranks > 1 and ("R" .. rk.r) or "")
    end
    b:SetAttribute("haskids", nil)
    b:SetAttribute("nsib", 0)
    b.x, b.y, b.size = x, y, size * H
    b:Show()
end

--- Sets a level's frame over the buttons it holds and the one that opens it (a box round their centres, padded
-- by half a button), so the mouse can cross the gaps between them.
local function Cover(g, list)
    local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
    for _, b in ipairs(list) do
        local s = b.size / 2
        x0, y0 = math.min(x0, b.x - s), math.min(y0, b.y - s)
        x1, y1 = math.max(x1, b.x + s), math.max(y1, b.y + s)
    end
    g:ClearAllPoints()
    g:SetPoint("BOTTOMLEFT", fanMoon, "CENTER", x0, y0)
    g:SetPoint("TOPRIGHT", fanMoon, "CENTER", x1, y1)
    g.box = { x0, y0, x1, y1 }
end
ns.FanCover = Cover

local function Opens(b, g)
    Ref(b, "kids", g)
    b:SetAttribute("haskids", true)
end

local function Sibs(b, groups)
    for j, g in ipairs(groups) do Ref(b, "sib" .. j, g) end
    b:SetAttribute("nsib", #groups)
end

--- Builds the fan from what you know (out of combat only): families on an arc over the moon, each family's members
-- on a wider arc centred over it, each member's lower ranks in a line beyond it.
-- Returns:
--   true once built, false in a fight (it waits for the next call).
function ns.SetupFan()
    if InCombatLockdown() then return false end
    fanMoon:SetSize(0.04 * H, 0.04 * H)
    fanMoon:ClearAllPoints()
    local px, py = ns.FanPos()
    fanMoon:SetPoint("CENTER", header, "CENTER", px * H, py * H)
    local down = py > 0                                  -- in the top half the fan opens downward
    for _, b in ipairs(fanButtons) do b:Hide() end
    for _, g in ipairs(fanGroups) do g:Hide() end
    local fams = ns.FanFamilies(ns.Book())
    -- off unless asked for (14 Dec, Luke: "We can remove the now and then moon with this actionbar update": the
    -- occasional spells live on your own bars 1 and 2 now); /wildring fan brings it back
    fanMoon:SetShown(#fams > 0 and char and char.fan == true)
    if not fanMoon:IsShown() then fan:Hide() end
    local nb, ng = 0, 0
    local function Next() nb = nb + 1 return FanButton(nb) end
    local function Group() ng = ng + 1 return FanGroup(ng) end
    local n = #fams
    local heads, kinGroups = {}, {}
    ns.fanTree = {}
    for i, kin in ipairs(fams) do
        local a = n == 1 and 90 or 160 - (i - 1) * 140 / (n - 1)
        if down then a = -a end
        local rad = math.rad(a)
        local head = Next()
        Aim(head, kin[1], kin[1].ranks and kin[1].ranks[1], FAN.size1, FAN.r1 * H * math.cos(rad),
            FAN.r1 * H * math.sin(rad), fan)
        heads[i] = head
        -- the family: every member (the head too) at its best rank, on the wider arc
        local kg = Group()
        kg:SetFrameLevel((fan:GetFrameLevel() or 0) + 1)
        kinGroups[i] = kg
        Opens(head, kg)
        local span = FAN.step2 / FAN.r2                      -- radians between members
        local members, rankGroups = {}, {}
        local node = { head = head, group = kg, members = {} }
        ns.fanTree[i] = node
        for j, k in ipairs(kin) do
            local ma = rad - (j - (#kin + 1) / 2) * span     -- first member on the left
            local m = Next()
            Aim(m, k, k.ranks and k.ranks[1], FAN.size2, FAN.r2 * H * math.cos(ma), FAN.r2 * H * math.sin(ma), kg)
            members[j] = m
            local mnode = { button = m, ranks = {} }
            node.members[j] = mnode
            -- its lower ranks, outward in a line; their level sits inside the family's, so it closes with it
            if k.ranks and #k.ranks > 1 then
                local rg = Group()
                rg:SetParent(kg)
                rg:SetFrameLevel((kg:GetFrameLevel() or 0) + 1)
                rankGroups[#rankGroups + 1] = rg
                Opens(m, rg)
                local line = { m }
                for q = 2, #k.ranks do
                    local rr = FAN.r2 * H + (q - 1) * FAN.step3 * H + (FAN.size2 - FAN.size3) / 2 * H
                    local rb = Next()
                    Aim(rb, k, k.ranks[q], FAN.size3, rr * math.cos(ma), rr * math.sin(ma), rg)
                    line[#line + 1] = rb
                    mnode.ranks[#mnode.ranks + 1] = rb
                end
                Cover(rg, line)
                mnode.group = rg
            end
        end
        for _, m in ipairs(members) do Sibs(m, rankGroups) end
        local all = { head }
        for _, m in ipairs(members) do all[#all + 1] = m end
        Cover(kg, all)
    end
    for _, h in ipairs(heads) do Sibs(h, kinGroups) end
    fan:SetAttribute("ng", ng)
    local r = (FAN.r1 + FAN.size1) * H
    fan:SetSize(2 * r, 2 * r)
    ns.fanCount = nb
    return true
end

-- The pocket bar (3 Dec: Luke, "a third small bar the user drags stuff to they want that by default fades to very
-- low opacity unless specifically set by user"): eight slots in a row right of the moon, yours to fill by dragging
-- a spell, item or macro onto one, from the fan, the spellbook or your bags. Filled slots rest at 10% (the panel
-- sets it) and come up full under the mouse; empty ones show only while you hold something to drop or hover the
-- bar unlocked. Dropping on a full slot swaps: the old one comes onto the cursor. Kept per character
-- (WildringChar.pocket). Changes out of combat only; casting works in a fight.
local POCKET_N, POCKET_SIZE, POCKET_STEP = 8, 0.032, 0.038
ns.POCKET_N = POCKET_N
local pocket, pocketHover = {}, false

--- What the cursor holds, as a pocket entry ({ kind =, id =, name =, rank = }), or nil.
function ns.CursorEntry()
    local info = { GetCursorInfo() }
    if info[1] == "spell" then
        local id, name
        for _, i in ipairs({ 4, 3, 2 }) do
            local v = info[i]
            if type(v) == "number" and SpellName(v) then id, name = v, SpellName(v) break end
        end
        if not name then return nil end
        local b = ns.Book()[name]
        local rank
        if b and b.top and b.ids[b.top] ~= id then
            for r, x in pairs(b.ids) do if x == id and r > 0 then rank = r end end
        end
        return { kind = "spell", id = id, name = name, rank = rank }
    elseif info[1] == "item" and type(info[2]) == "number" then
        return { kind = "item", id = info[2] }
    elseif info[1] == "macro" and info[2] then
        local name = GetMacroInfo and GetMacroInfo(info[2])
        return name and { kind = "macro", name = name } or nil
    end
end

--- Puts a pocket entry back on the cursor.
local function PickEntry(p)
    if p.kind == "spell" then PickSpell(p.id)
    elseif p.kind == "item" then PickItem(p.id)
    elseif p.kind == "macro" and PickupMacro then PickupMacro(p.name) end
end

for i = 1, POCKET_N do
    local b = CreateFrame("Button", "WildringPocket" .. i, header, "SecureActionButtonTemplate")
    b:SetFrameStrata("MEDIUM")
    b:RegisterForClicks("AnyUp")
    b:RegisterForDrag("LeftButton")
    b:SetAttribute("useOnKeyDown", false)
    b.slot = b:CreateTexture(nil, "BACKGROUND")
    b.slot:SetAllPoints()
    b.slot:SetColorTexture(0.84, 0.87, 0.94, 0.25)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.rank = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.rank:SetPoint("BOTTOMRIGHT", 2, -2)
    b.i = i
    b:SetScript("OnEnter", function(self)
        pocketHover = true
        ns.PocketAlpha()
        local p = char and char.pocket and char.pocket[self.i]
        if not p then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if p.kind == "spell" and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(p.id)
        elseif p.kind == "item" and GameTooltip.SetItemByID then GameTooltip:SetItemByID(p.id)
        else GameTooltip:SetText(p.name or "") end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        GameTooltip:Hide()
        pocketHover = false
        ns.PocketAlpha()
    end)
    b:SetScript("OnDragStart", function(self) ns.PocketPickup(self.i) end)
    b:SetScript("OnReceiveDrag", function(self) ns.PocketDrop(self.i) end)
    pocket[i] = b
end
ns.pocket = pocket

--- Drops what the cursor holds into pocket slot i (out of combat); a full slot's old entry comes onto the cursor.
function ns.PocketDrop(i)
    if not char then return false end
    if InCombatLockdown() then print("|cffa8d39fWildring|r: after this fight") return false end
    local p = ns.CursorEntry()
    if not p then return false end
    char.pocket = char.pocket or {}
    local old = char.pocket[i]
    char.pocket[i] = p
    ClearCursor()
    if old then PickEntry(old) end
    ns.fanPick = nil
    ns.SetupPocket()
    return true
end

--- Takes slot i's entry onto the cursor and empties the slot (out of combat; unlocked, or with Shift).
function ns.PocketPickup(i)
    local p = char and char.pocket and char.pocket[i]
    if not p or InCombatLockdown() or (ns.FanLocked() and not IsShiftKeyDown()) then return false end
    char.pocket[i] = nil
    PickEntry(p)
    ns.SetupPocket()
    return true
end

--- Points each pocket slot at its entry and sets the row beside the moon (out of combat).
function ns.SetupPocket()
    if InCombatLockdown() or not char then return false end
    char.pocket = char.pocket or {}
    for i, b in ipairs(pocket) do
        local p = char.pocket[i]
        b:SetSize(POCKET_SIZE * H, POCKET_SIZE * H)
        b:ClearAllPoints()
        -- in a row off the moon, toward the screen's middle
        local dir = ns.FanPos() > 0 and -1 or 1
        b:SetPoint("CENTER", fanMoon, "CENTER", dir * (0.045 + (i - 1) * POCKET_STEP) * H, 0)
        b:SetAttribute("type", p and (p.kind == "item" and "item" or p.kind) or nil)
        b:SetAttribute("spell", p and p.kind == "spell" and (p.rank and ("%s(Rank %d)"):format(p.name, p.rank) or p.name) or nil)
        b:SetAttribute("item", p and p.kind == "item" and ("item:" .. p.id) or nil)
        b:SetAttribute("macro", p and p.kind == "macro" and p.name or nil)
        local icon
        if p and p.kind == "spell" then
            icon = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(p.id)) or (GetSpellTexture and GetSpellTexture(p.id))
        elseif p and p.kind == "item" then
            icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(p.id)) or (GetItemIcon and GetItemIcon(p.id))
        elseif p and p.kind == "macro" and GetMacroInfo then
            icon = select(2, GetMacroInfo(p.name))
        end
        b.icon:SetTexture(icon)
        b.icon:SetShown(p ~= nil)
        b.rank:SetText(p and p.rank and ("R" .. p.rank) or "")
        b.filled = p ~= nil
        b:SetShown(fanMoon:IsShown())  -- the pocket goes with the moon (14 Dec: left behind, its empty slots showed on hover)
    end
    ns.PocketAlpha()
    return true
end

--- The pocket's opacity: filled slots at the resting setting, rising while the mouse rests on the bar; empty ones
-- only while you hold something to drop, or hover the bar unlocked. Opacity only, so it's safe in a fight.
--- Whether the mouse is on the pocket bar.
function ns.PocketOver() return pocketHover end

function ns.PocketAlpha()
    local holding = GetCursorInfo() ~= nil
    for _, b in ipairs(pocket) do
        local a
        if b.filled then a = holding and 1 or ns.DwellAlpha("pocket", ns.Op(ns.PocketRest()))
        else a = (holding or (pocketHover and not ns.FanLocked())) and 0.6 or 0 end
        b:SetAlpha(a)
    end
end

--- The moon's opacity with the fan shut: its resting opacity, raised by dwelling (it settles after the fan closes).
function ns.FanAlpha()
    if not fan:IsShown() then fanMoon:SetAlpha(ns.DwellAlpha("fan", ns.FanRest())) end
end
--- Whether the fan's moon is held full: the fan open.
function ns.FanOpen() return fan:IsShown() end
--- The fan's moon, for the dwell step.
ns.fanMoon = fanMoon
end

-- In a fight nothing may move secure buttons but a secure snippet: the state driver places the ring there.
-- The state is the form you're in, in a fight ("rest" out of one): each button's place for that form is in its
-- attributes (fx-<form>, fy-<form>), set by Layout.
header:SetAttribute("_onstate-combat", [[
    if newstate == "rest" then return end
    for i = 1, self:GetAttribute("n") or 0 do
        local b = self:GetFrameRef("b" .. i)
        if b then
            b:ClearAllPoints()
            b:SetPoint("CENTER", self, "CENTER", b:GetAttribute("fx-" .. newstate), b:GetAttribute("fy-" .. newstate))
        end
    end
]])

------------------------------------------------------------------------------------------------ drawing
--- Where the branch's leaves and moonflowers go at blend k: each on its beat, or at the nearest spot clear of
-- everything the buttons and bells draw and of the sprigs already set, by a visible gap. Sprigs whose beat is clear go
-- first, so the crowded ones fit round them. Pure: it moves nothing.
-- Args:
--   k: The blend (0 rest, 1 fight).
-- Returns:
--   A list by beat of { ang, dr, size } (the place as At takes it, and the sprite's size in UI units), or false.
function ns.SprigSpots(k)
    local obstacles = {}
    local plate = 0.013 * H                   -- a key plate's radius (ns.Labels sizes it 0.026 of the height)
    for _, b in ipairs(proxies) do
        local e = b.entry
        if e then
            local w = b.face and b.face:GetWidth() or SIZE[4] * H
            local x, y = At(e.ang, k, e.dr)
            -- everything a button draws: its face and rim, its key plate (centred on the face's bottom edge), its
            -- rank label at the face's top right, and a buff leaf at its top left
            obstacles[#obstacles + 1] = { x = x, y = y, r = w / 2 + 1 }
            obstacles[#obstacles + 1] = { x = x, y = y - w / 2 + 1, r = plate }
            obstacles[#obstacles + 1] = { x = x + w / 2 - 2, y = y + w / 2 - 2, r = 0.011 * H }
            obstacles[#obstacles + 1] = { x = x - w / 2 + 2, y = y + w / 2 - 2, r = 0.015 * H }
        end
    end
    for _, f in ipairs({ bell, ns.goldBell }) do
        local x, y = At(f == bell and ns.BellAng(k) or ns.GoldBellAng(k), k)
        obstacles[#obstacles + 1] = { x = x, y = y - 0.03 * H, r = 0.035 * H }
    end
    local gap, reach = SPRIG_GAP * H, 0.1 * H
    local near = {}                            -- each beat's nearby obstacles, so a beat checks a handful, not all
    for i = 1, BEATS do
        local hx, hy = At((i - 1) * 360 / BEATS, k)
        local list = {}
        for _, o in ipairs(obstacles) do
            if (o.x - hx) ^ 2 + (o.y - hy) ^ 2 < (reach + o.r) ^ 2 then list[#list + 1] = o end
        end
        near[i] = list
    end
    local function fits(list, x, y, r)
        for _, o in ipairs(list) do
            local d = o.r + r + (o.sprig and 2 or gap)
            local dx, dy = o.x - x, o.y - y
            if dx * dx + dy * dy < d * d then return false end
        end
        return true
    end
    local spots = {}
    -- first pass: every beat whose own spot is clear; second: the rest, nearest move first, shrinking if need be
    for pass = 1, 2 do
        for i = 1, BEATS do
            if spots[i] == nil then
                local flower = i % 2 == 0
                local ang = (i - 1) * 360 / BEATS
                local left = ang > 90 and ang <= 270
                local home = flower and 0 or ((i % 4 == 1) and -SIDE or SIDE)
                local full = (flower and FLOWER_SIZE or LEAF_SIZE) * H
                local scales = pass == 1 and { 1 } or { 1, 0.8, SPRIG_MIN }
                local moves = pass == 1 and { MOVES[1] } or MOVES
                for _, sc in ipairs(scales) do
                    for _, m in ipairs(moves) do
                        local a = (ang + m.da) % 360
                        local x, y = At(a, k, home + m.dr)
                        -- a sprig stays on its own crescent: past the top or bottom, At would put it on the other
                        if ((a > 90 and a <= 270) == left) and fits(near[i], x, y, full * sc / 2) then
                            spots[i] = { ang = a, dr = home + m.dr, size = full * sc }
                            local o = { x = x, y = y, r = full * sc / 2, sprig = true }
                            for d = -3, 3 do                       -- the neighbours that could reach it
                                local j = (i - 1 + d) % BEATS + 1
                                table.insert(near[j], o)
                            end
                            break
                        end
                    end
                    if spots[i] then break end
                end
                if not spots[i] and pass == 2 then spots[i] = false end
            end
        end
    end
    return spots
end

local sprigCache = {}
--- Sets the leaves and moonflowers for blend k. Their places at rest and in a fight are worked out only when the
-- icons, their sizes or the ring change (29 Nov: working them out on every frame of the glide stalled the game,
-- 68-125 ms each time); in between, each slides from one to the other as the icons do. ns.gaps lists where each
-- sits, for the buff leaves that take a sprig's place.
-- Args:
--   k: The blend (0 rest, 1 fight).
function ns.PlaceSprigs(k)
    local sig = { H, W, Lift(), RFight() }
    for _, b in ipairs(proxies) do
        local e = b.entry
        if e then sig[#sig + 1] = e.ang .. "/" .. (e.dr or 0) .. "/" .. (b.face and b.face:GetWidth() or 0) end
    end
    sig = table.concat(sig, ",")
    if sprigCache.sig ~= sig then
        sprigCache.sig, sprigCache.rest, sprigCache.fight = sig, ns.SprigSpots(0), ns.SprigSpots(1)
    end
    local rest, fight = sprigCache.rest, sprigCache.fight
    local gaps = {}
    for i = 1, BEATS do
        local f = sprigs[i]
        if not f then
            f = art:CreateTexture(nil, "ARTWORK")
            sprigs[i] = f
        end
        local r0, r1 = rest[i], fight[i]
        -- at either end a sprig shows if it has a place there; in mid-glide only if it has one at both ends
        local spot
        if k <= 0 then
            spot = r0
        elseif k >= 1 then
            spot = r1
        elseif r0 and r1 then
            local da = (r1.ang - r0.ang + 180) % 360 - 180
            spot = { ang = (r0.ang + da * k) % 360, dr = lerp(r0.dr, r1.dr, k), size = lerp(r0.size, r1.size, k) }
        end
        f.flower = i % 2 == 0
        f:SetTexture(Art(f.flower and "moonflower" or "sprig_leaf"))
        f.room = spot and true or false
        f.claimed = nil
        if spot then
            local x, y = At(spot.ang, k, spot.dr)
            f:SetSize(spot.size, spot.size)
            f:ClearAllPoints()
            f:SetPoint("CENTER", UIParent, "CENTER", x, y)
            f.x, f.y = x, y
            f:SetRotation(f.flower and 0 or math.rad(spot.ang - 90))   -- a leaf lies along the branch
            gaps[i] = { ang = spot.ang, x = x, y = y }
        else
            gaps[i] = { ang = (i - 1) * 360 / BEATS }
        end
        f:SetShown(f.room)
    end
    ns.gaps = gaps
end
ns.sprigs, ns.proxies = sprigs, proxies

--- Puts everything where blend k says, and sets each part's opacity. Moves secure buttons only out of combat.
local function Place(k)
    local secureOK = not InCombatLockdown()
    -- the branch: each half's circle centre and radius follow the blend
    for i, side in ipairs({ -1, 1 }) do
        local ang = side < 0 and 180 or 0
        local x0 = At(ang, k)                                  -- the half's outermost point
        local rPath = lerp(R_REST, RFight(), k) * H
        local cx = x0 - side * rPath
        -- a skin's band is wide cloth, not a twig the buttons can sit on: it runs just inside them (skin.band)
        local r = rPath + (skin and skin.band or 0) * H
        local size = r / (skin and skin.ring or ART_RING)
        for _, x in ipairs({ halves[i], linings[i] }) do
            x:SetSize(size / 2, size)
            x:ClearAllPoints()
            x:SetPoint("CENTER", UIParent, "CENTER", cx + side * size / 4, Lift() * H)
        end
    end
    if secureOK then
        for _, b in ipairs(proxies) do
            if b.entry then
                b:ClearAllPoints()
                b:SetPoint("CENTER", header, "CENTER", At(b.entry.ang, k, b.entry.dr))
            elseif b.places then
                b:ClearAllPoints()
                b:SetPoint("CENTER", header, "CENTER", AWAY, AWAY)      -- no place in this form
            end
        end
        moon:ClearAllPoints()
        local hx, hy = ns.HubPos()
        if char and char.cogPos then hx, hy = char.cogPos[1] * H, char.cogPos[2] * H end   -- where you dragged it
        moon:SetPoint("CENTER", header, "CENTER", hx, hy)
    end
    -- your head sits at the bottom inside the ring, under your buffs (which Blizzard's frame shows at -0.19)
    -- your unit, just left of you at eye level, near where the health beads sit in a fight; it stays put while
    -- the ring opens and closes (the buff frame beside it can't move in a fight): head, numbers, buffs below
    if secureOK then head:SetSize(0.055 * H, 0.055 * H) end   -- about the portrait's own size, so it stays sharp
    if secureOK and not head.dragging then
        head:ClearAllPoints()
        local ux, uy = ns.UnitPos()
        head:SetPoint("CENTER", UIParent, "CENTER", ux * H, uy * H)
    end
    arcs.health.value:ClearAllPoints()
    arcs.health.value:SetPoint("BOTTOMLEFT", head, "RIGHT", 6, 1)
    arcs.power.value:ClearAllPoints()
    arcs.power.value:SetPoint("TOPLEFT", head, "RIGHT", 6, -1)
    ns.healBar:SetSize(0.075 * H, 4)
    ns.healBar:ClearAllPoints()
    ns.healBar:SetPoint("TOPLEFT", arcs.power.value, "BOTTOMLEFT", 0, -3)
    ns.manaBar:SetSize(0.075 * H, 4)
    ns.manaBar:ClearAllPoints()
    ns.manaBar:SetPoint("TOPLEFT", ns.healBar, "BOTTOMLEFT", 0, -2)
    -- the bellflower hangs off the branch beside the moon, inward (below it, at the top of the ring): on the moon's
    -- own crescent at rest, left of the moon once the ring has closed
    local bx, by = At(ns.BellAng(k), k)
    bell:SetSize(0.06 * H, 0.06 * H)
    bell:ClearAllPoints()
    bell:SetPoint("TOP", UIParent, "CENTER", bx, by)
    local gx, gy = At(ns.GoldBellAng(k), k)
    ns.goldBell:SetSize(0.05 * H, 0.05 * H)
    ns.goldBell:ClearAllPoints()
    ns.goldBell:SetPoint("TOP", UIParent, "CENTER", gx, gy)
    for _, arc in pairs(arcs) do
        for i = 1, ARC_N do
            local ang = arc.from + (arc.to - arc.from) * (i - 1) / (ARC_N - 1)
            for _, bead in ipairs({ arc.beads[i], arc.hollow[i] }) do
                bead:SetSize(0.013 * H, 0.013 * H)
                bead:ClearAllPoints()
                bead:SetPoint("CENTER", UIParent, "CENTER", At(ang, k, -0.08))
            end
        end
        arc.text:ClearAllPoints()
        -- the share left sits just past the arc's upper tip (eye level inside the beads is the inner ring's)
        local tip = arc.to + (arc.to > arc.from and 7 or -7)
        arc.text:SetPoint("CENTER", UIParent, "CENTER", At(tip, k, -0.08))
    end
    ns.PlaceSprigs(k)
    ns.PlaceLiving(k)
    if ns.PlaceEchoes then ns.PlaceEchoes(k) end
end
ns.Place = Place

--- Brings older saved settings forward. The one "ring's opacity" (WildringChar.opacity, a scale of 0.2 to 2 used
-- in and out of combat) becomes the same value on both new sliders, at half (they run 10% to 100%, where the old
-- 100% is now 50%), so the ring looks exactly as it did until a slider moves.
-- Args:
--   c: WildringChar.
function ns.Migrate(c)
    if c.opacity ~= nil then
        local s = math.max(OP_MIN, math.min(1, c.opacity / 2))
        if c.opRest == nil then c.opRest = s end
        if c.opFight == nil then c.opFight = s end
        c.opacity = nil
    end
end

--- A resting opacity, scaled by the setting in force (opNow, twice the slider's share: 0.2 to 2); hover is always
-- full. Below 1 it scales down; above, it blends toward full, so a slider at 100% is the moused-over look all the
-- time (28 Nov: capping each part on its own left the ring vivid only under the mouse).
local function Op(a)
    local o = opNow
    local v = o <= 1 and a * o or a + (1 - a) * math.min(1, o - 1)
    local k = ns.reveal and ns.reveal.k or 0               -- the bellflower's glow-up lifts the ring too
    return v + (1 - v) * k
end
ns.Op = Op

--- Shows one state's look for two seconds while its slider moves, whatever state you're in: dragging "In combat"
-- out of a fight shows the combat look, and the other way round. Opacity only; nothing moves.
-- Args:
--   state: "fight" or "rest".
function ns.PreviewOpacity(state)
    local till = GetTime() + 2
    ns.preview = { state = state, till = till }
    ns.Refresh()
    ns.UpdateArcs()
    C_Timer.After(2.05, function()
        if ns.preview and ns.preview.till == till then
            ns.preview = nil
            ns.Refresh()
            ns.UpdateArcs()
        end
    end)
end

--- A button's key and rank labels: hidden outright when they shouldn't show, not just faded (28 Nov: the keys of
-- hidden lower ranks, c2 c3 s4 0, kept floating mid-screen); also checked from UpdateButton.
function ns.Labels(b, keyAlpha, rankAlpha)
    local on = b:IsShown() and (b:GetAlpha() or 0) > 0.01
    b.cdHost:SetShown(on)                                -- the swipe and yellow ring go with the button
    b.cdHost:SetAlpha(b:GetAlpha() or 0)
    -- a visible button's key always reads: at least 90%, on a solid plate, whatever the button's own faintness and
    -- in every form (28 Nov: in bear the plates came out washed out)
    if on and keyAlpha > 0.01 then keyAlpha = math.max(keyAlpha, 0.9) end
    local hasKey = (b.key:GetText() or "") ~= ""
    b.key:SetAlpha(keyAlpha)
    b.key:SetShown(on and keyAlpha > 0.01)
    for _, x in ipairs({ b.plate, b.plateRim }) do
        x:SetAlpha(keyAlpha > 0.01 and 1 or 0)
        x:SetShown(on and keyAlpha > 0.01 and hasKey)
        x:SetSize(0.026 * H, 0.026 * H)
    end
    b.rankText:SetAlpha(rankAlpha)
    b.rankText:SetShown(on and rankAlpha > 0.01)
end

function ns.Refresh()
    local fight = math.min(1, t / math.max(0.01, Closing()))   -- 0 at rest, 1 once closed for a fight
    -- a ring set never to close still takes the combat look in a fight
    if Closing() < 0.01 then fight = InCombatLockdown() and 1 or 0 end
    if ns.preview then fight = ns.preview.state == "fight" and 1 or 0 end   -- a slider's preview
    opNow = 2 * lerp(OpSetting("rest"), OpSetting("fight"), fight)
    local rest = lerp(REST, 1, fight)
    for _, b in ipairs(proxies) do
        if b.entry then
            -- a lower rank (a satellite inside the branch) only shows while you hover its own spell (or it); in
            -- arrange mode everything shows, at full strength
            local all = ns.arranging
            local look = hovering or all
            local hide = b.entry.extra and not all and not (hovering and ns.hoverName == b.entry.name)
            local a = hide and 0 or look and 1 or Op(OPACITY[b.entry.tier] * rest)
            -- a caster spell in cat or bear: a ghost, dim but readable, so you can see what's ready when you shift
            if b.entry.ghost and not hide and not look then a = math.max(a, Op(0.35)) end
            b:SetAlpha(a)
            ns.Labels(b, hide and 0 or look and 1 or b.entry.tier <= 3 and math.max(a, Op(0.5)) or Op(0.2),
                hide and 0 or look and 1 or math.max(a, Op(0.45)))
        elseif b.places then
            b:SetAlpha(0)
            ns.Labels(b, 0, 0)
        end
    end
    for i = 1, 2 do
        -- a skin's ring is thinner stuff than the branch, so it may show stronger (skin.branch)
        local cloth = math.min(1, (skin and skin.branch or 1) * (hovering and 0.6 or Op(lerp(0.35, 0.22, fight))))
        halves[i]:SetAlpha(cloth)
        local share = (skin and skin.lining) and LiningShare(fight) or 0
        linings[i]:SetShown(share > 0)
        linings[i]:SetAlpha(cloth * share)
    end
    for _, f in ipairs(sprigs) do
        f:SetShown(f.room and not f.claimed and (not f.flower or fight < 1))
        f:SetAlpha(f.flower and Op((1 - fight) * 0.75) or (hovering and 0.8 or Op(lerp(0.6, 0.4, fight))))
    end
    ns.CogAlpha()
    bell:SetAlpha(hovering and 1 or Op(lerp(0.6, 0.35, fight)))
    ns.goldBell:SetAlpha(hovering and 1 or Op(lerp(0.6, 0.35, fight)))
    living:SetAlpha(hovering and 1 or Op(1))
    for _, f in ipairs(extras) do f:SetShown(hovering and f.slotted == true) end
    for _, f in ipairs(ns.echoes or {}) do f:SetAlpha(hovering and 1 or Op(0.4)) end
    ns.SyncCancels()
end

local unhoverAt
--- The mouse is on part of the ring: everything up to full, and any pending fade-back cancelled.
function ns.Hover()
    unhoverAt = nil
    if not hovering then hovering = true ns.Refresh() end
end

function ns.Unhover()
    unhoverAt = GetTime() + 0.3
    C_Timer.After(0.35, function()
        if unhoverAt and GetTime() >= unhoverAt then hovering, ns.hoverName, unhoverAt = false, nil, nil ns.Refresh() end
    end)
end

-- The glide between rest and a fight.
local glider = CreateFrame("Frame")
glider:Hide()
glider:SetScript("OnUpdate", function(self, dt)
    local step = dt / GLIDE
    t = goal > t and math.min(goal, t + step) or math.max(goal, t - step)
    Place(t)
    ns.Refresh()
    if t == goal then self:Hide() ns.UpdateArcs() end      -- the beads take the new state's opacity too
end)
local function GlideTo(k)
    goal = k
    glider:Show()
end
ns.GlideTo = GlideTo

------------------------------------------------------------------------------------------- the priest's looks
-- Which skin: /wildring look shadow | discipline | holy fixes one (WildringChar.look; any class can try one on, a
-- druid's leaves becoming roses); auto, the default, takes
-- Shadowform first, then the talent tree with the most points (the game's order: Discipline, Holy, Shadow). A
-- priest with no points yet wears Holy's white.
local TREE_SKIN = { "discipline", "holy", "shadow" }
ns.MAGE_TREES = { "arcane", "fire", "frost" }   -- a mage's trees in the game's order; Fire before any points

--- Points spent in one talent tree, whichever shape this client's GetTalentTabInfo returns.
-- Args:
--   i: the tree, 1 to 3.
-- Returns:
--   the points, 0 if the client can't say.
local function TreePoints(i)
    if not GetTalentTabInfo then return 0 end
    local ok, a, _, c, _, e = pcall(GetTalentTabInfo, i)
    if not ok then return 0 end
    local p = type(a) == "string" and c or e   -- Classic: name, icon, points; later: id, name, text, icon, points
    return type(p) == "number" and p or 0
end

--- The skin for this character now, or nil (the druid's art).
function ns.ChooseSkin()
    local pick = char and char.look
    if pick and SKINS[pick] then return SKINS[pick] end            -- fixed by hand: any class may try one on
    local class = UnitClass and select(2, UnitClass("player"))
    if class == "MAGE" then
        local best, at = 0, 2
        for i = 1, 3 do
            local p = TreePoints(i)
            if p > best then best, at = p, i end
        end
        return SKINS[ns.MAGE_TREES[at]]
    end
    if class ~= "PRIEST" then return nil end
    if ((GetShapeshiftForm and GetShapeshiftForm()) or 0) > 0 then return SKINS.shadow end  -- a priest's one form
    local best, at = 0, 2
    for i = 1, 3 do
        local p = TreePoints(i)
        if p > best then best, at = p, i end
    end
    return SKINS[TREE_SKIN[at]]
end

--- Plays the skin's sound for a moment of the ring, unless sounds are off (/wildring sound).
-- Args:
--   moment: "close" (a fight starts, or you take on this look) or "open" (the calm after).
local function SkinSound(moment)
    if not skin or (char and char.sound == false) or not PlaySoundFile then return end
    pcall(PlaySoundFile, ("%s%s_%s_%s.ogg"):format(SOUND, skin.mage and "mage" or "priest", skin.like or skin.name,
        moment), "SFX")
end
ns.SkinSound = SkinSound

--- Puts on the skin this character should wear now, if it isn't on already.
-- Args:
--   quiet: true to change without a sound (logging in).
function ns.UpdateSkin(quiet)
    local s = ns.ChooseSkin()
    if s == skin then return end
    skin = s
    ns.skin = s
    Redress()
    pcall(ns.PlaceSprigs, t)           -- the sprigs and the living parts take their art as they're placed
    pcall(ns.ScanAuras)
    pcall(ns.Refresh)
    if not quiet then SkinSound("close") end
end

----------------------------------------------------------------------------------------------- the auras
local function Pool(list, i, parent, cancellable)
    if not list[i] then
        list[i] = Part(parent)
        if cancellable then Canceller(list[i]) end
    end
    return list[i]
end

local function Safe(f, ...)
    local ok, a, b = pcall(f, ...)
    if ok then return a, b end
end
local function Secret(v) return issecretvalue ~= nil and issecretvalue(v) or false end

-- A long buff's leaf turns through autumn as it runs down: fresh green, then Manabloom's autumn gold, orange and
-- rust (its SEASON_RAMP.autumn), ending dark brown (28 Nov: Luke, "look at Manabloom autumn colours"). Stops are
-- the share of the buff left; its art is grey, tinted here.
local AUTUMN = {
    { 1.00, { 0.55, 0.95, 0.38 } },     -- fresh green
    { 0.60, { 1.00, 0.76, 0.22 } },     -- gold
    { 0.35, { 0.93, 0.40, 0.08 } },     -- orange
    { 0.15, { 0.62, 0.10, 0.06 } },     -- rust
    { 0.00, { 0.36, 0.21, 0.09 } },     -- dark brown
}

--- The leaf's colour for the share of its buff left (0..1).
local function LeafColour(share)
    local ramp = (skin and skin.autumn) or AUTUMN   -- a priest's rose: its spec's colours, ending in crimson
    share = math.max(0, math.min(1, share))
    for i = 1, #ramp - 1 do
        local hi, lo = ramp[i], ramp[i + 1]
        if share >= lo[1] then
            local k = (share - lo[1]) / (hi[1] - lo[1])
            return lerp(lo[2][1], hi[2][1], k), lerp(lo[2][2], hi[2][2], k), lerp(lo[2][3], hi[2][3], k)
        end
    end
    return unpack(ramp[#ramp][2])
end
ns.LeafColour = LeafColour

--- Sets each buff's secure twin over its part: the buff's name to cancel, its place, shown with the part.
-- Out of combat only; in a fight the twins stay as they were.
function ns.SyncCancels()
    if InCombatLockdown() then return end
    for _, list in ipairs({ leaves, flowers, extras }) do
        for _, f in ipairs(list) do
            local c, a = f.cancel, f.aura
            if c then
                local name = a and a.name
                if f:IsVisible() and name and not Secret(name) and f.ang then
                    c:SetAttribute("spell", name)
                    local w = f:GetWidth()
                    c:SetSize(w, w)
                    c:ClearAllPoints()
                    local cx, cy = f:GetCenter()
                    local px, py = UIParent:GetCenter()
                    if cx and px then c:SetPoint("CENTER", UIParent, "CENTER", cx - px, cy - py)
                    else c:SetPoint("CENTER", UIParent, "CENTER", f.x or 0, f.y or 0) end
                    c:Show()
                else
                    c:Hide()
                end
            end
        end
    end
end

--- Reads your auras into leaves, flowers, thorns and the hover-only rest. In a fight the game may seal buff
-- names and times (Manabloom found this 9 Nov); then the parts stay as they last were.
function ns.ScanAuras()
    if not char or char.off then return end
    local ok, a, b, c, d = pcall(ns.ReadAuras)
    if ok then return a, b, c, d end
    char.diag = char.diag or {}
    char.diag.auraError = ("%s at %s%s"):format(tostring(a), date("%H:%M:%S"), InCombatLockdown() and " (in combat)" or "")
end

function ns.ReadAuras()
    local now = GetTime()
    local leafOf, flowerOf, harm, other = {}, {}, {}, {}
    local idx = 0
    AuraUtil.ForEachAura("player", "HELPFUL", 40, function(a)
        idx = idx + 1
        a._index = idx
        local name = a.name
        if FLOWERS[name] then flowerOf[name] = a return end
        for _, l in ipairs(LEAVES) do
            if name == l[1] or name == l.alt or (l.alts and l.alts[name]) then leafOf[l[1]] = a return end
        end
        other[#other + 1] = a
    end, true)
    idx = 0
    AuraUtil.ForEachAura("player", "HARMFUL", 40, function(a)
        idx = idx + 1
        a._index = idx
        harm[#harm + 1] = a
    end, true)

    -- long buffs: open, curling past half, bright green to dark brown as they run down (darkest in the last
    -- seconds); a bud scar if you know it but lack it
    for i, l in ipairs(LEAVES) do
        local f = Pool(leaves, i, living, true)
        local a = leafOf[l[1]]
        f.ang, f.aura, f.index, f.harmful = l[3], a, a and a._index, false
        -- the leaf grows from the button that casts its buff, so you know whose it is (28 Nov: they had no
        -- identity and Thorns' sat on the icons); if that spell isn't on the ring, it wears the buff's icon
        f.home = ns.ButtonFor(l[1], l.alt)
        if not f.badge then
            f.badge = f:CreateTexture(nil, "OVERLAY")
            f.badge:SetPoint("CENTER")
            if f.CreateMaskTexture then
                local m = f:CreateMaskTexture()
                m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m:SetAllPoints(f.badge)
                f.badge:AddMaskTexture(m)
            end
        end
        local icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(l[2])
        f.badge:SetTexture(icon)
        f.badge:SetShown(f.home == nil and icon ~= nil)
        local look, frac
        if a then
            local left = Safe(function() return a.expirationTime - now end)
            frac = Safe(function() return (a.expirationTime - now) / a.duration end)
            if frac and frac ~= frac then frac = nil end                        -- no duration: always fresh
            if left and left > 0 and left <= GOLD_AT then frac = 0 end
            look = (frac and frac <= 0.5) and "leaf_curl_w" or "leaf_open_w"
            frac = frac or 1
        elseif (IsPlayerSpell and IsPlayerSpell(l[2])) or (IsSpellKnown and IsSpellKnown(l[2])) then
            look = "bud_scar"
        end
        f.look, f.frac = look, frac
        if look then
            f.tex:SetTexture(Art(look))
            if frac then
                f.tex:SetVertexColor(LeafColour(frac))
            else
                f.tex:SetVertexColor(1, 1, 1)
            end
            -- for /wildring debug: is the grey leaf art loaded (new files need a full restart), and its share left
            if char then
                char.diag = char.diag or {}
                char.diag.leaf = ("%s: art %s, share %s, at %s"):format(l[1], tostring((f.tex:GetTexture())),
                    frac and ("%.2f"):format(frac) or "none", date("%H:%M:%S"))
            end
            f:Show()
        else
            f:Hide()
        end
    end
    -- short buffs that matter: a flower by the spell
    local i = 0
    for name, fl in pairs(FLOWERS) do
        i = i + 1
        local f = Pool(flowers, i, living, true)
        local a = flowerOf[name]
        f.ang, f.aura, f.index, f.harmful, f.look = fl[2], a, a and a._index, false, fl[1]
        f.tex:SetTexture(Art(fl[1]))
        f:SetShown(a ~= nil)
    end
    -- debuffs: thorns on the inner edge, shaped by type
    for j = 1, math.max(#harm, #thorns) do
        local f = Pool(thorns, j, living)
        local a = harm[j]
        f.ang, f.aura, f.index, f.harmful = THORN_AT[j] or THORN_AT[#THORN_AT], a, a and a._index, true
        f.look = a and (THORN[a.dispelName] or "thorn_plain")
        if a and j <= #THORN_AT then
            f.tex:SetTexture(Art(f.look))
            if f.tex.SetRotation then f.tex:SetRotation(math.rad(f.ang + 90)) end
            f:Show()
        else
            f:Hide()
        end
    end
    -- everything else: small round icons inside the top of the ring, only while you hover
    for j = 1, math.max(#other, #extras) do
        local f = Pool(extras, j, living, true)
        local a = other[j]
        f.ang, f.aura, f.index, f.harmful = 120 - (j - 1) * 8, a, a and a._index, false
        if a then f.tex:SetTexture(a.icon) end
        f.slotted = a ~= nil and j <= 8
        f:SetShown(hovering and f.slotted)
    end
    ns.PlaceLiving(t)
    ns.SyncCancels()
    return leafOf, flowerOf, harm, other
end

--- Puts the living parts on the branch for blend k.
function ns.PlaceLiving(k)
    local function put(f, size, dr)
        f:SetSize(size * H, size * H)
        f:ClearAllPoints()
        f.x, f.y = At(f.ang, k, dr)
        f:SetPoint("CENTER", UIParent, "CENTER", f.x, f.y)
    end
    for _, s in ipairs(sprigs) do
        s.claimed = nil
        s:SetShown(s.room == true)
    end
    for _, f in ipairs(leaves) do
        if f.home and f.home.face then
            -- on its spell's button, at the top-left corner (the rank number has the top-right)
            local s = (f.look == "bud_scar" and 0.02 or 0.03) * H
            f:SetSize(s, s)
            f:ClearAllPoints()
            f:SetPoint("CENTER", f.home.face, "TOPLEFT", 2, -2)
        elseif f.ang then
            -- in the gap nearest its own place, in that gap's leaf's stead (29 Nov: they sat on the icons)
            local best, bd
            f.ang0 = f.ang0 or f.ang
            for i, g in ipairs(ns.gaps or {}) do
                local d = math.abs((g.ang - f.ang0 + 180) % 360 - 180)
                if sprigs[i] and sprigs[i].room and not sprigs[i].claimed and (not bd or d < bd) then best, bd = i, d end
            end
            if best then
                local g, sp = ns.gaps[best], sprigs[best]
                sp.claimed = true
                sp:Hide()
                local size = math.min(sp:GetWidth(), (f.look == "bud_scar" and 0.022 or 0.032) * H)
                f:SetSize(size, size)
                f:ClearAllPoints()
                f.x, f.y = g.x, g.y
                f:SetPoint("CENTER", UIParent, "CENTER", g.x, g.y)
            else
                put(f, f.look == "bud_scar" and 0.022 or 0.032, 0.07)
            end
            f.badge:SetSize(0.56 * f:GetWidth(), 0.56 * f:GetWidth())
        end
    end
    for _, f in ipairs(flowers) do if f.ang then put(f, 0.042, 0.075) end end
    for _, f in ipairs(thorns) do if f.ang then put(f, 0.045, -0.04) end end
    for _, f in ipairs(extras) do if f.ang then put(f, 0.03, -0.08) end end
end

--- The health and power beads: lit up to the share left. Quietly does nothing if the game hides the numbers.
-- Diagnosis (27 Nov: in game the beads stay full in combat). Per state, how many updates ran, how many failed,
-- the last error, and what the last update read (sealed or not), kept in WildringChar.diag; /wildring debug.
-- Hypotheses: an error in combat stops the update; or no update runs in combat; or the curve hands back "full".
local function Diag(fn)
    local d = char.diag or {}
    char.diag = d
    local key = InCombatLockdown() and "fight" or "rest"
    local s = d[key] or { runs = 0, errors = 0 }
    d[key] = s
    s.runs = s.runs + 1
    local ok, err = pcall(fn, s)
    if not ok then
        s.errors = s.errors + 1
        s.lastError = tostring(err)
        s.errorAt = date("%H:%M:%S")
    end
end
ns.Diag = Diag

--- The real numbers under each arc's share: "1450 / 1500". The game may hand them over sealed; FontString text
-- takes sealed numbers as they are (SetFormattedText: SecretArguments AllowedWhenTainted, Forever's API docs), so
-- they're never touched here, only passed on.
function ns.ArcValues(kind, hrgb, prgb)
    for _, v in ipairs({ { arcs.health, UnitHealth, UnitHealthMax, hrgb }, { arcs.power, UnitPower, UnitPowerMax, prgb } }) do
        local arc, cur, max, rgb = v[1], v[2], v[3], v[4]
        local ok = pcall(function()
            if arc == arcs.power then arc.value:SetFormattedText("%d / %d", cur("player", kind), max("player", kind))
            else arc.value:SetFormattedText("%d / %d", cur("player"), max("player")) end
        end)
        if not ok then arc.value:SetText("") end
        arc.value:SetTextColor(rgb[1], rgb[2], rgb[3])
        arc.value:SetAlpha(Op(1))
    end
end

function ns.UpdateArcs()
    if not char then return end
    Diag(ns.DrawArcs)
    ns.UpdateHealBar()
    ns.UpdateManaBar()
end

function ns.DrawArcs(s)
    local kind = UnitPowerType("player")
    local prgb, hrgb = POWER_RGB[kind] or POWER_RGB[0], { 0.35, 0.75, 0.3 }
    if C_CurveUtil and C_CurveUtil.CreateCurve and UnitPowerPercent and UnitHealthPercent and CurveConstants then
        local cv = Curves()
        local function show(arc, pct, rgb, solid)
            solid = solid or cv.solid
            for i = 1, ARC_N do
                arc.beads[i]:SetVertexColor(rgb[1], rgb[2], rgb[3])
                arc.beads[i]:SetAlpha(pct(solid[i]))
                arc.hollow[i]:SetVertexColor(rgb[1], rgb[2], rgb[3])
                arc.hollow[i]:SetAlpha(pct(cv.hollow[i]))
            end
            arc.text:SetFormattedText("%.0f%%", pct(CurveConstants.ScaleTo100))
            arc.text:SetTextColor(rgb[1], rgb[2], rgb[3])
            arc.text:SetAlpha(pct(cv.text))
            if s then
                local v = pct(nil)
                s.sealed = issecretvalue ~= nil and issecretvalue(v) or false
                s.last = s.sealed and "sealed" or tostring(v)
                s.at = date("%H:%M:%S")
            end
        end
        local hp = function(c) return UnitHealthPercent("player", true, c) end
        local pp = function(c) return UnitPowerPercent("player", kind, false, c) end
        -- the colours, from the game's own evaluation of the sealed share; handed on as they come
        local function tint(pct, curve, fallback)
            if not curve then return fallback end
            local ok, col = pcall(pct, curve)
            if not ok or not col or not col.GetRGB then return fallback end
            local r, g, b = col:GetRGB()
            return { r, g, b }
        end
        hrgb = tint(hp, cv.health, hrgb)
        if kind == 0 then prgb = tint(pp, cv.mana, prgb) end    -- rage and energy keep their own colours
        show(arcs.health, hp, hrgb)
        local thr = ns.GateShare(kind)
        show(arcs.power, pp, prgb, thr and ns.GateCurves(thr) or nil)
        ns.ArcValues(kind, hrgb, prgb)
        return
    end
    -- a client without curves: plain numbers
    local function fill(arc, cur, max, rgb, thr)
        local share = Safe(function() return cur / max end) or 1
        local lit = math.floor(share * ARC_N + 0.5)
        local strength = (thr and share < thr) and GATE_DIM or 1
        -- a full bead for each twentieth you have, a hollow ring for each still to come back
        for i = 1, ARC_N do
            arc.beads[i]:SetVertexColor(rgb[1], rgb[2], rgb[3])
            arc.beads[i]:SetAlpha(i <= lit and Op(0.85) * strength or 0)
            arc.hollow[i]:SetVertexColor(rgb[1], rgb[2], rgb[3])
            arc.hollow[i]:SetAlpha(i <= lit and 0 or Op(0.6))
        end
        arc.text:SetText(share < 0.995 and ("%d%%"):format(math.floor(share * 100 + 0.5)) or "")
        arc.text:SetTextColor(rgb[1], rgb[2], rgb[3])
        arc.text:SetAlpha(Op(0.9))
    end
    local hshare = Safe(function() return UnitHealth("player") / UnitHealthMax("player") end)
    local pshare = Safe(function() return UnitPower("player") / UnitPowerMax("player") end)
    if hshare then hrgb = RampAt(HEALTH_RAMP, hshare) end
    if pshare and kind == 0 then prgb = RampAt(MANA_RAMP, pshare) end
    fill(arcs.health, UnitHealth("player"), UnitHealthMax("player"), hrgb)
    fill(arcs.power, UnitPower("player"), UnitPowerMax("player"), prgb, ns.GateShare(kind))
    ns.ArcValues(kind, hrgb, prgb)
end

--- Icons, usability, cooldowns: read from each Blizzard button's current action.
function ns.UpdateButtons()
    -- Diagnosis (28 Nov: the ring's icons show no cooldown). Hypotheses: an error in the cooldown call, swallowed
    -- here; the swipe drawn but unseen (hidden, no size, under the icon); or no update reaching the buttons.
    -- WildringChar.diag.cd keeps runs, errors, the last error, and what the last cooldown looked like.
    local d = char and (char.diag or {})
    if char then char.diag = d end
    local s = d and (d.cd or { runs = 0, errors = 0 })
    if d then d.cd = s end
    local ok, keys = pcall(ns.ClickKeys)
    ns.clickKeys = ok and keys or nil
    for _, b in ipairs(proxies) do
        local ok, err = pcall(ns.UpdateButton, b)
        if s then
            s.runs = s.runs + 1
            if not ok then s.errors, s.lastError, s.errorAt = s.errors + 1, tostring(err), date("%H:%M:%S") end
        end
    end
    if ns.UpdateEchoes then ns.UpdateEchoes() end
end

--- What one button's cooldown looks like now, for the log: the info's state and the swipe frame's.
function ns.CooldownSeen(b, info)
    local s = char and char.diag and char.diag.cd
    if not s then return end
    local function show(v)
        if issecretvalue and issecretvalue(v) then return "sealed" end
        return tostring(v)
    end
    s.info = info and ("active=%s duration=%s"):format(show(info.isActive), show(info.duration)) or "none"
    s.via = b.cdVia                                      -- duration object or Blizzard's function
    -- the last moment alone can't tell "never ran" from "ran and ended": count the times it was seen running
    local act = info and info.isActive
    if issecretvalue and issecretvalue(act) then s.sealedSeen = (s.sealedSeen or 0) + 1
    elseif act then s.activeSeen, s.activeAt = (s.activeSeen or 0) + 1, date("%H:%M:%S")
        s.swipeWhenActive = ("shown=%s visible=%s"):format(tostring(b.cd:IsShown()), tostring(b.cd:IsVisible())) end
    s.swipe = ("shown=%s visible=%s size=%.0fx%.0f alpha=%.2f"):format(tostring(b.cd:IsShown()),
        tostring(b.cd:IsVisible()), b.cd:GetWidth() or 0, b.cd:GetHeight() or 0, b.cd:GetEffectiveAlpha() or 0)
    s.at = date("%H:%M:%S")
end

--- One button: its key, icon, usability and cooldown.
function ns.UpdateButton(b)
    do
        local d = b.places and b.delegate
        local action = d and d.action
        if b.command then
            -- its bar key, or, for a spell cast by a hidden keyed button (Moonwater's forms on the wheel), that key
            local key = GetBindingKey(b.command)
            if not key and b.entry and ns.clickKeys then key = ns.clickKeys[b.entry.name] end
            b.key:SetText(Short(key))
        end
        -- a button you can't see shows no labels either (the second check, after Refresh's)
        if not b:IsShown() or (b:GetAlpha() or 0) <= 0.01 then
            b.key:Hide() b.rankText:Hide() b.plate:Hide() b.plateRim:Hide()
        end
        if action then
            local r = ns.RankOf(action)
            if r or not InCombatLockdown() then b.rankText:SetText(r and ("R" .. r) or "") end   -- "R4": a rank
            local m = MEDAL[b.entry and b.entry.medal or "gold"]
            b.rankText:SetTextColor(m[1], m[2], m[3])
        end
        if action then
            local tex = C_ActionBar and C_ActionBar.GetActionTexture and C_ActionBar.GetActionTexture(action)
                or (GetActionTexture and GetActionTexture(action))
            -- a macro with no icon of its own (the red question mark) shows the spell it casts
            if (not tex or tex == 134400 or (type(tex) == "string" and tex:find("QuestionMark"))) and C_Spell
                and C_Spell.GetSpellTexture then
                local name = ActionSpell(action)
                tex = (name and C_Spell.GetSpellTexture(name)) or tex
            end
            b.icon:SetTexture(tex)
            local usable, noMana
            if C_ActionBar and C_ActionBar.IsUsableAction then usable, noMana = C_ActionBar.IsUsableAction(action)
            elseif IsUsableAction then usable, noMana = IsUsableAction(action) end
            if usable then b.icon:SetVertexColor(1, 1, 1)
            elseif noMana then b.icon:SetVertexColor(0.5, 0.5, 1)
            else b.icon:SetVertexColor(0.4, 0.4, 0.4) end
            -- the cooldown, global cooldown included, applied exactly as Blizzard's own buttons do it
            -- (ActionButton_UpdateCooldown): the info goes in whole, so its sealed times are never tested here
            if C_ActionBar and C_ActionBar.GetActionCooldown then
                local cd = C_ActionBar.GetActionCooldown(action)
                local charges = C_ActionBar.GetActionCharges and C_ActionBar.GetActionCharges(action)
                -- first the duration object, which carries sealed times untouched (works in a fight); else
                -- Blizzard's own function, which works out of one
                local viaDuration = C_ActionBar.GetActionCooldownDuration and b.cd.SetCooldownFromDurationObject
                    and pcall(function()
                        b.cd:SetCooldownFromDurationObject(C_ActionBar.GetActionCooldownDuration(action))
                    end)
                if viaDuration then
                    b.cdVia = "duration"
                elseif ActionButton_ApplyCooldown then
                    b.cdVia = "blizzard"
                    ActionButton_ApplyCooldown(b.cd, cd, b.chargeCd, charges)
                elseif cd then
                    b.cd:SetCooldown(cd.startTime, cd.duration)
                end
                if b.places and b.places.caster and b.places.caster.rank == 1 then pcall(ns.CooldownSeen, b, cd) end
            end
        end
        pcall(ns.ApplyRange, b.key, action)
    end
end

-- Out of range, as the default bars show it (30 Nov 2026, Luke: "indicating when the target is in range or not like
-- the default UI does"): the key turns red, and a slot with no key shows a dot, red out of range, hidden when the
-- game makes no range check (no target, or a spell with no range). Blizzard's buttons ask the game for range news
-- per slot (C_ActionBar.EnableActionRangeCheck) and get ACTION_RANGE_CHECK_UPDATE (slot, inRange, checksRange);
-- their parked buttons turn that off when hidden, so the ring asks for each slot it shows once, and again only
-- after the bars change (ns.RangeReset). (30 Nov: asking on every update lagged the game, hypothesis: the request
-- answers synchronously, and each answer recoloured the buttons, which asked again.)
ns.range, ns.rangeOn = {}, {}
function ns.RangeReset() ns.rangeOn = {} end
local RANGE_DOT = "\226\151\143"          -- "●", Blizzard's RANGE_INDICATOR
local RANGE_RED = { 1, 0.1, 0.1 }         -- Blizzard's RED_FONT_COLOR
function ns.ApplyRange(key, action)
    if not (key and action) then return end
    if not ns.rangeOn[action] and C_ActionBar and C_ActionBar.EnableActionRangeCheck then
        ns.rangeOn[action] = true
        local d = char and char.diag
        if d then d.rangeAsks = (d.rangeAsks or 0) + 1 end
        C_ActionBar.EnableActionRangeCheck(action, true)
    end
    local r = ns.range[action]
    local checks, out = r and r.checks, r and r.checks and not r.inRange
    local text = key:GetText()
    if text == nil or text == "" or text == RANGE_DOT then
        if checks then key:SetText(RANGE_DOT) elseif text == RANGE_DOT then key:SetText("") end
    end
    if out then key:SetTextColor(RANGE_RED[1], RANGE_RED[2], RANGE_RED[3]) else key:SetTextColor(1, 1, 1) end
end

--- ACTION_RANGE_CHECK_UPDATE: keep the slot's range and recolour the ring's buttons and echoes on that slot.
local inRangeEvent
function ns.OnRange(slot, inRange, checks)
    if not slot or inRangeEvent then return end
    -- WildringChar.diag.range: events seen and how many came sealed (a sealed value can't be tested, so those
    -- leave the colour as it was); /wildring debug can show whether range news reaches the ring in a fight
    local d = char and char.diag
    if d then
        d.range = d.range or { events = 0, sealed = 0 }
        d.range.events = d.range.events + 1
        if issecretvalue and (issecretvalue(inRange) or issecretvalue(checks)) then
            d.range.sealed = d.range.sealed + 1
            return
        end
    end
    local old = ns.range[slot]
    inRange, checks = inRange and true or false, checks and true or false
    if old and old.inRange == inRange and old.checks == checks then return end   -- no change, nothing to paint
    ns.range[slot] = { inRange = inRange, checks = checks }
    inRangeEvent = true
    for _, b in ipairs(proxies) do
        local d = b.places and b.delegate
        if d and d.action == slot and b:IsShown() then pcall(ns.ApplyRange, b.key, slot) end
    end
    if ns.EchoRange then pcall(ns.EchoRange, slot) end
    inRangeEvent = false
end

------------------------------------------------------------------------------------------------ on / off
local originals = {}
-- Blizzard's first action bar, which can stay out beside the ring (12 Dec: Luke, "the option to bring back the blizz
-- ui; in our case it'll have Homeland and the first action bar": Homeland dresses that bar, so it comes back with it)
-- (one table, not two locals: the file is at Lua's 200-locals limit)
local BLIZZ_BARS = { [1] = { MainActionBar = true, MainMenuBar = true },
-- and the second (Edit Mode's Action Bar 2, the bottom-left bar), by its own switch (12 Dec: "an option for the
-- second action bar")
                     [2] = { MultiBarBottomLeft = true } }
local function Park(on)
    for _, name in ipairs(PARK) do
        local f = _G[name]
        if f and f.SetParent then
            if on and not (char and ((char.blizzBar and BLIZZ_BARS[1][name]) or (char.blizzBar2 and BLIZZ_BARS[2][name]))) then
                if not originals[f] then originals[f] = f:GetParent() end
                f:SetParent(parked)
                if (BLIZZ_BARS[1][name] or BLIZZ_BARS[2][name]) and f.SetAlpha then f:SetAlpha(1) end  -- faded while out
            elseif originals[f] then
                f:SetParent(originals[f])
                originals[f] = nil
            end
        end
    end
end
ns.Park = Park

--- Keeps one of Blizzard's first two action bars out beside the ring, or parks it again. Out of combat only.
---@param v boolean true to keep the bar out
---@param which number|nil 2 for the second bar; anything else is the first
---@return boolean false if a fight stopped it
function ns.SetBlizzBar(v, which)
    if InCombatLockdown() then
        print("|cffa8d39fWildring|r: after this fight")
        return false
    end
    char[which == 2 and "blizzBar2" or "blizzBar"] = v and true or nil
    if not char.off and not ns.editing then Park(true) end
    return true
end

--- The cog's action-bar token: steps none, the first bar, the first two, and back to none.
---@return boolean false if a fight stopped it
function ns.CycleBlizzBars()
    local one, two = char.blizzBar, char.blizzBar2
    if one and two then
        return ns.SetBlizzBar(false, 1) and ns.SetBlizzBar(false, 2)
    elseif one then
        return ns.SetBlizzBar(true, 2)
    end
    return ns.SetBlizzBar(true, 1) and ns.SetBlizzBar(false, 2)
end

-- Bars 1 and 2 are yours (12 Dec: Luke, "Wildring doesn't change, but the user has the option to pull the spells
-- they want to bars 1 and 2, which they now have the option to display"): the ring, arrange mode and the key
-- suggestions take their spells and keys from bars 3 and up, and what you put on bars 1 and 2 stays off the ring.
-- A druid keeps bar 1, the only bar the game turns over with the form (cat, bear and moonkin pages); so do a
-- warrior (stances) and a rogue (stealth), whose bar 1 pages the same way.
ns.PAGED = { DRUID = true, WARRIOR = true, ROGUE = true }

--- Whether a bar is the player's own, left alone by the ring. Only once the ring's spells have moved off it.
---@param bi number the bar's place in BARS (1 the main bar, 2 the bottom-left)
---@return boolean
function ns.OwnBar(bi)
    if not (char and char.barsMoved) or (bi ~= 1 and bi ~= 2) then return false end
    return bi == 2 or not (UnitClass and ns.PAGED[select(2, UnitClass("player"))])
end

--- Whether an action slot is on one of the player's own bars (the main bar's caster page for bar 1).
---@param slot number
---@return boolean
function ns.OwnSlot(slot)
    for bi = 1, 2 do
        if ns.OwnBar(bi) then
            local bar = BARS[bi]
            for n = 1, bar[2] do
                local d = _G[bar[1] .. n]
                if (bi == 1 and n or (d and d.action)) == slot then return true end
            end
        end
    end
    return false
end

--- Moves the ring's spells and keys off bars 1 and 2, once per character: bar 1's slot n to bar 3's slot n, bar
-- 2's to bar 4's, each key with its spell (and a key on an empty slot to the matching empty one). A taken slot is
-- never overwritten: the spell goes to the first empty slot on bars 3 and up instead. If one can't move (no empty
-- slot), it stays, chat says so, and the ring keeps reading bars 1 and 2 until a later login finds room, so nothing
-- drops off the ring. A druid's, warrior's or rogue's bar 1 stays. Out of combat; a fight puts it off until the fight ends.
---@return number how many spells moved
function ns.MoveBars()
    if not char or char.barsMoved or char.off or not UnitClass or not PickupAction or not PlaceAction then return 0 end
    if InCombatLockdown() then ns.moveBarsDue = true return 0 end
    ns.moveBarsDue = nil
    local druid = ns.PAGED[select(2, UnitClass("player"))]   -- bar 1 pages with the form: it stays
    local spots, free = {}, {}                           -- bar 3's and bar 4's slots by source; every empty slot
    for bi = 3, #BARS do
        local bar = BARS[bi]
        for n = 1, bar[2] do
            local d = _G[bar[1] .. n]
            if d and d.action then
                local spot = { slot = d.action, command = bar[3] .. n }
                if bi <= 4 then spots[(bi - 2) * 100 + n] = spot end   -- bar 1's n is bar 3's n; bar 2's, bar 4's
                free[#free + 1] = spot
            end
        end
    end
    local moved, stuck = {}, 0
    for bi = druid and 2 or 1, 2 do
        local bar = BARS[bi]
        for n = 1, bar[2] do
            local d = _G[bar[1] .. n]
            local slot, command = bi == 1 and n or (d and d.action), bar[3] .. n
            local keys = { GetBindingKey(command) }
            local to = spots[bi * 100 + n]
            if slot and Filled(slot) then
                if not to or Filled(to.slot) then
                    to = nil
                    for _, f in ipairs(free) do                   -- an empty slot with no key first
                        if not Filled(f.slot) and not GetBindingKey(f.command) then to = f break end
                    end
                    for _, f in ipairs(to and {} or free) do if not Filled(f.slot) then to = f break end end
                end
                if to then
                    ClearCursor()
                    PickupAction(slot)
                    PlaceAction(to.slot)
                    ClearCursor()
                    moved[#moved + 1] = ActionSpell(to.slot) or "?"
                    for _, k in ipairs(keys) do SetBinding(k, to.command) end
                else
                    stuck = stuck + 1
                end
            elseif to and #keys > 0 and not GetBindingKey(to.command) and not Filled(to.slot) then
                for _, k in ipairs(keys) do SetBinding(k, to.command) end
            end
        end
    end
    SaveBindings(CHARACTER_BINDINGS or 2)
    char.keysOwn = true                                  -- Moonwater stops re-binding its layout at login
    local say = "|cffa8d39fWildring|r: "
    if stuck > 0 then
        print(say .. ("%d spell%s on bars 1 and 2 had no empty slot on bars 3 and up, so the ring still reads bars 1 and 2 for now. Free a slot and it moves at your next login."):format(stuck, stuck == 1 and "" or "s"))
    else
        char.barsMoved = 1
        print(say .. (druid and "bar 2 is yours now" or "bars 1 and 2 are yours now")
            .. (#moved > 0 and (": the ring's spells and keys moved to bars 3 and 4 (" .. table.concat(moved, ", ") .. ")") or "")
            .. ". Fill them as you like; /wildring bar and bar2 show them.")
    end
    return #moved
end

-- The bag slots come back while your bags are open (5 Dec: Luke, "Can't add new bag": they sit on BagsBar, which is
-- parked). Out of combat only; it goes away again when the last bag closes.
do
    local BAG_FRAMES = { "ContainerFrameCombinedBags" }
    for i = 1, 13 do BAG_FRAMES[#BAG_FRAMES + 1] = "ContainerFrame" .. i end
    --- Whether any of your bags is open.
    local function BagsOpen()
        for _, n in ipairs(BAG_FRAMES) do
            local f = _G[n]
            if f and f.IsShown and f:IsShown() then return true end
        end
        return false
    end
    --- Brings the bag bar back while a bag is open, and parks it again once none is.
    function ns.BagSlots()
        local f = _G.BagsBar
        if not f or not char or char.off or InCombatLockdown() then return end
        if BagsOpen() then
            if originals[f] then
                f:SetParent(originals[f])
                originals[f] = nil
            end
        elseif not originals[f] and f:GetParent() ~= parked then
            originals[f] = f:GetParent()
            f:SetParent(parked)
        end
    end
    for _, n in ipairs(BAG_FRAMES) do
        local f = _G[n]
        if f and f.HookScript then
            f:HookScript("OnShow", function() ns.BagSlots() end)
            f:HookScript("OnHide", function() ns.BagSlots() end)
        end
    end
end

local pending
--- Switches between the ring and the default interface. Waits for the end of a fight if you're in one.
function ns.Set(on)
    if InCombatLockdown() then
        pending = on
        print("|cffa8d39fWildring|r: after this fight")
        return
    end
    char.off = not on
    if on then
        pcall(ns.KeysToTopRanks)                         -- keys on the top ranks, before the ring is laid out
        Layout()
        SetupTokens()
        pcall(ns.SetupFan)
        pcall(ns.SetupPocket)
        ns.FanAlpha()
        Park(true)
        header:Show()
        art:Show()
        ns.keyf:Show()
        bell:Show()
        ns.goldBell:Show()
        ns.UpdateGoldBell()
        ns.PaintBell("gold")
        ns.PaintBell("blue")
        head:Show()
        ns.UpdateHead()
        ns.XpFade(true)
        ns.Minimap()
        ns.AuraFrames(true)
        ns.Tracker(true)
        ns.Doll(true)
        living:Show()
        RegisterStateDriver(header, "combat", COMBAT_STATES)
        t = UnitAffectingCombat("player") and Closing() or 0
        goal = t
        opNow = 2 * OpSetting(t > 0 and "fight" or "rest")    -- before the beads are drawn
        Place(t)
        ns.ScanAuras()
        ns.UpdateArcs()
        ns.UpdateButtons()
        ns.Refresh()
    else
        UnregisterStateDriver(header, "combat")
        header:Hide()
        art:Hide()
        ns.keyf:Hide()
        bell:Hide()
        ns.goldBell:Hide()
        head:Hide()
        ns.XpFade(false)
        ns.Minimap()
        ns.AuraFrames(false)
        ns.Tracker(false)
        ns.Doll(false)
        living:Hide()
        ns.SyncCancels()
        Park(false)
    end
end

function Wildring_Toggle() ns.Set(char.off) end

-- The XP bar: faint at rest, rising while the mouse rests on it (ns.DwellStep). Off puts it back to full.
-- This frame also moves the other faded parts' dwell, the bellflower's glow-up, the XP bar's glint and the
-- bellflower's sparkle: all of them run only while the ring is on.
local xpFader = CreateFrame("Frame")
xpFader:Hide()
do
    -- The XP bar's glint (12 Dec, Luke: "I don't want the xp bar to be easier to see but I do want the user to know
    -- it's there to mouse over"): about once a minute, out of a fight, a small light slides along the bar. Its own
    -- frame, so the bar's faintness doesn't dim it; the bar itself stays at XP_REST.
    local glint = CreateFrame("Frame", "WildringGlint", UIParent)
    glint:SetFrameStrata("HIGH")
    glint:EnableMouse(false)
    glint:SetSize(48, 24)
    glint.tex = Tex(glint, "glow", "OVERLAY")
    glint.tex:SetAllPoints()
    glint.tex:SetBlendMode("ADD")
    glint.tex:SetVertexColor(1, 0.9, 0.6)
    glint:Hide()
    ns.glint = glint
    local glintWait = 0

    --- The bar the glint runs along: the first XP bar on screen, or nil.
    local function GlintBar()
        for _, name in ipairs(XPBARS) do
            local f = _G[name]
            if f and f.IsVisible and f:IsVisible() and (f:GetWidth() or 0) > 0 then return f end
        end
    end

    xpFader:SetScript("OnUpdate", function(self, dt)
        local D = ns.DWELL
        local was = ns.reveal.k
        ns.RevealStep(dt)
        if ns.reveal.k > 0 or was > 0 then pcall(ns.Refresh) end
        for _, name in ipairs(ns.FADED) do
            local f = _G[name]
            if f and f.SetAlpha and (name ~= "MinimapCluster" or char.minimap) then
                local rest = name == "MinimapCluster" and (char.mapAlpha or 0.6) or XP_REST
                ns.DwellStep(name, f.IsMouseOver and f:IsMouseOver(), dt)
                f:SetAlpha(ns.DwellAlpha(name, rest))
            end
        end
        ns.DwellStep("cog", moon:IsMouseOver(), dt, tokens:IsShown())
        ns.CogAlpha()
        ns.DwellStep("fan", ns.fanMoon:IsMouseOver(), dt, ns.FanOpen())
        ns.FanAlpha()
        ns.DwellStep("pocket", ns.PocketOver(), dt)
        ns.PocketAlpha()
        ns.BlizzBarsAlpha(dt)

        -- the glint: waits a minute, then slides left to right, fading in and out
        if glint.t then
            glint.t = glint.t + dt
            local bar, p = GlintBar(), glint.t / D.glintTime
            if p >= 1 or not bar then
                glint.t = nil
                glint:Hide()
            else
                glint:ClearAllPoints()
                glint:SetPoint("CENTER", bar, "LEFT", bar:GetWidth() * p, 0)
                glint:SetAlpha(math.sin(math.pi * p) * 0.8)
            end
        else
            glintWait = glintWait + dt
            if glintWait >= D.glintEvery then
                glintWait = 0
                local bar = GlintBar()
                if bar and not InCombatLockdown() and not bar:IsMouseOver() then
                    glint.t = 0
                    glint:SetAlpha(0)
                    glint:Show()
                end
            end
        end

        ns.Pollen(dt)
    end)
end
function ns.XpFade(on)
    xpFader:SetShown(on)
    if not on then
        for _, name in ipairs(ns.FADED) do local f = _G[name] if f and f.SetAlpha then f:SetAlpha(1) end end
        for _, f in pairs(ns.BlizzBarFrames()) do f:SetAlpha(1) end
    end
end

-- Blizzard's bars 1 and 2, when you bring them out, rest faint and come up while the mouse rests on them, like the
-- other faded parts (13 Dec, Luke: "opacity control the Blizzard bars and bloom up to full on full hover-over ...
-- lowered the opacity of what remains, where the UI owner can put it back as they like"). Only their opacity: never
-- their place (moving them from an addon tainted Edit Mode, 12 Dec). Full while Edit Mode is open; full again when
-- they're tucked away.
--- The opacity of Blizzard's bars at rest (WildringChar.blizzAlpha).
function ns.BlizzRest() return char and char.blizzAlpha or ns.DWELL.barRest end
--- Blizzard's first and second bars that are out now: { [1] = frame, [2] = frame }.
function ns.BlizzBarFrames()
    local out = {}
    if char and char.blizzBar then out[1] = _G.MainActionBar or _G.MainMenuBar end
    if char and char.blizzBar2 then out[2] = _G.MultiBarBottomLeft end
    return out
end
--- Moves the bars' dwell on by dt and sets their opacity.
function ns.BlizzBarsAlpha(dt)
    for i, f in pairs(ns.BlizzBarFrames()) do
        if f.SetAlpha then
            if ns.editing then
                f:SetAlpha(1)
            else
                ns.DwellStep("blizzBar" .. i, f.IsMouseOver and f:IsMouseOver(), dt)
                f:SetAlpha(ns.DwellAlpha("blizzBar" .. i, ns.Op(ns.BlizzRest())))
            end
        end
    end
end

--- The bellflower's pollen: from login until you first point at it, soft motes drift down from it and fade, at
--- half strength; none start in a fight. Pointing at it stops them for the session (and glows everything up).
function ns.Pollen(dt)
    local bell, D = ns.bell, ns.DWELL
    for _, m in ipairs(bell.motes) do
        if m.t then
            m.t = m.t + dt
            local p = m.t / D.glitterLife
            if p >= 1 then
                m.t = nil
                m:Hide()
            else
                m:ClearAllPoints()
                m:SetPoint("CENTER", bell, "CENTER", m.dx + 6 * math.sin(m.t * 2.5 + m.dx), -D.glitterDrop * p)
                m:SetAlpha(D.glitterAlpha * math.sin(math.pi * p))
            end
        end
    end
    bell.pollen:SetShown(bell:IsShown())
    if ns.bellTouched or not bell:IsShown() or InCombatLockdown() then return end
    ns.pollenWait = (ns.pollenWait or 0) + dt
    if ns.pollenWait < D.glitterEvery then return end
    ns.pollenWait = 0
    local free
    for _, m in ipairs(bell.motes) do if not m.t then free = m break end end
    if not free and #bell.motes < D.glitterMax then
        free = Tex(bell.pollen, "glow", "OVERLAY")
        free:SetBlendMode("ADD")
        bell.motes[#bell.motes + 1] = free
    end
    if not free then return end
    local w = bell:GetWidth() or 20
    local r = math.random()
    free:SetVertexColor(1, 0.92 - 0.12 * r, 0.55 + 0.4 * r)      -- pollen gold to fae pale green
    local size = (0.22 + 0.16 * math.random()) * w
    free:SetSize(size, size)
    free.dx = (math.random() - 0.5) * w * 0.8
    free.t = 0
    free:SetAlpha(0)
    free:Show()
end

-- Blizzard's own buff and debuff frames, moved to just under you inside the ring. In combat this client refuses
-- aura reads from addons ("Auras cannot be accessed when secret", Manabloom 9 Nov), so Wildring's own leaves,
-- flowers and thorns hold still in a fight; Blizzard's frames don't, and collapsed they show the short buffs
-- (your HoTs, procs) and fold the long ones away. Placed out of combat only; held there if Edit Mode moves them;
-- switching off puts back the points they had.
-- Your target's frame too, at the top inside the ring, for your DoTs on it (28 Nov), which only Blizzard's frame
-- can show live in a fight. Each: the frame's point, and where it goes, as shares of the height. The buffs and
-- debuffs join your unit (28 Nov): rows just under your head and numbers. Blizzard's buff frame lines its icons
-- up against its right edge, so it's placed by its TOPRIGHT, the row ending past your numbers.
-- The two sides match the ring's (29 Nov): your buffs (heals over time, procs) on the right, the side that keeps
-- you alive, under your numbers; debuffs on the left, the fight's side, their row ending just left of your head so
-- the newest sit next to you (Blizzard's frame lines icons up against its right edge).
local AURA_AT = {
    BuffFrame = { "TOPRIGHT", 0.12, -0.035, unit = true },       -- offsets from your head (UnitPos)
    DebuffFrame = { "TOPRIGHT", -0.035, 0.02, unit = true },
    TargetFrame = { "CENTER", 0, 0.23 },
}
local auraHome, auraHooked, auraPlacing = {}, {}, false
local function PlaceAura(f, at)
    auraPlacing = true
    f:ClearAllPoints()
    local ux, uy = 0, 0
    if at.unit then ux, uy = ns.UnitPos() end
    f:SetPoint(at[1], UIParent, "CENTER", (ux + at[2]) * H, (uy + at[3]) * H)
    auraPlacing = false
end
function ns.AuraFrames(on)
    if InCombatLockdown() then return end
    for name, at in pairs(AURA_AT) do
        local f = _G[name]
        if f and f.GetNumPoints then
            if on then
                if not auraHome[f] then
                    local pts = {}
                    for i = 1, f:GetNumPoints() do pts[i] = { f:GetPoint(i) } end
                    auraHome[f] = pts
                end
                if not auraHooked[f] then
                    auraHooked[f] = true
                    -- held where the ring puts it, unless you move it yourself (28 Nov: the hold snapped the target
                    -- frame back while Luke dragged it in Edit Mode). A move in Edit Mode frees that frame for good.
                    hooksecurefunc(f, "SetPoint", function(self)
                        if auraPlacing or not char or char.off or InCombatLockdown() then return end
                        if EditModeManagerFrame and EditModeManagerFrame:IsShown() then
                            char.auraFree = char.auraFree or {}
                            char.auraFree[name] = true
                            return
                        end
                        if char.auraFree and char.auraFree[name] then return end
                        PlaceAura(self, at)
                    end)
                end
                if not (char.auraFree and char.auraFree[name]) then PlaceAura(f, at) end
            elseif auraHome[f] then
                auraPlacing = true
                f:ClearAllPoints()
                for _, pt in ipairs(auraHome[f]) do f:SetPoint(unpack(pt)) end
                auraPlacing = false
                auraHome[f] = nil
            end
        end
    end
end

-- The minimap: parked with the rest by default; switched on (for herbing and mining, where its tracking dots are
-- the point) it stays, translucent at rest and full under the mouse, like the XP bar.
function ns.Minimap()
    local f = MinimapCluster
    if not f or InCombatLockdown() then return end
    if char.off or char.minimap then
        if ns.mapParent then f:SetParent(ns.mapParent) ns.mapParent = nil end
        if char.off then f:SetAlpha(1) end
    else
        if not ns.mapParent then ns.mapParent = f:GetParent() end
        f:SetParent(parked)
    end
end

-- A small panel (click the white bellflower, or /wildring options): the ring's opacity, the minimap and its opacity.
local panel
function ns.TogglePanel()
    if not panel then
        panel = CreateFrame("Frame", "WildringPanel", UIParent)
        panel:SetFrameStrata("DIALOG")
        panel:EnableMouse(true)
        -- to the right of centre, under the minimap: the top-centre is where the target frame sits (28 Nov: the
        -- panel opened right over it)
        panel:SetPoint("CENTER", UIParent, "CENTER", 0.22 * UIParent:GetWidth(), 0.12 * UIParent:GetHeight())
        local bg = panel:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.05, 0.05, 0.12, 0.88)
        local line = panel:CreateTexture(nil, "BORDER")
        line:SetColorTexture(0.84, 0.87, 0.94, 0.7)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT")
        line:SetPoint("TOPRIGHT")
        local y, rows = -10, {}
        local function Slider(label, lo, hi, get, set, step)
            step = step or 0.05
            local name = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            name:SetPoint("TOPLEFT", 12, y)
            name:SetText(label)
            local readout = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            readout:SetPoint("TOPRIGHT", -12, y)
            local sl = CreateFrame("Slider", nil, panel)
            sl:SetOrientation("HORIZONTAL")
            sl:SetSize(216, 16)
            sl:SetPoint("TOPLEFT", 12, y - 20)
            sl:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
            sl:SetMinMaxValues(lo, hi)
            sl:SetValueStep(step)
            if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
            local track = sl:CreateTexture(nil, "BACKGROUND")
            track:SetColorTexture(0.84, 0.87, 0.94, 0.35)
            track:SetHeight(2)
            track:SetPoint("LEFT")
            track:SetPoint("RIGHT")
            sl:SetScript("OnValueChanged", function(_, v)
                v = math.floor(v / step + 0.5) * step
                readout:SetText(("%d%%"):format(math.floor(v * 100 + 0.5)))
                if not panel.quiet then set(v) end
            end)
            sl.Refresh = function() sl:SetValue(get()) end
            rows[#rows + 1] = sl
            y = y - 46
            return sl
        end
        local function Toggle(label, get, set)
            local b = CreateFrame("Button", nil, panel)
            b:SetSize(216, 18)
            b:SetPoint("TOPLEFT", 12, y)
            b.box = b:CreateTexture(nil, "BORDER")
            b.box:SetSize(12, 12)
            b.box:SetPoint("LEFT")
            b.box:SetColorTexture(0.84, 0.87, 0.94, 0.3)
            b.mark = b:CreateTexture(nil, "ARTWORK")
            b.mark:SetSize(8, 8)
            b.mark:SetPoint("CENTER", b.box)
            b.mark:SetColorTexture(0.84, 0.87, 0.94, 1)
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            b.text:SetPoint("LEFT", b.box, "RIGHT", 6, 0)
            b.text:SetText(label)
            b:SetScript("OnClick", function() set(not get()) panel.Refresh() end)
            b.Refresh = function() b.mark:SetShown(get() and true or false) end
            rows[#rows + 1] = b
            y = y - 26
            return b
        end
        -- the ring's opacity: one slider out of combat, one in combat, each previewing its own look as it moves
        local opHead = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        opHead:SetPoint("TOPLEFT", 12, y)
        opHead:SetText("Ring opacity (100% = as under the mouse)")
        y = y - 20
        local function OpSlider(label, key, state)
            return Slider(label, OP_MIN, 1, function() return OpSetting(state) end, function(v)
                char[key] = v
                ns.PreviewOpacity(state)
            end)
        end
        panel.restSlider = OpSlider("Out of combat", "opRest", "rest")
        panel.combatSlider = OpSlider("In combat", "opFight", "fight")
        panel.minimap = Toggle("Minimap (for herbs and ore)", function() return char.minimap end, function(v)
            if InCombatLockdown() then print("|cffa8d39fWildring|r: after this fight") return end
            char.minimap = v
            ns.Minimap()
        end)
        panel.mapSlider = Slider("Minimap at rest", 0.2, 1, function() return char.mapAlpha or 0.6 end,
            function(v) char.mapAlpha = v end)
        panel.blizzBar = Toggle("Blizzard's first action bar", function() return char.blizzBar end, function(v)
            ns.SetBlizzBar(v)
        end)
        panel.blizzBar2 = Toggle("Blizzard's second action bar", function() return char.blizzBar2 end, function(v)
            ns.SetBlizzBar(v, 2)
        end)
        -- the lining under a lace look: a click steps Full, Blend, Fades in a fight, Off (2 Dec)
        do
            local b = CreateFrame("Button", nil, panel)
            b:SetSize(216, 18)
            b:SetPoint("TOPLEFT", 12, y)
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            b.text:SetPoint("LEFT")
            b:SetScript("OnClick", function()
                local now = char.lining or "full"
                for i, m in ipairs(LINING_MODES) do
                    if m == now then char.lining = LINING_MODES[i % #LINING_MODES + 1] break end
                end
                ns.Refresh()
                panel.Refresh()
            end)
            b.Refresh = function()
                local s = ns.ChooseSkin()
                b.text:SetText(("Lace lining: %s%s"):format(LINING_LABEL[char.lining or "full"],
                    (s and s.lining) and "" or " (this look has none)"))
            end
            rows[#rows + 1] = b
            panel.lining = b
            y = y - 26
        end
        -- the ring's height, -20% to +10% of the screen (moving it re-places the secure buttons: out of combat)
        panel.liftSlider = Slider("Ring height", -0.2, 0.1, function() return char.lift or LIFT_DEFAULT end, function(v)
            if InCombatLockdown() then return end
            char.lift = v
            Layout()
            SetupTokens()
            Place(t)
            ns.AuraFrames(true)                          -- your buffs move with your unit
            ns.Refresh()
        end, 0.01)
        -- how far the crescents close in a fight: 0% stays at the edges, 100% the full circle (out of combat).
        -- Its shape, not its opacity (28 Nov: "Ring in a fight" read as if it were the combat opacity).
        panel.fightSlider = Slider("How far it closes in combat", 0, 1, function() return Closing() end, function(v)
            if InCombatLockdown() then return end
            char.closing = v
            Layout()
            SetupTokens()
            Place(t)
            ns.Refresh()
        end, 0.01)
        -- the moon's fan and the pocket bar beside it: their resting opacity, and the lock on their icons
        panel.fanSlider = Slider("Moon at rest", 0.05, 1, ns.FanRest, function(v)
            char.fanAlpha = v
            ns.FanAlpha()
        end)
        panel.pocketSlider = Slider("Pocket bar at rest", 0.05, 1, ns.PocketRest, function(v)
            char.pocketAlpha = v
            ns.PocketAlpha()
        end)
        panel.blizzSlider = Slider("Blizzard bars at rest", 0.05, 1, ns.BlizzRest, function(v)
            char.blizzAlpha = v
        end)
        panel.lock = Toggle("Lock the cog, the moon and the pocket", ns.FanLocked, function() ns.ToggleLock() end)
        -- arrange mode: keys and spells, out of combat (28 Nov: "do need to be able to re-arrange keybinds")
        panel.arrange = Toggle("Arrange keys and spells", function() return ns.arranging end, function(v)
            ns.Arrange(v)
            if ns.arranging then panel:Hide() end
        end)
        panel:SetSize(240, -y + 4)
        function panel.Refresh()
            panel.quiet = true
            for _, r in ipairs(rows) do r.Refresh() end
            panel.quiet = false
        end
        table.insert(UISpecialFrames, "WildringPanel")       -- Escape closes it
        panel:Hide()
    end
    if panel:IsShown() then panel:Hide() return end
    panel.Refresh()
    panel:Show()
end

--- Edit Mode: while it's open Wildring steps aside (28 Nov: "no way to edit default frames"), bringing back
-- everything it parked and letting go of the frames it holds, so they can all be moved; anything moved there stays
-- where you put it (the hold frees it). Closing Edit Mode tucks the rest away again. Never in a fight (Edit Mode
-- can't open in one anyway).
function ns.StepAside(open)
    if InCombatLockdown() or not char or char.off then return end
    ns.editing = open
    if open then
        Park(false)
        ns.AuraFrames(false)
        ns.Doll(false)
        if MinimapCluster and ns.mapParent then MinimapCluster:SetParent(ns.mapParent) end
        ns.Tracker(false)
    else
        Park(true)
        ns.Minimap()
        ns.AuraFrames(true)
        ns.Tracker(true)
        ns.Doll(true)
    end
end
if EditModeManagerFrame and EditModeManagerFrame.HookScript then
    EditModeManagerFrame:HookScript("OnShow", function() ns.StepAside(true) end)
    EditModeManagerFrame:HookScript("OnHide", function() ns.StepAside(false) end)
end

--- Blizzard's durability doll (shown by Blizzard only while gear is damaged or broken) joins your unit, just left
-- of your head (28 Nov: "repair doll is gone"; Forever stacks it under the minimap, which is parked). Taken out of
-- the minimap's stack as Stillwater does it; put back when Wildring is off.
local dollHome
function ns.Doll(on)
    local d = DurabilityFrame
    if not d or InCombatLockdown() then return end
    if on then
        if not dollHome then dollHome = { parent = d:GetParent(), box = d.layoutParent } end
        d.ignoreFramePositionManager = true
        if d.layoutParent and d.layoutParent.RemoveManagedFrame then pcall(d.layoutParent.RemoveManagedFrame, d.layoutParent, d) end
        d:SetParent(UIParent)
        d:ClearAllPoints()
        d:SetPoint("RIGHT", head, "LEFT", -8, 0)
    elseif dollHome then
        d.ignoreFramePositionManager = nil
        d:SetParent(dollHome.parent or UIParent)
        if dollHome.box and dollHome.box.AddManagedFrame then pcall(dollHome.box.AddManagedFrame, dollHome.box, d) end
        dollHome = nil
    end
end

--- The Quests token: brings the quest tracker back from where it's parked, or parks it again.
function Wildring_Quests()
    ns.Tracker(not ns.trackerHidden)
end

--- Hides or shows the quest tracker. Parking it didn't hold (in game, 27 Nov: Blizzard's layout put it back), so
-- it's hidden, and kept hidden whenever Blizzard shows it again, until the Quests token or switching off.
function ns.Tracker(hide)
    local f = ObjectiveTrackerFrame
    if not f then return end
    if not ns.trackerHooked then
        ns.trackerHooked = true
        hooksecurefunc(f, "Show", function(self) if ns.trackerHidden then self:Hide() end end)
        if f.SetShown then
            hooksecurefunc(f, "SetShown", function(self, v) if v and ns.trackerHidden then self:Hide() end end)
        end
    end
    ns.trackerHidden = hide
    if hide then f:Hide() else f:Show() end
end

----------------------------------------------------------------------------------------------- events
--- Logs one Lua error or blocked action for this session into WildringChar.diag.errors: one row per message (its
--- first 200 characters), with a count, the first and last time, and whether it was in a fight. Any addon's errors
--- land here, so the game's "large number of errors" warning can be traced to its source (28 Nov). At most 30 rows.
function ns.LogError(msg)
    if not char then return end
    char.diag = char.diag or {}
    local log = char.diag.errors or {}
    char.diag.errors = log
    local key = tostring(msg):sub(1, 200)
    local row = log[key]
    local now = date("%H:%M:%S")
    if not row then
        local n = 0
        for _ in pairs(log) do n = n + 1 end
        if n >= 30 then return end
        row = { n = 0, first = now }
        log[key] = row
    end
    row.n, row.last = row.n + 1, now
    row.fight = row.fight or (InCombatLockdown() and true) or nil
end

local calmAt
local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
                     "UNIT_SPELLCAST_SUCCEEDED", "UNIT_AURA", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_HEAL_PREDICTION", "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT",
                     "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "ACTIONBAR_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_USABLE",
                     "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
                     "UPDATE_SHAPESHIFT_FORM", "SPELL_UPDATE_COOLDOWN", "PLAYER_TARGET_CHANGED", "DISPLAY_SIZE_CHANGED",
                     "UI_SCALE_CHANGED", "UPDATE_BINDINGS", "UNIT_PORTRAIT_UPDATE", "PLAYER_LEVEL_UP",
                     "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "LEARNED_SPELL_IN_TAB",
                     "ACTION_RANGE_CHECK_UPDATE", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE",
                     "CURSOR_CHANGED", "CURSOR_UPDATE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local relayoutDue
ev:SetScript("OnEvent", function(_, e, a1, _, a3)
    if e == "ACTION_RANGE_CHECK_UPDATE" then             -- (slot, inRange, checksRange)
        if char and not char.off then pcall(ns.OnRange, a1, _, a3) end
        return
    end
    if e == "ACTIONBAR_SLOT_CHANGED" or e == "ACTIONBAR_PAGE_CHANGED" or e == "UPDATE_BONUS_ACTIONBAR"
        or e == "UPDATE_SHAPESHIFT_FORM" then
        ns.RangeReset()                                  -- the bars changed: ask for range on the slots again
    end
    if e == "CURSOR_CHANGED" or e == "CURSOR_UPDATE" then
        if ns.PocketAlpha then ns.PocketAlpha() end      -- holding something: the pocket's empty slots show
        return
    end
    if e == "ADDON_LOADED" then
        if a1 ~= "Wildring" then return end
        WildringChar = WildringChar or {}
        char = WildringChar
        char.uses = char.uses or {}
        ns.Migrate(char)
        ns.char = char
        ns.ApplyClass(UnitClass and select(2, UnitClass("player")))  -- a priest's roses and flowers in place of the druid's
        -- a fresh error log each session, fed by the game's error handler (passed on unchanged)
        char.diag = char.diag or {}
        char.diag.errors = {}
        if not ns.errorHook and geterrorhandler and seterrorhandler then
            ns.errorHook = true
            local prev = geterrorhandler()
            seterrorhandler(function(msg, ...)
                pcall(ns.LogError, msg)
                return prev(msg, ...)
            end)
        end
        return
    end
    if not char then return end
    if e == "ADDON_ACTION_BLOCKED" or e == "ADDON_ACTION_FORBIDDEN" then
        pcall(ns.LogError, ("%s: %s tried %s"):format(e, tostring(a1), tostring(_)))
        return
    end
    if e == "PLAYER_ENTERING_WORLD" then
        pcall(ns.UpdateSkin, true)
        C_Timer.After(1, function()
            if not char.off then
                pcall(ns.MoveBars)                       -- once per character: the ring off bars 1 and 2
                ns.Set(true)
            end
        end)
        C_Timer.After(2, function() if ns.PlaceAuto then pcall(ns.PlaceAuto) end end)  -- Travel, Aquatic once known
        return
    end
    if e == "LEARNED_SPELL_IN_TAB" then
        C_Timer.After(0.5, function()
            if ns.PlaceAuto then pcall(ns.PlaceAuto) end
            pcall(ns.SetupFan)                           -- a new spell or rank joins the moon's fan
        end)
        return
    end
    if e == "UNIT_SPELLCAST_SUCCEEDED" then
        if a1 == "player" then
            local name = SpellName(a3)
            if name and not OUT_OF_FIGHT[name] then
                char.uses[name] = (char.uses[name] or 0) + 1
                local fu = FormUses(ns.Form())
                if fu ~= char.uses then fu[name] = (fu[name] or 0) + 1 end
            end
        end
        return
    end
    if char.off then return end
    if e == "PLAYER_REGEN_DISABLED" then
        -- a fight ends arrange mode (this event comes before the lockdown, so the buttons can still be reset)
        if ns.arranging then ns.Arrange(false) end
        calmAt = nil
        GlideTo(Closing())
        SkinSound("close")
    elseif e == "PLAYER_REGEN_ENABLED" then
        if pending ~= nil then local p = pending pending = nil ns.Set(p) return end
        if ns.moveBarsDue then                           -- the move waited for the fight to end
            if pcall(ns.MoveBars) and char.barsMoved then Layout() ns.UpdateButtons() end
        end
        pcall(ns.BagSlots)                               -- bags opened or closed in the fight
        calmAt = GetTime() + CALM
        C_Timer.After(CALM, function()
            if calmAt and GetTime() >= calmAt and not InCombatLockdown() then
                calmAt = nil
                if relayoutDue then relayoutDue = false Layout() ns.UpdateButtons() end
                GlideTo(0)
                SkinSound("open")
            end
        end)
    elseif e == "UNIT_AURA" then
        if a1 == "player" then ns.ScanAuras() end
    elseif e == "UNIT_HEALTH" or e == "UNIT_MAXHEALTH" or e == "UNIT_POWER_UPDATE" or e == "UNIT_POWER_FREQUENT" or e == "UNIT_MAXPOWER"
        or e == "UNIT_DISPLAYPOWER" or e == "UNIT_HEAL_PREDICTION" then
        if a1 == "player" then
            if e ~= "UNIT_HEAL_PREDICTION" then ns.UpdateArcs() end
            if e == "UNIT_HEALTH" or e == "UNIT_MAXHEALTH" or e == "UNIT_HEAL_PREDICTION" then ns.UpdateHealBar() end
        end
    elseif e == "CHARACTER_POINTS_CHANGED" or e == "PLAYER_TALENT_UPDATE" then
        pcall(ns.UpdateSkin)                             -- a priest's look follows the tree with the most points
    elseif e == "UPDATE_SHAPESHIFT_FORM" or e == "UPDATE_BONUS_ACTIONBAR" then
        -- a new form: its own ring (in a fight the secure snippet has moved the buttons already)
        C_Timer.After(0, function()
            pcall(ns.UpdateSkin)                         -- Shadowform: the priest's black lace
            pcall(ns.ApplyForm)
            -- the sprigs are plain textures, so they follow the new form's icons even in a fight
            if not InCombatLockdown() then Place(t) else ns.PlaceSprigs(t) ns.PlaceLiving(t) end
            ns.Refresh()
            ns.UpdateButtons()
        end)
    elseif e == "ACTIONBAR_SLOT_CHANGED" then
        if InCombatLockdown() then relayoutDue = true else Layout() Place(t) end
        C_Timer.After(0, ns.UpdateButtons)
    elseif e == "UNIT_PORTRAIT_UPDATE" or e == "PLAYER_LEVEL_UP" then
        if e == "PLAYER_LEVEL_UP" or a1 == "player" then C_Timer.After(0, ns.UpdateHead) end
    elseif e == "DISPLAY_SIZE_CHANGED" or e == "UI_SCALE_CHANGED" then
        if InCombatLockdown() then relayoutDue = true else Layout() SetupTokens() pcall(ns.SetupFan) Place(t) end
    else
        if e == "UPDATE_BINDINGS" then pcall(ns.ShiftCasters) end   -- a key you bound or freed
        C_Timer.After(0, ns.UpdateButtons)            -- after Blizzard's buttons have taken the new page
    end
end)

-- Leaves curl and turn gold as time passes, with no event to say so.
C_Timer.NewTicker(1, function() if char and not char.off then ns.ScanAuras() end end)

-- The spell you last used wears a yellow ring (28 Nov: "the last pressed keybind should highlight the relevant
-- icon in a yellow circle"). Every key press and click on an action ends in UseAction, so it's watched there.
-- The spellbook as name -> { top = highest rank, ids = { [rank or 0] = spellID } } (as Moonwater reads it: the
-- current and the older spellbook API).
function ns.Book()
    local book = {}
    local function add(name, sub, id)
        if not name then return end
        local r = sub and tonumber(sub:match("Rank (%d+)"))
        local b = book[name] or { ids = {} }
        book[name] = b
        b.ids[r or 0] = id
        if r and (not b.top or r > b.top) then b.top = r end
    end
    pcall(function()
        if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
            for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
                local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
                for j = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
                    local it = C_SpellBook.GetSpellBookItemInfo(j, Enum.SpellBookSpellBank.Player)
                    if it then add(it.name, it.subName, it.spellID or it.actionID) end
                end
            end
        elseif GetNumSpellTabs then
            local bk = BOOKTYPE_SPELL or "spell"
            for i = 1, GetNumSpellTabs() do
                local _, _, offset, n = GetSpellTabInfo(i)
                for j = offset + 1, offset + n do
                    local name, sub = GetSpellBookItemName(j, bk)
                    local _, id = GetSpellBookItemInfo(j, bk)
                    add(name, sub, id)
                end
            end
        end
    end)
    return book
end

--- The action slot a key presses (through its binding to one of the bars' buttons), or nil.
function ns.SlotForKey(key)
    local command = GetBindingAction and GetBindingAction(key)
    if not command or command == "" then return nil end
    for bi, bar in ipairs(BARS) do
        local n = command:match("^" .. bar[3] .. "(%d+)$")
        if n then
            if ns.OwnBar(bi) then return nil end
            local d = _G[bar[1] .. n]
            return d and d.action
        end
    end
end

--- Dropping something on the ring (out of combat). A spell goes in at its top rank; if it has three ranks or
-- more and you dropped it on a key ending in 3 or higher, ranks 1 and 2 go on the two keys before it with the
-- same modifiers (Wrath on 3: ranks 1 and 2 on 1 and 2; Healing Touch on Shift-3: Shift-1 and Shift-2; 28 Nov,
-- Luke's layout), but only into slots that are empty or already hold that spell. Anything else just goes in.
function ns.Drop(b)
    if InCombatLockdown() or not b.delegate or not GetCursorInfo() then return end
    local slot = b.delegate.action
    -- arrange mode, a spell dragged from the ring: the two swap places (each takes the other's key)
    if ns.dragSlot then
        local from = ns.dragSlot
        ns.dragSlot = nil
        PlaceAction(slot)
        if GetCursorInfo() then PlaceAction(from) end
        ClearCursor()
        if from ~= slot and ns.NoteUndo then ns.NoteUndo({ swap = { from, slot } }) end
        if ns.AfterMove then ns.AfterMove() end
        return
    end
    local info = { GetCursorInfo() }
    local name, id
    if info[1] == "spell" then
        for _, i in ipairs({ 4, 3, 2 }) do
            local v = info[i]
            if type(v) == "number" and SpellName(v) then id, name = v, SpellName(v) break end
        end
    end
    local pick = ns.fanPick
    ns.fanPick = nil
    if not name or (pick and pick.lower and pick.id == id) then
        PlaceAction(slot)                                -- as it is: a lower rank from the fan stays that rank
        ClearCursor()
    else
        ClearCursor()
        local book = ns.Book()[name]
        local function put(s, sid)
            if C_Spell and C_Spell.PickupSpell then C_Spell.PickupSpell(sid) else PickupSpell(sid) end
            if GetCursorInfo() then PlaceAction(s) end
            ClearCursor()
        end
        put(slot, book and book.ids[book.top or 0] or id)
        if book and book.top and book.top >= 3 and book.ids[1] and book.ids[2] then
            local pre, n = (GetBindingKey(b.command) or ""):match("^(.-)(%d)$")
            n = tonumber(n)
            if n and n >= 3 then
                for r, kn in ipairs({ n - 2, n - 1 }) do
                    local s2 = ns.SlotForKey(pre .. kn)
                    if s2 and (not Filled(s2) or ActionSpell(s2) == name) then put(s2, book.ids[r]) end
                end
            end
        end
    end
    C_Timer.After(0, function()
        if InCombatLockdown() then return end
        Layout() Place(t) ns.UpdateButtons() ns.Refresh()
    end)
end

-- Caster echoes (28 Nov: in bear and cat the caster spells on the main bar, Wrath, Moonfire, Regrowth and the
-- rest, vanished from the outer ring, because the bar pages to the form's spells; "want to be able to see
-- regrowth"). In bear and cat each one shows in its caster place as an echo: its icon, its cooldown and its key,
-- read from the caster page's own slot, faint like the ghosts, with its tooltip on hover. Not clickable (in the
-- form its key casts the form's spell); shift and it's a real button again in the same place.
local echoes = {}
local function Echo()
    local f = CreateFrame("Frame", nil, living)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if f.CreateMaskTexture then
        local m = f:CreateMaskTexture()
        m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        m:SetAllPoints()
        f.icon:AddMaskTexture(m)
    end
    f.rim = Tex(f, "rim", "OVERLAY")
    f.rim:SetAllPoints()
    f.cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    f.cd:SetAllPoints()
    -- the same key plate as the ring's buttons: black disc, silver rim, white key, on top of the faint echo at full
    -- strength (its own frame, so the echo's faintness doesn't reach it)
    f.keyf = CreateFrame("Frame", nil, f)
    f.keyf:SetAllPoints()
    f.keyf:SetFrameLevel((f:GetFrameLevel() or 1) + 5)
    f.keyf:SetIgnoreParentAlpha(true)
    f.plate = f.keyf:CreateTexture(nil, "ARTWORK")
    Skin(f.plate, "dot")
    f.plate:SetVertexColor(0.05, 0.05, 0.11)
    f.plate:SetPoint("CENTER", f, "BOTTOM", 0, 1)
    f.plateRim = f.keyf:CreateTexture(nil, "ARTWORK", nil, 1)
    Skin(f.plateRim, "rim")
    f.plateRim:SetAllPoints(f.plate)
    f.key = f.keyf:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.key:SetPoint("CENTER", f.plate, "CENTER", 0, 0)
    f.key:SetShadowColor(0, 0, 0, 1)
    f.key:SetShadowOffset(1, -1)
    if f.SetMouseMotionEnabled then f:SetMouseMotionEnabled(true) else f:EnableMouse(true) end
    f:SetScript("OnEnter", function(self)
        if not self.slot then return end
        ns.TooltipAt(self)
        GameTooltip:SetAction(self.slot)
        GameTooltip:AddLine("Shift out of form to cast it", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f:Hide()
    return f
end

--- The echoes to show in bear and cat: { slot, ang, tier, command } for each caster spell on the main bar.
function ns.BuildEchoes(list)
    for i, e in ipairs(list) do
        echoes[i] = echoes[i] or Echo()
        local f = echoes[i]
        f.slot, f.ang, f.tier, f.command = e.slot, e.ang, e.tier, e.command
    end
    for j = #list + 1, #echoes do echoes[j].slot = nil echoes[j]:Hide() end
    ns.echoes = echoes
end

--- Places the echoes for blend k, shown only in bear and cat, faint like the ghosts (full while you hover).
function ns.PlaceEchoes(k)
    local on = ns.form == "cat" or ns.form == "bear"
    for _, f in ipairs(echoes) do
        if f.slot and on then
            local s = SIZE[f.tier or 4] * H
            f:SetSize(s, s)
            f.plate:SetSize(0.026 * H, 0.026 * H)
            local hasKey = (f.key:GetText() or "") ~= ""
            f.plate:SetShown(hasKey)
            f.plateRim:SetShown(hasKey)
            f:ClearAllPoints()
            f:SetPoint("CENTER", UIParent, "CENTER", At(f.ang, k, 0))
            f:SetAlpha(hovering and 1 or Op(0.4))
            f:Show()
        else
            f:Hide()
        end
    end
end

--- An echo on this caster-page slot: its key's range colour.
function ns.EchoRange(slot)
    for _, f in ipairs(echoes) do
        if f.slot == slot and f:IsShown() then pcall(ns.ApplyRange, f.key, slot) end
    end
end

--- The echoes' icons, cooldowns and keys, read from the caster page's own slots.
function ns.UpdateEchoes()
    for _, f in ipairs(echoes) do
        if f.slot and f:IsShown() then                   -- only in bear and cat, where they show
            pcall(function()
                local tex = C_ActionBar and C_ActionBar.GetActionTexture and C_ActionBar.GetActionTexture(f.slot)
                if (not tex or tex == 134400) and C_Spell and C_Spell.GetSpellTexture then
                    local name = ActionSpell(f.slot)
                    tex = (name and C_Spell.GetSpellTexture(name)) or tex
                end
                f.icon:SetTexture(tex)
                f.key:SetText(Short(ns.shiftKey[f.slot] or (GetBindingKey(f.command))))
                ns.ApplyRange(f.key, f.slot)
                if C_ActionBar.GetActionCooldownDuration and f.cd.SetCooldownFromDurationObject then
                    f.cd:SetCooldownFromDurationObject(C_ActionBar.GetActionCooldownDuration(f.slot))
                elseif ActionButton_ApplyCooldown and C_ActionBar.GetActionCooldown then
                    ActionButton_ApplyCooldown(f.cd, C_ActionBar.GetActionCooldown(f.slot), f.cd)
                end
            end)
        end
    end
end

-- Shift + a main-bar key casts that key's caster spell from any form (29 Nov: Luke, "I can shift out of bear and
-- cat form with Entangling Roots on Shift-F, but not many of the named caster abilities"). The main bar pages with
-- the form, so in cat its keys are Claw and the rest; the caster page's slots 1-12 keep their numbers, though, and
-- using one from a form drops the form first, as Shift-F's copy of Roots on a bar that doesn't page already does.
-- Only Shift keys bound to nothing get one, as override bindings, so nothing of yours is changed or saved.
ns.shiftKey = {}
local shiftOwner, shiftButtons, shiftSig = CreateFrame("Frame"), {}, nil
function ns.ShiftCasters()
    if InCombatLockdown() or not SetOverrideBindingClick then return end
    local want, sig = {}, {}
    for n = 1, 12 do
        for _, key in ipairs({ GetBindingKey("ACTIONBUTTON" .. n) }) do
            local sk = "SHIFT-" .. key
            if not key:find("%-") and (GetBindingAction(sk) or "") == "" and Filled(n) and not want[n] then
                want[n] = sk
                sig[#sig + 1] = n .. "=" .. sk
            end
        end
    end
    sig = table.concat(sig, ",")
    if sig == shiftSig then return end                 -- setting overrides fires UPDATE_BINDINGS: no loop
    shiftSig = sig
    ClearOverrideBindings(shiftOwner)
    wipe(ns.shiftKey)
    for n, sk in pairs(want) do
        local b = shiftButtons[n]
        if not b then
            b = CreateFrame("Button", "WildringCaster" .. n, UIParent, "SecureActionButtonTemplate")
            b:SetAttribute("type", "action")
            b:SetAttribute("action", n)
            b:RegisterForClicks("AnyUp", "AnyDown")     -- Blizzard's SecureActionButton_OnClick acts on one edge itself
            shiftButtons[n] = b
        end
        SetOverrideBindingClick(shiftOwner, false, sk, "WildringCaster" .. n, "LeftButton")
        ns.shiftKey[n] = sk
    end
end

--- Keys follow the top rank (28 Nov: "by default the outer ring should have keybound the highest rank"): where a
-- spell's top rank sits on a slot with no key and a lower rank of it has one, the two swap, so that key casts the
-- top rank and the lower rank takes the unkeyed slot. The keyed slot nearest the top in rank is the one used, so
-- the lower keys keep the lower ranks. Out of combat; says in chat what moved. Caster page for the main bar.
function ns.KeysToTopRanks()
    if InCombatLockdown() or not PickupAction or not PlaceAction then return {} end
    local groups = {}
    for bi, bar in ipairs(BARS) do
        for n = 1, ns.OwnBar(bi) and 0 or bar[2] do
            local d = _G[bar[1] .. n]
            local slot = bi == 1 and n or (d and d.action)
            if slot and Filled(slot) then
                local name = ActionSpell(slot)
                if name then
                    groups[name] = groups[name] or {}
                    table.insert(groups[name], { slot = slot, rank = tonumber(ns.RankOf(slot) or "") or 0,
                                                 key = GetBindingKey(bar[3] .. n) })
                end
            end
        end
    end
    local moved = {}
    for name, g in pairs(groups) do
        local top
        for _, x in ipairs(g) do if not top or x.rank > top.rank then top = x end end
        if #g > 1 and top.rank > 0 and not top.key then
            local keyed
            for _, x in ipairs(g) do
                if x ~= top and x.key and (not keyed or x.rank > keyed.rank) then keyed = x end
            end
            if keyed then
                ClearCursor()
                PickupAction(top.slot)
                PlaceAction(keyed.slot)                  -- the top rank onto the key; the lower rank on the cursor
                PlaceAction(top.slot)                    -- the lower rank into the slot with no key
                ClearCursor()
                moved[#moved + 1] = ("%s rank %d on %s"):format(name, top.rank, Short(keyed.key))
            end
        end
    end
    if #moved > 0 then print("|cffa8d39fWildring|r: top ranks onto their keys: " .. table.concat(moved, ", ")) end
    return moved
end

--- The ring's button for a spell (its main one, not a lower rank), by name; nil if it isn't on the ring.
function ns.ButtonFor(name, alt)
    for _, b in ipairs(proxies) do
        local e = b.entry
        if e and not e.extra and (e.name == name or (alt and e.name == alt)) then return b end
    end
end

-- Any rank lights its spell (28 Nov: Wrath rank 1 on key 1 should light the Wrath on the ring, whose button is
-- the top rank on key 3): the ring is lit on the spell's own button, and on the pressed slot's if it shows.
local pressFlash
function ns.Pressed(slot)
    local ok, name = pcall(ActionSpell, slot)
    if not ok then name = nil end
    ns.pressAt = GetTime()
    for _, b in ipairs(proxies) do
        local d, e = b.delegate, b.entry
        local mine = d ~= nil and d.action == slot
        local spell = name ~= nil and e ~= nil and not e.extra and e.name == name
        -- only a button you can see wears it (a hidden lower rank's ring floated mid-screen)
        local seen = b:IsShown() and (b:GetAlpha() or 0) > 0.01 and b.cdHost:IsShown()
        local on = (mine or spell) and seen
        b.press:SetShown(on)
        b.pressGlow:SetShown(on)
    end
    pressFlash:Show()
end

-- The glow flashes bright on a press, then settles to a steady warm glow over a third of a second.
pressFlash = CreateFrame("Frame")
pressFlash:Hide()
pressFlash:SetScript("OnUpdate", function(self)
    local k = math.min(1, (GetTime() - (ns.pressAt or 0)) / 0.35)
    for _, b in ipairs(proxies) do
        if b.pressGlow:IsShown() then b.pressGlow:SetAlpha(1 - 0.5 * k) end
    end
    if k >= 1 then self:Hide() end
end)
if UseAction then hooksecurefunc("UseAction", function(slot) pcall(ns.Pressed, slot) end) end

-- A proc on a Blizzard button lights its proxy.
if ActionButtonSpellAlertManager then
    local function mark(button, on)
        for _, b in ipairs(proxies) do if b.delegate == button then b.glow:SetShown(on) end end
    end
    if ActionButtonSpellAlertManager.ShowAlert then
        hooksecurefunc(ActionButtonSpellAlertManager, "ShowAlert", function(_, button) mark(button, true) end)
    end
    if ActionButtonSpellAlertManager.HideAlert then
        hooksecurefunc(ActionButtonSpellAlertManager, "HideAlert", function(_, button) mark(button, false) end)
    end
end

----------------------------------------------------------------------------------- arranging keys and spells
-- 28 Nov: "do need to be able to re-arrange keybinds, so some UI changes to allow for that and assisted setup",
-- and "be nice if players could easily get to sensible sets of abilities". Arrange mode (the bellflower's panel, or
-- /wildring keys), out of combat only:
--   * every spell on the ring shows at full strength, its lower ranks out, and clicking casts nothing;
--   * hover a spell and press a key, with any modifiers (or Mouse 3, 4, 5): that key now casts it. Its old key
--     comes off it, and whatever the new key cast before loses it (said in chat). Delete or Backspace takes its key
--     off; Escape finishes;
--   * drag a spell onto another: they swap places, so each takes the other's key;
--   * the tray at the top: spells you know that are on no bar (drag one onto the ring or a socket), and the keys
--     with nothing on them (drop a spell there);
--   * Suggested set: the druid layout (Moonwater's layout 2, spells only) fills empty slots and gives free keys to
--     buttons with none; it never replaces anything;
--   * Undo: every change made here, newest first.
-- Keys are saved as this character's bindings, and WildringChar.keysOwn tells Moonwater to stop re-binding its
-- layout at login (the step towards retiring it, 28 Nov). Grossman et al. (2007): show the key on the command.
do
    local MODKEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
                      LMETA = true, RMETA = true, UNKNOWN = true }
    local MOUSEKEY = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }
    local undo, catcher, tray = {}, nil, nil
    local function Say(s) print("|cffa8d39fWildring|r: " .. s) end
    local function Pick(id) if C_Spell and C_Spell.PickupSpell then C_Spell.PickupSpell(id) else PickupSpell(id) end end

    --- A key with the modifiers held, in the binding's own order: ALT-CTRL-SHIFT-Q.
    function ns.Chord(key)
        local function down(f) return f ~= nil and f() end
        return (down(IsAltKeyDown) and "ALT-" or "") .. (down(IsControlKeyDown) and "CTRL-" or "")
            .. (down(IsShiftKeyDown) and "SHIFT-" or "") .. key
    end

    function ns.NoteUndo(u) undo[#undo + 1] = u end
    local function Save()
        SaveBindings(CHARACTER_BINDINGS or 2)
        char.keysOwn = true
    end

    --- What the button a binding command presses casts now (nil for an empty slot or another kind of command).
    local function SpellOn(command)
        for _, bar in ipairs(BARS) do
            local n = command and command:match("^" .. bar[3] .. "(%d+)$")
            if n then
                local d = _G[bar[1] .. n]
                return d and ActionSpell(d.action)
            end
        end
    end

    function ns.AfterKeys()
        C_Timer.After(0, function()
            ns.UpdateButtons()
            ns.Refresh()
            if ns.FillTray then ns.FillTray() end
        end)
    end
    function ns.AfterMove()
        C_Timer.After(0, function()
            if InCombatLockdown() then return end
            Layout() Place(t) ns.UpdateButtons() ns.Refresh()
            if ns.FillTray then ns.FillTray() end
        end)
    end

    --- Binds key to the ring button b: its other keys come off it, and the key leaves whatever it pressed before.
    function ns.BindKey(b, key)
        local command = b and b.command
        if not command or InCombatLockdown() then return end
        local was = GetBindingAction(key) or ""
        if was == command then return end
        undo[#undo + 1] = { key = key, was = was, command = command, keys = { GetBindingKey(command) } }
        local lost = was ~= "" and SpellOn(was)
        for _, k in ipairs({ GetBindingKey(command) }) do SetBinding(k) end
        SetBinding(key, command)
        Save()
        local name = (b.entry and b.entry.name) or SpellOn(command) or "it"
        local note = ""
        if lost and lost ~= name then
            note = GetBindingKey(was) and (" (it cast " .. lost .. ")") or (" (it cast " .. lost .. ", which now has no key)")
        end
        Say(("%s now casts %s%s"):format(Short(key), name, note))
        ns.AfterKeys()
    end

    --- Takes every key off the ring button b.
    function ns.ClearKeys(b)
        local command = b and b.command
        if not command or InCombatLockdown() then return end
        local keys = { GetBindingKey(command) }
        for _, k in ipairs(keys) do
            undo[#undo + 1] = { key = k, was = command, command = command, keys = {} }
            SetBinding(k)
        end
        if #keys > 0 then
            Save()
            Say(("%s has no key now"):format((b.entry and b.entry.name) or "it"))
            ns.AfterKeys()
        end
    end

    --- Undoes the newest change made in arrange mode: a key, a swap, or a spell the suggested set put in.
    function ns.UndoLast()
        local u = table.remove(undo)
        if not u or InCombatLockdown() then if not u then Say("nothing to undo") end return end
        if u.swap then
            ClearCursor()
            PickupAction(u.swap[2])
            PlaceAction(u.swap[1])
            if GetCursorInfo() then PlaceAction(u.swap[2]) end
            ClearCursor()
            Say("swap undone")
            ns.AfterMove()
        elseif u.placed then
            ClearCursor()
            PickupAction(u.placed)
            ClearCursor()
            Say("taken off again: " .. (u.name or "a spell"))
            ns.AfterMove()
        else
            SetBinding(u.key)
            if u.was and u.was ~= "" then SetBinding(u.key, u.was) end
            for _, k in ipairs(u.keys or {}) do SetBinding(k, u.command) end
            Save()
            Say("undone: " .. Short(u.key))
            ns.AfterKeys()
        end
    end

    function ns.ArrangeMouse(b, button)
        if MOUSEKEY[button] then ns.BindKey(b, ns.Chord(MOUSEKEY[button])) end
    end

    function ns.DragFrom(b)
        if InCombatLockdown() or not b.delegate or not b.delegate.action then return end
        ns.dragSlot = b.delegate.action
        ClearCursor()
        PickupAction(ns.dragSlot)
    end

    --- After a drag from the ring that landed nowhere: the spell goes back where it was, never off the bars.
    function ns.DragDone()
        C_Timer.After(0, function()
            local from = ns.dragSlot
            ns.dragSlot = nil
            if from and GetCursorInfo() and not InCombatLockdown() then
                PlaceAction(from)
                ClearCursor()
            end
        end)
    end

    --- Puts what's on the cursor into an empty slot (a tray socket); from the ring, it moves there.
    function ns.PlaceIn(slot)
        if InCombatLockdown() or not GetCursorInfo() then return end
        local from = ns.dragSlot
        ns.dragSlot = nil
        PlaceAction(slot)
        if GetCursorInfo() and from then PlaceAction(from) end
        ClearCursor()
        ns.NoteUndo(from and { swap = { from, slot } } or { placed = slot, name = ActionSpell(slot) })
        ns.AfterMove()
    end

    --- The hovered button's tooltip in arrange mode: its key, what the same key casts in the other forms, how to
    -- change it.
    function ns.ArrangeTip(b)
        local keys = b.command and { GetBindingKey(b.command) } or {}
        local shown = {}
        for _, k in ipairs(keys) do shown[#shown + 1] = Short(k) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(#shown > 0 and ("Key: " .. table.concat(shown, ", ")) or "No key", 1, 0.82, 0.22)
        local n = b.command and tonumber(b.command:match("^ACTIONBUTTON(%d+)$"))
        if n then                                            -- the main bar pages with the form: one key, a spell each
            local also = {}
            for _, f in ipairs({ { "caster", 0 }, { "cat", 72 }, { "bear", 96 }, { "moonkin", 108 } }) do
                local s = ActionSpell(f[2] + n)
                if s and f[1] ~= ns.form then also[#also + 1] = ("%s (%s)"):format(s, f[1]) end
            end
            if #also > 0 then GameTooltip:AddLine("The same key in other forms: " .. table.concat(also, ", "), 0.7, 0.7, 0.7, true) end
        end
        GameTooltip:AddLine("Press a key to bind it. Delete takes it off. Drag onto another spell to swap.", 0.66, 0.83, 0.62, true)
    end

    -------------------------------------------------------------------------- the suggested set
    -- The druid layout (Moonwater's layout 2, approved 18 Nov), as spells: per page, slot n of that page; a
    -- { name, rank } entry is that rank (only for spells whose lower ranks cast faster: Wrath, Healing Touch;
    -- Luke's keys of 28 Nov: 1, 2, 3 = Wrath rank 1, rank 2, top; Shift-1, 2, 3 the same for Healing Touch).
    local CAT = { "Claw", "Rake", "Ferocious Bite", "Rip", "Faerie Fire (Feral)", "Shred", "Tiger's Fury", "Prowl",
                  "Ravage", "Cower", "Pounce", "Dash" }
    local SETS = {
        DRUID = {
            pages = {
                [0] = { { "Wrath", 1 }, { "Wrath", 2 }, "Wrath", "Moonfire", "Faerie Fire", "Rejuvenation", "Regrowth",
                        "Entangling Roots", "Starfire", "Hibernate", "Nature's Grasp", "Barkskin" },
                [72] = CAT, [84] = CAT,
                [96] = { "Maul", "Swipe", "Demoralizing Roar", "Enrage", "Faerie Fire (Feral)", "Growl", "Bash",
                         "Feral Charge", "Challenging Roar", false, false, "Frenzied Regeneration" },
                [60] = { { "Healing Touch", 1 }, { "Healing Touch", 2 }, "Healing Touch" },
                -- Travel and Aquatic Form at 9 and 10 (28 Nov: "travel form on the bars ... and aquatic"); their
                -- keys stay Moonwater's Ctrl-wheel, which the ring shows on them
                [48] = { "Mark of the Wild", "Thorns", "Remove Curse", "Cure Poison", "Rebirth", "Innervate",
                         "Insect Swarm", "Hurricane", "Travel Form", "Aquatic Form" },
            },
            keys = {
                ACTIONBUTTON = { "1", "2", "3", "4", "Q", "E", "R", "F", "C", "T", "BUTTON4", "BUTTON5" },
                MULTIACTIONBAR1BUTTON = { "SHIFT-1", "SHIFT-2", "SHIFT-3" },
                MULTIACTIONBAR2BUTTON = { "SHIFT-W", "SHIFT-A", "Z", "SHIFT-Z", "B", "6", "G", "V" },
            },
        },
    }
    ns.SETS = SETS

    -- What goes on your own bars 1 and 2 when you ask (13 Dec: Luke, "give him both 1 and 2 action bars and fill
    -- with spells as appropriate"): the rare utility the ring doesn't need keys for. A fixed place per spell, so
    -- the layout is the same on every character of the class; a spell not known yet leaves its place empty for
    -- later. { name, rank } is that rank (a cheap low rank); "item:N" is an item from the bags.
    ns.OWN_SETS = {
        MAGE = {
            { { "Fireball", 1 }, { "Frostbolt", 1 }, { "Polymorph", 1 }, "Blood Fury", "Arcane Intellect",
              "Frost Armor", "Ice Armor", "Mage Armor", "Conjure Water", "Conjure Food", "Evocation", "item:6948" },
            { "Teleport: Orgrimmar", "Teleport: Undercity", "Teleport: Thunder Bluff", "Portal: Orgrimmar",
              "Portal: Undercity", "Portal: Thunder Bluff", "Slow Fall", "Remove Lesser Curse", "Dampen Magic",
              "Amplify Magic", "Detect Magic", "Arcane Brilliance" },
        },
    }

    --- Fills your own bars 1 and 2 from the class's OWN_SETS and brings both bars out. Only into an empty slot,
    -- only a spell that isn't on that bar yet, never in a fight; nothing is replaced. Returns how many it placed.
    function ns.FillOwn()
        if InCombatLockdown() then Say("after this fight") return 0 end
        local class = select(2, UnitClass("player"))
        local set = ns.OWN_SETS[class]
        if not set then Say(("no set for %s yet"):format(class and class:lower() or "your class")) return 0 end
        local book, placed = ns.Book(), 0
        for bi = 1, 2 do
            if ns.OwnBar(bi) then
                local slots = {}
                for n = 1, 12 do
                    local d = _G[BARS[bi][1] .. n]
                    slots[n] = bi == 1 and n or (d and d.action) or (60 + n)
                end
                for n, what in ipairs(set[bi]) do
                    local slot = slots[n]
                    local item = type(what) == "string" and tonumber(what:match("^item:(%d+)$"))
                    local name = type(what) == "table" and what[1] or what
                    local rank = type(what) == "table" and what[2] or nil
                    local bk = not item and book[name]
                    local id = bk and (rank and bk.ids[rank] or bk.ids[bk.top or 0] or select(2, next(bk.ids)))
                    local present = false
                    if not item then
                        for _, s2 in ipairs(slots) do
                            if Filled(s2) and ActionSpell(s2) == name then present = true break end
                        end
                    end
                    if (id or item) and not present and not Filled(slot) then
                        ClearCursor()
                        if item then (C_Item and C_Item.PickupItem or PickupItem)(item) else Pick(id) end
                        if GetCursorInfo() then
                            PlaceAction(slot)
                            placed = placed + 1
                            ns.NoteUndo({ placed = slot, name = name })
                        end
                        ClearCursor()
                    end
                end
            end
        end
        ns.SetBlizzBar(true, 1)
        ns.SetBlizzBar(true, 2)
        return placed
    end

    --- The slots you can see alongside a page: its own 12 and the two bottom bars, which don't page.
    local function Seen(page)
        local s = {}
        local own = (page == 24 or page == 48 or page == 60) and 0 or page
        for n = 1, 12 do s[#s + 1] = own + n end
        for n = 49, 72 do s[#s + 1] = n end
        for n = 25, 36 do s[#s + 1] = n end              -- bar 4, where bar 2's spells go once it's yours
        return s
    end

    -- Spells that go on the bars by themselves once learned, into their suggested-set slot: { name, slot }
    local AUTO = { DRUID = { { "Travel Form", 57 }, { "Aquatic Form", 58 } } }

    --- Puts the class's AUTO spells on their slot once you know them: only into an empty slot, only when the spell
    -- is on no bar yet, never in a fight. Returns how many it placed.
    function ns.PlaceAuto()
        if InCombatLockdown() then return 0 end
        local list = AUTO[select(2, UnitClass("player"))]
        if not list then return 0 end
        local book, placed = ns.Book(), 0
        for _, a in ipairs(list) do
            local bk = book[a[1]]
            local id = bk and (bk.ids[bk.top or 0] or select(2, next(bk.ids)))
            local onBar = false
            for slot = 1, 120 do
                if Filled(slot) and ActionSpell(slot) == a[1] then onBar = true break end
            end
            if id and not onBar and not Filled(a[2]) then
                ClearCursor()
                Pick(id)
                if GetCursorInfo() then
                    PlaceAction(a[2])
                    placed = placed + 1
                    Say(("%s is on your bottom-right bar now."):format(a[1]))
                end
                ClearCursor()
            end
        end
        -- Fishing off the main caster bar (slots 1-12) onto the first empty bottom-left slot (61-72), then 49-60
        local moved = 0
        local dests = ns.OwnBar(2) and { 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 49, 50, 51, 52, 53, 54, 55, 56,
                                          57, 58, 59, 60 }
            or { 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60 }
        for slot = 1, ns.OwnBar(1) and 0 or 12 do
            if Filled(slot) and ActionSpell(slot) == "Fishing" then
                for _, dest in ipairs(dests) do
                    if not Filled(dest) then
                        ClearCursor()
                        PickupAction(slot)
                        if GetCursorInfo() then
                            PlaceAction(dest)
                            moved = moved + 1
                            Say(("Fishing is off your main bar, on the %s bar now; Kingfisher's key and a double right-click cast it."):format(
                                dest <= 36 and "right-hand" or dest <= 60 and "bottom-right" or "bottom-left"))
                        end
                        ClearCursor()
                        break
                    end
                end
            end
        end
        if placed + moved > 0 then ns.AfterMove() end
        return placed + moved
    end

    --- Fills empty slots from the class's suggested set and gives free keys to buttons that have none. Nothing is
    -- ever replaced. Returns the spells placed and the keys given.
    function ns.Suggest()
        if InCombatLockdown() then Say("after this fight") return 0, 0 end
        local class = select(2, UnitClass("player"))
        local set = SETS[class]
        if not set then Say(("no suggested set for %s yet; drag spells from the tray instead"):format(class and class:lower() or "your class")) return 0, 0 end
        local book = ns.Book()
        local placed, given = 0, 0
        local mine2 = ns.OwnBar(2)                       -- bar 2 is yours: its part of the set goes on bar 4
        for page, list in pairs(set.pages) do
            if mine2 and page == 60 then page = 24 end
            for n, what in ipairs(list) do
                local name = type(what) == "table" and what[1] or what
                local rank = type(what) == "table" and what[2] or nil
                local bk = name and book[name]
                local id = bk and (rank and bk.top and bk.top > rank and bk.ids[rank] or (not rank and bk.ids[bk.top or 0]))
                local slot = page + n
                if id and not Filled(slot) then
                    local present = false
                    for _, s in ipairs(Seen(page)) do
                        if ActionSpell(s) == name then
                            local r = tonumber(ns.RankOf(s) or "")
                            if (rank and r == rank) or (not rank and (r == nil or r == bk.top)) then present = true break end
                        end
                    end
                    if not present then
                        ClearCursor()
                        Pick(id)
                        if GetCursorInfo() then
                            PlaceAction(slot)
                            placed = placed + 1
                            ns.NoteUndo({ placed = slot, name = name })
                        end
                        ClearCursor()
                    end
                end
            end
        end
        for prefix, keys in pairs(set.keys) do
            if mine2 and prefix == "MULTIACTIONBAR1BUTTON" then prefix = "MULTIACTIONBAR3BUTTON" end
            for n, key in ipairs(keys) do
                local command = prefix .. n
                if not GetBindingKey(command) and (GetBindingAction(key) or "") == "" then
                    SetBinding(key, command)
                    ns.NoteUndo({ key = key, was = "", command = command, keys = {} })
                    given = given + 1
                end
            end
        end
        if given > 0 then Save() end
        Say(("suggested set: %d spells into empty slots, %d free keys given. Nothing was replaced; Undo takes them back."):format(placed, given))
        ns.AfterMove()
        return placed, given
    end

    -------------------------------------------------------------------------- the tray
    local function Icon(parent, size)
        local f = CreateFrame("Button", nil, parent)
        f:SetSize(size, size)
        f.icon = f:CreateTexture(nil, "ARTWORK")
        f.icon:SetAllPoints()
        f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f.rim = f:CreateTexture(nil, "OVERLAY")
        Skin(f.rim, "rim")
        f.rim:SetAllPoints()
        f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f.label:SetPoint("TOP", f, "BOTTOM", 0, -2)
        f.label:SetShadowColor(0, 0, 0, 1)
        f.label:SetShadowOffset(1, -1)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return f
    end

    local function Btn(parent, label, fn)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(120, 20)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetColorTexture(0.84, 0.87, 0.94, 0.18)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b.text:SetText(label)
        b:SetScript("OnClick", fn)
        return b
    end

    local SKIP = { Attack = true, ["Auto Shot"] = true, Shoot = true }
    local spellIcons, sockets = {}, {}

    --- Spells in the spellbook on no bar (active ones, top rank), and the keys whose slot is empty. With lower ranks
    -- on (WildringChar.trayRanks, on unless switched off; 13 Dec, Luke: "show multiple ranks not on bars too?
    -- Toggle to enable/disable?"), each lower rank on no bar is listed too, after its top rank.
    function ns.TrayContents()
        local onBars, onRank = {}, {}
        for s = 1, 120 do
            local n = not ns.OwnSlot(s) and Filled(s) and ActionSpell(s)
            if n then
                onBars[n] = true
                onRank[n .. ":" .. tostring(ns.RankOf(s))] = true
            end
        end
        local spells = {}
        for name, bk in pairs(ns.Book()) do
            local id = bk.ids[bk.top or 0] or select(2, next(bk.ids))
            local passive = id and ((C_Spell and C_Spell.IsSpellPassive and C_Spell.IsSpellPassive(id))
                or (IsPassiveSpell and IsPassiveSpell(id)))
            if id and not onBars[name] and not passive and not SKIP[name] then spells[#spells + 1] = { name = name, id = id } end
            if id and not passive and not SKIP[name] and char.trayRanks ~= false and bk.top then
                for r, rid in pairs(bk.ids) do
                    if r > 0 and r < bk.top and not onRank[name .. ":" .. r] then
                        spells[#spells + 1] = { name = name, id = rid, rank = r }
                    end
                end
            end
        end
        table.sort(spells, function(a, b)
            if a.name ~= b.name then return a.name < b.name end
            return (a.rank or math.huge) > (b.rank or math.huge)          -- the top rank first, then down
        end)
        local open = {}
        for bi, bar in ipairs(BARS) do
            for n = 1, ns.OwnBar(bi) and 0 or bar[2] do
                local d = _G[bar[1] .. n]
                local key = GetBindingKey(bar[3] .. n)
                if d and d.action and key and not Filled(d.action) then
                    open[#open + 1] = { key = key, slot = d.action, command = bar[3] .. n }
                end
            end
        end
        return spells, open
    end

    function ns.FillTray()
        if not tray or not tray:IsShown() then return end
        local spells, open = ns.TrayContents()
        local size, gap = 30, 6
        for i, s in ipairs(spells) do
            if i > 20 then break end
            local f = spellIcons[i] or Icon(tray, size)
            spellIcons[i] = f
            f.spellID, f.name = s.id, s.name
            f.icon:SetTexture((C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(s.id)) or (GetSpellTexture and GetSpellTexture(s.id)))
            f.label:SetText(s.rank and ("R" .. s.rank) or "")
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", tray, "TOPLEFT", 12 + (i - 1) * (size + gap), -40)
            if not f.wired then
                f.wired = true
                f:RegisterForDrag("LeftButton")
                local function pick(self) if not InCombatLockdown() then ClearCursor() ns.dragSlot = nil Pick(self.spellID) end end
                f:SetScript("OnDragStart", pick)
                f:SetScript("OnClick", pick)
                f:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
                    GameTooltip:SetSpellByID(self.spellID)
                    GameTooltip:AddLine("Drag onto the ring, or onto an empty key below", 0.66, 0.83, 0.62, true)
                    GameTooltip:Show()
                end)
            end
            f:Show()
        end
        for i = math.min(#spells, 20) + 1, #spellIcons do spellIcons[i]:Hide() end
        tray.more:SetText(#spells > 20 and ("and %d more in your spellbook"):format(#spells - 20)
            or (#spells == 0 and "every spell you know is on a bar" or ""))
        for i, o in ipairs(open) do
            if i > 16 then break end
            local f = sockets[i] or Icon(tray, size)
            sockets[i] = f
            f.slot = o.slot
            f.icon:SetColorTexture(0.05, 0.05, 0.11, 0.9)
            f.label:SetText(Short(o.key))
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", tray, "TOPLEFT", 12 + (i - 1) * (size + gap), -112)
            if not f.wired then
                f.wired = true
                f:SetScript("OnReceiveDrag", function(self) ns.PlaceIn(self.slot) end)
                f:SetScript("OnClick", function(self) ns.PlaceIn(self.slot) end)
                f:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
                    GameTooltip:AddLine(("%s: nothing on it"):format(self.label:GetText() or ""), 1, 0.82, 0.22)
                    GameTooltip:AddLine("Drop a spell here to put it on this key", 0.66, 0.83, 0.62, true)
                    GameTooltip:Show()
                end)
            end
            f:Show()
        end
        for i = math.min(#open, 16) + 1, #sockets do sockets[i]:Hide() end
        tray.none:SetText(#open == 0 and "every key has a spell" or "")
        tray:SetWidth(math.max(560, 24 + 20 * (size + gap)))
    end

    local function Tray()
        tray = CreateFrame("Frame", "WildringTray", UIParent)
        tray:SetFrameStrata("DIALOG")
        tray:SetPoint("TOP", UIParent, "TOP", 0, -24)
        tray:SetSize(744, 196)
        tray:EnableMouse(true)
        local bg = tray:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.05, 0.05, 0.12, 0.88)
        local title = tray:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", 12, -8)
        title:SetText("Arranging keys: hover a spell on the ring and press a key. Drag one spell onto another to swap. Esc when done.")
        local h1 = tray:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        h1:SetPoint("TOPLEFT", 12, -26)
        h1:SetText("Spells you know that are on no bar")
        tray.more = tray:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        tray.more:SetPoint("TOPLEFT", 12, -76)
        local h2 = tray:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        h2:SetPoint("TOPLEFT", 12, -98)
        h2:SetText("Keys with nothing on them (in this form)")
        tray.none = tray:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        tray.none:SetPoint("TOPLEFT", 12, -116)
        local done = Btn(tray, "Done", function() ns.Arrange(false) end)
        done:SetPoint("BOTTOMRIGHT", -12, 10)
        local und = Btn(tray, "Undo", function() ns.UndoLast() end)
        und:SetPoint("RIGHT", done, "LEFT", -8, 0)
        local sug = Btn(tray, "Suggested set", function() ns.Suggest() end)
        sug:SetPoint("RIGHT", und, "LEFT", -8, 0)
        tray.suggest = sug
        local rk = Btn(tray, "", function(self)
            if char.trayRanks == false then char.trayRanks = nil else char.trayRanks = false end
            self.text:SetText(char.trayRanks == false and "Lower ranks: off" or "Lower ranks: on")
            ns.FillTray()
        end)
        rk.text:SetText(char.trayRanks == false and "Lower ranks: off" or "Lower ranks: on")
        rk:SetPoint("RIGHT", sug, "LEFT", -8, 0)
        tray.ranks = rk
        ns.tray = tray
        tray:Hide()
    end

    local function Catcher()
        catcher = CreateFrame("Frame", "WildringKeyCatcher", UIParent)
        catcher:SetAllPoints(UIParent)
        catcher:EnableKeyboard(true)
        catcher:SetScript("OnKeyDown", function(self, key)
            if key == "ESCAPE" then
                self:SetPropagateKeyboardInput(false)
                ns.Arrange(false)
                return
            end
            local b = ns.arrangeHover
            -- not over a spell: keys work as usual (you can still walk about)
            if not b or MODKEYS[key] then self:SetPropagateKeyboardInput(true) return end
            self:SetPropagateKeyboardInput(false)
            if key == "DELETE" or key == "BACKSPACE" then ns.ClearKeys(b) else ns.BindKey(b, ns.Chord(key)) end
        end)
        catcher:Hide()
    end

    --- Arrange mode on or off (out of combat; a fight starting ends it).
    function ns.Arrange(on)
        on = on and true or false
        if on == (ns.arranging == true) then return end
        if on and (not char or char.off) then Say("switch Wildring on first (/wildring)") return end
        if on and InCombatLockdown() then Say("after this fight") return end
        ns.arranging = on
        if not InCombatLockdown() then
            for _, b in ipairs(proxies) do
                if on then b:SetAttribute("type", nil) else b:SetAttribute("type", "click") end   -- clicks cast nothing
            end
        end
        if not catcher then Catcher() Tray() end
        catcher:SetShown(on)
        tray:SetShown(on)
        if on then
            ns.FillTray()
            Say("arranging keys. Hover a spell and press a key; Esc when done.")
        else
            ns.arrangeHover, ns.dragSlot = nil, nil
            GameTooltip:Hide()
            ClearCursor()
            Say(#undo > 0 and ("keys saved for this character (%d changes)"):format(#undo) or "done")
            wipe(undo)
        end
        ns.Refresh()
    end
end

SLASH_WILDRING1, SLASH_WILDRING2 = "/wildring", "/wring"
SlashCmdList.WILDRING = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "on" then ns.Set(true)
    elseif msg == "off" then ns.Set(false)
    elseif msg == "options" then ns.TogglePanel()
    elseif msg == "keys" then ns.Arrange(not ns.arranging)
    elseif msg == "suggest" then ns.Suggest()
    elseif msg == "fan" then
        if InCombatLockdown() then print("|cffa8d39fWildring|r: after this fight") return end
        char.fan = not char.fan or nil
        ns.SetupFan()
        ns.SetupPocket()
        print("|cffa8d39fWildring|r: the moon's fan " .. (char.fan and "on" or "off"))
    elseif msg == "ranks" then
        if char.trayRanks == false then char.trayRanks = nil else char.trayRanks = false end
        if ns.tray and ns.tray.ranks then
            ns.tray.ranks.text:SetText(char.trayRanks == false and "Lower ranks: off" or "Lower ranks: on")
        end
        if ns.FillTray then ns.FillTray() end
        print("|cffa8d39fWildring|r: lower ranks in the arrange tray " .. (char.trayRanks == false and "off" or "on"))
    elseif msg == "lock" then ns.ToggleLock()
    elseif msg == "cog home" then
        if not ns.CogHome() then print("|cffa8d39fWildring|r: after this fight") end
    elseif msg == "moon home" then
        if not ns.FanHome() then print("|cffa8d39fWildring|r: after this fight") end
    elseif msg == "lang" or msg == "language" then Wildring_ToggleLanguage()
    elseif msg == "debug" then
        for _, k in ipairs({ "rest", "fight" }) do
            local d = char.diag and char.diag[k]
            print(("|cffa8d39fWildring|r %s: %s"):format(k, d and ("%d updates, %d errors; last read %s at %s; last error %s"):format(d.runs, d.errors, tostring(d.last), tostring(d.at), tostring(d.lastError)) or "nothing yet"))
        end
        local c = char.diag and char.diag.cd
        print(("|cffa8d39fWildring|r cooldowns: %s"):format(c and ("%d button updates, %d errors; last error %s at %s; top spell's cooldown %s; swipe %s at %s"):format(c.runs, c.errors, tostring(c.lastError), tostring(c.errorAt), tostring(c.info), tostring(c.swipe), tostring(c.at)) or "nothing yet"))
        if c then
            print(("|cffa8d39fWildring|r cooldown seen running %d times (last %s; swipe then %s), sealed %d times; via %s"):format(
                c.activeSeen or 0, tostring(c.activeAt), tostring(c.swipeWhenActive), c.sealedSeen or 0, tostring(c.via)))
        end
        -- labels showing for buttons you can't see (28 Nov: c2, c3, s4 and 0 floating mid-screen)
        local stray = {}
        for i, b in ipairs(proxies) do
            if b.key:IsVisible() and b.key:GetAlpha() > 0.1 and b:GetAlpha() < 0.1 then
                local e = b.entry
                stray[#stray + 1] = ("#%d %s: shown=%s entry=%s extra=%s form=%s keyAlpha=%.2f"):format(i,
                    tostring(b.key:GetText()), tostring(b:IsShown()), tostring(e and e.name), tostring(e and e.extra),
                    tostring(ns.form), b.key:GetAlpha())
            end
        end
        print(("|cffa8d39fWildring|r stray labels: %s"):format(#stray > 0 and table.concat(stray, "; ") or "none"))
        print(("|cffa8d39fWildring|r leaves: %s; last aura-read error: %s"):format(
            tostring(char.diag and char.diag.leaf), tostring(char.diag and char.diag.auraError)))
        -- this session's errors from any addon, most frequent first
        local rows = {}
        for k, row in pairs(char.diag and char.diag.errors or {}) do rows[#rows + 1] = { k = k, r = row } end
        table.sort(rows, function(x, y) return x.r.n > y.r.n end)
        print(("|cffa8d39fWildring|r errors this session: %d kinds"):format(#rows))
        for i = 1, math.min(5, #rows) do
            local r = rows[i].r
            print(("  %dx %s-%s%s: %s"):format(r.n, r.first, r.last, r.fight and " (fight)" or "", rows[i].k))
        end
    elseif msg == "bar" or msg == "bar2" then
        local which = msg == "bar2" and 2 or 1
        local key = which == 2 and "blizzBar2" or "blizzBar"
        if ns.SetBlizzBar(not char[key], which) then
            print(("|cffa8d39fWildring|r: Blizzard's %s action bar %s"):format(which == 2 and "second" or "first",
                char[key] and "out" or "tucked away"))
        end
    elseif msg == "fill" then
        if not (ns.OwnBar(1) or ns.OwnBar(2)) then
            print("|cffa8d39fWildring|r: bars 1 and 2 are still the ring's; /reload first") return
        end
        local n = ns.FillOwn()
        print(("|cffa8d39fWildring|r: %d on bars 1 and 2, both out now"):format(n))
    elseif msg == "bars" then
        if ns.CycleBlizzBars() then
            print("|cffa8d39fWildring|r: Blizzard's action bars out: " .. (char.blizzBar2 and "first and second"
                or char.blizzBar and "first" or "none"))
        end
    elseif msg == "minimap" then
        if InCombatLockdown() then print("|cffa8d39fWildring|r: after this fight") return end
        char.minimap = not char.minimap
        ns.Minimap()
    elseif msg:match("^look") then
        local want = msg:match("^look%s+(%a+)")
        if want == "disc" then want = "discipline" end
        if want and (SKINS[want] or want == "auto") then
            char.look = want ~= "auto" and want or nil
            ns.UpdateSkin()
        end
        local s = ns.ChooseSkin()
        print(("|cffa8d39fWildring|r look: %s (%s). /wildring look shadow | discipline | holy | corset | laceda | lacedb | pearla | pearlb | auto"):format(
            s and s.label or "the druid's branch", char.look and "fixed" or "auto: Shadowform, then your talents"))
    elseif msg:match("^lining") then
        local want = msg:match("^lining%s+(%a+)")
        if want and LINING_LABEL[want] then
            char.lining = want
            ns.Refresh()
        end
        local s = ns.ChooseSkin()
        print(("|cffa8d39fWildring|r lining: %s%s. /wildring lining full | blend | shift | off"):format(
            LINING_LABEL[char.lining or "full"], (s and s.lining) and "" or " (this look has no lining)"))
    elseif msg == "sound" then
        char.sound = char.sound == false
        print("|cffa8d39fWildring|r sounds " .. (char.sound and "on" or "off"))
        if char.sound then SkinSound("close") end
    elseif msg == "relayout" then
        pcall(ns.KeysToTopRanks)
        if Layout() then
            Place(t) ns.UpdateButtons() ns.Refresh()
            print("|cffa8d39fWildring|r: spells placed by how often you cast them")
        end
    elseif msg == "" then Wildring_Toggle()
    else
        print("|cffa8d39fWildring|r: /wildring (switch to or from the default bars), /wildring on | off | options | keys | suggest | bar | bar2 | bars | fill | ranks | fan | minimap | relayout | look | sound")
    end
end

------------------------------------------------------------------------------------------------ language
-- The speaking language, one click (30 Nov 2026, Luke: "Can you add a toggle pls for language"): a small button
-- above the chat menu button, the key "Switch speaking language" in Key Bindings, or /wring lang, switch between
-- Darnassian and your faction's own language. It does what the chat box's speech-bubble menu does
-- (ChatFrameMenuButtonMixin.SetLanguageSelected: editBox:SetGameLanguage(name, id)), on every chat window's box so
-- the "im" chat style follows too. The game puts the default back at login and /reload, so the choice is kept in
-- WildringChar.language and put back a moment after. Darnassian is language ID 2 (warcraft.wiki.gg/wiki/LanguageID).
local DARNASSIAN = 2
local langButton
local function LanguageName(id)
    for i = 1, (GetNumLanguages and GetNumLanguages() or 0) do
        local name, lid = GetLanguageByIndex(i)
        if lid == id then return name end
    end
end
local function CurrentLanguage()
    local eb = DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox
    return eb and eb.languageID
end
local function LabelLanguage()
    if not langButton then return end
    local id = CurrentLanguage()
    local name = (id and LanguageName(id)) or (GetDefaultLanguage and GetDefaultLanguage()) or "?"
    langButton.text:SetText(name:sub(1, 3))
    langButton.text:SetTextColor(id == DARNASSIAN and 0.66 or 0.85, id == DARNASSIAN and 0.83 or 0.85,
        id == DARNASSIAN and 0.62 or 0.85)
end
function ns.SetLanguage(id)
    local name = LanguageName(id)
    if not name then return false end
    if C_ChatInfo and C_ChatInfo.CanPlayerSpeakLanguage and not C_ChatInfo.CanPlayerSpeakLanguage(id) then return false end
    local seen = {}
    local function Apply(eb)
        if eb and eb.SetGameLanguage and not seen[eb] then seen[eb] = true eb:SetGameLanguage(name, id) end
    end
    Apply(DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)
    for i = 1, (NUM_CHAT_WINDOWS or 10) do Apply(_G["ChatFrame" .. i .. "EditBox"]) end
    LabelLanguage()
    return true
end
function Wildring_ToggleLanguage()
    local _, defaultID = GetDefaultLanguage()
    local want = CurrentLanguage() == DARNASSIAN and defaultID or DARNASSIAN
    if ns.SetLanguage(want) then
        if char then char.language = want ~= defaultID and want or nil end
        print(("|cffa8d39fWildring|r speaking %s"):format(LanguageName(want) or "?"))
    else
        print("|cffa8d39fWildring|r this character can't speak Darnassian")
    end
end
ns.ToggleLanguage = Wildring_ToggleLanguage

local function BuildLanguageButton()
    if langButton or not CreateFrame then return end
    local anchor = ChatFrameMenuButton or (ChatFrame1 and ChatFrame1.buttonFrame) or ChatFrame1
    if not anchor then return end
    langButton = CreateFrame("Button", "WildringLanguageButton", UIParent)
    langButton:SetSize(28, 18)
    langButton:SetFrameStrata("MEDIUM")
    if anchor == ChatFrameMenuButton then langButton:SetPoint("BOTTOM", anchor, "TOP", 0, 2)
    else langButton:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 2) end
    langButton.text = langButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    langButton.text:SetPoint("CENTER")
    langButton.text:SetShadowColor(0, 0, 0, 1)
    langButton.text:SetShadowOffset(1, -1)
    langButton:SetScript("OnClick", function() Wildring_ToggleLanguage() end)
    langButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Speaking: " .. (LanguageName(CurrentLanguage() or 0) or "default"), 1, 1, 1)
        GameTooltip:AddLine("Click to switch between Darnassian and your faction's language", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    langButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    LabelLanguage()
end

ns.langEvents = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "LANGUAGE_LIST_CHANGED" }) do pcall(ns.langEvents.RegisterEvent, ns.langEvents, e) end
ns.langEvents:SetScript("OnEvent", function()
    -- after Blizzard's own menu button has put the default back (it does so on the same events)
    C_Timer.After(1, function()
        pcall(BuildLanguageButton)
        if char and char.language then pcall(ns.SetLanguage, char.language) end
        pcall(LabelLanguage)
    end)
end)

BINDING_HEADER_WILDRING = "Wildring"
BINDING_NAME_WILDRING_TOGGLE = "Switch between Wildring and the default bars"
BINDING_NAME_WILDRING_LANGUAGE = "Switch speaking language (Darnassian or your own)"
