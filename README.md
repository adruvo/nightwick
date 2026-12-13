# Nightwick

An incremental tower defense with an ending. One lantern burns in total darkness and
nightmares pour in from every side. Posts only fight where the light reaches. A bigger
flame gives more room for posts and draws a bigger horde. Survive the last night and the
sun comes up.

Godot 4.7.2 (standard build), GDScript only, statically typed. Windows and Linux now,
landscape touch later. English and Slovak.

![A night](docs/screenshots/night.png)

![The Ember Tree](docs/screenshots/tree.png)

Status: first playable vertical slice. See [docs/gdd.md](docs/gdd.md) for the design and
[docs/plan.md](docs/plan.md) for what is done and what comes next.

## The loop

1. A night lasts 45 to 90 seconds. The horde comes from one side and changes it: raise posts
   inside the light and walk them over when the eyes open somewhere else. Wind bends the
   light and light-eaters bite wedges out of it. Point and hold the flare to throw the light
   where you need it, tap the backdraft to throw the horde back, sweep the embers that fall.
2. The night ends when the flame dies or the morning comes. Embers are kept either way.
3. Spend embers in the Ember Tree: 37 nodes in the slice (new post types, light radius,
   flame, oil, backdraft, auto-collect, more posts, louder nights that pay more).
4. Light the First Dawn node and survive one last, long night. The sun rises: that is the
   end of the demo. The full game goes on into the deep night.

## Controls

| | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Raise or move a post | left click or drag, or `E` at the pointer | left stick + `A` | tap |
| Choose post type | `1`-`4`, `Tab`, `Shift` | `RB` / `LB` | tap the tray |
| Flare | point and hold `Space` or right mouse | hold `RT` or `Y` | hold the flame button |
| Backdraft | `Q` | `X` | tap the ring button |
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
- [docs/plan.md](docs/plan.md): state of the slice, known weak spots, road to 1.0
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
