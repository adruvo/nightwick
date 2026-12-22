# Mobile: Android and iOS

One code base, the same files in every game made from the template. Proven on Brickfort, which
was played on an Android emulator. No real phone was used so far. iOS is compiled in CI
without signing and was never started on a device.

## What the player gets

| Piece | Where |
| --- | --- |
| Android back button acts as Escape: close, cancel, pause; in the main menu it asks before quitting | `src/autoload/mobile.gd` |
| The app pauses and saves when it goes to the background, so a killed process loses nothing saved | `game.gd`, `save.gd`, `settings.gd` |
| Controls stay clear of notches and system bars, backgrounds fill the screen | `src/core/safe_area.gd` |
| Vibration with a switch in the settings | `src/core/haptics.gd` |
| No keyboard hints, no focus frames, no window or key settings on touch; larger rows | `input_glyphs.gd`, `ui_overlay.gd`, `settings_screen.gd` |
| One purchase that unlocks the full game, restore, pending payments | `src/store/play_billing_iap.gd` |

Rules for new screens: give the content (not the background) to `SafeArea.keep(control)`;
layouts computed by hand use `SafeArea.insets(self)` and follow
`Events.safe_area_changed`. Never open a node directly from an application notification: the
tree is locked then, use `call_deferred`.

## Build and run on Windows

Needs JDK 17, the Android SDK (platform 36, build tools, platform tools) with both paths set
in the Godot editor settings, and the Godot export templates.

```
tools\android.cmd debug         debug APK in build\android (arm64 and x86_64)
tools\android.cmd run           install and start it; ADB_SERIAL picks the device
tools\android.cmd args "--frame-stats"   start arguments of the debug build, "" clears
tools\android.cmd log           what the game prints
tools\android.cmd release       signed AAB, needs the key variables below
tools\fetch_play_billing.cmd    the billing plugin, pinned and checksummed (also automatic)
tools\build_icon.cmd            redraw assets\icon from tools\icon_art.gd
```

Debug arguments: `--frame-stats` prints frame times every few seconds, `--fake-store` makes
purchases succeed without a store (debug builds only). On a desktop `--phone` shows the phone
UI and `--safe-area=0,90,0,40` pretends a notch (left, top, right, bottom in pixels).

The Gradle project in `android/` is generated and not in git. Minimum SDK 24, target 36:
Google Play asks for 36 in new apps and updates since 2026-08-31.

## Text on phones

The picture is laid out for 1920x1080 and a phone shows it on a small glass, so text that is read
while playing grows there (`UiText.grow_on_phone`): the hint bar 1.5 times (it only shows with a
keyboard or a pad), the hint cards beside the lantern 1.3 times and wider, the small labels of the
HUD 1.35 times. The records screen has its own larger text. The main menu grows its words 1.4
times and its buttons 1.3 by 1.22 (`UiText.grow_in_tree_on_phone`, for controls whose size
comes from an inherited variation) and closes the gaps between them so all of it still fits.

## The ground on phones

Phones use the lite ground (`src/game/shaders/ground_lite.gdshader`). Since 0.11.0 the bare ground
is painted into a texture once on every machine; the lite one is painted coarser, lit at 0.6 of
the size of the screen in a viewport of its own and has no light of the posts. The sheet of the
nightmares (`HordeSheet`) is smaller too. The light, its edge and the shadows are the same code as
on the desktop. The setting "Light quality" overrides it. What it saves on a desktop GPU is in
`docs/testing.md`; no real phone was measured.

On the Android emulator (API 36, 2400x1080) the menu night runs at 59 to 60 frames per second,
which is the limit of its screen.

### 2000 nightmares: no regression, a busy computer

An earlier run gave 13 to 24 frames per second with 2000 nightmares where 50 had been seen
before. On 2026-12-14 three builds ran the same scenes on the same emulator, one after the
other: 886e912 (three places, the run with 50), 2b69c44 (five places) and the version after it.

| Scene, computer | 886e912 | 2b69c44 | Now |
| --- | --- | --- | --- |
| `2000,stones,lite,easy`, quiet | 57 to 59 | 52 to 60 | 57 |
| `2000,stones,lite`, 88 to 100 percent busy | 30 | 30 | 30 |
| `2000,stones,lite`, 50 percent busy, fresh boot | - | - | 59 to 60 |
| `2000,stones,lite`, sim step | 3.5 to 4.8 ms | 3.8 to 4.9 ms | 3.2 to 5.0 ms |

All builds get the same frames at the same moment. The same build went from 60 to 16 within an
hour only because other programs used the processor and the graphics card, and the emulator
itself slows down some minutes after a boot. The old number came from such a moment, and the
bench had become harder at the same time. So: compare builds only one after the other in the
same minutes, after a fresh boot, and read the step time, which hardly moves.

### Packs

A phone is still slower than this computer, so it gets a cheaper horde. From 700 nightmares on
the field the stream sends one body for two of a kind, from 1050 for three
(`NightParams.PHONE_PACK_FROM`, `SpawnDirector.pack_size`). A pack is drawn larger, bites, pays
and counts for all its members, and has 70 percent of the health of each further one because a
blast hits it only once. Light-eaters, shades, snuffers and gleaners never come in packs. 2000
nightmares are 1250 bodies, and the step falls from 3.3 to 2.0 ms on the emulator.

It is as hard as before: the bot needs 77 to 82 minutes for the journey with packs and 73 to 82
without (6 seeds, averages of the three oaths, `tools\balance.cmd all 6 1 phone`). The first two
places never reach 700 and are the same to the second.

A real phone is still to be measured.

## Android signing

No key is in the repository and none was made for this game. The build reads the standard
Godot variables `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`.

Make the upload key once, keep two copies outside the repository (the same password for the
store and the key, Godot knows only one):

```
keytool -genkeypair -v -keystore upload.keystore -alias upload -keyalg RSA -keysize 4096 -validity 10000
```

Use Play App Signing in the Play Console, so a lost upload key can be replaced.

GitHub secrets for the "Android signed AAB" job (Settings > Secrets and variables > Actions):

| Secret | Value |
| --- | --- |
| `ANDROID_UPLOAD_KEYSTORE_BASE64` | the keystore file as base64, `certutil -encode` without its first and last line, or `base64 -w0` |
| `ANDROID_UPLOAD_KEYSTORE_USER` | the alias, `upload` above |
| `ANDROID_UPLOAD_KEYSTORE_PASSWORD` | the password |

Without them the job ends green with a notice and builds nothing.

## CI

`.github/workflows/mobile.yml` is the same file in every game.

- Every push: debug APK, checked for target SDK 36 and the billing permission, kept 14 days.
- Actions > Mobile > Run workflow: signed AAB and the unsigned iOS compile. The AAB gets the
  run number as its version code. Never upload one built by hand with a higher code, or the
  next CI build is refused.
- The job uploads nothing to Google Play.

## The purchase

`GameConfig.FULL_UNLOCK_PRODUCT` is the product id. Create it in the Play Console as a
one-time product, not consumable. `PlayBillingIap` wraps the official plugin
`godot-google-play-billing` 3.3.0 (Billing Library 9):

- on start and whenever the app returns, it asks Google what is owned. That is also the
  restore, and how a refund or a payment that finished later arrives;
- a purchase counts only in the state "purchased" and is acknowledged at once (Google refunds
  it after three days otherwise). A pending payment unlocks nothing and is told to the player;
- the last known answer is kept in `user://purchases.cfg`, so an owner can play offline.

There is no server: receipts are not verified, a modified app can fake a purchase.

Tested: unit tests against `FakePlayBilling`, and on an emulator the real plugin loads and
answers "billing unavailable" without a signed-in account, which the game shows as a failed
purchase. **Not tested: a real purchase.** That needs an app in a Play Console test track, the
product, and a license tester account. Then try: buy, cancel, buy with the slow test card
(pending), reinstall and restore, refund.

Java booleans arrive from the plugin as 0 or 1 when a method returns them. Comparing that
with `true` is a script error, see `PlayBillingIap._flag`.

## iOS

The preset exports an Xcode project for arm64, iOS 15 and later, with a placeholder team id.
CI compiles it on a Mac with `CODE_SIGNING_ALLOWED=NO`. That proves it builds, not that it
runs.

TestFlight is prepared but never ran. It needs the paid Apple Developer Program, an app
record for the bundle id, these secrets, and the `testflight` checkbox of the workflow:

| Secret | Value |
| --- | --- |
| `APPLE_TEAM_ID` | ten characters, from the membership page |
| `ASC_KEY_ID` | App Store Connect API key, role App Manager or Admin |
| `ASC_ISSUER_ID` | shown above the list of keys |
| `ASC_KEY_P8` | the whole text of the downloaded `.p8` file |

### Purchases on iOS: not there yet

| Plugin | State in December 2026 |
| --- | --- |
| `godot-sdk-integrations/godot-storekit2` | official, MIT, StoreKit 2. The readme calls the API unstable; ready builds stop at Godot 4.6 |
| `araid80/godot-storekit` | MIT, StoreKit 2, tested by its author on 4.7.1, one person and no users to speak of |

Choice: the official one, as `src/store/storekit_iap.gd` behind the same `IapBackend`, once it
has a build for the Godot version used here. Until then iOS release builds use `NullIap`:
buying fails and nothing unlocks. Do not publish on iOS in that state.

## Add it to another game

1. Copy from the template: `addons/mobile_export`, `assets/icon`, `src/autoload/mobile.gd`,
   `src/core/{safe_area,haptics,frame_stats}.gd`, `src/store`, `src/autoload/platform.gd`,
   `tools/{android,build_icon,fetch_play_billing}.*`, `tools/icon_art.gd`, the tests and
   `.github/workflows/mobile.yml`.
2. `project.godot`: autoload `Mobile` before `SceneRouter`, the `mobile_export` plugin, the
   icon and boot splash, `window/handheld/orientation` (4 landscape, 6 both).
3. `export_presets.cfg`: the presets "Android Debug", "Android Play" and "iOS" with the
   game's name and id (`eu.adruvo.<game>`).
4. Draw the icon in `tools/icon_art.gd`, run `tools\build_icon.cmd`.
5. `SafeArea.keep` on menus and HUD, `Haptics.play` next to the strong sounds.
6. `tools\android.cmd debug`, `run`, and play it: back button, home and return, kill and
   continue, turning the phone, a notch on every side.

## Traps

- `AudioStreamWAV.loop_end` is the last frame that is played, not the length. One too many
  reads past the buffer. Desktop survives it, Android crashes after a few seconds of music.
- Android passes its Back key on as a key press too. `InputGlyphs.PHONE_KEYS` keeps it from
  switching the hints to a keyboard.
- A Gradle daemon keeps the Godot console process alive after the export; the tools turn the
  daemon off.
- Git has no binaries of the plugin. Without `addons/google_play_billing` the export works
  and the game has no store.
