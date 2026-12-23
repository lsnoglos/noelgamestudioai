#!/usr/bin/env bash
# Build an original, interactive sample from the upstream Unlicense hello template.
set -euo pipefail
root="$RUNNER_TEMP/n64"
mkdir -p "$root"
cd "$root"
curl -fsSL --retry 3 "https://github.com/DragonMinded/libdragon/releases/download/toolchain-continuous-prerelease/gcc-toolchain-mips64-amd64.deb" -o gcc.deb
echo 'fac8e6572493a66468b7d45df41b042f90b1a630ec96aa218bd5fb1f320a0a4d  gcc.deb' | sha256sum -c
dpkg-deb -x gcc.deb sdk
gcc="$(find "$root/sdk" -name mips64-elf-gcc -print -quit)"
test -n "$gcc"
export N64_INST="$(dirname "$(dirname "$gcc")")"
export PATH="$N64_INST/bin:$PATH"
"$gcc" --version
git init -q libdragon
cd libdragon
git fetch -q --depth 1 https://github.com/DragonMinded/libdragon.git e356bf3f56f7afbf7e5246329562f145965cfdfc
git checkout -q FETCH_HEAD
git submodule update --init --recursive --depth 1
make -j4 install-mk
make -j4 libdragon tools > "$root/make.log"
make -j4 install tools-install >> "$root/make.log"
cd examples/helloworld
cp "$GITHUB_WORKSPACE/retro/demo.c" src/main.c
make -j4
cp helloworld.z64 "$root/Noel.z64"
