# Nightwick: state and plan

## State (milestone 3: five places)

Playable from the main menu over five places to the dawn under the ice:

- A journey map with the Standing Stones, the Mirror Fen, the Broken Bridge, the Turning Mill
  and the Thin Ice, each with its own ground, terrain that bends the light and the horde, a
  rule, a last night and a dawn. Each one gives a reason to move the posts.
- Two bosses. The Shroudmoth must be uncovered by the flare, the Hollow Stag filled with it at
  the right moment.
- Six posts, eight nightmares.
- An Ember Tree with 65 nodes. Three oaths make three builds, 25 nodes change behaviour,
  every node can be put out for a full refund.
- Six twists, and after the dawn of a place its deep night: endless, with a local best list.
- The march: all posts move with one order, with a preview. Posts that stand together warm
  each other.
- 1x and 2x speed, a no-flash mode for the whole picture, an interface in two lanes at the
  sides that fades when nightmares are below it, a cheaper ground for phones.
- The demo holds the first two places. Save version 3, versions 1 and 2 are migrated.
- Keyboard and mouse, gamepad, touch buttons; English and Slovak.
- The Steam app id is still Valve's test app 480, so nothing is written to Steam.

Design and numbers: `docs/gdd.md`. Checks: `docs/testing.md`.

## Known weak spots (honest list)

1. **Everything was proven by bots, not by people.** Build parity, the length of a place and
   the worth of a march are bot numbers. Nobody outside has played it.
2. **Length.** Five places are about 80 minutes of night time for the bot, so two to four
   hours for a person. 8 to 10 hours need the other three places and what people make of the
   deep nights.
3. **Phones.** The 13 to 24 frames per second on the emulator were a busy computer, not a
   regression: three builds gave the same numbers side by side, 59 to 60 with 2000 nightmares
   on a quieter one (`docs/mobile.md`). Phones also get packs now. No real phone was measured.
4. Sound was measured, not heard, and there is no music yet.
5. **The first dawn of a slow player.** A scripted player who places badly and buys blindly
   survives the first night on night 4, but needs more than 30 nights for the first dawn. Only
   people can say whether that is tiring.
6. **The fen.** Moving the posts pays least there (2.5 to 1 over the oaths, the rule is 2).
7. The card with the hint sits in the left lane, far from what it talks about. It pops when it
   changes, the line at the post itself does not exist yet.

## Road to 1.0

Target: 8 places, 90 nodes (at least 35 that change behaviour), 8 posts, 12 nightmares, 4
bosses, 12 twists, endless mode; 8 to 10 hours plus completionists; $7.99 to $9.99 on Steam,
free with one unlock on mobile. Not planned: idle or offline income, and stretching the length
by raising costs.

1. **Milestone 4**: playtests with three to five people before anything new is built, frame
   times on a real phone, then music and a sound pass.
2. **Milestone 5**: places 6 to 8, the last two bosses, the rest of the tree, posts,
   nightmares and twists.
3. **Milestone 6**: achievements, a global board for the deep nights, art pass.
4. **Release**: Steam page and demo (needs the owner's account, see `docs/release.md`),
   `GameConfig.STORE_URL`, the unlock on mobile.
