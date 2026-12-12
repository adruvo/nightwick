# Nightwick: state and plan

## State (first playable vertical slice, 0.1.0)

Playable from the main menu to the sunrise and on:

- Main menu with a night that plays itself behind it; Continue shows the next night,
  New game asks first.
- Nights with four post types, flare, backdraft, ember sweeping, five kinds of nightmares,
  surges and the last wave.
- Summary after each night with records, the Ember Tree with 37 nodes, save after every
  night and every purchase, resume from the save.
- The last night, the sunrise, the end screen (demo: wishlist screen), play on afterwards.
- Keyboard and mouse, gamepad, touch buttons; remapping; English and Slovak; reduced
  motion and screen shake settings.
- Demo and full game split through `Entitlements` and the `demo` feature tag.

Checks: unit tests for every rule class, a bot balance test over 8 seeded campaigns,
scene-runner tests for the game flow and the menu, an autoplay that plays the whole loop
and takes 25 screenshots, a bench of the hot path. Numbers are in `docs/testing.md`.

## Known weak spots (honest list)

1. **Mid-game decisions are thin.** Post placement matters less than it should: a ring
   around the lantern works every night, and the bot proves it. Nightmares come evenly from
   all sides apart from the surges. Needs: lanes or terrain in the dark, nightmares that
   punish a ring (flankers, jumpers), post synergies (bell + mortar), a reason to move
   posts during a night.
2. **Sound is functional, not good.** Everything is synthesized beeps and noise with a
   two-note drone as music. It answers every input, but it has no character yet and the
   horde has no voice. Needs real sound design and a score that swells with the horde.
3. **The first ten nights are losses.** By design (short night, spend, retry), but the
   first survived night comes at night 9 to 11 for the bot. That is about ten minutes of
   losing. A person who flares well will be faster; it still needs playtests with people
   and probably an earlier first win.
4. Nightmares are shader blobs. Readable, with character in the eyes, but far from the
   hand-drawn look of the reference games. No death animation beyond a puff and the ember.
5. Touch works through the same buttons and taps but was only tested with the mouse. No
   phone layout pass, no safe-area handling.
6. Not measured on weak hardware. The bench was run on a desktop GPU only.

## Next steps toward 1.0

1. Playtests with three to five people on the slice; fix onboarding and the first win.
2. Depth: 3 more nightmare kinds, 2 more post types, post upgrades inside a night, terrain
   that shapes the horde.
3. Tree from 37 to about 80 nodes: the deep night after the first dawn, the true dawn as
   the real ending, 5 to 6 hours.
4. Sound and music pass. Art pass on nightmares and posts.
5. Steam page, demo build on Steam (needs the owner's Steamworks account, see
   `docs/release.md`), `GameConfig.STORE_URL`.
6. Mobile: landscape touch layout, performance on a mid phone, one unlock purchase.
