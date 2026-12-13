# Nightwick: state and plan

## State (milestone 2: the journey)

Playable from the main menu over three places to the dawn over the gorge:

- A journey map with the Standing Stones, the Mirror Fen and the Broken Bridge, each with its
  own ground, terrain that bends the light and the horde, a rule, a last night and a dawn.
- The Shroudmoth, a boss that only the aimed flare can uncover.
- An Ember Tree with 50 nodes. Three oaths make three builds, 14 nodes change behaviour,
  every node can be put out for a full refund.
- Six twists: a night that was tried before is never repeated as it was.
- The march: all posts move with one order, with a preview. Posts that stand together warm
  each other.
- 1x and 2x speed, a no-flash mode for the whole picture, an interface that fades when
  nightmares are below it, a cheaper ground for phones.
- The demo holds the first two places. Save version 2, version 1 is migrated.
- Keyboard and mouse, gamepad, touch buttons; English and Slovak.
- The Steam app id is still Valve's test app 480, so nothing is written to Steam.

Design and numbers: `docs/gdd.md`. Checks: `docs/testing.md`.

## Known weak spots (honest list)

1. **Everything was proven by bots, not by people.** Build parity, the length of a place and
   the worth of a march are bot numbers. Nobody outside has played it.
2. **The bridge does not need marches.** Two warm groups that hold both ends do as well there.
3. **The flame oath lets a static ring nearly keep up.** That is on purpose, but if most
   players pick the flame first, they may miss the best part of the game.
4. **Length.** Three places are about 41 minutes of night time for the bot, so one to two
   hours for a person. 8 to 10 hours need the other five places.
5. **Phones.** On the Android emulator the menu night runs at 22 to 26 frames per second with
   both grounds. The processor is the limit there, not the light. No real phone was measured.
6. Sound was measured, not heard, and there is no music yet.
7. The last wave of the bridge is so dense that single nightmares cannot be told apart.

## Road to 1.0

Target: 8 places, 90 nodes (at least 35 that change behaviour), 8 posts, 12 nightmares, 4
bosses, 12 twists, endless mode; 8 to 10 hours plus completionists; $7.99 to $9.99 on Steam,
free with one unlock on mobile. Not planned: idle or offline income, and stretching the length
by raising costs.

1. **Milestone 3**: playtests with three to five people. Places 4 and 5, two posts, three
   nightmares, the second boss, 15 nodes. A reason to march on the bridge. Fewer draw calls
   per frame, measured on a real phone.
2. **Milestone 4**: places 6 to 8, the last two bosses, the rest of the tree, posts,
   nightmares and twists.
3. **Milestone 5**: endless mode, achievements, music and a sound pass, art pass.
4. **Release**: Steam page and demo (needs the owner's account, see `docs/release.md`),
   `GameConfig.STORE_URL`, the unlock on mobile.
