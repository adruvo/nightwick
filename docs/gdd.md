# Nightwick: game design

Incremental tower defense with an ending. Target: Steam at $7.99 to $9.99 with a free demo,
8 to 10 hours plus completionists, mobile (landscape, touch) free with one unlock.
References: Sir We Have an Orc Problem, Nodebuster, Tower Wizard, Outhold, and the horde
readability of Vampire Survivors. Own designs only: no levels, names or art of other games.

## The 1.0 target

| | Now | 1.0 |
| --- | --- | --- |
| Places, each with its own look, rule and dawn | 8 | 8 |
| Nodes in the tree (nodes that change behaviour) | 90 (37) | 90 (at least 35) |
| Posts | 8 | 8 |
| Nightmares | 12 | 12 |
| Bosses | 6 | 4 |
| Twists for repeated nights | 12 | 12 |
| Achievements, kept on the device | 30 | 30 |
| Endless mode | yes, one per place | yes |
| A second road after the end | yes, 24 candles | yes |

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

- **Night** (37 s at first, 9 s longer per survived night up to 80 s, the last night 107 s, the very
  first last night 66 s). It opens in the middle of things: what would have come in the 9 s before
  is already on its way, and the first of it steps into the light within two seconds. On the first
  depth it is half as many, a few steps further out, so there is time to set the first post.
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
- **Dawn**. After 3 survived nights at the stones, 6 in the fen and 5 elsewhere the last night opens: longer, with one
  great wave at 80 percent or a boss. Surviving it brings the sunrise of that place and opens
  the road to the next one. The tree and the embers come along.

Every night either unlocks something or visibly moves the purse toward the next node. The
summary after each night shows how far the flame was held on a line from moon to sun, time,
nightmares banished, embers gathered, which of them are records (not after the first night,
where everything is one), and how many embers are missing for the next node. When nothing in the tree
can be paid yet, its first button leads right into the next night and the tree is the second one. A deep night, a
candle night and every summary on a phone use two columns: the words on the left, the numbers
and the button on the right, so a long summary never runs past the screen and a phone can show
its words a third larger.

## The journey

A map with eight places. Each one bends the same two things, the light and the horde, in its
own way, so the tree grows over the whole road and the habits of the last place do not hold.

| Place | Terrain and rule | Last night | Starts at depth |
| --- | --- | --- | --- |
| The Standing Stones | Four stones throw shadows: a post behind one sleeps and the horde walks around it. A flare held on a stone for 0.7 s kindles it: it shines for 14 s and lights its own shadow | the Fifth Stone | 0 |
| The Mirror Fen | Pools carry the light 32 percent further and slow whoever wades to 62 percent, but no post can stand in them. A flare at a pool is thrown back to the opposite side at 65 percent. Posts see 23 percent less far in the mist, so they have to be where the horde is | the Shroudmoth | 5 |
| The Broken Bridge | A deck over a gorge with two ends. The horde may come from either, with a quarter of it on the other end. A backdraft throws whoever stands on the loose planks into the gorge. The horde drags the air along: the light leans 46 percent towards the end that is pressed harder and leaves the other end dark | the great wave | 9 |
| The Turning Mill | Two sails throw two long shadows that turn around the lantern once in 84 s and take 48 percent of the light. Posts in them sleep and the horde walks in them, now in one, now in the other. A backdraft throws the sails around: they turn the other way | the great wave | 12 |
| The Thin Ice | The ice carries a post for a while. After 16 s on one spot it cracks, after 28 s the post sinks and sleeps until it walks at least 26 away. No ring stands here for a whole night | the Hollow Stag | 15 |
| The Drowned Light | The old glass gathers the light into one beam of about 115 degrees that reaches 30 percent further and turns after the pointer at 54 degrees a second. Beside it only 68 percent of the light is left. Sweeping embers on the other side turns the beam away from the posts | the Last Ship | 18 |
| The Charcoal Wood | Whatever dies leaves smoke that takes up to 46 percent of the light in its direction. It clears in about 20 s, a backdraft blows half of it away. The better a side is held the darker it gets, so the posts step aside | the Weaver | 20 |
| The Last Hill | The lantern walks up the road at 7.5 units a second and does not stop. Posts, embers and fires stay where they are on the ground: whatever stands ahead comes closer, whatever stands behind is lost in the dark | the Night Itself | 22 |

The demo holds the first two places. The others wait behind a gate: wishlist in the demo, the
single unlock on mobile.

### The Fifth Stone

The boss of the ring, the first one a player meets. There were four stones yesterday. For half
a minute the night goes on with four. Then the fifth rises between two of them and comes for the flame in heavy steps, with a furrow behind it, and throws
a shadow like the others: the posts behind it sleep.

1. It walks only while no flare lies on it. A flare holds it on the spot, a held one warms it in
   1.2 s like any stone of this place.
2. Hot, it splits open and burns: for 6.5 s a lamp for the posts and the only time it can be
   hurt. Then the earth takes it and gives it back between two other stones. Three falls at least.
3. Let through, it stops before the flame, leans over it for 2.8 s and lets itself fall.
4. When it breaks the four old stones take fire one after the other, the fire runs from stone to
   stone until the ring is closed, and nothing that stands inside is left. Then it is morning.

The rule is the one the player has just learned here (hold the flare on a stone), so nothing new
has to be explained in the first quarter of an hour.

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

With every boss the dawn waits until it is dead. The horde grows 2 percent a second meanwhile, and who still
holds 90 s after the end gathers no more embers: the bar says so once. Wounds from a lost last night stay (12 percent each, 48 at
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

| Nights to the first dawn | Without help | 0.12 | Now |
| --- | --- | --- | --- |
| Clumsy novice (24 seeds, `tools\balance.cmd novice 24`) | more than 60 | 16 to 19 | 9 to 10 |
| Plain bot (12 journeys) | 17 to 22 | 12 to 16 | 7 to 11 |

### The Weaver

The boss of the charcoal wood. It never comes down by itself, and neither flare nor damage
brings it down. The answer is the posts themselves:

1. It prowls around the light and calls broods. Nothing hurts it.
2. Every 9 s it ties the up to four closest posts with threads. A tied post is silent, and the
   weaver climbs along its threads towards the flame.
3. A post that walks tears its thread. When all are torn it falls and lies bare for 6.5 s. A
   march tears them all at once but costs oil and the good place, moving them one by one is free
   and slow. Who does nothing is bitten.

### The Last Ship

The boss of the drowned light. It never came home, because nobody held the light for it. It circles
far out with five dead lanterns.

1. The beam of the tower lights them one by one, 5.5 s for all five, faster with the flare. But the
   beam is the light of the posts too: while it rests on the ship the shore is dim. What went dark
   goes out again slowly.
2. With all five burning it steers for the light at last and runs aground. For 7.5 s the posts can
   break it, and only there.
3. Left alone it takes a run at the flame every 17 s, with its course drawn on the water 3 s
   before. Its bow is close then, and the beam lights it more than twice as fast.
4. When it is broken it does not burn: it rights itself, all its lanterns lit, and sails home along
   the beam into the morning.

### The Night Itself

The boss of the last hill. It has no body a post could hit. It breathes the light in, and the
lantern shrinks by up to 42 percent. A ring closes around it and around the lantern: once it is
closed a **backdraft** makes it choke, the light bursts out and it lies there with a body. Too
early wastes the backdraft, too late costs bites and a quarter of the light for 5 s. So the
button that saves the player in every other night has to wait here.

### What all six share

A wounded boss bleeds the light it swallowed: an ember for every hundredth of its health, half
of its reward again in all. So a lost last night still pays for the wounds, and the Oath of Ash
has something to fight with although the horde is thin: with it every wound burns on for 30
percent more. The cone of the Oath of the Flame burns a bare boss like everything else, and five
times as hard, because so large a body catches all of it. Flare and oil are the key to the Stone, the
Moth and the Stag, the beam to the Ship, posts and the backdraft to the Weaver and the Night; there the
flare is free for the horde.

The bridge and the mill keep a last night without a boss, on purpose: their last nights are the two
that already turn on the trick of the place (both ends at once, two shadows that turn), and two
good climaxes were worth more than four.

### The end of the road

The dawn on the last hill has a scene of its own (`ClosingScene`). The eight places wake up one
after the other, then the only button is "Put the flame out": the player does by hand what the
whole game was against. The posts fade, and the names roll up through the morning
(`CreditsRoll`: who made it, the engine, GodotSteam, the fonts, how many nights the player carried
the lantern, the licence of the engine); a press ends the roll. After the words of the end come
two reasons to go on: the way back
(below), and the deep nights. Every place has a
**deep lamp** that lights up for a deep night of 2:30. The map shows all eight. At the end of the
road the bot holds 2:20 to 3:55 in the first three places and 1:15 to 2:50 in the others, so the
first lamps are close and the last ones ask for a better hand and the rest of the tree.

### The way back

Before, only the eight deep lamps were left after the end: about 20 minutes, the same hands
everywhere and one build (ash) that lit nearly all of them. The second road is made of pieces
the game already had, put against each other (`src/sim/way_back.gd`):

- **What was beaten has moved.** In every place waits a boss that never stood there: the Weaver
  in the stones, the Stag in the fen, the Shroudmoth on the bridge, the Night Itself at the mill
  and on the ice, the Stag at the lighthouse, the Shroudmoth in the wood, the Weaver on the hill.
- **The twist argues with the oath.** Each oath meets another twist in a place: the flame a low
  wick on the ice, the march two fronts in the stones, the ash the tide of night on the ice. So the same
  place asks for something else per build. Since 0.9.3 every place meets the ash with a twist that
  argues with it (skitters, still air, restless dark or the tides), the flame in seven places and
  the march in four.
- **The ash makes the dark deeper.** The ash lit nearly every candle at the first try. While it
  burns, alone or beside another oath, a candle night is `WayBack.DEEPER_WITH_ASH` depths deeper,
  and beside the march `WayBack.DEEPER_MARCH_AND_ASH` more (since 0.9.4).
- **Embers are not made brittle by the march.** The march makes a slowed nightmare three times as
  brittle for the posts; for the embers it counts only as much as a lone oath of ash can make it
  (`NightEmbers.BRITTLE_MOST`). On the first road nothing changes: there only one oath burns.
- **A candle per oath and place, 24 in all.** A candle night lasts two minutes and ends only when
  the morning is there and the boss has fallen. It starts at depth 23 and gets one deeper every
  four candles. A lost one leaves the next horde thinner and the boss wounded, like a last night.
- **The reward is a build that was not possible before.** Eight candles let a second oath burn
  beside the first, all 24 the third. From then on it is four depths deeper.
- The tree changes an oath in one step, the old branch is paid back in full.

Measured with the bot from the saves at the end of its first road, two seeds per oath, three laps
with the oaths in turn, measured again for 0.9.4 (2026-12-15):

| | Before | Now |
| --- | --- | --- |
| What is left after the end | 8 deep lamps | 24 candles and 8 deep lamps |
| Night time to finish it | about 20 min | 59 to 72 min |
| Nights | 8 | 31 to 41 |
| Tries per candle | | 1.12 to 2.25 a lap, the most 5 (0.9.3: 1.00 to 2.38, the most 8) |
| Ash alone, tries per candle | | 1.38 and 1.88 (0.9.2: 1.38 and 1.25; the flame alone 2.00 and 2.12) |
| March and ash together | | march 1.25 and 1.75, ash 1.12 to 1.50 (0.9.3: 1.00 to 1.38) |
| Bosses per place | 1 | 2 |
| Builds that can win a place | one oath | every oath, then two and three at once |

On the first road the bot made 17 to 25 orders a minute with every oath and flared 75 to 93
percent of the time, so a second road with another oath alone would not have played differently.
That is why the twists argue with the oath, and the reward is two oaths at once.

In 0.9.2 the ash alone lit 11 of 16 candles at the first try and beside another oath nearly all.
Twists that argue with it in all eight places changed nothing measurable (1.25 to 1.50 tries per
candle), so the dark is deeper while it burns: three depths gave 1.62 and 1.88, five 1.75 and 2.25
with one candle needing eight tries, four 1.50 and 2.00. The march beside the ash still lit its
candles at the first try (1.00 to 1.38); that pair was the strongest build of the second road.

In 0.9.4 the pair got a cap and a cost. The march made slowed nightmares 3.4 times as brittle and
the embers used all of it: capping that for embers alone moved the pair from 1.05 to 1.15 tries a
candle (a quick check from the end saves, both oaths sworn, 18 runs of eight candles). The dark is
also deeper while the two burn together: four depths more gave 1.00 to 1.75, six 1.12 to 1.75 in
the full laps. The same four depths for the ash beside any oath made the flame and the ash 2.1 to
3.4 tries a candle in the quick check, so it is the march and the ash only. The one candle of eight tries (the flame
beside the ash in the fen, under a dry well) was the dry well, not the pair: in the fen the flame
lost 5, 5, 1, 2, 8 and 1 times with it. The fen now gives the flame a low wick (4 and 5 tries at
worst) and the dry well went to the mill, where the flame had needed one try (now 4 at worst). With six depths
the ash in the stones under still air failed eight times at depth 43, the deepest candle of the
road; the stones now give the ash the tides (still air stays at the mill, 5 tries at worst).

### Deep night

A place that has seen its dawn offers a third card next to the twists: a night without a
morning. It starts at the depth of the last night, reaches its full stream after 90 s and gets
one depth deeper every 22 s until the flame dies. It pays embers like a lost night, does not
count as a try, and the longest ones of each place are kept in a list, shown in the summary. The list lives on the
device. A platform board gets the score only once the game has its own app id.

## Twists

Before a night that was tried before, one of two (the last one played is not offered again).
Each one changes what the hands do, and each argues with one oath more than with the others:

| Twist | What changes | Embers | Argues with |
| --- | --- | --- | --- |
| Tempest | a strong wind walks in a circle all night, flares burn half the oil | +35 % | flame: the cone must chase the light |
| Low Wick | small light, oil returns twice as fast | +30 % | flame: less room for the cone to feed |
| Skitter Night | four times the skitters, all nightmares a little brittle | +25 % | ash: quick bodies outrun the embers |
| Gloom Tide | light-eaters from the start, smaller horde, they burn twice as fast | +30 % | flame: the flare goes to the glooms, not to the horde |
| Two Fronts | the horde splits to two sides, a quarter smaller | +45 % | march: one march cannot face both |
| Rooted Posts | no post can be moved, they fire 60 percent faster | +35 % | march: never offered from the bridge on |
| Still Air | embers neither drift nor gather themselves, only the pointer lifts them, unswept ones fade after 9 s | +40 % | ash: an ember burns only while it flies, and the pointer is also the aim of the flare |
| Dry Well | oil does not come back by itself, every banished nightmare gives 0.9 | +40 % | flame: the flare has to be earned by kills (its oath gives oil for kills in the cone) |
| Restless Dark | the front turns every 11 s instead of 22, the eyes open at most 5 s ahead, horde 10 percent smaller | +35 % | ash: embers lie where the horde was, the posts must already be elsewhere |
| Eclipse | from second 12 on, every 18 s the moon covers the flame for 5 s and takes 32 percent of the light; a note comes 2.5 s ahead | +35 % | march: posts at the edge sleep, they must step in before the moon comes |
| Hungry Flame | the flame loses a bite every 10 s, never the last one; every ember that reaches it gives 0.05 back | +35 % | march: the posts stand far out, but the embers must come home |
| Tide of Night | the stream comes in waves, 8 s at 1.9 times and 6 s at a quarter, horde 10 percent smaller | +30 % | ash: a flood is a test of the backdraft and the burst, the ebb is the time to move |

The six new ones are offered only from the Broken Bridge on: the stones and the fen teach the
old six first. The bot takes the old ones first, a new one that argues with its own oath after
the others and Rooted last. On the way back seven of the 24 candle nights now meet a new twist (see
`WayBack.TWISTS`): every new twist argues there with the oath its candle is about at least once.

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
  by the posts that stand in it, with the square of their number: alone it hardly hurts. A post
  that walked less than 22 s ago feeds it fully, one that stands longer counts 0.6. In
  the fen posts see less far, and with the Oath of the March a post that just moved looks over
  the mist. On the bridge the light goes to the end that is pressed, and posts in the dark sleep.

Rejected: an automatic march (it plays itself) and a slower front (then nothing happens).

Nights survived with the same tree by three kinds of hands, 3 seeds (measured again for 0.9.7,
2026-12-22, the numbers of the `duel_*_test.gd` files). The test asks for more than two to one for every oath over the
journey and in every place over the oaths:

| Oath | Place | Nights | Static ring | One by one | March |
| --- | --- | --- | --- | --- | --- |
| Flame | Stones | 45 | 10 | 24 | 24 |
| Flame | Fen | 37 | 5 | 22 | 18 |
| Flame | Bridge | 20 | 0 | 9 | 19 |
| Flame | Mill | 29 | 0 | 11 | 20 |
| Flame | Ice | 33 | 0 | 8 | 18 |
| Flame | Lighthouse | 35 | 0 | 11 | 20 |
| Flame | Wood | 31 | 0 | 5 | 18 |
| Flame | Hill | 25 | 0 | 4 | 21 |
| March | Stones | 42 | 10 | 26 | 24 |
| March | Fen | 25 | 2 | 10 | 18 |
| March | Bridge | 21 | 0 | 2 | 18 |
| March | Mill | 36 | 0 | 18 | 22 |
| March | Ice | 39 | 0 | 21 | 19 |
| March | Lighthouse | 32 | 0 | 21 | 19 |
| March | Wood | 26 | 0 | 8 | 18 |
| March | Hill | 19 | 0 | 12 | 18 |
| Ash | Stones | 42 | 8 | 24 | 23 |
| Ash | Fen | 26 | 4 | 9 | 18 |
| Ash | Bridge | 18 | 2 | 13 | 18 |
| Ash | Mill | 44 | 0 | 22 | 20 |
| Ash | Ice | 29 | 0 | 21 | 18 |
| Ash | Lighthouse | 43 | 0 | 26 | 19 |
| Ash | Wood | 33 | 1 | 23 | 18 |
| Ash | Hill | 27 | 0 | 14 | 21 |
| Every oath | Stones | 129 | 28 | 74 | 71 |
| Every oath | Fen | 88 | 11 | 41 | 54 |
| Every oath | Bridge | 59 | 2 | 24 | 55 |
| Every oath | Mill | 109 | 0 | 51 | 62 |
| Every oath | Ice | 101 | 0 | 50 | 55 |
| Every oath | Lighthouse | 110 | 0 | 58 | 58 |
| Every oath | Wood | 90 | 1 | 36 | 54 |
| Every oath | Hill | 71 | 0 | 30 | 60 |

One by one costs 10 to 85 orders a night, marching 12 to 38. Over the oaths the closest calls
are the stones (march 2.5 to 1) and the fen (one by one 3.7 to 1). The flame alone stood at 2.0
in the stones and the fen; since a post that walked lately feeds the cone more than one that
stood, it is 2.4 to 1 in the stones and 3.6 (march) and 4.4 (one by one) in the fen.
From the bridge on a static ring wins next to nothing, and on the last hill nothing at all: there
the march is the way, one by one is too slow for posts that have to keep up with the lantern.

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
  per depth up to 2.4. A surge comes from the front every 17 s from second 12.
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
| Skitter | 2 | 104 | 1 | 1 | second 10 | fast, slips past slow posts |
| Brood | 9 | 40 | 2 | 3 | depth 1 | splits into 3 mites |
| Hulk | 40 | 25 | 5 | 7 | depth 3 | tank, a wall for the others |
| Gloom | 20 | 36 | 2 | 4 | depth 2 | comes from any side, stops at the edge and eats a wedge of light (46 percent, 70 at most) |
| Shade | 8 | 58 | 2 | 3 | depth 6 | no post sees it outside of the flare, until it is within 42 percent of the light |
| Snuffer | 14 | 62 | 1 | 4 | depth 12 | runs to the closest burning post and puts it out for 8 s, a post that walks burns again |
| Gleaner | 34 | 30 | 3 | 5 | depth 15 | swallows embers within 52, pays one and a half times of it when it dies |
| Shieldback | 30 | 34 | 3 | 7 | depth 19 | its plate stops 88 percent of what comes from ahead: hit it from the side, with a blast, or stun it |
| Whisperer | 9 | 52 | 2 | 4 | depth 21 | waits outside of the light until six are there, then all run in at once. A flare wakes them one by one |
| Wisp | 6 | 32 | 2 | 3 | depth 9 | follows the flare: in its cone it runs 1.9 times as fast and drinks 0.35 oil a second. The flare goes elsewhere, or the posts take it first |
| Howler | 26 | 44 | 3 | 6 | depth 17 | when it falls, everything within 95 shakes off its stun and runs 1.45 times as fast for 2.5 s. It must fall far from the flame: reach, the mortar, the glass |

| Post | Damage | Every | Reach | Idea |
| --- | --- | --- | --- | --- |
| Spark Post | 2.5 | 0.42 s | 90 | hits the nightmare closest to the lantern |
| Hush Bell | 0 | 1.0 s | 100 | slows everything around it by half |
| Prism | 0.9 | 0.12 s | 135 | a beam through a whole line |
| Cinder Mortar | 10 | 2.3 s | 160 | a shell with a blast, best at the edge |
| Burning Glass | 34 | 3.6 s | 190 | one heavy ray at the toughest nightmare in reach, up to four times as often inside the flare |
| Storm Horn | 3 | 3.2 s | 105 | throws everything lit around it back for 0.42 s, and off the loose planks |
| Torch Post | 0 | 0.5 s | 105 | does not shoot, it is a small lantern of its own: posts can stand beyond the edge of the light |
| Ember Wire | 4.5 | 0.25 s | 210 | a glowing wire to the closest other post (never one on its own spot) burns whatever crosses it |

## Ember Tree

The card beside the tree shows the chosen node, what it changes in numbers, and under it the
main numbers of the whole lantern (light, oil, flame, posts, damage, speed). What the node
changes is lit there and shows the number it would have. Rows that do not fit a low screen are
left out, so the button never moves off the card.

90 nodes. 33 wait for the full game: 3 deep nodes for the first dawn, 5 strong ones for the
second, 25 for the third to the seventh. The table lives in `src/data/skill_tree.gd` and `src/data/skill_far_nodes.gd`.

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
- **The last branches**, from the third dawn on. Torch Post, Ember Wire and their nodes (a wider
  torch, Pitch that burns in its light, barbed and double wires), Deep Breath (a backdraft heals),
  Inward Wind (it sweeps the embers), Heavy Steps (posts that land throw back), Last Stand, Long
  Threads (warmth reaches further), Twin Mortar, Wide Prism, Forked Spark, Cracked Bell, and the
  last steps of light, oil, force and slots.
- **Three oaths**, one at a time, four nodes each, all of them change behaviour:
  - **Flame**, play the lantern: the flare itself burns, what dies in it gives oil back, the
    light stays where the flare was, letting go of a long flare bursts.
  - **March**, play the posts: posts that were moved are faster, sparks leap, slowed
    nightmares take more damage, posts carry a light of their own into the dark and hit harder.
    At the mill the wind of the sails keeps posts that marched fast for twice as long.
  - **Ash**, play the embers: embers burn what they pass on their way to the lantern, those on
    the ground burn whoever steps on them, every one that arrives heals the flame a little,
    and every 120 throw a small backdraft. Past depth 15 embers burn 30 percent hotter per
    depth, up to depth 24: the hordes there are tougher and thinner, so fewer embers have more to
    do. From depth 22 on, on the last nights of the wood and on the hill, they burn hotter still (0.15.0):
    the walking light leaves many behind in the dark. A deep night gets none of that and stops at
    depth 24, without that end a deep night with the ash never ended.

Until the first dawn the tree shows what is lit, what can be lit and one step further: 16
nodes on the first visit instead of 90. The road and "Put all out" appear when there is
something to do with them.

Any lit node can be put out for a full refund, and so can the whole tree, as often as the
player likes. Trying another oath costs nothing, and is one press: the
old oath goes out and the new one is lit as far as the embers carry.

**At a glance.** What burns settles to a dim ember, what can be paid glows with its price on an
amber tag, what cannot be paid yet shows a ring that fills with the purse, and what is locked is
small and has no price. Above the words of a node stand how many lights are within reach and the
**next big light**: the cheapest way to a node that changes how a night is played (`TreeGoal`),
with what is missing. It is marked in the tree and a press leads to it. The card always tells light, oil, flame and posts of
the lantern: before they go, the faces of the next night and the next goal make room. A node tells its numbers
as before and after (`NodeChange`). No line crosses another or runs through a foreign light, a
test checks it.

## What the night leaves behind

From the Turning Mill on a light of the tree costs two or three nights. So the night pays itself: every
one that was held for at least a fifth, won or lost, leaves two things in the ash, and the player takes
one (`src/sim/keepsakes.gd`). It is a small thing somebody carried here before, with one plain sentence
that says what the hands should do differently now. It stays until the dawn of the place and burns out in
it, so every place grows a small build of its own and the next one starts clean.

Eight things change how a night is played (0.15.0, the rules are in `src/sim/night_finds.gd`). Each may be
taken twice and is stronger then:

| Thing | Rule | What the player does with it |
| --- | --- | --- |
| Hand mirror | the flare shines behind you too, at half strength | turns so that both sides are lit |
| Lookout's lamp | posts at the rim of the light work 60 % faster | stands far out, and risks them |
| Smoked glass | posts may stand right at the feet and work 60 % faster there | pulls the ring close, and out again when a boss attacks or lies bare: a march leads them out to it then |
| Keeper's glove | the post moved last works more than twice as fast | moves one post again and again |
| Bone whistle | a post moved by hand throws them back where it lands, every 3 s at most | uses posts as a weapon |
| Slow match | after 5 s of rest the flare begins with a burst | taps the flare, does not hold it |
| Lung valve | after a backdraft every post works 80 % faster for 6 s (needs the backdraft) | blows it for the posts, not to be saved |
| Ember eye | what comes close to the flame takes 60 % more | lets them come |

At the start of a night the bar tells the rule of one kept thing, another one every night.

The eleven things of 0.14.0 only made a number larger. They are offered only when fewer than two of the
others are left, and a save that holds them keeps them and their effect:

| Thing | Does | At most |
| --- | --- | --- |
| A whole pane | light +8 | 3 |
| Old flint | damage of the posts +6 % | 3 |
| Bellows leather | speed of the posts +5 % | 3 |
| Braided wick | 3 more bites for the flame | 3 |
| Half a flask of oil | oil +25 | 3 |
| Ferryman's glass | reach of the posts +6 % | 3 |
| Ash sieve | embers +12 % | 3 |
| Owl feather | embers drift half as fast again | 2 |
| Tin cowl | the flare burns 12 % less oil | 3 |
| Bag of salt | the horde is 4 % smaller | 3 |
| The last match | the dead flame comes back once a night | 1 |

The two are always the same for the same night, so nothing is won by loading a save. The choice stands
on the summary beside the numbers of the night, and the way on opens when one is taken; who closes the
game there is asked again. What is kept is shown by its signs in the corner of the tree. It works neither
in deep nights nor on the way back. Because of it the
hordes of the last five places are larger than they were in 0.13.

## Who is at home where

From the ice on every place had the same mix of the same bodies. Now each late place has a crowd
of its own (`Places.AT_HOME`): runners and Shades in the shadow of the mill, Hulks and Gleaners on the ice, Glooms and
runners out of the water at the lighthouse, Snuffers and Broods in the charcoal wood, Shieldbacks
and Shades before the last morning. The way back takes from all of them, as before.

## Pacing targets (checked by `test/balance/`)

The bot plays whole journeys on fixed seeds with each oath. It is a plain player: posts
towards the threat, flare in a crowd or at a Gloom, backdraft when they are close, the oath
first and then the cheapest node. Minutes of night time per place, 4 seeds (2026-12-23, the
numbers of `journey_test.gd`, 0.15.0):

| Build | Stones | Fen | Bridge | Mill | Ice | Light | Wood | Hill |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Flame | 7.8 | 11.7 | 12.6 | 13.0 | 18.8 | 17.8 | 8.9 | 13.2 |
| March | 6.8 | 9.4 | 14.3 | 13.5 | 20.3 | 16.0 | 9.3 | 10.8 |
| Ash | 6.1 | 12.6 | 11.4 | 10.1 | 16.0 | 16.4 | 12.4 | 11.4 |
| All three | 6.9 | 11.2 | 12.8 | 12.2 | 18.4 | 16.7 | 10.2 | 11.8 |
| The same in 0.14 | 7.5 | 12.9 | 12.6 | 12.5 | 17.1 | 16.4 | 12.8 | 11.4 |
| Slowest against fastest (limit 1.5) | 1.28 | 1.34 | 1.26 | 1.34 | 1.27 | 1.11 | 1.38 | 1.22 |
| All three, minutes from the start to the dawn | 6.9 | 18.2 | 30.9 | 43.1 | 61.5 | 78.2 | 88.4 | 100.2 |
| The same in 0.14 | 7.5 | 20.4 | 33.0 | 45.5 | 62.6 | 79.0 | 91.8 | 103.2 |
| Nights from the start to the dawn | 9.0 | 18.9 | 28.5 | 37.6 | 52.8 | 66.8 | 74.9 | 83.8 |
| The same in 0.14 | 9.5 | 20.9 | 30.5 | 39.8 | 53.5 | 66.7 | 77.2 | 85.7 |

In 0.15.0 the first place and the lighthouse got a boss, and the keepsakes ask for something instead of
giving a little by themselves. The horde of the first last night is thinner for its boss
(`Places.BOSS_HORDE`), the late hordes are 2 to 19 percent smaller, and the whole road is 3 percent shorter
than in 0.14. A boss at the bridge or the mill would have to be paid for the same way.

In 0.15 a journey is 91 to 107 minutes of night time. In 0.14 it was 95 to 111 minutes of night time, without the time spent in the tree and on the map: 9
percent shorter than in 0.13. All of it came off the road behind the bridge, where the lantern now
grows with every night: about half of them light a node (45 to 54 percent at the mill, the ice
and the lighthouse, 39 to 47 before) and all of them leave something to keep. The hordes there are 12 to 35
percent larger to carry that. A crowd of its own in every late
place moved the oaths against each other: stronger weights than those in `Places.AT_HOME` put the ice, the
wood and the hill over the limit of 1.5 on the way there.

Half of the time the stones and the fen gave away in 0.13 went to the ice and the lighthouse, which are
still the slowest part of the road. The two first lights behind the oath of the
flame cost less (220 and 500), the fen would stand at 1.8 without that and the thinner horde. Night 1 is
lost with 32 to 38 embers (the first node costs 8), the first survived night is night 2 after
about 63 seconds of play, the largest horde on screen is about 1400 to 1850 nightmares. 71 to 79
of the 90 nodes are lit at the end.

On the last hill all posts have to move. The walk was 9 units a second at first: that left the
other oaths 1.5 times slower, at 7.5 it was 1.19 and later 1.45 again, with one ash seed needing
26 minutes for the last night there. A slower walk (6.5) did not help: the ash then needed 17
minutes on average and the hill stood at 1.64, it is the lost nights on the way up, not the walk.
In the fen the flame is slowest since its cone asks for posts that walk (1.45).

In 0.9.7 the eleven lights that cost 24,000 to 36,000 embers and the two at 22,000 became 2,000 to
5,000 cheaper. On the bridge nearly every night lit a node, at the mill the horde is thinner, a night
pays half and only two nights in five did. Measured on six other seeds than the test (5 to 10, three
oaths, both builds): nights that light a node went from 40 to 44 percent at the mill, 43 to 50 on the
ice and 41 to 47 at the lighthouse, the longest wait there from 5 nights to 4, and the oaths stand
1.11, 1.22 and 1.06 apart instead of 1.20, 1.36 and 1.25. On the four seeds of the test the ice is the
closest call now (1.49). A deeper cut (4,000 to 6,000) was tried first and put the mill and the hill at
1.54.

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
  fight would be one white blot. The Wisp is a pale drop with fluttering wings and a warm heart, the Howler a hunched wolf with a mane of spikes and a cold fire in its open jaws. Shots, beams, blasts, embers and the flame
  are drawn in code and additive glow.
- **No-flash mode** (settings): the finished picture is compared with the last one and no part
  of it may change its brightness by more than 20 percent per second, flare, dawn, hits, beams
  and the interface included. Opening a screen gets a short exception, twice in a row at most.
  Checked on captured frames, see `docs/testing.md`.
- The interface is a solid frame: a bar at the top and a dock at each side, and the night is
  seen through the window between them. Before, panels faded to 28 percent over the horde, and
  in the wood neither the horde nor the panel could be read. Now nothing lies on the other: the
  picture is centred and zoomed for the window, so the whole light and its edge stay in view.
- Every input answers: posts land with sparks, kills pop and drop embers that fly to the
  lantern and tick the purse up, bites flash and are heard, the surge warns with an arc on its
  side. At dawn a line of fire runs out from the lantern: nightmares char, break and fly off as
  ash, behind the line the place lies in the low sun with long shadows and birds (0.11.0).
- However great the horde, the keeper (a line of light, a clearing), the posts and the bodies at
  the edge of the light stand out; the rows behind them sink into one dark mass (0.11.0).
- A post that sleeps in the dark can always be found: a cold round under it, a moon over it (0.12.0).
- A lost night names who took most of the flame, with its portrait and what helps against it. A
  flame under a third is heard beating (0.12.0).
- The journey map is one painted land from the stones to the last hill. A place is in the fog, at
  night or in its morning, and the keeper walks the road to the one that is chosen (0.11.0).
- Each kind has its own silhouette, size and gait (0.10.0): the Mite is a starved thing on all fours with a skull held low that hops,
  the Skitter a low runner with a glowing sting over its back, the Brood a beast bent under a
  swollen sack with one heart beating in it, the Hulk a shaggy hill with horns and dragging fists, the Gloom a drifting
  bell with long arms, the Shade a thin figure with open hands, the Snuffer a stooped candle
  thief without a face, the Gleaner a bloated scavenger with a fire behind its ribs, the Whisperer a thin body with
  its head split open, the Wisp a burning skull. Until 0.15.0 five of them had round eyes, spots and
  ears and looked friendlier than the night they stand for. In the dark they are ink and eyes,
  in the light they show their own colours, burn on the side of the flame and throw a shadow.
- Each boss has a silhouette of its own that changes with what it does, and every third of its
  health it loses opens another glowing crack in it. The Shroudmoth is a death's-head moth: its
  wings are folded into a narrow dart while it is wrapped, thrown wide open with two great eyes
  when the flare strips it, swept back in a dive, and every lost third tears a notch out of them.
  The Hollow Stag carries a crown of antlers high while it prowls and swings it forward when it
  lowers its head to charge; its cage of ribs is a cold hollow until a lamp burns in it, a warm
  coal and a soft glow on the ground (0.9.4), never a white blot over the bones. Its bones are
  the lightest thing on the ice, moon pale while it is hollow and warm with a lamp in it, with inked
  edges (0.9.7), and the cracks of the ice are fainter, so the thin legs of the horde and the white
  cracks under a post are the brightest lines there. A post that sleeps has a bright cold rim, so it
  is found in the dark and in the crowd. The
  Weaver rears and lifts its front legs before it spins, draws them in while its threads hold and
  the web on its back burns, and lies with its legs flung out and their ends curled when it falls. The
  Night Itself is torn mist hung with eyes around a maw of teeth that gapes and swallows the mist
  when it breathes, its eyes all turned on the flame. Choked it takes a body (0.9.6): a mask of
  old bone with shut, glowing eyes and a sewn maw under a crown of horns, a torn mantle of mist
  behind it, the light it swallowed burning around its edge like the sun around an eclipse and
  leaking out through veins in the dark. It heaves at every gasp and shudders in its last third. The
  face reads first however hurt it is (0.9.7): the mask looks at the player, upright on every side of
  the lantern, with a wide brow, a narrow chin, a dark edge, slanted slit eyes in ink sockets and a
  stitched grin; the horns pale towards their tips. Every lost third opens a dark crack in the bone,
  never a bright one, and the veins of light stay off the mask, inside the body and dimmer than the
  eyes. When it falls it cracks open with light,
  swells, bursts into pieces that fly apart and burn away, and rays run out over the hill
  (`NightFall`, about two seconds, with the one swing of the picture). While a boss falls and
  while a night ends in its dawn the HUD is quiet: no hint, no note in the bar, and toasts (an
  achievement) are kept and told on the next calm screen (0.9.7).
- At night every place keeps its own drawing in the dark: moonlight picks out the brighter parts
  of its ground (paving, furrows, cracks in the ice, rock layers, stumps, the road), so the eight
  places differ beyond the light as well, and the ground between stays deep for the horde.
  The three first places, where the dark was mostly mist, got a drawing of their own in 0.9.3:
  six paved avenues and an outer ring of great slabs run out from the Standing Stones into the
  turf, the Mirror Fen has wet runnels that catch the moon between dark tussocks, and far below
  the Broken Bridge a river winds over pale scree through the mist of the gorge. Since 0.9.4 the
  runnels of the fen are wider, with dark peat banks and a thin sheen, so they read in the mist.
- A boss stands dark against its own light: the glow around it is drawn under the nightmares,
  and its rings and the ring of a hint that points at it lie outside its body.
- The keeper is the hero of the picture (0.10.0): a tall hooded figure with a red scarf and a
  lantern on a staff. It turns to the danger, leans into a flare, flinches at a bite, crouches when
  the flame runs low, walks on the last hill and takes the hood off at dawn.
- Every post is a thing of its own with its own light: a spark fork, a bell in its gallows, a crystal
  in a claw, a mortar, a mirror on a tripod, a horn, a torch basket and a reel of glowing wire.
  Asleep it is cold iron. The buttons of the HUD show the same figures.
- The dawn rises from one side of every place: rays, long shadows of things that stand outside the
  picture, a line of night that draws back over the ground, colours of the place itself.
- The interface is forged: iron plates with brass corners around the night, buttons of hammered
  iron, the main button hot from the fire, the night a burning wick, the tree branches with embers
  inside.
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
- The wishlist button (the end of the demo and the gate on the map) opens the store page only
  once the game has its own Steam app id (`StorePage`): in the Steam overlay, or in the browser
  when there is no overlay. While the app id is Valve's test app 480 it only says that the page
  comes with the Steam release. No paid random rewards, no consumables.
- Platform hooks used: 30 achievements (`Achievements.IDS`, see below), stats `kills`, `nights`,
  `nights_won`, `twists_won`, and the boards `deep_<place>`. While the app id is 480 nothing of it
  is written to Steam, see `docs/release.md`.

## Achievements

Thirty, defined in `src/sim/achievements.gd` and kept on the device by `AchievementBook`, so they
work offline, in the demo and on phones. Most are read from the save, so an old save earns what it
already did the next time the main menu opens. The platform gets the same unlocks once the game has
its own app id. The main menu shows them under "Achievements and Boards", unlocked first.

| Group | Achievements |
| --- | --- |
| The road | survive a night, the dawn of each of the eight places (six of them name the boss) |
| The way back | the first candle, eight candles (two oaths), all 24 |
| Deep nights | play one, light a deep lamp (2:30), all eight lamps, five minutes |
| The tree | all four nodes of each oath, half the tree at once, the whole tree at once |
| Twists | survive a twist, survive each of the twelve |
| The horde | 10,000 and 100,000 banished, 2,000 on the field in a survived night, a night from depth 5 with the flame whole at the end, meet all twelve kinds, a hundred survived nights, a last night from the mill on won at the first try |

The whole tree needs three oaths at once, so it comes only after all 24 candles: it is the
completionist's last light.

## Boards of the deep nights

The same screen has a tab with the eight places: the best deep night of each, the three longest
runs on this device and, where the platform keeps a board of all players and the game may use it
(`DeepBoard.has_global`), the top three of everyone. Until then the tab says that the board of all
players opens with the Steam release, and shows the device runs: the local list is the fallback,
not an empty screen.
