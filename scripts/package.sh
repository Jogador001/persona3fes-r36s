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
versao=${4:-v0.3.0}

rm -rf "$pacote"
mkdir -p "$pacote/persona3fes/libs.aarch64" "$pacote/persona3fes/gamedata" \
         "$pacote/persona3fes/conf"

cp "$here/portmaster/Persona 3 FES.sh" "$pacote/"
cp "$here/portmaster/persona3fes/gamedata/COLOQUE-A-ISO-AQUI.txt" "$pacote/persona3fes/gamedata/"

cp "$p3pc" "$pacote/persona3fes/p3pc.aarch64"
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
