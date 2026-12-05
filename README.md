# Wildring

![At rest: the branch as two crescents at the screen's edges, the sea clear between them](docs/rest_baradin.jpg)

![In a fight: the branch closes into one ring round you, health and mana as beads inside it](docs/fight_ring.jpg)

### Your spells on one living ring round your character. The rest of the screen is the world again.

The default bars, buffs, minimap and menus step aside. What you cast most sits at eye level; everything else waits
on the ring, the moon or the cog until you reach for it. Grown for druids and priests, with their own buffs and
looks; any class can wear it, its spells placed by how often you cast them.

Early and changing quickly: built to be played with and reshaped.

## What you get

- **The world, not the bars.** The default action bars, buffs, minimap, micro menu and bags step out of the way.
  Every key you've bound still works exactly as before.
- **Your spells round you, by how much you use them.** The two you cast most sit level with your eyes, either side
  of you, strongest and largest; the next few fainter; the rarely used almost gone until you mouse over the branch.
- **Two crescents at rest, one ring in a fight.** Out of combat the branch lies at the screen's edges, in flower.
  When a fight starts it closes round you, bare; a few calm seconds after the fight it opens again.
- **Buffs as leaves, debuffs as thorns.** A druid's or priest's long buffs are leaves on the branch (a druid's Mark of the Wild,
  Thorns and Omen of Clarity; a priest's Fortitude, Inner Fire and the rest, as roses): open when fresh, curling past
  half, gold in the last seconds, and a bud scar where one you know is missing. Procs like Clearcasting open as
  flowers by your spells. Debuffs grow as thorns on the inner edge, shaped by type (a hooked curse, a barbed
  poison); mouse over one for the details. Other buffs show while you hover.
- **Health and power** as two thin lines of beads inside the branch.
- **Ranks at a glance.** Each button shows its rank; a spell's lower ranks sit as small satellites beside it.
- **Your HoTs and your target's DoTs, live in a fight**: Blizzard's own buff frame just under you, your target's frame at the top of the ring.
- **A glowing bellflower** hangs off the branch by the moon and opens the settings: the ring's opacity out of
  combat and in combat (each 10% to 100%, 100% fully vivid; moving one shows that look) and the minimap.
- **Now and then, a hover away.** A faint moon at the bottom fans out the spells you need only sometimes (a
  druid's Moonglade, Rebirth and Travel Form; a priest's Resurrection and Levitate; buffs, cures, your Hearthstone);
  hover one for its kin, and those for their ranks.
- **A pocket bar** beside it for whatever you drag there, faint until the mouse is on it. Drag icons from the
  moon to the ring or the pocket; right-click the moon to lock them (Shift-drag still works).
- **The cog by the minimap**, faint until you point at it, opens map, quests, bags, character, spellbook, talents
  and professions in an orbit round it, and closes after; right-click it for the game menu, drag it anywhere. While
  your bags are open, the bag slots come back so you can put a new bag in.
- **The minimap when you want it:** a switch in the bellflower's settings, on for herbing and mining; it rests
  translucent (its own slider) and comes up full under the mouse.
- **The XP bar stays**, faint until the mouse is over it.
- **A priest wears its spec.** Shadow is black silk lace at the edge of madness, Discipline a thin grey cotton band
  with a shield line, Holy white satin and embroidered roses with ordered rays of light. Shadowform always wears the
  lace. Buffs are roses that close and turn to crimson thread; each look has its own sound as the ring closes and
  opens. `/wildring look` chooses, and any class can try one on.
- **One switch back.** `/wildring` swaps between this and the default interface (or bind a key: Key Bindings,
  AddOns, Wildring).

![The cog's orbit open by the minimap: map, quests, bags, character, spellbook, talents and professions](docs/moon_menu.jpg)

**Next, a look for every class.** Concepts for the other classes' rings, not in the addon yet:

![Concepts for the other classes' rings: hunter's braided leather, mage's frost on navy, paladin's gilt, rogue's dark velvet, shaman's beads, warlock's fel green, warrior's red with shields](docs/class_concepts.jpg)

Commands: `/wildring` (switch), `/wildring on | off`, `/wildring options` (the panel), `/wildring minimap`, `/wildring lock` (the moon and pocket icons), `/wildring moon home`, `/wildring cog home`, `/wildring look shadow | discipline | holy | auto`, `/wildring sound`, `/wildring relayout` (place the spells again by how often you
cast them).

<details>
<summary>Art and development</summary>

The branch, its flowers, leaves, thorns and the tokens are drawn in code by `tools/wildring_art.py` (the oak leaf is
Shan'do's). The priest's looks start from MOSS-Image renders (Apache-2.0, made locally) of lace, cotton and
satin, keyed and wrapped into the ring by `tools/priest_art.py`; their sounds are MOSS-SoundEffect takes. The other
classes' concepts are MOSS-Image renders too. The mockups in `docs/` were laid out and rendered in Blender over a Forever screenshot.

For development, link the game's folder to this repo (a directory junction, run once):

```powershell
New-Item -ItemType Junction -Path "<WoW folder>\_forever_\Interface\AddOns\Wildring" -Target "<this repo>"
```

`tests/smoke_wildring.py` runs it against a stubbed game (`uv run --no-project --with lupa python tests/smoke_wildring.py`).

</details>
