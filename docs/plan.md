# Nightwick: state and plan

## State (0.15.0, milestone 7: the content of 1.0)

Playable from the main menu over eight places to the end of the story:

- A journey map with the Standing Stones, the Mirror Fen, the Broken Bridge, the Turning Mill,
  the Thin Ice, the Drowned Light, the Charcoal Wood and the Last Hill, each with its own
  ground, terrain that bends the light and the horde, a rule, a last night and a dawn. Each one gives a reason to move the posts.
- Six bosses. The Fifth Stone stands still while a flare holds it and splits when it is hot, the Shroudmoth
  must be uncovered by the flare, the Hollow Stag filled with it at the right moment, the Last Ship wants
  the beam of the tower until its lanterns burn, the Weaver falls when the posts walk, the Night Itself
  chokes on a backdraft. The bridge and the mill end with the great wave.
- Eight posts, twelve nightmares (the Wisp follows the flare, the Howler maddens the horde
  where it falls).
- A closing scene with the credits rolling through the morning (the credits can also be opened
  from the main menu), and after it two reasons to go on: the way back (24 candles, the bosses have
  moved, two and later three oaths burn at once) and eight deep lamps.
- An Ember Tree with 90 nodes. Three oaths make three builds, 37 nodes change behaviour,
  every node can be put out for a full refund. The tree says what is within reach, what a node
  changes in numbers, the main numbers of the whole lantern and which big one is next.
- Twelve twists, each argues with one oath, and after the dawn of a place its deep night:
  endless, with a list of the longest runs.
- Thirty achievements and the boards of the deep nights on one screen of the main menu. Both are
  kept on the device; the board of all players is shown where the platform has one.
- The march: all posts move with one order, with a preview. Posts that stand together warm
  each other.
- 1x and 2x speed, a no-flash mode for the whole picture, a solid frame of the interface
  with the night in the window between, so that nothing is hidden by the other, a cheaper ground for phones.
- The demo holds the first two places. Save version 3, versions 1 and 2 are migrated. Version
  0.9.0: everything 1.0 needs is in, nothing was played by people yet. Version 0.9.1: the art
  pass, 0.9.2: bosses, grounds and phone text, 0.9.3: readable bosses, grounds of the first three
  places, the phone menu and the ash of the way back, 0.9.4: the march beside the ash, the fen and
  the Stag at night, and a first look with fresh eyes (see milestone 7), 0.9.5: the card of the
  tree, the summary on phones and the end of the road, 0.9.6: the body and the fall of the Night
  Itself, the credits in the menu, the store button and the menus on phones (see milestone 7),
  0.9.7: a quiet climax, the face of the choked Night, the boards and the middle of the road,
  0.10.0: the visual round (the keeper, the posts, the horde, the air, the dawns, the forged interface),
  0.11.0: the second visual round (half the GPU time, readable crowds, the burning dawn, the painted
  map and signs), 0.12.0: faster rules with the same results, sleeping posts that can be found, cards
  worth reading, a lost night that says why, 0.13.0: a quick first hour, a picture that stands still, Hulks
  that read one by one, 0.14.0: late crowds that read at a glance, a keepsake after every night from the
  mill on, a crowd of its own in every late place, tips that stay in the picture, 0.15.0: a boss for the
  first place and the lighthouse, keepsakes that change how a night is played, crowds with depth, grimmer
  nightmares.
- Keyboard and mouse, gamepad, touch buttons; English and Slovak.
- The Steam app id is still Valve's test app 480, so nothing is written to Steam: no stats,
  achievements or scores.

Design and numbers: `docs/gdd.md`. Checks: `docs/testing.md`.

## Known weak spots (honest list)

1. **Everything was proven by bots, not by people.** Build parity, the length of a place and
   the worth of a march are bot numbers. Nobody outside has played it.
2. **Length.** Measured, not guessed (2026-12-23, bot night time, `docs/gdd.md`): the first road
   is 91 to 107 minutes for the bot, 78 to 88 nights. The way back adds 51 to 73 minutes, the
   eight deep lamps about 20. That is 2.8 to 3.4 hours of bot night time. A person plays slower,
   loses more nights and spends time in the tree and on the map: 6 to 9 hours is the honest
   estimate, plus the completionist part (all 30 achievements need the whole tree, 24 candles and
   all twists survived). It carries $7.99; $9.99 only if playtests show people need longer than
   the bot. If people finish both roads in under 5 hours, $5.99 is the fair price.
3. **Phones.** The 13 to 24 frames per second on the emulator were a busy computer, not a
   regression: three builds gave the same numbers side by side, 59 to 60 with 2000 nightmares
   on a quieter one (`docs/mobile.md`). Phones also get packs now. No real phone was measured.
4. Sound was measured, not heard, and there is no music yet.
5. **The first dawn of a slow player.** The scripted novice needs 9 or 10 nights and about 7 minutes
   (16 to 19 nights in 0.12, more than 60 without help). Only people can say whether the help is felt
   as help.
6. **The stones and the fen.** Moving the posts pays least there (2.5 and 3.7 to 1 over the
   oaths, the flame alone 2.4 to 1 in the stones, the rule is 2).
7. **The last two nightmares, the six late twists and the keepsakes** are bot-proven only. The Wisp and the
   Howler were softened, the Eclipse made milder and the late twists held back until the
   Broken Bridge before the balance jobs passed again (the first versions made one oath 1.5 to
   1.9 times slower than another in the fen and on the last places); whether they ask a real
   decision is a question for playtests. The way back was measured again in 0.9.4: 1.12 to 2.25
   tries per candle and lap, the most 5 (0.9.3: 1.00 to 2.38, the most 8).
   The fen and the mill are now the closest places of the journey: the slowest oath 1.45 and 1.43
   times the fastest on the test seeds, the
   limit is 1.5.
8. The tree of 90 nodes fills the whole screen late in the game. What burns is dim now and what
   can be paid glows, but it stays a large picture on a small phone.
9. **The ash** was the easy build of the way back. Since 0.9.3 every place meets it with a twist
   that argues with it and the dark is four depths deeper while it burns: alone it needs 1.38 to
   1.88 tries per candle (the flame 2.00 to 2.12). The march beside the ash lit nearly every
   candle at the first try (1.00 to 1.38); since 0.9.4 the embers do not take the brittleness of
   the march and the dark is six depths deeper again while the two burn: 1.12 to 1.75. It is
   still the easiest pair, by a little.

## Road to 1.0

Target: 8 places, 90 nodes (at least 35 that change behaviour), 8 posts, 12 nightmares, 4
bosses, 12 twists, endless mode; 8 to 10 hours plus completionists; $7.99 to $9.99 on Steam,
free with one unlock on mobile. Not planned: idle or offline income, and stretching the length
by raising costs.

Content check for 0.9.0 (`test_the_content_of_one_point_zero_is_there` in
`test/unit/game_data_test.gd`): 8 places, 90 nodes of which 37 change behaviour (the test asks
for 35), 8 posts, 12 nightmares, 4 bosses, 12 twists, a deep night in every place, 24 candles,
30 achievements. Every content target is met; the length target is not proven (see above).

1. **Milestone 6** (open): playtests with three to five people, frame times on a real phone, then
   music (waits for the owner) and a sound pass by ear. Nothing more should be built before them.
2. **Milestone 7** (done in 0.9.0): the six missing twists, the twelve nightmares, 30
   achievements kept on the device, the records screen with the boards of the deep nights and
   the fallback to the device, an art pass on the posts. In 0.9.1 the art pass on the rest:
   ink dark nightmares with an outline in the colour of their kind and a shadow of their own,
   so the horde reads on every ground; a moonlit top edge; a jump on every hit and a stomp in
   the step of the Hulk; deaths that burst into a flash and hot shards, large ones with a shock
   ring; boss phases and boss deaths with two rings, a longer shake and hit-stop; a living seam
   at the edge of the light with the deepest dark right behind it; a hooded keeper beside the
   lantern; larger text on the records screen of phones. Frame time with 3000 nightmares 3.32
   to 3.45 ms (GPU 0.79 to 0.88 ms). The bright places (mill, ice, lighthouse, wood, hill) still
   have their own grounds unchanged: only the dark around them is a little deeper. In 0.9.2 the
   four bosses got their own silhouettes with phases that show on the body (the moth spreads its
   wings and bares a skull, the stag lowers its antlers before the charge and carries the lamp in
   its ribs, the Weaver rears and falls curled on its back, the Night opens its maw and wears a
   crown of horns when choked), lost thirds of a boss show as glowing cracks, skitters have a
   body, the ground of every place keeps a faint moonlit pattern in the dark, the keeper has a
   warm outline over the horde, the hint bar and night labels grow on phones, and the hill horde
   was thinned (0.57 to 0.52) so the oaths stand 1.28 apart there instead of 1.45. Frame time with 3000
   nightmares 3.42 ms (GPU 0.75 ms). In 0.9.3 the light of a boss is drawn under the horde so the boss
   stands dark in front of it, and its rings and the hint ring lie outside its body; the stones
   got paved avenues and an outer ring, the fen moonlit runnels and tussocks, the gorge of the
   bridge a river far below; the version number stands beside the key hints on the dark side of
   the menu; the menu grows its words and buttons on phones; the ash of the way back is harder
   (weak spot 9). Frame time with 3000 nightmares 3.22 to 3.26 ms (GPU 0.78 ms, 0.74 ms before it on the same
   day). In 0.9.4 the march beside the ash got a cap and a cost (weak spot 9), the outlier of eight
   tries (a dry well in the fen) went away with a new twist there, the Stag carries a warm coal
   instead of a white sun, the runnels of the fen read in the dark, and a first look with fresh
   eyes over the first 30 minutes, a late night and a candle night (autoplay at 1920x1080,
   1280x800 and phone size) listed the ten worst things:
   1. phone: the card of the tree ran past the right edge, its key hints cut off (fixed);
   2. phone: "Posts 1/1" was cut by the edge of its dock (fixed: it breaks into two lines);
   3. the stolen lamp of the Stag was a white blot over its ribs (fixed);
   4. the fen in the dark was flat teal mist (fixed: runnels with dark banks and a sheen);
   5. the number at the top right never said it counts embers (fixed: "embers" under it);
   6. the summary said "For holding on: 15" (fixed: "+15 embers for holding on");
   7. English percentages with a space, "45 % more embers" (fixed);
   8. phone: the summary text is small next to the large key hints (fixed in 0.9.5);
   9. the tree leaves a wide empty band between itself and the card, late nodes reach the left
      edge (the band on the card is filled in 0.9.5; the left edge stays open);
   10. no music, and sound never heard by a person (open, waits for the owner).
   The menu that looked dim in the first picture of a run was its fade in, not a fault. Frame
   time with 3000 nightmares, builds interleaved on a busy machine: median 4.40 against 4.03 ms,
   GPU 0.72 against 0.73 ms.
   In 0.9.5 the card of the tree fills the empty band between the words of a node and "Begin
   night" with the main numbers of the whole lantern (light, oil, flame, posts, damage, speed);
   what the chosen node changes is lit and shows the number it would have, and rows that do not
   fit a low screen are left out. The summary uses two columns on phones, with its words a third
   larger, and on every screen for a deep night or a candle night. A fresh audit of the end as a
   demanding player (the last hill, the Night Itself, the closing scene, the map, a deep night
   and the way back at 1920x1080, 1280x800 and phone size) found:
   1. the summary of a deep night ran past the top and the bottom of a 1080 screen, the candle
      summary filled it to the edge (fixed: two columns);
   2. the posts slid up behind "The End of the Road" and stood across its words (fixed: the posts
      fade in the morning before the words come);
   3. no credits at all, and the licence of the engine was nowhere in the game (fixed: a roll of
      names through the morning, a press ends it);
   4. phone: the panel of the end had small text (fixed: wider, its words a third larger);
   5. the Night Itself, choked, is a flat disc with a squiggle; it reads, but is the weakest of the
      four bosses to look at (fixed in 0.9.6);
   6. the credits are seen only at the end of the road, not from the main menu (fixed in 0.9.6).
   Frame time with 3000 nightmares, builds interleaved on a very busy machine: mean 7.57 against
   7.64 ms, GPU 0.74 to 0.88 against 0.78 to 0.91 ms.
   In 0.9.6 the Night Itself, choked, takes a body that reads at a glance: a mask of old bone with
   shut, glowing eyes and a sewn maw under a crown of horns, a torn mantle behind it and the light
   it swallowed burning around its edge like the sun around an eclipse. It heaves at every gasp,
   in its last third its eyes tear open, a crack splits the mask and it shudders. Its fall has a
   picture of its own: it cracks with light, swells, bursts into pieces that burn away and rays
   run out over the hill, with the loudest shake of the game (checked frame by frame,
   `tools\autoplay.cmd end`). The credits open from the main menu (keyboard, pad, mouse, touch,
   Back returns the focus). On phones the lantern stands free beside the panel at the end of the
   road. An audit of settings, pause, records and the end of the demo at 1920x1080, 1280x800 and
   phone size found:
   1. phone: settings, the pause menu and the panel of a dawn had text of desktop size, a third
      smaller than the key hints under them (fixed: their words grow by 1.35 to 1.4, panels are
      wider, pause buttons taller);
   2. the wishlist button would open whatever `STORE_URL` said, also on Valve's test app 480
      (fixed: `StorePage` opens the Steam page only with the own app id, in the overlay or the
      browser; on 480 a toast says it comes with the Steam release);
   3. the music slider moves a sound that does not exist yet (open, waits for the music);
   4. the boards repeat "On this device" in every row (fixed in 0.9.7).
   `tools\bench.cmd 3000`, three rounds each, 0.9.5 and 0.9.6 in turn: 3.48 and 3.53 ms a frame
   on the stones, 4.01 and 3.99 ms on the last hill.
   In 0.9.7 the climax is quiet: while a boss falls and a night ends in its dawn no hint, note or toast
   speaks, toasts wait for the next calm screen (`NightHush`). The mask of the Night Itself looks at
   the player upright, with slit eyes, a stitched grin and dark cracks (checked frame by frame,
   `tools\autoplay.cmd end`). The boards say "On this device" once. An audit of the places 3 to 6 as a
   demanding player at 1920x1080, 1280x800 and phone size found:
   1. ice: the Hollow Stag was a blue shape on blue ice, and white cracks ran over the whole ground
      (fixed: pale bones with inked edges, fainter cracks);
   2. mill: the dark field was as orange as the lit one (fixed: violet mist);
   3. everywhere: a sleeping post was a black ball in a dark crowd (fixed: a bright cold rim);
   4. bridge: every group that fell into the gorge was a note of its own (fixed: one running count);
   5. the hint card over a crowd faded with its words (fixed: only the card, and less);
   6. from the mill on two nights in five lit a node, on the bridge nearly all (better: 40 to 44 percent at
      the mill, 43 to 50 on the ice, 41 to 47 at the lighthouse; cheaper middle of the tree, see
      `docs/gdd.md`; still the slowest stretch of the road);
   7. a last night of the late middle is a wall of bodies of one size, the kinds are hard to tell
      apart in it (better in 0.10.0: every kind has its own shape, size, hide and light; the Hulk
      still makes the wall).
   `tools\bench.cmd 3000`, three rounds each, 0.9.6 and 0.9.7 in turn: 3.42 and 3.49 ms a frame on the
   stones, 3.91 and 4.06 ms on the last hill.
   In 0.10.0 only the picture changed, not one rule: `src/sim` and `src/data` are the same. The keeper
   is a large figure that reacts, eight posts have eight silhouettes, the horde are creatures that
   change in the light, the air has haze and rays, each dawn has a sun with long shadows, the frame, the
   buttons and the panels are forged, the ember tree has branches. Checked with `tools\autoplay.cmd look`
   at 1920x1080, 1280x800 and phone size against the same moments of 0.9.7. Bench
   (3000, three rounds, medians): 3.05 ms a frame on the stones, 3.11 on the last hill, 4.14 with the
   Night Itself bare, 4.63 with the Stag bare (one round 5.74), see `docs/testing.md`.
   In 0.11.0 again only the picture changed. The horde and the ground are painted once and only lit
   every frame, so the GPU time fell in every place (medians of 2.5 to 5.9 ms down to 0.6 to 1.4 ms, see `docs/testing.md`).
   A great horde keeps the keeper, the posts and the nearest bodies in front, the rest sinks into the
   dark. At dawn a line of fire runs out from the lantern, nightmares char and fly off as ash, the day
   stands behind it, birds cross it. The journey map is one painted land with eight landmarks, their
   weather, a road with lamps and the keeper walking on it. The tree, the powers, the twists and the
   achievements have painted signs. The bar of a night shows the horizon of its place, where the
   moon sets and the sun comes up. On phones the card of the map ran past the right edge (fixed).
   The app icon is the keeper with the lantern and the Windows builds carry it (`app_icon_test.gd`
   guards it). Checked at 1920x1080, 1280x800 in Slovak and phone size.
   In 0.12.0 the rules are faster and the same: posts, fires and shots ask `EnemyGrid` instead of the
   whole horde, gleaners keep the embers in cells, the walk of the horde reads local arrays, and the
   view sends an array to the graphics card only when a step changed it. 84 fixed nights and six journeys
   give the same fingerprint after every tick as 0.11.0 (`tools\golden.cmd`, see `docs/testing.md`, the
   bench is there too). A post that sleeps has a cold round under it and a moon over it. The signs of
   the posts in the tree are bold heads. The card of the map shows the boss and the newcomers of
   a place, the card of the tree who comes in the next night. The whole journey as a buyer who knows Vampire
   Survivors, Dome Keeper and Halls of Torment, the ten worst things:
   1. fifteen lost nights, fifteen times the same card, and it never says why (fixed: who took most of
      the flame, with a portrait and what helps against it; the others at least list what your weapons did);
   2. a flame that is nearly out makes no sound (in Dome Keeper the glass cracks before it breaks; fixed: it beats like
      a heart, faster the less is left; measured, not heard);
   3. the choice of a twist lay over the tree, whose card shone through beside it (fixed);
   4. the hint about a boss drew a second ring across it (fixed: only the near side of the ring);
   5. the bar and the card shouted the wrong things: the name of a twist ran into the brass corner, the
      purse was a dot, "press again to put it out" was the loudest line of the tree (fixed);
   6. the first ten seconds of every night are empty, which hurts most in the first nights (open: it is a
      rule; Vampire Survivors has bodies on the screen after two seconds);
   7. the first dawn comes after about 16 nights of one place, longer than a run elsewhere (open, balance);
   8. announcements cover the horizon in the bar, so the picture of the place is often gone (open);
   9. Hulks that overlap are one brown heap (open);
   10. no music, and nobody has heard the sounds (open, waits for the owner).
   The wire tied to a post on its own spot, which burned the whole horde, was kept on purpose and fixed in 0.13.0.
   Weakest then: points 6, 7 and 9.
   In 0.13.0 the start is quick (`docs/gdd.md`, "Pacing targets"): nightmares stand at the light within two seconds of every
   night, the first dawn comes after 7.5 minutes of bot time instead of 16.3, the whole journey is 3
   percent shorter. A wire tied to a post on its own spot no longer burns the whole horde (decided by
   the owner), which was also the one frame of 30 to 40 ms on the bridge. Places 3 to 7 were played
   through night by night (`tools\autoplay.cmd through`), a heavy night and a boss were filmed
   (`still`). The ten worst things a buyer who knows Vampire Survivors, Dome Keeper and Halls of Torment meets:
   1. every night began with ten empty seconds and the first dawn took 16 nights; Vampire Survivors has bodies
      on the screen after two seconds (fixed);
   2. the picture stuttered: time stopped at every phase of a boss, a backdraft lit the whole crowd in
      one frame, half of the ground lit up when the horde turned (fixed, filmed);
   3. Hulks that overlap were one brown heap; in Halls of Torment every body keeps its rim (fixed);
   4. from the mill on half of the nights pay for nothing in the tree (25 of 47 in the walk), and still led
      through it: two empty presses before the next night (fixed: the card of such a night leads
      right into the next one; the prices are as they were);
   5. the game told untrue or useless things: "So close" at 14 percent of a last night, "1 fell into
      the gorge" over the horizon all night long (fixed: from 70 percent, from ten at once);
   6. half of the later nights bring no new node at all; Dome Keeper gives something after every
      wave (open: prices are balance);
   7. eight places, but from the ice on the crowd is the same mix of the same bodies everywhere (open: content);
   8. the last third of the road is the hardest in clarity: posts, fires, beams and 900 bodies share one
      warm colour (open);
   9. four of the eight places have no boss, their last night is only a longer one (open: content);
   10. no music, and nobody has heard the sounds (open, waits for the owner).
   Weakest then: points 6, 8 and 10.
   In 0.14.0 the late road was the subject. The crowd is slate, the light is gold, the danger is red: the edge of
   the light is one drawn line that turns red where the horde leans on it, every post stands on a bright round with
   its state, and a thick crowd is calm in the back (`docs/architecture.md`). From the mill on every night leaves
   two things and the player keeps one until the dawn (`docs/gdd.md`, "What the night leaves behind"). The ten worst
   things of the road this time, beside Vampire Survivors, Halls of Torment and Thronefall:
   1. nightmares, fires and posts were one warm blur late in the road; Halls of Torment keeps its bodies grey and
      only the danger bright (fixed, judged with the picture shrunk to a third);
   2. half of the nights from the mill on brought nothing; Vampire Survivors offers a choice every half a minute (fixed:
      two finds, one is kept);
   3. from the ice on every place had the same crowd (fixed: `Places.AT_HOME`);
   4. a tip could point at something outside of the picture, or at the wrong one of two posts (fixed: all tips of the
      road were looked at in four window sizes, what is out there gets an arrow at the edge);
   5. the state of a post was told only when it slept, and on phones the word under the embers was cut (fixed);
   6. four places have no boss, Thronefall ends every map with a face (open: content);
   7. the tree has 90 small signs, and late in the game that is a wall of dots (open);
   8. some signs, first of all the horde and the Skitter, look friendlier than the night they stand for (open);
   9. the choice has no rare or strange things yet: eleven small gains, none that changes how a night is played (open);
   10. no music, and nobody has heard the sounds (open, waits for the owner).
   Weakest then: points 6, 9 and 10.
   In 0.15.0 the road was played from the first launch again, beside Vampire Survivors, Halls of Torment and
   Thronefall. The ten worst things this time:
   1. four places ended with a thicker crowd; Halls of Torment ends every hall with somebody (fixed in two: the
      Fifth Stone closes the ring of the first place, the Last Ship is brought home by the beam; the bridge and
      the mill stay without one on purpose, see `docs/gdd.md`);
   2. keepsakes were small percentages nobody would remember (fixed: eight rules that ask the hands for something,
      the bar tells one of them every night);
   3. a crowd inside the light was one grey mass (fixed: the light falls off over the bodies, who stands behind is
      a dark shape with a burning edge);
   4. the Mite, the Brood, the Snuffer, the Gleaner, the Whisperer and the Wisp had ears, spots, round eyes and
      round mouths and looked like toys; nobody in Halls of Torment does (fixed: drawn again, starved and grim);
   5. the card of the last night promised "two long minutes" and a sun that comes by itself; the first one is a
      minute long and wherever a boss waits the sun does not come before it has fallen (fixed: the card says so and
      shows who waits, as an outline until it was met);
   6. the tree has 90 small signs, and late in the game that is a wall of dots (open);
   7. the bridge and the mill still end with a wave, Thronefall gives every map a face (open: content);
   8. half of the nights behind the ice light no node; the keepsake is the only thing they give (open: prices are
      balance);
   9. an ordinary night has no moment of its own between its surges, Vampire Survivors has its chests (open);
   10. no music, and nobody has heard the sounds (open, waits for the owner).
   Weakest now: points 6, 9 and 10.
3. **Release** (needs the owner): the own Steam app id (then achievements, stats and boards are
   written, see `docs/release.md` for the names to create, and the wishlist button opens the
   store page), Steam page and demo, the unlock on mobile, 1.0.0 after the playtest fixes.
