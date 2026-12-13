# Nightwick: state and plan

## State (first playable vertical slice, 0.1.0)

Playable from the main menu to the sunrise and on:

- Main menu with a night that plays itself behind it; Continue shows the next night,
  New game asks first.
- Nights with four post types, an aimed flare, backdraft, ember sweeping, five kinds of
  nightmares, a horde that changes sides, wind that bends the light, light-eaters, surges
  and the last wave.
- Summary after each night with records, the Ember Tree with 37 nodes, save after every
  night and every purchase, resume from the save.
- The last night, the sunrise, the end screen (demo: wishlist screen), play on afterwards.
- Keyboard and mouse, gamepad, touch buttons; remapping; English and Slovak; reduced
  motion and screen shake settings.
- GodotSteam 4.24 is set up (`docs/steam-integration.md`). The app id is still Valve's test
  app 480, so the game writes no stats, achievements or scores to Steam until the own app id
  is in `GameConfig`.
- Demo and full game split through `Entitlements` and the `demo` feature tag.

Checks: unit tests for every rule class, a bot balance test over 8 seeded campaigns
and a duel between moving posts and a static ring,
scene-runner tests for the game flow and the menu, an autoplay that plays the whole loop
and takes 29 screenshots, a bench of the hot path. Numbers are in `docs/testing.md`.

## Known weak spots (honest list)

1. **Depth is proven by a bot, not by people.** Moving posts survives about three times as
   many nights as a static ring in the balance test. Whether walking posts around every 22
   seconds is fun or a chore needs playtests. On a gamepad a move takes longer than with the
   mouse and has not been balanced on its own.
2. **Sound was measured, not heard.** Levels, clipping and loop seams are tested, but nobody
   has listened to the mix on speakers yet. It is still all synthesis, there is no score.
3. **The dawn is now far for a careless player.** A static ring needs more than 50 nights.
   That is the point of the rules, but a person who never moves a post needs stronger help
   than one line of text.
4. Nightmares are shader silhouettes: five clear shapes with their own motion, still far
   from hand-drawn art. No death animation beyond a puff and the ember. The bottom tray
   covers a part of the horde when it comes from below.
5. Touch works through the same buttons and taps but was only tested with the mouse. No
   phone layout pass, no safe-area handling.
6. Not measured on weak hardware. The bench was run on a desktop GPU only.

## Next steps toward 1.0

1. Playtests with three to five people on the slice; tune the turn of the front and the hints.
2. More content: 3 more nightmare kinds, 2 more post types, post upgrades inside a night, terrain
   that shapes the horde.
3. Tree from 37 to about 80 nodes: the deep night after the first dawn, the true dawn as
   the real ending, 5 to 6 hours.
4. Sound and music pass. Art pass on nightmares and posts.
5. Steam page, demo build on Steam (needs the owner's Steamworks account, see
   `docs/release.md`), `GameConfig.STORE_URL`.
6. Mobile: landscape touch layout, performance on a mid phone, one unlock purchase.
