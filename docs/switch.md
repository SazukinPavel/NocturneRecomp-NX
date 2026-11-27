# Nintendo Switch build (sotn-nx)

A homebrew `.nro` for Atmosphère, built from this repository with devkitPro.
It runs on an OLED Switch in handheld mode at 60 FPS in most places; busy castle
rooms drop to 36-50 FPS, because the recompiled game code itself takes longer than a
frame there. Docked mode (HDMI) works too; the other models are untested.

**You must own the game.** Nothing from the game is in this repository, and no
`.nro` is published: it holds code and shaders made from your copy of the game,
so you build it yourself and keep it to yourself.

## Building

You need Linux (or WSL) with Docker and git, and your own Castlevania: Symphony of
the Night XBLA package (World release, the `LIVE`/STFS file).

```sh
git clone --recursive -b switch https://github.com/SazukinPavel/NocturneRecomp-NX.git sotn-nx
cd sotn-nx
python3 scripts/extract_game.py /path/to/your/XBLA/package   # fills assets/
scripts/build-switch.sh                                       # out/switch/sotn-nx.nro
```

`build-switch.sh` does everything else, the first time in about an hour:

1. builds the `sotn-nx-build` image from `docker/Dockerfile` (devkitA64, libnx,
   deko3d, clang 20, spirv-cross);
2. clones the SDK with the Switch layer next to this checkout, at the commit in
   `.sdk-version-switch`: once for the Switch (`../rexglue-sdk-nx`) and once for the
   host code generator (`../rexglue-sdk-nx-host`);
3. recompiles `assets/default.xex` to C++ in `generated/`;
4. builds uam for the host and compiles every shader to deko3d's DKSH there;
5. builds the game for the Switch with LTO.

Everything made from the game stays in `assets/`, `generated/` and `out/`, which
git ignores. Later builds only redo what changed.

## Running

Copy `out/switch/sotn-nx.nro` and the `assets/` folder to `sdmc:/switch/sotn-nx/`.
Start it from the homebrew menu opened through a title override: hold **R** while
starting any installed game. The album applet does not give a homebrew enough
memory for this game.

## Controls

Face buttons go by letter everywhere: **A** accepts and **B** goes back, as in every
Switch game, and **+** is Start. The game's own prompts show Xbox letters; the
button with the same letter is the one to press. In play, jump and attack are the
buttons the game's controls page shows.

| Shortcut | What |
|---|---|
| L + R + Up | the FPS and frame time overlay |
| L + R + Right | the settings menu |
| L + R + Left | achievements |

The start screen (language, randomizer, saves, mods) opens on every launch and is
driven by the pad and the touch screen.

## What is different from the desktop build

| Part | Desktop | Switch |
|---|---|---|
| SDK | birabittoh's prebuilt nightly (`.sdk-version`) | the same SDK commit (`022814a`) from source with nx-mod's Horizon layer merged in, plus the changes below (`.sdk-version-switch`) |
| Renderer back end | Plume on Vulkan / D3D12 / Metal (`ext/plume`) | Plume on deko3d (`ext/nx/plume-deko3d`, from pacman-nx) |
| Shaders | DXC to SPIR-V / DXIL | DXC to SPIR-V, then `scripts/deko3d_blob.py`: SPIR-V to GLSL (spirv-cross, `scripts/deko3d_glsl.py`) and DKSH (uam, on the host); both go into the `.nro` |
| Window | SDL3 | libnx's default `NWindow` |
| Input, audio, files, threads, guest memory | SDL3 / POSIX | the SDK's Horizon layer (`*_switch.cpp`) |
| SDL3 calls in shared code | SDL3 | `switch_compat/SDL3` in the SDK: audio streams are mixed into audout, one gamepad comes from HID, dialogs cancel, message boxes go to the log |
| Network (RexLiveless, update check, mod catalog) | yes | off |

Descriptor layouts the deko3d shader step relies on (`deko3d_blob.py`): the
renderer's own shaders use one set with the texture at binding 0 and samplers from
binding 1; the guest's use textures in set 0, samplers in set 1, and their constant
buffers as root descriptors in register space 2, which `plume_deko3d`'s
`setGraphicsRootDescriptor` binds to UBO slots 6 to 14. The device uses the
upper-left origin, so the shaders are built without `-fvk-invert-y`.

## Sound

The game's music is WMA and its effects XMA. The WMA player and the movie player
write to SDL audio streams; `core/sdl3_shim_switch.cpp` in the SDK keeps their PCM
and the audout thread mixes it in after the game's own frames, with a slow limiter
so music plus a loud hit does not clip. The WMA decoder thread runs above the
game's threads and decodes 2 s ahead, so a busy frame never starves the music.

## Diagnostics

Everything is written next to the NRO, in `logs/` and `logs/rex/`:

- `logs/nocturnerecomp_NNN.log`: the game's log, a new file per run. `d3d: frame N`
  lines give the frame rate; every 600 frames, `texture mirror` (how much texture
  data the game rewrites) and `pacing` (game time, waits, frames over 17.5 / 25 /
  34 ms). `[audio] host stream ran dry` means the music ran out of decoded audio.
- `logs/rex/rex_perfil.log`: every 10 s, CPU per thread, clocks and audio level.
  With an empty file `logs/rex/perfil_pilas.flag` it also samples where the game
  thread spends its time (it slows the game a little): `addr2line` the
  `imagen+0x...` offsets on the build's ELF (`out/switch/nocturnerecomp`).
- `logs/rex/rex_crash.log` and Atmosphère's `crash_reports/`: after a crash.
- `nocturnerecomp.toml` next to the NRO with `audio_volcado_inicio_s = 60` and
  `audio_volcado_duracion_s = 600` (up to 1200) records what goes to the speakers,
  from the 60th second for 10 minutes, into `logs/rex/audio_volcado.wav`. It is
  written in 20 s pieces, so quitting early keeps what was recorded.

## Known problems

- Frame drops in busy castle rooms: the recompiled game code needs 17-21 ms there.
- Other Switch models and a second player are untested. Docked, the 720p picture is scaled
  up by the console.
- No network features.

## Credits

- [birabittoh/NocturneRecomp](https://github.com/birabittoh/NocturneRecomp) and its
  [ReXGlue SDK](https://github.com/birabittoh/rexglue-sdk): the recompilation and
  the game's host runtime this build is made from.
- [nx-mod/rexglue-sdk-nx](https://github.com/nx-mod/rexglue-sdk-nx): the SDK's
  Horizon layer (memory, threads, audio, input, window).
- [ChanseyIsTheBest/pacman-nx](https://github.com/ChanseyIsTheBest/pacman-nx): the
  Plume deko3d back end and the uam integration (`ext/nx`).
- [fincs/uam](https://github.com/devkitPro/uam) and deko3d, devkitPro and libnx.
