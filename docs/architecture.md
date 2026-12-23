# Architecture

Godot 4.7.2 (standard build), GDScript only, statically typed everywhere. This template is
the starting point for several small commercial games, so the rules below are about keeping
game rules testable and keeping store and platform code out of the game.

## Layers

```
src/sim/        Pure rules. RefCounted only. No Node, no singletons, no engine time.
src/data/       Plain data and file formats: GameConfig, save store + migrations, settings data.
src/core/       Engine helpers without game rules: object pool, juice, screen shake,
                input glyphs, procedural sounds, dev tool hook.
src/platform/   PlatformBackend interface, NullBackend (local), SteamBackend (GodotSteam adapter),
                PlatformLobby with LocalLobby and SteamLobby (from the template, not used here).
src/store/      Entitlements and the IapBackend interface (NullIap, PlatformInventoryIap, PlayBillingIap).
src/autoload/   Thin singletons that connect the layers to the engine.
src/ui/         Theme, screens and widgets.
src/game/       The game view. Reads input, steps the sim, draws, adds juice.
```

Allowed direction of dependencies: `game` and `ui` may use everything. `autoload` may use
`core`, `data`, `platform`, `store`. `sim` may use only `sim` (and plain data classes).
Nothing outside `src/platform/steam_backend.gd` and `src/platform/steam_lobby.gd` may call
Steam. `tools/steam_check.gd` is the one tool that does, to check the adapter.

## The sim rule

Everything that decides the outcome of the game lives in `src/sim/` as `RefCounted` classes:

- no `Node`, no autoload access, no `Input`, no `Time`, no global `randi()`;
- randomness only through `SimRng` (seeded, state can be saved and restored);
- time only through `step()` calls. The view turns frame time into steps with `FixedTick`.

This makes a run reproducible from its seed (daily runs, replays, bug reports) and lets unit
tests run thousands of ticks in milliseconds.

## The game

- `NightParams` is everything the Ember Tree can change about one night. `Progress` (the
  saved state: embers, lit nodes, depth, records, post layout) builds it from
  `SkillTree`, and takes the `NightResult` back.
- `NightSim` is one night: lantern, light, oil, nightmares in packed arrays with
  swap-remove. The edge of the light is 64 directions (`shape_at`, `light_towards`) made of
  wind, terrain, Gloom wedges and the flare cone; the shaders get the same 64 numbers, so what
  the player sees is what the rules use. Its helpers take the sim as an argument:
  `NightHorde` (how nightmares walk and, a quarter of them per tick, what they notice),
  `SpawnDirector` (rate, the front and its turns, surges, the last wave), `NightTowers`
  (where posts stand, warmth, the march, snuffed and sunk posts) on top of `NightShots` (what
  each kind aims at and what its shot does), `NightFires` (burning tracks and cinders),
  `NightEmbers`, `Terrain` (shadows, kindled stones, water, the bridge, the sails, the ice,
  the beam, the smoke, the walking hill, and every lamp besides the lantern in `lamp_at`),
  `NightBoss` (the Shroudmoth, and the base of `StoneBoss`, `StagBoss`, `ShipBoss`, `WeaverBoss` and
  `VastBoss`), `NightFinds` (what the kept things of `Keepsakes` do during a night) and `EnemyGrid` (neighbours without
  a full search: built when the first helper of a tick asks, kept up to date while nightmares come
  and fall, and always answering in the order of the horde). After every `step()` the
  `ev_*` fields say what happened in that tick; the view reads them and never decides.
- `Progress` keeps depth, tries, dawn and post layout per place, `travel` changes the place,
  `unlight` refunds a node. `NightModifiers` are the twists: `Progress.choices` offers two,
  `build_params` puts the chosen one into `NightParams`. Most twists only set fields of
  `NightParams` that the helpers read (`still_air` in `NightEmbers`, `front_seconds` and `tides`
  in `SpawnDirector`, `kill_oil` in `NightSim._reap`); the moon of the eclipse and the hunger of
  the flame need a clock and live in `NightTwists`, which also makes a deep night deeper.
- A **deep night** is a night with `NightParams.endless`: it has no morning and gets one depth
  deeper every 22 s. `Progress.place_deep` keeps the longest one per place and `DeepBoard` (in
  `src/platform/`, held by `Platform.deep`) the list of all of them. The list lives in a
  `NullBackend` on the device; the platform gets the score only when
  `GameConfig.may_write_to_platform()` allows it.
- `Achievements` says which of the 30 achievements a `Progress` (and a small `Tally` of nights
  and twists won that the save does not keep) has earned. `AchievementBook` (in `src/platform/`,
  held by `Platform.achievements`) keeps the unlocks and the tally in the local `NullBackend` and
  passes them to the platform only when `GameConfig.may_write_to_platform()` allows it.
  `DeepBoard.fetch_global` asks the board of all players the same way and answers at once with
  `available = false` where there is none. `RecordsScreen` (main menu) shows both.
- `BotPlayer` plays a night through the same `NightInput` a person gives, with posts moved one
  by one (`MOVING`), together (`MARCHING`) or never (`STATIC`). `JourneyRun` plays a whole
  journey with one oath, `StyleDuel` the same nights with all three kinds of hands. It
  drives the balance test, the autoplay, the bench and the night behind the main menu.
- `NightMix` decides how loud the three loops are and how high an ember chain climbs;
  `Audio` only plays what it says. `NightSigns` draws the warnings in the dark.
- `src/game/game.gd` is the only controller: night -> ending -> summary -> tree -> twist
  cards -> night, or the end screen and the journey map after the last night. `NightView` draws the world (ground shader, one
  MultiMesh for nightmares, one for embers, one for effects), `NightHud`, `TreeScreen`,
  `JourneyScreen`, `TwistPanel`, `SummaryPanel`, `EndScreen` and `ClosingScene` (the end of the road, only after the last hill,
  with its `CreditsRoll`) are plain Controls built in code. `NightView.posts_rest` fades the
  posts there, through `Pen.mark` and `Pen.fade_from`.
- On the last hill the ground runs under the lantern: `GroundLayer` adds `walked` to the place it
  looks up, and `hill_ground` repeats every 1200 units so that the baked one for phones can wrap.
- `CreditsScreen` (main menu) shows the same `CreditsRoll` as the end of the road, over the dark.
- `NightTraces` draws what the night leaves on the ground (cracks, smoke, fires), `MillSails`
  is one node that only turns.
- What moves is drawn by shaders, not by loops: `SwarmTexture` copies whole arrays of the sim
  into a float texture and `enemies.gdshader` and `embers.gdshader` read it by instance id.
  Capacities of those arrays are multiples of `SwarmTexture.WIDTH`.
- Nightmares are one MultiMesh drawn three times with the uniform `layer`: the crowd, the single
  dangers over it, the bosses on top. `crowd` (from the number alive) thins the small ones and
  dims deaths and hits, so a great horde does not turn into one mass. `HordeLayer` owns the mesh
  and the three passes. Every kind is a creature with its own size, gait and drawing in
  `horde_shapes.gdshaderinc`: in the dark ink with its eyes and coals, in the light its own
  colours, warm on the side of the flame, with a long shadow on the other side. The drawings are
  far too dear to work out for every pixel of 3000 bodies: `HordeSheet` paints every step of every
  gait once into two pictures (`horde_bake.gdshader`: hide and distance, then facing and glow) and
  `enemies.gdshader` only reads and lights them. The six bosses stay drawn live
  (`bosses.gdshader`, `boss_shapes.gdshaderinc`, the Stone and the Ship in `old_boss_shapes.gdshaderinc`). What both share, from the thinning of a crowd to
  the ash of the morning, is `horde_walk.gdshaderinc`. A gait must repeat after a whole beat, or it
  jumps on the sheet. Tables of a shader are read in `vertex()`: in `fragment()` they cost more
  than the whole drawing.
- A great horde keeps an order of values (view only): what stands at the edge of the light has
  a hot outline, behind it bodies sink into the dark in two steps, the Hulks are drawn from
  the back row to the front one (`HordeLayer._sort_great`, the order is the seventh channel of the
  texture), each with a pale back, dark legs and a dark rim, so that every one reads as a body of its
  own, and bodies step back where the keeper or a post stands.
  `HordeLayer.crowd` says how full it is; the keeper then gets a line of light and a clearing.
- A crowd inside the light has depth (0.15.0, view only): the light falls off over the bodies, who stands
  close to the flame is seen whole and lit on that side, who stands behind sinks to a dark shape with a
  burning edge (`v_deep` in `horde_walk.gdshaderinc`); every danger gets the pale back, dark legs and dark
  rim the Hulks had, and the smoke in the light (`air.gdshader`) is thinner over a crowd.
- What a boss leaves on the ground (furrow, wake, course, its glow, the ring of fire of the stones) is
  drawn by `BossTraces`. `ShipHome` sails the freed ship home after the rules are done with it, as
  `NightFall` does for the Night Itself. What never changes within a frame (rings, gauges, the lens of the
  lighthouse) is painted once and only placed (`NightPosts`, `NightTraces`).
- The morning is one number, `NightView.dawn`. `HordeLayer.burn_at` turns it into the radius of the
  fire that runs out from the lantern: the horde chars, breaks into ash and is gone behind it, the
  ground (`ground_light.gdshaderinc`) turns from night to day along the same line. `DawnBirds`
  cross the picture afterwards.
  The boss layer also gets what the boss does (`boss_mood`, `boss_warn`, `boss_hp`,
  `boss_stolen`, set by `HordeLayer.show_night`), so a boss changes its silhouette with its
  phase and shows a glowing crack for every third of its health it has lost. The rules never read
  any of it. The body the Night Itself takes when it chokes is in `night_body.gdshaderinc`, shared
  with `night_fall.gdshader`: `NightFall` draws its end over the place it fell (the rules are done
  with it in one step), and `NightView.night_broke` tells `NightFeedback` when it bursts. Shapes
  all body shaders use are in `shapes.gdshaderinc`. The light around a boss is drawn under the
  nightmares (`NightView._aura`,
  `NightPosts.boss_aura`), so the boss stands as a dark silhouette in front of it; its rings
  (`NightPosts.boss`) and the ring of a hint that points at it stand outside its body
  (`NightPosts.boss_reach`), never across its face. Around something that large the hint draws only the
  near side of its ring.
- One rule of colour for the whole field: warm belongs to the keeper (ground, posts, fire), cold to
  whoever comes, and red means danger. `enemies.gdshader` takes the own colours of the bodies back,
  most in a crowd and behind the front, `against_the_light` makes the ones in the light dark figures
  with a warm rim. `LightEdge` (`light_edge.gdshader`, over the crowd, under the bosses) draws the edge
  of the light as one line: gold where nobody presses, broad and red where they do. It counts a twelfth
  of the horde after every step of the rules and eases, so it never blinks. The edge itself is worked out in
  `edge_of_light.gdshaderinc`, shared with the ground, so the two can never part.
- Every post stands on a round with a rim (`NightPosts.beds`) and has a line around it
  (`PostFigures.outline`): gold burns, cold sleeps. Both are clearer the fuller the night is.
- A hint never leaves the picture: `NightHints.view` is what is seen, nobody outside of it is spoken of,
  and what has to be spoken of all the same (a boss in the dark, a post left behind) gets an arrow at
  the edge (`HintCard.in_picture`).
- A post that sleeps in the dark also has a small moon over
  its head (`NightPosts.moons`), drawn over the horde and larger the fuller the night is.
- The keeper in the middle is `KeeperFigure` (`keeper.gdshader`), the posts are `PostFigures`
  (`posts.gdshader`), both over the nightmares. The posts share their drawing with the buttons of
  the HUD (`post_picture.gdshaderinc`, `post_icon.gdshader`). Both throw a silhouette away from
  the flame, and away from the sun at dawn. `KeeperFigure.watch` only reads the sim.
- `AirLayer` (`air.gdshader`) hangs over the night: haze in the light, dust, fog and the rays of
  the morning. The cheap light leaves the dust and the soft beams out. `PlacePainter.sun_at`,
  `sun_light` and the dawn part of `ground_light.gdshaderinc` make the morning of a place.
- `NightEffects` turns the `ev_*` fields of a step into sparks, bolts and marks. A death is a
  flash, a puff and hot shards, a large body adds a shock ring; a boss that changes its phase
  or falls gets two rings, and only the fall of a boss moves the picture (`ScreenShake.nudge`),
  besides a lost night. Nothing slows the time or lights the whole field at once: a backdraft lights
  each body as its ring passes (`NightEffects.ring_at`), the glow of the horde fades from side to side
  when the front turns (`GroundLayer.turn_sides`). `tools\autoplay.cmd still` films it. `NightControls`
  holds what the hands do, `Game` turns it into orders. `HudPainter` and `UiText` are the shared
  small pictures and labels of the screens.
- Phones get packs: above `NightParams.pack_from` nightmares the stream sends one body for two or
  three of a kind (`NightSim.pack`). See `docs/mobile.md`.
- `Pen` draws like a `CanvasItem` but collects a layer into one triangle list, one draw call
  for all posts, rings and lines. Every painter takes a `Pen`. Stones, reeds and planks are
  only drawn again when the light on them changed (`NightView._scenery_changed`), the reeds
  sway in `scenery.gdshader`.
- `JourneyMap` is the land of the map: `journey_map.gdshader` paints it once when the map opens or
  changes its size, with every place in the fog, at night or in its morning. `JourneyPainter`
  draws the landmarks and their weather over it, the lamps burn as far as the player came and a small
  `KeeperFigure` walks the road to the chosen place.
- `PictureSheet` holds the painted signs (tree, powers, twists, achievements) and the landmarks.
  They are drawn by shaders in `tools/` and rendered into `assets/pictures` with
  `tools\build_pictures.cmd`. A new sign needs a name in `PictureSheet.NAMES` and a case in
  `tools/pictures.gdshader` in the same order. The portraits of the nightmares are
  `tools/nightmares.gdshader`, one case per `EnemyTypes` id. `NightPainter.icon` still has the plain ones for
  small marks in the night.
- `NightGuests` fills the card of the map with the boss and the newcomers of a place, each with a
  portrait and one thing worth knowing (`NOTE_<KIND>`); what was not met yet is a silhouette. Its
  `row` is also the culprit on the summary of a lost night: `NightHorde.bitten` counts what each kind
  took from the flame, for `NightResult.culprit` only. `NodePicture` puts the chosen node and the faces of the next night on
  the card of the tree, where the words leave room.
- `NightFeedback.beats` lets a flame under a third be heard, faster the less is left.
- `NightHud` is a solid frame: a bar at the top and a dock at each side. The night is seen
  through the window between them (`NightHud.field`), and `NightView.show_through` centres and
  zooms the picture for that window, so no panel ever lies on a nightmare and no nightmare under a
  panel. Announcements go to `NightNotes` in the bar, over the
  horizon of the place where the night turns to morning (`HudPainter.horizon`), global toasts too (`Toast.lane`); a note
  with a tag (the gorge) is one running count. While a boss falls and when a night ends in its
  dawn `NightHush` keeps the bar, the hint and the toasts quiet and tells the toasts on the next
  calm screen.
  `test/integration/night_hud_test.gd` checks the parts, `NightBoss.FARTHEST` keeps a boss inside.
- `Keepsakes` is what a night leaves behind from the mill on: two things to choose from, kept in
  `Progress.keepsakes` until the dawn of the place. `apply_result` asks `settle`, `build_params` asks
  `lay_on`, `find_owed` says that a choice still waits (it is saved, so closing the game loses nothing).
  `KeepsakeCards` shows it on the summary, `KeepsakePanel` once more after the game was closed on it,
  `KeepsakeRow` what is kept. A new kind needs a row in `Keepsakes.TABLE`, `KEEP_<ID>` texts, a
  place in `BotPlayer.FINDS`, and a rule in `NightFinds` that asks the hands for something: a larger number
  alone is not a keepsake. The `small` ones stay in the table because saves hold them. `FindMarks` shows
  the rules on the field, `Keepsakes.tonight` picks the one the bar tells.
- `Places.AT_HOME` says which kinds come more often in a place, `SpawnDirector.weight_of` reads it.
- The second road is `WayBack`: boss, twist and size of the horde per place, and which candle a
  night is about. `Progress.build_params` asks `WayBack.prepare`, `apply_result` asks `settle`.
  `OathBook` says which oath may burn and changes one for another.
  A boss there must not be the one of `Places.BOSS`.
- `TreeGoal` (what to save for) and `NodeChange` (numbers before and after, and
  `NodeChange.overview`, the main numbers of the whole lantern) are what the tree says about
  itself. Both are plain classes, `TreeScreen` and its `TreeNumbers` only show them.
  A moved node must not let lines cross, `test/unit/tree_goal_test.gd` checks it.
- `GroundLayer` draws the lit ground. The bare ground of a place is baked into a texture once and
  every frame only lights it, with the same light code for both settings. The simple light works
  at 0.6 of the size in a viewport of its own and leaves out the light of the posts. `Settings.wants_cheap_light()` decides: phones by default.
- `FlashGuard` is the no-flash mode: a layer over everything that keeps the last picture and
  lets the new one in only as fast as the limit allows. `FlashMeter` measures captured frames.
  Code that opens a full screen calls `FlashGuard.screen_changes()` (`UiOverlay` does it).
- Data tables: `src/data/places.gd`, `night_modifiers.gd`, `enemy_types.gd`, `tower_types.gd`,
  `skill_tree.gd` and `skill_far_nodes.gd` (the second half of the tree, read through `SkillTree`).

## Autoloads

Order in `project.godot` matters (later ones use earlier ones).

| Name | File | Job |
| --- | --- | --- |
| `Events` | `src/autoload/events.gd` | Signal bus only. No state. |
| `Settings` | `src/autoload/settings.gd` | Loads `user://settings.cfg` into `SettingsData`, applies it at boot and on change. |
| `Platform` | `src/autoload/platform.gd` | Owns `backend`, `iap`, `entitlements`. Pumps SDK callbacks. |
| `Save` | `src/autoload/save.gd` | Holds the loaded save dictionary; files are handled by `SaveStore`. |
| `Audio` | `src/autoload/audio.gd` | Pooled SFX and UI players, music player, automatic button sounds. |
| `InputHints` | `src/autoload/input_hints.gd` | Tracks the last used device for glyph hints. |
| `Mobile` | `src/autoload/mobile.gd` | Android back button, safe area changes, phone UI switch. See `docs/mobile.md`. |
| `SceneRouter` | `src/autoload/scene_router.gd` | Scene changes with a fade, global toast, dev tools hook. |

None of them contain game rules. Each keeps its logic in a plain class that is unit tested
(`SettingsData`, `SaveStore`, `SaveMigrations`, `InputGlyphs`, `PlatformFactory`, ...).
`InputHints` was added to the list in the original brief because device tracking needs
`_input` and fits none of the others.

## Platform and store

```
game code
   |  Platform.entitlements.is_full_game() / owns_dlc(id) / owns(product)
   |  Platform.iap.purchase(product) / request_products()
   |  Platform.backend.unlock_achievement / set_stat_int / submit_score / fetch_top ...
   v
Entitlements ----> IapBackend ------------> NullIap                (editor, tests, no SDK)
     |                  \-----------------> PlatformInventoryIap   (Steam Inventory Service)
     v                                              |
PlatformBackend <-----------------------------------/
     |---- NullBackend    local JSON: achievements, stats, leaderboards, inventory
     \---- SteamBackend   GodotSteam through Object.call(), only if the extension is loaded
```

- `PlatformFactory.create()` uses `SteamBackend` only when `ClassDB.class_exists("Steam")`,
  the singleton exists, Steam was not switched off (`--no-steam` or `NO_STEAM=1`) and
  `steamInitEx` reports success. Otherwise `NullBackend`.
- The GodotSteam 4.24 GDExtension is in `addons/godotsteam/`; its binaries are fetched by
  `tools\fetch_godotsteam.cmd`, not committed. Details: `docs/steam-integration.md`.
- Every tool script runs with `NO_STEAM=1`, so tests never touch a real Steam account.
- `GameConfig.may_write_to_platform()` is false on Steam while the app id is Valve's test app
  480. Ask it before writing stats, achievements or scores.
- `PlatformBackend` covers: achievements, stats (int and float), DLC ownership,
  leaderboards (`submit_score`, `fetch_top`, `fetch_around_player`) and the hosted item store
  (`list_store_items`, `start_purchase`, `owned_items`). Answers that need the network arrive
  as signals. Connect before calling: `NullBackend` emits before the call returns.
- Cloud saves are Steam Auto-Cloud: configured in Steamworks, no code.
- `ISteamMicroTxn` is deliberately not used. It needs an own web server.
- No paid random rewards. Every `StoreItem` / `StoreProduct` has fixed, listed content.
- Business models (`Entitlements.Model`):
  - `PREMIUM` (desktop): the purchase is the unlock. The demo is a separate export with the
    feature tag `demo` (`OS.has_feature("demo")`). DLC is asked from the platform.
  - `FREE_WITH_UNLOCK` (mobile): free download, one non-consumable product
    (`GameConfig.FULL_UNLOCK_PRODUCT`) unlocks the full game through the `IapBackend`.
- In `NullBackend` and `NullIap` purchases succeed only in debug builds
  (`simulate_purchases`), so a release build without a real store never hands out paid items.

Game code asks `owns(...)` and never calls a store SDK. The store page of the full game opens
through `StorePage.open(Platform.backend)`, which does nothing while the app id is 480.

## Save

`SaveStore` (JSON):

- every file has an integer `version`; `SaveMigrations.migrate()` upgrades step by step
  (`_v1_to_v2`, `_v2_to_v3`, ...) and fills keys that are missing;
- atomic write: write `save.json.tmp`, parse it back, move the old file to `save.json.bak`,
  rename the temp file over `save.json`;
- recovery: broken main file is moved to `save.json.corrupt` and the backup is used; with
  no usable backup the game starts with defaults; a file from a newer build is kept as
  `save.json.newer` and never overwritten in place;
- `SaveStore.last_status` tells what happened, `Save` turns it into a toast.

To change the format: bump `CURRENT_VERSION`, add one migration step, add
`test/fixtures/saves/vN.json` and a test. Old steps are never edited.

## Settings

`SettingsData` holds the values; `Settings` applies them: master / music / SFX volume (the
UI bus follows SFX), window mode, vsync, UI scale (`content_scale_factor`), language,
reduced motion, screen shake amount, color-safe palette flag and input bindings. Bindings
are stored as `InputEvent` objects in the config file, only for actions the player changed.
`ui_*` actions are not rebindable so menus always work.

## UI

- Base size 1920x1080, stretch mode `canvas_items`, aspect `expand`. 1280x800 (Steam Deck),
  16:10 and ultrawide get more space instead of bars. Layout uses containers and margins,
  never fixed screen positions.
- The smallest font in the theme is 24 px, which is 16 px on a 1280x800 screen. A test
  enforces it.
- `ThemeBuilder` builds the theme in code from `Palette`; `tools/build_theme.cmd` saves it
  to `src/ui/theme/main_theme.tres`, the project default theme. Buttons and panels are `ForgedBox`, a style box drawn in
  code (iron, rivets, heat). `HudPainter.frame` forges the frame of a night, `TreeBranches`
  grows the branches of the ember tree. Fonts: Outfit for text, Grenze Gotisch for titles (both OFL).
- Every screen works with keyboard, gamepad, mouse and touch: a first focus is set on
  open, focus states are visible, `UiOverlay` locks the screen below a modal and gives the
  focus back on close.
- `ui_accept` and `ui_cancel` are overridden in `project.godot` to add gamepad A and B.
  Godot's defaults have no gamepad button for them.
- Texts are translation keys from `locale/strings.csv` (en, sk). No literal UI text in code.
- Motion goes through `Juice` presets and respects the reduced motion setting.

## Dev tools

`DevTools` reads arguments after `--` and attaches a tool node from `tools/`:
`--autoplay=smoke`, `places`, `through`, `still` or `flash` (scripted playtests) and `--bench=N` (a night with N nightmares).
The `tools/`, `test/`, `docs/`, `ci/` folders and gdUnit4 are excluded from exports.
