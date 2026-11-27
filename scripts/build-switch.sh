#!/bin/bash
# Builds sotn-nx.nro (NocturneRecomp for the Nintendo Switch) in Docker.
#
#   scripts/build-switch.sh
#
# Needs Docker, git, and your own World XBLA package extracted to assets/
# (scripts/extract_game.py). Everything else is fetched or built here:
#   - the build image, from docker/Dockerfile (once);
#   - the SDK with the Switch layer, cloned next to this checkout twice from the
#     same commit: ../rexglue-sdk-nx (Switch thirdparty, tools/switch_setup.py)
#     and ../rexglue-sdk-nx-host (all submodules, for the code generator). The
#     Switch setup lays its own FFmpeg config over FFmpeg, so one tree cannot
#     serve both builds.
# Everything made from the game stays in generated/, assets/ and out/, which git
# ignores. See docs/switch.md.
#
# Environment: SOTN_NX_IMAGE (image name), REXSDK_URL / REXSDK_REF (the SDK).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(dirname "$ROOT")
NAME=$(basename "$ROOT")
IMAGE=${SOTN_NX_IMAGE:-sotn-nx-build}
REXSDK_URL=${REXSDK_URL:-https://github.com/SazukinPavel/rexglue-sdk-nx.git}
REXSDK_REF=${REXSDK_REF:-$(cat "$ROOT/.sdk-version-switch")}
SDK=$WORK/rexglue-sdk-nx
SDK_HOST=$WORK/rexglue-sdk-nx-host

if [ ! -f "$ROOT/assets/default.xex" ]; then
  echo "No assets/default.xex: extract your World XBLA package first (scripts/extract_game.py)." >&2
  exit 1
fi

if ! docker image inspect "$IMAGE" > /dev/null 2>&1; then
  docker build -t "$IMAGE" "$ROOT/docker"
fi

checkout() {  # dir, then whether to take every submodule
  if [ ! -d "$1/.git" ]; then
    git clone "$REXSDK_URL" "$1"
  fi
  if [ "$(git -C "$1" rev-parse HEAD)" != "$(git -C "$1" rev-parse "$REXSDK_REF^{commit}" 2>/dev/null)" ]; then
    git -C "$1" fetch origin
    git -C "$1" checkout -q "$REXSDK_REF"
  fi
  if [ "$2" = all ]; then
    git -C "$1" submodule update --init --recursive --depth 1
  fi
}
git -C "$ROOT" submodule update --init --recursive
checkout "$SDK" switch
checkout "$SDK_HOST" all

docker run --rm -u "$(id -u):$(id -g)" -v "$WORK:/work" -w "/work/$NAME" "$IMAGE" bash -euo pipefail -c '
  SDK=/work/rexglue-sdk-nx HOST=/work/rexglue-sdk-nx-host
  # 1. The SDK for the Switch: only the thirdparty it needs, plus its FFmpeg config.
  python3 $SDK/tools/switch_setup.py
  # 2. The code generator for the host (the same SDK commit).
  if [ ! -x $HOST/out/linux-amd64/rexglue ]; then
    cmake -S $HOST -B $HOST/out/host -G Ninja -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
      -DCMAKE_C_FLAGS=-march=x86-64-v2 -DCMAKE_CXX_FLAGS=-march=x86-64-v2
    cmake --build $HOST/out/host --target rexglue -j5
  fi
  # 3. Recompile default.xex to C++, into generated/.
  $HOST/out/linux-amd64/rexglue codegen nocturnerecomp_manifest.toml
  # 4. uam for the host, the same compiler the console carries: the shaders are
  #    compiled here, not at start-up on the console.
  cmake -S ext/nx/uam -B out/uam-host -G Ninja -DCMAKE_BUILD_TYPE=Release
  cmake --build out/uam-host --target uam_tool
  # 5. The game for the Switch.
  cmake -S . -B out/switch -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_TOOLCHAIN_FILE=scripts/switch-devkitA64.cmake -DREXGLUE_SWITCH_DEKO3D=ON \
    -DREXSDK_DIR=$SDK -DNOCTURNE_HOST_UAM=$PWD/out/uam-host/uam -DNOCTURNE_LTO=ON
  cmake --build out/switch -j5
  cp out/switch/nocturnerecomp.nro out/switch/sotn-nx.nro
  echo "Built out/switch/sotn-nx.nro"
'
