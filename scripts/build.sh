#!/bin/sh
# Build reproduzivel do Persona 3 FES (Orpheus) para o R36S (Linux aarch64, dArkOSRE).
#
#   sh scripts/build.sh
#
# Baixa o Orpheus no commit base, os insumos RenderWare nos commits exatos que ele
# fixa, aplica patches/orpheus-linux-aarch64.patch, compila SDL3/FFmpeg para aarch64
# (scripts/build-deps-aarch64.sh), compila o p3pc e monta pacote/ + o .zip.
# Compilar nao precisa de nenhum arquivo do jogo.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$here/work
mkdir -p "$work"

ORPHEUS_COMMIT=56393ec
P4DECOMP_COMMIT=3a2814000d25d16a1aba5ece57d9a098814b0ccc
IZANAGI_COMMIT=5aea509f6fc47167f1119f420d34b235dd32b802

# ---- Orpheus + decomp (submodulo) + patch Linux aarch64
if [ ! -d "$work/Orpheus/.git" ]; then
  git clone https://github.com/Raikaru/Orpheus.git "$work/Orpheus"
  git -C "$work/Orpheus" checkout "$ORPHEUS_COMMIT"
  git -C "$work/Orpheus" submodule update --init decomp
  git -C "$work/Orpheus" apply "$here/patches/orpheus-linux-aarch64.patch"
fi

# ---- Insumos RenderWare (checkouts fixados, como manda o BUILDING.md do Orpheus)
if [ ! -d "$work/p4pin" ]; then
  git clone https://github.com/Raikaru/Persona4-Decompilation.git "$work/p4decomp"
  mkdir -p "$work/p4pin"
  git -C "$work/p4decomp" archive "$P4DECOMP_COMMIT" | tar -x -C "$work/p4pin"
fi
if [ ! -d "$work/izroot" ]; then
  git clone https://github.com/Raikaru/Izanagi.git "$work/izanagi"
  mkdir -p "$work/izroot"
  git -C "$work/izanagi" archive "$IZANAGI_COMMIT" | tar -x -C "$work/izroot"
fi

# ---- Dependencias aarch64 (SDL3 KMSDRM/GLES/ALSA + FFmpeg minimo)
ORPHEUS_DIR="$work/Orpheus" sh "$here/scripts/build-deps-aarch64.sh" "$work/deps-aarch64"

# ---- p3pc aarch64
cmake -S "$work/Orpheus" -B "$work/build-r36s" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$work/Orpheus/cmake/toolchain-linux-aarch64.cmake" \
  -DP3_LINUXARM64=ON \
  -DP4_LINUXARM64_PREFIX="$work/deps-aarch64" \
  -DP3_P4RW_DECOMP="$work/p4pin" \
  -DP3_P4RW_IZANAGI="$work/izroot" \
  -DP3_MODAPI=OFF \
  -DP3_CENSUS_CHECK=off
ninja -C "$work/build-r36s" -j2 p3pc

# ---- Pacote PortMaster
sh "$here/scripts/package.sh" "$work/build-r36s/p3pc" "$work/deps-aarch64" "$here/pacote"
echo "build: pronto. Pacote em $here/pacote e $here/persona3fes-r36s.zip"
