# Wildring: design, research and roadmap

28 Nov 2026. Where Wildring stands after its first two days of play, what the research says it should be, how keys
and a setup helper fit in, how it could be themed for every class, and the order to build it in. Sources are in
`docs/research/references.md`; claims marked "hypothesis" have no source behind them yet.

## 1. What Wildring is

An interface for World of Warcraft: Forever that keeps the middle of the screen a window onto the world. Your spells
sit on a braided branch: two crescents at the screen's edges at rest, closing halfway round you in a fight. What you
use most is brightest and level with your eyes; the rest is faint until you look. Buffs grow on the branch, debuffs
as thorns. Everything else (map, bags, character, menu, professions, key ring) is summoned from the moon. Blizzard's
own buttons stay underneath, so every key you've bound keeps working.

## 2. Research mapped onto what's built

| Principle | Source | In Wildring | State |
|---|---|---|---|
| Keep displays out of the centre of scan; a compelling display pulls attention off the world | Wickens & Alexander (2009) | Crescents at the screen edges at rest; ring only half closed in a fight | Built |
| Under high load, things at the edges stop being seen | Lavie (1995) | Most-used spells at eye level; the rest fade | Built |
| Overlay saves scanning, but irrelevant overlay hurts detection, more with more shown | Yeh et al. (2003) | Opacity by use; lower ranks hidden until hovered; other buffs on hover only | Built |
| Removing the HUD can raise involvement in experts | Iacovides et al. (2015) | Ring fades at rest; opacity slider from 20% to 200% | Built |
| Players value clear information over in-world purity | Llanos & Jørgensen (2011) | Solid key plates; real health and mana numbers beside the beads; gold, silver and bronze ranks | Built |
| Hotkey learning speeds up with feedback when a command is used | Grossman et al. (2007) | Yellow ring and glow on the spell you last used, for any rank | Built |
| The same, for commands used by mouse: show their hotkey | Grossman et al. (2007) | Flash the key plate when a ring button is clicked rather than pressed | Planned |
| Coach only the commands used often without their hotkey | Grossman et al. (2007), future work | Setup helper's "keys you click" list | Planned |
| Expert routes pay off only once learned and chosen | Cockburn et al. (2014); Lane et al. (2005) | Setup helper; ranks as medals; keys on every button | Partly built |
| Over-reliance on automation | Parasuraman & Riley (1997) | The helper teaches keys; it never says "press this next" | Rule |
| Stable positions help people learn where things are | Hypothesis (no source read yet) | Outer ring never moves between forms; forms get their own inner ring | Built |
| Show a state on the control that acts on it | Luke, 28 Nov ("genius") | Buff leaves on their spell; bud scar where a buff is missing | Built |
| Never colour alone | Own rule, 10 Nov | Thorns and flowers differ in shape as well as colour | Built |

- **Principle:** the design rule.
- **Source:** the reference it rests on (full citations in `docs/research/references.md`), or "hypothesis" or "own rule" where none was read.
- **In Wildring:** the feature that applies it.
- **State:** Built (in the addon now), Planned (on the roadmap), Partly built or Rule (a constraint on what's built).

## 3. Keys

### What the reach research and play so far say

- **Tier 1 keys** (easiest while moving): 1–4, Q, E, R, F, C, Mouse 4 and Mouse 5 (Skill Capped's tiers, as Moonwater
  used them on 18 Nov).
- **Families on one key:** a modifier gives the related spell (Shift for the heal variant).
- **Rank families:** only spells whose lower ranks cast faster get rank keys (Wrath, Healing Touch). Luke's layout:
  1, 2, 3 = Wrath rank 1, rank 2, top; Shift-1, 2, 3 = Healing Touch rank 1, rank 2, top. The ring shows the top
  rank in gold, the next silver, the lowest bronze, and moves keys onto top ranks when they're not.
- **Forms on the wheel** (Alt and Ctrl), through Moonwater's hidden buttons; the ring shows those keys.

### Chalice's keys now (from `bindings-cache.wtf`, 19 Nov)

| Key | Bound to | Issue |
|---|---|---|
| 0 | Right-2 bar, button 12 | Hard reach; leftover from Cortica's layout |
| \ | Right bar, button 3 | Hard reach; leftover |
| Ctrl-\ | Right bar, button 12 | Hard reach; leftover |
| Alt-T | Right bar, button 10 | Alt with the movement hand |
| Ctrl-1 | Right-2 bar, button 1 | Old buff keys; Shift-W and Shift-A now hold Mark and Thorns |
| Ctrl-2 | Right-2 bar, button 2 | As Ctrl-1 |
| Ctrl-3 | Right-2 bar, button 3 | As Ctrl-1 |
| Shift-4 | Right-2 bar, button 5 | Unclear purpose; check what's in the slot |

- **Key:** the key as WoW names it.
- **Bound to:** the action-bar button its binding presses (`MULTIACTIONBAR3` is the right bar, `MULTIACTIONBAR4` right-2).
- **Issue:** why it's worth a look. What sits in each slot isn't saved in that file, so the helper should read it in game.
- About 25 more keys are bound to nothing (cleared by Moonwater). Keys 1–4 aren't in the character file, so they come
  from the account's bindings.

## 4. A setup helper, for every class

In the bellflower's panel: **Set up my keys**. Out of combat only. Five steps:

1. **Read** your class, forms or stances, known spells and ranks, what's on your bars, your binds, and how often you
   cast each spell (Wildring already counts per form).
2. **Propose** a layout: most-cast spells on tier-1 keys; related spells on the same key with a modifier; rank keys
   only where a lower rank casts faster; out-of-combat spells (buffs, mounts, hearth) on harder keys; forms or
   stances on the wheel. Leftovers on hard-reach keys are flagged.
3. **Preview** it on the ring in setup mode (expand-all: every spell named, every key and rank shown), next to what
   you have now.
4. **Apply** with a saved backup and one-click restore (Moonwater's restore, generalised). Character bindings only.
5. **Coach:** when you click a ring button that has a key, its plate flashes the key; the panel keeps a short list
   of spells you click rather than press. No "cost" (slowing the mouse route): it would feel like punishment.

Moonwater already does steps 1, 2 and 4 for one druid. The helper is Moonwater made general, with Moonwater's druid
layout as the druid preset. Moonwater retires once the helper does everything it does (Luke, 28 Nov), including the
form keys on the Alt and Ctrl wheel.

## 5. Themes for every class

Each class gets: its ring's material, its resource beads, what pages its bar (and so gets an inner ring), its leaves
(long buffs), flowers (short buffs) and role split. The engine is shared; a class is a data file.

| Class | Ring | Inner ring from | Resource beads | Long buffs as | Short buffs as |
|---|---|---|---|---|---|
| Druid | Braided branch, leaves and moonflowers | Cat, bear (built) | Mana, rage, energy | Leaves | Flowers |
| Warrior | Forged chain | Battle, Defensive, Berserker stances | Rage as embers | Banners (shouts) | Sparks |
| Rogue | Dark cord with knots | Stealth | Energy; combo points as 5 knots | Vials (poisons) | Smoke curls |
| Mage | Rune circle | None | Mana | Runes (armours, intellect) | Frost or flame motes |
| Priest | Built 1 Dec: a look per spec (Shadow black silk lace, Discipline grey cotton, Holy white satin with embroidered roses); Shadowform wears the lace | None (caster ring) | Mana | Roses, crimson at the end | Eye, drop, star |
| Paladin | Gilded halo | None | Mana | Libram pages (blessings) | Seal sigils |
| Shaman | Four-element ring, a quadrant per element | None | Mana | Weapon imbues | Totems, each on its element's quadrant with its timer |
| Hunter | Bow-wood and antler | None | Mana; ammo | Aspects | Pet cues, with the pet's head and beads beside yours |
| Warlock | Chain of soul shards | None | Mana; shards as links | Armours | Pet cues, with the demon's head beside yours |

- **Class:** the nine classes in Forever.
- **Ring:** the material the ring is drawn as.
- **Inner ring from:** what pages the main bar and so gets its own inner ring (a bonus bar), or None.
- **Resource beads:** what the arcs by the ring show.
- **Long buffs as, Short buffs as:** what stands in for the druid's leaves and flowers.
- Everything here except the druid row is a proposal for Luke to judge.

The role split (damage on the left, defence, control and speed on the right) works for every class with an inner
ring: warrior stances, rogue stealth.

## 6. Rule of Cool (Luke's verdicts, 28 Nov)

Kept:

1. **The moon follows the real moon:** its phase on the token matches the calendar's lunar phase.
2. **One season:** the leaves take Manabloom's and Homeland's season; frost on the branch in winter (with the
   shared off switch).
3. **A new rank sprouts:** learning a rank puts a small green sprout on that spell's button until you first cast it.
4. **The Dream dims the ring:** during Shan'do's meditations the ring sinks to a whisper and fireflies drift by it.
5. **Inns close the crescents a little,** as if the branch is resting too.

Cut: the ring breathing with Shan'do's breaths; a new leaf per level.

None of these punish: no wilting, no praise for fights (both rejected on 27 Nov).

## 7. Roadmap

| Version | Goal |
|---|---|
| 0.1 | Play-test fixes: confirm cooldowns in combat (duration objects), caster echoes, the doll, the stray labels |
| 0.2 | Setup mode: expand-all, pin a spell's ranks open, drag spells to fixed places (per form) |
| 0.3 | Setup helper: read, propose, preview, apply with backup, coach; it takes over Moonwater's form keys, then Moonwater retires |
| 0.4 | Class framework: class data files; the druid moves into one; the kept Rule of Cool ideas |
| 0.5 | Mage, the next character on Luke's plan (Frost) |
| 0.6 | The remaining seven classes, each with a play-test |
| 1.0 | Public release: README, screenshots, CurseForge (by hand) |
| Later | Retail |

- **Version:** a release, in order.
- **Goal:** what that release adds. Each one gets play-tested before the next.

**Retail, later:** the same engine, with retail's differences handled: specs instead of forms for most classes,
no spell ranks (the medals and rank keys switch off), eight action bars and Edit Mode, more sealed values in combat,
and Dragonriding's bar.

## 8. Decisions (Luke, 28 Nov)

| Question | Decision |
|---|---|
| Moonwater's future | Retires once the setup helper is done |
| Tiger's Fury | Damage side |
| Rule of Cool | Five kept, two cut (section 6) |
| Next class | Mage |

- **Question:** what was open in this document's first draft.
- **Decision:** Luke's answer on 2026-11-28.
