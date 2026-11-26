#!/bin/bash
# Builds sotn-nx.nro (NocturneRecomp for the Nintendo Switch) inside the
# sotn-nx-build Docker image. Needs, next to this repository's checkout:
#   ../rexglue-sdk-bira     the SDK, branch switch-port, built for the host
#                           (out/linux-amd64/rexglue: the code generator)
#   ../rexglue-sdk-switch   the same SDK for the Switch (tools/switch_setup.py run)
# and your own World XBLA package extracted to assets/ (scripts/extract_game.py).
# Everything made from the game stays in generated/, assets/ and out/, which git
# ignores. See docs/switch.md.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(dirname "$ROOT")
NAME=$(basename "$ROOT")
IMAGE=${SOTN_NX_IMAGE:-sotn-nx-build}

if [ ! -f "$ROOT/assets/default.xex" ]; then
  echo "No assets/default.xex: extract your World XBLA package first (scripts/extract_game.py)." >&2
  exit 1
fi

docker run --rm -u "$(id -u):$(id -g)" -v "$WORK:/work" -w "/work/$NAME" "$IMAGE" bash -euo pipefail -c '
  # 1. Recompile default.xex to C++ (host tool), into generated/.
  /work/rexglue-sdk-bira/out/linux-amd64/rexglue codegen nocturnerecomp_manifest.toml
  # 2. uam for the host, the same compiler the console carries: the shaders are
  #    compiled here, not at start-up on the console.
  cmake -S ext/nx/uam -B out/uam-host -G Ninja -DCMAKE_BUILD_TYPE=Release
  ninja -C out/uam-host uam_tool
  # 3. Build for the Switch against the SDK source tree.
  cmake -S . -B out/switch -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_TOOLCHAIN_FILE=scripts/switch-devkitA64.cmake -DREXGLUE_SWITCH_DEKO3D=ON \
    -DREXSDK_DIR=/work/rexglue-sdk-switch -DNOCTURNE_HOST_UAM=$PWD/out/uam-host/uam -DNOCTURNE_LTO=ON
  cmake --build out/switch -j5
  cp out/switch/nocturnerecomp.nro out/switch/sotn-nx.nro
  echo "Built out/switch/sotn-nx.nro"
'
