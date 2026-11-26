# Nintendo Switch build (sotn-nx)

A homebrew `.nro` for Atmosphère, built from this repository with devkitPro.
It runs on an OLED Switch in handheld mode (about 60 FPS in most places, drops to 35-50 in
busy castle rooms; docked and the other models are untested).

## What is different from the desktop build

| Part | Desktop | Switch |
|---|---|---|
| SDK | birabittoh's prebuilt nightly (`.sdk-version`) | the same SDK commit (`022814a`) from source, with nx-mod's Horizon layer merged in (branch `switch-port`) |
| Renderer back end | Plume on Vulkan / D3D12 / Metal (`ext/plume`) | Plume on deko3d (`ext/nx/plume-deko3d`, from pacman-nx) |
| Shaders | DXC to SPIR-V / DXIL | DXC to SPIR-V, then `scripts/deko3d_blob.py`: SPIR-V to GLSL (spirv-cross, `scripts/deko3d_glsl.py`), compiled by uam on the console at first use and cached |
| Window | SDL3 | the default `NWindow` |
| Input, audio, files, threads, guest memory | SDL3 / POSIX | the SDK's Horizon layer (`*_switch.cpp`) |
| SDL3 calls in shared code | SDL3 | `switch_compat/SDL3` in the SDK: dialogs cancel, message boxes go to the log, no SDL windows or gamepads; audio streams are a silent sink for now |
| RexLiveless Guide | yes | left out (network code) |

Descriptor layouts the deko3d shader step relies on (`deko3d_blob.py`): the
renderer's own shaders use one set with the texture at binding 0 and samplers
from binding 1; the guest's use textures in set 0, samplers in set 1, and their
constant buffers as root descriptors in register space 2, which
`plume_deko3d`'s `setGraphicsRootDescriptor` binds to UBO slots 6 to 14.

## Building

Everything runs in the `sotn-nx-build` Docker image (devkitA64, libnx, deko3d,
uam, clang 20, CMake, spirv-cross). Layout next to this checkout:

```
rexglue-sdk-bira/     SDK, branch switch-port, built for the host: out/linux-amd64/rexglue
rexglue-sdk-switch/   the same commit for the Switch (python tools/switch_setup.py)
sotn-nx/              this repository, branch switch
```

1. Extract your own World XBLA package: `python scripts/extract_game.py` (it
   fills `assets/`, which git ignores).
2. `scripts/build-switch.sh`: runs the code generator on `assets/default.xex`
   (into `generated/`, ignored) and builds `out/switch/sotn-nx.nro`.

The `.nro` holds code and shaders made from your copy of the game. Keep it to
yourself: never commit or publish it.

## Running

Put `sotn-nx.nro` and the `assets/` folder in `sdmc:/switch/sotn-nx/`, then
start it with a title override (hold R while starting any installed game) or a
forwarder with a 39-bit address space. From the album it does not get enough
memory. The SDK writes its logs next to the NRO, in `sdmc:/switch/sotn-nx/logs/rex/`.

## Controls

Face buttons go by letter everywhere: **A** accepts and **B** goes back, as in every Switch
game, and **+** is Start. The game's own prompts show Xbox letters; the button with the same
letter is the one to press. In play the jump and attack buttons are the ones the game's
"controls" page shows.

| Shortcut | What |
|---|---|
| L + R + Up | the FPS / frame time overlay (off at start; `switch_debug_overlay_at_boot = true` shows it from boot) |
| L + R + Right | the settings menu |
| L + R + Left | achievements |

The start screen (language, saves, mods) is shown on every launch and is driven by the pad
and the touch screen.

## Sound

The game's music is WMA and its effects XMA. The WMA player and the movie player draw to SDL audio
streams; `core/sdl3_shim_switch.cpp` keeps their PCM and the audout thread mixes it in after the
guest's frames, with a slow limiter (gain riding) so music plus a loud hit does not clip.

## Diagnostics

Everything is written next to the NRO, in `logs/` and `logs/rex/`:

- `logs/nocturnerecomp_NNN.log`: the game's log, a new file per run. `d3d: frame N` lines give
  the frame rate; every 600 frames `texture mirror` (how much texture data the game rewrites)
  and `pacing` (guest time, waits, frames over 17.5 / 25 / 34 ms) lines.
- `logs/rex/rex_perfil.log`: every 10 s, CPU per thread, clocks, audio level. With an empty
  file `logs/rex/perfil_pilas.flag` it also samples where the guest thread spends time (it
  slows the game a little): `addr2line` the `imagen+0x...` offsets on the build's ELF.
- `logs/rex/rex_crash.log` and Atmosphère's `crash_reports/`: after a crash.
- `nocturnerecomp.toml` next to the NRO: `audio_volcado_inicio_s = 20` and
  `audio_volcado_duracion_s = 150` (at most 180) record what goes to the speakers into
  `logs/rex/audio_volcado.wav`.

## Known problems

- Frame drops in the castle: the game's own sprite code and the per-frame upload of its PS1
  framebuffer page take most of the 16.7 ms.
- Docked mode, other Switch models and a second player are untested.
- No network (RexLiveless, the update check and the mod catalog are off).
