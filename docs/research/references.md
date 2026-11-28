# Wildring: research references

Every source behind Wildring's design, with when it was read, the question it answered, what it supports, and how
much of it was read. The attention sources from 10 Nov were gathered for Stillwater
(`D:\wow_addons\Stillwater\docs\research\references.md`) and are carried over here.

## 10 Nov 2026: attention, clutter, where players look (carried over from Stillwater)

- Lavie, N. (1995). Perceptual load as a necessary condition for selective attention. *Journal of Experimental
  Psychology: Human Perception and Performance, 21*(3), 451–468. https://doi.org/10.1037/0096-1523.21.3.451
  Supports: under high load, unattended items stop being processed, so faint edge icons are missed mid-fight.
  Read: abstract.
- Wickens, C. D., & Alexander, A. L. (2009). Attentional tunneling and task management in synthetic vision displays.
  *The International Journal of Aviation Psychology, 19*(2), 182–199. https://doi.org/10.1080/10508410902766549
  Supports: a compelling display pulls attention off the world, as does one away from the centre of scan.
  Read: abstract.
- Yeh, M., Merlo, J. L., Wickens, C. D., & Brandenburg, D. L. (2003). Head up versus head down: The costs of
  imprecision, unreliability, and visual clutter on cue effectiveness for display signaling. *Human Factors, 45*(3),
  390–407. https://doi.org/10.1518/hfes.45.3.390.27249
  Supports: overlaying information on the view saves scanning, but irrelevant overlay costs target detection, more so
  the more is shown. Read: abstract.
- Marzouki, Y., Dusaucy, V., Chanceaux, M., & Mathôt, S. (2017). The World (of Warcraft) through the eyes of an
  expert. *PeerJ, 5*, e3783. https://doi.org/10.7717/peerj.3783
  Supports: WoW experts look at informative but low-salience places more than novices. Weak: exploratory, N = 4 + 4.
  Read: abstract.
- Iacovides, I., Cox, A., Kennedy, R., Cairns, P., & Jennett, C. (2015). Removing the HUD: The impact of non-diegetic
  game elements and expertise on player involvement. In *Proceedings of CHI PLAY 2015* (pp. 13–22). ACM.
  https://doi.org/10.1145/2793107.2793120
  Supports: removing the HUD raised involvement in expert players (a first-person shooter). Read: abstract.
- Parasuraman, R., & Riley, V. (1997). Humans and automation: Use, misuse, disuse, abuse. *Human Factors, 39*(2),
  230–253. https://doi.org/10.1518/001872097778543886
  Supports: over-reliance on automation; a helper that says "press this next" invites it. Read: metadata only.

## 28 Nov 2026, 14:19: learning keys, novice to expert, overlay versus diegetic UI

Question: what should a setup helper do to move a player onto keys and keep them there, and how far should the UI
live "in the world" rather than over it?

- Grossman, T., Dragicevic, P., & Balakrishnan, R. (2007). Strategies for accelerating on-line learning of hotkeys.
  In *Proceedings of the SIGCHI Conference on Human Factors in Computing Systems* (pp. 1591–1600). ACM.
  https://doi.org/10.1145/1240624.1240865
  Supports: hotkey learning is slow, and two levers speed it up: feedback (showing the hotkey when the command is used)
  and cost (making the slow route a little slower). Their future work proposes spotting commands used often without
  their hotkey and coaching only those, and "flashing hotkeys on an on-screen keyboard". Read: abstract and
  conclusions, from the authors' PDF (https://www.dgp.toronto.edu/~ravin/papers/chi2007_learninghotkeys.pdf).
- Cockburn, A., Gutwin, C., Scarr, J., & Malacria, S. (2014). Supporting novice to expert transitions in user
  interfaces. *ACM Computing Surveys, 47*(2), 1–36. https://doi.org/10.1145/2659796
  Supports: expert techniques only pay off once the user has learned them and chooses them over the novice route;
  the interface's job is to support that transition. Read: Crossref metadata and a search summary only (the ACM page
  refused; no abstract on Semantic Scholar). Claims about spatial memory are NOT taken from it until it's read.
- Lane, D. M., Napier, H. A., Peres, S. C., & Sándor, A. (2005). Hidden costs of graphical user interfaces: Failure
  to make the transition from menus and icon toolbars to keyboard shortcuts. *International Journal of
  Human-Computer Interaction, 18*(2), 133–144. https://doi.org/10.1207/s15327590ijhc1802_1
  Supports (from its title and record only): experienced users often stay on menus and icons rather than move to
  faster keyboard shortcuts. Read: Crossref metadata only (the publisher page refused).
- Llanos, S. C., & Jørgensen, K. (2011). Do players prefer integrated user interfaces? A qualitative study of game
  UI design issues. In *Proceedings of DiGRA 2011: Think Design Play*. https://dl.digra.org/index.php/dl/article/view/514
  Supports: a "diegetic" interface doesn't by itself make players more involved; players often prefer overlay that
  presents information clearly. Read: abstract and secondary summaries, not the full paper.

Non-academic sources used for keys:
- Skill Capped's keybinding tiers (1–4, Q, E, R, F, C and Mouse 4/5 as the easiest reach while moving), as used in
  Moonwater's layout of 18 Nov 2026 (Moonwater.lua header). Read: earlier session; not re-read today.
