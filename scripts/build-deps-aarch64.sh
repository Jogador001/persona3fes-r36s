#!/bin/sh
# Builds SDL3 and the LGPL FFmpeg subset for aarch64-linux-gnu.2.30 (R36S: ArkOS classico,
# dArkOSRE, ROCKNIX...), at the versions
# Orpheus pins (ci/win32/build_deps.sh): SDL3 3.4.22, FFmpeg 7.1.6, same decoders, same HCA patch.
# Differences from build_deps.sh: SDL is configured for a handheld with no X11/Wayland
# (KMSDRM + EGL/GLES + ALSA + udev/evdev only), and everything is tuned for the Cortex-A35.
#
#   sh build-deps-aarch64.sh <prefix>
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
prefix=${1:?usage: build-deps-aarch64.sh <prefix>}
mkdir -p "$prefix"
prefix=$(cd "$prefix" && pwd)
# Compilador: wrappers do zig (piso de glibc 2.30) se ZIG_WRAP_DIR estiver definido
# (scripts/build.sh baixa o zig e gera os wrappers); senao o gcc cross do sistema.
CC=${ZIG_WRAP_DIR:+$ZIG_WRAP_DIR/aarch64-linux-gnu-gcc}
CC=${CC:-aarch64-linux-gnu-gcc}
CXX=${ZIG_WRAP_DIR:+$ZIG_WRAP_DIR/aarch64-linux-gnu-g++}
CXX=${CXX:-aarch64-linux-gnu-g++}
CROSS_PREFIX=${ZIG_WRAP_DIR:+$ZIG_WRAP_DIR/aarch64-linux-gnu-}
CROSS_PREFIX=${CROSS_PREFIX:-aarch64-linux-gnu-}
base=$(dirname "$prefix")
dl=$base/dl-cache
work=$base/deps-build-aarch64
mkdir -p "$dl" "$work"
hca_patch=${ORPHEUS_DIR:-$here/Orpheus}/ci/ffmpeg-7.1-hca-window-alignment.patch

SDL_VER=3.4.22
SDL_SHA=60311d7eb782ba4db8dcf29c01c25e04071973a464a31dd96016dcdbe3ec9427
SDL_URL=https://github.com/libsdl-org/SDL/releases/download/release-$SDL_VER/SDL3-$SDL_VER.tar.gz
FFMPEG_VER=7.1.6
FFMPEG_SHA=d1406dea139dba8b99409d78222272fe25fe30cc5dad7e11c70874f45e4ed17f
FFMPEG_URL=https://ffmpeg.org/releases/ffmpeg-$FFMPEG_VER.tar.xz

fetch() { # url sha file
  if [ ! -f "$dl/$3" ]; then curl -fsSL --retry 6 --retry-all-errors --retry-delay 10 -o "$dl/$3.part" "$1" && mv "$dl/$3.part" "$dl/$3"; fi
  echo "$2  $dl/$3" | sha256sum -c - >/dev/null || { echo "build-deps: checksum mismatch for $3" >&2; exit 1; }
}

export PKG_CONFIG_LIBDIR=/usr/lib/aarch64-linux-gnu/pkgconfig:/usr/share/pkgconfig
export PKG_CONFIG_PATH=
CPUFLAGS="-march=armv8-a -mtune=cortex-a35"

# ---- SDL3: KMSDRM (straight to the display), OpenGL ES, ALSA, udev/evdev gamepads. No X11/Wayland:
# the handheld has no display server; WestonPack stays the plan B at the port level, not in SDL.
sdl_recipe="SDL3 $SDL_VER $SDL_SHA kmsdrm+mali-fbdev-gles-alsa aarch64 cortex-a35 glibc2.30"
if [ ! -f "$prefix/lib/libSDL3.so" ] || [ "$(cat "$prefix/sdl.recipe" 2>/dev/null)" != "$sdl_recipe" ]; then
  fetch "$SDL_URL" "$SDL_SHA" SDL3-$SDL_VER.tar.gz
  rm -rf "$work/sdl" && mkdir -p "$work/sdl" && tar -xzf "$dl/SDL3-$SDL_VER.tar.gz" -C "$work/sdl" --strip-components=1
  # Driver mali-fbdev nosso (H700/muOS sem DRM/KMS): EGL window surface no
  # fbdev da ARM, flip da GPU. Nao submeter upstream (AGENTS.md do SDL).
  patch -d "$work/sdl" -p1 < "$here/../patches/sdl3-mali-fbdev.patch"
  cmake -S "$work/sdl" -B "$work/sdl/build" -G Ninja \
    -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
    -DCMAKE_C_COMPILER="$CC" -DCMAKE_CXX_COMPILER="$CXX" \
    -DCMAKE_LIBRARY_ARCHITECTURE=aarch64-linux-gnu \
    -DCMAKE_FIND_ROOT_PATH=/usr/lib/aarch64-linux-gnu \
    -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
    -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
    -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
    -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" -DCMAKE_INSTALL_LIBDIR=lib \
    -DCMAKE_C_FLAGS="$CPUFLAGS" -DCMAKE_CXX_FLAGS="$CPUFLAGS" \
    -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TEST_LIBRARY=OFF -DSDL_TESTS=OFF -DSDL_INSTALL_TESTS=OFF \
    -DSDL_DISABLE_INSTALL_DOCS=ON \
    -DSDL_UNIX_CONSOLE_BUILD=ON \
    -DALSA_INCLUDE_DIR=/usr/include -DALSA_LIBRARY=/usr/lib/aarch64-linux-gnu/libasound.so \
    -DSDL_KMSDRM=ON -DSDL_MALI=ON -DSDL_X11=OFF -DSDL_WAYLAND=OFF -DSDL_OFFSCREEN=ON -DSDL_DUMMYVIDEO=ON \
    -DSDL_OPENGL=OFF -DSDL_OPENGLES=ON -DSDL_VULKAN=OFF \
    -DSDL_ALSA=ON -DSDL_PULSEAUDIO=OFF -DSDL_PIPEWIRE=OFF -DSDL_JACK=OFF -DSDL_SNDIO=OFF -DSDL_DUMMYAUDIO=ON \
    -DSDL_HIDAPI=ON -DSDL_LIBUDEV=ON -DSDL_DBUS=OFF -DSDL_IBUS=OFF -DSDL_FCITX=OFF \
    -DSDL_CAMERA=OFF -DSDL_DIALOG=OFF -DSDL_TRAY=OFF -DSDL_RENDER=ON
  cmake --build "$work/sdl/build" -j2
  cmake --install "$work/sdl/build"
  printf '%s' "$sdl_recipe" > "$prefix/sdl.recipe"
fi

# ---- FFmpeg (LGPL subset, same options as build_deps.sh)
FFMPEG_OPTS="--enable-decoder=mpeg2video --enable-parser=mpegvideo --enable-decoder=adpcm_adx"
if [ ! -f "$prefix/lib/libavcodec.so" ] || [ "$(cat "$prefix/ffmpeg.opts" 2>/dev/null)" != "$FFMPEG_VER $FFMPEG_OPTS aarch64 cortex-a35 glibc2.30" ]; then
  fetch "$FFMPEG_URL" "$FFMPEG_SHA" ffmpeg-$FFMPEG_VER.tar.xz
  rm -rf "$work/ffmpeg" && mkdir -p "$work/ffmpeg" && tar -xJf "$dl/ffmpeg-$FFMPEG_VER.tar.xz" -C "$work/ffmpeg" --strip-components=1
  patch -d "$work/ffmpeg" -p1 < "$hca_patch"
  (cd "$work/ffmpeg" && ./configure \
    --prefix="$prefix" --arch=aarch64 --target-os=linux --enable-cross-compile \
    --cross-prefix="$CROSS_PREFIX" --cc="$CC" \
    --disable-everything --disable-programs --disable-doc --disable-network --disable-autodetect \
    --disable-avdevice --disable-avformat --disable-avfilter --disable-swresample \
    --enable-avcodec --enable-swscale $FFMPEG_OPTS \
    --enable-shared --disable-static --disable-debug \
    --extra-cflags="-O2 $CPUFLAGS" && \
    sed -i 's/#define HAVE_SYS_SYSCTL_H 1/#define HAVE_SYS_SYSCTL_H 0/; s/#define HAVE_SYSCTL 1/#define HAVE_SYSCTL 0/' config.h && \
    make -j4 && make install)
  printf '%s' "$FFMPEG_VER $FFMPEG_OPTS aarch64 cortex-a35 glibc2.30" > "$prefix/ffmpeg.opts"
  cp "$hca_patch" "$prefix/ffmpeg-7.1-hca-window-alignment.patch"
fi

echo "build-deps: SDL3 and FFmpeg for aarch64-linux-gnu.2.30 are in $prefix"
