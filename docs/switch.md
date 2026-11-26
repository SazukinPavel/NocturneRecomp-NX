# Nintendo Switch build (sotn-nx)

A homebrew `.nro` for Atmosphère, built from this repository with devkitPro.
Work in progress: everything below compiles, nothing has run on a console yet.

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
