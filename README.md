# NocturneRecomp-NX

**Castlevania: Symphony of the Night (Xbox Live Arcade) running natively on the Nintendo Switch.**

A homebrew `.nro` for Atmosphère. It is the Switch port of
[NocturneRecomp](https://github.com/birabittoh/NocturneRecomp): the game's Xbox 360 code is
statically recompiled to native ARM64 at build time, not emulated, and drawn with deko3d,
the Switch's own graphics API.

> **You must own the game.** This repository holds no game code, data or assets, and no
> ready-made `.nro` is published anywhere: a build contains code made from your copy of the
> game, so you build it yourself from your own legally dumped XBLA package.

## What works

| | |
|---|---|
| Consoles | tested on a Switch OLED, handheld and docked (HDMI); Atmosphère required |
| Speed | 60 FPS in most of the castle; the busiest rooms drop to 36-50 FPS (the game code itself is the limit there) |
| Graphics | deko3d renderer, every shader compiled ahead of time on the build machine: no shader stutter |
| Sound | music (WMA) and effects (XMA) through the Switch's audio output, with a limiter against clipping |
| Controls | Joy-Cons (tested) or any standard Switch pad; Switch-style buttons (**A** accepts, **B** goes back, **+** is Start) |
| Start screen | NocturneRecomp's launcher: language, randomizer (MottZilla's), saves, mods; pad and touch screen |
| Saves | on the SD card, next to the game |
| Exit | back to the homebrew menu without errors |

Not available on the Switch: network features (RexLiveless, the update check, the mod
catalog). A second player is untested.

## Build it

You need a PC with Linux (or Windows with WSL), Docker and git, and your own
**Castlevania: Symphony of the Night** XBLA package (World release, the `LIVE`/STFS file).

```sh
git clone --recursive -b switch https://github.com/SazukinPavel/NocturneRecomp-NX.git sotn-nx
cd sotn-nx
python3 scripts/extract_game.py /path/to/your/XBLA/package   # fills assets/
scripts/build-switch.sh                                       # makes out/switch/sotn-nx.nro
```

The script does everything else: the Docker build image (devkitPro, libnx, deko3d, clang),
the SDK with the Switch layer ([rexglue-sdk-nx](https://github.com/SazukinPavel/rexglue-sdk-nx)),
the recompilation of the game and the Switch build. The first run takes about an hour, later
ones only redo what changed.

## Install and play

1. Copy `out/switch/sotn-nx.nro` and the `assets/` folder to `sdmc:/switch/sotn-nx/` on the
   SD card.
2. Hold **R** while starting any installed game: this opens the homebrew menu with the full
   memory a game gets. (The album applet does not give enough memory for this game.)
3. Start **Castlevania SotN** from the list.

| Shortcut | What |
|---|---|
| L + R + Up | FPS and frame time overlay |
| L + R + Right | settings menu |
| L + R + Left | achievements |

## More

- [docs/switch.md](docs/switch.md): how the port works, what differs from the desktop build,
  diagnostics and logs, known problems.
- [docs/README-upstream.md](docs/README-upstream.md): the original NocturneRecomp README
  (Windows, Linux, macOS, Android). For the desktop game use
  [the original project](https://github.com/birabittoh/NocturneRecomp).

## Credits

- [birabittoh/NocturneRecomp](https://github.com/birabittoh/NocturneRecomp) and the
  [ReXGlue SDK](https://github.com/birabittoh/rexglue-sdk): the recompilation and the game's
  host runtime this port is built on.
- [nx-mod/rexglue-sdk-nx](https://github.com/nx-mod/rexglue-sdk-nx): the SDK's Switch layer
  (memory, threads, audio, input, window).
- [ChanseyIsTheBest/pacman-nx](https://github.com/ChanseyIsTheBest/pacman-nx): the Plume
  deko3d back end and uam integration.
- [MottZilla's randomizer](https://github.com/MottZilla/SOTN_XB_RANDO/),
  [SOTN Decomp](https://github.com/xeeynamo/sotn-decomp),
  [uam](https://github.com/devkitPro/uam), deko3d, devkitPro and libnx.

## License

The host-side source in `src/`, the build scripts and the Switch additions are under the MIT
License (see `LICENSE`). Third-party parts in `ext/` keep their own licenses. The game itself
belongs to Konami.
