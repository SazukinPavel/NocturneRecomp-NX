# Switch-only third-party code

Vendored from [ChanseyIsTheBest/pacman-nx](https://github.com/ChanseyIsTheBest/pacman-nx) at
`2632cc7666e9` (app/thirdparty), unchanged unless a commit here says otherwise:

| Folder | What | License |
|---|---|---|
| `plume-deko3d/` | Plume's render interface headers and its deko3d back end (`plume_deko3d*`), by the banjo-nx / pacman-nx ports | MIT (as Plume) |
| `uam/` | devkitPro's uam shader compiler with SwitchWakerHD's patches (`uam/PATCHES.md`), built as a library | zlib (uam), MIT (`mesa-imported/`), MPL-2.0 (patches) |

`scripts/deko3d_glsl.py` (SPIRV-Cross GLSL to the GLSL uam takes) comes from the same commit (`tools/`),
under pacman-nx's GPL-3.0. It is a build tool and is not linked into the game.

The desktop builds do not use any of this; they keep `ext/plume`.
