# Testing

Four layers, from fast to slow. All of them are run by CI except the Windows screenshots.

| Layer | Command | What it proves |
| --- | --- | --- |
| Lint and type check | `tools\lint.cmd` | Format, style, every script compiles with unsafe code as errors |
| Unit and integration tests | `tools\run_tests.cmd --headless` | Rules, save, settings, platform, store, UI navigation |
| Coverage report | `tools\coverage_report.cmd` | Every non-view class is named in a test |
| Visual playtest | `tools\autoplay.cmd` | The real game is played: menu, settings, night 1 by mouse, tree, bot nights, last night, dawn, resume; screenshots |

## Lint and type check

```
pip install "gdtoolkit==4.5.0"
tools\lint.cmd            check
tools\lint.cmd --fix      run gdformat in place first
```

Three steps: `gdformat --check src test tools`, `gdlint src test tools` (rules in
`.gdlintrc`, line length 100), then `tools/check_scripts.gd` loads every script in `src/`,
`test/` and `tools/` and fails if one does not compile.

The type check is strict because `project.godot` turns these GDScript warnings into errors
(addons are excluded through `directory_rules`): `untyped_declaration`,
`unsafe_property_access`, `unsafe_method_access`, `unsafe_cast`, `unsafe_call_argument`.
In practice: declare every type, and narrow a `Variant` before using it:

```gdscript
var raw: Variant = data.get("score", 0)
if raw is int:
	var score: int = raw
```

gdtoolkit 4.5.0 parses all syntax used in the project on Godot 4.7.2, including typed
dictionaries. If a newer syntax ever breaks `gdformat`, do not use that syntax.

## Tests (gdUnit4 6.2.3)

```
tools\run_tests.cmd --headless                              all tests, no window (CI mode)
tools\run_tests.cmd                                         all tests in a real window
tools\run_tests.cmd --headless res://test/unit              one folder
tools\run_tests.cmd --headless res://test/unit/sim_rng_test.gd
```

Exit code 0 means all passed, 100 means failures. HTML and XML reports go to `reports/`.

What the script runs, verified on Windows with Godot 4.7.2:

```
godot --headless --path . --import
godot --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 ^
    res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://test -c --ignoreHeadlessMode
```

Facts found while setting this up:

- The stock `addons\gdUnit4\runtest.cmd -a res://test -c` (with `GODOT_BIN` set) works and
  opens a window. It cannot run headless because it passes its arguments to the test tool,
  not to the engine.
- Headless without `--ignoreHeadlessMode` aborts with exit code 103 ("Headless mode is not
  supported"). With the flag, all tests here pass headless, including the scene runner
  tests: they send key and gamepad events through `Input.parse_input_event`, which works
  without a display. Tests that need real mouse positions or rendering would not; put such
  checks in the autoplay run instead.
- `--remote-debug tcp://127.0.0.1:0` only stops Godot from opening its interactive
  debugger on a script error. The two "remote port" error lines it prints are expected.
- The import step must run first so new `class_name` scripts and the translations exist.
- A failing test that leaves the tree paused can keep a windowed run from exiting. The
  suites unpause in `after_test`; keep that when adding pause related tests.

### Layout

```
test/unit/           one suite per class or small group of classes
test/integration/    scene runner suites: menu navigation, game flow
test/balance/        bots play whole journeys, minutes each
test/fixtures/       saves/v1.json ... one file per save version, broken files, FakeSteam
```

### Balance and sound

- `test/balance/novice_test.gd` plays a clumsy newcomer (`NovicePlayer`) to the first dawn.
- `test/balance/journey_test.gd` plays the whole journey with each of the three oaths on four seeds: every
  dawn inside its time, no build more than 1.5 times slower than another in any place.
- `duel_near`, `duel_middle`, `duel_far` and `duel_last` share `duel_suite.gd` and split the road:
  the same nights (three seeds) with three kinds of hands. Posts that move must win at least
  twice as many nights as a static ring, with every oath over its part and in every place over
  the oaths. Places before a part are walked through once instead of three times. Four
  journeys play at once (`BotLanes`), more threads only wait for each other. Before the threads
  start, one of them plays a night in every place alone: Godot 4.7 stores what an untyped operator
  needs at its first run in the shared script code, and marks it ready too early, so a second
  thread at the same spot jumped to half an address and the process died (exit 139, no message, about
  once in 100 starts). On the build
  machine each file is a job of its own (`balance` in `ci.yml`), so they run side by side; Linux
  rounds a little differently than Windows, so the build machine plays slightly other nights.
  The numbers in `docs/gdd.md` are the output of these files.
- `night_sound_test.gd` measures the generated samples: peak (no clipping), loudness, silent
  start and end, the seam of the loops, and that frequent sounds are quieter than rare ones.

### Rules for tests

- Tests are statically typed like the rest of the code.
- Never touch the real user files: suites that use `Settings` or `Save` call
  `Settings.use_path(...)` / `Save.use_path(...)` with a path from `create_temp_dir`.
- Scene runner suites set `Settings.set_reduced_motion(true)` so tweens do not add timing.
- A scene under test must not change scenes (`SceneRouter.go_to` would replace the test
  runner). Scene changes are covered by the autoplay run.
- Game scenes pause when the window loses focus. Suites that load them set
  `DevTools.force_automated = true`.
- Save format: every version has a fixture and a test that loads it
  (`test_every_version_has_a_fixture` fails when one is missing).
- Platform code is tested against `NullBackend` and, for the Steam adapter, against
  `test/fixtures/fake_steam.gd`, which mirrors the GodotSteam method and signal names.

## Coverage report

GDScript has no working line coverage tool, so the template uses a simple rule:

```
tools\coverage_report.cmd
```

lists every script in `src/` and whether any test file names its class (or autoload). The
command fails when a class outside the view folders (`src/game`, `src/ui/main_menu`,
`settings`, `pause`, `dialogs`, `widgets`) is not named. It must stay at 100 percent. It is
a floor, not a proof: it shows that a test exists, not that the test is good.

## Visual playtest

```
tools\autoplay.cmd                 1920x1080, screenshots in out\autoplay
tools\autoplay.cmd 1280x800        Steam Deck size
tools\autoplay.cmd places [WxH]    every place: night, march, twist, last night, dawn, map
tools\autoplay.cmd late [WxH]      the same from the lighthouse to the end and one candle night
tools\autoplay.cmd through [WxH]   every night of places 3 to 7 to its end, played by the bot in the
                                   real game with its tree, cards, summaries and dawns, about 10 min
tools\autoplay.cmd first [WxH]     a new player on an empty save, to the second place
tools\autoplay.cmd crowd [WxH]     a thick moment of every last night while the flame burns, at 60 steps a
                                   second whatever the machine does, so that two builds can be compared
tools\autoplay.cmd climax [WxH]    the last nights of the stones and the lighthouse played to their end by
                                   the bot, filmed into out\film\<place>, fails when a boss is not beaten
tools\autoplay.cmd end [WxH]       the Night Itself breathing, choked, in its last third and its fall
                                   as frame sequences, the end of the road, the credits of the menu
tools\autoplay.cmd look [WxH]      the same named moments of every place, post, boss and screen
tools\autoplay.cmd still [WxH]     films a heavy night, a low flame, a lost night and a boss fight:
                                   the picture must not jump, pump, flash or stutter
tools\autoplay.cmd flash           flashes measured with the no-flash mode off and on
tools\screenshots.cmd              1920x1080, 1280x800, 2560x1080 into out\screens\<size>
```

`crowd` takes `--place=wood` for one place, `look` takes `--only=kept` (a night with each of the eight keepsakes),
`stones`, `posts`, `screens` and so on. `tools\balance.cmd all 4 1 until=2` stops after the second place.

Every walk takes a language as its last argument: `tools\autoplay.cmd first 1280x800 sk`. Look
at new texts in both.

`tools/autoplay.gd` is attached when the game starts with `-- --autoplay=smoke`. It sends
real key and gamepad events, checks the expected screen after each step and saves a PNG
with `get_viewport().get_texture().get_image()` after `RenderingServer.frame_post_draw`.
It needs a real window (not `--headless`). It uses its own settings and save files. Exit
code 0 and the line `AUTOPLAY OK` mean every step saw the screen it expected and no script or
shader error was printed on the way.

The screenshots are for looking at. After any visible change open them and check: nothing
clipped or overlapping at 1280x800, focus ring visible, text readable, hints match the
device. `out/` is ignored by git and by Godot (`out/.gdignore`).

To cover a new screen add steps to `_smoke()` in `tools/autoplay.gd` or to
`tools/autoplay_places.gd`. The helpers are in `tools/autoplay_hands.gd`.

### Flashes

`tools\autoplay.cmd flash` plays the same night twice at a fixed 60 frames per second with
flares, backdrafts, hits and a dawn, and measures every captured frame on a grid. A flash is a
pair of opposite changes of at least 10 percent of the full luminance with the darker side
below 0.8 (the definition of WCAG 2.3.1). It plays the
last night on the ice, the brightest ground, with the whole tree lit. Measured 2026-12-14 over
682 frames: with the mode off 18 to 19 percent of the picture flashes more than three times a
second; with it on 0.0 percent, and no cell changes faster than 0.88 per second during flares,
the second wind and the dawn. For 0.11.0 (the fire of the dawn) 0.10.0 and the new build ran one
after the other: 32.1 and 30.9 percent with the mode off, 0.0 percent with it on in both, and no
cell faster than 0.78 and 0.80 per second. 0.12.0: 30.6 percent off, 0.0 percent on, 0.84 per
second. Opening a screen is the one quick change that is allowed (5 per
second, once).

### A still picture

The owner finds a shaking picture very unpleasant. `tools\autoplay.cmd still` films five scenes frame by
frame into `out/film` and fails when the camera moves outside the one soft swing of a fallen boss or
a lost night, when the time slows down, or when the mean light of the field steps by more than 0.015
of the full range from one frame to the next. The first film of 0.12.1 found what the tests of the camera could not
see. Measured on the frames at 1280x720 (mean light of the field, largest step in one frame):

| Scene | 0.12.1 | 0.13.0 | What it was |
| --- | --- | --- | --- |
| Heavy night | 0.023 | 0.006 | a backdraft lit the whole crowd at once, the glow jumped when the front turned |
| Flame nearly out | 0.004 | 0.008 | the red border pulsed 1.4 times a second, now less than once |
| Lost night | 0.011 | 0.003 | one soft swing of 2.5 pixels, on purpose |
| Boss fight | 0.012 | 0.011 | time stopped at every phase; the glow cut from side to side with the pointer, its image in a pool went out at once (0.022 before that was found) |
| Boss falls | 0.004 | 0.004 | time stopped for 6 frames; one soft swing of 2.5 pixels stays |

In 0.14.0 the heavy night of this walk had become a lie: the horde bit the flame away between two
frames and the film showed a summary, which of course stands still. The walk now gives the lantern a deep
flame and fails when the night ends while it is filmed. The same scenes with the drawn edge of the
light and the rounds under the posts: 0.007, 0.002, 0.005, 0.011 and 0.003. In 0.15.0, with the crowd in depth:
0.007, 0.006, 0.006, 0.012 and 0.004, the camera moved only in the lost night and when the boss fell (2.5 pixels).

Time slowed in 7 frames before and in none now. The nights are not the same ones, because the pacing
changed, so the steps say that nothing jumps, not that one build is darker. The flash walk gave 13.9
percent with the mode off (30.6 in 0.12.0), 0.0 percent with it on and 0.91 per second. 0.14.0
beside 0.13.0, one after the other: 11.5 and 13.5 percent off, 0.0 and 0.0 percent on, 0.73 and 0.69 per
second. 0.15.0: 10.8 percent off, 0.0 percent on, 0.57 per second.

## A night that never ends

In 0.15.0 the first balance of the keepsakes looked fine by its minutes, and the journey test still failed: one
run had the full 6144 nightmares on the field and ten million embers. The smoked glass led every march to
the feet of the keeper, from where no post reaches a boss that lies bare, so the bot sat in the wood and
gathered. The minutes did not show it, because a night counts only up to its planned end. So a run now
tells the time in which the dawn waited (`waits` per place and `longest` in `tools\balance.cmd`), and
`journey_test.gd` fails when that is longer than `NightSim.COLD_AFTER`.

## Golden runs

```
tools\golden.cmd DIR                     fingerprints of fixed nights, after every tick
tools\golden.cmd DIR OTHER [quick]       the same, compared with those another build wrote
```

A faster loop in `src/sim` must be the same rules. `tools/golden.gd` plays 84 fixed nights (every
place thick with 3000 nightmares and sparse, every boss, the scene of the bench, a wire tied to a post on
the same spot) and six whole journeys of the bot, and hashes the state of the night after every tick:
the order of the horde, every array, posts, embers, terrain, boss and the state of the random numbers.
Copy the tool into the old build, write its files there first, then compare. `quick` leaves the
journeys out. The files are good on one machine only (other systems round the last bit differently), so they are
not in the repository and not part of the tests.

For 0.13.0 the wire rule alone was put into 0.12.1 and compared, before the balance changed: of 90
runs (2.2 million ticks) 81 are the same and exactly 9 differ. Eight are the `stacked` nights, which
tie a wire to a post on its own spot on purpose. The ninth is the bridge of the bench, from tick 387:
a march on the narrow bridge puts a post on the spot of the wire there. No other bench night has such
a wire, and all six journeys are the same.

## Performance bench

```
tools\bench.cmd 3000
```

`tools/bench.gd` runs the real hot path: one late night with N nightmares kept alive, all eight posts
with their strongest nodes firing, embers flying, everything drawn, vsync off. It prints the average, p95 and worst frame
time, the time of one sim step, the processor and GPU time of drawing and the draw calls. The
words after the number choose the place and the ground: `tools\bench.cmd 3000 fen lite`. The word
`boss` keeps the boss of the place bare in its last third (`tools\bench.cmd 3000 hill boss`). With
`easy` it is the scene of the first measurements (five posts, no strong nodes, the first five
kinds), with `packs` the horde is thinned like on a phone.

Measured 2026-12-15 at 1920x1080 with 3000 nightmares (the largest horde of a bot journey is
about 1550 to 2500), all ten kinds, eight posts and the strongest nodes, on a Ryzen 5800X and an
RTX 3070 Ti while other work kept the processor 35 to 63 percent busy:

| Place | Frame avg | Frame with a step, p95 | Worst | Sim step | GPU |
| --- | --- | --- | --- | --- | --- |
| Stones | 3.1 ms | 9.3 ms | 12.7 ms | 4.2 ms | 0.6 ms |
| Drowned Light | 3.8 ms | 10.4 ms | 12.0 ms | 3.9 ms | 0.8 ms |
| Charcoal Wood | 2.6 ms | 8.1 ms | 9.7 ms | 3.3 ms | 0.7 ms |
| Last Hill | 3.6 ms | 9.0 ms | 11.9 ms | 3.7 ms | 0.5 ms |
| Last Hill, lite | 3.6 ms | 9.1 ms | 11.5 ms | 3.7 ms | 0.3 ms |

For 0.9.2 (larger bosses with phases, skitters with a body, a moonlit pattern in the dark
ground) the default bench gave frame avg 3.42 to 3.43 ms, p95 7.3 ms, a frame with a step p95
8.4 to 8.5 ms, sim step 3.7 ms and GPU 0.74 to 0.76 ms; 0.9.1 gave 3.32 to 3.45 ms and GPU
0.79 to 0.88 ms on the same machine.

For 0.9.3 (the light of a boss under the horde, avenues and an outer ring of slabs in the stones,
runnels in the fen, a river under the bridge) the default bench, which plays in the stones, gave
frame avg 3.22 to 3.26 ms, a frame with a step p95 8.1 to 8.3 ms and GPU 0.78 ms; the same build
without the change gave 3.49 to 3.50 ms and GPU 0.74 ms two hours before (other work on the
machine changes these by a few percent).

For 0.9.4 (a warmer lamp in the Stag, runnels of the fen, the word under the embers) the
machine was busy and the same build swung by 25 percent between runs, so both builds were run
three times in turn: frame avg median 4.40 against 4.03 ms, GPU 0.72 against 0.73 ms.

For 0.9.7 (the face of the Night, the ice, the rims of the posts) 0.9.6 and 0.9.7 ran three times in
turn on a shared machine: frame avg 3.42 against 3.49 ms on the stones and 3.91 against 4.06 ms on the
last hill, GPU 1.11 against 1.12 ms and 0.83 against 0.83 ms.

For 0.10.0 (the visual round) 0.9.7 was measured first and the new build later the same night, three
rounds each on a shared machine. Medians, mean / p95 of a frame and GPU time in ms:

| Place | 0.9.7 | GPU | 0.10.0 | GPU |
| --- | --- | --- | --- | --- |
| stones | 4.22 / 8.85 | 1.58 | 3.05 / 8.23 | 2.56 |
| last hill | 4.28 / 8.28 | 1.24 | 3.11 / 7.02 | 2.41 |
| ice | 3.69 / 7.60 | 2.83 | 3.36 / 7.91 | 2.97 |
| last hill, the Night Itself bare (`boss`) | 4.63 / 9.12 | 2.45 | 4.14 / 8.41 | 3.86 |
| ice, the Stag bare (`boss`) | 3.87 / 7.81 | 2.33 | 4.63 / 9.30 | 4.51 |

The machine was busier in the first half, so the lower means are not a gain: the GPU does more now. The
Stag is the worst case, one of its three rounds was 5.74 ms. The cheap light turns the finer shading
of the horde, the dust and the soft beams off.

For 0.11.0 (horde and ground painted once, readable crowds, the burning dawn) 0.10.0 and the new
build ran three times in turn on 2026-12-22 at 1920x1080. Other work kept the processor 70 to 96
percent busy and used the GPU too, so all numbers are higher than on a quiet machine. Medians, mean /
p95 of a frame and GPU time in ms (the GPU number now counts the small viewport of the cheap light):

| Place | 0.10.0 | GPU | 0.11.0 | GPU |
| --- | --- | --- | --- | --- |
| stones | 5.74 / 12.8 | 3.29 | 5.45 / 12.3 | 1.05 |
| fen | 5.20 / 11.7 | 3.94 | 4.18 / 10.5 | 1.09 |
| bridge | 5.57 / 13.0 | 3.54 | 5.10 / 12.1 | 0.69 |
| mill | 4.68 / 10.3 | 3.15 | 4.61 / 10.2 | 0.67 |
| ice | 5.15 / 10.8 | 4.16 | 3.42 / 8.5 | 0.71 |
| lighthouse | 6.88 / 15.2 | 2.45 | 5.47 / 11.8 | 0.63 |
| wood | 4.46 / 10.4 | 3.14 | 4.63 / 10.4 | 0.76 |
| last hill | 5.51 / 11.2 | 2.55 | 5.80 / 11.3 | 0.65 |
| fen, `boss` | 7.27 / 12.8 | 4.22 | 4.51 / 9.4 | 0.98 |
| ice, `boss` | 6.45 / 12.7 | 5.90 | 4.65 / 10.1 | 1.42 |
| wood, `boss` | 5.34 / 10.8 | 5.14 | 4.50 / 9.4 | 1.21 |
| last hill, `boss` | 5.86 / 12.9 | 4.73 | 5.00 / 10.4 | 1.36 |

The mean of a frame is now the processor: one step of the rules took 3.7 to 6 ms in these runs
and 3.2 to 4 ms on a quieter machine, where the ice took 2.11 ms a frame and the bare Stag 2.56 ms. The
limit of 5 ms was not kept in every place under this load. It has to be measured again on a
quiet machine.

For 0.12.0 (faster rules, `tools\golden.cmd` proves they are the same) 0.11.0 and the new build ran three
times in turn on 2026-12-22 at 1920x1080, vsync off. Other work kept the processor 21 to 74 percent busy
(median 52) and used the GPU too. Medians in ms, mean / p95 of a frame, the worst frame, GPU time and
one step of the rules with its bot:

| Place | 0.11.0 | Worst | GPU | Step | 0.12.0 | Worst | GPU | Step |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| stones | 2.90 / 7.6 | 12.9 | 0.63 | 4.3 | 2.78 / 6.2 | 10.4 | 0.61 | 3.0 |
| bridge | 4.68 / 10.8 | 42.3 | 0.66 | 6.0 | 2.82 / 5.8 | 40.5 | 0.77 | 2.8 |
| lighthouse | 4.60 / 10.9 | 15.2 | 0.59 | 4.4 | 3.28 / 6.8 | 11.0 | 0.60 | 2.4 |
| last hill | 3.70 / 8.0 | 14.0 | 0.61 | 3.8 | 2.71 / 5.0 | 18.2 | 0.62 | 1.9 |
| last hill, the Night bare | 3.28 / 7.2 | 13.8 | 0.97 | 3.5 | 2.81 / 5.4 | 9.2 | 0.90 | 2.2 |

Every scene is under 5 ms now and p95 fell by 18 to 46 percent. One frame of the bridge still
takes about 30 to 40 ms, in both builds. A mean says little here: a frame without a step is half the work of
one with a step, so look at p95.

For 0.13.0 (the wire rule, the grid when many fall, Hulks sorted by row) 0.12.1 and the new build ran
three times in turn on 2026-12-22, 1920x1080, vsync off. Other work kept the processor 34 to 88 percent
busy (median about 55) and the GPU mostly above 70 percent. Medians in ms, mean / p95 of a frame, the
worst frame and GPU time:

| Place | 0.12.1 | Worst | GPU | 0.13.0 | Worst | GPU |
| --- | --- | --- | --- | --- | --- | --- |
| stones | 3.05 / 6.7 | 18.5 | 0.77 | 3.26 / 6.7 | 14.2 | 0.63 |
| fen | 2.73 / 5.8 | 16.3 | 0.83 | 2.83 / 5.9 | 10.1 | 1.09 |
| bridge | 3.75 / 7.5 | 43.8 | 1.08 | 3.52 / 6.7 | 11.0 | 0.79 |
| mill | 3.06 / 6.0 | 17.5 | 0.82 | 2.95 / 5.8 | 11.6 | 0.84 |
| ice | 3.04 / 6.1 | 9.3 | 0.84 | 2.72 / 5.3 | 13.5 | 0.98 |
| lighthouse | 3.64 / 7.3 | 18.2 | 0.63 | 3.91 / 8.1 | 14.5 | 0.63 |
| wood | 2.59 / 5.1 | 20.5 | 0.65 | 2.24 / 4.5 | 8.2 | 0.81 |
| last hill | 3.46 / 6.3 | 17.0 | 0.58 | 3.25 / 5.8 | 19.2 | 0.59 |
| last hill, the Night bare | 3.31 / 6.1 | 13.4 | 0.93 | 3.65 / 6.5 | 21.2 | 0.91 |

Every scene is under 5 ms, in every single run. The means are the same within the noise. The frame
of 30 to 40 ms on the bridge is gone: a wire on the spot of another post burned 922 nightmares in one tick.
In one of eight runs the bare Night had one frame of 46 ms, the five runs after it 12 to 13 ms, and the old
build had one of 55 ms in the wood: that looks like the shared machine, it is not proven.

For 0.14.0 (the drawn edge of the light, rounds and lines for the posts) 0.13.0 and the new build ran three
times in turn on 2026-12-23, 1920x1080, vsync off, the lighthouse and the bare Night eight times. Other work
kept the processor 37 to 100 percent busy (median 79). Medians in ms, mean / p95 of a frame, the worst
frame of a middle run and GPU time:

| Place | 0.13.0 | Worst | GPU | 0.14.0 | Worst | GPU |
| --- | --- | --- | --- | --- | --- | --- |
| stones | 4.57 / 8.8 | 12.0 | 0.71 | 3.96 / 8.0 | 11.7 | 1.07 |
| fen | 3.48 / 7.0 | 10.8 | 0.89 | 3.60 / 7.1 | 11.9 | 0.85 |
| bridge | 4.25 / 7.7 | 13.3 | 0.80 | 4.12 / 7.4 | 11.9 | 1.37 |
| mill | 4.06 / 7.7 | 13.8 | 0.71 | 4.38 / 7.9 | 10.6 | 0.94 |
| ice | 3.82 / 7.3 | 12.8 | 0.71 | 3.71 / 6.8 | 11.9 | 1.22 |
| lighthouse | 4.75 / 9.3 | 16.5 | 0.84 | 5.11 / 9.3 | 15.2 | 0.81 |
| wood | 3.70 / 7.0 | 11.8 | 0.91 | 3.48 / 6.6 | 11.5 | 1.07 |
| last hill | 4.00 / 7.3 | 11.2 | 0.90 | 4.49 / 7.9 | 14.8 | 0.65 |
| last hill, the Night bare | 4.40 / 7.7 | 14.7 | 0.96 | 5.22 / 8.8 | 15.5 | 1.17 |

The bare Night was really slower, so the count behind the edge of the light was made cheaper after that
table (0.28 to 0.07 ms a step). Ten more runs in turn, with the processor full: 6.48 / 10.6 before and
6.25 / 10.2 after. The limit of 5 ms was not kept by either build under that load and has to be
measured again on a quiet machine.

For 0.15.0 (rings, gauges and the edge of the light painted once, only the fallen counted) 0.14.0 and the new
build ran twice in turn on 2026-12-24, 1920x1080, vsync off. Both were held to 8 of the 16 threads at a
lower priority, and other work kept the processor 3 to 50 percent busy (median 17), so compare the two sides, not
the numbers with older tables. Mean of a frame / p95, the worst frame of both runs and GPU time in ms:

| Place | 0.14.0 | Worst | GPU | 0.15.0 | Worst | GPU |
| --- | --- | --- | --- | --- | --- | --- |
| stones | 2.40 / 5.1 | 13.4 | 0.62 | 1.54 / 3.9 | 7.5 | 0.65 |
| fen | 1.96 / 4.3 | 7.2 | 0.62 | 1.38 / 3.6 | 5.9 | 0.64 |
| bridge | 2.58 / 4.9 | 10.1 | 0.65 | 1.72 / 3.8 | 8.2 | 0.66 |
| mill | 2.39 / 4.6 | 8.1 | 0.62 | 1.60 / 3.6 | 7.5 | 0.64 |
| ice | 2.11 / 4.2 | 9.9 | 0.64 | 1.41 / 3.3 | 6.1 | 0.66 |
| lighthouse | 2.77 / 5.9 | 10.2 | 0.64 | 1.65 / 4.1 | 8.8 | 0.64 |
| wood | 1.99 / 4.1 | 8.1 | 0.63 | 1.39 / 3.3 | 7.4 | 0.66 |
| last hill | 2.72 / 5.0 | 8.1 | 0.63 | 1.83 / 3.8 | 7.2 | 0.64 |
| fen, the Shroudmoth bare | 2.36 / 4.5 | 9.3 | 0.88 | 1.51 / 3.6 | 8.2 | 1.04 |
| ice, the Stag bare | 2.37 / 4.5 | 7.8 | 0.97 | 1.61 / 3.5 | 15.7 | 1.20 |
| wood, the Weaver bare | 2.40 / 4.6 | 13.0 | 0.93 | 1.53 / 3.5 | 8.2 | 1.06 |
| last hill, the Night bare | 2.63 / 4.8 | 8.9 | 0.94 | 1.84 / 3.8 | 11.0 | 1.04 |

The mean is 30 to 41 percent lower, all of it work of the processor in the view. The GPU does a little more in the
nights with a bare boss. The costliest night is now the bare Night Itself.

The bench now tells what its worst frame was made of. 82 runs of the bare Night, both builds in turn: five had a
frame over 30 ms, 41 and 32 ms in 0.13.0, 45, 47 and 39 ms in 0.14.0. The three that were taken apart
were long in drawing once and in the view twice, at three different moments. Every frame over 17 ms
came with the processor at 67 percent or more, below that the worst was 16. What does repeat is a step of the
rules of 8 to 10 ms at 14.1 and at 17.1 seconds, a frame of 11 to 14 ms. So the 46 ms are the shared
machine, not a piece of work of the game, as far as this can show it.

The cheap light, one run each at 3840x2160 with the GPU full: ice 1.68 against 3.05 ms of the full
light (0.10.0: 2.51 and 6.43), stones 1.74 against 3.01 ms (0.10.0: 2.78 and 8.20). At 1920x1080
this card hardly notices it (0.73 against 1.05 ms on the stones). `no-ground`, `no-horde` and
`no-air` after the place leave a layer out, to see what it costs.

The day before 0.10.0, with the processor 100 percent busy, the same bench gave p95 12.4 to 17.3 ms:
that was the load, not the game. The HUD frame makes the window smaller, not the work.

The picture takes 8 to 10 draw calls. On a free processor the old places took 2.4 to 3.8 ms per
frame with six posts (the same day). About 1 ms of a step is the bot that plays the bench, and
about 1.2 ms the grid for embers that burn.

This bench is harder than the one in the next table, which had five posts, the first five
nightmares and no strong nodes. With the same content in both builds, the step of the five
places costs the same as that of the three places after the fix (4.3 against 4.3 ms, processor
82 percent busy).

The step had doubled between the first place and the journey: every nightmare asked about
stones, pools, planks and the burning cone in every tick, and every post, ember and stone was
its own draw call. Same machine, same load (34 to 62 percent), one after the other:

| Build | Sim step | Frame avg | p95 | Worst | Draw calls |
| --- | --- | --- | --- | --- | --- |
| One place (589dbc9) | 3.3 ms | 2.3 ms | 6.5 ms | 9.7 ms | 60 |
| Three places (792fbcd) | 6.6 to 7.1 ms | 4.7 to 5.4 ms | 11.3 to 12.9 ms | 13.8 to 16.3 ms | 101 to 107 |
| Three places after the fix (886e912) | 1.7 ms | 1.7 ms | 3.3 ms | 4.7 to 5.7 ms | 7 |

What changed: a nightmare looks around every fourth tick (`NightHorde`), the shader reads the
horde from one texture instead of one call per nightmare (`SwarmTexture`), and everything that
is drawn by hand goes through one batch (`Pen`).

The budget for 60 fps is 16.6 ms. With an almost empty field the ground is most of the GPU
time and the lite version saves 20 percent of it in the stones (0.42 to 0.34 ms), 47 percent in
the fen (0.46 to 0.24 ms) and 35 percent on the bridge (0.40 to 0.26 ms).

## CI

`.github/workflows/ci.yml` on every push to `main` and every pull request (Ubuntu,
`chickensoft-games/setup-godot@v2`, Godot 4.7.2 without .NET, export templates included):

1. `gdformat --check`, `gdlint`
2. import, type check, unit and integration tests and the novice headless, coverage report
3. export Windows and Linux (full and demo), start the Linux build headless for 120 frames
4. upload test reports and builds as artifacts

The `balance` job plays the bots, one machine per file of `test/balance/`, so the parts run side
by side and a push still waits only for the longest one. `tools\run_tests.cmd` without a path
runs all of it on one machine: the better part of an hour.

Another job runs the autoplay smoke under `xvfb` at 1280x800 and uploads the screenshots.
It uses software rendering and is marked `continue-on-error`: it informs, it does not block.
