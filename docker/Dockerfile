# Build image for the Switch port: devkitA64 + libnx + deko3d (the Switch side) and
# clang 20 (the SDK's code generator and uam, which run on the host).
#   docker build -t sotn-nx-build docker/
FROM devkitpro/devkita64:latest
RUN apt-get update && apt-get install -y --no-install-recommends wget gnupg ca-certificates lsb-release software-properties-common \
 && wget -qO /tmp/llvm.sh https://apt.llvm.org/llvm.sh && bash /tmp/llvm.sh 20 \
 && apt-get install -y --no-install-recommends clang-20 lld-20 libc++-20-dev libc++abi-20-dev llvm-20 \
    git python3 python3-pil spirv-tools spirv-cross glslang-tools xz-utils unzip zip file pkg-config \
    libcurl4-openssl-dev libx11-dev libxext-dev libwayland-dev libxkbcommon-dev libgtk-3-dev libxss-dev \
    libxrandr-dev libxcursor-dev libxi-dev libxinerama-dev libxtst-dev libxfixes-dev libdbus-1-dev \
    libudev-dev libpulse-dev libasound2-dev libpipewire-0.3-dev libdecor-0-dev libegl-dev libgl-dev \
    wayland-protocols libdrm-dev libgbm-dev libusb-1.0-0-dev libx11-xcb-dev libxcb1-dev libwayland-bin libvulkan-dev \
 && ln -sf /usr/bin/clang-20 /usr/local/bin/clang && ln -sf /usr/bin/clang++-20 /usr/local/bin/clang++ \
 && rm -rf /var/lib/apt/lists/*
ENV DEVKITPRO=/opt/devkitpro DEVKITA64=/opt/devkitpro/devkitA64 PATH=/opt/devkitpro/devkitA64/bin:/opt/devkitpro/tools/bin:$PATH
WORKDIR /work
