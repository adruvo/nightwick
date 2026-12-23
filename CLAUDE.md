# Conventions for agents working in this repository

Nightwick: incremental tower defense with an ending. Design in `docs/gdd.md`, state and
next steps in `docs/plan.md`.

Godot 4.7.2 standard build (not .NET). GDScript only. Read `docs/architecture.md` first.

## Hard rules

- Static typing everywhere. `untyped_declaration`, `unsafe_property_access`,
  `unsafe_method_access`, `unsafe_cast` and `unsafe_call_argument` are errors in
  `project.godot`. Do not lower them; fix the code (typed locals, `is` checks before use).
- Game rules live only in `src/sim/` as `RefCounted` classes: no `Node`, no autoloads, no
  `Input`, no `Time`, no global `randi()` / `randf()`. Randomness through `SimRng`, time
  through `step()`.
- Autoloads never contain game rules. Put logic in a plain class and test it.
- No store or platform SDK calls outside `src/platform/` and `src/store/`. Game code asks
  `Platform.entitlements` / `Platform.iap` / `Platform.backend`.
- No paid random rewards. No `ISteamMicroTxn` (needs an own server).
- UI text is a translation key from `locale/strings.csv` with both `en` and `sk` filled.
- Every screen must work with keyboard, gamepad, mouse and touch: set a first focus, keep
  focus states visible, open modals with `UiOverlay.open` and close with `UiOverlay.close`.
- The picture stands still. `ScreenShake.nudge` is for two moments only, a boss that falls and a
  lost night, never for hits, pickups, shots or placing. Time never stops for a hit, and what
  covers the whole picture (the light, its border, the red of a low flame) breathes slower than
  once a second. `tools\autoplay.cmd still` films it. The weight of a hit belongs to the thing
  that is hit.
- In the night warm belongs to the keeper (ground, posts, fire), cold to whoever comes, red means
  danger. Look at a new thing in a crowd (`tools\autoplay.cmd crowd`) with the picture shrunk to a
  third: the keeper, the edge of the light and every post must still be found at a glance.
- Never use the em dash or en dash characters anywhere. Plain hyphen only.
- Commits: short imperative subject, no AI attribution, no Co-Authored-By lines.
- Never chain tests and `git push` in one command. Run, read the result, then push.
- Documents go in `docs/`. Update them in the same change as the code.
- No secrets, keys, personal e-mail addresses or local user paths in the repository.
  Only assets whose license allows redistribution, with the license file next to them.

## Commands (Windows, from the repository root)

```
tools\lint.cmd                       gdformat --check, gdlint, compile all scripts
tools\lint.cmd --fix                 reformat first
tools\run_tests.cmd --headless       all tests, exit 0 = green (this is what CI runs)
tools\run_tests.cmd --headless res://test/unit/save_store_test.gd
tools\coverage_report.cmd            every non-view class must be named in a test
tools\autoplay.cmd [WxH]             scripted playtest, screenshots in out\autoplay
tools\screenshots.cmd                the same at 1920x1080, 1280x800 and 2560x1080
tools\bench.cmd [count]              a night with N nightmares, frame times
tools\build_theme.cmd                regenerate src\ui\theme\main_theme.tres
tools\export.cmd [demo]              release builds in build\
tools\android.cmd debug|run|log       Android debug APK, install and start, see docs\mobile.md
tools\build_icon.cmd                 redraw assets\icon from tools\icon_art.gd
tools\fetch_godotsteam.cmd           GodotSteam binaries, once per clone
```

`GODOT_BIN` overrides the Godot executable. Lint needs `pip install "gdtoolkit==4.5.0"`.

## Workflow

1. Make the change with tests. New class outside the view folders: add a unit test that
   names it, or `tools\coverage_report.cmd` fails.
2. `tools\lint.cmd`, then `tools\run_tests.cmd --headless`.
3. Anything visible changed: run `tools\autoplay.cmd` and look at the PNG files yourself.
   The UI must look deliberate at 1920x1080 and at 1280x800.
4. After adding a script with `class_name`, the class cache must be refreshed
   (`godot --headless --path . --import`); the tool scripts do it for you.

## Gotchas found while building the template

- Godot's default `ui_accept` / `ui_cancel` have no gamepad button. They are overridden in
  `project.godot`; keep the override.
- `Control.set_anchors_preset` on a node that is not laid out yet gives a zero sized
  control. Use `set_anchors_and_offsets_preset`.
- Do not tween the position of a container child: the container sets it. Slide a node
  that is placed by anchors (see `Juice.slide_in`).
- A `SceneTree` script run with `-s` cannot use autoload names in `_init`. Tools that need
  autoloads work in `_process`.
- Folders `out/`, `build/` and `reports/` hold a `.gdignore` so Godot does not import
  screenshots and builds. Keep those files.
- gdUnit4 `scene_runner` scenes must not call `SceneRouter.go_to`: it would replace the
  test runner's scene. Scene changes are covered by the autoplay smoke run.
- Typed parameters reject freed objects at the call site. Hold possibly freed nodes in a
  `Variant` and check `is_instance_valid` first (see `ObjectPool.acquire`).
- gdtoolkit 4.5.0 parses everything used here, including typed dictionaries. If a newer
  syntax breaks `gdformat`, avoid the syntax.

## Mobile

- Read `docs/mobile.md` first. Never make or commit a release key.
- New full screen UI: `SafeArea.keep(content)`, not the background. Phone-only choices ask
  `Mobile.is_phone()`. Nothing is opened directly inside an application notification.
- `AudioStreamWAV.loop_end` is the last frame, not the length: `total` crashes on Android.
- After a change to `src/store/play_billing_iap.gd` keep `FakePlayBilling` equal to the plugin.

## Nightwick specifics

- Balance lives in `src/data/skill_tree.gd`, `enemy_types.gd`, `tower_types.gd` and
  `src/sim/night_params.gd`. After any change run `test/balance`: the bot must
  still reach the dawn in 15 to 45 minutes on every seed, win the first night around night
  2 to 4, and moving posts must beat the static ring at least two to one. Update the numbers in
  `docs/gdd.md` in the same change.
- A new tree node needs: a row in `SkillTree.NODES` or `SkillFarNodes.NODES` (after the nodes
  it requires), an effect key `NightParams.apply` knows, `NODE_<ID>` and `NODE_<ID>_DESC` in the CSV. Tests check
  all three.
- Nightmares are drawn from a MultiMesh in two steps: `HordeSheet` paints every gait once
  (`horde_bake.gdshader`), `enemies.gdshader` only reads and lights that sheet. A new kind needs a
  row in every `EnemyTypes` table, a size and a layer in `horde_walk.gdshaderinc`, a shape in
  `horde_shapes.gdshaderinc` and its gait in `horde_sheet.gdshaderinc`. A new boss extends
  `NightBoss`, gets a row in `Places.BOSS` and is drawn live by `bosses.gdshader`
  (`boss_shapes.gdshaderinc`, `old_boss_shapes.gdshaderinc`). A keepsake has a rule in `NightFinds`,
  never only a larger number.
- Hot loops in `NightSim`, `NightTowers`, `NightEmbers` and `NightView` use packed arrays
  and must not allocate per tick. Check with `tools\bench.cmd 3000`.
- The edge of the light is `NightSim.shape_at`, 64 directions. Never compare a distance with
  `sim.light` to ask whether something is lit: use `is_point_lit` or `light_towards`.
- While `GameConfig.STEAM_APP_ID` is 480, no stats, achievements or scores are written to
  Steam. Ask `GameConfig.may_write_to_platform` first. `tools\steam_check.cmd` follows it too.
- The main menu and the tree show the same `NightView` as the game. Do not add a second
  renderer for backgrounds.

## Changing shared pieces

- Save format: bump `SaveMigrations.CURRENT_VERSION`, add one step, one fixture, one test.
  Never edit an old step.
- Theme: edit `Palette` / `ThemeBuilder`, run `tools\build_theme.cmd`, commit the `.tres`.
- New setting: field in `SettingsData` (default, read, write, reset), setter and apply in
  `Settings`, a row in `settings_screen.gd`, keys in the CSV, tests for all three.
- New platform feature: add it to `PlatformBackend` with a local `NullBackend` version and
  tests first, then to `SteamBackend` and `FakeSteam`, then document it in `docs/release.md`.
