# Nightwick: game design

Incremental tower defense with an ending. Target: Steam at $7.99 with a free demo, a 5 to 6
hour arc, later mobile (landscape, touch). References: Sir We Have an Orc Problem,
Nodebuster, Tower Wizard, Outhold, and the horde readability of Vampire Survivors.

## Hook

A single lantern burns in total darkness and hundreds of nightmares pour in from every
side. Posts only work where the light reaches. A bigger flame gives more room for posts
and draws a bigger horde. It must read in a three second clip: warm circle, cold eyes
closing in from the black, embers streaming back to the flame.

## Core loop

- **Night** (90 s, the last night 120 s). The player raises and moves a few posts inside
  the lit circle and works the lantern: hold to **flare** (wider light and faster posts
  while it burns oil) and tap the **backdraft** (pushes everything in the light back and
  stuns it). Killed nightmares drop **embers** that drift to the lantern inside the light
  and must be swept with the pointer outside of it.
- The night ends when the flame takes its last bite or when the morning comes. A survived
  night pays a quarter more embers and makes the next night one step deeper.
- **Ember Tree**. Embers buy nodes that change the next night in a visible way.
- **Dawn**. The First Dawn node turns the next night into the last night: longer, with one
  great wave at 80 percent. Surviving it ends the game with a sunrise.

Every night either unlocks something or visibly moves the purse toward the next node. The
summary after each night shows time held, nightmares banished, the largest horde, embers
gathered and which of them are records.

## Rules in numbers

Source of truth: `src/data/` and `src/sim/night_params.gd`. Short version:

- Light radius 165 at the start. Horde density = (1 + 0.14 x depth) x horde nodes x
  (radius / 165)^0.7. Nightmare health grows 16 percent per depth, ember value 10 percent.
- Spawn rate ramps through the night (0.5 to 2.9 of the base rate) with a surge from one
  side every 17 s from second 20.
- Flame: 10 bites at the start. Oil: 100, the flare burns 30 per second and gives 30
  percent more light and fire rate, oil comes back at 7 per second.
- Posts must stand inside the light, 46 from the lantern and 40 from each other. A post
  outside the light sleeps. Moving a post costs half a second of setup.

| Nightmare | Health | Speed | Bite | Embers | Comes | Idea |
| --- | --- | --- | --- | --- | --- | --- |
| Mite | 3 | 50 | 1 | 1 | always | the swarm |
| Skitter | 2 | 104 | 1 | 1 | second 18 | fast, slips past slow posts |
| Brood | 11 | 40 | 2 | 3 | depth 1 | splits into 3 mites |
| Hulk | 42 | 25 | 5 | 10 | depth 2 | tank, a wall for the others |
| Gloom | 20 | 36 | 2 | 6 | depth 3 | stops at the edge and shrinks the light by 9 percent each (45 at most) |

| Post | Damage | Every | Reach | Idea |
| --- | --- | --- | --- | --- |
| Spark Post | 2 | 0.42 s | 150 | hits the nightmare closest to the lantern |
| Hush Bell | 0 | 1.0 s | 115 | slows everything around it by half |
| Prism | 0.8 | 0.12 s | 230 | a beam through a whole line |
| Cinder Mortar | 8 | 2.3 s | 270 | a shell with a blast, best at the edge |

## Ember Tree

37 nodes in the slice (34 for the demo arc and 3 that wait in the full game), laid out
around the lantern in five branches. The table lives in `src/data/skill_tree.gd`.

- **Flame**: light radius (3 steps), bites the flame survives (2), slow healing.
- **Lantern powers**: backdraft and its upgrades, oil reservoir, slower burn, stronger flare.
- **Embers**: wider sweep, faster drift, auto-collect, ember value (2 steps).
- **Night**: three "louder night" nodes that multiply the horde and the ember gain. They
  are the player's own difficulty and income dial.
- **Posts**: slots 2 to 5, Hush Bell, Prism, Cinder Mortar, damage, fire rate, reach.
- **First Dawn** (6000 embers): the last night.

Costs are tiered (8 to 30, 36 to 260, 380 to 800, 1300 to 4000, 6000) so that the first
purchase lands after night 1 and a new node is usually one or two nights away. The tree
is designed to grow to about 80 nodes for 1.0: the three deep nodes at the top are the
first of them.

## Pacing targets (checked by `test/unit/balance_test.gd`)

The bot plays whole campaigns on fixed seeds. Measured on 8 seeds: the dawn comes after 20
to 26 nights and 25 to 36 minutes of night time, night 1 is lost after about 36 seconds
with about 20 embers (the first node costs 8), the first survived night is night 9 to 11,
the largest horde on screen is 310 to 530 nightmares. The bot is a plain player: a ring of
posts, flare in a crowd, backdraft when they are close, it buys the cheapest node.

## Onboarding

No tutorial screen. Play starts the first night directly from the main menu button. One
line of contextual text at a time, only while it matters: raise a post, the light rule,
flare when the first crowd arrives, sweep embers, backdraft when it is bought, a free post
slot. A toast names every new kind of nightmare when it is first met.

## Look and sound

- Palette: near black violet for the dark, one warm amber for the flame, UI and embers,
  cold blue and violet for nightmares and their eyes. Display font Grenze Gotisch, text font
  Outfit.
- The darkness is a shader on the ground: cracked stone lit by the lantern with a
  flickering soft edge. Nightmares are one MultiMesh, drawn by a shader as silhouettes with
  glowing eyes that stay visible in the dark. Shots, beams, blasts, embers and the flame
  are drawn in code and additive glow.
- Every input answers: posts land with sparks, kills pop and drop embers that fly to the
  lantern and tick the purse up, bites shake the screen, the surge warns with an arc on its
  side, the dawn washes the whole field in daylight and burns the horde away.
- All sounds are synthesized in code (`src/core/night_sounds.gd`), with a low drone as the
  music. Screen shake and reduced motion settings are respected.

## Demo and full game

- **Demo** (feature tag `demo`): the whole slice up to the First Dawn. After the sunrise a
  friendly screen thanks the player and offers "Wishlist the full game", "Keep playing"
  and the main menu. The three deep nodes are visible in the tree and marked "Waits in the
  full game".
- **Full game**: the whole tree. After the first dawn the deep night opens: more nodes,
  deeper nights, more nightmare kinds, the true dawn at the top of the tree.
- No store calls are made from the slice. `GameConfig.STORE_URL` is empty until the Steam
  page exists; the wishlist button then opens it. No paid random rewards, no consumables.
- Platform hooks used: achievements `FIRST_NIGHT`, `FIRST_DAWN`, stats `kills`, `nights`.
  No leaderboard.
