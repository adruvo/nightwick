# Nightwick

An incremental tower defense with an ending. One lantern burns in total darkness and
nightmares pour in from every side. Posts only fight where the light reaches. A bigger
flame gives more room for posts and draws a bigger horde. Survive the last night and the
sun comes up.

Godot 4.7.2 (standard build), GDScript only, statically typed. Windows and Linux now,
landscape touch later. English and Slovak.

![A night](docs/screenshots/night.png)

![The Ember Tree](docs/screenshots/tree.png)

![The Turning Mill](docs/screenshots/mill.png)

![The Hollow Stag on the thin ice](docs/screenshots/stag.png)

![The Drowned Light](docs/screenshots/lighthouse.png)

![The Weaver ties the posts in the Charcoal Wood](docs/screenshots/weaver.png)

![The road](docs/screenshots/map.png)

Status: all eight places are playable to the end. See [docs/gdd.md](docs/gdd.md) for the design and
[docs/plan.md](docs/plan.md) for what is done and what comes next.

## The loop

1. A night lasts 45 to 90 seconds. The horde comes from one side and changes it: raise posts
   inside the light and walk them over when the eyes open somewhere else. Wind bends the
   light and light-eaters bite wedges out of it. Point and hold the flare to throw the light
   where you need it, tap the backdraft to throw the horde back, sweep the embers that fall.
2. The night ends when the flame dies or the morning comes. Embers are kept either way.
3. Spend embers in the Ember Tree: 90 nodes, three oaths that change how you play, and every
   node can be put out again for a full refund.
4. A night you have tried before comes back changed: choose one of two twists for more embers,
   or after two losses the same night again.
5. Survive the last night of a place and its sun rises. The road leads on: standing stones that
   throw shadows, a fen whose water carries the light, a broken bridge with two ends, a mill
   whose sails turn the dark around, a lake whose ice sinks every post that stands still, a
   lighthouse with one turning beam, a wood whose smoke eats the light, and a hill you climb
   with the lantern in your hand until the story ends.
6. A place that has seen its dawn offers a deep night without a morning. Hold it for
   2:30 and the deep lamp of the place lights up, eight of them after the end.
7. After the end the road leads back: the bosses have moved, every place has a candle for each
   oath, and enough candles let two oaths burn at once.

## Controls

| | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Raise or move a post | left click or drag, or `E` at the pointer | left stick + `A` | tap |
| Choose post type | `1`-`8`, `Tab`, `Shift` | `RB` / `LB` | tap the tray |
| Flare | point and hold `Space` or right mouse | hold `RT` or `Y` | hold the flame button |
| Backdraft | `Q` | `X` | tap the ring button |
| March all posts | hold `R`, point, let go | hold `LT`, point, let go | tap the arrows, then a side |
| Speed 1x or 2x | `F` | press the right stick | tap the speed button |
| Sweep embers | move the pointer over them | left stick | drag |
| Pause | `Esc` | `Start` | pause button |

All actions can be remapped in the settings.

## Requirements

- Godot 4.7.2 standard build. The scripts look in
  `%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64\`; set `GODOT_BIN` to the console
  executable if it is elsewhere.
- Python 3.9+ and `pip install "gdtoolkit==4.5.0"` for lint.
- Godot 4.7.2 export templates for Windows and Linux to export.

## Commands

```
tools\lint.cmd                    format check, lint, type check
tools\run_tests.cmd --headless    all tests (exit code 0 = green)
tools\coverage_report.cmd         every non-view class has a test
tools\autoplay.cmd                scripted playtest, screenshots in out\autoplay
tools\autoplay.cmd 1280x800       the same at Steam Deck size
tools\autoplay.cmd places         every place, its last night, its dawn and the map
tools\autoplay.cmd late           the same from the lighthouse to the end of the road
tools\autoplay.cmd flash          measures flashes with the no-flash mode off and on
tools\balance.cmd flame 6         bot journeys with one build, minutes per place
tools\bench.cmd 3000              a night with 3000 nightmares, frame times
tools\android.cmd debug           Android debug APK, then: tools\android.cmd run
tools\export.cmd                  Windows + Linux builds in build\
tools\export.cmd demo             demo builds (feature tag "demo")
tools\fetch_godotsteam.cmd       GodotSteam binaries, once per clone (optional: without them
                                  the game runs without Steam)
```

Run the game: open the project in Godot and press F5, or `godot --path .` from the
repository root.

## Documentation

- [docs/gdd.md](docs/gdd.md): game design, numbers, demo and full game
- [docs/plan.md](docs/plan.md): state, known weak spots, road to 1.0
- [docs/architecture.md](docs/architecture.md): layers, rules, how the pieces connect
- [docs/testing.md](docs/testing.md): tests, lint, visual playtest, bench, CI
- [docs/release.md](docs/release.md): Steam demo and DLC, SteamPipe, what needs the
  owner's accounts
- [docs/mobile.md](docs/mobile.md): Android and iOS builds, signing, the purchase
- [docs/steam-integration.md](docs/steam-integration.md): GodotSteam setup and what was
  verified
- [CLAUDE.md](CLAUDE.md): conventions for coding agents

## Third party

- [GodotSteam](https://godotsteam.com) 4.24, MIT, in `addons/godotsteam`; the binaries with
  Valve's Steamworks redistributables are fetched, not part of this repository
- [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) 6.2.3, MIT, in `addons/gdUnit4`
- [Outfit](https://github.com/Outfitio/Outfit-Fonts) font, SIL Open Font License 1.1,
  license in `assets/fonts/OFL.txt`
- [Grenze Gotisch](https://github.com/Omnibus-Type/Grenze-Gotisch) font, SIL Open Font
  License 1.1, license in `assets/fonts/grenze/OFL.txt`

All art, shaders and sounds are made in code in this repository.

## License

All rights reserved. See [LICENSE](LICENSE).
