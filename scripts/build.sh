#!/bin/sh
# Build reproduzivel do Persona 3 FES (Orpheus) para o R36S (Linux aarch64,
# piso de glibc 2.30: ArkOS classico, dArkOSRE, ROCKNIX e derivados).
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
ZIG_VER=0.15.1
ZIG_SHA=c61c5da6edeea14ca51ecd5e4520c6f4189ef5250383db33d01848293bfafe05
P4DECOMP_COMMIT=3a2814000d25d16a1aba5ece57d9a098814b0ccc
IZANAGI_COMMIT=5aea509f6fc47167f1119f420d34b235dd32b802

# ---- Orpheus + decomp (submodulo) + patch Linux aarch64
if [ ! -d "$work/Orpheus/.git" ]; then
  git clone https://github.com/Raikaru/Orpheus.git "$work/Orpheus"
  git -C "$work/Orpheus" checkout "$ORPHEUS_COMMIT"
  git -C "$work/Orpheus" submodule update --init decomp
  git -C "$work/Orpheus" apply "$here/patches/orpheus-linux-aarch64.patch"
  git -C "$work/Orpheus" apply "$here/patches/orpheus-r36s-perf.patch"
  git -C "$work/Orpheus" apply "$here/patches/orpheus-skin-adaptivo.patch"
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

# ---- zig (compilador com piso de glibc 2.30) + wrappers clang/gcc
# O binario e as libs miram glibc 2.30 para rodar tambem no ArkOS classico,
# nao so em firmwares novos (dArkOSRE/ROCKNIX). O zig gera os stubs versionados.
if [ ! -x "$work/zig/zig" ]; then
  mkdir -p "$work/zig-dl"
  curl -fsSL -o "$work/zig-dl/zig.tar.xz" \
    "https://ziglang.org/download/$ZIG_VER/zig-x86_64-linux-$ZIG_VER.tar.xz"
  echo "$ZIG_SHA  $work/zig-dl/zig.tar.xz" | sha256sum -c - >/dev/null
  tar -xJf "$work/zig-dl/zig.tar.xz" -C "$work/zig-dl" --strip-components=1
  mv "$work/zig-dl" "$work/zig"
fi
mkdir -p "$work/bin"
for w in clang aarch64-linux-gnu-gcc; do
  cat > "$work/bin/$w" <<WRAP
#!/usr/bin/env python3
import os, sys
# --wrap=fmod/fmodf (piso glibc do Orpheus) nao e suportado pelo linker do zig
# e e desnecessario aqui: com alvo glibc 2.30 o fmod ja vem na versao antiga.
_raw = [a for a in sys.argv[1:] if a != "-fuse-ld=lld"]
_skip = set()
for i, a in enumerate(_raw):
    if a == "-Xlinker" and i + 1 < len(_raw) and _raw[i + 1].startswith("--wrap="):
        _skip.update((i, i + 1))
    elif a.startswith("--wrap=") or a.startswith("-Wl,--wrap="):
        _skip.add(i)
args = ["--target=aarch64-linux-gnu.2.30" if a == "--target=aarch64-linux-gnu"
        else a.replace("cortex-a35", "cortex_a35")
        for i, a in enumerate(_raw) if i not in _skip]
# LLVM IR (-x ir, gerado pelo ee_float_cc/unit64): o zig cc nao aceita; o clang
# real compila o objeto (sem simbolos de libc versionados; o link final e do zig).
# Compilar/preprocessar: clang real com headers do host (o gen_port do Orpheus
# confere um censo de matches que muda com os headers do zig). So o LINK final
# vai pelo zig, que e quem fixa as versoes GLIBC_2.30 dos simbolos.
if any(a in ("-c", "-E", "-S", "-emit-llvm", "-fsyntax-only") or a.startswith("-print-") for a in sys.argv[1:]):
    real = os.environ.get("REAL_CLANG", "")
    if not real:
        me = os.path.realpath(__file__)
        for d in os.environ.get("PATH", "").split(":"):
            cand = os.path.join(d, "clang")
            if os.path.isfile(cand) and os.access(cand, os.X_OK) and os.path.realpath(cand) != me:
                real = cand
                break
    if not real:
        sys.exit("wrapper: clang real nao encontrado (defina REAL_CLANG)")
    os.execv(real, ["clang"] + [a for a in sys.argv[1:] if a != "-fuse-ld=lld"])
_langs = [sys.argv[i + 1] for i, a in enumerate(sys.argv[:-1]) if a == "-x"]
_langs += [a[2:] for a in sys.argv if a.startswith("-x") and len(a) > 2]
if any(l not in ("c", "c++", "assembler", "assembler-with-cpp", "none") for l in _langs) \
        or any(a.startswith("-emit-ast") or a.startswith("-ast-") for a in sys.argv):
    real = os.environ.get("REAL_CLANG", "")
    if not real:
        me = os.path.realpath(__file__)
        for d in os.environ.get("PATH", "").split(":"):
            cand = os.path.join(d, "clang")
            if os.path.isfile(cand) and os.access(cand, os.X_OK) and os.path.realpath(cand) != me:
                real = cand
                break
    if not real:
        sys.exit("wrapper: clang real nao encontrado (defina REAL_CLANG)")
    os.execv(real, ["clang"] + [a for a in sys.argv[1:] if a != "-fuse-ld=lld"])
if not any(a.startswith("--target=") or a == "-target" for a in args):
    args = ["--target=aarch64-linux-gnu.2.30"] + args
os.execv("$work/zig/zig", ["zig", "cc"] + args)
WRAP
done
for w in clang++ aarch64-linux-gnu-g++; do
  cat > "$work/bin/$w" <<WRAP
#!/usr/bin/env python3
import os, sys
# --wrap=fmod/fmodf (piso glibc do Orpheus) nao e suportado pelo linker do zig
# e e desnecessario aqui: com alvo glibc 2.30 o fmod ja vem na versao antiga.
_raw = [a for a in sys.argv[1:] if a != "-fuse-ld=lld"]
_skip = set()
for i, a in enumerate(_raw):
    if a == "-Xlinker" and i + 1 < len(_raw) and _raw[i + 1].startswith("--wrap="):
        _skip.update((i, i + 1))
    elif a.startswith("--wrap=") or a.startswith("-Wl,--wrap="):
        _skip.add(i)
args = ["--target=aarch64-linux-gnu.2.30" if a == "--target=aarch64-linux-gnu"
        else a.replace("cortex-a35", "cortex_a35")
        for i, a in enumerate(_raw) if i not in _skip]
# LLVM IR (-x ir, gerado pelo ee_float_cc/unit64): o zig cc nao aceita; o clang
# real compila o objeto (sem simbolos de libc versionados; o link final e do zig).
# Compilar/preprocessar: clang real com headers do host (o gen_port do Orpheus
# confere um censo de matches que muda com os headers do zig). So o LINK final
# vai pelo zig, que e quem fixa as versoes GLIBC_2.30 dos simbolos.
if any(a in ("-c", "-E", "-S", "-emit-llvm", "-fsyntax-only") or a.startswith("-print-") for a in sys.argv[1:]):
    real = os.environ.get("REAL_CLANG", "")
    if not real:
        me = os.path.realpath(__file__)
        for d in os.environ.get("PATH", "").split(":"):
            cand = os.path.join(d, "clang")
            if os.path.isfile(cand) and os.access(cand, os.X_OK) and os.path.realpath(cand) != me:
                real = cand
                break
    if not real:
        sys.exit("wrapper: clang real nao encontrado (defina REAL_CLANG)")
    os.execv(real, ["clang"] + [a for a in sys.argv[1:] if a != "-fuse-ld=lld"])
_langs = [sys.argv[i + 1] for i, a in enumerate(sys.argv[:-1]) if a == "-x"]
_langs += [a[2:] for a in sys.argv if a.startswith("-x") and len(a) > 2]
if any(l not in ("c", "c++", "assembler", "assembler-with-cpp", "none") for l in _langs) \
        or any(a.startswith("-emit-ast") or a.startswith("-ast-") for a in sys.argv):
    real = os.environ.get("REAL_CLANG", "")
    if not real:
        me = os.path.realpath(__file__)
        for d in os.environ.get("PATH", "").split(":"):
            cand = os.path.join(d, "clang")
            if os.path.isfile(cand) and os.access(cand, os.X_OK) and os.path.realpath(cand) != me:
                real = cand
                break
    if not real:
        sys.exit("wrapper: clang real nao encontrado (defina REAL_CLANG)")
    os.execv(real, ["clang"] + [a for a in sys.argv[1:] if a != "-fuse-ld=lld"])
if not any(a.startswith("--target=") or a == "-target" for a in args):
    args = ["--target=aarch64-linux-gnu.2.30"] + args
os.execv("$work/zig/zig", ["zig", "c++"] + args)
WRAP
done
for t in ar ranlib objcopy; do
  printf '#!/bin/sh\nexec "%s/zig/zig" %s "$@"\n' "$work" "$t" > "$work/bin/aarch64-linux-gnu-$t"
done
printf '#!/bin/sh\nexec aarch64-linux-gnu-strip "$@"\n' > "$work/bin/aarch64-linux-gnu-strip"
chmod +x "$work/bin/"*
export PATH="$work/bin:$PATH"
export ZIG_WRAP_DIR="$work/bin"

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
  -DP3_CENSUS_CHECK=off \
  -DP4_OPT=O3 \
  -DP4_PORT64_OPT=O3
ninja -C "$work/build-r36s" p3pc

# ---- Pacote PortMaster
sh "$here/scripts/package.sh" "$work/build-r36s/p3pc" "$work/deps-aarch64" "$here/pacote" "${P3_VERSION:-v0.5.0}"
echo "build: pronto. Pacote em $here/pacote e $here/persona3fes-r36s-${P3_VERSION:-v0.5.0}.zip"
