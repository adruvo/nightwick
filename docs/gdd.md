# Nightwick: game design

Incremental tower defense with an ending. Target: Steam at $7.99 with a free demo, a 5 to 6
hour arc, later mobile (landscape, touch). References: Sir We Have an Orc Problem,
Nodebuster, Tower Wizard, Outhold, and the horde readability of Vampire Survivors.

## Hook

A single lantern burns in total darkness and hundreds of nightmares pour in from every
side. Posts only work where the light reaches. A bigger flame gives more room for posts
and draws a bigger horde. It must read in a three second clip: warm circle, cold eyes
closing in from the black, embers streaming back to the flame.

The decision the game is about: **the light is not a circle and the horde is not a ring**.
Where the light reaches and where the posts stand changes during every night, and both are
in the player's hands.

## Core loop

- **Night** (45 s at first, 9 s longer per survived night up to 90 s, the last night 120 s).
  The player raises and moves a few posts inside the light and works the lantern: point and
  hold to **flare** (a cone of light towards the pointer, faster posts inside it, burns
  light-eaters, costs oil) and tap the **backdraft** (pushes everything in the light back
  and stuns it). Killed nightmares drop **embers** that drift to the lantern inside the light
  and must be swept with the pointer outside of it.
- The night ends when the flame takes its last bite or when the morning comes. A survived
  night pays a quarter more embers and makes the next night one step deeper. A lost night
  pays up to 17 embers for the share of it that was held, so even a first night without a
  single kill buys a node.
- **Ember Tree**. Embers buy nodes that change the next night in a visible way.
- **Dawn**. The First Dawn node turns the next night into the last night: longer, with one
  great wave at 80 percent. Surviving it ends the game with a sunrise.

Every night either unlocks something or visibly moves the purse toward the next node. The
summary after each night shows how far the flame was held on a line from moon to sun, time,
nightmares banished, embers gathered, which of them are records, and how many embers are
missing for the next node.

## Light and placement: the four pressures

1. **The horde has a side.** Almost every nightmare (97 percent) comes from one front that
   turns to another side every 22 s. Two cold eyes open on the next side 4 s before it
   turns: enough to walk a post over, not enough to rebuild. From depth 5 a small flank
   (12 percent) comes from elsewhere at the same time.
2. **Posts cannot cover everything.** The glare of the flame keeps them at 60 percent of the
   light radius or further, and their reach is short, so a post guards a side and not the
   whole circle. Posts can be moved at any time (two clicks or one drag).
3. **The light is bent.** From depth 1 every night has its own wind that stretches the light
   on one side and cuts it on the other (16 to 32 percent). Posts and shots need light: the
   dark side has room for posts only close to the glare.
4. **The light is eaten.** A Gloom settles at the edge and turns its wedge dark, which puts
   the posts there to sleep. The aimed flare brings the light back and burns it. Oil is
   short, so the flare goes to the front or to the Gloom, not to both.

## Rules in numbers

Source of truth: `src/data/` and `src/sim/night_params.gd`. Short version:

- Light radius 165 at the start, held as 32 directions (wind, wedges and flare change each
  on its own). Horde density = (1 + 0.12 x depth) x horde nodes x (radius / 165)^0.7.
  Nightmare health grows 12 percent per depth, ember value 10 percent.
- Spawn rate starts at 0.5 of the base rate and gains 0.85 during the first night, 0.25 more
  per depth up to 2.4. A surge comes from the front every 17 s from second 20.
- Flame: 10 bites at the start. Oil: 100, the flare burns 30 per second, oil comes back at
  7 per second. With flare power 0.3 the light reaches 66 percent further in the aimed
  direction (falling off with the cube of the cosine), posts in the cone work up to 90
  percent faster and a settled Gloom there takes up to 16.5 damage per second.
- Posts must stand inside the light, outside the glare (0.6 of the radius) and 40 from each
  other. A post in the dark sleeps. Moving a post costs half a second of setup. A saved post
  that would stand in the dark of a new night is pulled into the light.

| Nightmare | Health | Speed | Bite | Embers | Comes | Idea |
| --- | --- | --- | --- | --- | --- | --- |
| Mite | 3 | 50 | 1 | 1 | always | the swarm |
| Skitter | 2 | 104 | 1 | 1 | second 18 | fast, slips past slow posts |
| Brood | 9 | 40 | 2 | 3 | depth 1 | splits into 3 mites |
| Hulk | 40 | 25 | 5 | 10 | depth 3 | tank, a wall for the others |
| Gloom | 20 | 36 | 2 | 6 | depth 2 | comes from any side, stops at the edge and eats a wedge of light (46 percent, 70 at most) |

| Post | Damage | Every | Reach | Idea |
| --- | --- | --- | --- | --- |
| Spark Post | 2.5 | 0.42 s | 90 | hits the nightmare closest to the lantern |
| Hush Bell | 0 | 1.0 s | 100 | slows everything around it by half |
| Prism | 0.9 | 0.12 s | 135 | a beam through a whole line |
| Cinder Mortar | 10 | 2.3 s | 160 | a shell with a blast, best at the edge |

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

Costs are tiered (8 to 30, 35 to 200, 380 to 800, 1300 to 4000, 6000) so that the first
purchase lands after night 1 and a new node is usually one or two nights away. The tree
is designed to grow to about 80 nodes for 1.0: the three deep nodes at the top are the
first of them.

## Pacing targets (checked by `test/unit/balance_test.gd`)

The bot plays whole campaigns on fixed seeds. It is a plain player: posts towards the
threat, a move at most every 0.9 s, flare in a crowd or at a Gloom, backdraft when they are
close, always the cheapest node. Measured on 8 seeds (2026-12-13):

| | Moving posts | Static ring |
| --- | --- | --- |
| Nights to the dawn | 23 to 29 | 52, 53 and not within 60 (3 seeds) |
| Night time to the dawn | 23 to 31 minutes | |
| Survived, the same 107 nights with the same tree | 24 | 8 |
| Share of those nights held | 85 percent | 69 percent |

The static ring stands at its best distance and works the lantern exactly like the moving
bot, so the difference is what placement is worth. Night 1 is lost after about 30 seconds
with 24 to 30 embers (the first node costs 8), the first survived night is night 3 or 4
after 107 to 150 seconds of play, the largest horde on screen is 210 to 380 nightmares.

## Onboarding

No tutorial screen. Play starts the first night directly from the main menu button. One
line of contextual text at a time, only while it matters: raise a post, the light rule, no
post on the side of the horde, the eyes of the next side, the aimed flare when the first
crowd arrives, the wind, the light-eater, sweep embers, backdraft when it is bought, a free
post slot. While a post is carried the ground shows where the glare is too strong for it. A toast names every new kind of nightmare when it is first met.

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
- Each kind has its own silhouette and way of moving: the Mite is a legged bug that hops, the
  Skitter a hooked blade with whipping tails that darts from side to side, the Brood a
  swelling sack with its young glowing inside, the Hulk a horned beast with plates and two
  fists that rocks from arm to arm, the Gloom a slow crown of arms around a glowing mouth.
- All sounds are synthesized in code (`src/core/night_sounds.gd`). Three loops run all the
  time and `NightMix` balances them: a crackling flame bed that roars up with the flare, a
  low drone, and the voice of the horde that grows louder and climbs a fourth as the horde
  grows. Every kind dies with its own sound, embers that arrive in a chain climb a
  pentatonic scale, the flare, the turn of the front and a post losing the light can be
  heard without looking. Screen shake and reduced motion settings are respected.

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
