#!/bin/sh
# Monta o pacote PortMaster: um unico launcher (abre direto no jogo) + p3pc.aarch64 + libs.
# Sem interface, sem seletor de idioma (o idioma e o da ISO) e sem dados do jogo.
#
#   sh scripts/package.sh <p3pc> <deps-prefix> <pacote-dir> [versao]
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
p3pc=${1:?usage: package.sh <p3pc> <deps-prefix> <pacote-dir> [versao]}
deps=${2:?usage: package.sh <p3pc> <deps-prefix> <pacote-dir> [versao]}
pacote=${3:?usage: package.sh <p3pc> <deps-prefix> <pacote-dir> [versao]}
# Versao unica: VERSION.txt na raiz do repo (a mesma do launcher e do pacote).
versao=${4:-$(cat "$here/VERSION.txt")}

rm -rf "$pacote"
mkdir -p "$pacote/persona3fes/libs.aarch64" "$pacote/persona3fes/gamedata" \
         "$pacote/persona3fes/conf" "$pacote/persona3fes/licenses"

cp "$here/portmaster/Persona 3 FES.sh" "$pacote/"
cp "$here/portmaster/LEIA-ME.txt" "$pacote/"
cp "$here/VERSION.txt" "$pacote/persona3fes/VERSION.txt"
cp "$here/portmaster/persona3fes/config.txt.example" "$pacote/persona3fes/"
cp "$here/portmaster/persona3fes/gamedata/COLOQUE-A-ISO-AQUI.txt" "$pacote/persona3fes/gamedata/"
cp "$here/licenses/SDL3-LICENSE.txt" "$here/licenses/FFmpeg-COPYING.LGPLv2.1.txt" \
   "$here/licenses/FFmpeg-LICENSE.md" "$pacote/persona3fes/licenses/"

cp "$p3pc" "$pacote/persona3fes/p3pc.aarch64"
# VERSION.txt ao lado do binario: e dele que o p4diag le a linha "build:" do log
# (sem ele, "build: unknown (no VERSION.txt near the program)").
printf '%s\nPersona 3 FES (Orpheus) R36S/H700\n' "$versao" > "$pacote/persona3fes/VERSION.txt"
chmod +x "$pacote/persona3fes/p3pc.aarch64"
# Sem simbolos de debug no pacote (o build em work/ continua com eles para diagnostico).
if command -v aarch64-linux-gnu-strip >/dev/null 2>&1; then
  aarch64-linux-gnu-strip "$pacote/persona3fes/p3pc.aarch64"
fi
# Bibliotecas compartilhadas (SDL3 zlib, FFmpeg LGPL): so os sonames que o jogo carrega.
for lib in libSDL3.so.0 libavcodec.so.61 libavutil.so.59 libswscale.so.8; do
  cp -L "$deps/lib/$lib" "$pacote/persona3fes/libs.aarch64/$lib"
  if command -v aarch64-linux-gnu-strip >/dev/null 2>&1; then
    aarch64-linux-gnu-strip "$pacote/persona3fes/libs.aarch64/$lib"
  fi
done
cp "$here/LICENSE" "$here/NOTICE" "$pacote/persona3fes/"

(cd "$pacote" && zip -qr "$here/persona3fes-r36s-$versao.zip" .)
echo "package: $pacote e $here/persona3fes-r36s-$versao.zip"
