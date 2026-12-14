# Nightwick: game design

Incremental tower defense with an ending. Target: Steam at $7.99 to $9.99 with a free demo,
8 to 10 hours plus completionists, mobile (landscape, touch) free with one unlock.
References: Sir We Have an Orc Problem, Nodebuster, Tower Wizard, Outhold, and the horde
readability of Vampire Survivors. Own designs only: no levels, names or art of other games.

## The 1.0 target

| | Now | 1.0 |
| --- | --- | --- |
| Places, each with its own look, rule and dawn | 5 | 8 |
| Nodes in the tree (nodes that change behaviour) | 65 (25) | 90 (at least 35) |
| Posts | 6 | 8 |
| Nightmares | 8 | 12 |
| Bosses | 2 | 4 |
| Twists for repeated nights | 6 | 12 |
| Endless mode | yes, one per place | yes |

What players of comparable games complain about, and the answer here: too few places (the
journey), replaying the same level for currency (twists), upgrades that only add numbers
(oaths), no speed control (1x and 2x), an end that plays itself (the last night is a fight),
flashing that the off switch did not stop (the no-flash mode works on the whole picture).

Not planned: idle or offline income, it would remove the active play with the light. And no
stretching of the length by raising costs: more hours come only from more places and rules.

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
  pays up to 22 embers for the share of it that was held, so even a first night without a
  single kill buys a node.
- **Ember Tree**. Embers buy nodes that change the next night in a visible way.
- **Twist**. Before a night that was tried before the player chooses one of two changes, each
  with a higher reward. Nobody is asked before the first survived night, and after two losses
  in a row a third card offers the night as it was: twists make a night harder, and a weak
  player was caught in a row of them.
- **Dawn**. After 5 or 6 survived nights in a place its last night opens: longer, with one
  great wave at 80 percent or a boss. Surviving it brings the sunrise of that place and opens
  the road to the next one. The tree and the embers come along.

Every night either unlocks something or visibly moves the purse toward the next node. The
summary after each night shows how far the flame was held on a line from moon to sun, time,
nightmares banished, embers gathered, which of them are records (not after the first night,
where everything is one), and how many embers are missing for the next node.

## The journey

A map with five places. Each one bends the same two things, the light and the horde, in its
own way, so the tree grows over the whole road and the habits of the last place do not hold.

| Place | Terrain and rule | Last night | Starts at depth |
| --- | --- | --- | --- |
| The Standing Stones | Four stones throw shadows: a post behind one sleeps and the horde walks around it. A flare held on a stone for 0.7 s kindles it: it shines for 14 s and lights its own shadow | the great wave | 0 |
| The Mirror Fen | Pools carry the light 32 percent further and slow whoever wades to 62 percent, but no post can stand in them. A flare at a pool is thrown back to the opposite side at 65 percent. Posts see 23 percent less far in the mist, so they have to be where the horde is | the Shroudmoth | 5 |
| The Broken Bridge | A deck over a gorge with two ends. The horde may come from either, with a quarter of it on the other end. A backdraft throws whoever stands on the loose planks into the gorge. The horde drags the air along: the light leans 46 percent towards the end that is pressed harder and leaves the other end dark | the great wave | 9 |
| The Turning Mill | Two sails throw two long shadows that turn around the lantern once in 84 s and take 48 percent of the light. Posts in them sleep and the horde walks in them, now in one, now in the other. A backdraft throws the sails around: they turn the other way | the great wave | 12 |
| The Thin Ice | The ice carries a post for a while. After 16 s on one spot it cracks, after 28 s the post sinks and sleeps until it walks at least 26 away. No ring stands here for a whole night | the Hollow Stag | 15 |

The demo holds the first two places. The others wait behind a gate: wishlist in the demo, the
single unlock on mobile.

### The Shroudmoth

The boss of the fen. A shroud of dust hides it from every post, so damage alone does nothing:

1. It circles outside the light. Hold the **flare** on it for 1.5 s and the shroud burns off.
   A ring around the moth shows how much is left.
2. For 6.5 s it lies bare in the light and every post in reach turns to it. This is the moment
   to march the posts over.
3. It loses at most 36 percent of its health per fall, then wraps itself again: at least three
   rounds. Every 13 s it dives at the flame, with a line on the ground 2.2 s before.

### The Hollow Stag

The boss of the ice. It is empty, and what is empty cannot be hurt. It wants the light of the
lantern inside its ribs, and light is also what kills it. The flare is the answer again, but
the question is when, not how long:

1. It prowls around the light. Nothing hurts it and the flare does nothing to it.
2. Every 9.5 s it stands still and lowers its head for 2.6 s, then it charges the flame along
   the line on the ground. Only now it looks into the light: 0.9 s of flare fill it, and it
   stands there dazzled for 6.5 s with a lamp in its chest. March.
3. If it reaches the flame it bites three times, steals 24 percent of the light radius and runs
   around with it for 7.5 s. The thief can be hit as well, but it runs and the posts at the
   edge stand in the dark.

With both bosses the dawn waits until they are dead. Wounds from a lost last night stay (12 percent each, 48 at
most), and in every place a lost last night makes the next horde 12 percent thinner, five times
at most, so nobody is stuck at the end. Every other lost night makes it 5.5 percent thinner.

### The wick remembers: help until the first dawn

A clumsy player does not die of a great horde but of the few that slip past on a side without
posts: with a horde half as big the scripted novice died just as often. So until the first dawn
a lost night does not thin the horde, it makes the flame stubborn: the next night a dead flame
comes back twice per lost night (six times at most) at 60 percent and throws back what is close.
A survived night takes one loss off. Holding a lost night to the end pays one and a half times
the next node, so almost every night lights something, and a lost last night here thins the next
one by a third. The message at the start of the night says how often the flame will come back.
Who does not lose never sees it.

| Nights to the first dawn | Before | Now |
| --- | --- | --- |
| Clumsy novice (24 seeds, `tools\balance.cmd novice 24`) | more than 60 | 16 to 18 |
| Plain bot (18 journeys) | 13 to 17 | 12 to 17 |

### Deep night

A place that has seen its dawn offers a third card next to the twists: a night without a
morning. It starts at the depth of the last night, reaches its full stream after 90 s and gets
one depth deeper every 22 s until the flame dies. It pays embers like a lost night, does not
count as a try, and the longest ones of each place are kept in a list, shown in the summary. The list lives on the
device. A platform board gets the score only once the game has its own app id.

## Twists

Before a night that was tried before, one of two (the last one played is not offered again):

| Twist | What changes | Embers |
| --- | --- | --- |
| Tempest | a strong wind walks in a circle all night, flares burn half the oil | +35 % |
| Low Wick | small light, oil returns twice as fast | +30 % |
| Skitter Night | four times the skitters, all nightmares a little brittle | +25 % |
| Gloom Tide | light-eaters from the start, smaller horde, they burn twice as fast | +30 % |
| Two Fronts | the horde splits to two sides, a quarter smaller | +45 % |
| Rooted Posts | no post can be moved, they fire 60 percent faster | +35 % |

## Moving posts: a decision, not a chore

The horde changes sides every 22 s. Walking five posts over one by one took about 30 orders
per night in the bot runs: right, and a chore. What was chosen:

- **The march.** Hold the march key, point at a side, let go: all posts walk there in an arc
  and one keeps the rear. While the key is held every post shows where it would stand. It
  costs 10 oil, a 1.5 s wait, and gives the posts 150 percent more speed for 8 s. So the
  question is when and where, not how many clicks.
- **Warmth.** Posts closer than 125 to each other are joined by a thread of light, and each
  lit neighbour makes a post 40 percent faster, two neighbours at most. A ring around the
  flame gets nothing. This rule was added because the bot showed that with five posts a ring
  that never moves held the night as well as posts that were walked around.
- **The eyes** open 4 s ahead of the turn, 7 s with the node Night Watch. The node Drill makes a
  march free and quick to set up.
- **Every oath and every place asks for it.** The burning cone of the Oath of the Flame is fed
  by the posts that stand in it, with the square of their number: alone it hardly hurts. In
  the fen posts see less far, and with the Oath of the March a post that just moved looks over
  the mist. On the bridge the light goes to the end that is pressed, and posts in the dark sleep.

Rejected: an automatic march (it plays itself) and a slower front (then nothing happens).

Nights survived with the same tree by three kinds of hands, 3 seeds (2026-12-14,
`tools\balance.cmd duel 3`). The test asks for more than two to one for every oath over the
journey and in every place over the oaths:

| Oath | Place | Nights | Static ring | One by one | March |
| --- | --- | --- | --- | --- | --- |
| Flame | Stones | 62 | 5 | 26 | 22 |
| Flame | Fen | 35 | 9 | 16 | 18 |
| Flame | Bridge | 21 | 0 | 9 | 19 |
| Flame | Mill | 26 | 3 | 16 | 19 |
| Flame | Ice | 39 | 0 | 17 | 26 |
| March | Stones | 53 | 4 | 30 | 23 |
| March | Fen | 34 | 0 | 12 | 18 |
| March | Bridge | 24 | 0 | 5 | 19 |
| March | Mill | 28 | 0 | 23 | 21 |
| March | Ice | 27 | 0 | 18 | 18 |
| Ash | Stones | 60 | 6 | 26 | 22 |
| Ash | Fen | 33 | 5 | 7 | 19 |
| Ash | Bridge | 20 | 2 | 17 | 19 |
| Ash | Mill | 42 | 0 | 28 | 21 |
| Ash | Ice | 35 | 0 | 29 | 21 |

One by one costs 11 to 77 orders a night, marching 11 to 33. Over the journey
the closest call is the flame, one by one, with 4.9 to 1, over the oaths it is the fen with 2.5
to 1. A single cell of the table can be closer: in the fen ash has 1.4 and the flame 1.8, one by
one. A thicker mist would widen that, but makes the fen last up to 24 minutes.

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

- Light radius 165 at the start, held as 64 directions (wind, wedges and flare change each
  on its own). Horde density = (1 + 0.12 x depth) x horde nodes x (radius / 165)^0.7.
  Nightmare health is 1 + 0.12 x depth + 0.022 x depth squared, ember value grows 6 percent
  per depth.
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
| Hulk | 40 | 25 | 5 | 7 | depth 3 | tank, a wall for the others |
| Gloom | 20 | 36 | 2 | 4 | depth 2 | comes from any side, stops at the edge and eats a wedge of light (46 percent, 70 at most) |
| Shade | 8 | 58 | 2 | 3 | depth 8 | no post sees it outside of the flare, until it is within 42 percent of the light |
| Snuffer | 14 | 62 | 1 | 4 | depth 12 | runs to the closest burning post and puts it out for 8 s, a post that walks burns again |
| Gleaner | 34 | 30 | 3 | 5 | depth 15 | swallows embers within 52, pays one and a half times of it when it dies |

| Post | Damage | Every | Reach | Idea |
| --- | --- | --- | --- | --- |
| Spark Post | 2.5 | 0.42 s | 90 | hits the nightmare closest to the lantern |
| Hush Bell | 0 | 1.0 s | 100 | slows everything around it by half |
| Prism | 0.9 | 0.12 s | 135 | a beam through a whole line |
| Cinder Mortar | 10 | 2.3 s | 160 | a shell with a blast, best at the edge |
| Burning Glass | 34 | 3.6 s | 190 | one heavy ray at the toughest nightmare in reach, up to four times as often inside the flare |
| Storm Horn | 3 | 3.2 s | 105 | throws everything lit around it back for 0.42 s, and off the loose planks |

## Ember Tree

65 nodes. 8 wait for the full game: 3 deep nodes for the first dawn, 5 strong ones for the
second. The table lives in `src/data/skill_tree.gd` and `src/data/skill_far_nodes.gd`.

- **Flame**: light radius, bites the flame survives, slow healing.
- **Lantern powers**: backdraft and its upgrades, oil reservoir, slower burn, stronger flare.
- **Embers**: wider sweep, faster drift, auto-collect, ember value.
- **Night**: three "louder night" nodes that multiply the horde and the ember gain. They are
  the player's own difficulty and income dial.
- **Posts**: slots 2 to 5, Hush Bell, Prism, Cinder Mortar, damage, fire rate, reach, Night
  Watch and Drill.
- **The far branches**, priced for the bridge, the mill and the ice. Most of them change what
  the hands do: Second Wind (the flame comes back once a night), Afterlight (a wider light after
  a backdraft), Heavy Light (the flare slows), Pressed Embers (embers bring oil), Storm Horn and
  Long Note, Burning Tracks (a post that leaves burns the ground behind it), Running Start (posts
  hit 60 percent harder for 5 s after a walk), Burning Glass and Clear Glass (its ray goes
  through everything), Live Cinders (mortar craters burn).
- **Three oaths**, one at a time, four nodes each, all of them change behaviour:
  - **Flame**, play the lantern: the flare itself burns, what dies in it gives oil back, the
    light stays where the flare was, letting go of a long flare bursts.
  - **March**, play the posts: posts that were moved are faster, sparks leap, slowed
    nightmares take more damage, posts carry a light of their own into the dark and hit harder.
    At the mill the wind of the sails keeps posts that marched fast for twice as long.
  - **Ash**, play the embers: embers burn what they pass on their way to the lantern, those on
    the ground burn whoever steps on them, every one that arrives heals the flame a little,
    and every 120 throw a small backdraft.

Until the first dawn the tree shows what is lit, what can be lit and one step further: 16
nodes on the first visit instead of 65. The road and "Put all out" appear when there is
something to do with them.

Any lit node can be put out for a full refund, and so can the whole tree, as often as the
player likes. Trying another oath costs nothing.

## Pacing targets (checked by `test/balance/`)

The bot plays whole journeys on fixed seeds with each oath. It is a plain player: posts
towards the threat, flare in a crowd or at a Gloom, backdraft when they are close, the oath
first and then the cheapest node. Minutes of night time per place, 6 seeds (2026-12-14):

| Build | Stones | Fen | Bridge | Mill | Ice |
| --- | --- | --- | --- | --- | --- |
| Flame | 21.6 | 15.8 | 10.3 | 17.2 | 16.8 |
| March | 18.8 | 15.0 | 12.0 | 13.6 | 13.9 |
| Ash | 20.5 | 15.0 | 10.0 | 17.9 | 15.8 |
| Slowest against fastest (limit 1.5) | 1.15 | 1.05 | 1.20 | 1.31 | 1.21 |

A journey is 51 to 68 nights and 67 to 87 minutes of night time, without the time spent in
the tree and on the map. Night 1 is lost after about 30 seconds with 28 to 36 embers (the
first node costs 8), the first survived night is night 3 or 4 after 110 to 148 seconds of
play, the largest horde on screen is about 1500 to 1800 nightmares.

Moving posts must win at least twice as many nights as a static ring, with every oath and in
every place.

## Onboarding

No tutorial screen. Play starts the first night directly from the main menu button. The first
post is offered on the side the horde comes from until the player points elsewhere. The hint
to move a post stays, night after night, until one was moved: that is the rule the game
stands on. One
line of contextual text at a time, only while it matters, on a card beside the thing it talks
about and tied to it by a thread: the spot for a post, the eyes, the light-eater, the pool. The
card looks for the side that covers least and never stands on the lantern. The lines: raise a post, the light rule, no
post on the side of the horde, the eyes of the next side, the aimed flare when the first
crowd arrives, the wind, the light-eater, sweep embers, backdraft when it is bought, a free
post slot, the march, the warmth of neighbours and the rule of each place. While a post is carried the ground shows where the glare is too strong for it. A toast names every new kind of nightmare when it is first met.

## Look and sound

- Palette: near black violet for the dark, one warm amber for the flame, UI and embers,
  cold blue and violet for nightmares and their eyes. Display font Grenze Gotisch, text font
  Outfit.
- The darkness is a shader on the ground: cracked stone lit by the lantern with a
  flickering soft edge. Nightmares are one MultiMesh, drawn by a shader as silhouettes with
  glowing eyes that stay visible in the dark. A great horde is drawn in three layers: the small
  kinds shrink by up to 30 percent and fade behind the front, so the first rows and the single
  dangers (Hulk, Gloom, Snuffer, Gleaner, Shade) stand out with a lit edge, bosses on top. Who came
  first is drawn over who came later. The rules see none of this. Deaths and hits also shine less in a great horde, or the middle of the
  fight would be one white blot. Shots, beams, blasts, embers and the flame
  are drawn in code and additive glow.
- **No-flash mode** (settings): the finished picture is compared with the last one and no part
  of it may change its brightness by more than 20 percent per second, flare, dawn, hits, beams
  and the interface included. Opening a screen gets a short exception, twice in a row at most.
  Checked on captured frames, see `docs/testing.md`.
- The interface in a corner fades to 28 percent while nightmares are below it, and nothing of
  it stands in the middle of the lower edge, so a horde from below is always visible.
- Every input answers: posts land with sparks, kills pop and drop embers that fly to the
  lantern and tick the purse up, bites shake the screen, the surge warns with an arc on its
  side, the dawn washes the whole field in daylight and burns the horde away.
- Each kind has its own silhouette and way of moving: the Mite is a legged bug that hops, the
  Skitter a hooked blade with whipping tails that darts from side to side, the Brood a
  swelling sack with its young glowing inside, the Hulk a horned beast with plates and two
  fists that rocks from arm to arm, the Gloom a slow crown of arms around a glowing mouth. The Shade, the Snuffer
  and the Gleaner keep to the same cold family, the Gleaner shows the embers in its belly.
- All sounds are synthesized in code (`src/core/night_sounds.gd`). Three loops run all the
  time and `NightMix` balances them: a crackling flame bed that roars up with the flare, a
  low drone, and the voice of the horde that grows louder and climbs a fourth as the horde
  grows. Every kind dies with its own sound, embers that arrive in a chain climb a
  pentatonic scale, the flare, the turn of the front and a post losing the light can be
  heard without looking. Screen shake and reduced motion settings are respected.

## Demo and full game

- **Demo** (feature tag `demo`): the Standing Stones and the Mirror Fen with the Shroudmoth,
  the three oaths included. Their nights can be walked again without an end. After the second dawn a friendly screen thanks the player and
  offers "Wishlist the full game", "Keep playing" and the main menu. The other places stand on the
  map behind a gate, the deep nodes are marked "Waits in the full game".
- **Full game**: all places and the whole tree. On mobile the same split is one unlock.
- No store calls are made from the slice. `GameConfig.STORE_URL` is empty until the Steam
  page exists; the wishlist button then opens it. No paid random rewards, no consumables.
- Platform hooks used: achievements `FIRST_NIGHT`, `FIRST_DAWN`, stats `kills`, `nights`.
  The boards `deep_<place>` wait for the own app id, see `docs/release.md`.
