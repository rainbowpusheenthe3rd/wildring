# Changelog

## Unreleased

- Pointing at the bellflower on the right of the moon now slowly glows everything up every time, not just the first time after you log in. It stays up while the mouse rests there and settles back a couple of seconds after you leave. The pollen is still once per login, until your first touch.

- The pocket bar is gone: bars 1 and 2 are yours to fill now. Its empty slots had been showing when the mouse passed over where the moon used to be. Its opacity slider is gone from the bellflower's settings too.
- The moon's "now and then" fan is off: the spells you need only sometimes live on your own bars 1 and 2 now. `/wildring fan` brings it back.

- Arrange mode's tray (`/wildring keys`) now lists lower ranks you know that are on no bar, after the top rank and marked R1, R2 and so on, so you can drag a cheap rank onto the ring or a key. Switch them off and on with the "Lower ranks" button in the tray or `/wildring ranks`.

- The bellflower's pollen now shows at the half strength asked for: it was drawn inside the bell, which rests faint, so at rest it came out at a fraction of that and was hard to see. The motes are a little bigger too. The glow-up now lifts the ring itself (its spells, branch, sprigs and bells), not just the bars, the XP bar, the minimap and the cog.

- `/wildring fill` puts a mage's utility set on your own bars 1 and 2 and brings both out: low ranks of Fireball, Frostbolt and Polymorph, Blood Fury, Arcane Intellect, the armours, conjuring, Evocation and the Hearthstone on bar 1; teleports, portals and the other buffs on bar 2. Each spell has a fixed place, only empty places are filled, and a spell you don't know yet leaves its place for later.

- Blizzard's bars 1 and 2, when you bring them out, rest faint ("Blizzard bars at rest" in the bellflower's settings, 40% to start) and come up to full while the mouse rests on them, like the other faded parts. Only their opacity changes, never their place; they're full while Edit Mode is open. The bellflower's glow-up brings them up too.
- A click on the moon closes its fan, and another click opens it again (it still opens on hover). Right-click still locks the icons.
- Bars 1 and 2 are yours: once per character, the ring's spells and keys move to bars 3 and 4 (each key with its spell, a taken slot never overwritten), and the ring stops reading bars 1 and 2. Fill them with what you like and show them with `/wildring bar` and `bar2`. A druid, warrior or rogue keeps bar 1 on the ring, because the game turns it over with the form or stance. If there's no empty slot to move a spell to, nothing moves and chat says so.

- Faded parts come up by resting the mouse on them, not by touching them: the XP bars, the minimap, the pocket bar, the cog and the fan's moon wait 0.3 s under the mouse, climb to full over 1.5 s, and settle back over 0.5 s, so a mouse passing over leaves them faint. The cog and the moon are still full while their menus are open. About once a minute, out of a fight, a small glint slides along the XP bar to show it's there; the bar itself stays faint. The bellflower sheds soft pollen at half strength from login until you point at it; pointing at it glows everything faded up over 2 s.

- Blizzard's first and second action bars can come back beside the ring: the cog's action-bar token steps none, the first, the first two; or a switch for each in the bellflower's settings, or `/wildring bar` and `/wildring bar2`. Any bar dressing such as Homeland's comes with them.

- The orc mage: Arcane Intellect, your armour and Dampen or Amplify Magic as leaves on the ring; Clearcasting, Presence of Mind, Arcane Power, Missile Barrage, Combustion, Hot Streak, Fingers of Frost and Ice Block as flowers. A look for each talent tree: Fire in blackened iron and ember-stitched leather, Frost in frost-rimed wolf hide and bone, Arcane in carved bone with violet runes.

- The cog carries the rest of the game's menu bar: group finder, guild, friends, Legacy, key ring, shop, and collections, the adventure guide and housing where the game has them. Pointing at the cog opens the everyday ones; a click adds an outer ring with the rest.

## 0.2.3 (2026-12-05)

- The addon list's description says plainly what Wildring does, for every class, not only druids.
- The priest's test looks (corset, laced, pearl) carry only their own ribbon and share the rest with the look they
  stand in for: they look the same, from fewer files.

## 0.2.2 (2026-12-05)

- You can put a new bag in again: while your bags are open (out of combat), the bag slots come back beside them, and go when you close the bags.

## 0.2.1 (2026-12-05)

- Every look keeps the cog: a priest's looks had swapped it for a white sunburst that all but vanished at rest, so the menu with your bags seemed missing.

## 0.2.0 (2026-12-04)

- The cog drags too (unlocked, or with Shift; the same lock as the moon), and stays where you put it; `/wildring cog home` puts it back by the minimap. Its open orbit no longer lies over it.
- The moon can really be dragged now: once hovered, the fan's own area lay over the moon and took the mouse. It now sits under the moon.
- The moon moves: drag it (unlocked, or with Shift) and the fan and pocket bar come with it. Its place is saved; in the top half of the screen the fan opens downward, and the pocket always runs toward the middle. `/wildring moon home` puts it back.
- The moon's fan: drag any of its icons to the ring or the new pocket bar (the fan keeps it); a lower rank stays that rank on the ring. Right-click the moon, `/wildring lock` or the options panel locks the icons; Shift-drag still moves them, as on the game's own bars. The moon rests at 20%, set in the panel ("Moon at rest").
- A pocket bar: eight slots in a row right of the moon for anything you drag there (spells at the rank dragged, items, macros). Filled slots rest at 10% ("Pocket bar at rest" in the panel) and come up full under the mouse; empty ones show only while you're holding something to drop. Dropping on a full slot swaps. Kept per character; changes out of combat, casts in a fight.
- A moon at the bottom centre holds the spells you want now and then. Hover it and one spell per family fans out above it: for a druid Teleport: Moonglade, Travel Form, Rebirth, Mark of the Wild and the cures; for a priest Resurrection, Fortitude, Inner Fire, Levitate and the dispels. Hover one for its kin (Moonglade's Hearthstone, Travel's Aquatic Form and Dash, Mark's Gift of the Wild and Thorns), and hover one of those for its lower ranks in a line beyond it. Click any of them to cast; the fan closes. It works in a fight, and only shows what you know.
- The priest: three looks, one per spec. Shadow is black silk lace that wanders a little, trailing loose threads over a violet twilight; Discipline is a thin grey cotton band with a faint shield line inside it; Holy is white satin embroidered with roses, with ordered rays of light outward. The ring wears the tree you've put most points in, and Shadowform always wears the black lace. `/wildring look shadow`, `discipline`, `holy` or `auto` chooses; any class can try one on. Long buffs (Fortitude, Inner Fire, Divine Spirit, Shadow Protection) are roses on the branch that close as they run down and turn to crimson thread at the end, with a ring of stitches where one is missing. Inner Focus, Spirit Tap and Power Infusion open as an eye, a drop and a star by your spells. Each look has its own sound when a fight closes the ring and when the calm opens it (silk, cotton, a candle); `/wildring sound` turns them off. The art and sounds were made on this machine with MOSS-Image and MOSS-SoundEffect (both Apache-2.0).
- Holy's ring shows its roses: they were drawn so small that in game they blurred into plain white, and its rays and glow ran off the edge of the picture, so the game cut them off square at the ends of each crescent. The band is now the row of roses alone, each as tall as the band, with grey shadow in their folds, and Holy's and Shadow's rings stay inside the picture.
- The priest's cloth runs just inside your spell icons rather than under them, so the icons no longer hide the roses, and each crescent's band fades out at its top and bottom instead of stopping in a straight cut.
- All three priest looks have new, bolder cloth made to be read at the ribbon's real size: Holy is white satin with large roses outlined in silver thread, Shadow is black lace with large open roses, and Discipline is grey cotton with large white rose silhouettes. Each has a handful of big roses round the ring instead of dozens of tiny ones.
- Priest cloth, after Luke's review: no more doubled rose where the pattern repeats (it now repeats from gap to gap instead of mirroring); Shadow's black lace has a fine pale edge so it stands off dark ground, in place of the wide purple glow; Discipline's white roses have light pencil outlines, a little heavier on the shadow side, with a soft rim of light, on a more opaque grey ribbon; Shadow's ribbon is a little more opaque too.
- The priest's cloth shows at 87.5% by default (all three looks): the fabrics read best high-contrast. The ring's opacity sliders still lower it.
- A test look to compare in game: `/wildring look corset` wears black lace roses laced corset-style with violet satin through silver eyelets, its blacks lifted so the roses keep their spirals at the ribbon's size. It sounds like Shadow; `auto` never picks it. `/wildring look auto` goes back.
- The lace looks (Shadow, and the corset test look) sit over a pale lining, so the lace's holes show lining instead of the grass behind it; it replaces the blurred pale edge. `/wildring lining full`, `blend` (half, the world shows through), `shift` (full at rest, easing to a quarter as the ring closes for a fight) or `off`, or click "Lace lining" in the options panel. Holy's satin and Discipline's cotton are solid and have none.
- Four test looks to compare in game, two pairs: `/wildring look laceda` and `lacedb` (grey silk laced tight with white satin, Discipline's sounds), `pearla` and `pearlb` (ivory satin and pearls, Holy's). Each pair is the same cloth shrunk onto the ring two ways; which is which isn't shown, so you can judge by eye.

- One click to speak Darnassian: a small button above the chat menu button (or the key "Switch speaking language" in Key Bindings, or /wring lang) switches between Darnassian and your faction's language, on every chat window. Your choice is kept per character and comes back after a reload or login.
- Out of range shows as on the default bars: a spell's key turns red when your target is out of its range, and a spell with no key shows a small dot, red when out of range. The faint caster icons in cat and bear do the same. The ring asks the game for range news once per spell, not on every update, which had lagged the game.
- Shift with any of your main caster keys casts that key's caster spell from cat or bear form, dropping the form first (Shift-E Rejuvenation, Shift-R Regrowth and so on), as Shift-F already did for Entangling Roots. Only Shift keys you haven't bound get one, and your own key settings aren't changed. In cat and bear, the faint caster icons inside the ring show these Shift keys.
- Mana's colour stays readable when it's low: sky blue when full, then periwinkle, violet and rose as it empties, instead of fading to a dark navy that was hard to see when you needed it most. The health and mana numbers beside your head now show at full strength with a thin black shadow.
- The caster ring is arranged by meaning, like the cat and bear rings: the left is the fight (direct damage at eye level and down, damage over time below it, control above), the right keeps you alive (direct heals at eye level and down, heals over time below, cleanse and protection above, forms at the bottom). Use still orders spells within a group and sets their brightness, so places no longer shuffle as your habits change.
- Debuffs sit to the left of your head, buffs to the right, matching the ring's sides.
- Incoming heals are back: a slim health bar under your numbers shows your own heals on the way in pale green and others' in teal, as the default player frame does.
- A golden bellflower on the moon's other side: left-click for Find Herbs, right-click for Find Minerals. It glows while either is on.
- The menu moon leaves the ring for one moonstone cog in the open sky beside the minimap (it follows the minimap if you move it). It stays faint until the mouse is over it; then it comes up and its tokens orbit it: map, quests, bags, character, spellbook, talents (new) and professions. They close when the mouse leaves the cog and the orbit, and a right-click on the cog opens the game menu. The settings panel is on the white bellflower and /wildring options.
- The branch keeps all its leaves and white moonflowers, leaf and flower in turn round the whole branch, but each now sits clear of the icons, their key circles and their rank labels, with a small gap so none touches: on its own place where that's clear, otherwise moved to the nearest clear spot, a little smaller where it's tight, and left out only where icons sit shoulder to shoulder. A long buff's leaf takes the place of the sprig nearest its old place. The flowers still close in a fight.
- Each click turns a bellflower to its next colour, remembered: the golden one between yellow and orange, the settings one between white and yellow.
- A mana bar under it, in every form, so in cat and bear you still see what's left to heal with; while you cast, the spell's cost shows as a paler stretch at its end.
- New utility icons that say what they are: a folded map, the quest "!", a backpack, your kaldorei head and shoulders, a spellbook, and a moonstone cog for the game menu, each made of druid materials (a vine road, a fern curl, a woven pack with an acorn clasp). The moon shows four of them cleanly, with no rings inside its ring.
- Fishing leaves your main caster bar for the first empty slot on the bottom-left bar (Kingfisher's key and a double right-click cast it), and Fishing, Find Herbs, Find Minerals, Hearthstone, Cooking and First Aid no longer count towards the ring's ranking: they sit faint at its end.

## 0.1.1 (2026-11-28)

### Added
- Travel Form and Aquatic Form go on the bottom-right bar (its 9th and 10th buttons) by themselves once you know them, so the ring shows them with their Ctrl-wheel keys; only into empty slots, and they're in the druid's suggested set too.
- In bear and cat, the rage or energy beads glow dim until you have enough for your form's main spell (its most-cast spell that costs that power, such as Maul or Rake), then come up to full; in a fight the game works this out from the sealed bar.
- `/wildring debug` lists this session's Lua errors from any addon (and blocked actions), most frequent first, to trace the game's "large number of errors" warning.
- Your portrait head is a unit button: click to target yourself, right-click for your menu, and [@mouseover] macros (a mouseover Regrowth) cast on you while the mouse is over it.
- Ranks you can read: each button shows its rank number, and a spell's lower ranks sit as small satellites just outside it (same keys) instead of at the ring's end.
- A bellflower hangs off the branch beside the moon on a short curved stem, its bell glowing a soft blue-green with a slow pulse; it opens the panel (opacity, minimap), as the moon's right-click still does. It replaces the floating fae-light wisp.
- Your target's frame sits at the top inside the ring, so your DoTs on it show live in a fight.
- A Minimap switch (right-click the moon, or /wildring minimap): the minimap comes back for herbing and mining, translucent at rest (its own slider, 20% to 100%) and full under the mouse. Off by default.
- Each button shows the key bound to it.
- The quest tracker is parked too; the moon's Quests token brings it back.
- The XP bar stays, faint (20%) until the mouse is over it.
- The ring's opacity, one slider out of combat and one in combat (right-click the moon, the bellflower, or /wildring options): each 10% to 100%, where 100% is the moused-over look all the time and 50% (the default) is Wildring's own look for that state. Moving a slider shows that state's look for two seconds, so you can set the combat look out of a fight. The mouse still brings the ring to full. Per character; a saved single opacity carries over to both sliders, so nothing changes until you move one.

### Fixed
- In a fight the crescents only slide inward; they no longer grow to a wider ring.
- The game menu token works: Blizzard's game menu button only acts when the mouse is over it, and Wildring parks it, so the token now opens and closes the menu itself.
- Opacity above Wildring's own look blends toward full, so 100% on either slider is the moused-over look all the time (before, each part was capped on its own and only the mouse made the ring vivid).
- "Ring in a fight", which set how far the ring closes, read as a combat opacity: it is now "How far it closes in combat".
- Each form has its own ring. Casts are counted per form; in cat, bear and moonkin the main bar's form page is ranked by what you cast in that form, and side-bar spells take a place in cat and bear only once you've cast them there. Shifting in a fight moves to the form's places through the secure state driver; buttons with no place in a form go clear and out of the way.
- Your HoTs (Regrowth, Rejuvenation) and other short buffs and debuffs, visible in a fight: Blizzard's own buff and debuff frames come back, just under you inside the ring. This client refuses aura reads from addons in combat, so Wildring's own leaves, flowers and thorns hold still there; Blizzard's frames don't. Switching off puts them back where Edit Mode had them.
- Cooldowns, the global cooldown included, show on the ring: applied through Blizzard's own ActionButton_ApplyCooldown with the info whole, as its buttons do; one button failing no longer stops the others updating.
- Health and mana beads now follow your real health and mana. The game hands both to addons sealed, so the old sum failed quietly and showed full; each bead now has a step curve the game evaluates on the sealed share (UnitHealthPercent / UnitPowerPercent), and the addon never sees the number.
- Right-click a buff's leaf or flower (or a hovered buff) to remove it, as on the default buff frame (out of combat).
- Aura reading in a fight, when the game seals buff names, fails quietly and leaves the leaves as they were.

### Changed
- Long-buff leaves fade from bright green to dark brown as they run down (and curl past half), in place of the gold.
- Health and mana you can read at a glance: larger beads further inside the branch, a hollow ring for each twentieth still to come back, and the share left as a number when not full.
- The quest tracker stays hidden (parking it didn't hold); the Quests token brings it back.
- Macros with no icon of their own show the spell they cast, not a red question mark.
- One place per spell: other ranks of a spell (Moonwater's three Wrath keys) no longer took the top places; they sit last, faintest.

### Added (first build)
- The ring: Blizzard's bars, buffs, minimap, micro menu and bags parked; your bound spells on a braided branch round you, ranked by how often you cast them.
- Two crescents at the screen's edges at rest, one ring in a fight (placed by a secure state driver); opens again after three calm seconds.
- Long buffs as leaves (open, curling, gold, bud scar), Clearcasting, Nature's Grace and Innervate as flowers, debuffs as thorns by type with tooltips; other buffs on hover.
- Health and power beads; the moon's six tokens; /wildring to switch to and from the default interface, and a key binding.
