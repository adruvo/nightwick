# Nightwick: state and plan

## State (milestone 5: the whole road, and the way back)

Playable from the main menu over eight places to the end of the story:

- A journey map with the Standing Stones, the Mirror Fen, the Broken Bridge, the Turning Mill,
  the Thin Ice, the Drowned Light, the Charcoal Wood and the Last Hill, each with its own
  ground, terrain that bends the light and the horde, a rule, a last night and a dawn. Each one gives a reason to move the posts.
- Four bosses. The Shroudmoth must be uncovered by the flare, the Hollow Stag filled with it at
  the right moment, the Weaver falls when the posts walk, the Night Itself chokes on a backdraft.
- Eight posts, ten nightmares.
- A closing scene, and after it two reasons to go on: the way back (24 candles, the bosses have
  moved, two and later three oaths burn at once) and eight deep lamps.
- An Ember Tree with 90 nodes. Three oaths make three builds, 37 nodes change behaviour,
  every node can be put out for a full refund. The tree says what is within reach, what a node
  changes in numbers and which big one is next.
- Six twists, and after the dawn of a place its deep night: endless, with a local best list.
- The march: all posts move with one order, with a preview. Posts that stand together warm
  each other.
- 1x and 2x speed, a no-flash mode for the whole picture, a solid frame of the interface
  with the night in the window between, so that nothing is hidden by the other, a cheaper ground for phones.
- The demo holds the first two places. Save version 3, versions 1 and 2 are migrated.
- Keyboard and mouse, gamepad, touch buttons; English and Slovak.
- The Steam app id is still Valve's test app 480, so nothing is written to Steam.

Design and numbers: `docs/gdd.md`. Checks: `docs/testing.md`.

## Known weak spots (honest list)

1. **Everything was proven by bots, not by people.** Build parity, the length of a place and
   the worth of a march are bot numbers. Nobody outside has played it.
2. **Length.** The whole road is about 2 hours of night time for the bot, so 4 to 6 hours for a
   person with the tree in between. The way back adds 50 to 71 minutes of bot night
   time with 24 candles, so 2 to 3 more hours for a person, and the deep lamps stay. That makes
   roughly 6 to 9 hours. Honest view: that carries the low end of the price ($7.99), not $9.99,
   and only if playtests confirm the bot numbers; if people finish both roads in under 5 hours,
   $5.99 is the fair price.
3. **Phones.** The 13 to 24 frames per second on the emulator were a busy computer, not a
   regression: three builds gave the same numbers side by side, 59 to 60 with 2000 nightmares
   on a quieter one (`docs/mobile.md`). Phones also get packs now. No real phone was measured.
4. Sound was measured, not heard, and there is no music yet.
5. **The first dawn of a slow player.** The scripted novice now needs 16 to 18 nights instead of
   more than 60. Only people can say whether the help is felt as help.
6. **The stones and the fen.** Moving the posts pays least there (2.5 and 3.7 to 1 over the
   oaths, the flame alone 2.4 to 1 in the stones, the rule is 2).
7. **Ten nightmares, not twelve.** The last two were left out: no idea for them asked the
   player for a decision that the ten do not ask already.
8. The tree of 90 nodes fills the whole screen late in the game. What burns is dim now and what
   can be paid glows, but it stays a large picture on a small phone.
9. **The ash** is the easy build of the way back: nearly every candle burns at the first try.

## Road to 1.0

Target: 8 places, 90 nodes (at least 35 that change behaviour), 8 posts, 12 nightmares, 4
bosses, 12 twists, endless mode; 8 to 10 hours plus completionists; $7.99 to $9.99 on Steam,
free with one unlock on mobile. Not planned: idle or offline income, and stretching the length
by raising costs.

1. **Milestone 6**: playtests with three to five people before anything new is built, frame
   times on a real phone, then music (waits for the owner) and a sound pass by ear.
2. **Milestone 7**: the missing twists (6 of 12), achievements, a global board for the deep
   nights, art pass.
3. **Release**: Steam page and demo (needs the owner's account, see `docs/release.md`),
   `GameConfig.STORE_URL`, the unlock on mobile.
